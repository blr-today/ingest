import time


# Space out live requests to one site and back off on 429; cached responses pass straight through
class Throttled:
    def __init__(self, session, delay=2.0, tries=3, max_wait=60):
        self.session, self.delay, self.tries, self.max_wait = session, delay, tries, max_wait
        self.last = 0.0

    def get(self, url, **kwargs):
        for attempt in range(1, self.tries + 1):
            time.sleep(max(0.0, self.last + self.delay - time.monotonic()))
            r = self.session.get(url, **kwargs)
            if not getattr(r, "from_cache", False):
                self.last = time.monotonic()
            if r.status_code != 429 or attempt == self.tries:
                return r
            try:
                wait = float(r.headers.get("retry-after") or 0)
            except ValueError:
                wait = 0
            time.sleep(min(wait or 10 * attempt, self.max_wait))
        return r
