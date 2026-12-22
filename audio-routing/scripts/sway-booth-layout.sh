#!/bin/bash
# Arrange the booth workspace on DP-1 as tiles:
#
#   +------------------------+------------+-----------+-----------+
#   |                        |            |  Camera   |           |
#   |       FreeShow         |  Spotify   |  (760)    | Livestream|
#   |        1640            |    860     |-----------|  (full    |
#   |                        |            |  Ops      |  height)  |
#   +------------------------+------------+--- 470 ---+--- 470 ---+   = 3440 px
#   The cockpit widgets are TILED in the right-hand 940 px column (2026-11-17; they used to float).
#   `sway-booth-layout.sh --widgets` re-places only that column (Sway runs it when a widget window
#   appears, e.g. after a widget restart). Runs are serialized with a lock.
#   The Claude terminal is a Super+5 overlay (sway-claude-terminal.sh); BOOTH_TILE_CLAUDE=1 restores
#   the old tiled terminal-over-Spotify column.
#
# Sway cannot describe nested layouts in its config, so this drives swaymsg. Run at login (after
# the apps are launched; it waits for them) and by hand with Super+Shift+L.
#
# Leftovers are parked where they can be reached without covering the booth: the web browser on
# workspace `web`, any other terminal on `term`, the dashboard stays on `dash`.
#
# Tunables (env): BOOTH_FREESHOW_W (default 1640, leaves Spotify 860 px so its volume control is not cut off), BOOTH_TERM_H (default 700), BOOTH_WAIT_SEC (120),
# BOOTH_SPOTIFY_W (860), BOOTH_WIDGET_COL_W (470, each of the two widget columns), BOOTH_CAMERA_H (760),
# BOOTH_SETTLE_SEC (3, wait before checking the sizes).
#
# Every run ends by CHECKING the tile sizes: at login on 2026-12-05 they silently did not stick
# (FreeShow 2173 | Spotify 634 | widgets 317). Wrong sizes are re-applied, then the column is rebuilt;
# what was measured and any Sway error go to the journal. Exit 1 if they are still wrong.
set -u
MODE="${1:-}"

FS_W="${BOOTH_FREESHOW_W:-1640}"
SP_W="${BOOTH_SPOTIFY_W:-860}"
WCOL_W="${BOOTH_WIDGET_COL_W:-470}"
CAM_H="${BOOTH_CAMERA_H:-760}"
TERM_H="${BOOTH_TERM_H:-700}"
WAIT="${BOOTH_WAIT_SEC:-120}"
SETTLE="${BOOTH_SETTLE_SEC:-3}"
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || { echo "sway-booth-layout: not in a Sway session" >&2; exit 1; }
# One run at a time: at login the full run and the per-widget --widgets runs (Sway for_window) overlap.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/sway-booth-layout.lock"
flock -w 180 9 || { echo "sway-booth-layout: lock busy, giving up" >&2; exit 1; }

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
    # Tiled windows only, except the cockpit widgets, which are also found when floating (they used to
    # float; place_widgets tiles them). Floating overlays (web/terminal/claude/files) are left alone.
    if n.get("pid") and n.get("type") in ("con", "floating_con"):
        app = n.get("app_id") or ""
        cls = (n.get("window_properties") or {}).get("class") or ""
        title = n.get("name") or ""
        role = None
        if (cls.lower() == "freeshow" or app.lower() == "freeshow") and title == "FreeShow": role = "freeshow"
        elif (cls or app) == "SoundboothWidgetCamera": role = "wcamera"
        elif (cls or app) == "SoundboothWidgetOps": role = "wops"
        elif (cls or app) == "SoundboothWidgetLivestream": role = "wlive"
        elif cls == "Spotify" or app.lower() == "spotify": role = "spotify"
        elif app == "org.soundbooth.Claude": role = "claude"
        elif "terminal" in app.lower():
            role = "claude" if re.search(r"Claude|Project status|[✳-✿◐-◓⠐-⣿]", title) else "terminal"
        elif app == "vivaldi-stable": role = "browser"
        # FreeShow and Spotify are found when floating too (2026-12-20: FreeShow was left floating over the
        # tiles after login and the rebuild ignored it); the rebuild below tiles them again.
        if role and (n.get("type") == "con" or role.startswith("w") or role in ("freeshow", "spotify")): print(role, n["id"])
    for c in n.get("nodes", []) + n.get("floating_nodes", []):
        if n.get("type") != "con" or True: walk(c)
walk(t)
'
}

have() { find_windows | awk -v r="$1" '$1==r{print $2; exit}'; }
M() { swaymsg "$@" >/dev/null; }

# Bring booth tiles out of the scratchpad (the bar's old Hide button could put them there): Sway refuses
# `floating disable` on a hidden window, so without this Super+Shift+L could not repair it (2026-12-21).
unhide_tiles() {
    local id hidden
    hidden=" $(swaymsg -t get_tree -r | python3 -I -c '
import json, sys
def walk(n, hid=False):
    hid = hid or n.get("name") == "__i3_scratch"
    if hid and n.get("pid"): print(n["id"])
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c, hid)
walk(json.load(sys.stdin))' | tr '\n' ' ')"
    for id in $(find_windows | awk '$1 ~ /^(freeshow|spotify|wcamera|wops|wlive)$/{print $2}'); do
        [[ "$hidden" == *" $id "* ]] || continue
        echo "sway-booth-layout: tile $id was hidden; bringing it back"
        M "workspace booth"; M "[con_id=$id] scratchpad show"; M "[con_id=$id] floating disable"
    done
}

# Right-hand column: [Camera over Ops] | Livestream, after Spotify. Built as nested PAIRS,
#   FreeShow | [ Spotify | [ [Camera / Ops] | Livestream ] ]
# because Sway's `resize set width` spreads a change over ALL siblings of a container (a flat row of
# four never converges on 1640/860/470/470); between exactly two siblings it is exact.
# Idempotent: Spotify and the widgets are taken out and put back in this shape on every run.
place_widgets() {
    local cam ops live sp fs w
    cam=$(have wcamera); ops=$(have wops); live=$(have wlive); sp=$(have spotify); fs=$(have freeshow)
    [[ -n "$cam$ops$live" ]] || return 0
    M "workspace booth"
    for w in $sp $cam $ops $live; do M "[con_id=$w] floating disable, move container to workspace wtmp"; done
    M "workspace booth"
    # Sway inserts a moved container next to the destination workspace's focused one.
    [[ -n "$fs" ]] && M "[con_id=$fs] focus"
    local anchor=""
    if [[ -n "$sp" ]]; then
        M "[con_id=$sp] move container to workspace booth"; anchor=$sp
    elif [[ -n "$cam" ]]; then
        M "[con_id=$cam] move container to workspace booth"; anchor=$cam
    fi
    # [ Spotify | rest ]: wrap the anchor, move the widgets in after it.
    if [[ -n "$anchor" ]]; then
        M "[con_id=$anchor] mark --add booth_r1"; M "[con_id=$anchor] focus"; M "splith"
        for w in $cam $live $ops; do [[ "$w" == "$anchor" ]] || M "[con_id=$w] move container to mark booth_r1"; done
        M "[con_id=$anchor] unmark booth_r1"
    fi
    # [ [Camera / Ops] | Livestream ]
    if [[ -n "$cam" && "$cam" != "$anchor" ]]; then
        M "[con_id=$cam] mark --add booth_r2"; M "[con_id=$cam] focus"; M "splith"
        for w in $live $ops; do M "[con_id=$w] move container to mark booth_r2"; done
        M "[con_id=$cam] unmark booth_r2"
        if [[ -n "$ops" ]]; then
            M "[con_id=$cam] mark --add booth_r3"; M "[con_id=$cam] focus"; M "splitv"
            M "[con_id=$ops] move container to mark booth_r3"; M "[con_id=$cam] unmark booth_r3"
        fi
    fi
    M "workspace booth"
    apply_sizes
    [[ -n "$fs" ]] && M "[con_id=$fs] focus"
}

# Resize one tile; unlike M, report what Sway answers when it refuses.
R() { local out; out=$(swaymsg "$@" 2>&1) || echo "sway-booth-layout: swaymsg $* failed: $out" >&2; }

apply_sizes() {
    local fs sp cam ops
    fs=$(have freeshow); sp=$(have spotify); cam=$(have wcamera); ops=$(have wops)
    [[ -n "$fs" ]] && R "[con_id=$fs] resize set width $FS_W px"
    [[ -n "$sp" ]] && R "[con_id=$sp] resize set width $SP_W px"
    [[ -n "$cam" && -n "$(have wlive)" ]] && R "[con_id=$cam] resize set width $WCOL_W px"
    [[ -n "$cam" && -n "$ops" ]] && R "[con_id=$cam] resize set height $CAM_H px"
}

# Print the tiles whose size is off by more than 2 px (nothing = all good). Only judged when all
# five windows are tiled: with one missing the others cannot have their normal sizes.
wrong_sizes() {
    local ids="" role id
    for role in freeshow spotify wcamera wops wlive; do
        id=$(have "$role"); [[ -n "$id" ]] || return 0
        ids+="$role:$id "
    done
    swaymsg -t get_tree -r | python3 -I -c '
import json, sys
fs, sp, col, cam_h = map(int, sys.argv[1:5])
want = {"freeshow": (fs, None), "spotify": (sp, None), "wcamera": (col, cam_h),
        "wops": (col, None), "wlive": (col, None)}
rects = {}
def walk(n):
    if n.get("pid"): rects[n["id"]] = n["rect"]
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c)
walk(json.load(sys.stdin))
bad = []
for item in sys.argv[5].split():
    role, i = item.split(":")
    r = rects.get(int(i))
    if r is None: continue
    w, h = want[role]
    if abs(r["width"] - w) > 2 or (h and abs(r["height"] - h) > 2):
        got = "%dx%d" % (r["width"], r["height"])
        bad.append("%s=%s (want width %d%s)" % (role, got, w, " height %d" % h if h else ""))
print(", ".join(bad))
' "$FS_W" "$SP_W" "$WCOL_W" "$CAM_H" "$ids"
}

# Check after things settle; first re-apply the sizes, then rebuild the column, then check once more.
verify_sizes() {
    [[ "${BOOTH_TILE_CLAUDE:-0}" == 1 ]] && return 0   # the old terminal column has other widths
    local try bad
    for try in 1 2 3; do
        sleep "$SETTLE"
        bad=$(wrong_sizes)
        if [[ -z "$bad" ]]; then
            (( try > 1 )) && echo "sway-booth-layout: sizes correct after $((try - 1)) retry(s)"
            return 0
        fi
        echo "sway-booth-layout: wrong sizes (check $try): $bad" >&2
        case $try in
            1) apply_sizes ;;
            2) place_widgets ;;
        esac
    done
    echo "sway-booth-layout: FAILED to set the tile sizes; press Super+Shift+L to rebuild" >&2
    return 1
}

if [[ "$MODE" == --widgets ]]; then
    sleep 1   # let the new widget window finish mapping
    unhide_tiles
    place_widgets
    echo "sway-booth-layout: widgets re-placed"
    verify_sizes
    exit
fi

# Wait for the two windows the layout is built around (or give up after WAIT seconds and
# arrange what exists; re-run later with Super+Shift+L).
waited=0
while (( waited < WAIT )); do
    [[ -n "$(have freeshow)" && -n "$(have spotify)" ]] && { [[ "${BOOTH_TILE_CLAUDE:-0}" != 1 || -n "$(have claude)" ]] && break; }
    sleep 2; waited=$((waited + 2))
done

unhide_tiles
FS=$(have freeshow); SP=$(have spotify); CL=$(have claude)
BR=$(have browser)
OTHER_TERMS=$(find_windows | awk '$1=="terminal"{print $2}')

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

[[ -n "$FS" ]] && M "[con_id=$FS] floating disable, move container to workspace booth"
[[ -n "$FS" ]] && { M "[con_id=$FS] focus"; M "focus parent"; M "layout splith"; }
[[ -n "$SP" ]] && M "[con_id=$SP] floating disable, move container to workspace booth"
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

# The widget column last (the sweep above moved the widgets to `tmp` and back with the leftovers).
place_widgets

[[ -n "$CL" && "${BOOTH_TILE_CLAUDE:-0}" == 1 ]] && M "[con_id=$CL] move container to workspace booth"
# Hidden by default again: Super+5 or the bar's "Claude" button brings it back (BOOTH_SHOW_CLAUDE=1 shows it).
[[ -n "$CL" && "${BOOTH_TILE_CLAUDE:-0}" != 1 && "${BOOTH_SHOW_CLAUDE:-0}" == 1 ]] && "$HOME/bin/sway-claude-terminal.sh"
echo "sway-booth-layout: freeshow=${FS:-none} claude=${CL:-none} spotify=${SP:-none} browser->web=${BR:-none}"
verify_sizes
