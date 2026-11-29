#!/usr/bin/env bash
# Turn booth events in the user journal into phone alerts (booth-notify.sh -> ntfy).
#
# Follows `journalctl --user -f` for lines the existing services already write; no service had to
# change. Every minute it also resends alerts spooled while the internet was down (booth-notify --flush).
#
#   Stream    live (scheduled or by hand) / NOT started (camera never answered, start failed) / connection dropped -> reconnected
#             after N s / ended (with duration and why) / relay gave up (restart limit)
#   Internet  router or internet DOWN (only arrives if it can) / back: one alert with the outage window
#             and cause, so a short outage gives exactly one message, after it ends     (wan-watch)
#   Capture   watchdog restarted ffmpeg-capture / gave up          (ffmpeg-capture-watch)
#   Recording ATEM has no disk while live / starts not taking      (atem-record follow)
#   FreeShow  GPU process exited                                   (freeshow-gpu-watch)
#   Line-out  wiring wrong / self-test failed: board ch 21 would lose speech (lineout-fallback, -selftest)
#   Board rec stream-audio recorder cannot capture the board            (stream-audio-record)
# Priority is "auto" (loud while live or Sunday 08:30-11:59, quiet otherwise) unless noted.
#
# BOOTH_ALERT_LOG_CMD: tests feed lines from a file instead of the live journal.

set -uo pipefail
NOTIFY="${BOOTH_NOTIFY:-${HOME}/bin/booth-notify.sh}"
log() { echo "[booth-alert-watch $(date +%T)] $*"; }
alert() { "$NOTIFY" "$@"; }
hm() { date -d "@$1" +%H:%M; }
dur() { local s=$1; printf '%dh %02dm' $((s / 3600)) $((s % 3600 / 60)); }

live_since=0 drop_at=0 stopping=0 end_reason="" sched_at=0

handle() {
    local line="$1" now; now=$(date +%s)
    case "$line" in
        *"starting livestream via start-live-stream.sh"*)
            sched_at=$now ;;   # the scheduled start is about to start the relay
        *"livestream started OK"*)
            # Normally already announced by the relay's "Started" line below; this covers a relay that was
            # already running when the scheduled start fired. stream-live dedupes the two.
            if (( live_since == 0 )); then
                live_since=$now; drop_at=0; end_reason=""
                alert --key stream-live --gap 300 --tags green_circle "Stream is live" "Livestream started $(hm "$now") (scheduled start)."
            fi ;;
        *"WARNING: no camera frame within"*)
            alert --key stream-notstarted --priority 5 --tags rotating_light "Stream NOT started" \
                "The camera never answered, so the scheduled livestream did not start. Power on the camera, then press Start Livestream." ;;
        *"ERROR: start-live-stream.sh failed"*)
            alert --key stream-notstarted --priority 5 --tags rotating_light "Stream NOT started" \
                "The scheduled start failed. Ops -> Health shows why; or press Start Livestream." ;;
        *"Stopping ffmpeg-srt-relay.service"*)
            stopping=1 ;;
        *"camera unreachable for"*"ending livestream"*)
            end_reason="camera switched off" ;;
        *"Stopped ffmpeg-srt-relay.service"*)
            if (( stopping )); then
                local d=""; (( live_since )) && d=" after $(dur $((now - live_since)))"
                alert --key stream-ended --gap 300 --tags checkered_flag "Stream ended" \
                    "Livestream ended $(hm "$now")${d}${end_reason:+ ($end_reason)}."
                live_since=0 drop_at=0 stopping=0 end_reason=""
            fi ;;
        *"ffmpeg-srt-relay.service: Failed with result"*|*"SRT hang/failure detected"*)
            if (( ! stopping && drop_at == 0 )); then
                drop_at=$now
                alert --key stream-drop --gap 120 --tags warning "Stream connection dropped" \
                    "The link to Subsplash dropped at $(hm "$now"); reconnecting automatically. Viewers may see a pause or hear a repeat."
            fi ;;
        *"Started ffmpeg-srt-relay.service"*)
            if (( drop_at )); then
                alert --key stream-back --gap 60 --tags white_check_mark "Stream reconnected" \
                    "Back after $((now - drop_at)) s."
                drop_at=0
            elif (( live_since == 0 )); then
                # Any start that is not a reconnect: the schedule, Start Livestream in the widget/dashboard,
                # or start-live-stream.sh by hand (2026-11-25: a hand-started stream sent no "live" alert).
                local how="started by hand"; (( sched_at && now - sched_at < 120 )) && how="scheduled start"
                live_since=$now; end_reason=""; sched_at=0
                alert --key stream-live --gap 300 --tags green_circle "Stream is live" "Livestream started $(hm "$now") (${how})."
            fi ;;
        *"ffmpeg-srt-relay"*"MAX restarts/hour"*|*"Start request repeated too quickly"*"srt-relay"*)
            alert --key relay-giveup --priority 5 --tags rotating_light "Stream relay gave up" \
                "Too many reconnects in an hour; the stream is down. Check the internet, then press Start Livestream." ;;
        # A "down" alert can rarely leave the building (the outage is the problem), so it is not queued
        # for later (--no-spool): a queued copy used to arrive AFTER "back", out of date. "Back" carries
        # the whole story instead.
        *"[wan-watch"*"internet DOWN"*)
            alert --no-spool --key wan --gap 300 --tags warning "Internet down" "The router answers but the internet does not (ISP / router WAN side). Since $(hm "$now")." ;;
        *"[wan-watch"*"router DOWN"*)
            alert --no-spool --key wan --gap 300 --tags warning "Booth network down" "The booth PC cannot reach the router (cable / switch / router). Since $(hm "$now")." ;;
        *"[wan-watch"*"back after"*)
            local secs=${line##*back after }; secs=${secs%% s*}; [[ $secs =~ ^[0-9]+$ ]] || secs=0
            local from; from=$(date -d "@$((now - secs))" +%H:%M:%S)
            if [[ $line == *"router back"* ]]; then
                alert --key wan-back --gap 60 --tags white_check_mark "Booth network back" \
                    "The booth PC lost the router ${from}-$(date -d "@$now" +%H:%M:%S) (${secs} s): cable / switch / router."
            else
                alert --key wan-back --gap 60 --tags white_check_mark "Internet back" \
                    "Internet was down ${from}-$(date -d "@$now" +%H:%M:%S) (${secs} s); the router stayed up (ISP / router WAN side)."
            fi ;;
        *"ffmpeg-capture unhealthy"*"restarting"*)
            alert --key capture-restart --gap 300 --tags warning "Capture restarted" \
                "The capture watchdog restarted video capture: ${line#*unhealthy (}" ;;
        *"ffmpeg-capture"*"MAX restarts/hour"*|*"[ffmpeg-capture-watch"*"MAX restarts/hour"*)
            alert --key capture-giveup --priority 5 --tags rotating_light "Capture keeps failing" \
                "Video capture restarted too often and the watchdog gave up. Power-cycle the ATEM (USB)." ;;
        *"WARNING: stream is live but the ATEM has no recording disk"*)
            alert --key atem-nodisk --gap 1800 --tags warning "ATEM not recording" "The stream is live but the ATEM has no recording disk." ;;
        *"start attempts without a recording"*)
            alert --key atem-nostart --gap 900 --tags warning "ATEM recording not starting" "The ATEM did not start recording; check the disk / record button." ;;
        *"LINE-OUT WIRING WRONG"*)
            alert --key lineout-wiring --gap 1800 --priority 4 --tags warning "PC audio line-out miswired" \
                "Board ch 21 would lose speech/vocals (stereo into a balanced input). The guard removed the wrong link; if this repeats, use the USB return channels for PC audio." ;;
        *"LINE-OUT SELF-TEST FAILED"*)
            alert --key lineout-selftest --gap 21600 --priority 4 --tags rotating_light "PC audio self-test FAILED" \
                "After a system change, PC audio on board ch 21 would lose speech/vocals. Use the USB return channels for PC audio until fixed (lineout-mono-test.sh)." ;;
        *"BOARD RECORDING FAILING"*)
            alert --key board-rec --gap 1800 --tags warning "Board audio not recording" \
                "${line#*BOARD RECORDING FAILING: }" ;;
        *"FreeShow GPU process exited"*)
            alert --key fs-gpu --gap 600 --tags warning "FreeShow graphics restarted" \
                "FreeShow's GPU process exited (outputs may have blinked). Details saved by freeshow-gpu-watch." ;;
    esac
}

log "following the user journal; alerts via $NOTIFY"
( while true; do sleep 60; "$NOTIFY" --flush >/dev/null 2>&1; done ) &
FLUSHER=$!
trap 'kill $FLUSHER 2>/dev/null' EXIT

bash -c "${BOOTH_ALERT_LOG_CMD:-journalctl --user -f -n 0 -o cat}" 2>/dev/null | while IFS= read -r line; do
    handle "$line"
done
