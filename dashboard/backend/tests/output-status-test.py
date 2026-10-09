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

print(f"\n=== {FAILED} failed ===" if FAILED else "\n=== all passed ===")
sys.exit(1 if FAILED else 0)
