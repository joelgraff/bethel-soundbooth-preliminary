#!/bin/bash
# Launch the PTZ camera control widget (direction pad, zoom, 3x3 preset grid)
# in Vivaldi app mode with its own profile. Cockpit widget — see
# docs/dp1-desktop-cockpit-plan.md. Backend: dashboard/backend/app/ptz.py.
#
# Placement: top of DP-1, directly left of the livestream widget (which takes
# the right edge; start-widget-livestream.sh). Runs under --ozone-platform=x11
# so widget-window-ctl.sh can undecorate it, put it on all workspaces and hold
# its position (a native-Wayland window is invisible to X11 tools, and a
# widget on one workspace vanished when the booth switched workspaces).
#
# Same local-token auto-login as start-booth-dashboard-view.sh.

set -euo pipefail

BROWSER="${SOUNDBOOTH_BROWSER:-/usr/bin/vivaldi-stable}"
BASE_URL="${SOUNDBOOTH_DASHBOARD_URL:-http://127.0.0.1:8420/widget-camera.html}"
PROFILE_DIR="${SOUNDBOOTH_WIDGET_CAMERA_PROFILE:-${HOME}/.config/vivaldi-widget-camera}"
DASHBOARD_CONF="${SOUNDBOOTH_DASHBOARD_CONF:-${HOME}/.config/soundbooth/dashboard.conf}"
BOOTH_CONNECTOR="${SOUNDBOOTH_WIDGET_CONNECTOR:-DP-1}"
WIDGET_CLASS="SoundboothWidgetCamera"
CTL="${HOME}/bin/widget-window-ctl.sh"
WIN_W="${SOUNDBOOTH_WIDGET_CAMERA_W:-460}"
WIN_H="${SOUNDBOOTH_WIDGET_CAMERA_H:-760}"
# Livestream widget width + gap: this widget sits that far in from the right edge.
RIGHT_OFFSET="${SOUNDBOOTH_WIDGET_CAMERA_RIGHT_OFFSET:-468}"
# Sway: waybar is 36 px tall; GNOME top bar: 28. (Under Sway the widget is a tile placed by
# sway-booth-layout.sh, so position only matters for the GNOME fallback.)
if [[ "${XDG_CURRENT_DESKTOP:-}" == sway* ]]; then _DEF_TOP=36; else _DEF_TOP=28; fi
TOP_PANEL_MARGIN="${SOUNDBOOTH_WIDGET_TOP_MARGIN:-$_DEF_TOP}"
export DISPLAY="${DISPLAY:-:0}"

LOCAL_TOKEN=""
if [[ -f "$DASHBOARD_CONF" ]]; then
    LOCAL_TOKEN=$(grep -E '^LOCAL_TOKEN=' "$DASHBOARD_CONF" | tail -1 | cut -d= -f2- | tr -d '"'"'")
fi

URL="$BASE_URL"
if [[ -n "$LOCAL_TOKEN" ]]; then
    URL="${BASE_URL}?local_token=${LOCAL_TOKEN}"
else
    echo "WARN: no LOCAL_TOKEN in ${DASHBOARD_CONF} — will show the PIN screen" >&2
fi

POS_ARGS=()
geom_line=$(xrandr --query 2>/dev/null | awk -v c="$BOOTH_CONNECTOR" '
    $1 == c && / connected/ {
        for (i = 1; i <= NF; i++)
            if ($i ~ /^[0-9]+x[0-9]+\+[0-9]+\+[0-9]+$/) { print $i; exit }
    }')
if [[ -n "$geom_line" ]]; then
    W=${geom_line%%x*}
    rest=${geom_line#*x}
    rest=${rest#*+}
    X=${rest%%+*}
    Y=${rest#*+}
    POS_X=$((X + W - WIN_W - RIGHT_OFFSET))
    POS_Y=$((Y + TOP_PANEL_MARGIN))
    POS_ARGS=(--window-position="${POS_X},${POS_Y}")
    echo "Camera widget -> ${BOOTH_CONNECTOR} target ${POS_X},${POS_Y} size ${WIN_W}x${WIN_H}"
else
    echo "WARN: ${BOOTH_CONNECTOR} not found; launching widget without position" >&2
fi

"$BROWSER" \
    --ozone-platform=x11 \
    --app="${URL}" \
    --user-data-dir="${PROFILE_DIR}" \
    --class="${WIDGET_CLASS}" \
    "${POS_ARGS[@]}" \
    --window-size="${WIN_W},${WIN_H}" \
    --password-store=basic \
    "$@" &
BROWSER_PID=$!
# Under Sway the widget is a TILE (sway config + sway-booth-layout.sh, 2026-11-17): no undecorate/sticky/move
# settling, which would only fight the layout. GNOME fallback keeps the floating behaviour.
if [[ -x "$CTL" && "${XDG_CURRENT_DESKTOP:-}" != sway* ]]; then
    if [[ -n "${POS_X:-}" ]]; then
        "$CTL" "$WIDGET_CLASS" settle "$POS_X" "$POS_Y" &
    else
        ( sleep 5; "$CTL" "$WIDGET_CLASS" undecorate; "$CTL" "$WIDGET_CLASS" sticky ) &
    fi
fi
disown
wait "$BROWSER_PID"
