#!/bin/bash
# kiosk-browser.sh ROLE — keep one full-screen Vivaldi app window open for ROLE (kiosk | tv), and open it
# again if it closes or crashes. Started by the kiosk's Sway config; installed by deploy/setup.sh.
# URLs from /etc/mediaroom/kiosk.conf. It places its own window by process ID (Sway `[pid=N]`): placing by
# page title lost a race at boot, when windows appear before their page titles load (2026-12-15).
# Each role has its own profile, created with the basic password store from the first launch (booth lesson:
# a profile bound to the keyring portal fails or asks for a keyring).
set -u
role="${1:?usage: kiosk-browser.sh kiosk|tv}"
# shellcheck source=/dev/null
source /etc/mediaroom/kiosk.conf
case "$role" in
    kiosk) url="$KIOSK_URL" ;;
    tv) url="$TV_URL" ;;
    *) echo "unknown role $role" >&2; exit 2 ;;
esac
profile="$HOME/.local/share/mediaroom/browser-$role"
log="$HOME/.local/state/mediaroom/browser-$role.log"
mkdir -p "$profile" "$(dirname "$log")"

# place PID: wait (up to 30 s) for its window, then put it on the role's workspace, full screen
place() {
    local pid=$1 i
    for ((i = 0; i < 60; i++)); do
        swaymsg -t get_tree -r 2>/dev/null | jq -e --argjson p "$pid" '[.. | objects | select(.pid? == $p)] | length > 0' \
            >/dev/null 2>&1 && break
        sleep 0.5
    done
    if [[ "$role" == kiosk ]]; then
        swaymsg "[pid=$pid] move container to workspace kiosk, fullscreen enable, mark --add kiosk, focus" >>"$log" 2>&1
    else
        swaymsg "[pid=$pid] move container to workspace tv, fullscreen enable" >>"$log" 2>&1
        swaymsg "[con_mark=kiosk] focus" >>"$log" 2>&1 || true   # the kiosk keeps focus (clicker keys go there)
    fi
    echo "$(date -Is) placed $role pid=$pid" >>"$log"
}

while :; do
    # after a crash or power cut, mark the last exit clean so no "restore pages?" bubble appears
    prefs="$profile/Default/Preferences"
    [[ -f "$prefs" ]] && sed -i -e 's/"exit_type":"[A-Za-z]*"/"exit_type":"Normal"/' \
        -e 's/"exited_cleanly":false/"exited_cleanly":true/' "$prefs"
    echo "$(date -Is) start $role $url" >>"$log"
    /usr/bin/vivaldi-stable --app="$url" --user-data-dir="$profile" --password-store=basic \
        --ozone-platform=wayland --no-first-run --no-default-browser-check --noerrdialogs \
        --disable-session-crashed-bubble --disable-features=TranslateUI >>"$log" 2>&1 &
    pid=$!   # the launcher execs vivaldi-bin, so this is the window's process
    place "$pid"
    wait "$pid"
    echo "$(date -Is) exit $role rc=$?" >>"$log"
    sleep 2
done
