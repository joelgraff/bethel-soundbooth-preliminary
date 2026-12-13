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
# When the board refuses the capture (2026-11-22: kernel "usb_set_interface failed (-71)" all
# service long), no file is kept: a run that captured no audio deletes its empty FLAC, systemd backs
# off (5 s -> 2 min, see the unit), and after 3 failed runs in a row it logs
# "BOARD RECORDING FAILING: <reason>" (booth-alert-watch -> phone). Before this, every 5 s retry left
# an 8 KB header-only file: hundreds in one service.
#
# Usage: stream-audio-record.sh            (record until stopped)
#        stream-audio-record.sh --stopped  (ExecStopPost: mark the state file idle)

set -uo pipefail

DEVICE="${STREAM_AUDIO_ALSA_DEVICE:-hw:CARD=S32SX,DEV=0}"
CH_L="${STREAM_AUDIO_CH_L:-33}"
CH_R="${STREAM_AUDIO_CH_R:-34}"
OUT_DIR="${STREAM_AUDIO_OUT_DIR:-$HOME/Recordings/stream-audio}"
# Individual board channels, one mono FLAC each, from the same 64-ch capture (no extra USB load).
# Operator 2026-12-13: 1-24 except 21 (PC audio; 25/26 too). Empty = off. Kept CHANNEL_KEEP_DAYS days;
# the stream FLAC itself is kept forever.
CHANNELS="${STREAM_AUDIO_CHANNELS-1-20,22,23,24}"
CHANNEL_KEEP_DAYS="${STREAM_AUDIO_CHANNEL_KEEP_DAYS:-28}"
STATE_DIR="${STREAM_AUDIO_STATE_DIR:-$HOME/.local/state/soundbooth}"
STATE="$STATE_DIR/stream-audio.json"
LAST="$STATE_DIR/stream-audio.last"   # "<file>\t<start epoch>" of the current/last recording
ERR="$STATE_DIR/stream-audio-arecord.err"
FAILS="$STATE_DIR/stream-audio-failcount"   # consecutive runs that captured no audio
# "Captured audio" = at least 1 s of samples in the file (a FLAC of silence is tiny, so size can't tell).
FAIL_ALERT_AFTER=3
USB_ERR_RE='xhci.*(error|died|halt|reset|stall)|usb [0-9.-]+: (reset|USB disconnect)|snd-usb.*(error|failed)'

mkdir -p "$STATE_DIR" "$OUT_DIR"

# Kernel messages since this run started (tests point STREAM_AUDIO_KLOG_FILE at a fake log).
klog() {
    if [[ -n "${STREAM_AUDIO_KLOG_FILE:-}" ]]; then cat "$STREAM_AUDIO_KLOG_FILE" 2>/dev/null
    else journalctl -k --since "@$START" --no-pager -q -o cat 2>/dev/null; fi
}

write_state() {  # recording file started bytes kbps overruns usb_errors [error]
    local err; err=$(tr -d '"\\\n\t' <<<"${8:-}")   # keep the JSON valid
    printf '{"recording": %s, "file": "%s", "started": %s, "bytes": %s, "kbps": %s, "overruns": %s, "usb_errors": %s, "error": "%s", "updated": %s}\n' \
        "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$err" "$(date +%s)" >"$STATE.tmp" && mv "$STATE.tmp" "$STATE"
}

if [[ "${1:-}" == "--stopped" ]]; then
    IFS=$'\t' read -r file started <"$LAST" 2>/dev/null || { file=""; started=0; }
    [[ -f "$file" ]] || file=""   # a run with no audio removed its file
    bytes=$(stat -c %s "$file" 2>/dev/null || echo 0)
    # Keep the last failure reason visible while systemd backs off between retries.
    err=""; [[ -f "$STATE" ]] && err=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("error",""))' "$STATE" 2>/dev/null)
    write_state false "$(basename "$file")" "${started:-0}" "$bytes" 0 0 0 "$err"
    exit 0
fi

OUT="$OUT_DIR/stream-audio-$(date +%Y-%m-%d_%H%M).flac"
[[ -e "$OUT" ]] && OUT="${OUT%.flac}-$(date +%S).flac"

# Expand "1-20,22" -> "1 2 ... 20 22" (1-indexed board channel numbers, 1..64).
expand_channels() {
    local part a b out=()
    IFS=',' read -ra parts <<<"$1"
    for part in "${parts[@]}"; do
        part=${part// /}; [[ -z "$part" ]] && continue
        if [[ "$part" =~ ^([0-9]+)-([0-9]+)$ ]]; then a=${BASH_REMATCH[1]}; b=${BASH_REMATCH[2]}
        elif [[ "$part" =~ ^[0-9]+$ ]]; then a=$part; b=$part
        else continue; fi
        for (( ; a <= b; a++ )); do (( a >= 1 && a <= 64 )) && out+=("$a"); done
    done
    echo "${out[*]}"
}
CH_LIST=($(expand_channels "$CHANNELS"))
CH_DIR=""
if (( ${#CH_LIST[@]} )); then
    CH_DIR="$OUT_DIR/channels/$(basename "${OUT%.flac}")"
    mkdir -p "$CH_DIR"
    # Retention: per-channel folders only (never the stream FLACs).
    find "$OUT_DIR/channels" -mindepth 1 -maxdepth 1 -type d -mtime +"$CHANNEL_KEEP_DAYS" -exec rm -rf {} + 2>/dev/null
fi
START=$(date +%s)
printf '%s\t%s\n' "$OUT" "$START" >"$LAST"
: >"$ERR"
write_state true "$(basename "$OUT")" "$START" 0 0 0 0   # fresh state now, not after the first 5 s tick

monitor() {
    local prev=0 bytes overruns usb
    while sleep 5; do
        bytes=$(stat -c %s "$OUT" 2>/dev/null || echo 0)
        overruns=$(grep -ci 'overrun' "$ERR" 2>/dev/null)
        usb=$(klog | grep -ciE "$USB_ERR_RE")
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
# One ffmpeg, several outputs: the stereo stream mix plus one mono FLAC per listed channel.
FC="[0:a]asplit=$(( ${#CH_LIST[@]} + 1 ))[st]"
for c in "${CH_LIST[@]}"; do FC+="[s$c]"; done
FC+=";[st]pan=stereo|c0=c$((CH_L - 1))|c1=c$((CH_R - 1))[mix]"
MAPS=(-map "[mix]" -c:a flac -sample_fmt s32 -bits_per_raw_sample 24 -y "$OUT")
for c in "${CH_LIST[@]}"; do
    FC+=";[s$c]pan=mono|c0=c$((c - 1))[o$c]"
    MAPS+=(-map "[o$c]" -c:a flac -sample_fmt s32 -bits_per_raw_sample 24 -y "$CH_DIR/ch$(printf %02d "$c").flac")
done
ffmpeg -hide_banner -loglevel warning -f s32le -ar 48000 -ac 64 -i "$FIFO" \
    -filter_complex "$FC" "${MAPS[@]}" &
FF=$!
STOP=0
trap 'STOP=1; kill $AR 2>/dev/null' TERM INT
while kill -0 $FF 2>/dev/null; do wait $FF; done
wait $FF; ff_rc=$?
wait $AR 2>/dev/null; rm -f "$FIFO"
kill $MON 2>/dev/null

secs=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT" 2>/dev/null)
if [[ ! "$secs" =~ ^[0-9]*\.?[0-9]+$ ]] || (( $(printf '%.0f' "$secs") < 1 )); then
    # No audio captured: don't leave a header-only file behind for every retry.
    rm -f "$OUT"; [[ -n "$CH_DIR" ]] && rm -rf "$CH_DIR"; rmdir "$OUT_DIR/channels" 2>/dev/null
    n=$(( $(cat "$FAILS" 2>/dev/null || echo 0) + 1 )); echo "$n" >"$FAILS"
    why=$(grep -m1 -iE 'unable|error|busy|no such' "$ERR" 2>/dev/null | sed 's/^arecord: //')
    kern=$(klog | grep -E 'usb_set_interface failed|USB disconnect|cannot (set|get)' | tail -1)
    reason="${why:-capture ended with no audio}${kern:+ (kernel: $kern)}"
    write_state false "" "$START" 0 0 0 0 "$reason"
    if (( STOP )); then
        echo "stream-audio: stopped before any audio arrived; no file kept"
        exit 0
    fi
    echo "stream-audio: no audio captured (failure $n in a row), file removed: $reason"
    if (( n >= FAIL_ALERT_AFTER )); then
        echo "stream-audio: BOARD RECORDING FAILING: the board refused USB capture $n times in a row ($reason). Board audio is not being recorded; power-cycle the board or re-plug its USB after the service."
    fi
    exit 1
fi
echo 0 >"$FAILS"
# Not asked to stop but the capture ended (USB drop, board off, device busy): fail so systemd restarts.
(( STOP )) && exit 0
exit $(( ff_rc ? ff_rc : 1 ))
