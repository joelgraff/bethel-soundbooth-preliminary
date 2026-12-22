#!/usr/bin/env bash
# Scheduled start of the Subsplash livestream (fired by livestream-autostart.timer).
#
# The livestream leg (ffmpeg-srt-relay.service) is deliberately NOT enabled at
# boot — see SYSTEM-STATE.md. It starts exactly three ways:
#   1. ~/bin/start-live-stream.sh          (manual)
#   2. livestream-autostart.timer          (this script — recurring schedule)
#   3. dashboard livestream start button   (confirm-gated)
#
# STARTS ON TIME WHATEVER THE CAMERA IS DOING (operator decision, 2026-12-22)
# It used to wait up to 20 min for a camera frame and then give up, because
# livestream-camera-watch.sh ended any stream without camera video after ~75s.
# Since 2026-11-18 that watcher leaves the first 2 h of a live session alone and
# only alerts ("Camera lost - stream still live"), so a start without the camera
# stays up: sound plus whatever the ATEM shows.
#
# Exits 0 even when the start fails, on purpose: a failed oneshot would sit red in
# `systemctl --user status` and the dashboard for the rest of the week. The
# journal ERROR line is the signal (-> phone alert via booth-alert-watch).
#
# Env (optional, ~/.config/soundbooth/livestream-schedule.conf or Environment=):
#   LIVESTREAM_AUTOSTART_DISABLE=1        no-op (kills the schedule without disabling the timer)
#
# systemctl --user status livestream-autostart.service
# Schedule:  ~/bin/livestream-schedule.sh

set -uo pipefail

# Precedence is env > conf > default: the conf uses plain assignments, so sourcing
# it would clobber a value passed in the environment. Capture that first.
_env_disable="${LIVESTREAM_AUTOSTART_DISABLE:-}"
if [[ -f "${HOME}/.config/soundbooth/livestream-schedule.conf" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/.config/soundbooth/livestream-schedule.conf" 2>/dev/null || true
fi
DISABLE="${_env_disable:-${LIVESTREAM_AUTOSTART_DISABLE:-0}}"

log() { echo "[livestream-autostart $(date +%H:%M:%S)] $*"; }

if [[ "$DISABLE" == "1" ]]; then
    log "LIVESTREAM_AUTOSTART_DISABLE=1 — scheduled start suppressed"
    exit 0
fi

if systemctl --user is-active --quiet ffmpeg-srt-relay.service 2>/dev/null; then
    log "livestream already running — nothing to do"
    exit 0
fi

# Measure the service: CPU/load samples while live, then a report + summary after it ends
# (stream-cpu-sampler.sh). A transient unit, so it outlives this script and cannot run twice.
start_sampler() {
    [[ -x "${HOME}/bin/stream-cpu-sampler.sh" ]] || return 0
    if systemd-run --user --quiet --collect --unit=stream-cpu-sampler "${HOME}/bin/stream-cpu-sampler.sh" >/dev/null 2>&1; then
        log "CPU sampler started (stream-cpu-sampler.service)"
    else
        log "CPU sampler not started (already running?)"
    fi
}

log "starting livestream via start-live-stream.sh"
if "${HOME}/bin/start-live-stream.sh"; then
    log "livestream started OK"
    start_sampler
else
    log "ERROR: start-live-stream.sh failed (exit $?)"
fi
exit 0
