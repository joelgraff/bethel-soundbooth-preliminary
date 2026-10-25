#!/bin/bash
# stream-audio-record.sh — record the livestream mix (PreSonus USB return channels 33/34) to a
# stereo FLAC file under ~/Recordings/stream-audio/. Run by stream-audio-record.service
# (started by stream-audio-follow.service with the livestream, or by hand / the dashboard panel).
#
# Raw ALSA, not PipeWire: PipeWire's capture of the 32SX reads all-zero (see record-board.sh and
# memory presonus_32sx_pipewire_capture_broken). The device is fixed at 64 channels and is
# exclusive, so this cannot run together with a dashboard Board Recording.
#
# Bandwidth/health monitor: every 5 s a JSON state file (read by the dashboard and the health
# check) gets file size, growth rate, arecord overruns and kernel USB errors since start.
# Capture is a constant 64ch x 32-bit x 48 kHz = ~98 Mbit/s (~12 MB/s) of the bus's 480 Mbit/s.
#
# Usage: stream-audio-record.sh            (record until stopped)
#        stream-audio-record.sh --stopped  (ExecStopPost: mark the state file idle)

set -uo pipefail

DEVICE="${STREAM_AUDIO_ALSA_DEVICE:-hw:CARD=S32SX,DEV=0}"
CH_L="${STREAM_AUDIO_CH_L:-33}"
CH_R="${STREAM_AUDIO_CH_R:-34}"
OUT_DIR="${STREAM_AUDIO_OUT_DIR:-$HOME/Recordings/stream-audio}"
STATE_DIR="$HOME/.local/state/soundbooth"
STATE="$STATE_DIR/stream-audio.json"
LAST="$STATE_DIR/stream-audio.last"   # "<file>\t<start epoch>" of the current/last recording
ERR="$STATE_DIR/stream-audio-arecord.err"
USB_ERR_RE='xhci.*(error|died|halt|reset|stall)|usb [0-9.-]+: (reset|USB disconnect)|snd-usb.*(error|failed)'

mkdir -p "$STATE_DIR" "$OUT_DIR"

write_state() {  # recording file started bytes kbps overruns usb_errors
    printf '{"recording": %s, "file": "%s", "started": %s, "bytes": %s, "kbps": %s, "overruns": %s, "usb_errors": %s, "updated": %s}\n' \
        "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$(date +%s)" >"$STATE.tmp" && mv "$STATE.tmp" "$STATE"
}

if [[ "${1:-}" == "--stopped" ]]; then
    IFS=$'\t' read -r file started <"$LAST" 2>/dev/null || { file=""; started=0; }
    bytes=$(stat -c %s "$file" 2>/dev/null || echo 0)
    write_state false "$(basename "$file")" "${started:-0}" "$bytes" 0 0 0
    exit 0
fi

OUT="$OUT_DIR/stream-audio-$(date +%Y-%m-%d_%H%M).flac"
[[ -e "$OUT" ]] && OUT="${OUT%.flac}-$(date +%S).flac"
START=$(date +%s)
printf '%s\t%s\n' "$OUT" "$START" >"$LAST"
: >"$ERR"
write_state true "$(basename "$OUT")" "$START" 0 0 0 0   # fresh state now, not after the first 5 s tick

monitor() {
    local prev=0 bytes overruns usb
    while sleep 5; do
        bytes=$(stat -c %s "$OUT" 2>/dev/null || echo 0)
        overruns=$(grep -ci 'overrun' "$ERR" 2>/dev/null)
        usb=$(journalctl -k --since "@$START" --no-pager -q 2>/dev/null | grep -ciE "$USB_ERR_RE")
        write_state true "$(basename "$OUT")" "$START" "$bytes" "$(( (bytes - prev) / 5 / 1000 ))" \
            "${overruns:-0}" "${usb:-0}"
        prev=$bytes
    done
}
monitor &
MON=$!
trap 'kill $MON 2>/dev/null' EXIT

echo "stream-audio: recording USB ${CH_L}/${CH_R} from $DEVICE -> $OUT"
# arecord -> FIFO -> ffmpeg (pan picks the two raw channels, 0-indexed; -bits_per_raw_sample 24 keeps
# the FLAC at 24-bit). A stop (SIGTERM, KillMode=mixed) ends arecord only; ffmpeg then sees EOF and
# finalizes the file. Killing both at once left a FLAC without its header totals.
FIFO="$STATE_DIR/stream-audio.fifo"
rm -f "$FIFO"; mkfifo "$FIFO"
arecord -D "$DEVICE" -f S32_LE -r 48000 -c 64 -t raw >"$FIFO" 2>"$ERR" &
AR=$!
ffmpeg -hide_banner -loglevel warning -f s32le -ar 48000 -ac 64 -i "$FIFO" \
    -af "pan=stereo|c0=c$((CH_L - 1))|c1=c$((CH_R - 1))" \
    -c:a flac -sample_fmt s32 -bits_per_raw_sample 24 -y "$OUT" &
FF=$!
STOP=0
trap 'STOP=1; kill $AR 2>/dev/null' TERM INT
while kill -0 $FF 2>/dev/null; do wait $FF; done
wait $FF; ff_rc=$?
wait $AR 2>/dev/null; rm -f "$FIFO"
# Not asked to stop but the capture ended (USB drop, board off, device busy): fail so systemd restarts.
(( STOP )) && exit 0
exit $(( ff_rc ? ff_rc : 1 ))
