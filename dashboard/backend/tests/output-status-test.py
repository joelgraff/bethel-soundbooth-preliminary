#!/usr/bin/env python3
"""Tests for agent_tools.get_output_status (the dashboard preview tiles' honesty), with a fake
systemctl so they never depend on what runs on the booth. exit 0 = pass.
Run: .venv/bin/python tests/output-status-test.py   (from dashboard/backend)"""
import os
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from app import agent_tools as a  # noqa: E402
from app import systemctl_client  # noqa: E402

FAILED = 0


def check(label, cond):
    global FAILED
    print(("  ok   - " if cond else "  FAIL - ") + label)
    FAILED += not cond


ACTIVE = set()
systemctl_client.get_status = lambda unit: {"active_state": "active" if unit in ACTIVE else "inactive"}

d = Path(tempfile.mkdtemp())
for f in ("dp2.jpg", "dp3.jpg", "dp4.jpg"):
    (d / f).write_bytes(b"x")


def age(name, seconds):
    t = time.time() - seconds
    os.utime(d / name, (t, t))


def status(display):
    systemctl_client.clear_status_cache()
    return a.get_output_status(display=display, preview_dir=d, max_age_sec=10)


# GNOME: Mutter capture is damage-based -> an old frame is a static slide, still fine
ACTIVE = {"hdmi-preview.service"}
age("dp2.jpg", 600)
check("GNOME capture alive + old frame (static slide) -> available", status("DP-2")["available"])

# Sway: grim refreshes every 2 s -> fresh frame fine, old frame means the output is gone
ACTIVE = {"hdmi-preview-grim.service"}
age("dp3.jpg", 1)
check("Sway grim alive + fresh frame -> available", status("DP-3")["available"])
age("dp2.jpg", 600)
s = status("DP-2")
check("Sway grim alive + old frame -> unavailable, says not connected",
      not s["available"] and "not connected" in s["reason"])

# Neither capture service running -> unavailable, names both
ACTIVE = set()
s = status("DP-3")
check("no capture service -> unavailable naming both services",
      not s["available"] and "hdmi-preview.service" in s["reason"] and "hdmi-preview-grim.service" in s["reason"])

# DP-4 unchanged: its own ffmpeg-fed service
ACTIVE = {"hdmi-preview-dp4.service"}
age("dp4.jpg", 3000)
check("DP-4 service alive -> available regardless of age", status("DP-4")["available"])

# Status cache: pollers share one systemctl call; an action or expiry makes the next read fresh
calls = []
systemctl_client.get_status = lambda unit: calls.append(unit) or {"active_state": "active"}
systemctl_client.clear_status_cache()
for _ in range(20):
    a.get_output_status(display="DP-4", preview_dir=d, max_age_sec=10)
check("20 polls -> 1 systemctl call", len(calls) == 1)
systemctl_client._run = lambda argv, timeout=15: type("P", (), {"returncode": 0, "stderr": "", "stdout": ""})()
systemctl_client.run_action("x.service", "restart")
a.get_output_status(display="DP-4", preview_dir=d, max_age_sec=10)
check("an action clears the cache", len(calls) == 2)
systemctl_client.STATUS_CACHE_SEC = 0
a.get_output_status(display="DP-4", preview_dir=d, max_age_sec=10)
check("an expired entry is read again", len(calls) == 3)

# frame.jpg: the bytes sent are the bytes read, headers match, missing file -> 404
import dataclasses  # noqa: E402
from app import main  # noqa: E402
from fastapi import HTTPException  # noqa: E402

main.settings = dataclasses.replace(main.settings, preview_dir=d)
(d / "dp4.jpg").write_bytes(b"\xff\xd8" + b"y" * 4000)
r = main.api_output_frame("DP-4", None)
(d / "dp4.jpg").write_bytes(b"short")  # replaced after the response was built
check("frame: length header matches the body even if the file is then replaced",
      r.headers["content-length"] == str(len(r.body)) == "4002" and r.headers["cache-control"] == "no-store")
main.agent_tools.get_output_status = lambda **_: {"available": True}
(d / "dp4.jpg").unlink()
try:
    main.api_output_frame("DP-4", None)
    check("frame: file gone -> 404", False)
except HTTPException as exc:
    check("frame: file gone -> 404", exc.status_code == 404)

print(f"\n=== {FAILED} failed ===" if FAILED else "\n=== all passed ===")
sys.exit(1 if FAILED else 0)
