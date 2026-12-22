"""Thin, safe wrapper around `systemctl --user` / `journalctl --user`.

Every call here takes a unit name that the caller must have already checked
against units.check_action_allowed() — this module does not itself consult
the manifest, on purpose, so it stays a dumb, auditable last mile. Always
invoked as an argv list (never shell=True) so a unit name can't inject shell
syntax even if validation upstream were ever buggy.
"""
from __future__ import annotations

import subprocess
import time


class SystemctlError(RuntimeError):
    pass


def _run(argv: list[str], timeout: int = 15) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(
            argv, capture_output=True, text=True, timeout=timeout, check=False
        )
    except FileNotFoundError as exc:
        raise SystemctlError(f"command not found: {argv[0]}") from exc
    except subprocess.TimeoutExpired as exc:
        raise SystemctlError(f"timed out: {' '.join(argv)}") from exc


def get_status(unit: str) -> dict:
    proc = _run(
        [
            "systemctl",
            "--user",
            "show",
            unit,
            "--property=ActiveState,SubState,Result",
        ]
    )
    props: dict[str, str] = {}
    for line in proc.stdout.splitlines():
        if "=" in line:
            k, _, v = line.partition("=")
            props[k] = v
    return {
        "active_state": props.get("ActiveState", "unknown"),
        "sub_state": props.get("SubState", "unknown"),
        "result": props.get("Result", "unknown"),
    }


# Short-lived status cache for the pollers (preview tiles, services list). Every open page asks about the
# same few units once a second, and each `systemctl show` costs a process plus ~3.4 ms of CPU in the user
# systemd manager: 34 a second kept it at ~16% of a core around the clock (2026-12-21). Anything that acts
# on a state (start/stop guards, results after an action) keeps using get_status(), which is always fresh.
STATUS_CACHE_SEC = 2.0
_status_cache: dict[str, tuple[float, dict]] = {}
_status_gen = 0  # bumped by clear_status_cache(); a read that began before the bump is not stored


def get_status_cached(unit: str) -> dict:
    hit = _status_cache.get(unit)
    if hit and time.monotonic() - hit[0] < STATUS_CACHE_SEC:
        return dict(hit[1])
    gen = _status_gen
    status = get_status(unit)
    if gen == _status_gen:
        _status_cache[unit] = (time.monotonic(), dict(status))
    return status


def clear_status_cache() -> None:
    global _status_gen
    _status_gen += 1
    _status_cache.clear()


def run_action(unit: str, action: str) -> None:
    """action must already be validated (restart|start|stop) by the caller."""
    try:
        proc = _run(["systemctl", "--user", action, unit], timeout=30)
    finally:
        clear_status_cache()
    if proc.returncode != 0:
        raise SystemctlError(
            f"systemctl --user {action} {unit} failed: {proc.stderr.strip()}"
        )


def tail_journal(unit: str, lines: int = 50) -> list[str]:
    lines = max(1, min(int(lines), 200))
    proc = _run(
        [
            "journalctl",
            "--user",
            "-u",
            unit,
            "-n",
            str(lines),
            "--no-pager",
            "-o",
            "short-iso",
        ],
        timeout=15,
    )
    if proc.returncode != 0:
        raise SystemctlError(f"journalctl for {unit} failed: {proc.stderr.strip()}")
    return proc.stdout.splitlines()
