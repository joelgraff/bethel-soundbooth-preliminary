#!/usr/bin/env bash
# Pre-service phone check, keyed to the livestream schedule (weekly livestream-autostart.timer and a
# one-time livestream-once.timer), so it follows any schedule change by itself. Its camera and
# internet pings run only inside these windows (network checks only before / during a livestream). Run every 5 min by booth-preflight.timer; acts at most once per start:
#   from 25 min before a scheduled start   wake the camera from standby (camera-power.py, via the
#                                      dashboard); retried every 5 min until it is on, then left alone
#   ~15 min before a scheduled start   one "Ready" / "NOT ready" alert listing board, ATEM, capture,
#                                      camera, internet, disk and any health FAILs
#   ~12 min after a scheduled start    "Stream not live yet" if the relay is not running
#                                      (livestream-autostart starts it on time, camera or not;
#                                      booth-alert-watch reports a failed start)
#
#   booth-preflight.sh            timer mode (does nothing outside those windows)
#   booth-preflight.sh --now      run the readiness check now and send it (manual test)
#
# Test hooks: BOOTH_PREFLIGHT_NOW / _NEXT / _LAST (epoch seconds), BOOTH_PREFLIGHT_STATE (stamp dir),
# BOOTH_PREFLIGHT_SKIP_CHECKS=1 (timing only; also no camera wake unless BOOTH_CAMERA_POWER is set),
# BOOTH_CAMERA_POWER (stand-in for camera-power.py).

set -uo pipefail
NOTIFY="${BOOTH_NOTIFY:-${HOME}/bin/booth-notify.sh}"
if [[ "${BOOTH_PREFLIGHT_SKIP_CHECKS:-0}" == 1 ]]; then CAMERA_POWER="${BOOTH_CAMERA_POWER:-}"
else CAMERA_POWER="${BOOTH_CAMERA_POWER:-${HOME}/bin/camera-power.py}"; fi
STATE="${BOOTH_PREFLIGHT_STATE:-${HOME}/.local/state/soundbooth/preflight}"
mkdir -p "$STATE"
now="${BOOTH_PREFLIGHT_NOW:-$(date +%s)}"

to_epoch() { [[ -n "$1" && "$1" != n/a && "$1" != 0 ]] && date -d "$1" +%s 2>/dev/null || echo 0; }
# Next start = the sooner of the weekly timer and a one-time start (livestream-once.timer, e.g. a
# Christmas Eve service); before 2026-12-20 only the weekly timer counted, so a special event got no
# readiness alert. Last start = when the scheduled-start job last ran (both timers start
# livestream-autostart.service; the one-time timer deletes itself after firing, so its own
# LastTrigger can't be read afterwards).
# shellcheck source=livestream-window.sh
source "$(dirname "${BASH_SOURCE[0]}")/livestream-window.sh"
next="${BOOTH_PREFLIGHT_NEXT:-$(livestream_next_start)}"
if [[ -z "${BOOTH_PREFLIGHT_LAST:-}" ]]; then
    last=$(to_epoch "$(systemctl --user show livestream-autostart.timer -p LastTriggerUSec --value 2>/dev/null)")
    job=$(to_epoch "$(systemctl --user show livestream-autostart.service -p ExecMainStartTimestamp --value 2>/dev/null)")
    (( job > last )) && last=$job
else
    last="$BOOTH_PREFLIGHT_LAST"
fi

camera_line() {  # prints "<ok 0/1> <line>". The camera answers ping in standby, so ask for its power state.
    local cam_ip="" state=""
    [[ -n "$CAMERA_POWER" ]] && state=$("$CAMERA_POWER" status 2>/dev/null)
    case "$state" in
        on)      echo "1 ✓ Camera on"; return ;;
        standby) echo "0 ✗ Camera in standby — press Wake camera in the camera widget (the stream starts without it)"; return ;;
        waking)  echo "0 ✗ Camera still waking up — check its picture (the stream starts without it)"; return ;;
        unreachable) echo "0 ✗ Camera not answering — check its power (the stream starts without it)"; return ;;
    esac
    # The dashboard couldn't say: at least see whether the camera is on the network.
    # shellcheck disable=SC1090
    [[ -f "$HOME/.config/soundbooth/camera.conf" ]] && cam_ip=$(source "$HOME/.config/soundbooth/camera.conf"; echo "${CAMERA_NETWORK_IP:-}")
    if [[ -n "$cam_ip" ]] && ping -c 2 -W 1 "$cam_ip" >/dev/null 2>&1; then echo "1 ✓ Camera on the network (could be in standby: check its picture)"
    else echo "0 ✗ Camera not answering — check its power (the stream starts without it)"; fi
}

readiness() {  # prints "<ok 0/1>\n<lines>"
    local ok=1 out="" cam lsusb_out
    if [[ "${BOOTH_PREFLIGHT_SKIP_CHECKS:-0}" == 1 ]]; then printf '1\n(checks skipped)\n'; return; fi
    lsusb_out=$(lsusb 2>/dev/null || true)
    if grep -qi '194f:0809' <<< "$lsusb_out"; then out+="✓ Board (PreSonus) on"$'\n'; else out+="✗ Board (PreSonus) not on USB — power it on"$'\n'; ok=0; fi
    if grep -qi '1edb:' <<< "$lsusb_out" && [[ -e /dev/video0 ]]; then out+="✓ ATEM on"$'\n'; else out+="✗ ATEM not on USB — power it on"$'\n'; ok=0; fi
    if systemctl --user is-active --quiet ffmpeg-capture.service && pgrep -f 'ffmpeg .*-f v4l2' >/dev/null; then out+="✓ Capture running"$'\n'; else out+="✗ Capture not running"$'\n'; ok=0; fi
    cam=$(camera_line); out+="${cam#* }"$'\n'; [[ "${cam%% *}" == 1 ]] || ok=0
    if ping -c 2 -W 2 1.1.1.1 >/dev/null 2>&1 || ping -c 2 -W 2 8.8.8.8 >/dev/null 2>&1; then out+="✓ Internet"$'\n'; else out+="✗ No internet"$'\n'; ok=0; fi
    local free_root free_home
    free_root=$(df -BG --output=avail / | tail -1 | tr -dc 0-9); free_home=$(df -BG --output=avail /home | tail -1 | tr -dc 0-9)
    if (( free_root >= 3 && free_home >= 20 )); then out+="✓ Disk space"$'\n'; else out+="✗ Low disk space (/ ${free_root} GB, /home ${free_home} GB free)"$'\n'; ok=0; fi
    local fails
    fails=$("$HOME/bin/soundbooth-health.sh" --json 2>/dev/null | python3 -I -c '
import json,sys
try: d=json.load(sys.stdin)
except Exception: sys.exit()
for c in d.get("checks",[]):
    if c.get("level")=="FAIL": print("✗ "+c["message"][:90])' | head -3)
    [[ -n "$fails" ]] && { out+="$fails"$'\n'; ok=0; }
    printf '%s\n%s' "$ok" "$out"
}

# Monthly reminder (not a check: the booth can't see Subsplash's Facebook link, which Facebook can revoke
# silently; it lapsed unnoticed around late Nov 2026). Added to the "Ready" alert at most once per 28 days.
# Skipped when checks are skipped (tests) and by --now (manual test sends).
fb_reminder() {
    [[ "${BOOTH_PREFLIGHT_SKIP_CHECKS:-0}" == 1 || "${BOOTH_PREFLIGHT_MANUAL:-0}" == 1 ]] && return
    local stamp="$STATE/fb-reminder" last=0
    [[ -f "$stamp" ]] && last=$(cat "$stamp" 2>/dev/null)
    [[ "$last" =~ ^[0-9]+$ ]] || last=0
    (( now - last >= 28*86400 )) || return
    echo "$now" > "$stamp"
    printf '%s' $'\n'"Monthly: check Subsplash still shows Facebook as connected (Facebook can drop it silently). Steps: docs/facebook-link.md"
}

send_readiness() {
    local when="$1" r ok lines
    r=$(readiness); ok=$(head -1 <<< "$r"); lines=$(tail -n +2 <<< "$r")
    (( ok )) && lines+=$(fb_reminder)
    if (( ok )); then
        "$NOTIFY" --key preflight --gap 0 --priority 3 --tags white_check_mark "Ready for the stream" "Stream starts ${when}."$'\n'"$lines"
    else
        "$NOTIFY" --key preflight --gap 0 --priority 4 --tags warning "NOT ready for the stream" "Stream starts ${when}."$'\n'"$lines"
    fi
}

if [[ "${1:-}" == --now ]]; then
    BOOTH_PREFLIGHT_MANUAL=1
    send_readiness "$( (( next )) && date -d "@$next" '+%a %H:%M' || echo 'when scheduled' )"; exit 0
fi

# Wake the camera (operator 2026-12-22). Stamped only once it is on, so a failed try is repeated by the
# next timer run, and a camera put back in standby on purpose afterwards is left alone. Runs before the
# readiness check below, so that one reports the result.
if (( next > now && next - now <= 25*60 )) && [[ -n "$CAMERA_POWER" && "$(cat "$STATE/woke" 2>/dev/null)" != "$next" ]]; then
    if err=$("$CAMERA_POWER" on 2>&1 >/dev/null); then
        echo "$next" > "$STATE/woke"
        echo "preflight: camera is on"
    else
        echo "preflight: camera not woken: ${err:-no reason given}"
    fi
fi
# 15 min before (window 12..18 min, so a 5-min timer always lands in it once)
if (( next > now )); then
    left=$(( next - now ))
    if (( left >= 12*60 && left < 18*60 )) && [[ "$(cat "$STATE/before" 2>/dev/null)" != "$next" ]]; then
        echo "$next" > "$STATE/before"
        send_readiness "at $(date -d "@$next" +%H:%M)"
        echo "preflight: readiness sent for $(date -d "@$next" '+%F %H:%M')"
    fi
fi
# 12 min after (window 12..18 min)
if (( last > 0 && now > last )); then
    since=$(( now - last ))
    if (( since >= 12*60 && since < 18*60 )) && [[ "$(cat "$STATE/after" 2>/dev/null)" != "$last" ]]; then
        echo "$last" > "$STATE/after"
        # BOOTH_PREFLIGHT_LIVE=0/1: tests set the stream state instead of reading the real relay.
        if [[ "${BOOTH_PREFLIGHT_LIVE:-}" == 0 ]] || { [[ -z "${BOOTH_PREFLIGHT_LIVE:-}" ]] \
                && ! systemctl --user is-active --quiet ffmpeg-srt-relay.service; }; then
            "$NOTIFY" --key preflight-notlive --gap 0 --priority 4 --tags warning "Stream not live yet" \
                "Scheduled for $(date -d "@$last" +%H:%M) but not streaming. Press Start Livestream; if that fails, Ops -> Health shows why."
            echo "preflight: not-live alert sent"
        fi
    fi
fi
exit 0
