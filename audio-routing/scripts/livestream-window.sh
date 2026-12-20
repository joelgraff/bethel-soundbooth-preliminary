#!/usr/bin/env bash
# livestream-window.sh — "are we before or during a livestream?" for checks that probe the network.
#
# Operator rule (2026-12-20): network checks run only before / during a livestream, not around the
# clock. Callers (livestream-camera-watch.sh, soundbooth-health.sh, booth-preflight.sh) source this
# and skip their probes when in_livestream_window says no. wan-watch.sh needs no window: it already
# probes only after a stream failure.
#
# In the window when ANY of these holds:
#   - the livestream relay is up or restarting (ActiveState active / activating / reloading)
#   - the scheduled-start job (livestream-autostart.service) is running, e.g. waiting for the camera
#   - the next start (weekly livestream-autostart.timer or one-time livestream-once.timer) is within
#     LIVESTREAM_WINDOW_BEFORE_SEC (default 1800 = 30 min)
# A manual start is covered from the moment the relay starts.
#
# Not meant to be run directly:
#   source "$(dirname "${BASH_SOURCE[0]}")/livestream-window.sh"
#   in_livestream_window && probe...
#   livestream_next_start      # -> soonest future start, epoch seconds (0 = none)
#
# Overrides (tests, or to force checks on): LIVESTREAM_WINDOW=1 (always in) / 0 (never),
# LIVESTREAM_NEXT_START_EPOCH (skip the timer lookup), LIVESTREAM_WINDOW_NOW (epoch).

_lw_prop() { systemctl --user show -p "$1" --value "$2" 2>/dev/null; }

_lw_epoch() {  # systemd local-time string -> epoch, 0 if none
    local t="$1"
    [[ -n "$t" && "$t" != "n/a" && "$t" != "0" ]] || { echo 0; return; }
    date -d "$t" +%s 2>/dev/null || echo 0
}

livestream_next_start() {
    if [[ -n "${LIVESTREAM_NEXT_START_EPOCH:-}" ]]; then echo "$LIVESTREAM_NEXT_START_EPOCH"; return; fi
    local best=0 e unit
    for unit in livestream-autostart.timer livestream-once.timer; do
        [[ "$(_lw_prop ActiveState "$unit")" == active ]] || continue
        e="$(_lw_epoch "$(_lw_prop NextElapseUSecRealtime "$unit")")"
        if (( e > 0 && (best == 0 || e < best) )); then best=$e; fi
    done
    echo "$best"
}

in_livestream_window() {
    case "${LIVESTREAM_WINDOW:-}" in 1) return 0 ;; 0) return 1 ;; esac
    local st now next before="${LIVESTREAM_WINDOW_BEFORE_SEC:-1800}"
    st="$(_lw_prop ActiveState ffmpeg-srt-relay.service)"
    [[ "$st" == active || "$st" == activating || "$st" == reloading ]] && return 0
    st="$(_lw_prop ActiveState livestream-autostart.service)"
    [[ "$st" == active || "$st" == activating ]] && return 0
    now="${LIVESTREAM_WINDOW_NOW:-$(date +%s)}"
    next="$(livestream_next_start)"
    (( next > 0 && next - now <= before )) && return 0
    return 1
}
