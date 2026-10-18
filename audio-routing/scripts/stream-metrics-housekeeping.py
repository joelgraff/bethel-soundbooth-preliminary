#!/usr/bin/env python3
"""Keep stream/CPU metric files small: summarize raw samples, then delete old raw data.

Raw samples (~/.local/state/soundbooth/cpu-sample-*.csv, ~30 s resolution, written by
stream-cpu-sampler.sh) are summarized into ONE row per raw file in
~/.local/state/soundbooth/stream-metrics-summary.csv (kept indefinitely, ~1 line per service).
A raw file is deleted only when it has been summarized AND is older than RAW_KEEP_DAYS (so there
is time to look at the detail first); if the raw files ever exceed RAW_MAX_BYTES the oldest
summarized ones go first. A file modified in the last 10 minutes is still being written and is
never touched. Run daily by stream-metrics-housekeeping.timer; safe to run by hand.
"""
import csv
import statistics
import sys
import time
from pathlib import Path

STATE = Path.home() / ".local/state/soundbooth"
SUMMARY = STATE / "stream-metrics-summary.csv"
RAW_KEEP_DAYS = 14
RAW_MAX_BYTES = 5 * 1024 * 1024
COLS = ["file", "samples", "live_samples", "live_minutes", "capture_cpu_avg_live", "capture_cpu_p95_live",
        "capture_cpu_max_live", "capture_cpu_avg_all", "relay_cpu_avg_live", "idle_min_pct", "load1_max"]


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def summarize(path: Path) -> dict:
    rows = list(csv.DictReader(path.open()))
    live = [r for r in rows if r.get("relay_active") == "active"]

    def col(rs, k):
        return [x for x in (num(r.get(k)) for r in rs) if x is not None]

    def avg(v):
        return round(statistics.mean(v), 1) if v else ""

    def p95(v):
        return round(sorted(v)[min(len(v) - 1, int(len(v) * 0.95))], 1) if v else ""

    cl, ca = col(live, "capture_cpu_pct"), col(rows, "capture_cpu_pct")
    idle, load = col(rows, "cpu_idle_pct"), col(rows, "load1")
    return {
        "file": path.name, "samples": len(rows), "live_samples": len(live),
        "live_minutes": round(len(live) * 0.5, 1),  # ~30 s per sample
        "capture_cpu_avg_live": avg(cl), "capture_cpu_p95_live": p95(cl),
        "capture_cpu_max_live": round(max(cl), 1) if cl else "",
        "capture_cpu_avg_all": avg(ca),
        "relay_cpu_avg_live": avg(col(live, "relay_ffmpeg_cpu_pct")),
        "idle_min_pct": round(min(idle), 1) if idle else "", "load1_max": round(max(load), 2) if load else "",
    }


def main() -> int:
    now = time.time()
    guard = 0 if "--now" in sys.argv else 600  # --now: summarize a file just finished (the sampler calls it)
    done = set()
    if SUMMARY.exists():
        done = {r["file"] for r in csv.DictReader(SUMMARY.open())}
    raws = sorted(STATE.glob("cpu-sample-*.csv"), key=lambda p: p.stat().st_mtime)
    new = []
    for p in raws:
        if p.name in done or now - p.stat().st_mtime < guard:
            continue
        new.append(summarize(p))
        done.add(p.name)
    if new:
        first = not SUMMARY.exists()
        with SUMMARY.open("a", newline="") as f:
            w = csv.DictWriter(f, fieldnames=COLS)
            if first:
                w.writeheader()
            w.writerows(new)
        print(f"summarized {len(new)} file(s)")
    removable = [p for p in raws if p.name in done and now - p.stat().st_mtime > guard]
    size = sum(p.stat().st_size for p in raws)
    for p in removable:  # oldest first
        too_old = now - p.stat().st_mtime > RAW_KEEP_DAYS * 86400
        if too_old or size > RAW_MAX_BYTES:
            size -= p.stat().st_size
            p.unlink()
            print(f"deleted {p.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
