#!/bin/bash
# spotify-volume-guard.sh — keep Spotify's PipeWire stream volume at or below a ceiling (default 50%).
#
# WHY
# Spotify applies its own in-app volume to its stream when playback starts and whenever
# the slider moves, so a level set once by ensure-audio-routes.sh is lost (the stream
# sat at 100% on 2026-10-25). Operator wants Spotify held at 50%.
#
# WHAT IT DOES
# Reacts to PulseAudio/PipeWire sink-input events (pactl subscribe), plus a slow sweep,
# and lowers every Spotify sink-input above the ceiling to the ceiling. It only ever
# LOWERS: a volume already below the ceiling is left alone, so the operator can still
# turn Spotify down. It never touches any other stream, the sinks, or the Mixer/FOH path.
#
# Usage: spotify-volume-guard.sh          run forever (spotify-volume-guard.service)
#        spotify-volume-guard.sh --once   clamp once and exit
# Override: SPOTIFY_VOLUME_PCT (default 50, same variable as ensure-audio-routes.sh)

set -uo pipefail

APP="${SPOTIFY_GUARD_APP:-spotify}"
CEIL_PCT="${SPOTIFY_VOLUME_PCT:-50}"
SWEEP_SEC=10

log() { printf '[spotify-volume-guard %(%H:%M:%S)T] %s\n' -1 "$*"; }

# "<input id>\t<highest channel volume %>" for each sink-input whose application.name or
# application.process.binary is Spotify (case-insensitive).
spotify_inputs() {
    pactl list sink-inputs 2>/dev/null | awk -v app="$APP" '
        BEGIN { RS = ""; FS = "\n" }
        {
            id = ""; pct = -1; hit = 0
            for (i = 1; i <= NF; i++) {
                line = $i; sub(/^[ \t]+/, "", line)
                if (line ~ /^Sink Input #/) { id = line; sub(/^Sink Input #/, "", id) }
                else if (line ~ /^Volume:/) {
                    n = split(line, parts, "/")
                    for (j = 1; j <= n; j++) if (parts[j] ~ /%/) {
                        v = parts[j]; gsub(/[^0-9]/, "", v)
                        if (v + 0 > pct) pct = v + 0
                    }
                }
                else if (tolower(line) == "application.name = \"" app "\"" ||
                         tolower(line) == "application.process.binary = \"" app "\"") hit = 1
            }
            if (hit && id != "") print id "\t" pct
        }'
}

clamp() {
    local id pct
    while IFS=$'\t' read -r id pct; do
        [[ -n "$id" && "$pct" =~ ^[0-9]+$ ]] || continue
        if (( pct > CEIL_PCT )); then
            if pactl set-sink-input-volume "$id" "${CEIL_PCT}%" 2>/dev/null; then
                log "Spotify input $id was ${pct}% -> ${CEIL_PCT}%"
            else
                log "WARNING: could not set volume on Spotify input $id"
            fi
        fi
    done < <(spotify_inputs)
}

if [[ "${1:-}" == "--once" ]]; then
    clamp
    exit 0
fi

log "holding Spotify at <= ${CEIL_PCT}%"
clamp
# Events wake the loop; a read timeout gives the periodic sweep. A burst of events is
# coalesced: after one wakeup, drain whatever else is already queued before clamping.
coproc EVENTS { pactl subscribe 2>/dev/null; }
while :; do
    if read -r -t "$SWEEP_SEC" -u "${EVENTS[0]}" line; then
        [[ "$line" == *"sink-input"* ]] || continue
        while read -r -t 0.2 -u "${EVENTS[0]}" _; do :; done
    elif ! kill -0 "$EVENTS_PID" 2>/dev/null; then
        log "pactl subscribe exited; restarting via systemd"
        exit 1
    fi
    clamp
done
