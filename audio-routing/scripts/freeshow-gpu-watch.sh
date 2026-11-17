#!/usr/bin/env bash
# Watch FreeShow's (Electron/Chromium) GPU process for unexpected exits and keep enough context to find a cause.
#
# Background (2026-11-17): the GPU process exited 5x on 11-15/16 ("GPU process exited unexpectedly:
# exit_code=512" = exit status 2, a deliberate exit, so no crashpad dump). It logs nothing itself; the
# renderer only sees "GPU state invalid". No kernel amdgpu errors, no display hotplug at those times.
# All 5 happened while FreeShow's AI button repainted every frame (turned off 2026-11-17 10:30), so the
# first question is whether they stop.
#
# What it does:
#   - every SAMPLE_SEC (30) appends GPU state to gpu-samples.csv: busy %, VRAM used, GTT used, temp, sclk,
#     FreeShow GPU-process RSS, load, whether the stream is live (trend before a crash: leak? heat? load?)
#   - follows FreeShow's log (journal) and on each "GPU process exited unexpectedly" writes a bundle:
#     ~/.local/state/soundbooth/freeshow-gpu/crash-<time>/ with the journal (user + kernel) of the last
#     3 min, the last 20 samples, sway outputs, FreeShow processes, and a line in crashes.csv
#   - logs one line to its own journal per crash: journalctl --user -u freeshow-gpu-watch
#
# Size cap (operator, 2026-11-17): everything under the state dir stays <= FSGPU_MAX_MB (100). Checked every
# 10 min and after each bundle: oldest crash bundles go first (their crashes.csv line stays, marked pruned),
# then the oldest half of gpu-samples.csv. Each journal file in a bundle is capped at FSGPU_BUNDLE_LOG_MB (5).
#
# Env: FSGPU_SAMPLE_SEC (30), FSGPU_STATE_DIR, FSGPU_MAX_SAMPLES (20160 = 7 days at 30 s), FSGPU_MAX_MB (100),
#      FSGPU_BUNDLE_LOG_MB (5)

set -uo pipefail

SAMPLE_SEC="${FSGPU_SAMPLE_SEC:-30}"
DIR="${FSGPU_STATE_DIR:-${HOME}/.local/state/soundbooth/freeshow-gpu}"
MAX_SAMPLES="${FSGPU_MAX_SAMPLES:-20160}"
MAX_MB="${FSGPU_MAX_MB:-100}"
BUNDLE_LOG_BYTES=$(( ${FSGPU_BUNDLE_LOG_MB:-5} * 1048576 ))
SAMPLES="$DIR/gpu-samples.csv"
CRASHES="$DIR/crashes.csv"
mkdir -p "$DIR"

log() { echo "[freeshow-gpu-watch $(date +%T)] $*"; }

GPU=""
for c in /sys/class/drm/card*/device; do
    [[ "$(cat "$c/vendor" 2>/dev/null)" == 0x1002 ]] && { GPU="$c"; break; }
done
HWMON="$(ls -d "$GPU"/hwmon/hwmon* 2>/dev/null | head -1)"
rd() { cat "$1" 2>/dev/null || echo ""; }

gpu_proc_pid() {
    # FreeShow's GPU process is forked from the no-sandbox zygote, so its cmdline still reads "zygote";
    # pick the zygote child that has the GPU device open.
    local p
    for p in $(pgrep -f '/opt/FreeShow/freeshow --type=zygote --no-zygote-sandbox'); do
        ls -l "/proc/$p/fd" 2>/dev/null | grep -q '/dev/dri/renderD' && { echo "$p"; return; }
    done
}

sample() {
    local pid rss live
    pid="$(gpu_proc_pid)"
    rss=""; [[ -n "$pid" ]] && rss="$(awk '/^VmRSS/{print $2}' "/proc/$pid/status" 2>/dev/null)"
    live=0; systemctl --user is-active --quiet ffmpeg-srt-relay.service && live=1
    [[ -s "$SAMPLES" ]] || echo "time,gpu_busy_pct,vram_used_mb,gtt_used_mb,temp_c,sclk_mhz,gpu_proc_pid,gpu_proc_rss_mb,load1,stream_live" > "$SAMPLES"
    printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' "$(date +%FT%T)" \
        "$(rd "$GPU/gpu_busy_percent")" \
        "$(( $(rd "$GPU/mem_info_vram_used" || echo 0) / 1048576 ))" \
        "$(( $(rd "$GPU/mem_info_gtt_used" || echo 0) / 1048576 ))" \
        "$(( $(rd "$HWMON/temp1_input" || echo 0) / 1000 ))" \
        "$(( $(rd "$HWMON/freq1_input" || echo 0) / 1000000 ))" \
        "${pid:-}" "$(( ${rss:-0} / 1024 ))" "$(cut -d' ' -f1 /proc/loadavg)" "$live" >> "$SAMPLES"
    # keep the file bounded
    if (( $(wc -l < "$SAMPLES") > MAX_SAMPLES + 1000 )); then
        { head -1 "$SAMPLES"; tail -n "$MAX_SAMPLES" "$SAMPLES"; } > "$SAMPLES.tmp" && mv "$SAMPLES.tmp" "$SAMPLES"
    fi
}

dir_kb() { du -sk "$DIR" 2>/dev/null | cut -f1; }

prune() {
    local cap_kb=$(( MAX_MB * 1024 )) oldest
    while (( $(dir_kb) > cap_kb )); do
        oldest="$(ls -d "$DIR"/crash-* 2>/dev/null | sort | head -1)"
        [[ -n "$oldest" ]] || break
        rm -rf -- "$oldest"
        [[ -f "$CRASHES" ]] && sed -i "s|,${oldest}\$|,${oldest} (pruned: size cap)|" "$CRASHES"
        log "size cap ${MAX_MB} MB: removed $(basename "$oldest")"
    done
    if (( $(dir_kb) > cap_kb )) && [[ -s "$SAMPLES" ]]; then
        local n; n=$(( $(wc -l < "$SAMPLES") / 2 ))
        { head -1 "$SAMPLES"; tail -n "$n" "$SAMPLES"; } > "$SAMPLES.tmp" && mv "$SAMPLES.tmp" "$SAMPLES"
        log "size cap ${MAX_MB} MB: dropped the oldest half of gpu-samples.csv"
    fi
}

bundle() {
    local line="$1" ts out live
    ts="$(date +%Y%m%d-%H%M%S)"; out="$DIR/crash-$ts"; mkdir -p "$out"
    sample
    echo "$line" > "$out/trigger.txt"
    journalctl --user --since "-3min" --no-pager -o short-precise 2>&1 | tail -c "$BUNDLE_LOG_BYTES" > "$out/journal-user.txt"
    journalctl -k --since "-3min" --no-pager -o short-precise 2>&1 | tail -c "$BUNDLE_LOG_BYTES" > "$out/journal-kernel.txt"
    { head -1 "$SAMPLES"; tail -n 20 "$SAMPLES"; } > "$out/gpu-samples-before.csv"
    SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}" \
        swaymsg -t get_outputs -r > "$out/sway-outputs.json" 2>&1
    ps -eo pid,ppid,etimes,pcpu,rss,args --sort=-pcpu | grep -i -E 'PID|freeshow|/proc/self/exe' | cut -c1-200 > "$out/freeshow-procs.txt"
    live=0; systemctl --user is-active --quiet ffmpeg-srt-relay.service && live=1
    [[ -s "$CRASHES" ]] || echo "time,stream_live,bundle" > "$CRASHES"
    echo "$(date +%FT%T),$live,$out" >> "$CRASHES"
    log "FreeShow GPU process exited (stream live: $live) -> $out"
    prune
}

log "sampling ${GPU:-no amdgpu found} every ${SAMPLE_SEC}s; following FreeShow's log for GPU process exits"

prune
( n=0; while true; do sample; n=$((n + 1)); (( n % (600 / SAMPLE_SEC > 0 ? 600 / SAMPLE_SEC : 1) == 0 )) && prune; sleep "$SAMPLE_SEC"; done ) &
SAMPLER=$!
trap 'kill $SAMPLER 2>/dev/null' EXIT

# FreeShow runs from the sway config, so its stdout lands in the user journal (gdm-wayland-session lines).
# FSGPU_LOG_CMD: tests feed lines from a file instead of the live journal.
bash -c "${FSGPU_LOG_CMD:-journalctl --user -f -n 0 -o cat}" 2>/dev/null | while IFS= read -r line; do
    [[ "$line" == *"GPU process exited unexpectedly"* ]] && bundle "$line"
done
