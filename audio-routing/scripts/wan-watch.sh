#!/usr/bin/env bash
# Internet diagnostics when the livestream fails: where did the connection break, and for how long?
#
# NETWORK USAGE LIMITS (operator 2026-12-20; church IT objected to pinging every 2 s). See SYSTEM-STATE
# "Network usage limits". This script never probes on its own schedule:
#   - idle: follows the journal only (sends nothing on the network)
#   - a stream failure ("ffmpeg-srt-relay.service: Failed with result" or ffmpeg-srt-watch's
#     "SRT hang/failure detected") opens a diagnostic window of WAN_WATCH_DIAG_SEC (300 = 5 min),
#     extended by further failures, but NEVER longer than WAN_WATCH_DIAG_MAX_SEC (900 = 15 min)
#   - at most WAN_WATCH_MAX_PER_DAY (4) windows a day; later failures that day are only logged
#   - one round every WAN_WATCH_INTERVAL_SEC (10 s, minimum 10): ONE ping to 1.1.1.1; 8.8.8.8 only if
#     that fails; then a web connection (TCP 1.1.1.1:443); the router (LAN) only if all of those fail
#   - one path trace (mtr, 3 cycles, 12 hops max: ~30 small probes) per window, at most every
#     WAN_WATCH_TRACE_GAP_SEC (1800 = 30 min)
# So a normal 5-min window sends ~30 pings and one trace.
#
# Logs only state changes, to the journal (booth-alert-watch.sh turns these into phone alerts):
#   internet DOWN (router OK; next hop X not answering): router WAN / modem / cable line
#   internet DOWN (router OK; next hop X answering): beyond the first ISP hop
#   router DOWN                    -> the booth can't reach its own router: cable / switch / router
#   ... back after N s (checks every 10 s)  -> length is accurate to about one interval
#   pings lost but a web connection worked   -> only ICMP was dropped, not an outage
# A round counts as down only when the pings AND the web connection all fail, so one round is enough.
# Caveat: the stream notices a drop 5-15 s after it starts, so a short drop can be over before the
# window opens; drops tend to come in clusters, so the window can still time the next one.
#   journalctl --user -u wan-watch
#
# Manual run (prints to the terminal; same rate, capped at 15 min):  wan-watch.sh --diagnose [MINUTES]
#
# Overrides (cannot go below the limits above, except in tests with WAN_WATCH_TEST=1):
# WAN_WATCH_INTERVAL_SEC, WAN_WATCH_DIAG_SEC, WAN_WATCH_DIAG_MAX_SEC, WAN_WATCH_MAX_PER_DAY,
# WAN_WATCH_TRACE_GAP_SEC, WAN_WATCH_HOSTS ("1.1.1.1 8.8.8.8"), WAN_WATCH_TCP ("1.1.1.1:443", empty = off).
# Tests: WAN_WATCH_TEST=1, WAN_WATCH_LOG_CMD (journal follower), WAN_WATCH_STATE_DIR.

set -uo pipefail

INTERVAL="${WAN_WATCH_INTERVAL_SEC:-10}"
DIAG_SEC="${WAN_WATCH_DIAG_SEC:-300}"
DIAG_MAX="${WAN_WATCH_DIAG_MAX_SEC:-900}"
MAX_PER_DAY="${WAN_WATCH_MAX_PER_DAY:-4}"
TRACE_GAP="${WAN_WATCH_TRACE_GAP_SEC:-1800}"
HOSTS="${WAN_WATCH_HOSTS:-1.1.1.1 8.8.8.8}"
TCP="${WAN_WATCH_TCP-1.1.1.1:443}"
STATE_DIR="${WAN_WATCH_STATE_DIR:-${HOME}/.local/state/soundbooth}"
HOP_FILE="${STATE_DIR}/wan-next-hop"        # cached: first hop beyond the router
DEADLINE_FILE="${STATE_DIR}/wan-watch.deadline"
RUNS_FILE="${STATE_DIR}/wan-watch.runs"     # epoch of each window started (daily limit)
TRACE_FILE="${STATE_DIR}/wan-watch.last-trace"
TRACE_HOST="${HOSTS%% *}"

# The limits are a policy, not just defaults: overrides may only make the script quieter.
if [[ "${WAN_WATCH_TEST:-0}" != 1 ]]; then
    (( ${INTERVAL%.*} < 10 )) && INTERVAL=10
    (( DIAG_MAX > 900 )) && DIAG_MAX=900
    (( ${DIAG_SEC%.*} > DIAG_MAX )) && DIAG_SEC=$DIAG_MAX
    (( MAX_PER_DAY > 4 )) && MAX_PER_DAY=4
    (( TRACE_GAP < 1800 )) && TRACE_GAP=1800
fi

log() { echo "[wan-watch $(date +%T)] $*"; }
up() { ping -n -q -c 1 -W 1 "$1" >/dev/null 2>&1; }
tcp_up() {
    [[ -n "$TCP" ]] || return 1
    timeout 2 bash -c ": > /dev/tcp/${TCP%:*}/${TCP##*:}" 2>/dev/null
}
gateway() { ip -4 route show default 2>/dev/null | awk '{print $3; exit}'; }

# mtr report -> "path:" lines; also caches the first hop beyond the router when it answered.
trace_path() {
    local gw="$1" report hop last
    last="$(cat "$TRACE_FILE" 2>/dev/null)"; last="${last:-0}"
    if (( $(date +%s) - last < TRACE_GAP )); then
        log "path: not traced (last trace $(( ($(date +%s) - last) / 60 )) min ago; limit one per $(( TRACE_GAP / 60 )) min)"
        return
    fi
    command -v mtr >/dev/null || { log "path: mtr not installed"; return; }
    mkdir -p "$STATE_DIR"; date +%s > "$TRACE_FILE"
    report="$(timeout 30 mtr -n -r -c 3 -m 12 "$TRACE_HOST" 2>/dev/null)" || true
    [[ -n "$report" ]] || { log "path: trace failed"; return; }
    while IFS= read -r line; do
        [[ "$line" =~ ^[[:space:]]*[0-9]+\.\|-- ]] && log "path: ${line#"${line%%[![:space:]]*}"}"
    done <<<"$report"
    hop="$(awk -v gw="$gw" '$1 ~ /^[0-9]+\.\|--$/ && $2 != "???" && $2 != gw && $3+0 < 100 { print $2; exit }' <<<"$report")"
    if [[ -n "$hop" ]]; then echo "$hop" > "$HOP_FILE"; fi
}

# Windows started in the last 24 h (and prune older entries).
runs_today() {
    local cutoff=$(( $(date +%s) - 86400 ))
    [[ -f "$RUNS_FILE" ]] || { echo 0; return; }
    awk -v c="$cutoff" '$1+0 >= c' "$RUNS_FILE" > "${RUNS_FILE}.tmp" && mv -f "${RUNS_FILE}.tmp" "$RUNS_FILE"
    wc -l < "$RUNS_FILE"
}

# One diagnostic window; runs until the deadline file's time (others may push it later), hard cap DIAG_MAX.
diagnose() {
    local reason="$1" gw hop now_state state=up since=0 outages=0 icmp_noted=0
    local net now detail started deadline
    started=$(date +%s)
    gw="$(gateway)"
    hop="$(cat "$HOP_FILE" 2>/dev/null)"
    log "diagnostics (${reason}): router ${gw:-none}, next hop ${hop:-unknown}, internet ${HOSTS}${TCP:+, web ${TCP}}, one check every ${INTERVAL}s, at most $(( DIAG_MAX / 60 )) min"
    trace_path "$gw" &
    local trace_pid=$!
    while :; do
        now=$(date +%s)
        deadline="$(cat "$DEADLINE_FILE" 2>/dev/null)"; deadline="${deadline:-0}"
        (( now - started >= DIAG_MAX )) && break
        # past the deadline: stop, unless an outage is still being timed (up to the cap above)
        (( now >= deadline )) && [[ $state == up ]] && break
        gw="$(gateway)"
        net=down
        for h in $HOSTS; do if up "$h"; then net=up; break; fi; done
        if [[ $net == down ]] && tcp_up; then
            net=up
            if (( ! icmp_noted )); then log "pings lost but a web connection to ${TCP} worked: ICMP only, not an outage"; icmp_noted=1; fi
        fi
        if [[ $net == up ]]; then now_state=up
        elif [[ -n "$gw" ]] && up "$gw"; then now_state=internet
        else now_state=router; fi

        if [[ $now_state == up ]]; then
            if [[ $state != up ]]; then log "${state} back after $(( $(date +%s) - since )) s (checks every ${INTERVAL} s)"; state=up; fi
        elif [[ $state == up ]]; then
            since=$(date +%s); state=$now_state; outages=$((outages + 1))
            if [[ $now_state == internet ]]; then
                hop="$(cat "$HOP_FILE" 2>/dev/null)"
                if [[ -z "$hop" ]]; then detail="next hop unknown): ISP / router WAN side"
                elif up "$hop"; then detail="next hop ${hop} answering): beyond the first ISP hop"
                else detail="next hop ${hop} not answering): router WAN / modem / cable line"; fi
                log "internet DOWN (router ${gw} OK; ${detail}"
            else
                log "router DOWN (${gw:-no default route}): cable / switch / router"
            fi
        fi
        sleep "$INTERVAL"
    done
    wait "$trace_pid" 2>/dev/null
    if [[ $state != up ]]; then log "diagnostics done: ${state} STILL DOWN after $(( $(date +%s) - since )) s ($(( DIAG_MAX / 60 ))-min limit reached)"
    else log "diagnostics done: ${outages} outage(s) in $(( $(date +%s) - started )) s"; fi
}

set_deadline() {  # seconds from now (diagnose() enforces the window cap)
    mkdir -p "$STATE_DIR"; echo $(( $(date +%s) + ${1%.*} )) > "$DEADLINE_FILE"
}

if [[ "${1:-}" == --diagnose ]]; then
    if [[ -n "${2:-}" ]]; then
        [[ "$2" =~ ^[0-9]+$ ]] || { echo "usage: wan-watch.sh --diagnose [MINUTES]" >&2; exit 2; }
        secs=$(( $2 * 60 )); (( secs > DIAG_MAX )) && secs=$DIAG_MAX
    else secs="$DIAG_SEC"; fi
    set_deadline "$secs"
    diagnose "manual"
    exit 0
fi

log "idle: no routine checks; diagnostics only after a stream failure (one check per ${INTERVAL}s, at most $(( DIAG_MAX / 60 )) min, ${MAX_PER_DAY} a day)"
diag_pid=""
limit_logged=0
bash -c "${WAN_WATCH_LOG_CMD:-journalctl --user -f -n 0 -o cat -u ffmpeg-srt-relay.service -u ffmpeg-srt-watch.service}" 2>/dev/null |
while IFS= read -r line; do
    case "$line" in
        *"ffmpeg-srt-relay.service: Failed with result"*|*"SRT hang/failure detected"*)
            if [[ -n "$diag_pid" ]] && kill -0 "$diag_pid" 2>/dev/null; then
                set_deadline "$DIAG_SEC"
                log "stream failed again: diagnostics extended (cap $(( DIAG_MAX / 60 )) min from the start)"
            elif (( $(runs_today) >= MAX_PER_DAY )); then
                (( limit_logged )) || log "stream failed: no diagnostics (limit of ${MAX_PER_DAY} a day reached)"
                limit_logged=1
            else
                limit_logged=0
                mkdir -p "$STATE_DIR"; date +%s >> "$RUNS_FILE"
                set_deadline "$DIAG_SEC"
                diagnose "stream failed" &
                diag_pid=$!
            fi ;;
    esac
done
