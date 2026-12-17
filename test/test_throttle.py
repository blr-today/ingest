from types import SimpleNamespace

from src.common import throttle
from src.common.throttle import Throttled


class Clock:
    def __init__(self):
        self.now, self.slept = 100.0, []

    def monotonic(self):
        return self.now

    def sleep(self, s):
        self.slept.append(round(s, 2))
        self.now += s


def session(*replies):
    replies = list(replies)
    return SimpleNamespace(get=lambda url, **kw: replies.pop(0))


def reply(status=200, cached=False, retry_after=None):
    headers = {"retry-after": retry_after} if retry_after else {}
    return SimpleNamespace(status_code=status, from_cache=cached, headers=headers)


def test_live_requests_are_spaced(monkeypatch):
    clock = Clock()
    monkeypatch.setattr(throttle, "time", clock)
    t = Throttled(session(reply(), reply()), delay=2)
    t.get("a"), t.get("b")
    assert clock.slept == [0.0, 2.0]


def test_cached_responses_do_not_wait(monkeypatch):
    clock = Clock()
    monkeypatch.setattr(throttle, "time", clock)
    t = Throttled(session(reply(cached=True), reply(cached=True)), delay=2)
    t.get("a"), t.get("b")
    assert clock.slept == [0.0, 0.0]


def test_429_waits_retry_after_then_retries(monkeypatch):
    clock = Clock()
    monkeypatch.setattr(throttle, "time", clock)
    t = Throttled(session(reply(429, retry_after="5"), reply()), delay=0)
    assert t.get("a").status_code == 200
    assert 5.0 in clock.slept


def test_429_gives_up_after_tries(monkeypatch):
    monkeypatch.setattr(throttle, "time", Clock())
    t = Throttled(session(*[reply(429, retry_after="999")] * 3), delay=0, tries=3)
    assert t.get("a").status_code == 429
