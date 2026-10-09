#!/bin/bash
# Launch one of the cockpit dashboard panels in Vivaldi app mode (its own profile):
#
#   start-widget-panel.sh health     # health banner + quick actions, under the camera widget
#   start-widget-panel.sh services   # service list, under the livestream widget
#
# Pages: dashboard/backend/static/widget-<name>.html. Geometry below matches the Sway
# for_window rules and sway-booth-guard.py (Sway places and pins them); under GNOME,
# widget-window-ctl.sh settle does the same job as for the camera/livestream widgets.
# --ozone-platform=x11 for the same reason as the other widgets (stable class, X11 tools).
set -euo pipefail

NAME="${1:?usage: start-widget-panel.sh health|services}"
case "$NAME" in
    health)   CLASS=SoundboothWidgetHealth;   W=460; H=620; X=2512; Y=796 ;;
    services) CLASS=SoundboothWidgetServices; W=460; H=480; X=2980; Y=936 ;;
    *) echo "unknown panel: $NAME" >&2; exit 2 ;;
esac

BROWSER="${SOUNDBOOTH_BROWSER:-/usr/bin/vivaldi-stable}"
BASE_URL="${SOUNDBOOTH_DASHBOARD_BASE:-http://127.0.0.1:8420}/widget-${NAME}.html"
PROFILE_DIR="${HOME}/.config/vivaldi-widget-${NAME}"
DASHBOARD_CONF="${SOUNDBOOTH_DASHBOARD_CONF:-${HOME}/.config/soundbooth/dashboard.conf}"
CTL="${HOME}/bin/widget-window-ctl.sh"
export DISPLAY="${DISPLAY:-:0}"

LOCAL_TOKEN=""
if [[ -f "$DASHBOARD_CONF" ]]; then
    LOCAL_TOKEN=$(grep -E '^LOCAL_TOKEN=' "$DASHBOARD_CONF" | tail -1 | cut -d= -f2- | tr -d '"'"'")
fi
URL="$BASE_URL"
[[ -n "$LOCAL_TOKEN" ]] && URL="${BASE_URL}?local_token=${LOCAL_TOKEN}"

echo "Panel $NAME -> ${X},${Y} ${W}x${H}"
"$BROWSER" \
    --ozone-platform=x11 \
    --app="${URL}" \
    --user-data-dir="${PROFILE_DIR}" \
    --class="${CLASS}" \
    --window-position="${X},${Y}" \
    --window-size="${W},${H}" \
    --password-store=basic \
    "${@:2}" &
BROWSER_PID=$!
# GNOME only: undecorate + all workspaces + hold position. Sway's own rules do this.
if [[ -z "${SWAYSOCK:-}" && -x "$CTL" ]]; then
    "$CTL" "$CLASS" settle "$X" "$Y" &
fi
disown
wait "$BROWSER_PID"
