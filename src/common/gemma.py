import json
import os
import re
from datetime import date

import requests

from .jev import KEY

URL = "https://openrouter.ai/api/v1/chat/completions"
MODEL = "google/gemma-4-26b-a4b-it"
TIME = {"type": ["string", "null"], "pattern": "^[0-2]?[0-9]:[0-5][0-9]$"}
SCHEMA = {
    "type": "object",
    "properties": {
        "event": {"type": "boolean"},
        "several": {"type": "boolean"},
        "elsewhere": {"type": "boolean"},
        "name": {"type": ["string", "null"]},
        "date": {"type": ["string", "null"]},
        "start_time": TIME,
        "end_time": TIME,
    },
    "required": [
        "event",
        "several",
        "elsewhere",
        "name",
        "date",
        "start_time",
        "end_time",
    ],
    "additionalProperties": False,
}
PROMPT = """You read an Instagram post by a Bengaluru venue or organiser: its \
caption and its poster images. Answer about the event it announces.
- event: true if it announces a specific event the public can attend on a \
stated date, such as a performance, workshop, screening, talk, walk or meetup. \
Calls for vendors, sponsors, applications or submissions, sales, product \
launches, restaurant menus, brunches and dining offers are not events.
- several: true if it lists several different events, such as a schedule or \
a festival line-up. Repeat shows of one event count as one.
- elsewhere: true if the event is online or outside Bengaluru.
- name: the event's title in the poster's own words, without its date, venue, \
host, emoji, slogan or call to action. Never make one up; null if none is shown.
- date: the event's date as YYYY-MM-DD. Posts announce upcoming events, so a \
date without a year is the next one after posted_on. null if none is stated.
- start_time, end_time: 24-hour HH:MM, or null if not stated.

The post:
"""


class GemmaError(Exception):
    pass


def read(session, state, images):
    content = [{"type": "text", "text": PROMPT + json.dumps(state, ensure_ascii=False)}]
    content += [{"type": "image_url", "image_url": {"url": i}} for i in images]
    body = {
        "model": MODEL,
        "messages": [{"role": "user", "content": content}],
        "temperature": 0,
        "response_format": {
            "type": "json_schema",
            "json_schema": {"name": "event", "strict": True, "schema": SCHEMA},
        },
        "provider": {"require_parameters": True},
    }
    headers = {"Authorization": f"Bearer {os.environ.get(KEY)}"}
    try:
        res = session.post(URL, headers=headers, json=body, timeout=120)
        res.raise_for_status()
        return json.loads(res.json()["choices"][0]["message"]["content"])
    except (
        requests.RequestException,
        KeyError,
        IndexError,
        TypeError,
        ValueError,
    ) as e:
        raise GemmaError(str(e)) from e


def as_answers(answer):
    # Shape the answer like Clef's, so the same code turns either into an event
    nouls = {k: float(answer.get(k) is True) for k in ("event", "several", "elsewhere")}
    picks = {}
    if name := (answer.get("name") or "").strip():
        picks["name"] = [name, 1.0]
    try:
        day = date.fromisoformat(answer.get("date") or "")
        picks |= {
            "year": [str(day.year), 1.0],
            "month": [str(day.month), 1.0],
            "day": [str(day.day), 1.0],
        }
    except ValueError:
        pass
    for prefix in ("start", "end"):
        if (
            m := re.fullmatch(r"(\d{1,2}):(\d{2})", answer.get(f"{prefix}_time") or "")
        ) and int(m[1]) < 24:
            picks[f"{prefix}_hour"] = [str(int(m[1])), 1.0]
            picks[f"{prefix}_minute"] = [str(int(m[2])), 1.0]
    nouls["has_end"] = float("end_hour" in picks)
    return {"nouls": nouls, "picks": picks}
