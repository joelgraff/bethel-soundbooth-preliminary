#!/usr/bin/env python3
"""Tests for the shared /api/health cache (app/health.py _HealthCache): reuse within max age,
single-flight under concurrent callers, invalidate() after write actions, cached errors.
Fake runner + fake clock, never runs the real health script. exit 0 = pass.
Run: .venv/bin/python tests/health-cache-test.py   (from dashboard/backend)"""
import sys
import threading
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from app.health import HealthCheckError, _HealthCache  # noqa: E402

FAILED = 0


def check(label, cond):
    global FAILED
    print(("  ok   - " if cond else "  FAIL - ") + label)
    FAILED += not cond


class Clock:
    t = 1000.0

    def __call__(self):
        return self.t


S = Path("/fake/soundbooth-health.sh")

# 1. reuse within max age, rerun after it
clock = Clock()
calls = []
c = _HealthCache(runner=lambda p: calls.append(p) or {"n": len(calls)}, clock=clock)
check("first call runs", c.get(S, max_age=10) == {"n": 1})
clock.t += 5
check("within max age reuses result", c.get(S, max_age=10) == {"n": 1} and len(calls) == 1)
clock.t += 6
check("after max age runs again", c.get(S, max_age=10) == {"n": 2})

# 2. invalidate forces a fresh run
c.invalidate()
check("after invalidate runs fresh", c.get(S, max_age=10) == {"n": 3})
check("and then reuses again", c.get(S, max_age=10) == {"n": 3})

# 3. errors are cached (not hammered) and re-raised
clock = Clock()
err_calls = []


def failing(p):
    err_calls.append(1)
    raise HealthCheckError("boom")


c = _HealthCache(runner=failing, clock=clock)
for _ in range(3):
    try:
        c.get(S, max_age=10)
        check("error raised", False)
    except HealthCheckError:
        pass
check("failing script ran once for 3 calls", len(err_calls) == 1)

# 4. single flight: 8 concurrent callers -> one run (real clock, slow runner)
gate = threading.Event()
runs = []


def slow(p):
    runs.append(1)
    gate.wait(5)
    return {"ok": True}


c = _HealthCache(runner=slow)
results = []
threads = [threading.Thread(target=lambda: results.append(c.get(S, max_age=10))) for _ in range(8)]
for t in threads:
    t.start()
time.sleep(0.3)
gate.set()
for t in threads:
    t.join(5)
check("8 concurrent callers share 1 run", len(runs) == 1 and len(results) == 8)

# 5. invalidate during a run: a waiter must not accept the pre-invalidate result
gate2 = threading.Event()
runs2 = []


def slow2(p):
    runs2.append(1)
    if len(runs2) == 1:
        gate2.wait(5)
    return {"run": len(runs2)}


c = _HealthCache(runner=slow2)
first = []
t1 = threading.Thread(target=lambda: first.append(c.get(S, max_age=10)))
t1.start()
time.sleep(0.2)          # run 1 in flight
c.invalidate()           # e.g. a restart happened meanwhile
second = []
t2 = threading.Thread(target=lambda: second.append(c.get(S, max_age=10)))
t2.start()
time.sleep(0.2)
gate2.set()
t1.join(5)
t2.join(5)
check("caller after invalidate gets a post-invalidate run", second == [{"run": 2}] and len(runs2) == 2)

print("PASS" if not FAILED else f"{FAILED} FAILED")
sys.exit(1 if FAILED else 0)
