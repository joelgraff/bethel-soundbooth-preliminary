"""Wraps `soundbooth-health.sh --json` (the flag already exists in that
script — audio-routing/scripts/soundbooth-health.sh — no changes needed
there).

Shared cache (2026-12-15): one run takes ~4.7 s wall / ~1.7 CPU-s and spawns
~300 processes. Every open dashboard page polls /api/health (8 s main page,
15 s widgets), and each poll used to start its own run, so the script ran
nonstop, often two at once: the dashboard service sat at ~74% of a core plus
~18% in the user systemd manager answering its systemctl calls, around the
clock. Now all clients share one result: at most one run at a time, reused
for HEALTH_MAX_AGE_SEC after it finishes; concurrent requests wait for the
run in progress instead of starting another. invalidate_health_cache() (called
after any dashboard write action) makes the next request run fresh, so the
"restart, then reload health" pattern in the UI still shows the new state.
"""
from __future__ import annotations

import json
import os
import subprocess
import threading
import time
from pathlib import Path


class HealthCheckError(RuntimeError):
    pass


HEALTH_MAX_AGE_SEC = float(os.environ.get("DASHBOARD_HEALTH_MAX_AGE_SEC", "10"))


def get_health_status(health_script: Path, timeout: int = 30) -> dict:
    if not health_script.is_file():
        raise HealthCheckError(f"health script not found: {health_script}")
    try:
        proc = subprocess.run(
            [str(health_script), "--json"],
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as exc:
        raise HealthCheckError("soundbooth-health.sh --json timed out") from exc

    # Exit code is 0/1/2 for fail/warn/pass counts (see the script), not an
    # error signal — only a missing/unparsable payload is a real failure here.
    try:
        payload = json.loads(proc.stdout)
    except json.JSONDecodeError as exc:
        raise HealthCheckError(
            f"could not parse health output: {proc.stdout[:200]!r}"
        ) from exc
    return payload


class _HealthCache:
    """Single-flight cache. Errors are cached too (same max age), so a broken
    script is not hammered by every poller."""

    def __init__(self, runner=get_health_status, clock=time.monotonic):
        self._runner = runner
        self._clock = clock
        self._cond = threading.Condition()
        self._running = False
        self._have = False
        self._value: dict | None = None
        self._error: BaseException | None = None
        self._finished = 0.0
        # Bumped by invalidate(); a result only counts if its run started in the
        # current generation (timestamps can tie on a coarse clock).
        self._gen = 0
        self._run_gen = -1

    def invalidate(self) -> None:
        with self._cond:
            self._gen += 1

    def get(self, health_script: Path, max_age: float = HEALTH_MAX_AGE_SEC) -> dict:
        with self._cond:
            while True:
                fresh = (
                    self._have
                    and self._run_gen == self._gen
                    and self._clock() - self._finished < max_age
                )
                if fresh:
                    if self._error is not None:
                        raise self._error
                    return self._value  # type: ignore[return-value]
                if not self._running:
                    self._running = True
                    gen = self._gen
                    break
                # A run is in progress: wait for it, then re-check (it may
                # predate an invalidate(), in which case we start a new one).
                self._cond.wait()

        value: dict | None = None
        error: BaseException | None = None
        try:
            value = self._runner(health_script)
        except BaseException as exc:  # noqa: BLE001 — cached and re-raised to every caller
            error = exc
        with self._cond:
            self._value, self._error = value, error
            self._run_gen, self._finished = gen, self._clock()
            self._have = True
            self._running = False
            self._cond.notify_all()
        if error is not None:
            raise error
        return value  # type: ignore[return-value]


_cache = _HealthCache()


def get_health_status_cached(health_script: Path) -> dict:
    return _cache.get(health_script)


def invalidate_health_cache() -> None:
    _cache.invalidate()
