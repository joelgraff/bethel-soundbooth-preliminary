#!/bin/bash
# Bar "Hide" button: send the focused window to the Sway scratchpad (out of sight, not closed).
# Bring it back with the bar's "Windows" button (sway-recall-window.sh).
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
# Never hide the program/FreeShow output windows (fullscreen on the TVs).
info=$(swaymsg -t get_tree -r | python3 -I -c '
import json, sys
def walk(n):
    if n.get("focused"): print(n.get("app_id") or n.get("window_properties", {}).get("class", ""), n.get("name", "")); raise SystemExit
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c)
walk(json.load(sys.stdin))')
case "$info" in
    "freeshow Primary"|"freeshow Stage"|ffplay*|"") exit 0 ;;
esac
exec swaymsg 'move scratchpad'
