#!/usr/bin/env python3
"""Program camera power over the network: wake it, put it in standby, or read the state.

    camera-power.py status      -> on | standby | waking | unreachable
    camera-power.py on          wake it and wait until it is on (~20 s, gives up after 75 s)
    camera-power.py standby     put it in standby (refused while the livestream is running)

Goes through the dashboard (POST /api/ptz/power), never straight to the camera: the camera handles
only one control connection at a time and the dashboard holds it. Used by booth-preflight.sh, which
wakes the camera before a scheduled livestream. Works only while the camera has mains power.
Exit: 0 done, 1 the camera or the dashboard refused / failed, 2 usage. The reason goes to stderr.
"""
import http.cookiejar
import json
import os
import sys
import time
import urllib.error
import urllib.request

CONF = os.environ.get("SOUNDBOOTH_DASHBOARD_CONF", os.path.expanduser("~/.config/soundbooth/dashboard.conf"))
WAIT_SEC = float(os.environ.get("CAMERA_POWER_WAIT_SEC", "75"))
POLL_SEC = float(os.environ.get("CAMERA_POWER_POLL_SEC", "3"))


class Failed(Exception):
    pass


def conf():
    values = {}
    try:
        with open(CONF) as f:
            for line in f:
                key, sep, value = line.strip().partition("=")
                if sep and not key.startswith("#"):
                    values[key.strip()] = value.strip().strip("\"'")
    except OSError as exc:
        raise Failed(f"can't read the dashboard config: {exc}") from exc
    return values


class Dashboard:
    def __init__(self):
        c = conf()
        self.base = f"http://127.0.0.1:{c.get('DASHBOARD_PORT', '8420')}"
        # No proxy: this only ever talks to this PC.
        self.opener = urllib.request.build_opener(
            urllib.request.ProxyHandler({}),
            urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
        self.call("/api/login/local", {"token": c.get("LOCAL_TOKEN", "")})

    def call(self, path, body=None):
        req = urllib.request.Request(self.base + path, headers={"Content-Type": "application/json"},
                                     data=None if body is None else json.dumps(body).encode())
        try:
            with self.opener.open(req, timeout=20) as res:
                return json.load(res)
        except urllib.error.HTTPError as exc:
            try:
                detail = json.load(exc).get("detail")
            except ValueError:
                detail = None
            raise Failed(str(detail or f"dashboard answered {exc.code}")) from exc
        except (OSError, ValueError) as exc:
            raise Failed(f"dashboard not answering: {exc}") from exc

    def state(self):
        s = self.call("/api/ptz/status")
        if s.get("waking"):
            return "waking"
        return s.get("power", "unknown") if s.get("reachable") else "unreachable"


def main(argv):
    if len(argv) != 1 or argv[0] not in ("status", "on", "standby"):
        print(__doc__, file=sys.stderr)
        return 2
    try:
        dash = Dashboard()
        if argv[0] == "status":
            state = dash.state()
            for _ in range(2):  # it goes quiet for a few seconds while it moves: one miss proves nothing
                if state != "unreachable":
                    break
                time.sleep(POLL_SEC)
                state = dash.state()
            print(state)
            return 0
        state = dash.call("/api/ptz/power", {"power": argv[0]})["power"]
        deadline = time.monotonic() + WAIT_SEC
        while state != argv[0]:
            if time.monotonic() >= deadline:
                raise Failed(f"camera is still {state} after {WAIT_SEC:.0f} s")
            time.sleep(POLL_SEC)
            state = dash.state()
        print(state)
        return 0
    except Failed as exc:
        print(f"camera-power: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
