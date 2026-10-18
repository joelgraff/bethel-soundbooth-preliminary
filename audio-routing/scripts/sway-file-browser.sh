#!/bin/bash
# Files overlay: Nautilus parked in Sway's scratchpad, shown over the right-hand 940 px strip of DP-1
# (where the camera/livestream/health/services widgets sit) and hidden again by pressing the key again.
# Bound to Super+4 in audio-routing/sway/config; started once at login with --no-switch (stays hidden).
#
#   sway-file-browser.sh [--no-switch]
set -u
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || { echo "sway-file-browser: not in a Sway session" >&2; exit 1; }

# Strip geometry: right of the 2500 px tiles, below the 24 px bar.
X=2512; Y=28; W=928; H=1408

nautilus_id() {
    swaymsg -t get_tree -r | python3 -I -c '
import json, sys
def walk(n):
    if n.get("app_id") == "org.gnome.Nautilus" and n.get("pid"):
        print(n["id"]); raise SystemExit
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c)
walk(json.load(sys.stdin))'
}

ID=$(nautilus_id)
if [[ -z "$ID" ]]; then
    nohup nautilus --new-window "$HOME" >/dev/null 2>&1 &
    for _ in $(seq 1 40); do ID=$(nautilus_id); [[ -n "$ID" ]] && break; sleep 0.25; done
    [[ -n "$ID" ]] || { echo "sway-file-browser: Nautilus window never appeared" >&2; exit 1; }
    swaymsg "[con_id=$ID] floating enable, resize set $W px $H px, move absolute position $X px $Y px, move scratchpad" >/dev/null
fi

[[ "${1:-}" == "--no-switch" ]] && exit 0
# One overlay at a time: hide the Claude terminal overlay if it is showing (sway-claude-terminal.sh).
CT=$(swaymsg -t get_tree -r | python3 -I -c '
import json, re, sys
def is_claude(n):
    app = n.get("app_id") or ""; title = n.get("name") or ""
    return app == "org.soundbooth.Claude" or ("terminal" in app.lower() and bool(re.search(r"Claude|Project status|[✳-✿◐-◓⠐-⣿]", title)))
def walk(n):
    if n.get("pid") and n.get("type") == "floating_con" and is_claude(n): print(n["id"]); raise SystemExit
    for c in n.get("nodes", []) + n.get("floating_nodes", []):
        if n.get("name") != "__i3_scratch": walk(c)
walk(json.load(sys.stdin))')
[[ -n "$CT" ]] && swaymsg "[con_id=$CT] move scratchpad" >/dev/null
swaymsg "[con_id=$ID] scratchpad show, resize set $W px $H px, move absolute position $X px $Y px" >/dev/null
