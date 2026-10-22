#!/bin/bash
# Arrange the booth workspace on DP-1 as tiles:
#
#   +--------------------------+------------------+  <- 2500 px (the right 940 px strip holds the
#   |                          |     Spotify      |     floating camera + livestream widgets)
#   |        FreeShow          |    (full height) |
#   |        (large)           |                  |
#   +--------------------------+------------------+
#   The Claude terminal is a Super+5 overlay (sway-claude-terminal.sh); BOOTH_TILE_CLAUDE=1 restores
#   the old tiled terminal-over-Spotify column.
#
# Sway cannot describe nested layouts in its config, so this drives swaymsg. Run at login (after
# the apps are launched; it waits for them) and by hand with Super+Shift+L.
#
# Leftovers are parked where they can be reached without covering the booth: the web browser on
# workspace `web`, any other terminal on `term`, the dashboard stays on `dash`.
#
# Tunables (env): BOOTH_FREESHOW_W (default 1800), BOOTH_TERM_H (default 700), BOOTH_WAIT_SEC (120).
set -u

FS_W="${BOOTH_FREESHOW_W:-1800}"
TERM_H="${BOOTH_TERM_H:-700}"
WAIT="${BOOTH_WAIT_SEC:-120}"
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || { echo "sway-booth-layout: not in a Sway session" >&2; exit 1; }

# Print "role con_id" for every tiled window we care about. Roles:
#   freeshow   the FreeShow control window (not Primary/Stage)
#   spotify
#   claude     terminal started with app_id org.soundbooth.Claude, else one whose title looks like
#              a Claude Code session ("Project status" / "Claude" / the spinner glyphs)
#   terminal   any other terminal
#   browser    the booth web browser (Vivaldi, not an --app= page)
find_windows() {
    swaymsg -t get_tree -r | python3 -I -c '
import json, re, sys
t = json.load(sys.stdin)
def walk(n):
    if n.get("pid") and n.get("type") in ("con",):
        app = n.get("app_id") or ""
        cls = (n.get("window_properties") or {}).get("class") or ""
        title = n.get("name") or ""
        role = None
        if cls.lower() == "freeshow" and title == "FreeShow": role = "freeshow"
        elif cls == "Spotify" or app.lower() == "spotify": role = "spotify"
        elif app == "org.soundbooth.Claude": role = "claude"
        elif "terminal" in app.lower():
            role = "claude" if re.search(r"Claude|Project status|[✳-✿◐-◓⠐-⣿]", title) else "terminal"
        elif app == "vivaldi-stable": role = "browser"
        if role: print(role, n["id"])
    for c in n.get("nodes", []) + n.get("floating_nodes", []):
        if n.get("type") != "con" or True: walk(c)
walk(t)
'
}

have() { find_windows | awk -v r="$1" '$1==r{print $2; exit}'; }

# Wait for the two windows the layout is built around (or give up after WAIT seconds and
# arrange what exists; re-run later with Super+Shift+L).
waited=0
while (( waited < WAIT )); do
    [[ -n "$(have freeshow)" && -n "$(have spotify)" ]] && { [[ "${BOOTH_TILE_CLAUDE:-0}" != 1 || -n "$(have claude)" ]] && break; }
    sleep 2; waited=$((waited + 2))
done

FS=$(have freeshow); SP=$(have spotify); CL=$(have claude)
BR=$(have browser)
OTHER_TERMS=$(find_windows | awk '$1=="terminal"{print $2}')

M() { swaymsg "$@" >/dev/null; }

# Park what does not belong on the booth workspace.
[[ -n "$BR" ]] && M "[con_id=$BR] move container to workspace web"
for t in $OTHER_TERMS; do M "[con_id=$t] move container to workspace term"; done

# Park the Claude terminal as an overlay BEFORE the rebuild (otherwise the sweep below moves it to `tmp` and it
# comes back into the tiles after the sizes are set, throwing them off).
[[ -n "$CL" && "${BOOTH_TILE_CLAUDE:-0}" != 1 ]] && "$HOME/bin/sway-claude-terminal.sh" --no-switch

# Rebuild the booth workspace from scratch: empty it, set a horizontal root, bring windows back.
M "workspace booth"
M '[workspace="booth" tiling] move container to workspace tmp'
# Leave the emptied workspace so Sway destroys it and creates it fresh: a workspace remembers
# the workspace_layout it was created under (once `tabbed`, which wraps windows in tab containers).
M "workspace tmp"
M "workspace booth"
M "layout splith"

[[ -n "$FS" ]] && M "[con_id=$FS] move container to workspace booth"
[[ -n "$FS" ]] && { M "[con_id=$FS] focus"; M "focus parent"; M "layout splith"; }
[[ -n "$SP" ]] && M "[con_id=$SP] move container to workspace booth"
# (the Claude terminal is NOT tiled any more: it is a Super+5 overlay, parked after the layout, see below)

# Right column: terminal over Spotify. Wrap Spotify in a vertical container, move the terminal in.
if [[ -n "$SP" && -n "$CL" && "${BOOTH_TILE_CLAUDE:-0}" == 1 ]]; then
    M "[con_id=$SP] mark --add booth_col"
    M "[con_id=$SP] focus"
    M "splitv"
    M "[con_id=$CL] move container to mark booth_col"
    M "[con_id=$CL] move up"
    M "[con_id=$SP] mark --toggle booth_col"
fi

# The container holding FreeShow can still be the tabbed wrapper (workspace_layout was `tabbed`
# when this workspace was created): make whatever holds it a plain horizontal container.
[[ -n "$FS" ]] && { M "[con_id=$FS] focus"; M "focus parent"; M "layout splith"; }

# Sizes.
[[ -n "$FS" ]] && M "[con_id=$FS] resize set width $FS_W px"
[[ -n "$CL" && -n "$SP" && "${BOOTH_TILE_CLAUDE:-0}" == 1 ]] && M "[con_id=$CL] resize set height $TERM_H px"

# Anything still left in `tmp` (windows that matched no role) comes back after the others.
M '[workspace="tmp"] move container to workspace booth'
M "workspace booth"
[[ -n "$FS" ]] && M "[con_id=$FS] focus"

# Moving windows between workspaces displaces the sticky floating widgets; put them back last.
M '[class="SoundboothWidgetCamera"] move absolute position 2512 28'
M '[class="SoundboothWidgetLivestream"] move absolute position 2980 28'
M '[class="SoundboothWidgetOps"] move absolute position 2512 796'

[[ -n "$CL" && "${BOOTH_TILE_CLAUDE:-0}" == 1 ]] && M "[con_id=$CL] move container to workspace booth"
# Show the Claude terminal once the layout is done (it used to stay hidden, with no mouse way to get it back).
# The bar's "Claude" button toggles it; BOOTH_HIDE_CLAUDE=1 keeps it hidden.
[[ -n "$CL" && "${BOOTH_TILE_CLAUDE:-0}" != 1 && "${BOOTH_HIDE_CLAUDE:-0}" != 1 ]] && "$HOME/bin/sway-claude-terminal.sh"
echo "sway-booth-layout: freeshow=${FS:-none} claude=${CL:-none} spotify=${SP:-none} browser->web=${BR:-none}"
