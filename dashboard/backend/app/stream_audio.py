"""Livestream audio recording (PreSonus USB 33/34 -> FLAC) for the dashboard.

stream-audio-follow.service starts/stops stream-audio-record.service with the livestream; this
module only reports its state and gives the panel a manual start/stop. The recorder writes a
small JSON state file every ~5 s (file, size, growth, arecord overruns, kernel USB errors) that
status reads, so the page never opens the capture device itself.

The PreSonus capture device is exclusive: a dashboard Board Recording (recording.py) and this
recorder cannot run together, and each refuses to start while the other is active.
"""
import json
import time
from pathlib import Path

from . import recording as recording_mod
from . import systemctl_client

REC_UNIT = "stream-audio-record.service"
RELAY_UNIT = "ffmpeg-srt-relay.service"
STATE_FILE = Path.home() / ".local/state/soundbooth/stream-audio.json"
STALE_SEC = 30


class StreamAudioError(RuntimeError):
    pass


def _active(unit: str) -> str:
    try:
        return systemctl_client.get_status(unit)["active_state"]
    except systemctl_client.SystemctlError:
        return "unknown"


def get_status() -> dict:
    unit = _active(REC_UNIT)
    live = _active(RELAY_UNIT) == "active"
    if unit == "unknown":
        return {"available": False, "live": live, "reason": "cannot query systemd"}
    recording = unit in ("active", "activating")
    out = {"available": True, "live": live, "recording": recording, "failed": unit == "failed",
           "board_recording": bool(recording_mod.get_status().get("recording"))}
    try:
        state = json.loads(STATE_FILE.read_text())
    except (OSError, ValueError):
        state = {}
    age = time.time() - float(state.get("updated") or 0)
    out.update({
        "file": state.get("file"),
        "bytes": state.get("bytes"),
        "kbps": state.get("kbps"),
        "overruns": state.get("overruns", 0),
        "usb_errors": state.get("usb_errors", 0),
        "elapsed_sec": round(time.time() - state["started"]) if recording and state.get("started") else None,
        # A recording whose monitor has gone quiet is not trustworthy even if the unit is "active".
        "stale": recording and age > STALE_SEC,
    })
    return out


def control(action: str) -> dict:
    if action not in ("start", "stop"):
        raise StreamAudioError("unknown action")
    if action == "start":
        if recording_mod.get_status().get("recording"):
            raise StreamAudioError("a Board Recording is using the PreSonus — stop it first")
        if _active(REC_UNIT) in ("active", "activating"):
            return get_status()
        try:
            systemctl_client.run_action(REC_UNIT, "start")
        except systemctl_client.SystemctlError as exc:
            raise StreamAudioError(str(exc)) from exc
        time.sleep(1.5)
        if _active(REC_UNIT) not in ("active", "activating"):
            raise StreamAudioError("recording failed to start — is the PreSonus 32SX on and connected?")
    else:
        try:
            systemctl_client.run_action(REC_UNIT, "stop")
        except systemctl_client.SystemctlError as exc:
            raise StreamAudioError(str(exc)) from exc
    return get_status()
