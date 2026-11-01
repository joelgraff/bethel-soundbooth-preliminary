#!/bin/bash
# Claude terminal overlay: the terminal running the Claude Code session is parked in Sway's scratchpad and
# shown over the right-hand tile column of the booth workspace (where Spotify fills the whole column),
# hidden again by pressing the key again. Bound to Super+5 in audio-routing/sway/config;
# sway-booth-layout.sh calls it with --no-switch after the apps appear, which takes the terminal out of the
# tiled layout and hides it. (The Files overlay, Super+4, covers the widget strip to the right of this; the
# two do not overlap, so both can be open.)
#
#   sway-claude-terminal.sh [--no-switch]
set -u
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || { echo "sway-claude-terminal: not in a Sway session" >&2; exit 1; }

# Geometry of the Spotify column: right of FreeShow (BOOTH_FREESHOW_W, default 1800, same as the layout
# script), up to the 2500 px edge of the tiles, below the 36 px bar to the bottom of DP-1 (1440).
FS_W="${BOOTH_FREESHOW_W:-1800}"
X=$FS_W; Y=36; W=$((2500 - FS_W)); H=1404

# "<con_id> <floating?> <in_scratchpad?>" of the Claude terminal, if any. Claude terminal = app_id
# org.soundbooth.Claude, else a terminal whose title looks like a Claude Code session.
find() {
    swaymsg -t get_tree -r | python3 -I -c '
import json, re, sys
def is_claude(n):
    app = n.get("app_id") or ""; title = n.get("name") or ""
    if app == "org.soundbooth.Claude": return True
    return "terminal" in app.lower() and bool(re.search(r"Claude|Project status|[✳-✿◐-◓⠐-⣿]", title))
def walk(n, scratch):
    scratch = scratch or n.get("name") == "__i3_scratch"
    if n.get("pid") and n.get("type") in ("con", "floating_con") and is_claude(n):
        print(n["id"], int(n.get("type") == "floating_con"), int(scratch)); raise SystemExit
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c, scratch)
walk(json.load(sys.stdin), False)'
}

read -r ID FLOAT SCRATCH < <(find claude)
if [[ -z "${ID:-}" ]]; then
    # Not started yet (login race): wait a little, then give up quietly for --no-switch.
    for _ in $(seq 1 40); do read -r ID FLOAT SCRATCH < <(find claude); [[ -n "${ID:-}" ]] && break; sleep 0.5; done
fi
if [[ -z "${ID:-}" ]]; then
    [[ "${1:-}" == "--no-switch" ]] && exit 0
    nohup gnome-terminal --title=Claude -- bash -lc 'cd ~/soundbooth-project && exec claude' >/dev/null 2>&1 &
    for _ in $(seq 1 40); do read -r ID FLOAT SCRATCH < <(find claude); [[ -n "${ID:-}" ]] && break; sleep 0.5; done
    [[ -n "${ID:-}" ]] || { echo "sway-claude-terminal: no Claude terminal window" >&2; exit 1; }
fi

# Still in the tiled layout (not yet an overlay): make it a floating overlay and hide it.
if [[ "$FLOAT" == 0 ]]; then
    swaymsg "[con_id=$ID] floating enable, resize set $W px $H px, move absolute position $X px $Y px, move scratchpad" >/dev/null
    SCRATCH=1
fi
[[ "${1:-}" == "--no-switch" ]] && exit 0

swaymsg "[con_id=$ID] scratchpad show, resize set $W px $H px, move absolute position $X px $Y px" >/dev/null
