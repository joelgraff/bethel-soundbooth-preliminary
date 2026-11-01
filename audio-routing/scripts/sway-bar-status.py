#!/usr/bin/env python3
"""Swaybar status line for the booth: clickable buttons (the booth is mouse-driven) + a clock.

Speaks the i3bar protocol with click events. Buttons: Terminal, Claude (overlay), Files (overlay),
Apps (launcher), Help (key list), Close (closes a floating terminal/menu), Logout, Shutdown. Used as `status_command` in audio-routing/sway/config.
"""
import json
import os
import subprocess
import sys
import threading
import time

HOME = os.path.expanduser("~")
BIN = os.path.join(HOME, "bin")
ACTIONS = {
    "terminal": ["foot"],
    "claude": [os.path.join(BIN, "sway-claude-terminal.sh")],
    "files": [os.path.join(BIN, "sway-file-browser.sh")],
    "apps": [os.path.join(BIN, "sway-app-menu.sh")],
    "help": [os.path.join(BIN, "sway-help.sh")],
    "close": [os.path.join(BIN, "sway-close-terminal.sh")],
    "logout": [os.path.join(BIN, "sway-logout.sh")],
    "shutdown": [os.path.join(BIN, "sway-shutdown.sh")],
}
LABELS = [("terminal", " Terminal "), ("claude", " Claude "), ("files", " Files "),
          ("apps", " Apps "), ("help", " Help "), ("close", " Close "), ("logout", " Logout "),
          ("shutdown", " Shutdown ")]


def render():
    blocks = []
    for name, text in LABELS:
        blocks.append({"name": name, "full_text": text, "separator": False,
                       "color": "#ffffff", "background": "#3a3f4b", "separator_block_width": 6})
    blocks.append({"name": "clock", "full_text": time.strftime("  %a %b %d  %H:%M")})
    sys.stdout.write(json.dumps(blocks) + ",\n")
    sys.stdout.flush()


def clicks():
    for line in sys.stdin:
        line = line.strip().lstrip(",")
        if not line or line == "[":
            continue
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        cmd = ACTIONS.get(ev.get("name"))
        if cmd and ev.get("button") == 1:
            subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL, start_new_session=True)


sys.stdout.write(json.dumps({"version": 1, "click_events": True}) + "\n[\n")
sys.stdout.flush()
threading.Thread(target=clicks, daemon=True).start()
while True:
    render()
    time.sleep(10)
