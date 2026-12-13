#!/bin/bash
# Launch one of the cockpit dashboard panels in Vivaldi app mode (its own profile):
#
#   start-widget-panel.sh health     # health banner + quick actions, under the camera widget
#   start-widget-panel.sh services   # service list (standalone; normally a tab of `ops`)
#   start-widget-panel.sh ops        # Health | Services | Troubleshooting tabs, under the camera widget
#   start-widget-panel.sh podcast    # sermon podcast wizard, over FreeShow's slot (sway-slot.sh podcast)
#   start-widget-panel.sh schedule|recording|troubleshooting
#                                    # tiled side by side on DP-1's `panels` workspace (Sway)
#
# Pages: dashboard/backend/static/widget-<name>.html. Under Sway the ops panel is a tile placed by
# sway-booth-layout.sh (the geometry below is only used by GNOME); under GNOME,
# widget-window-ctl.sh settle does the same job as for the camera/livestream widgets.
# --ozone-platform=x11 for the same reason as the other widgets (stable class, X11 tools).
set -euo pipefail

NAME="${1:?usage: start-widget-panel.sh health|services|ops|schedule|recording|troubleshooting|podcast}"
TILED=0
case "$NAME" in
    health)   CLASS=SoundboothWidgetHealth;   W=460; H=620; X=2512; Y=796 ;;
    services) CLASS=SoundboothWidgetServices; W=460; H=480; X=2980; Y=936 ;;
    # Left column under the camera: Health / Services / Troubleshooting as tabs (widget-ops.html)
    ops)      CLASS=SoundboothWidgetOps;      W=460; H=620; X=2512; Y=796 ;;
    # Tiled panels: Sway assigns them to the `panels` workspace and sizes them; the
    # position/size here only matter outside Sway.
    schedule)        CLASS=SoundboothWidgetSchedule;        TILED=1 ;;
    recording)       CLASS=SoundboothWidgetRecording;       TILED=1 ;;
    troubleshooting) CLASS=SoundboothWidgetTroubleshooting; TILED=1 ;;
    # Sermon podcast wizard: an overlay over FreeShow's slot on DP-1 (sway-slot.sh podcast / Super+8).
    podcast)  CLASS=SoundboothWidgetPodcast;  W=1640; H=1404; X=0; Y=36 ;;
    *) echo "unknown panel: $NAME" >&2; exit 2 ;;
esac
if (( TILED )); then W=620; H=1404; X=0; Y=36; fi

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
if [[ -z "${SWAYSOCK:-}" && "$TILED" -eq 0 && -x "$CTL" ]]; then
    "$CTL" "$CLASS" settle "$X" "$Y" &
fi
disown
wait "$BROWSER_PID"
