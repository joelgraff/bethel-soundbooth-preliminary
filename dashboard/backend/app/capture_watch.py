"""Capture-pipeline alert for the dashboard / livestream widget.

ffmpeg-capture-watch.sh (the always-on watchdog for ffmpeg-capture.service) writes a small JSON
state file every poll (~35 s): level ok | warn | fail | idle and a volunteer-facing message. It
auto-restarts the capture on an audio wedge (ATEM ALSA xruns → clicking on stream + back TV),
stalled encoder output or frozen input video; "warn" stays up for ~15 min after an auto-restart.

This module only reads that file. A stale file means the watchdog itself is down — reported as
"warn" so the banner says protection is off rather than silently showing nothing.
"""
import json
import time
from pathlib import Path

STATE_FILE = Path.home() / ".local/state/soundbooth/capture-watch.json"
STALE_SEC = 150  # watchdog writes every POLL (30 s) + sample (5 s); allow a few missed polls


def get_status() -> dict:
    try:
        data = json.loads(STATE_FILE.read_text())
    except FileNotFoundError:
        return {"level": "warn", "message": "Feed watchdog has not reported yet (ffmpeg-capture-watch)", "stale": True}
    except (OSError, ValueError) as exc:
        return {"level": "warn", "message": f"Feed watchdog state unreadable: {exc}", "stale": True}
    age = time.time() - float(data.get("ts", 0))
    data["age_sec"] = round(age)
    data["stale"] = age > STALE_SEC
    if data["stale"]:
        data["level"] = "warn"
        data["message"] = (f"Feed watchdog not reporting for {round(age)} s — auto-restart protection may be off "
                           "(systemctl --user status ffmpeg-capture-watch)")
    return data
