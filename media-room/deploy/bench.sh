#!/bin/bash
# bench.sh — G2, the media PC's acceptance test (docs/kiosk-plan.md, "G2: the old Windows PC").
# Runs on the media PC as its own user, usually over Tailscale SSH from the booth. Each part writes its
# files under $BENCH_OUT (default ~/bench-results/<date>) and one line per result to summary.md there.
#
#   bench.sh deps                          print the apt line the tests need (run it with sudo)
#   bench.sh info                          CPU, RAM, disks, GPU, display outputs, USB tree, audio and video devices
#   bench.sh whisper FILE                  build whisper.cpp once, then time small.en on FILE (any audio file)
#   bench.sh render [MIN]                  time a ~MIN-minute (10) 1080p30 render with crossfades and title cards:
#                                          x264, and VAAPI if the GPU encodes H.264
#   bench.sh record CARD [MIN] [CHUNK]     raw ALSA from card CARD (its ALSA id, e.g. USB), all channels, CHUNK-second
#                                          (60) FLAC chunks for MIN (2) minutes; counts xruns and missing time
#   bench.sh video DEV [MIN]               capture dongle DEV (/dev/videoN), 1080p30 MJPEG, MIN (2) minutes; counts
#                                          dropped frames
#   bench.sh together CARD DEV [DEV2] [MIN]  audio and one or two dongles at once, MIN (30) minutes
#   bench.sh load CARD FILE [MIN]          60, 10 and 2 s chunks, MIN (5) minutes each, while whisper (on FILE) and
#                                          renders run at nice 15; recorder CPU per chunk length
#
# Not scripted (in the install runbook): both outputs at 1080p at once, TV hotplug, the laptop's delay on the
# TV, fan noise. Heavy parts (whisper, render, load) are not for the booth during services.
# Test hook: BENCH_AUDIO_INPUT replaces the ALSA input arguments of `record` (e.g. "-f lavfi -i sine").
set -euo pipefail

OUT="${BENCH_OUT:-$HOME/bench-results/$(date +%F)}"
WHISPER_PREFIX="${WHISPER_PREFIX:-$HOME/.local/share/mediaroom/whisper}"
WHISPER_MODEL="${WHISPER_MODEL:-small.en}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$OUT"

say() { printf '%s\n' "$*" | tee -a "$OUT/summary.md"; }
need() { local c; for c; do command -v "$c" >/dev/null || { echo "missing: $c (see: bench.sh deps)" >&2; exit 2; }; done; }
stamp() { date +%Y%m%d-%H%M%S; }
count() { local n; n=$(grep -c -- "$1" "$2" 2>/dev/null) || true; echo "${n:-0}"; }   # no pipefail race
seconds_of() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1" 2>/dev/null || echo 0; }

# ---- ALSA card by id: number, capture channels, sample format (from /proc, as the recorder will) ----------
card_num() {
    local f
    for f in /proc/asound/card[0-9]*/id; do
        [[ "$(<"$f")" == "$1" ]] && { f=${f%/id}; echo "${f##*card}"; return; }
    done
    echo "no ALSA card with id '$1'; ids: $(cat /proc/asound/card[0-9]*/id 2>/dev/null | tr '\n' ' ')" >&2
    return 1
}
capture_field() {   # $1 card number, $2 field (Channels|Format): first value in the Capture section of stream0
    awk -v k="$2:" '/^Capture:/{c=1} c && $1==k {print $2; exit}' "/proc/asound/card$1/stream0" 2>/dev/null
}
ffmpeg_pcm() { case "$1" in S32_LE) echo pcm_s32le ;; S24_3LE) echo pcm_s24le ;; *) echo pcm_s16le ;; esac; }

audio_input_args() {   # sets AIN (array) for card id $1
    if [[ -n "${BENCH_AUDIO_INPUT:-}" ]]; then read -ra AIN <<<"$BENCH_AUDIO_INPUT"; return; fi
    local n ch fmt
    n=$(card_num "$1")
    ch=$(capture_field "$n" Channels); fmt=$(capture_field "$n" Format)
    [[ -n "$ch" ]] || { echo "card $1 has no capture stream in /proc/asound/card$n/stream0" >&2; return 1; }
    AIN=(-f alsa -c:a "$(ffmpeg_pcm "$fmt")" -channels "$ch" -sample_rate 48000 -thread_queue_size 4096
         -i "hw:CARD=$1,DEV=0")
    echo "card $1 = card$n, $ch channels, $fmt" >&2
}

# ---- parts ------------------------------------------------------------------------------------------------
cmd_deps() {
    echo "sudo apt install -y ffmpeg alsa-utils v4l-utils usbutils pciutils lm-sensors vainfo time git" \
         "build-essential python3-venv fonts-dejavu-core mesa-va-drivers intel-media-va-driver"
}

cmd_info() {
    need lscpu lsusb lspci
    local f="$OUT/info.txt"
    {
        echo "# info $(date -Is) on $(hostname)"
        echo; lscpu | grep -E '^(Model name|CPU\(s\)|Thread|Core|Socket|CPU max MHz)' || true
        echo; free -h
        echo; lsblk -d -e 7 -o NAME,SIZE,MODEL,ROTA,TRAN; df -h /
        echo; lspci -nn | grep -Ei 'vga|3d|display' || true
        echo; echo "## display outputs (connector: status, first mode, 1080p offered)"
        local c
        for c in /sys/class/drm/card*-*; do
            [[ -f "$c/status" ]] || continue
            printf '%s: %s %s %s\n' "${c##*/}" "$(<"$c/status")" "$(head -1 "$c/modes" 2>/dev/null)" \
                "$(grep -qx 1920x1080 "$c/modes" 2>/dev/null && echo 1080p-ok || echo -)"
        done
        echo; echo "## USB tree (audio interface and dongles want different controllers)"; lsusb -t; echo; lsusb
        echo; echo "## audio"; cat /proc/asound/cards; arecord -l 2>/dev/null || true
        echo; echo "## video"; v4l2-ctl --list-devices 2>/dev/null || true
        echo; echo "## VAAPI"; vainfo 2>&1 | grep -E 'Driver version|VAProfileH264.*EncSlice' || echo "no VAAPI H.264 encode"
        echo; echo "## temperatures"; sensors 2>/dev/null || echo "(lm-sensors not set up)"
    } >"$f"
    local outs
    outs=$(for c in /sys/class/drm/card*-*; do [[ -f $c/status ]] && echo "${c##*/}"; done | sed 's/^card[0-9]*-//' | tr '\n' ' ')
    say "- info: $(lscpu | sed -n 's/^Model name: *//p' | head -1), $(nproc) threads," \
        "$(free -g | awk '/^Mem:/{print $2}') GB RAM; outputs: $outs(details in info.txt)"
}

whisper_build() {
    local bin="$WHISPER_PREFIX/bin/whisper-cli"
    if [[ ! -x "$bin" || ! -f "$WHISPER_PREFIX/models/ggml-$WHISPER_MODEL.bin" ]]; then
        echo "building whisper.cpp into $WHISPER_PREFIX (a few minutes)" >&2
        WHISPER_PREFIX="$WHISPER_PREFIX" WHISPER_MODEL="$WHISPER_MODEL" WHISPER_JOBS="$(nproc)" \
            bash "$HERE/install-whisper-cpp.sh" >&2
    fi
    echo "$bin"
}

cmd_whisper() {
    local src="${1:?usage: bench.sh whisper FILE}" bin dir wav t0 t1 dur threads
    need ffmpeg ffprobe; bin=$(whisper_build)
    dir="$OUT/whisper-$(stamp)"; mkdir -p "$dir"; wav="$dir/input-16k.wav"
    ffmpeg -v error -y -i "$src" -map 0:a:0 -ac 1 -ar 16000 -c:a pcm_s16le "$wav"
    dur=$(seconds_of "$wav"); threads=$(( $(nproc) < 8 ? $(nproc) : 8 ))
    t0=$(date +%s)
    nice -n 15 "$bin" -m "$WHISPER_PREFIX/models/ggml-$WHISPER_MODEL.bin" -f "$wav" -t "$threads" \
        -otxt -of "$dir/transcript" >"$dir/whisper.log" 2>&1
    t1=$(date +%s); rm -f "$wav"
    say "- whisper $WHISPER_MODEL, $threads threads, nice 15: $(printf '%.0f' "$dur") s of audio in $((t1 - t0)) s" \
        "($(awk -v a="$dur" -v b="$((t1 - t0))" 'BEGIN{printf "%.1f", a/(b?b:1)}')x real time)"
}

render_graph() {   # $1 segments → GRAPH, LAST: hue-shifted test pattern + caption per segment, 2 s crossfades
    local n=$1 i g="" prev="[s0]" off
    for ((i = 0; i < n; i++)); do
        g+="[$i:v]hue=h=$((i * 36)),drawtext=font='DejaVu Sans':fontsize=72:fontcolor=white:box=1:boxcolor=black@0.5"
        g+=":x=(w-tw)/2:y=h*0.75:text='Segment $((i + 1))  —  title card test'[s$i];"
    done
    for ((i = 1; i < n; i++)); do
        off=$((i * 60))
        g+="$prev[s$i]xfade=transition=fade:duration=2:offset=$off[x$i];"; prev="[x$i]"
    done
    GRAPH="${g%;}"; LAST="$prev"
}

cmd_render() {
    local min="${1:-10}" dir args i t0 t1 vi vaapi=0 GRAPH LAST
    need ffmpeg
    dir="$OUT/render-$(stamp)"; mkdir -p "$dir"
    args=(); for ((i = 0; i < min; i++)); do args+=(-f lavfi -t 62 -i "testsrc2=size=1920x1080:rate=30"); done
    render_graph "$min"
    t0=$(date +%s)
    nice -n 15 ffmpeg -v error -y "${args[@]}" -filter_complex "$GRAPH" -map "$LAST" \
        -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p "$dir/x264.mp4"
    t1=$(date +%s)
    say "- render x264 (medium, crf 20), $(printf '%.0f' "$(seconds_of "$dir/x264.mp4")") s of 1080p30:" \
        "$((t1 - t0)) s"
    vi=$(vainfo 2>&1 || true)
    [[ -e /dev/dri/renderD128 ]] && awk '/VAProfileH264/ && /EncSlice/{f=1} END{exit !f}' <<<"$vi" && vaapi=1
    if ((vaapi)); then
        t0=$(date +%s)
        nice -n 15 ffmpeg -v error -y -vaapi_device /dev/dri/renderD128 "${args[@]}" \
            -filter_complex "$GRAPH;${LAST}format=nv12,hwupload[hw]" -map "[hw]" -c:v h264_vaapi -qp 22 \
            "$dir/vaapi.mp4" && t1=$(date +%s) &&
            say "- render VAAPI h264 (qp 22), same video: $((t1 - t0)) s" ||
            say "- render VAAPI: offered but failed (see ffmpeg output)"
    else
        say "- render VAAPI: no H.264 encode offered"
    fi
    rm -f "$dir"/*.mp4
}

record_run() {   # $1 card $2 seconds $3 chunk $4 dir → chunk files, ffmpeg.log, time.txt (elapsed user sys)
    local AIN
    audio_input_args "$1"
    mkdir -p "$4"
    command time -f '%e %U %S' -o "$4/time.txt" \
        ffmpeg -hide_banner -nostats -loglevel warning -y "${AIN[@]}" -t "$2" -c:a flac \
        -f segment -segment_time "$3" -segment_format flac "$4/chunk-%04d.flac" 2>"$4/ffmpeg.log"
}

record_report() {   # $1 label $2 dir $3 wanted seconds
    local got=0 f n xr cpu
    for f in "$2"/chunk-*.flac; do [[ -e $f ]] && got=$(awk -v a="$got" -v b="$(seconds_of "$f")" 'BEGIN{print a+b}'); done
    n=$(ls "$2"/chunk-*.flac 2>/dev/null | wc -l); xr=$(count xrun "$2/ffmpeg.log")
    cpu=$(awk '{printf "%.1f", ($2+$3)/($1?$1:1)*100}' "$2/time.txt" 2>/dev/null || echo "?")
    say "- $1: $n chunks, $(printf '%.1f' "$got") of $3 s recorded, $xr xruns, recorder CPU $cpu%"
}

cmd_record() {
    local card="${1:?usage: bench.sh record CARD [MIN] [CHUNK]}" min="${2:-2}" chunk="${3:-60}" dir peaks
    need ffmpeg ffprobe
    [[ -z "${BENCH_AUDIO_INPUT:-}" && -n "$(card_num "$card")" ]] &&
        cp "/proc/asound/card$(card_num "$card")/stream0" "$OUT/stream0-$card.txt" 2>/dev/null || true
    dir="$OUT/record-$card-$(stamp)"
    record_run "$card" $((min * 60)) "$chunk" "$dir"
    record_report "record $card, ${chunk}s chunks" "$dir" $((min * 60))
    peaks=$(ffmpeg -v info -i "$dir/chunk-0000.flac" -af astats=measure_overall=none:measure_perchannel=Peak_level \
        -f null - 2>&1 | awk '/Channel:/{c=$NF} /Peak level dB/{printf "ch%s %s dB  ", c, $NF}')
    say "  peaks in the first chunk: ${peaks:-none}"
}

video_run() {   # $1 dev $2 seconds $3 dir
    mkdir -p "$3"
    ffmpeg -hide_banner -nostats -loglevel warning -y -f v4l2 -input_format mjpeg -video_size 1920x1080 \
        -framerate 30 -thread_queue_size 512 -i "$1" -t "$2" -c copy "$3/video.mkv" 2>"$3/ffmpeg.log"
}
video_report() {   # $1 label $2 dir $3 seconds
    local frames
    frames=$(ffprobe -v error -count_packets -select_streams v:0 -show_entries stream=nb_read_packets \
        -of csv=p=0 "$2/video.mkv" 2>/dev/null || echo 0)
    say "- $1: $frames of $(($3 * 30)) frames ($(( $3 * 30 - ${frames:-0} )) missing)"
    rm -f "$2/video.mkv"
}

cmd_video() {
    local dev="${1:?usage: bench.sh video DEV [MIN]}" min="${2:-2}" dir
    need ffmpeg ffprobe
    v4l2-ctl -d "$dev" --list-formats-ext >"$OUT/formats-${dev##*/}.txt" 2>&1 || true
    dir="$OUT/video-${dev##*/}-$(stamp)"
    video_run "$dev" $((min * 60)) "$dir"; video_report "video $dev, 1080p30 MJPEG" "$dir" $((min * 60))
}

cmd_together() {
    local card="${1:?usage: bench.sh together CARD DEV [DEV2] [MIN]}" dev="${2:?}" dev2="" min=30 s base pids=()
    if [[ "${3:-}" == /dev/* ]]; then dev2=$3; min="${4:-30}"; else min="${3:-30}"; fi
    need ffmpeg ffprobe; s=$((min * 60)); base="$OUT/together-$(stamp)"
    say "- together, $min min: $card + $dev${dev2:+ + $dev2}"
    record_run "$card" "$s" 60 "$base/audio" & pids+=($!)
    video_run "$dev" "$s" "$base/v1" & pids+=($!)
    [[ -n "$dev2" ]] && { video_run "$dev2" "$s" "$base/v2" & pids+=($!); }
    wait "${pids[@]}" || true
    record_report "  audio" "$base/audio" "$s"; video_report "  $dev" "$base/v1" "$s"
    [[ -n "$dev2" ]] && video_report "  $dev2" "$base/v2" "$s"
    return 0
}

cmd_load() {
    local card="${1:?usage: bench.sh load CARD FILE [MIN]}" src="${2:?}" min="${3:-5}" bin wav chunk dir lw lr
    need ffmpeg ffprobe; bin=$(whisper_build)
    dir="$OUT/load-$(stamp)"; mkdir -p "$dir"; wav="$dir/input-16k.wav"
    ffmpeg -v error -y -i "$src" -map 0:a:0 -ac 1 -ar 16000 -c:a pcm_s16le "$wav"
    say "- load: recorder at nice 0; whisper and a render looping at nice 15"
    # each loader in its own session so the whole loop stops with one kill
    setsid bash -c "while :; do nice -n 15 '$bin' -m '$WHISPER_PREFIX/models/ggml-$WHISPER_MODEL.bin' \
        -f '$wav' -t $(nproc) -otxt -of '$dir/t' >/dev/null 2>&1; done" & lw=$!
    setsid bash -c "while :; do BENCH_OUT='$dir/r' nice -n 15 '$HERE/bench.sh' render 2 >/dev/null 2>&1; done" & lr=$!
    sleep 20
    for chunk in 60 10 2; do
        record_run "$card" $((min * 60)) "$chunk" "$dir/c$chunk"
        record_report "  ${chunk}s chunks under load" "$dir/c$chunk" $((min * 60))
    done
    kill -TERM -- -"$lw" -"$lr" 2>/dev/null || true
    wait "$lw" "$lr" 2>/dev/null || true
    rm -rf "$wav" "$dir/r"
}

case "${1:-}" in
    deps | info | whisper | render | record | video | together | load) c=$1; shift; "cmd_$c" "$@" ;;
    *) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
