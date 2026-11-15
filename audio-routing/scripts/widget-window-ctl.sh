#!/usr/bin/env bash
# Toggle window decorations (titlebar + close/minimize/maximize buttons) on,
# or close, one of the DP-1 cockpit widget windows (start-widget-livestream.sh
# and friends) by its WM_CLASS.
#
# Those widgets launch with --ozone-platform=x11 specifically so they land in
# the XWayland tree where xprop/xdotool can reach them - a native-Wayland
# Chromium window is invisible to these tools (see booth_gui_screenshot_method
# in project memory). Mutter honors a live _MOTIF_WM_HINTS change on an
# already-mapped XWayland window with no relaunch needed (confirmed
# 2026-10-04): decorations=0 drops its "mutter-x11-frames" wrapper
# immediately; decorations=1 restores it, titlebar/close button and all. This
# is the safety valve for a widget that normally runs undecorated (see
# start-widget-livestream.sh) - use it if one needs to be dragged, resized, or
# closed by hand instead of via systemctl/pkill.
#
# Usage:
#   widget-window-ctl.sh [CLASS] status        show decorated y/n + window id
#   widget-window-ctl.sh [CLASS] decorate      restore titlebar/close button
#   widget-window-ctl.sh [CLASS] undecorate    strip titlebar/close button
#   widget-window-ctl.sh [CLASS] close         close the window (clean)
#   widget-window-ctl.sh [CLASS] move X Y      reposition (absolute, root coords)
#   widget-window-ctl.sh [CLASS] sticky        show on every workspace
#   widget-window-ctl.sh [CLASS] settle X Y    launch helper: wait for the window,
#                                              then undecorate + sticky + move, and
#                                              keep reasserting for ~8 s (see below)
#
# CLASS defaults to SoundboothWidgetLivestream. ACTION defaults to status.
# move takes X Y as extra positional args after ACTION.

set -euo pipefail

CLASS="${1:-SoundboothWidgetLivestream}"
ACTION="${2:-status}"

export DISPLAY="${DISPLAY:-:0}"

usage() { sed -n '2,20p' "$0"; exit "${1:-0}"; }
[[ "$ACTION" =~ ^(decorate|undecorate|close|status|move|sticky|settle)$ ]] || usage 1

# settle: poll for the window (it isn't mapped the instant the browser starts),
# then undecorate + sticky + move, and keep reasserting for ~8 s after the
# first success. Confirmed 2026-10-04: Mutter can re-wrap the window in a
# decorated frame on its own during Chromium's startup settling (GPU/vsync
# errors logged around the same time); no confirmed root cause, reasserting
# sidesteps it. Same philosophy as display-env-lib.sh's same-value-twice
# debounce. Sticky (2026-10-08): a widget on one workspace vanished when the
# booth switched workspaces; widgets are fixed panels, so show them on all.
if [[ "$ACTION" == "settle" ]]; then
    SX="${3:?usage: widget-window-ctl.sh CLASS settle X Y}"
    SY="${4:?usage: widget-window-ctl.sh CLASS settle X Y}"
    got_one=0
    for _ in $(seq 1 20); do
        if "$0" "$CLASS" undecorate >/dev/null 2>&1; then got_one=1; break; fi
        sleep 0.5
    done
    if (( ! got_one )); then
        echo "WARN: $CLASS window never appeared to settle" >&2
        exit 1
    fi
    for _ in $(seq 1 8); do
        sleep 1
        "$0" "$CLASS" undecorate >/dev/null 2>&1 || true
        "$0" "$CLASS" sticky >/dev/null 2>&1 || true
        "$0" "$CLASS" move "$SX" "$SY" >/dev/null 2>&1 || true
    done
    echo "settled: $CLASS -> ${SX},${SY} (undecorated, sticky)"
    exit 0
fi

# A WM_CLASS match alone is ambiguous: Chromium/Vivaldi also creates a tiny
# (10x10) hidden helper window carrying the same --class string as the real
# content window (confirmed 2026-10-04 - `head -1` on an unordered match set
# grabbed the helper once and silently no-op'd on the real window). Picking
# the largest-area match sidesteps that without depending on window title
# text, which the widget's own page controls and could change.
WID=""
BEST_AREA=-1
while read -r id; do
    [[ -z "$id" ]] && continue
    geom="$(xdotool getwindowgeometry --shell "$id" 2>/dev/null)" || continue
    w="$(awk -F= '/^WIDTH=/{print $2}' <<<"$geom")"
    h="$(awk -F= '/^HEIGHT=/{print $2}' <<<"$geom")"
    [[ -z "$w" || -z "$h" ]] && continue
    area=$((w * h))
    if (( area > BEST_AREA )); then
        BEST_AREA=$area
        WID=$id
    fi
done < <(xdotool search --class "$CLASS" 2>/dev/null)

if [[ -z "$WID" ]]; then
    echo "No window found for class '$CLASS' (is it running, and under --ozone-platform=x11?)" >&2
    exit 1
fi

case "$ACTION" in
    undecorate)
        xprop -id "$WID" -f _MOTIF_WM_HINTS 32c -set _MOTIF_WM_HINTS "0x2, 0x0, 0x0, 0x0, 0x0"
        echo "undecorated: $CLASS (window $WID)"
        ;;
    decorate)
        xprop -id "$WID" -f _MOTIF_WM_HINTS 32c -set _MOTIF_WM_HINTS "0x2, 0x0, 0x1, 0x0, 0x0"
        echo "decorated: $CLASS (window $WID) - titlebar/close button restored"
        ;;
    close)
        xdotool windowclose "$WID"
        echo "closed: $CLASS (window $WID)"
        ;;
    move)
        MOVE_X="${3:?usage: widget-window-ctl.sh CLASS move X Y}"
        MOVE_Y="${4:?usage: widget-window-ctl.sh CLASS move X Y}"
        if [[ "${XDG_CURRENT_DESKTOP:-}" == sway* || -n "${SWAYSOCK:-}" ]]; then
            # Under Sway an X11 move is a configure request, and Sway answers it for a floating
            # window by RE-CENTRING it in the workspace (reproduced 2026-11-15: xdotool to
            # 2512,28 -> 1020,358). That is what left the camera widget in the middle of DP-1
            # after boot. Ask Sway itself instead.
            export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
            swaymsg "[class=\"^${CLASS}\$\"] move absolute position ${MOVE_X} ${MOVE_Y}" >/dev/null
        else
            xdotool windowmove --sync "$WID" "$MOVE_X" "$MOVE_Y"
        fi
        echo "moved: $CLASS (window $WID) -> ${MOVE_X},${MOVE_Y}"
        ;;
    sticky)
        wmctrl -i -r "$WID" -b add,sticky
        echo "sticky: $CLASS (window $WID) - on all workspaces"
        ;;
    status)
        echo "$CLASS -> window $WID"
        xprop -id "$WID" _MOTIF_WM_HINTS 2>/dev/null \
            || echo "(no _MOTIF_WM_HINTS property set - WM default, normally decorated)"
        ;;
esac
