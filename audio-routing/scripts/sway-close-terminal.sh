#!/bin/bash
# Bar "Close" button: close the focused window only if it is a plain floating terminal/menu/help window
# (never FreeShow, Spotify, the Claude terminal or the widgets). Other windows: Super+Q.
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
swaymsg -t get_tree -r | python3 -I -c '
import json, sys
def walk(n):
    if n.get("focused"): return n
    for c in n.get("nodes", []) + n.get("floating_nodes", []):
        r = walk(c)
        if r: return r
f = walk(json.load(sys.stdin)) or {}
ok = f.get("app_id") in ("foot", "zenity") and f.get("name") != "Claude"
sys.exit(0 if ok else 1)' && swaymsg kill >/dev/null
