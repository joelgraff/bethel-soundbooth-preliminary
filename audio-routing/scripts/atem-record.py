#!/usr/bin/env python3
"""ATEM Mini Extreme disk recording: follow the livestream, or control it by hand.

  atem-record.py follow           daemon (atem-record-follow.service): record whenever the
                                  livestream relay is live
  atem-record.py status           print recording / disk state
  atem-record.py start [NAME]     set the filename (default "Service YYYY-MM-DD") and record
  atem-record.py stop             stop recording

Policy (operator, 2026-10-11): "record when the stream is live" — everyone forgets the button.
- ffmpeg-srt-relay.service active (by any route: schedule, dashboard, start-live-stream.sh)
  -> name the file "Service YYYY-MM-DD" and start recording.
- Relay inactive for STOP_GRACE (default 120 s) -> stop, so a brief Subsplash reconnect (the
  relay restarting) does not split the recording.
- Only recordings this follower started (or adopted while the stream was live) are stopped; a
  recording someone starts by hand while the stream is off is left alone.
- State + last seen ATEM status: ~/.local/state/soundbooth/atem-record.json (read by the health
  check and the dashboard).

Talks to the ATEM over Ethernet (ATEM_NETWORK_IP in ~/.config/soundbooth/atem.conf) and falls
back to the ATEM's own USB network link (cdc_ncm interface; the ATEM is the other end of a /30),
so it keeps working if the Ethernet drops. Library: pyatem (OpenSwitcher), in a private venv
(~/.local/share/soundbooth/atem-venv, audio-routing/atem/requirements.txt).
"""
import ipaddress
import json
import logging
import os
import signal
import subprocess
import sys
import threading
import time
from datetime import datetime
from pathlib import Path

VENV_PY = Path.home() / ".local/share/soundbooth/atem-venv/bin/python"
try:
    from pyatem.command import RecorderStatusCommand, RecordingSettingsSetCommand
    from pyatem.protocol import AtemProtocol
except ImportError:
    if VENV_PY.exists() and Path(sys.executable) != VENV_PY:
        os.execv(str(VENV_PY), [str(VENV_PY), *sys.argv])
    sys.exit("atem-record: pyatem not installed (run install-soundbooth-system.sh)")

RELAY_UNIT = os.environ.get("ATEM_RECORD_RELAY_UNIT", "ffmpeg-srt-relay.service")
NAME_OVERRIDE = os.environ.get("ATEM_RECORD_NAME")  # tests only
STOP_GRACE = int(os.environ.get("ATEM_RECORD_STOP_GRACE_SEC", "120"))
START_AFTER = int(os.environ.get("ATEM_RECORD_START_AFTER_SEC", "5"))
RETRY_START_SEC = 60
# 2026-10-18: after 7 days the follower's ATEM session went stale -- it kept reporting the ATEM's old
# state (recording False, old filename) and its start commands did nothing, so the stream went live with
# no recording. A fresh connection worked. Defences: reconnect when a start did not take effect, and
# refresh an idle session periodically.
RECONNECT_AFTER_FAILED_STARTS = 2
MAX_SESSION_IDLE_AGE = 4 * 3600
DECIDE_EVERY = 5
STATE_FILE = Path.home() / ".local/state/soundbooth/atem-record.json"
CONF = Path.home() / ".config/soundbooth/atem.conf"


def log(msg):
    print(f"atem-record: {msg}", flush=True)


def conf_ip():
    try:
        for line in CONF.read_text().splitlines():
            if line.startswith("ATEM_NETWORK_IP="):
                return line.split("=", 1)[1].strip().strip("'\"") or None
    except OSError:
        pass
    return None


def usb_link_ip():
    """The ATEM's address on its USB network link (cdc_ncm, a /30: the other host address)."""
    for dev in Path("/sys/class/net").iterdir():
        try:
            if Path(os.path.realpath(dev / "device/driver")).name != "cdc_ncm":
                continue
        except OSError:
            continue
        out = subprocess.run(["ip", "-4", "-o", "addr", "show", dev.name],
                             capture_output=True, text=True).stdout.split()
        if "inet" in out:
            iface = ipaddress.ip_interface(out[out.index("inet") + 1])
            hosts = [h for h in iface.network.hosts() if h != iface.ip]
            if hosts:
                return str(hosts[0])
    return None


def candidates():
    return [ip for ip in (os.environ.get("ATEM_IP") or conf_ip(), usb_link_ip()) if ip]


_CLOSE_MSG = "closed by atem-record"


class _DropCloseNoise(logging.Filter):
    def filter(self, record):
        return _CLOSE_MSG not in record.getMessage()


logging.getLogger("UdpTransport").addFilter(_DropCloseNoise())


def close_atem(a):
    """Release everything an AtemProtocol holds. pyatem has no close(): each UdpProtocol opens a UDP
    socket, a socketpair (its wake-up queue) and an "atem-udp" thread that never exits. Nothing released
    them: with the ATEM off every connect() attempt leaked 3 sockets + 1 thread, and the follower died
    with "Too many open files" every ~2 h (2026-11-08..17, 10-13x/day).
    Stop the thread via pyatem's own exit path (a send that raises OSError makes _udp_thread return),
    wake it through its queue, then close the three sockets. This also ends a Reader blocked on it."""
    if a is None:
        return
    t = getattr(a, "transport", None)
    if t is None:
        return
    th = getattr(t, "thread", None)
    q = getattr(t, "thread_queue", None)
    if th is not None and th.is_alive() and q is not None:
        def _stop(_packet):
            raise OSError(_CLOSE_MSG)
        t._send_packet_low = _stop
        try:
            q.put(None)
        except OSError:
            pass
        th.join(timeout=2)
    for sk in (getattr(t, "sock", None), getattr(q, "_putsocket", None), getattr(q, "_getsocket", None)):
        if sk is not None:
            try:
                sk.close()
            except OSError:
                pass
    # A Reader blocked in a.loop() waits on thread_recv_queue: pyatem's exit path queued a None for it.


def connect(timeout=8):
    """Connect to the first reachable ATEM address; return the protocol with state loaded."""
    for ip in candidates():
        a = AtemProtocol(ip)
        a.connect()
        t0 = time.time()
        # loop() blocks until a packet arrives, so the deadline below can never fire on a silent
        # ATEM (2026-10-25: follower hung forever at boot, state file went stale, widget disabled).
        # SIGALRM breaks the wait.
        signal.signal(signal.SIGALRM, _connect_timeout)
        signal.alarm(timeout + 2)
        try:
            while time.time() - t0 < timeout:
                a.loop()
                if a.connected and "recording-status" in a.mixerstate:
                    a.atem_ip = ip
                    return a
        except TimeoutError:
            pass
        finally:
            signal.alarm(0)
        close_atem(a)
        log(f"no answer from {ip}")
    return None


def _connect_timeout(signum, frame):
    raise TimeoutError("ATEM connect timed out")


def one(value):
    """pyatem keeps indexed fields as {index: field}; take the first."""
    if isinstance(value, dict):
        return next(iter(value.values()), None)
    return value


def snapshot(a):
    st = a.mixerstate.get("recording-status")
    disk = one(a.mixerstate.get("recording-disk"))
    settings = a.mixerstate.get("recording-settings")
    return {
        "recording": bool(st and st.is_recording),
        "disk": getattr(disk, "volumename", None),
        "disk_hours_left": round(st.time_available / 3600, 1) if st and st.time_available else None,
        "filename": getattr(settings, "filename", None),
        "via": getattr(a, "atem_ip", None),
    }


def load_state():
    try:
        return json.loads(STATE_FILE.read_text())
    except (OSError, ValueError):
        return {}


def save_state(state):
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    tmp = STATE_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(state, indent=2) + "\n")
    tmp.replace(STATE_FILE)


def default_name():
    return NAME_OVERRIDE or datetime.now().strftime("Service %Y-%m-%d")


def send_start(a, name):
    a.send_commands([RecordingSettingsSetCommand(filename=name)])
    a.send_commands([RecorderStatusCommand(True)])


def send_stop(a):
    a.send_commands([RecorderStatusCommand(False)])


def relay_live():
    return subprocess.run(["systemctl", "--user", "is-active", "--quiet", RELAY_UNIT]).returncode == 0


def settle(a, seconds):
    t0 = time.time()
    while time.time() - t0 < seconds:
        a.loop()


class Reader(threading.Thread):
    """Runs pyatem's blocking receive loop. protocol.loop() waits for the next packet, and an idle
    ATEM sends none, so the follower's decisions must not live in the same loop (2026-10-11: with
    nothing recording it never got to the "stream is live -> start" check)."""

    def __init__(self, atem):
        super().__init__(daemon=True)
        self.atem = atem
        self.alive = True
        self.closing = False  # set before close_atem() so the expected socket error isn't logged

    def run(self):
        try:
            while self.atem.connected:
                self.atem.loop()
        except Exception as exc:  # protocol corruption etc.: drop the link, main loop reconnects
            if not self.closing:
                log(f"reader error: {exc!r}")
        self.alive = False


def follow():
    state = load_state()
    a = None
    reader = None
    live_since = None
    last_live = 0.0
    last_start_try = 0.0
    warned_no_disk = False
    connected_at = 0.0
    failed_starts = 0
    log(f"following {RELAY_UNIT}; stop {STOP_GRACE}s after it ends")
    while True:
        if a is None or reader is None or not reader.alive or not a.connected:
            # Close the previous session first (deliberate refresh, failed starts, dropped link): it used to
            # be abandoned with its socket open and its Reader thread still running on it.
            if reader is not None:
                reader.closing = True
            close_atem(a)
            a, reader = None, None
            a = connect()
            if a is None:
                state.update({"atem": "unreachable", "updated": time.time()})
                save_state(state)
                time.sleep(10)
                continue
            log(f"connected via {a.atem_ip}")
            reader = Reader(a)
            reader.start()
            connected_at = time.time()
            failed_starts = 0
        time.sleep(DECIDE_EVERY)
        now = time.time()

        snap = snapshot(a)
        live = relay_live()
        if live and snap["recording"]:
            failed_starts = 0
        if live:
            last_live = now
            live_since = live_since or now
        else:
            live_since = None

        if live and snap["recording"] and not state.get("owned"):
            state["owned"] = True  # adopt: recording during a live stream follows the stream
            log("recording already running while live — adopting it")
        if live and not snap["recording"] and now - live_since >= START_AFTER \
                and now - last_start_try >= RETRY_START_SEC:
            last_start_try = now
            if not snap["disk"]:
                if not warned_no_disk:
                    log("WARNING: stream is live but the ATEM has no recording disk")
                    warned_no_disk = True
            else:
                if last_start_try and failed_starts >= RECONNECT_AFTER_FAILED_STARTS - 1 and state.get("owned"):
                    # The previous attempt(s) did not make the ATEM record: our session is probably stale.
                    log(f"{failed_starts + 1} start attempts without a recording -> reconnecting")
                    reader.alive = False  # main loop reconnects on the next pass
                    last_start_try = 0.0
                    continue
                name = default_name()
                log(f"stream live -> start recording '{name}' on {snap['disk']}")
                send_start(a, name)
                failed_starts += 1
                state.update({"owned": True, "started": now, "name": name})
        if not live and snap["recording"] and state.get("owned") and now - last_live >= STOP_GRACE:
            log(f"stream ended {int(now - last_live)}s ago -> stop recording")
            send_stop(a)
            state.update({"owned": False, "stopped": now})
        if not snap["recording"] and state.get("owned") and not live and now - last_live >= STOP_GRACE:
            state["owned"] = False  # stopped elsewhere; nothing of ours to stop
        if snap["disk"]:
            warned_no_disk = False
        if not live and not snap["recording"] and now - connected_at > MAX_SESSION_IDLE_AGE:
            log("idle session is old -> reconnecting to keep the ATEM view fresh")
            reader.alive = False

        state.update({"atem": "ok", "live": live, **snap, "updated": now})
        save_state(state)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    if cmd == "follow":
        follow()
        return 0
    a = connect()
    if a is None:
        print("ATEM not reachable at " + (", ".join(candidates()) or "no configured address"))
        return 1
    if cmd == "start":
        name = sys.argv[2] if len(sys.argv) > 2 else default_name()
        send_start(a, name)
        settle(a, 4)
    elif cmd == "stop":
        send_stop(a)
        settle(a, 4)
    elif cmd != "status":
        print(__doc__)
        return 2
    print(json.dumps(snapshot(a), indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
