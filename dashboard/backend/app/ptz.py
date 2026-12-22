"""PTZ camera control for the PTZOptics PT12X over VISCA-over-TCP.

Why this exists: day-to-day camera moves/preset recall used to need PTZOptics
CMP (heavy, laggy, hard to resize). This talks VISCA directly to the camera on
TCP :5678 and keeps a list of *named* presets on our side. See
docs/dp1-desktop-cockpit-plan.md ("Camera control widget").

Protocol notes (verified against the live camera 2026-10-04 with read-only
inquiries; movement commands are covered by tests/ptz-visca-test.py against a
fake camera, not the real one):
  * TCP :5678 takes raw VISCA frames (no IP header). Replies: ACK 90 4z FF,
    completion 90 5z FF, error 90 6z ee FF, inquiry reply 90 50 ... FF.
  * Power inquiry reads 02=on, 03=standby. Commands sent in standby are
    ignored by the camera, so we refuse them with a clear message instead.
  * Power on/off (81 01 04 00 02|03 FF) verified on the real camera 2026-12-22. After power-on it
    drops off the network, then answers errors (60 02), and reads "on" after ~21 s. set_power()
    returns at once; get_status() says "waking" meanwhile.

Safety:
  * Pan/tilt/zoom "drive" commands keep moving until told to stop. A watchdog
    stops the camera DRIVE_WATCHDOG_SEC after the last drive command, so the
    frontend must keep re-sending while a button is held; a closed browser or a
    lost mouse-up cannot leave the camera panning.
  * Preset names live in a JSON file here. Saving a position to a camera slot
    overwrites whatever was there (including presets set from CMP or the phone
    app, which we cannot read back) -- callers must confirm first.
"""
from __future__ import annotations

import json
import os
import re
import socket
import threading
import time
from pathlib import Path
from typing import Optional

from .config import _parse_conf

VISCA_PORT = int(os.environ.get("PTZ_VISCA_PORT", "5678"))
CONNECT_TIMEOUT_SEC = 2.0
REPLY_TIMEOUT_SEC = 3.0
DRIVE_WATCHDOG_SEC = 1.5
PAN_SPEED_MAX = 0x18
TILT_SPEED_MAX = 0x14
ZOOM_SPEED_MAX = 7
MAX_SLOT = 254
# The widget always shows a 3x3 grid for these camera slots (the presets already
# stored on the camera / numbered 1-9 in CMP); they recall with or without a name.
GRID_SLOTS = range(1, 10)
NAME_MAX_LEN = 40

_PAN = {"left": 0x01, "right": 0x02, "none": 0x03}
_TILT = {"up": 0x01, "down": 0x02, "none": 0x03}
DIRECTIONS = {
    "up": ("none", "up"), "down": ("none", "down"),
    "left": ("left", "none"), "right": ("right", "none"),
    "upleft": ("left", "up"), "upright": ("right", "up"),
    "downleft": ("left", "down"), "downright": ("right", "down"),
    "stop": ("none", "none"),
}


class PtzError(Exception):
    """Camera unreachable, refused a command, or bad input."""


class PtzStandbyError(PtzError):
    """Camera is reachable but in standby; it would ignore commands."""


def camera_ip() -> str:
    ip = os.environ.get("PTZ_CAMERA_IP", "").strip()
    if ip:
        return ip
    conf = _parse_conf(
        Path(os.environ.get(
            "CAMERA_CONF", str(Path.home() / ".config" / "soundbooth" / "camera.conf")
        ))
    )
    ip = conf.get("CAMERA_NETWORK_IP", "").strip()
    if not ip:
        raise PtzError("camera IP not configured (CAMERA_NETWORK_IP in ~/.config/soundbooth/camera.conf)")
    return ip


def presets_path() -> Path:
    return Path(os.environ.get(
        "PTZ_PRESETS_FILE", str(Path.home() / ".config" / "soundbooth" / "ptz-presets.json")
    ))


# ---------------------------------------------------------------- VISCA I/O

def _read_frame(sock: socket.socket) -> bytes:
    buf = b""
    while not buf.endswith(b"\xff"):
        chunk = sock.recv(64)
        if not chunk:
            raise PtzError("camera closed the connection")
        buf += chunk
    return buf


# The camera tolerates only one VISCA client at a time AND never closes its end of a connection
# we close: every command on a fresh connection leaked a session on the camera until it stopped
# answering on :5678 (seen 2026-10-18 as "camera did not answer in time" after a few presets;
# `ss` showed ~10 FIN-WAIT-2 sockets to :5678, i.e. we had sent FIN and the camera never did).
# So: ONE persistent connection, used under a lock, reopened only when it breaks. Compound
# operations (status = 3 inquiries, recall = power check + command) hold the lock across the
# whole sequence, and parallel browser requests (FastAPI threads) simply queue.
_io_lock = threading.RLock()
_sock: Optional[socket.socket] = None
_rx = b""
RETRIES = 1
RETRY_DELAY_SEC = 0.3


def _drop_sock() -> None:
    global _sock, _rx
    if _sock is not None:
        try:
            _sock.close()
        except OSError:
            pass
    _sock, _rx = None, b""


def _get_sock() -> socket.socket:
    global _sock, _rx
    if _sock is None:
        try:
            _sock = socket.create_connection((camera_ip(), VISCA_PORT), timeout=CONNECT_TIMEOUT_SEC)
        except OSError as exc:
            raise PtzError(f"camera unreachable: {exc}") from exc
        _sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        _rx = b""
    return _sock


def _next_frame(sock: socket.socket) -> bytes:
    """Next complete VISCA frame (ends 0xFF); a recv may carry several frames, keep the rest."""
    global _rx
    while b"\xff" not in _rx:
        chunk = sock.recv(256)
        if not chunk:
            raise PtzError("camera closed the connection")
        _rx += chunk
    i = _rx.index(b"\xff") + 1
    frame, _rx = _rx[:i], _rx[i:]
    return frame


def _drain(sock: socket.socket) -> None:
    """Discard late ACK/completion frames from earlier commands before sending a new one."""
    global _rx
    _rx = b""
    sock.settimeout(0)
    try:
        while True:
            if not sock.recv(256):
                raise PtzError("camera closed the connection")
    except (BlockingIOError, socket.timeout):
        pass
    finally:
        sock.settimeout(REPLY_TIMEOUT_SEC)


def _visca(cmd: bytes, *, inquiry: bool = False) -> bytes:
    """Serialized, on the shared connection, with one retry (fresh connection) on failure."""
    with _io_lock:
        for attempt in range(RETRIES + 1):
            try:
                return _visca_once(cmd, inquiry=inquiry)
            except PtzError as exc:
                _drop_sock()
                transient = "did not answer" in str(exc) or "connection" in str(exc)
                if attempt >= RETRIES or not transient:
                    raise
                time.sleep(RETRY_DELAY_SEC)


def _visca_once(cmd: bytes, *, inquiry: bool = False) -> bytes:
    """Send one VISCA frame; return the reply.

    Commands: return on the ACK (or completion); an error frame raises. Inquiries return the
    90 50 ... FF payload (3-byte 90 5z FF frames are command completions, skipped).
    """
    sock = _get_sock()
    sock.settimeout(REPLY_TIMEOUT_SEC)
    try:
        _drain(sock)
        sock.sendall(cmd)
        while True:
            frame = _next_frame(sock)
            kind = frame[1] & 0xF0 if len(frame) > 1 else 0
            if kind == 0x60:
                raise PtzError(f"camera rejected command (VISCA error {frame.hex()})")
            if inquiry and kind == 0x50 and len(frame) > 3:
                return frame
            if not inquiry and kind in (0x40, 0x50):
                return frame
    except socket.timeout as exc:
        raise PtzError("camera did not answer in time") from exc
    except OSError as exc:
        raise PtzError(f"camera connection failed: {exc}") from exc


def _nibbles_to_int(data: bytes, signed: bool) -> int:
    value = 0
    for b in data:
        value = (value << 4) | (b & 0x0F)
    if signed and value >= 1 << (4 * len(data) - 1):
        value -= 1 << (4 * len(data))
    return value


def get_power() -> str:
    reply = _visca(bytes.fromhex("81090400ff"), inquiry=True)
    return {0x02: "on", 0x03: "standby", 0x04: "error"}.get(reply[2], "unknown")


def _require_on() -> None:
    if get_power() != "on":
        raise PtzStandbyError("camera is in standby (power it on first; commands are ignored in standby)")


def get_status() -> dict:
    """Never raises: the page polls this and needs to show 'unreachable' calmly."""
    with _io_lock:
        return _get_status_locked()


def _get_status_locked() -> dict:
    status = _read_status()
    if status["power"] != "on" and is_waking():
        status["waking"] = True
    return status


# ------------------------------------------------------------------ power

WAKE_TIMEOUT_SEC = 60.0  # the real camera took ~21 s
_POWER = {"on": bytes.fromhex("8101040002ff"), "standby": bytes.fromhex("8101040003ff")}
_waking_until = 0.0


def is_waking() -> bool:
    return time.monotonic() < _waking_until


def _clear_waking() -> None:
    global _waking_until
    _waking_until = 0.0


def set_power(power: str) -> dict:
    """Wake the camera or put it in standby. Callers must not allow standby while live."""
    global _waking_until
    if power not in _POWER:
        raise PtzError(f"unknown power state {power!r}")
    with _io_lock:
        if power == "on" and is_waking():
            return {"ok": True, "power": "waking"}
        if get_power() == power:
            return {"ok": True, "power": power}
        try:
            # Once, no retry: get_power() just proved the connection, and a camera that acts on
            # power-on may drop off the network before its ACK arrives.
            _visca_once(_POWER[power])
        except PtzError as exc:
            _drop_sock()
            if power != "on" or "rejected" in str(exc):
                raise
        if power == "standby":
            _clear_waking()
            return {"ok": True, "power": "standby"}
        _drop_sock()  # the camera restarts its network: this connection is dead
        _waking_until = time.monotonic() + WAKE_TIMEOUT_SEC
        return {"ok": True, "power": "waking"}


def _read_status() -> dict:
    try:
        power = get_power()
    except PtzError as exc:
        return {"reachable": False, "power": "unknown", "error": str(exc)}
    status = {"reachable": True, "power": power}
    if power == "on":
        _clear_waking()
        try:
            pt = _visca(bytes.fromhex("81090612ff"), inquiry=True)
            zm = _visca(bytes.fromhex("81090447ff"), inquiry=True)
            status.update(
                pan=_nibbles_to_int(pt[2:6], True),
                tilt=_nibbles_to_int(pt[6:10], True),
                zoom=_nibbles_to_int(zm[2:6], False),
            )
        except PtzError as exc:
            status["error"] = str(exc)
    return status


# ------------------------------------------------------------------ driving

_watchdog_lock = threading.Lock()
_watchdog: Optional[threading.Timer] = None


def _arm_watchdog() -> None:
    global _watchdog
    with _watchdog_lock:
        if _watchdog is not None:
            _watchdog.cancel()
        _watchdog = threading.Timer(DRIVE_WATCHDOG_SEC, _watchdog_stop)
        _watchdog.daemon = True
        _watchdog.start()


def _disarm_watchdog() -> None:
    global _watchdog
    with _watchdog_lock:
        if _watchdog is not None:
            _watchdog.cancel()
            _watchdog = None


def _watchdog_stop() -> None:
    try:
        _visca(bytes([0x81, 0x01, 0x06, 0x01, 0x01, 0x01, 0x03, 0x03, 0xFF]))
        _visca(bytes([0x81, 0x01, 0x04, 0x07, 0x00, 0xFF]))
    except PtzError:
        pass  # nothing more we can do; the camera also stops on its own after a bit


# Drive ordering. Requests run on a thread pool, so a stop can overtake a drive
# that is still in flight (a drive first does a power inquiry; a stop doesn't).
# The drive then lands AFTER the stop and the camera keeps going until the
# watchdog fires -- visible at high speed. Every stop bumps a generation; a
# drive that started before the latest stop is dropped instead of sent.
_drive_lock = threading.Lock()
_drive_gen = 0


def _send_drive(cmd: bytes, gen: int) -> bool:
    """Send a drive command unless a stop arrived since `gen`; arm the watchdog."""
    with _drive_lock:
        if gen != _drive_gen:
            return False
        _visca(cmd)
        _arm_watchdog()
        return True


def _send_stop(cmd: bytes) -> None:
    global _drive_gen
    with _drive_lock:
        _drive_gen += 1
        _visca(cmd)
        _disarm_watchdog()


def _clamp(value: int, lo: int, hi: int) -> int:
    return max(lo, min(hi, int(value)))


def move(direction: str, speed: int = 8) -> dict:
    if direction not in DIRECTIONS:
        raise PtzError(f"unknown direction {direction!r}")
    pan_dir, tilt_dir = DIRECTIONS[direction]
    pan_speed = _clamp(speed, 1, PAN_SPEED_MAX)
    tilt_speed = _clamp(speed, 1, TILT_SPEED_MAX)
    cmd = bytes([0x81, 0x01, 0x06, 0x01, pan_speed, tilt_speed,
                 _PAN[pan_dir], _TILT[tilt_dir], 0xFF])
    if direction == "stop":
        _send_stop(cmd)
        return {"ok": True, "direction": direction, "speed": pan_speed}
    gen = _drive_gen
    _require_on()
    sent = _send_drive(cmd, gen)
    return {"ok": True, "direction": direction, "speed": pan_speed, "dropped": not sent}


def zoom(direction: str, speed: int = 3) -> dict:
    if direction not in ("in", "out", "stop"):
        raise PtzError(f"unknown zoom direction {direction!r}")
    s = _clamp(speed, 0, ZOOM_SPEED_MAX)
    code = {"in": 0x20 | s, "out": 0x30 | s, "stop": 0x00}[direction]
    cmd = bytes([0x81, 0x01, 0x04, 0x07, code, 0xFF])
    if direction == "stop":
        _send_stop(cmd)
        return {"ok": True, "zoom": direction}
    gen = _drive_gen
    _require_on()
    sent = _send_drive(cmd, gen)
    return {"ok": True, "zoom": direction, "dropped": not sent}


ZOOM_MAX = 0x4000  # PT12X: 12x optical = position 0x0000 (wide) .. 0x4000 (tele)


def zoom_to(position: int) -> dict:
    """Zoom Direct: go to an absolute position (what the widget's slider sends)."""
    if not isinstance(position, int) or isinstance(position, bool):
        raise PtzError("zoom position must be an integer")
    p = _clamp(position, 0, ZOOM_MAX)
    with _io_lock:
        _require_on()
        _visca(bytes([0x81, 0x01, 0x04, 0x47, (p >> 12) & 0x0F, (p >> 8) & 0x0F, (p >> 4) & 0x0F, p & 0x0F, 0xFF]))
    return {"ok": True, "zoom": p}


def home() -> dict:
    _require_on()
    _visca(bytes([0x81, 0x01, 0x06, 0x04, 0xFF]))
    return {"ok": True}


# ------------------------------------------------------------------ presets

def _check_slot(slot: int) -> int:
    if not isinstance(slot, int) or isinstance(slot, bool) or not 0 <= slot <= MAX_SLOT:
        raise PtzError(f"preset slot must be 0-{MAX_SLOT}")
    return slot


def _check_name(name: str) -> str:
    name = (name or "").strip()
    if not name or len(name) > NAME_MAX_LEN or re.search(r"[\x00-\x1f\x7f]", name):
        raise PtzError(f"preset name must be 1-{NAME_MAX_LEN} printable characters")
    return name


def load_presets() -> list[dict]:
    path = presets_path()
    if not path.is_file():
        return []
    try:
        data = json.loads(path.read_text())
        items = data["presets"]
        return [{"name": str(p["name"]), "slot": int(p["slot"])} for p in items]
    except (ValueError, KeyError, TypeError) as exc:
        raise PtzError(f"preset file {path} is unreadable: {exc}") from exc


def _write_presets(presets: list[dict]) -> None:
    path = presets_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps({"presets": presets}, indent=2) + "\n")
    os.replace(tmp, path)


def recall_preset(slot: int) -> dict:
    _check_slot(slot)
    if slot not in GRID_SLOTS and not any(p["slot"] == slot for p in load_presets()):
        raise PtzError(f"slot {slot} is not in the preset grid and has no name in this app")
    with _io_lock:
        _require_on()
        _visca(bytes([0x81, 0x01, 0x04, 0x3F, 0x02, slot, 0xFF]))
    return {"ok": True, "slot": slot}


def save_preset(name: str, slot: int, *, save_position: bool, overwrite: bool = False) -> dict:
    """Name a slot; with save_position, also store the camera's CURRENT view in it.

    save_position overwrites the camera's own slot, so it requires overwrite=True
    when this app already names that slot. (A slot we have never named can still
    hold a preset set elsewhere; the caller's confirmation dialog covers that.)
    """
    name = _check_name(name)
    _check_slot(slot)
    presets = load_presets()
    existing = next((p for p in presets if p["slot"] == slot), None)
    clash = next((p for p in presets if p["name"].lower() == name.lower() and p["slot"] != slot), None)
    if clash:
        raise PtzError(f"name {name!r} is already used by slot {clash['slot']}")
    if save_position:
        if existing and not overwrite:
            raise PtzError(f"slot {slot} is already {existing['name']!r}; confirm to overwrite its saved view")
        _require_on()
        _visca(bytes([0x81, 0x01, 0x04, 0x3F, 0x01, slot, 0xFF]))
    if existing:
        existing["name"] = name
    else:
        presets.append({"name": name, "slot": slot})
    presets.sort(key=lambda p: p["slot"])
    _write_presets(presets)
    return {"ok": True, "presets": presets}


def delete_preset(slot: int) -> dict:
    """Forget the name only; the camera's slot is left as it is."""
    _check_slot(slot)
    presets = [p for p in load_presets() if p["slot"] != slot]
    _write_presets(presets)
    return {"ok": True, "presets": presets}
