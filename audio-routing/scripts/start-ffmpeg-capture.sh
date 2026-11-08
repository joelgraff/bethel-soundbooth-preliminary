#!/bin/bash
# FFmpeg ATEM capture → local UDP MPEG-TS for sanctuary display + livestream relay.
#
# Owns /dev/video0 exclusively. Always-on: this process does NOT talk to Subsplash
# directly. Display on DP-4 is handled by ffmpeg-display.service (ffplay); the
# livestream leg is ffmpeg-srt-relay.service, which reads its own dedicated
# local UDP tee below (:5003 by default) and can be stopped/started
# independently (see stop-live-stream.sh / start-live-stream.sh) without
# touching capture or the TV.
#
# Config: ~/.config/soundbooth/ffmpeg-srt.conf
# Service: systemctl --user status ffmpeg-capture.service

set -euo pipefail

CONF="${HOME}/.config/soundbooth/ffmpeg-srt.conf"
if [[ -f "$CONF" ]]; then
    # shellcheck disable=SC1090
    source "$CONF"
fi

VIDEO_DEV="${FFMPEG_VIDEO_DEV:-/dev/video0}"
VIDEO_SIZE="${FFMPEG_VIDEO_SIZE:-1920x1080}"
VIDEO_FPS="${FFMPEG_VIDEO_FPS:-30}"
# Lip-sync adelay (seconds). Raw ATEM path: audio leads ~0.25s → delay 0.25.
# 2026-07-30: cleared then restored after A/B (0=lead, 0.25=match lead amount).
# Override anytime via FFMPEG_AUDIO_DELAY_SEC in ~/.config/soundbooth/ffmpeg-srt.conf
AUDIO_DELAY_SEC="${FFMPEG_AUDIO_DELAY_SEC:-0.25}"
# Local feed for ffplay on DP-4.
LOCAL_UDP="${FFMPEG_LOCAL_UDP:-udp://239.255.42.42:5000?pkt_size=1316&ttl=1}"
LOCAL_HTTP="${FFMPEG_LOCAL_HTTP:-}"
ENCODE_MODE="${FFMPEG_ENCODE_MODE:-x264}"
VBITRATE="${FFMPEG_VBITRATE:-4500k}"
# split mode (2026-10-11): separate encodes for the overflow TVs and the livestream.
#   TV leg (:5000 ffplay, :5002 DP-4 tile/calibrator): low delay, high quality, local only.
#   Stream leg (:5003 relay -> Subsplash, :5001 livestream tile): Subsplash's 1080p live profile
#   (H.264 High@4.0, CBR, 2 s keyframes) with look-ahead + B-frames, which the shared low-delay
#   encode could not use. Measured on real 1080p24 footage: new stream 4.13 Mbit/s SSIM 0.978 vs
#   old 4.64 Mbit/s SSIM 0.973; both encoders together ~2.8 cores (old ~1.9).
TV_CRF="${FFMPEG_TV_CRF:-18}"
TV_MAXRATE="${FFMPEG_TV_MAXRATE:-20M}"
STREAM_VBITRATE="${FFMPEG_STREAM_VBITRATE:-4000k}"
STREAM_PRESET="${FFMPEG_STREAM_PRESET:-fast}"
ABITRATE="${FFMPEG_ABITRATE:-160k}"
LOGLEVEL="${FFMPEG_LOGLEVEL:-info}"

# ATEM USB audio: prefer ALSA (reliable). Pulse "Exec format error" is common with
# PipeWire after restarts; card name is "Extreme" (arecord -l).
AUDIO_BACKEND="${FFMPEG_AUDIO_BACKEND:-alsa}"   # alsa | pulse
ATEM_AUDIO="${FFMPEG_AUDIO_SOURCE:-}"
if [[ -z "$ATEM_AUDIO" ]]; then
    if [[ "$AUDIO_BACKEND" == "pulse" ]]; then
        ATEM_AUDIO=$(pactl list short sources 2>/dev/null \
            | awk 'BEGIN{IGNORECASE=1} $2 ~ /Blackmagic|ATEM/ && $2 !~ /\.monitor$/ {print $2; exit}')
    else
        # plughw: resample/buffer via ALSA plugin — more stable than raw hw: for long lives
        if [[ -d /proc/asound/Extreme ]]; then
            ATEM_AUDIO="plughw:Extreme,0"
        else
            ATEM_AUDIO="plughw:Extreme,0"
        fi
    fi
fi
if [[ -z "$ATEM_AUDIO" ]]; then
    echo "ERROR: no ATEM audio source found" >&2
    exit 1
fi
# Prefer plughw even if conf still says hw: (intermittent underruns on long streams)
if [[ "$ATEM_AUDIO" == hw:Extreme,0 ]]; then
    ATEM_AUDIO="plughw:Extreme,0"
fi
AUDIO_FMT="${FFMPEG_AUDIO_FMT:-$AUDIO_BACKEND}"
[[ "$AUDIO_FMT" == "alsa" || "$AUDIO_FMT" == "pulse" ]] || AUDIO_FMT=alsa

echo "Waiting for capture device ${VIDEO_DEV}..."
for _ in $(seq 1 60); do
    if [[ -e "$VIDEO_DEV" ]]; then
        if fuser "$VIDEO_DEV" &>/dev/null; then
            echo "  ${VIDEO_DEV} busy; waiting..."
        else
            echo "Capture ready: $VIDEO_DEV"
            break
        fi
    fi
    sleep 1
done
if [[ ! -e "$VIDEO_DEV" ]]; then
    echo "ERROR: $VIDEO_DEV missing" >&2
    exit 1
fi
if fuser "$VIDEO_DEV" &>/dev/null; then
    echo "ERROR: $VIDEO_DEV still busy" >&2
    fuser -v "$VIDEO_DEV" 2>&1 || true
    exit 1
fi

# Cold boot race: udev/ACL on UVC can lag → Permission denied for a few seconds
echo "Waiting for openable ${VIDEO_DEV}..."
for _ in $(seq 1 30); do
    if ( exec 3<>"$VIDEO_DEV" ) 2>/dev/null; then
        echo "  ${VIDEO_DEV} openable"
        break
    fi
    sleep 1
done

# Boot-settle gate (2026-11-08). Right after boot this unit starts in the same few seconds as sway,
# FreeShow and the browsers; starved, ffmpeg ran at 0.16x and duplicated ~16 s of video in its first
# minute, which wedged the ATEM audio input (ffmpeg stops pulling audio while video lags; the
# ~16 s audio thread_queue fills; ALSA xruns every ~5 s for the whole service = clicking on stream +
# back TV). Across 17 boots only that one start exceeded ~16 s of startup dups, and only it wedged.
# So within the first BOOT_WINDOW s of uptime, wait until the CPU has headroom AND the ATEM delivers
# full-rate video (two passes in a row), capped at GATE_MAX s — then start regardless (never hold the
# feed hostage). Later (re)starts skip the gate entirely so watchdog/manual restarts stay ~5 s.
# ffmpeg-capture-watch ignores the unit until this script has exec'd ffmpeg.
BOOT_WINDOW="${FFMPEG_BOOT_GATE_WINDOW_SEC:-300}"
GATE_MAX="${FFMPEG_BOOT_GATE_MAX_SEC:-90}"
GATE_MIN_UPTIME="${FFMPEG_BOOT_GATE_MIN_UPTIME_SEC:-40}"
GATE_IDLE_MIN="${FFMPEG_BOOT_GATE_IDLE_PCT:-50}"
# Test hooks (audio-routing/tests/boot-gate-test.sh): fake /proc files; exit right after the gate.
GATE_UPTIME_FILE="${FFMPEG_BOOT_GATE_UPTIME_FILE:-/proc/uptime}"
GATE_STAT_FILE="${FFMPEG_BOOT_GATE_STAT_FILE:-/proc/stat}"

cpu_idle_pct() {  # idle % over $1 seconds, from /proc/stat
    local a b
    a=$(awk '/^cpu /{t=0; for (i=2;i<=NF;i++) t+=$i; print $5+$6, t}' "$GATE_STAT_FILE")
    sleep "$1"
    b=$(awk '/^cpu /{t=0; for (i=2;i<=NF;i++) t+=$i; print $5+$6, t}' "$GATE_STAT_FILE")
    awk -v a="$a" -v b="$b" 'BEGIN { split(a, x, " "); split(b, y, " "); dt = y[2]-x[2];
        printf "%d", (dt > 0 ? (y[1]-x[1]) * 100 / dt : 0) }'
}

probe_video_frames() {  # frames the ATEM delivers in $1 s of input time (stream copy, no decode)
    { timeout $(( $1 + 6 )) ffmpeg -hide_banner -loglevel error -nostdin \
        -f v4l2 -input_format mjpeg -video_size "$VIDEO_SIZE" -framerate "$VIDEO_FPS" -i "$VIDEO_DEV" \
        -t "$1" -c copy -f null -progress pipe:1 - 2>/dev/null || true; } \
        | awk -F= '/^frame=/{ f=$2 } END { print f+0 }'
}

uptime_s=$(cut -d. -f1 "$GATE_UPTIME_FILE")
if [[ "${FFMPEG_BOOT_GATE:-1}" == "1" ]] && (( uptime_s < BOOT_WINDOW )); then
    echo "Boot-settle gate: uptime ${uptime_s}s — waiting for desktop startup to settle and full-rate video (max ${GATE_MAX}s)"
    gate_t0=$SECONDS
    gate_streak=0
    gate_need=$(( VIDEO_FPS * 3 * 9 / 10 ))
    while (( SECONDS - gate_t0 < GATE_MAX )); do
        up=$(cut -d. -f1 "$GATE_UPTIME_FILE")
        if (( up < GATE_MIN_UPTIME )); then
            sleep 2
            continue
        fi
        idle=$(cpu_idle_pct 2)
        frames=$(probe_video_frames 3)
        if (( idle >= GATE_IDLE_MIN && frames >= gate_need )); then
            gate_streak=$(( gate_streak + 1 ))
        else
            gate_streak=0
        fi
        echo "  gate: uptime ${up}s cpu-idle ${idle}% (need ${GATE_IDLE_MIN}) video ${frames}/$(( VIDEO_FPS * 3 )) frames (need ${gate_need}) pass ${gate_streak}/2"
        (( gate_streak >= 2 )) && break
    done
    if (( gate_streak >= 2 )); then
        echo "Boot-settle gate passed after $(( SECONDS - gate_t0 ))s"
    else
        echo "Boot-settle gate: not settled after ${GATE_MAX}s — starting anyway (watchdog will catch an audio wedge)"
    fi
fi
[[ "${FFMPEG_CAPTURE_EXIT_AFTER_GATE:-0}" == "1" ]] && { echo "EXIT_AFTER_GATE"; exit 0; }

RENDER_DEV="${FFMPEG_RENDER_DEV:-/dev/dri/renderD128}"
USE_VAAPI=0
[[ "$ENCODE_MODE" == "vaapi" && -e "$RENDER_DEV" ]] && USE_VAAPI=1

# Extra local copies for booth multiview / probes / livestream relay (does not
# fight ffplay on :5000). Unicast UDP is exclusive — only one reader per port —
# so each consumer gets its own dedicated port rather than sharing one.
LOCAL_UDP_PREVIEW="${FFMPEG_LOCAL_UDP_PREVIEW:-udp://127.0.0.1:5001?pkt_size=1316}"
# Optional free probe port for av-sync-calibrate (no default reader). Empty to disable.
LOCAL_UDP_PROBE="${FFMPEG_LOCAL_UDP_PROBE:-udp://127.0.0.1:5002?pkt_size=1316}"
# Feeds ffmpeg-srt-relay.service (the only thing that talks to Subsplash).
LOCAL_UDP_RELAY="${FFMPEG_LOCAL_UDP_RELAY:-udp://127.0.0.1:5003?pkt_size=1316}"

# All local legs are onfail=ignore (layout hygiene only) — none of them should be
# able to take the shared encode down. Livestream delivery lives entirely in
# ffmpeg-srt-relay.service now, so a Subsplash outage can never touch this process.
TEE_OUT=""
if [[ -n "${LOCAL_UDP// }" ]]; then
    TEE_OUT="[f=mpegts:onfail=ignore]${LOCAL_UDP}"
fi
if [[ -n "${LOCAL_UDP_PREVIEW// }" ]]; then
    [[ -n "$TEE_OUT" ]] && TEE_OUT+="|"
    TEE_OUT+="[f=mpegts:onfail=ignore]${LOCAL_UDP_PREVIEW}"
fi
if [[ -n "${LOCAL_UDP_PROBE// }" ]]; then
    [[ -n "$TEE_OUT" ]] && TEE_OUT+="|"
    TEE_OUT+="[f=mpegts:onfail=ignore]${LOCAL_UDP_PROBE}"
fi
if [[ -n "${LOCAL_UDP_RELAY// }" ]]; then
    [[ -n "$TEE_OUT" ]] && TEE_OUT+="|"
    TEE_OUT+="[f=mpegts:onfail=ignore]${LOCAL_UDP_RELAY}"
fi
if [[ -n "${LOCAL_HTTP// }" ]]; then
    [[ -n "$TEE_OUT" ]] && TEE_OUT+="|"
    TEE_OUT+="[f=mpegts:listen=1:onfail=ignore]${LOCAL_HTTP}"
fi
if [[ -z "$TEE_OUT" ]]; then
    echo "ERROR: no local output configured (LOCAL_UDP/LOCAL_UDP_PREVIEW/LOCAL_UDP_PROBE/LOCAL_HTTP all empty)" >&2
    exit 1
fi
echo "  tee: ${TEE_OUT}"

# split mode: same outputs, divided between the two encodes.
join_tee() { local out="" u; for u in "$@"; do [[ -n "${u// }" ]] || continue; [[ -n "$out" ]] && out+="|"; out+="[f=mpegts:onfail=ignore]${u}"; done; printf '%s' "$out"; }
TEE_TV=$(join_tee "$LOCAL_UDP" "$LOCAL_UDP_PROBE")
TEE_STREAM=$(join_tee "$LOCAL_UDP_RELAY" "$LOCAL_UDP_PREVIEW")

echo "FFmpeg capture (local-only; livestream relay is a separate service)"
echo "  video:  v4l2 ${VIDEO_DEV} ${VIDEO_SIZE}@${VIDEO_FPS}"
echo "  audio:  ${AUDIO_FMT}:${ATEM_AUDIO} delay=${AUDIO_DELAY_SEC}s"
if [[ "$ENCODE_MODE" == "split" ]]; then
    echo "  encode: split — TV libx264 superfast crf ${TV_CRF} (max ${TV_MAXRATE}); stream libx264 ${STREAM_PRESET} high CBR ${STREAM_VBITRATE}"
else
    echo "  encode: $([[ $USE_VAAPI -eq 1 ]] && echo h264_vaapi || echo libx264) ${VBITRATE}"
fi
echo "  local:  ${LOCAL_UDP}"
echo "  preview:${LOCAL_UDP_PREVIEW:-(none)}"
echo "  relay:  ${LOCAL_UDP_RELAY:-(none)}"

# Separate USB video + USB audio clocks drift over long services → dropouts.
# Larger audio queue + aresample=async keeps continuous AAC.
# Do NOT use_wallclock_as_timestamps on both inputs — breaks MPEG-TS packet timing
# and left ffplay blank (stream present, 0 frames).
# Machine-readable encoder progress (frame/fps/dup_frames/drop_frames/speed) every 5 s, read by
# stream-cpu-sampler.sh into the per-service CPU CSV. tmpfs, truncated at each start, so it cannot grow
# across reboots; a speed < 1.0x or rising drop_frames means the encoders are not keeping up.
PROGRESS_FILE="${XDG_RUNTIME_DIR:-/tmp}/ffmpeg-capture-progress.log"
: > "$PROGRESS_FILE" 2>/dev/null || true
common_in=(
    -hide_banner -loglevel "$LOGLEVEL"
    -progress "$PROGRESS_FILE" -stats_period 5
    -fflags nobuffer+genpts -flags low_delay
    -thread_queue_size 1024
    -f v4l2 -input_format mjpeg -video_size "$VIDEO_SIZE" -framerate "$VIDEO_FPS"
    -i "$VIDEO_DEV"
    -thread_queue_size 8192
    -f "$AUDIO_FMT"
)
if [[ "$AUDIO_FMT" == "alsa" ]]; then
    common_in+=( -sample_rate 48000 -channels 2 )
fi
common_in+=( -i "$ATEM_AUDIO" )

# Subsplash-friendly (and CDN-friendly generally): regular IDR, headers repeated,
# main@L4.0, no B-frames. ATEM often delivers 24 fps — align GOP to ~2s. The
# relay does a stream copy, so these settings are what actually reach Subsplash.
GOP=$((VIDEO_FPS * 2))
[[ "$GOP" -lt 48 ]] && GOP=48

# Delay audio samples (matches VLC_AUDIO_DESYNC_MS=2000). adelay is more reliable
# for live MPEG-TS than -itsoffset alone. Unit is milliseconds per channel.
AUDIO_DELAY_MS=$(awk -v s="${AUDIO_DELAY_SEC}" 'BEGIN { printf "%d", s*1000 + 0.5 }')
[[ "${AUDIO_DELAY_MS}" -lt 0 ]] && AUDIO_DELAY_MS=0
# Mild async (100 samples) avoids non-monotonic DTS that blanked the local feed;
# still absorbs small USB clock drift. adelay = lip-sync (VLC was 2000 ms).
AUDIO_FILTER="aresample=48000:async=100,adelay=${AUDIO_DELAY_MS}|${AUDIO_DELAY_MS}:all=1"
echo "  audio delay: ${AUDIO_DELAY_MS} ms + mild aresample async"

if [[ "$ENCODE_MODE" == "split" ]]; then
    # One capture, two encodes. Audio is the same AAC settings on both legs (asplit only).
    exec /usr/bin/ffmpeg \
        "${common_in[@]}" \
        -filter_complex "[0:v]split=2[vtv][vst];[1:a]${AUDIO_FILTER},asplit=2[atv][ast]" \
        -map "[vtv]" -map "[atv]" \
        -c:v libx264 -preset superfast -tune zerolatency \
        -profile:v high -pix_fmt yuv420p \
        -g "$GOP" -keyint_min "$GOP" -sc_threshold 0 \
        -force_key_frames "expr:gte(t,n_forced*2)" \
        -x264-params "repeat-headers=1:aud=1:keyint=${GOP}:min-keyint=${GOP}:scenecut=0" \
        -crf "$TV_CRF" -maxrate "$TV_MAXRATE" -bufsize 10M \
        -c:a aac -b:a "$ABITRATE" -ar 48000 -ac 2 \
        -muxdelay 0 -muxpreload 0 -flush_packets 1 \
        -f tee "$TEE_TV" \
        -map "[vst]" -map "[ast]" \
        -c:v libx264 -preset "$STREAM_PRESET" \
        -profile:v high -level 4.0 -pix_fmt yuv420p \
        -bf 2 -g "$GOP" -keyint_min "$GOP" -sc_threshold 0 \
        -force_key_frames "expr:gte(t,n_forced*2)" \
        -x264-params "repeat-headers=1:aud=1:nal-hrd=cbr:keyint=${GOP}:min-keyint=${GOP}:scenecut=0" \
        -b:v "$STREAM_VBITRATE" -minrate "$STREAM_VBITRATE" -maxrate "$STREAM_VBITRATE" -bufsize "$STREAM_VBITRATE" \
        -c:a aac -b:a "$ABITRATE" -ar 48000 -ac 2 \
        -muxdelay 0 -muxpreload 0 -flush_packets 1 \
        -f tee "$TEE_STREAM"
elif [[ $USE_VAAPI -eq 1 ]]; then
    exec /usr/bin/ffmpeg \
        -init_hw_device "vaapi=va:${RENDER_DEV}" -filter_hw_device va \
        "${common_in[@]}" \
        -filter_complex "[0:v]format=nv12,hwupload=extra_hw_frames=64[v];[1:a]${AUDIO_FILTER}[a]" \
        -map "[v]" -map "[a]" \
        -c:v h264_vaapi -bf 0 -g "$GOP" \
        -b:v "$VBITRATE" -maxrate "$VBITRATE" -bufsize 2M \
        -c:a aac -b:a "$ABITRATE" -ar 48000 -ac 2 \
        -muxdelay 0 -muxpreload 0 \
        -f tee "$TEE_OUT"
else
    # Software x264 — main + repeat-headers so CDNs can latch mid-stream
    exec /usr/bin/ffmpeg \
        "${common_in[@]}" \
        -filter_complex "[1:a]${AUDIO_FILTER}[a]" \
        -map 0:v -map "[a]" \
        -c:v libx264 -preset veryfast -tune zerolatency \
        -profile:v main -level 4.0 -pix_fmt yuv420p \
        -bf 0 -g "$GOP" -keyint_min "$GOP" -sc_threshold 0 \
        -force_key_frames "expr:gte(t,n_forced*2)" \
        -x264-params "repeat-headers=1:aud=1:bframes=0:keyint=${GOP}:min-keyint=${GOP}:scenecut=0" \
        -b:v "$VBITRATE" -maxrate "$VBITRATE" -bufsize 2M \
        -c:a aac -b:a "$ABITRATE" -ar 48000 -ac 2 \
        -muxdelay 0 -muxpreload 0 -flush_packets 1 \
        -f tee "$TEE_OUT"
fi
