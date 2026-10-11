"""ATEM record-to-disk status for the dashboard.

Read-only: atem-record-follow.service (audio-routing/scripts/atem-record.py) owns the ATEM
connection and writes its last view of the recorder to a small JSON file every ~5 s. The
dashboard just reads that file, so the page never opens its own ATEM session.
"""
import json
import time
from pathlib import Path

STATE_FILE = Path.home() / ".local/state/soundbooth/atem-record.json"
STALE_SEC = 30


def get_status() -> dict:
    try:
        state = json.loads(STATE_FILE.read_text())
    except (OSError, ValueError):
        return {"available": False, "reason": "recording follower not running (atem-record-follow.service)"}
    age = time.time() - float(state.get("updated") or 0)
    if age > STALE_SEC:
        return {"available": False, "reason": f"no update from the recording follower for {age:.0f}s"}
    if state.get("atem") != "ok":
        return {"available": False, "reason": "ATEM not reachable"}
    return {
        "available": True,
        "recording": bool(state.get("recording")),
        "live": bool(state.get("live")),
        "disk": state.get("disk"),
        "disk_hours_left": state.get("disk_hours_left"),
        "filename": state.get("filename"),
        "automatic": bool(state.get("owned")),
    }
