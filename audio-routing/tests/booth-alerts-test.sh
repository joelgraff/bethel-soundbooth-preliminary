#!/bin/bash
# Tests for the phone-alert layer: booth-alert-watch.sh (journal line -> alert), booth-preflight.sh
# (schedule-keyed timing) and booth-notify.sh (dedupe). Everything runs in DRY-RUN: nothing is sent.
# exit 0 = pass.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; S="$HERE/../scripts"
W="$(mktemp -d)"; trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$W"' EXIT
FAILED=0
# No `cmd | grep -q` under pipefail: grep exits at the first match, cmd gets SIGPIPE and the check
# fails at random (project memory: pipefail_grep_q_race). Capture output, then match.
check() { if eval "$2"; then echo "  ok   - $1"; else echo "  FAIL - $1"; FAILED=$((FAILED+1)); fi; }
export BOOTH_NOTIFY_DRY_RUN=1 BOOTH_NOTIFY_STATE="$W/state" BOOTH_NOTIFY_SPOOL="$W/spool" BOOTH_NOTIFY_CONF="$W/notify.conf"
echo "NTFY_TOPIC=booth-test" > "$W/notify.conf"
export BOOTH_NOTIFY="$S/booth-notify.sh"

echo "== booth-alert-watch: journal lines -> alerts"
cat > "$W/feed.log" <<'EOF'
[livestream-autostart 09:23:01] livestream started OK
ffmpeg-srt-relay.service: Main process exited, code=exited, status=251/n/a
ffmpeg-srt-relay.service: Failed with result 'exit-code'.
ffmpeg-srt-relay.service: Scheduled restart job, restart counter is at 1.
Started ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream).
[wan-watch 10:35:20] internet DOWN (router 192.168.2.1 OK): ISP / router WAN side
[wan-watch 10:35:40] internet back after 20 s
[ffmpeg-capture-watch 10:40:00] ffmpeg-capture unhealthy (audio: xrun loop) — restarting [hour count 1/6]
atem-record: WARNING: stream is live but the ATEM has no recording disk
[freeshow-gpu-watch 10:45:00] FreeShow GPU process exited (stream live: 1) -> /x
[livestream-camera-watch 10:48:00] camera unreachable for 60s — ending livestream
Stopping ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream)...
Stopped ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream).
[livestream-autostart 09:43:00] ERROR: start-live-stream.sh failed (exit 1)
[lineout-fallback 10:50:00] LINE-OUT WIRING WRONG (board ch 21 would lose speech/vocals): WRONG: FIXED: removed x -> y
FAIL: LINE-OUT SELF-TEST FAILED: centre (speech) missing at ch 21 (-105.4 dBFS)
stream-audio: BOARD RECORDING FAILING: the board refused USB capture 3 times in a row (kernel: usb_set_interface failed (-71)). Power-cycle the board after the service.
unrelated line that must not alert
EOF
BOOTH_ALERT_LOG_CMD="cat $W/feed.log" timeout 10 "$S/booth-alert-watch.sh" > "$W/out.log" 2>&1
A="$W/out.log"
has() { grep -q -- "$1" "$A"; }
check "stream live alert"                       'has "title=Stream is live"'
check "drop alert (once, not per systemd line)"  '[[ $(grep -c "title=Stream connection dropped" "$A") == 1 ]]'
check "reconnected alert with seconds"           'grep -q "title=Stream reconnected message=Back after [0-9]* s" "$A"'
check "internet down + back"                     'has "title=Internet down" && has "title=Internet back"'
check "back alert gives the outage window + length" 'grep -qE "title=Internet back message=Internet was down [0-9:]{8}-[0-9:]{8} \(20 s\)" "$A"'
check "down alert is never queued for later"       'grep -q -- "--no-spool" "$S/booth-alert-watch.sh" && ! grep -q "Network back" "$A"'
check "capture restart with reason"              'has "title=Capture restarted message=The capture watchdog restarted video capture: audio: xrun loop"'
check "ATEM no disk"                             'has "title=ATEM not recording"'
check "FreeShow GPU exit"                        'has "title=FreeShow graphics restarted"'
check "deliberate stop -> ended, with reason"    'grep -q "title=Stream ended message=Livestream ended .*(camera switched off)" "$A"'
check "deliberate stop is NOT a drop"            '[[ $(grep -c "title=Stream connection dropped" "$A") == 1 ]]'
check "scheduled start failed -> urgent"         'has "priority=5 tags=rotating_light title=Stream NOT started"'
check "line-out miswired"                        'has "title=PC audio line-out miswired"'
check "line-out self-test failed"                'has "title=PC audio self-test FAILED"'
check "board recording failing, with reason"     'has "title=Board audio not recording message=the board refused USB capture 3 times"'
check "unrelated line ignored"                   '! grep -q "unrelated" "$A"'

echo "== booth-alert-watch: live alert for hand and scheduled starts"
live_feed() {  # lines... -> alert output (fresh dedupe state each time)
    rm -rf "$W/state"; printf '%s\n' "$@" > "$W/live.log"
    BOOTH_ALERT_LOG_CMD="cat $W/live.log" timeout 10 "$S/booth-alert-watch.sh" 2>&1
}
STARTED="Started ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream)."
out=$(live_feed "$STARTED")
check "hand start -> live alert, says by hand"      '[[ $(grep -c "title=Stream is live" <<<"$out") == 1 && "$out" == *"(started by hand)"* ]]'
out=$(live_feed "[livestream-autostart 09:23:00] starting livestream via start-live-stream.sh" "$STARTED" \
                "[livestream-autostart 09:23:01] livestream started OK")
check "scheduled start -> ONE live alert, says scheduled" '[[ $(grep -c "title=Stream is live" <<<"$out") == 1 && "$out" == *"(scheduled start)"* ]]'
out=$(live_feed "$STARTED" "ffmpeg-srt-relay.service: Failed with result 'exit-code'." "$STARTED")
check "reconnect is not a second live alert"         '[[ $(grep -c "title=Stream is live" <<<"$out") == 1 && "$out" == *"title=Stream reconnected"* ]]'

echo "== booth-alert-watch: board USB not connecting, only while the booth is in use"
usb_feed() {  # n lines, counters as on a midweek day with the board off
    local i a=(); for ((i = 0; i < $1; i++)); do a+=("presonus-foh-bridge.service: Scheduled restart job, restart counter is at $((900 + i))."); done
    live_feed "${a[@]}"
}
usb_alerts() { grep -c "title=Board USB not connecting" <<<"$out"; }
out=$(LIVESTREAM_WINDOW=0 BOOTH_ALERT_ATEM_DEV="$W/none" usb_feed 20)
check "booth off midweek (ATEM off, no stream due): no alert" '[[ $(usb_alerts) == 0 ]]'
out=$(LIVESTREAM_WINDOW=0 BOOTH_ALERT_ATEM_DEV=/dev/null usb_feed 4)
check "ATEM on, 4 retries: no alert yet"             '[[ $(usb_alerts) == 0 ]]'
out=$(LIVESTREAM_WINDOW=0 BOOTH_ALERT_ATEM_DEV=/dev/null usb_feed 20)
check "ATEM on, board missing: one alert, at the 5th" '[[ $(usb_alerts) == 1 && "$out" == *"5 failed tries"* ]]'
check "one per outage by itself, not only by the notify gap" '[[ "$out" != *suppressed* ]]'
out=$(LIVESTREAM_WINDOW=1 BOOTH_ALERT_ATEM_DEV="$W/none" usb_feed 6)
check "stream due soon, ATEM still off: alert"       '[[ $(usb_alerts) == 1 ]]'

echo "== booth-alert-watch: camera lost/back; capture restart bounces the relay"
out=$(live_feed "[livestream-camera-watch 09:50:00] CAMERA LOST while live for 61s (192.0.2.1) — stream kept running (protected for another 100 min); switch the ATEM to slides or a placard" \
                "[livestream-camera-watch 09:52:00] CAMERA BACK while live after 180s (192.0.2.1) — switch the ATEM back to the camera when ready")
check "camera lost -> urgent alert, says stream still live" '[[ "$out" == *"priority=5 tags=rotating_light title=Camera lost - stream still live"* ]]'
check "camera back -> alert with seconds"                  '[[ "$out" == *"title=Camera back message=Camera video is back after 180 s."* ]]'
CAPSTOP="Stopping ffmpeg-capture.service - FFmpeg ATEM capture → local UDP for DP-4 display + livestream relay..."
out=$(live_feed "$STARTED" "$CAPSTOP" \
                "Stopping ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream)..." \
                "Stopped ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream)." \
                "$STARTED")
check "capture restart bounce: no false Stream ended"      '[[ "$out" != *"title=Stream ended"* ]]'
check "capture restart bounce: no second Stream is live"   '[[ $(grep -c "title=Stream is live" <<<"$out") == 1 ]]'
out=$(live_feed "$STARTED" \
                "Stopping ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream)..." \
                "Stopped ffmpeg-srt-relay.service - FFmpeg SRT relay (local capture → Subsplash livestream).")
check "plain Stop still sends Stream ended"                '[[ "$out" == *"title=Stream ended"* ]]'

echo "== booth-notify: dedupe"
rm -rf "$W/state"
"$S/booth-notify.sh" --key k "T" "one" > "$W/n.log" 2>&1; "$S/booth-notify.sh" --key k "T" "two" >> "$W/n.log" 2>&1
check "second identical alert suppressed" '[[ $(grep -c "^DRY-RUN" "$W/n.log") == 1 ]] && grep -q suppressed "$W/n.log"'

echo "== booth-notify: failed send queued, unless --no-spool"
printf 'NTFY_SERVER=http://127.0.0.1:9\nNTFY_TOPIC=x\n' > "$W/dead.conf"   # nothing listens: every send fails
rm -rf "$W/state" "$W/sp"
BOOTH_NOTIFY_DRY_RUN=0 BOOTH_NOTIFY_CONF="$W/dead.conf" BOOTH_NOTIFY_SPOOL="$W/sp" "$S/booth-notify.sh" --no-spool --key a "Down" "x" >/dev/null 2>&1
check "--no-spool: nothing queued"   '[[ ! -s "$W/sp" ]]'
BOOTH_NOTIFY_DRY_RUN=0 BOOTH_NOTIFY_CONF="$W/dead.conf" BOOTH_NOTIFY_SPOOL="$W/sp" "$S/booth-notify.sh" --key b "Other" "x" >/dev/null 2>&1
check "default: queued for retry"    'grep -q "Other" "$W/sp"'

echo "== booth-preflight: timing (checks skipped)"
export BOOTH_PREFLIGHT_SKIP_CHECKS=1 BOOTH_PREFLIGHT_STATE="$W/pf" BOOTH_PREFLIGHT_LIVE=0   # not the real stream
T=1800000000   # a scheduled start
pf() { rm -rf "$W/state"; BOOTH_PREFLIGHT_NOW=$1 BOOTH_PREFLIGHT_NEXT=$2 BOOTH_PREFLIGHT_LAST=$3 "$S/booth-preflight.sh" 2>&1; }
check "30 min before: nothing"                '[[ -z "$(pf $((T-1800)) $T 0)" ]]'
check "15 min before: readiness sent"         '[[ "$(pf $((T-900)) $T 0)" == *"title=Ready for the stream"* ]]'
check "...only once per start"                '[[ -z "$(pf $((T-780)) $T 0 | grep DRY-RUN)" ]]'
check "12 min after, not live: alert"         '[[ "$(pf $((T+780)) 0 $T)" == *"title=Stream not live yet"* ]]'
check "...only once per start"                '[[ -z "$(pf $((T+900)) 0 $T | grep DRY-RUN)" ]]'
check "no schedule at all: nothing"           '[[ -z "$(pf $T 0 0)" ]]'

echo "== booth-preflight: camera wake before a start (fake camera-power)"
printf '#!/usr/bin/env bash\necho "$1" >> "%s/cam.calls"\n[[ $1 == status ]] && { cat "%s/cam.state"; exit; }\n[[ -e "%s/cam.fail" ]] && { echo "camera not answering" >&2; exit 1; }\necho on\n' "$W" "$W" "$W" > "$W/cam"
chmod +x "$W/cam"; export BOOTH_CAMERA_POWER="$W/cam"
wakes() { local n; n=$(grep -c '^on$' "$W/cam.calls" 2>/dev/null); echo "${n:-0}"; }
rm -rf "$W/pf"; : > "$W/cam.calls"
pf $((T-1740)) $T 0 >/dev/null;               check "29 min before: camera left alone"        '[[ $(wakes) == 0 ]]'
touch "$W/cam.fail"; out=$(pf $((T-1440)) $T 0)
check "24 min before: wake tried, failure logged"  '[[ $(wakes) == 1 && "$out" == *"camera not woken: camera not answering"* ]]'
rm "$W/cam.fail"; pf $((T-1140)) $T 0 >/dev/null; check "19 min before: tried again, on"      '[[ $(wakes) == 2 ]]'
out=$(pf $((T-840)) $T 0)
check "once on, not woken again; readiness still sent" '[[ $(wakes) == 2 && "$out" == *"title=Ready for the stream"* ]]'
pf $((T+780)) 0 $T >/dev/null;                check "after the start: camera left alone"      '[[ $(wakes) == 2 ]]'
pf $((T+604800-600)) $((T+604800)) 0 >/dev/null; check "next start (booted 10 min before): woken" '[[ $(wakes) == 3 ]]'
line() { echo "$1" > "$W/cam.state"; bash -c 'CAMERA_POWER=$1; eval "$(sed -n "/^camera_line()/,/^}/p" "$2")"; camera_line' _ "$W/cam" "$S/booth-preflight.sh"; }
check "readiness line: on is OK"              '[[ "$(line on)" == "1 ✓ Camera on" ]]'
check "readiness line: standby is NOT ok"     '[[ "$(line standby)" == "0 ✗ Camera in standby"* ]]'
check "readiness line: unreachable is NOT ok" '[[ "$(line unreachable)" == "0 ✗ Camera not answering"* ]]'
unset BOOTH_CAMERA_POWER

echo; if (( FAILED )); then echo "=== $FAILED failed ==="; exit 1; else echo "=== all passed ==="; fi
