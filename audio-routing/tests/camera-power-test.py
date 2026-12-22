#!/usr/bin/env python3
"""Hermetic test of camera-power.py against a fake dashboard (never the real one or the camera)."""
import http.server
import json
import os
import subprocess
import sys
import tempfile
import threading

SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../scripts/camera-power.py")
calls, statuses, power_reply = [], [], [200, {"ok": True, "power": "waking"}]


class Fake(http.server.BaseHTTPRequestHandler):
    def reply(self, code, body, cookie=False):
        data = json.dumps(body).encode()
        self.send_response(code)
        if cookie:
            self.send_header("Set-Cookie", "session=ok; path=/")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if self.path == "/api/login/local":
            ok = body["token"] == "tok"
            return self.reply(200 if ok else 401, {} if ok else {"detail": "invalid local token"}, ok)
        calls.append((self.path, body, self.headers.get("Cookie")))
        self.reply(*power_reply)

    def do_GET(self):
        self.reply(200, statuses.pop(0) if len(statuses) > 1 else statuses[0])

    def log_message(self, *a):
        pass


srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Fake)
threading.Thread(target=srv.serve_forever, daemon=True).start()
tmp = tempfile.TemporaryDirectory()
failed = 0


def conf(token="tok", port=srv.server_address[1]):
    path = os.path.join(tmp.name, "dashboard.conf")
    with open(path, "w") as f:
        f.write(f"# x\nLOCAL_TOKEN={token}\nDASHBOARD_PORT={port}\n")
    return path


def run(arg, path=None, wait="2"):
    env = dict(os.environ, SOUNDBOOTH_DASHBOARD_CONF=path or conf(), CAMERA_POWER_WAIT_SEC=wait, CAMERA_POWER_POLL_SEC="0.05")
    p = subprocess.run([sys.executable, "-I", SCRIPT, *arg.split()], env=env, capture_output=True, text=True, timeout=30)
    return p.returncode, p.stdout.strip(), p.stderr.strip()


def check(label, cond, got=""):
    global failed
    print(f"  {'ok  ' if cond else 'FAIL'} - {label}" + ("" if cond else f"  got {got}"))
    failed += not cond


ON, STANDBY = {"reachable": True, "power": "on"}, {"reachable": True, "power": "standby"}
DOWN = {"reachable": False, "power": "unknown"}
for want, seq in (("on", [ON]), ("standby", [STANDBY]), ("waking", [{**DOWN, "waking": True}]),
                  ("unreachable", [DOWN]), ("on", [DOWN, ON])):
    statuses[:] = seq
    r = run("status")
    check(f"status {want} ({len(seq)} poll)", r == (0, want, ""), r)
check("status never sends a power command", calls == [], calls)

statuses[:] = [{**STANDBY, "waking": True}, {**DOWN, "waking": True}, ON]
r = run("on")
check("on: waits through booting until it is on", r == (0, "on", ""), r)
check("on: one power request, logged in", calls == [("/api/ptz/power", {"power": "on"}, "session=ok")], calls)
statuses[:] = [{**DOWN, "waking": True}]
r = run("on", wait="0.3")
check("on: gives up with a reason", r[0] == 1 and "still waking" in r[2], r)
power_reply[:] = [200, {"ok": True, "power": "standby"}]
r = run("standby")
check("standby", r == (0, "standby", ""), r)
power_reply[:] = [409, {"detail": "the livestream is running; press Stop Livestream first"}]
r = run("standby")
check("refusal passed on", r[0] == 1 and "livestream is running" in r[2], r)
r = run("status", conf(token="bad"))
check("bad token: failure, token not printed", r[0] == 1 and "bad" not in r[2], r)
r = run("status", conf(port=1))
check("dashboard down: failure with a reason", r[0] == 1 and "dashboard not answering" in r[2], r)
check("usage", run("off")[0] == 2)
print("=== all passed ===" if not failed else f"=== {failed} failed ===")
sys.exit(1 if failed else 0)
