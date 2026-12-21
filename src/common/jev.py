import calendar
import os
from datetime import date, time
from types import SimpleNamespace

from typesafe_sdk import Choice, Noul, TypeSafeClient

from .tz import IST

NONE = "none"
KEY = "OPENROUTER_API_KEY"
MIN_CONFIDENCE = 0.5
MAX_QUESTIONS = 64
HOURS = {
    str(h): f"{(h - 1) % 12 + 1} {'AM' if h < 12 else 'PM'} ({h:02d}:00)"
    for h in range(24)
}
MINUTES = [str(m) for m in range(60)]
MONTHS = {str(m): calendar.month_name[m] for m in range(1, 13)}
DAYS = [str(d) for d in range(1, 32)]


def enabled():
    return bool(os.environ.get(KEY))


def clef():
    # Clef Flash answers System One questions through OpenRouter, at a fifth of Clef's price
    return TypeSafeClient(
        api_key=os.environ.get(KEY),
        base_url="https://openrouter.ai/api",
        model="cloudflare/clef-flash",
        timeout=30,
    )


def pick(question, options):
    if not options:
        return None
    criteria = options if isinstance(options, dict) else {o: None for o in options}
    return Choice(
        instructions=question, criteria=criteria | {NONE: "None of these fits."}
    )


def time_questions(subject):
    # Hours and minutes are read as parts so code, not the model, builds the time
    return {
        "has_end": Noul(instructions=f"Does the text state when {subject} ends?"),
        "start_hour": pick(f"In which hour of the day does {subject} start?", HOURS),
        "start_minute": pick(
            f"At which minute past the hour does {subject} start?", MINUTES
        ),
        "end_hour": pick(f"In which hour of the day does {subject} end?", HOURS),
        "end_minute": pick(
            f"At which minute past the hour does {subject} end?", MINUTES
        ),
    }


def date_questions(subject, year):
    return {
        "month": pick(f"Which month is {subject} held in?", MONTHS),
        "day": pick(f"Which day of the month is {subject} held on?", DAYS),
        "year": pick(f"Which year is {subject} held in?", [str(year), str(year + 1)]),
    }


def event_date(picks, published):
    month, day = value(picks, "month"), value(picks, "day")
    if not month or not day:
        return None
    year = int(value(picks, "year") or published.year)
    try:
        when = date(year, int(month), int(day))
        if not value(picks, "year") and when < published:
            when = when.replace(year=year + 1)
    except ValueError:
        return None
    return when


def answer(client, state, questions, **options):
    # Clef takes at most 64 questions per request
    items, nouls, choices = list(questions.items()), {}, {}
    for i in range(0, len(items), MAX_QUESTIONS):
        batch = dict(items[i : i + MAX_QUESTIONS])
        response = client.system_one(state=state, questions=batch, **options)
        nouls |= response.nouls
        choices |= response.choices
    return SimpleNamespace(nouls=nouls, choices=choices)


def with_image(state, image):
    # OpenRouter takes images as parts of a state array
    return [state, {"type": "image_url", "image_url": {"url": image}}]


def ask(client, state, questions, **options):
    questions = {k: q for k, q in questions.items() if q is not None}
    response = answer(client, state, questions, **options)
    nouls = {k: a.noul for k, a in response.nouls.items()}
    picks = {k: (a.choice, a.confidence) for k, a in response.choices.items()}
    return nouls, picks


def value(picks, key):
    choice, confidence = picks.get(key, (NONE, 0.0))
    return None if choice == NONE or confidence < MIN_CONFIDENCE else choice


def clock(picks, prefix):
    hour = value(picks, f"{prefix}_hour")
    if hour is None:
        return None
    return time(int(hour), int(value(picks, f"{prefix}_minute") or 0), tzinfo=IST)


def end_clock(nouls, picks):
    start, end = clock(picks, "start"), clock(picks, "end")
    if start and end and end > start and nouls.get("has_end", 0) >= MIN_CONFIDENCE:
        return end
    return None
