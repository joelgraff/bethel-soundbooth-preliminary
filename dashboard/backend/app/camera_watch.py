"""Camera-loss banner for the livestream widget.

livestream-camera-watch.sh writes ~/.local/state/soundbooth/camera-watch.json every poll (~15 s):
level ok | fail | idle and a volunteer-facing message. "fail" = the camera stopped delivering video
while the stream is live and the watcher is KEEPING the stream running (the first 2 h of a live
session: Subsplash can't restart an ended event), so the operator should switch the ATEM to slides
or the placard.

This module only reads that file. A stale file while it last said "fail" is reported as "warn"
(the watcher stopped reporting); a stale file otherwise is hidden (the watcher may simply not have
written yet since boot, and the capture banner already covers a dead pipeline).
"""
import json
import time
from pathlib import Path

STATE_FILE = Path.home() / ".local/state/soundbooth/camera-watch.json"
STALE_SEC = 120  # poll 15 s + RTSP probe up to 6 s; allow several missed polls


def get_status() -> dict:
    try:
        data = json.loads(STATE_FILE.read_text())
    except FileNotFoundError:
        return {"level": "idle", "message": "", "stale": True}
    except (OSError, ValueError) as exc:
        return {"level": "idle", "message": f"camera-watch state unreadable: {exc}", "stale": True}
    age = time.time() - float(data.get("ts", 0))
    data["age_sec"] = round(age)
    data["stale"] = age > STALE_SEC
    if data["stale"]:
        if data.get("level") == "fail":
            data["level"] = "warn"
            data["message"] = (f"Camera watch not reporting for {round(age)} s (last: camera lost). "
                               "Check the program picture yourself.")
        else:
            data["level"] = "idle"
    return data
