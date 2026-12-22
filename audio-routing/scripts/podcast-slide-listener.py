#!/usr/bin/env python3
"""podcast-slide-listener.py — log every FreeShow output change with a PC-clock timestamp.

The sermon podcast prep job (podcast-prep.py) reads the log to find when the sermon's first slide went up.
FreeShow keeps no slide history (only a show's last-used time), so this has to run during the service.

How: FreeShow's RemoteShow server (port 5510, already on for phone slide control, PIN in FreeShow's
settings.json) pushes an "OUT" message (show id + slide index) to connected remote clients on every
output change (read from FreeShow 1.6.1's code, 2026-12-13). This is a minimal socket.io client over
HTTP long-polling, standard library only. It only listens: it sends the PIN and answers pings, nothing
that changes FreeShow. Its API/ControlShow stay off.

Log: ~/.local/state/soundbooth/podcast/slides/YYYY-MM-DD.jsonl, one line per change:
    {"t": <epoch>, "show": "<id>", "name": "<show name>", "category": "converted", "slide": 0, "layout": "<id>"}
    {"t": <epoch>, "show": null, "slide": null}                     (output cleared)
plus {"t": ..., "event": "connected"|"project", ...} lines. Logs older than 120 days are deleted.

Env: PODCAST_FREESHOW_URL (default http://127.0.0.1:5510), PODCAST_FREESHOW_SETTINGS (settings.json path),
PODCAST_STATE_DIR, PODCAST_LISTENER_ONCE=1 (exit after the first OUT; for tests).
"""
import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path

URL = os.environ.get("PODCAST_FREESHOW_URL", "http://127.0.0.1:5510").rstrip("/")
SETTINGS = Path(os.environ.get("PODCAST_FREESHOW_SETTINGS", Path.home() / ".config/freeshow/settings.json"))
STATE = Path(os.environ.get("PODCAST_STATE_DIR", Path.home() / ".local/state/soundbooth/podcast"))
LOG_DIR = STATE / "slides"
ONCE = os.environ.get("PODCAST_LISTENER_ONCE") == "1"
KEEP_DAYS = 120


def log(msg):
    print(f"podcast-slide-listener: {msg}", flush=True)


def pin():
    try:
        return json.loads(SETTINGS.read_text())["serverData"]["remote"]["password"]
    except (OSError, ValueError, KeyError, TypeError):
        return ""


def record(entry):
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    day = datetime.fromtimestamp(entry["t"]).strftime("%Y-%m-%d")
    with open(LOG_DIR / f"{day}.jsonl", "a") as f:
        f.write(json.dumps(entry) + "\n")


def prune():
    cutoff = time.time() - KEEP_DAYS * 86400
    for p in LOG_DIR.glob("*.jsonl"):
        if p.stat().st_mtime < cutoff:
            p.unlink(missing_ok=True)


class Session:
    """socket.io v4 (Engine.IO 4) over HTTP long-polling."""

    def __init__(self):
        base = f"{URL}/socket.io/?EIO=4&transport=polling"
        hs = self._get(base)
        if not hs.startswith("0"):
            raise ConnectionError(f"unexpected handshake {hs[:60]!r}")
        self.url = f"{base}&sid={json.loads(hs[1:])['sid']}"
        self._pending = []
        self.id = None
        self._post("40")                      # connect to the default namespace
        # The connect ack ("40{"sid": ...}") carries this client's socket id. Every message must carry it as
        # "id", the way FreeShow's own remote does: the server does not add it. Without it FreeShow never
        # marks this connection as past the PIN, and because this listener is the first remote to connect
        # after FreeShow starts, FreeShow 1.6.7 then withholds the project list from every phone (its
        # untargeted sends check the first connection's PIN state). Found 2026-12-20.
        for _ in range(5):
            for pkt in self._get(self.url).split("\x1e"):
                if pkt.startswith("40"):
                    self.id = json.loads(pkt[2:] or "{}").get("sid")
                else:
                    self._pending.append(pkt)
            if self.id:
                return
        raise ConnectionError("no socket.io connect ack")

    @staticmethod
    def _get(url):
        with urllib.request.urlopen(url, timeout=60) as r:
            return r.read().decode("utf-8", "replace")

    def _post(self, body):
        req = urllib.request.Request(self.url, body.encode(),
                                     {"Content-Type": "text/plain;charset=UTF-8"})
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.read()

    def emit(self, event, data):
        self._post("42" + json.dumps([event, {"id": self.id, **data}]))

    def packets(self):
        """Block until the server has something (it holds the request up to its ping interval)."""
        if self._pending:
            batch, self._pending = self._pending, []
        else:
            batch = self._get(self.url).split("\x1e")
        for pkt in batch:
            if pkt == "2":
                self._post("3")               # ping -> pong
            elif pkt.startswith("1"):
                raise ConnectionError("server closed the session")
            elif pkt.startswith("42"):
                try:
                    yield json.loads(pkt[2:])
                except ValueError:
                    continue


def run_session(last):
    s = Session()
    s.emit("REMOTE", {"channel": "ACCESS", "data": pin()})
    record({"t": time.time(), "event": "connected"})
    log("connected to FreeShow RemoteShow")
    last["quiet"] = False
    while True:
        for ev in s.packets():
            if len(ev) < 2 or not isinstance(ev[1], dict):
                continue
            msg = ev[1]
            ch, data = msg.get("channel"), msg.get("data")
            if ch == "ERROR":
                log(f"FreeShow says: {data}")   # e.g. wrongPass after a PIN change
                if data == "wrongPass":
                    raise ConnectionError("RemoteShow PIN rejected")
            elif ch == "PROJECT" and isinstance(data, str):
                record({"t": time.time(), "event": "project", "project": data})
            elif ch == "OUT" and isinstance(data, dict):
                show = data.get("show") or {}
                key = (show.get("id"), data.get("slide"))
                if key != last.get("key"):
                    last["key"] = key
                    record({"t": time.time(), "show": show.get("id"), "name": show.get("name"),
                            "category": show.get("category"), "slide": data.get("slide"),
                            "layout": data.get("layout")})
                if ONCE:
                    return


def main():
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    prune()
    last, delay = {"quiet": False}, 2
    while True:
        try:
            run_session(last)
            if ONCE:
                return 0
            delay = 2
        except (OSError, ConnectionError, urllib.error.URLError, ValueError) as e:
            if not last["quiet"]:   # FreeShow closed: say so once, then retry quietly
                log(f"not connected ({e}); retrying")
                last["quiet"] = True
            time.sleep(delay)
            delay = min(delay * 2, 30)


if __name__ == "__main__":
    sys.exit(main())
