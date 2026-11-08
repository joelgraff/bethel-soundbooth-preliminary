#!/bin/bash
# Watch ffmpeg-capture.service for "process alive but not actually working"
# — Restart=always only catches a hard crash/exit, not a stall. This is the
# single highest-leverage failure point in the pipeline: DP-4/back-TVs, both
# dashboard preview tiles, and the SRT relay to Subsplash all fan out from
# this one process's tee, so a silent stall here takes everything dark at
# once (see STATUS.md 2026-09-04 for the "alive but wrong" pattern this
# project has hit repeatedly — CMP not binding its port, ffplay mispositioned,
# the 32SX not clock-locked — all "active" the whole time by systemd's own
# reckoning).
#
# Checks (each poll; any one can trigger a rate-limited restart):
#   1. CPU: real capture/encode work is CPU-heavy. Sample the process's own
#      CPU ticks (/proc/<pid>/stat) — near zero = v4l2 read/encode wedged.
#   2. AUDIO WEDGE (added 2026-11-08): ffmpeg stops draining the ATEM ALSA
#      capture (plughw:Extreme,0) while video and CPU look fine → 2 s buffer
#      overflows → XRUN every ~5 s → clicking on the livestream AND back TV.
#      Detected from /proc/asound/Extreme/pcm0c/sub0/status (XRUN state, or
#      hw_ptr advancing while appl_ptr is frozen) plus "ALSA buffer xrun"
#      lines in the journal (needs `journalctl -a`: those lines share a line
#      with ffmpeg's \r progress output and are stored as [blob data]).
#      AUDIO_BAD_POLLS consecutive bad polls → restart.
#   3. VIDEO: from ffmpeg's -progress file — out_time not advancing (output
#      stalled → feed to Subsplash/TV is gone; restart on the first bad poll)
#      or a high share of duplicated frames (input video not arriving →
#      frozen picture; VIDEO_BAD_POLLS consecutive bad polls → restart).
#   None of these taps a UDP tee leg: those ports are each claimed by a single
#   exclusive reader (ffplay/:5000, livestream tile/:5001, DP-4 tile/:5002,
#   SRT relay/:5003).
#
# A restart blips the stream/TV ~5 s; ExecStartPost try-restarts the display
# and relay so the Subsplash event survives (verified live 2026-11-08). The
# feed keeps flowing while degraded, so detection time does not eat into
# Subsplash's no-feed timeout — only the restart itself does.
#
# Alerting: every poll writes ALERT_FILE (JSON: level ok|fail|warn|idle +
# volunteer-facing message). The dashboard serves it at /api/capture-health
# and the livestream cockpit widget shows a banner for fail/warn. warn stays
# up for RECENT_WARN_SEC after an auto-restart so the operator sees it happened.
#
# Env (optional, conf or service Environment=):
#   FFMPEG_CAPTURE_WATCH_POLL_SEC          poll interval seconds (default 30)
#   FFMPEG_CAPTURE_WATCH_GRACE_SEC         grace after (re)start before acting (default 60)
#   FFMPEG_CAPTURE_WATCH_MIN_GAP_SEC       debounce between restarts (default 180)
#   FFMPEG_CAPTURE_WATCH_MAX_PER_HOUR      cap restarts (default 4)
#   FFMPEG_CAPTURE_WATCH_CPU_PCT_MIN       below this %CPU over the sample = stalled (default 15)
#   FFMPEG_CAPTURE_WATCH_AUDIO_BAD_POLLS   consecutive bad-audio polls before restart (default 2)
#   FFMPEG_CAPTURE_WATCH_XRUN_PER_POLL     journal xruns in one poll that count as bad (default 2)
#   FFMPEG_CAPTURE_WATCH_DUP_RATIO_MAX     dup/frames share in one poll that counts as bad (default 0.30)
#   FFMPEG_CAPTURE_WATCH_VIDEO_BAD_POLLS   consecutive high-dup polls before restart (default 2)
#   FFMPEG_CAPTURE_WATCH_RECENT_WARN_SEC   keep the "auto-restarted" warning up this long (default 900)
#   FFMPEG_CAPTURE_WATCH_SAMPLE_SEC / _STALL_SEC  sample window (5) / no-progress seconds = stalled (15)
#   FFMPEG_CAPTURE_WATCH_DISABLE=1         detect + alert, but never restart (for testing)
#   FFMPEG_CAPTURE_WATCH_PCM_STATUS / _PROGRESS_LOG / _ALERT_FILE / _STATE_DIR  path overrides (testing)
#
# systemctl --user status ffmpeg-capture-watch.service

set -uo pipefail

POLL="${FFMPEG_CAPTURE_WATCH_POLL_SEC:-30}"
GRACE="${FFMPEG_CAPTURE_WATCH_GRACE_SEC:-60}"
MIN_GAP="${FFMPEG_CAPTURE_WATCH_MIN_GAP_SEC:-180}"
MAX_HOUR="${FFMPEG_CAPTURE_WATCH_MAX_PER_HOUR:-4}"
CPU_PCT_MIN="${FFMPEG_CAPTURE_WATCH_CPU_PCT_MIN:-15}"
AUDIO_BAD_POLLS="${FFMPEG_CAPTURE_WATCH_AUDIO_BAD_POLLS:-2}"
XRUN_PER_POLL="${FFMPEG_CAPTURE_WATCH_XRUN_PER_POLL:-2}"
DUP_RATIO_MAX="${FFMPEG_CAPTURE_WATCH_DUP_RATIO_MAX:-0.30}"
VIDEO_BAD_POLLS="${FFMPEG_CAPTURE_WATCH_VIDEO_BAD_POLLS:-2}"
RECENT_WARN_SEC="${FFMPEG_CAPTURE_WATCH_RECENT_WARN_SEC:-900}"
SAMPLE_SEC="${FFMPEG_CAPTURE_WATCH_SAMPLE_SEC:-5}"
STALL_SEC="${FFMPEG_CAPTURE_WATCH_STALL_SEC:-15}"
CLK_TCK=$(getconf CLK_TCK 2>/dev/null || echo 100)
RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
PCM_STATUS="${FFMPEG_CAPTURE_WATCH_PCM_STATUS:-/proc/asound/Extreme/pcm0c/sub0/status}"
PROGRESS_LOG="${FFMPEG_CAPTURE_WATCH_PROGRESS_LOG:-${RUNTIME_DIR}/ffmpeg-capture-progress.log}"
ALERT_FILE="${FFMPEG_CAPTURE_WATCH_ALERT_FILE:-$HOME/.local/state/soundbooth/capture-watch.json}"
STATE_DIR="${FFMPEG_CAPTURE_WATCH_STATE_DIR:-${RUNTIME_DIR}/soundbooth-ffmpeg-capture-watch}"
mkdir -p "$STATE_DIR" "$(dirname "$ALERT_FILE")"
RESTART_LOG="${STATE_DIR}/restarts.log"
REASON_FILE="${STATE_DIR}/last-restart-reason"
# shellcheck disable=SC1091
source "$(dirname "${BASH_SOURCE[0]}")/soundbooth-watch-lib.sh"

log() { echo "[ffmpeg-capture-watch $(date +%H:%M:%S)] $*"; }

# utime+stime in clock ticks for a PID, or empty if it's gone.
cpu_ticks() {
    local pid="$1" stat
    stat=$(cat "/proc/${pid}/stat" 2>/dev/null) || return 1
    # Field 2 (comm) can contain spaces/parens — split after the last ')'.
    stat="${stat##*) }"
    # Now fields are 3.. of the original; utime=14th orig => 12th here, stime=15th orig => 13th here.
    read -r -a f <<< "$stat"
    local utime="${f[11]:-}" stime="${f[12]:-}"
    [[ -n "$utime" && -n "$stime" ]] || return 1
    echo $((utime + stime))
}

# "state hw_ptr appl_ptr" from the ATEM capture PCM status ("closed - -" if not open).
pcm_sample() {
    local s
    s=$(cat "$PCM_STATUS" 2>/dev/null) || { echo "missing - -"; return; }
    awk -F: '
        { k=$1; v=$2; gsub(/[ \t]/, "", k); gsub(/[ \t]/, "", v) }
        k=="state" { st=v } k=="hw_ptr" { hw=v } k=="appl_ptr" { ap=v }
        END { if (st=="") st="closed"; print st, (hw==""?"-":hw), (ap==""?"-":ap) }' <<< "$s"
}

# "frame dup_frames out_time_us" from the last complete -progress block.
progress_sample() {
    tail -n 40 "$PROGRESS_LOG" 2>/dev/null | awk -F= '
        /^frame=/ { f=$2 } /^dup_frames=/ { d=$2 } /^out_time_us=/ { o=$2 }
        /^progress=/ { F=f; D=d; O=o; seen=1 }
        END { if (seen) print F+0, D+0, O+0; else print "- - -" }'
}

json_str() { local s="${1//\\/\\\\}"; s="${s//\"/\\\"}"; printf '"%s"' "$s"; }

# write_alert LEVEL MESSAGE [DETAIL] — atomic; the dashboard treats a stale file as "watcher down".
write_alert() {
    local level="$1" msg="$2" detail="${3:-}" last_ts last_reason n tmp
    last_ts=$(tail -n 1 "$RESTART_LOG" 2>/dev/null || true); [[ "$last_ts" =~ ^[0-9]+$ ]] || last_ts=0
    last_reason=$(cat "$REASON_FILE" 2>/dev/null || true)
    n=$(count_restarts_last_hour "$RESTART_LOG")
    tmp="${ALERT_FILE}.tmp.$$"
    printf '{"ts":%d,"level":%s,"message":%s,"detail":%s,"last_restart":%d,"last_restart_reason":%s,"restarts_last_hour":%d,"max_per_hour":%d,"auto_restart":%s}\n' \
        "$(date +%s)" "$(json_str "$level")" "$(json_str "$msg")" "$(json_str "$detail")" \
        "$last_ts" "$(json_str "$last_reason")" "$n" "$MAX_HOUR" \
        "$([[ "${FFMPEG_CAPTURE_WATCH_DISABLE:-0}" == "1" ]] && echo false || echo true)" \
        > "$tmp" && mv -f "$tmp" "$ALERT_FILE"
}

# do_restart REASON — sets RESTART_RESULT: restarted | debounced | capped | disabled | error
do_restart() {
    local reason="$1"
    local now n

    if [[ "${FFMPEG_CAPTURE_WATCH_DISABLE:-0}" == "1" ]]; then
        log "DISABLE set — would restart for: $reason"
        RESTART_RESULT=disabled
        return
    fi

    now=$(date +%s)
    if [[ -n "${LAST_RESTART:-}" ]] && (( now - LAST_RESTART < MIN_GAP )); then
        log "debounced (${MIN_GAP}s) — $reason"
        RESTART_RESULT=debounced
        return
    fi

    n=$(count_restarts_last_hour "$RESTART_LOG")
    if (( n >= MAX_HOUR )); then
        log "MAX restarts/hour (${MAX_HOUR}) reached — NOT restarting ($reason)." \
            "Investigate manually: systemctl --user restart ffmpeg-capture"
        RESTART_RESULT=capped
        return
    fi

    log "ffmpeg-capture unhealthy (${reason}) — restarting [hour count $((n + 1))/${MAX_HOUR}]"
    if systemctl --user restart ffmpeg-capture.service; then
        LAST_RESTART=$now
        record_restart "$RESTART_LOG"
        echo "$reason" > "$REASON_FILE"
        log "restart issued OK"
        RESTART_RESULT=restarted
    else
        log "ERROR: systemctl restart ffmpeg-capture failed"
        RESTART_RESULT=error
    fi
}

# Per-process baselines/counters (reset when the PID changes).
CUR_PID=""
AUDIO_BAD=0
VIDEO_BAD=0
PREV_PROG=""
PREV_PROG_TS=0
LAST_JCHECK=0

log "watching ffmpeg-capture.service (poll ${POLL}s, grace ${GRACE}s, min gap ${MIN_GAP}s, max ${MAX_HOUR}/h," \
    "cpu floor ${CPU_PCT_MIN}%, audio ${AUDIO_BAD_POLLS} bad polls, dup >${DUP_RATIO_MAX} x${VIDEO_BAD_POLLS}," \
    "auto-restart $([[ "${FFMPEG_CAPTURE_WATCH_DISABLE:-0}" == "1" ]] && echo OFF || echo ON))"

while true; do
    sleep "$POLL"
    RESTART_RESULT=""

    if ! systemctl --user is-active --quiet ffmpeg-capture.service 2>/dev/null; then
        # Not our problem — either intentionally stopped, or Restart=always
        # is already handling a process death.
        write_alert idle "Capture not running"
        continue
    fi

    active_since=$(systemctl --user show ffmpeg-capture.service -p ActiveEnterTimestamp --value 2>/dev/null || true)
    if [[ -z "$active_since" || "$active_since" == "n/a" ]]; then
        continue
    fi
    active_since_ts=$(date -d "$active_since" +%s 2>/dev/null) || continue

    pid=$(systemctl --user show ffmpeg-capture.service -p MainPID --value 2>/dev/null || true)
    if [[ -z "$pid" || "$pid" == "0" ]]; then
        continue
    fi
    if [[ "$pid" != "$CUR_PID" ]]; then
        CUR_PID=$pid; AUDIO_BAD=0; VIDEO_BAD=0; PREV_PROG=""; PREV_PROG_TS=0; LAST_JCHECK=0
        SAW_WAIT=0; FF_SINCE=0
    fi

    # start-ffmpeg-capture.sh waits (device, boot-settle gate up to ~90 s) before it exec's ffmpeg
    # under the same PID. Until then there is nothing to judge — and its low CPU would look like a
    # stall — so skip, and (if we saw it waiting) start the grace period when ffmpeg appears.
    if [[ "$(cat "/proc/${pid}/comm" 2>/dev/null)" != "ffmpeg" ]]; then
        SAW_WAIT=1
        write_alert ok "Capture starting (waiting for video / boot settle)"
        continue
    fi
    now=$(date +%s)
    if (( SAW_WAIT )); then
        (( FF_SINCE > 0 )) || FF_SINCE=$now
        age=$((now - FF_SINCE))
    else
        age=$((now - active_since_ts))
    fi
    if (( age < GRACE )); then
        write_alert ok "Capture starting (${age}s)"
        continue
    fi

    # ---- one SAMPLE_SEC window: CPU ticks + 1 Hz ATEM PCM samples ----
    t1=$(cpu_ticks "$pid") || continue
    read -r st hw ap <<< "$(pcm_sample)"
    pcm_states="$st"; pcm_xrun=0; pcm_stall=0
    [[ "$st" == "XRUN" ]] && pcm_xrun=$((pcm_xrun + 1))
    for ((i = 0; i < SAMPLE_SEC; i++)); do
        sleep 1
        read -r st2 hw2 ap2 <<< "$(pcm_sample)"
        pcm_states+=" $st2"
        [[ "$st2" == "XRUN" ]] && pcm_xrun=$((pcm_xrun + 1))
        if [[ "$st" == "RUNNING" && "$st2" == "RUNNING" && "$hw" =~ ^[0-9]+$ && "$hw2" =~ ^[0-9]+$ ]] \
            && (( hw2 > hw && ap2 == ap )); then
            pcm_stall=$((pcm_stall + 1))
        fi
        st=$st2; hw=$hw2; ap=$ap2
    done
    # Re-check the service didn't stop/restart out from under us mid-sample.
    pid2=$(systemctl --user show ffmpeg-capture.service -p MainPID --value 2>/dev/null || true)
    [[ "$pid2" == "$pid" ]] || continue
    t2=$(cpu_ticks "$pid") || continue

    # ---- 1. CPU ----
    delta_ticks=$((t2 - t1))
    pct=$(awk -v d="$delta_ticks" -v tck="$CLK_TCK" -v s="$SAMPLE_SEC" 'BEGIN { printf "%.1f", (d / tck) / s * 100 }')
    cpu_bad=0
    awk -v p="$pct" -v m="$CPU_PCT_MIN" 'BEGIN { exit !(p < m) }' && cpu_bad=1

    # ---- 2. Audio ----
    # First check for this PID: only the sample window just taken (skips startup xruns).
    jsince=$(( LAST_JCHECK > 0 ? LAST_JCHECK : $(date +%s) - SAMPLE_SEC - 1 ))
    LAST_JCHECK=$(date +%s)
    jxrun=$(journalctl --user -u ffmpeg-capture.service --since "@${jsince}" --no-pager -a -o cat 2>/dev/null \
        | tr '\r' '\n' | grep -aciE 'ALSA buffer xrun|ALSA read error' || true)
    jxrun=${jxrun:-0}
    audio_why=""
    if [[ "$st" == "missing" ]]; then
        :   # no ATEM audio card in /proc (gear off / unplugged) — CPU/video checks still apply
    elif [[ "$st" == "closed" ]]; then
        audio_why="ATEM audio input not open"
    elif (( pcm_xrun > 0 )); then
        audio_why="ATEM audio XRUN (${pcm_xrun}/$((SAMPLE_SEC + 1)) samples, ${jxrun} xruns in log)"
    elif (( pcm_stall > 0 )); then
        audio_why="ATEM audio not being read (${pcm_stall}/${SAMPLE_SEC} s stalled, ${jxrun} xruns in log)"
    elif (( jxrun >= XRUN_PER_POLL )); then
        audio_why="${jxrun} ATEM audio xruns since last check"
    fi
    if [[ -n "$audio_why" ]]; then AUDIO_BAD=$((AUDIO_BAD + 1)); else AUDIO_BAD=0; fi

    # ---- 3. Video (progress file) ----
    video_why=""; video_stalled=0
    read -r fr dup ot <<< "$(progress_sample)"
    prog_age=$(( $(date +%s) - $(stat -c %Y "$PROGRESS_LOG" 2>/dev/null || echo 0) ))
    if [[ "$fr" =~ ^[0-9]+$ && -n "$PREV_PROG" ]]; then
        read -r pfr pdup pot <<< "$PREV_PROG"
        if (( ot <= pot && prog_age > STALL_SEC )); then
            video_stalled=1
            video_why="encoder output stalled (no progress for ${prog_age}s)"
        elif (( fr > pfr )); then
            ratio=$(awk -v d="$((dup - pdup))" -v f="$((fr - pfr))" 'BEGIN { printf "%.2f", d / f }')
            if awk -v r="$ratio" -v m="$DUP_RATIO_MAX" 'BEGIN { exit !(r > m) }'; then
                video_why="video input not arriving (${ratio} of frames duplicated)"
            fi
        fi
    fi
    # ffmpeg truncates the -progress file when it opens it, so an existing file with no complete
    # block after the grace period means it wedged before producing any output (no baseline to
    # compare against, and a blocked ffmpeg is not always low-CPU). Absent file = not configured: skip.
    if [[ ! "$fr" =~ ^[0-9]+$ && -e "$PROGRESS_LOG" ]] && (( age >= GRACE + STALL_SEC )); then
        video_stalled=1
        video_why="encoder has produced no progress output ${age}s after start"
    fi
    [[ "$fr" =~ ^[0-9]+$ ]] && { PREV_PROG="$fr $dup $ot"; PREV_PROG_TS=$(date +%s); }
    if [[ -n "$video_why" ]]; then VIDEO_BAD=$((VIDEO_BAD + 1)); else VIDEO_BAD=0; fi

    # ---- decide ----
    reason=""
    if (( cpu_bad )); then
        reason="CPU ${pct}% < ${CPU_PCT_MIN}% floor, ${age}s after (re)start"
    elif (( video_stalled )); then
        reason="$video_why"
    elif (( AUDIO_BAD >= AUDIO_BAD_POLLS )); then
        reason="audio: $audio_why"
    elif (( VIDEO_BAD >= VIDEO_BAD_POLLS )); then
        reason="video: $video_why"
    fi

    detail="cpu=${pct}% pcm=[${pcm_states}] xrun_log=${jxrun} audio_bad=${AUDIO_BAD}/${AUDIO_BAD_POLLS} video_bad=${VIDEO_BAD}/${VIDEO_BAD_POLLS}"
    [[ -n "$audio_why$video_why" ]] && log "unhealthy: ${audio_why:+audio: $audio_why; }${video_why:+video: $video_why; }$detail"

    if [[ -n "$reason" ]]; then
        do_restart "$reason"
        case "$RESTART_RESULT" in
            restarted) write_alert warn "Stream/TV feed auto-restarted at $(date +%H:%M) to fix: ${reason}. Expect a ~5 s blip; check the stream." "$detail"
                       continue ;;
            capped)    write_alert fail "Stream/TV feed problem (${reason}) — auto-restart limit reached (${MAX_HOUR}/h). Restart manually: systemctl --user restart ffmpeg-capture" "$detail"
                       continue ;;
            disabled)  write_alert fail "Stream/TV feed problem: ${reason} (auto-restart is OFF)" "$detail"
                       continue ;;
            *)         : ;;   # debounced/error: fall through to the generic fail below
        esac
    fi

    if [[ -n "$audio_why" || -n "$video_why" ]]; then
        what="${audio_why:+audio glitching (${audio_why})}"
        [[ -n "$video_why" ]] && what="${what:+$what; }video problem (${video_why})"
        write_alert fail "Stream/TV ${what} — auto-restart if it continues" "$detail"
    else
        last_ts=$(tail -n 1 "$RESTART_LOG" 2>/dev/null || true); [[ "$last_ts" =~ ^[0-9]+$ ]] || last_ts=0
        if (( last_ts > 0 && $(date +%s) - last_ts < RECENT_WARN_SEC )); then
            write_alert warn "Feed auto-restarted at $(date -d "@$last_ts" +%H:%M) ($(cat "$REASON_FILE" 2>/dev/null || echo unknown)) — healthy since" "$detail"
        else
            write_alert ok "Capture healthy" "$detail"
        fi
    fi
done
