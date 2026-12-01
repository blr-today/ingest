import base64
import calendar
import hashlib
import json
import os
import re
import sqlite3
import sys
import time
import unicodedata
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta
from functools import cache
from glob import glob
from pathlib import Path
from urllib.parse import parse_qs, urlparse

import requests
import yaml
from typesafe_sdk import Noul, TypeSafeError

from src.common import gemma
from src.common.jev import (
    MIN_CONFIDENCE,
    ask as ask_jev,
    clef,
    clock,
    date_questions,
    enabled,
    end_clock,
    event_date,
    pick,
    time_questions,
    value,
    with_image,
)
from src.common.tz import IST

API = "https://api.brightdata.com/datasets/v3"
DATASET = "gd_lk5ns7kz21pck8jpis"
CACHE = Path.home() / ".cache" / "ingest-instagram.sqlite"
# Bump when a Jev question changes, so cached answers are asked again
VERSION = 3
REFRESH = timedelta(hours=20)
# Instagram image links expire about four days after they are fetched
IMAGE_REFRESH = timedelta(days=3)
LOOKBACK = 45
OVERLAP = 2
MAX_POSTS = 30
MAX_IMAGES = 3
MAX_LISTINGS = 40
WAIT = 600
POLL = 15
STALE = timedelta(days=1)
SUBJECT = "the announced event"
WEEKDAYS = list(calendar.day_name)
LISTING = (
    "Which of these listings from other websites is the same event that this "
    "Instagram post announces?"
)
REPEAT = (
    "Which of these earlier posts by the same account is about the same event as "
    "this post, such as a reminder, ticket update or line-up reveal for it, even "
    "with a different time or title?"
)
POST_RE = re.compile(r"instagram\.com/(?:[\w.]+/)?(?:p|reel|tv)/([\w-]+)")
ACCOUNT_RE = re.compile(r"instagram\.com/(?!(?:p|reel|tv)/)([\w.]+)")
WORD_RE = re.compile(r"[a-z]{4,}")
COMMON_WORDS = {"bangalore", "bengaluru", "with", "from", "this", "that", "your", "event"}
EMOJI_RE = re.compile("[\U0001f000-\U0001faff☀-➿️‍|•]")
SKIP_RE = re.compile(
    r"^([#@]|hosted by|(event )?details\b|date\b|time\b|venue\b|when\b|where\b|language\b"
    r"|team size\b|participation\b|eligibility\b|duration\b|to reserve\b|for (queries|details)\b|contact\b)"
    r"|link in (our )?bio|\bbookmyshow\b|\bregist(er|ration)\b|\btickets? (are )?(now )?live\b",
    re.IGNORECASE,
)
BOLD_RE = re.compile(r"[\U0001d400-\U0001d7ff][\U0001d400-\U0001d7ff ’'&,:-]*[\U0001d400-\U0001d7ff]")
QUOTED_RE = re.compile(r"[“\"]([^”\"\n]{3,80})[”\"]")
WHEN_RE = re.compile(
    r"\b(mon|tues?|wed|thur?s?|fri|sat|sun|(mon|tues|wednes|thurs|fri|satur|sun)day)\b|\b(jan|feb|mar|apr|jun|jul|aug|sept?|oct|nov|dec)\b"
    r"|\b(january|february|march|april|may|june|july|august|september|october|november|december)\b"
    r"|\b\d+(st|nd|rd|th|am|pm)?\b|\b(am|pm|onwards|from|to|at|and|till|until|ist)\b",
    re.IGNORECASE,
)


def log(*args):
    print("[INSTAGRAM]", *args, file=sys.stderr)


@cache
def hosts(path="in/known-hosts.yml"):
    # An entry is an account, or an account mapped to its calendar's tag
    with open(path) as f:
        entries = yaml.safe_load(f)["instagram"]
    found = {}
    for entry in entries:
        for account, tag in (
            entry.items() if isinstance(entry, dict) else [(entry, None)]
        ):
            found[account.lower()] = tag
    return found


def accounts(path="in/known-hosts.yml"):
    return sorted(hosts(path))


def connect(path=CACHE):
    db = sqlite3.connect(path)
    db.executescript(
        """
        CREATE TABLE IF NOT EXISTS posts (shortcode TEXT PRIMARY KEY, account TEXT, pk TEXT, posted TEXT, record TEXT);
        CREATE TABLE IF NOT EXISTS accounts (account TEXT PRIMARY KEY, fetched TEXT);
        CREATE TABLE IF NOT EXISTS snapshots (id TEXT PRIMARY KEY, accounts TEXT, created TEXT);
        CREATE TABLE IF NOT EXISTS answers (shortcode TEXT PRIMARY KEY, version INTEGER, answers TEXT);
        CREATE TABLE IF NOT EXISTS fetched (shortcode TEXT PRIMARY KEY, at TEXT);
        CREATE TABLE IF NOT EXISTS matches (shortcode TEXT, listings TEXT, url TEXT, PRIMARY KEY (shortcode, listings));
        """
    )
    return db


def mdy(day):
    return day.strftime("%m-%d-%Y")


def due(db, names, now):
    fetched = dict(db.execute("SELECT account, fetched FROM accounts"))
    pending = {
        a
        for (names_,) in db.execute("SELECT accounts FROM snapshots")
        for a in json.loads(names_)
    }
    return [
        a
        for a in names
        if a not in pending
        and (a not in fetched or now - datetime.fromisoformat(fetched[a]) >= REFRESH)
    ]


def request(db, account, today):
    first = today - timedelta(days=LOOKBACK)
    row = db.execute(
        "SELECT fetched FROM accounts WHERE account = ?", (account,)
    ).fetchone()
    start = (
        max(first, date.fromisoformat(row[0][:10]) - timedelta(days=OVERLAP))
        if row
        else first
    )
    seen = db.execute(
        "SELECT pk FROM posts WHERE account = ? AND posted >= ? AND pk IS NOT NULL",
        (account, start.isoformat()),
    )
    return {
        "url": f"https://www.instagram.com/{account}/",
        "num_of_posts": MAX_POSTS,
        "posts_to_not_include": [pk for (pk,) in seen],
        "start_date": mdy(start),
        "end_date": mdy(today + timedelta(days=1)),
        "post_type": "post",
    }


def trigger(session, key, inputs, discover=True):
    params = {"dataset_id": DATASET, "include_errors": "true", "notify": "false"}
    if discover:
        params |= {"type": "discover_new", "discover_by": "url"}
    res = session.post(
        f"{API}/trigger",
        params=params,
        headers={"Authorization": f"Bearer {key}"},
        json={"input": inputs},
        timeout=60,
    )
    if not res.ok:
        raise requests.HTTPError(f"{res.status_code} {res.text.strip()}", response=res)
    return res.json()["snapshot_id"]


def progress(session, key, snapshot):
    res = session.get(
        f"{API}/progress/{snapshot}",
        headers={"Authorization": f"Bearer {key}"},
        timeout=30,
    )
    res.raise_for_status()
    return res.json().get("status")


def download(session, key, snapshot):
    res = session.get(
        f"{API}/snapshot/{snapshot}",
        params={"format": "json"},
        headers={"Authorization": f"Bearer {key}"},
        timeout=120,
    )
    res.raise_for_status()
    return None if res.status_code == 202 else res.json()


def account_of(record):
    sources = [record.get("discovery_input"), record.get("input")]
    urls = [s.get("url") for s in sources if isinstance(s, dict)]
    for url in urls + [record.get("profile_url")]:
        if isinstance(url, str) and (match := ACCOUNT_RE.search(url)):
            return match.group(1).lower()
    return (record.get("user_posted") or "").lower()


def posted_on(record):
    return datetime.fromisoformat(record["date_posted"]).astimezone(IST).date()


def save(db, records, at):
    failed = set()
    for record in records:
        account = account_of(record)
        if code := record.get("error_code"):
            log(f"{account}: {code} {record.get('error', '')}")
            if code != "dead_page":
                failed.add(account)
        elif record.get("shortcode") and record.get("date_posted"):
            # A refreshed post keeps the account it was discovered under
            db.execute(
                "INSERT INTO posts VALUES (?, ?, ?, ?, ?) ON CONFLICT (shortcode) DO UPDATE "
                "SET pk = excluded.pk, posted = excluded.posted, record = excluded.record",
                (
                    record["shortcode"],
                    account,
                    record.get("pk") or record.get("post_id"),
                    posted_on(record).isoformat(),
                    json.dumps(record, ensure_ascii=False),
                ),
            )
            db.execute(
                "INSERT OR REPLACE INTO fetched VALUES (?, ?)",
                (record["shortcode"], at.isoformat()),
            )
    return failed


def finish(db, session, key, snapshot, names, created, now):
    status = progress(session, key, snapshot)
    if status in ("failed", "canceled") or now - created > STALE:
        log(f"snapshot {snapshot} {status}, dropping it")
    elif status != "ready" or (records := download(session, key, snapshot)) is None:
        return False
    else:
        failed = save(db, records, created)
        db.executemany(
            "INSERT OR REPLACE INTO accounts VALUES (?, ?)",
            [(a, created.isoformat()) for a in names if a not in failed],
        )
        log(f"snapshot {snapshot}: {len(records)} records for {len(names)} accounts")
    db.execute("DELETE FROM snapshots WHERE id = ?", (snapshot,))
    db.commit()
    return True


def collect(db, session, key, names, now, stale=()):
    # One refresh job at a time, since the next run would ask for the same posts
    if (
        stale
        and not db.execute("SELECT 1 FROM snapshots WHERE accounts = '[]'").fetchone()
    ):
        inputs = [{"url": f"https://www.instagram.com/p/{code}/"} for code in stale]
        snapshot = trigger(session, key, inputs, discover=False)
        db.execute(
            "INSERT INTO snapshots VALUES (?, ?, ?)", (snapshot, "[]", now.isoformat())
        )
        db.commit()
        log(f"snapshot {snapshot} started to refresh {len(stale)} posts")
    if todo := due(db, names, now):
        inputs = [request(db, a, now.date()) for a in todo]
        snapshot = trigger(session, key, inputs)
        db.execute(
            "INSERT INTO snapshots VALUES (?, ?, ?)",
            (snapshot, json.dumps(todo), now.isoformat()),
        )
        db.commit()
        log(f"snapshot {snapshot} started for {len(todo)} accounts")
    deadline = time.monotonic() + WAIT
    while pending := db.execute(
        "SELECT id, accounts, created FROM snapshots"
    ).fetchall():
        for snapshot, names_, created in pending:
            finish(
                db,
                session,
                key,
                snapshot,
                json.loads(names_),
                datetime.fromisoformat(created),
                now,
            )
        if time.monotonic() > deadline:
            log(f"{len(pending)} snapshots still running, checking again next run")
            break
        time.sleep(POLL)


def to_post(record, account):
    photos = record.get("photos") or [
        c["url"]
        for c in record.get("post_content") or []
        if c.get("type") == "Photo" and c.get("url")
    ]
    return {
        "shortcode": record["shortcode"],
        "account": account,
        "caption": record.get("description") or "",
        "posted": posted_on(record),
        "photos": photos or [u for u in [record.get("thumbnail")] if u],
        "location": [p for p in record.get("location") or [] if isinstance(p, str)],
    }


def recent(db, names, today):
    rows = db.execute(
        "SELECT account, record FROM posts WHERE posted >= ? ORDER BY posted DESC",
        ((today - timedelta(days=LOOKBACK)).isoformat(),),
    )
    posts = (to_post(json.loads(r), a) for a, r in rows)
    return [p for p in posts if p["account"] in names]


def linked_elsewhere(pattern="out/*.json"):
    codes = set()
    for path in glob(pattern):
        if Path(path).name != "instagram.json":
            codes |= set(POST_RE.findall(Path(path).read_text(errors="ignore")))
    return codes


def listings(pattern="out/*.json"):
    by_day = defaultdict(list)
    for path in glob(pattern):
        if Path(path).name == "instagram.json":
            continue
        try:
            data = json.loads(Path(path).read_text())
        except ValueError:
            continue
        for e in data if isinstance(data, list) else []:
            if (
                isinstance(e, dict)
                and isinstance(e.get("startDate"), str)
                and e.get("name")
                and e.get("url")
            ):
                by_day[e["startDate"][:10]].append(e)
    return by_day


def words(text):
    text = unicodedata.normalize("NFKC", str(text or "")).lower()
    return set(WORD_RE.findall(text)) - COMMON_WORDS


def minute(start):
    return int(start[11:13]) * 60 + int(start[14:16]) if len(start) >= 16 else None


def candidates(post, event, by_day):
    # A busy day lists hundreds of events, so ones sharing words and starting near come first
    said = words(post["caption"]) | words(event["name"]) | words(post["account"])
    start = minute(event["startDate"])

    def rank(listing):
        place = listing.get("location")
        venue = place.get("name") if isinstance(place, dict) else place
        shared = len((words(listing["name"]) | words(venue)) & said)
        other = minute(listing["startDate"])
        apart = abs(start - other) if start is not None and other is not None else 0
        return -shared, apart

    return sorted(by_day.get(event["startDate"][:10], []), key=rank)[:MAX_LISTINGS]


def earlier(post, event, pairs):
    # The same account often posts about one event again, a day either side
    day = date.fromisoformat(event["startDate"][:10])
    return [
        e
        for p, e in pairs
        if p["account"] == post["account"]
        and e["startDate"] < event["startDate"]
        and abs(date.fromisoformat(e["startDate"][:10]) - day) <= timedelta(days=1)
    ]


def describe(listing):
    place = listing.get("location")
    venue = place.get("name") if isinstance(place, dict) else place
    about = re.sub(r"<[^>]+>|\s+", " ", str(listing.get("description") or "")).strip()
    start = listing["startDate"]
    parts = [str(listing["name"])[:150], f"{start[:10]} {start[11:16] or 'all day'}"]
    parts += [str(venue)[:80]] if isinstance(venue, str) else []
    return " | ".join(parts + ([about[:160]] if about else []))


def same_listing(client, post, event, found, question=LISTING):
    question = pick(question, {str(i): describe(o) for i, o in enumerate(found)})
    announced = {"name": event["name"], "start": event["startDate"]}
    try:
        _, picks = ask_jev(
            client, state(post) | {"event": announced}, {"same": question}
        )
    except TypeSafeError as e:
        log(f"jev match failed for {post['shortcode']}: {e}")
        return False
    choice = value(picks, "same")
    return found[int(choice)]["url"] if choice else None


def matches(db, pairs, by_day, choose=candidates, question=LISTING):
    found, todo = {}, []
    for post, event in pairs:
        if not (listed := choose(post, event, by_day)):
            continue
        key = hashlib.sha1("\n".join(sorted(o["url"] for o in listed)).encode())
        key = key.hexdigest()
        row = db.execute(
            "SELECT url FROM matches WHERE shortcode = ? AND listings = ?",
            (post["shortcode"], key),
        ).fetchone()
        if row:
            found[post["shortcode"]] = next(
                (o for o in listed if o["url"] == row[0]), None
            )
        else:
            todo.append((post, event, listed, key))
    log(f"{len(found)} matches cached, {len(todo)} to ask")
    if todo and enabled():
        with clef() as client, ThreadPoolExecutor(4) as pool:
            urls = pool.map(lambda t: same_listing(client, *t[:3], question), todo)
            for (post, _, listed, key), url in zip(todo, urls):
                if url is not False:
                    db.execute(
                        "INSERT OR REPLACE INTO matches VALUES (?, ?, ?)",
                        (post["shortcode"], key, url),
                    )
                    found[post["shortcode"]] = next(
                        (o for o in listed if o["url"] == url), None
                    )
        db.commit()
    return found


def lines(caption):
    # Titles often sit inside a sentence, set in bold letters or in quotes
    marked = BOLD_RE.findall(caption) + QUOTED_RE.findall(caption)
    parts = (
        re.sub(r"\s+", " ", EMOJI_RE.sub(" ", unicodedata.normalize("NFKC", l)))
        .strip(" .,:-–*")
        for l in marked + caption.splitlines()
    )
    return list(
        dict.fromkeys(
            p
            for p in parts
            if 3 <= len(p) <= 100 and not SKIP_RE.search(p) and not is_when(p)
        )
    )[:15]


def is_when(line):
    # A line that is only a date or a time is not a title
    return len(re.sub(r"[^a-z]", "", WHEN_RE.sub("", line.lower()))) < 3


def questions(post):
    return {
        "event": Noul(
            instructions="Does this Instagram post announce a specific event, such as a "
            "performance, workshop, screening, talk, walk or meetup, that the public "
            "can attend on a stated date? Calls for vendors, sponsors, applications or "
            "submissions, sales, product launches, restaurant menus, brunches and "
            "dining offers are not events."
        ),
        "several": Noul(
            instructions="Does this post list several different events, such as a "
            "weekly or monthly schedule or a festival line-up, rather than announce one? "
            "Repeat shows of the same event count as one."
        ),
        "elsewhere": Noul(instructions=f"Is {SUBJECT} held online, or outside Bengaluru?"),
        "name": pick(
            f"Which of these lines is the title of {SUBJECT}: the name of the show, "
            "workshop, talk or session itself, not its date, venue, host, a slogan or "
            "a call to action?",
            lines(post["caption"]),
        ),
        **date_questions(SUBJECT, post["posted"].year),
        "weekday": pick(f"Which day of the week does the text say {SUBJECT} is on?", WEEKDAYS),
        **time_questions(SUBJECT),
    }


def state(post):
    return {
        "account": f"@{post['account']}",
        "posted_on": post["posted"].strftime("%A, %d %B %Y"),
        "caption": post["caption"],
    }


def enough(nouls, picks, post):
    return (
        nouls.get("event", 0) >= MIN_CONFIDENCE
        and event_date(picks, post["posted"]) is not None
    )


def image_asset(session, url):
    try:
        res = session.get(url, timeout=30)
        res.raise_for_status()
    except requests.RequestException as e:
        log(f"image failed: {e}")
        return None
    data = res.content
    if data[:3] == b"\xff\xd8\xff":
        fmt = "jpeg"
    elif data[:8] == b"\x89PNG\r\n\x1a\n":
        fmt = "png"
    else:
        return None
    return f"data:image/{fmt};base64," + base64.b64encode(data).decode("ascii")


def judge(client, session, post):
    asks = questions(post)
    try:
        nouls, picks = ask_jev(client, state(post), asks)
    except TypeSafeError as e:
        log(f"jev failed for {post['shortcode']}: {e}")
        return None
    if os.environ.get("INSTAGRAM_POSTERS") == "gemma" and not enough(nouls, picks, post):
        try:
            return posters(session, post) or {"nouls": nouls, "picks": picks, "images": 0}
        except gemma.GemmaError as e:
            log(f"gemma failed for {post['shortcode']}: {e}")
            return None
    used = 0
    # Captions often say little, so read the post's images until one gives a date
    for url in post["photos"][:MAX_IMAGES]:
        if enough(nouls, picks, post):
            break
        if not (image := image_asset(session, url)):
            continue
        try:
            nouls, picks = ask_jev(client, with_image(state(post), image), asks)
            used += 1
        except TypeSafeError as e:
            log(f"jev image failed for {post['shortcode']}: {e}")
    return {"nouls": nouls, "picks": picks, "images": used}


def posters(session, post):
    images = [i for u in post["photos"][:MAX_IMAGES] if (i := image_asset(session, u))]
    if not images:
        return None
    answer = gemma.read(session, state(post), images)
    return gemma.as_answers(answer) | {"images": len(images), "model": gemma.MODEL}


def answered(db):
    return {
        code: json.loads(a)
        for code, a in db.execute(
            "SELECT shortcode, answers FROM answers WHERE version = ?", (VERSION,)
        )
    }


def stale(db, posts, now):
    # Only posts behind upcoming events need fresh image links
    results, today = answered(db), now.date().isoformat()
    fetched = dict(db.execute("SELECT shortcode, at FROM fetched"))
    return [
        p["shortcode"]
        for p in posts
        if (r := results.get(p["shortcode"]))
        and (e := to_event(p, r, now))
        and e["startDate"][:10] >= today
        and (
            p["shortcode"] not in fetched
            or now - datetime.fromisoformat(fetched[p["shortcode"]]) >= IMAGE_REFRESH
        )
    ]


def live(url, now):
    expires = parse_qs(urlparse(url).query).get("oe")
    try:
        return not expires or int(expires[0], 16) > now.timestamp()
    except ValueError:
        return True


def answers(db, posts):
    cached = answered(db)
    todo = [p for p in posts if p["shortcode"] not in cached]
    log(f"{len(posts) - len(todo)} posts answered, {len(todo)} to ask")
    if todo and enabled():
        with (
            clef() as client,
            requests.Session() as session,
            ThreadPoolExecutor(4) as pool,
        ):
            for post, result in zip(
                todo, pool.map(lambda p: judge(client, session, p), todo)
            ):
                if result:
                    cached[post["shortcode"]] = result
                    db.execute(
                        "INSERT OR REPLACE INTO answers VALUES (?, ?, ?)",
                        (post["shortcode"], VERSION, json.dumps(result)),
                    )
        db.commit()
    return cached


def to_event(post, result, now):
    nouls, picks = result["nouls"], result["picks"]
    day = event_date(picks, post["posted"])
    if nouls.get("event", 0) < MIN_CONFIDENCE or not day:
        return None
    if max(nouls.get("several", 0), nouls.get("elsewhere", 0)) >= MIN_CONFIDENCE:
        return None
    # A stated weekday that disagrees with the date means the date was misread
    if (weekday := value(picks, "weekday")) and weekday != day.strftime("%A"):
        return None
    start, end = clock(picks, "start"), end_clock(nouls, picks)
    account = post["account"]
    event = {
        "@context": "https://schema.org",
        "@type": "Event",
        "name": value(picks, "name")
        or next(iter(lines(post["caption"])), f"Event by @{account}"),
        "url": f"https://www.instagram.com/p/{post['shortcode']}/",
        "description": post["caption"],
        "startDate": datetime.combine(day, start).isoformat()
        if start
        else day.isoformat(),
        "organizer": {
            "@type": "Organization",
            "name": f"@{account}",
            "url": f"https://www.instagram.com/{account}/",
        },
    }
    if tag := hosts().get(account):
        event["keywords"] = [tag]
    if end:
        event["endDate"] = datetime.combine(day, end).isoformat()
    if image := next((u for u in post["photos"] if live(u, now)), None):
        event["image"] = image
    if post["location"]:
        event["location"] = {
            "@type": "Place",
            "name": post["location"][0],
            "address": ", ".join(post["location"]),
        }
    return event


def fold_reminders(kept):
    # A post with only a date joins the same account's timed post that day
    timed = defaultdict(list)
    for (account, start), (_, event) in kept.items():
        if "T" in start:
            timed[account, start[:10]].append(event)
    for account, start in [k for k in kept if "T" not in k[1]]:
        if same := timed.get((account, start)):
            _, event = kept.pop((account, start))
            target = min(same, key=lambda e: e["startDate"])
            target.setdefault("sameAs", []).extend(
                [event["url"]] + event.get("sameAs", [])
            )


def fold_repeats(db, kept):
    pairs = sorted(kept.values(), key=lambda p: p[1]["startDate"])
    found = matches(db, pairs, pairs, earlier, REPEAT)
    keys = {post["shortcode"]: key for key, (post, _) in kept.items()}
    # Later posts fold first, so a chain of repeats ends at the earliest
    for post, event in reversed(pairs):
        if target := found.get(post["shortcode"]):
            target.setdefault("sameAs", []).extend(
                [event["url"]] + event.get("sameAs", [])
            )
            kept.pop(keys[post["shortcode"]])


def events():
    now = datetime.now(IST)
    db = connect()
    names = accounts()
    known = linked_elsewhere()
    if key := os.environ.get("BRIGHT_DATA_API_KEY"):
        old = [p for p in recent(db, names, now.date()) if p["shortcode"] not in known]
        try:
            collect(db, requests.Session(), key, names, now, stale(db, old, now))
        except requests.RequestException as e:
            log(f"Bright Data failed, using cached posts: {e}")
    else:
        log("BRIGHT_DATA_API_KEY is not set, using cached posts")
    posts = [p for p in recent(db, names, now.date()) if p["shortcode"] not in known]
    results = answers(db, posts)
    kept = {}
    # Posts are newest first, so a reminder post replaces the older announcement
    for post in posts:
        event = (r := results.get(post["shortcode"])) and to_event(post, r, now)
        if event and event["startDate"][:10] >= now.date().isoformat():
            _, same = kept.setdefault(
                (post["account"], event["startDate"]), (post, event)
            )
            if same is not event:
                same.setdefault("sameAs", []).append(event["url"])
    fold_reminders(kept)
    fold_repeats(db, kept)
    found = matches(db, kept.values(), listings())
    for post, event in kept.values():
        if listing := found.get(post["shortcode"]):
            # Sharing a link and start time lets dedup merge this into the listing
            log(f"{event['url']} is {listing['url']}")
            event["startDate"] = listing["startDate"]
            event.pop("endDate", None)
            event["sameAs"] = [listing["url"]] + event.get("sameAs", [])
    return [event for _, event in kept.values()]
