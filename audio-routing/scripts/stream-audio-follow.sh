#!/bin/bash
# stream-audio-follow.sh — start the stream-audio recorder with the livestream, stop it after.
# Same shape as atem-record-follow: starts ~10 s after ffmpeg-srt-relay goes active, stops 2 min
# after it ends. It only stops what it started (or adopted while live): a recording you start by
# hand while no stream is live is left alone. If you STOP it by hand while live, it stays off
# for the rest of that stream (a crash is not a manual stop and is retried).

RELAY="${STREAM_AUDIO_RELAY_UNIT:-ffmpeg-srt-relay.service}"
REC=stream-audio-record.service
START_AFTER=10
STOP_GRACE="${STREAM_AUDIO_STOP_GRACE:-120}"
RETRY=30
POLL=5

log() { echo "stream-audio-follow: $*"; }
state() { systemctl --user is-active "$1" 2>/dev/null; }

live_since=0 last_live=0 last_try=0 owned=0 suppress=0 prev_rec=0
log "following $RELAY; stop ${STOP_GRACE}s after it ends"
while sleep "$POLL"; do
    now=$(date +%s)
    live=0; [[ "$(state $RELAY)" == active ]] && live=1
    rec_state=$(state $REC)
    rec=0; [[ $rec_state == active || $rec_state == activating ]] && rec=1

    if (( live )); then
        last_live=$now
        (( live_since )) || live_since=$now
    else
        live_since=0
        suppress=0
    fi

    # Active -> inactive while live, and we did not do it: the operator stopped it. Leave it off.
    if (( live && prev_rec && !rec )) && [[ $rec_state == inactive ]]; then
        suppress=1
        owned=0
        log "stopped by hand while live — not restarting until the next stream"
    fi

    if (( live && rec && !owned )); then
        owned=1
        log "recording already running while live — adopting it"
    fi

    if (( live && !rec && !suppress && now - live_since >= START_AFTER && now - last_try >= RETRY )); then
        last_try=$now
        [[ $rec_state == failed ]] && systemctl --user reset-failed "$REC" 2>/dev/null
        log "stream live -> start recording"
        systemctl --user start "$REC" && { owned=1; rec=1; }
    fi

    if (( !live && rec && owned && now - last_live >= STOP_GRACE )); then
        log "stream ended $((now - last_live))s ago -> stop recording"
        systemctl --user stop "$REC"
        owned=0
        rec=0
    fi
    (( rec )) || owned=0
    prev_rec=$rec
done
