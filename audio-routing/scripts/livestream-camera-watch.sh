#!/usr/bin/env bash
# Auto-end the Subsplash livestream if the program camera goes unreachable.
#
# The camera at CAMERA_NETWORK_IP is the same physical unit whose SDI output
# feeds the ATEM's program input. It is NOT based on ATEM/video0 presence:
# the ATEM and booth PC typically stay powered well after the camera itself
# is switched off, so /dev/video0 never disappears in the normal
# end-of-service sequence.
#
# ICMP ping alone is NOT sufficient (disproven by live test 2026-08-30): this
# camera's network interface stays up and its RTSP server keeps answering
# DESCRIBE/handshake requests even when the video encoder itself is off — the
# SDP negotiation succeeds but zero RTP video packets are ever delivered. So
# health is judged by actually pulling one frame over RTSP, not just pinging.
#
# This is a *complement* to ~/bin/stop-live-stream.sh, not a replacement:
# without it, the livestream would otherwise sit dead-air on Subsplash from
# whenever the camera is powered off until someone remembers to run
# stop-live-stream.sh (or up to Subsplash's own 8h timeout).
#
# Only ever STOPS the relay — never restarts it when the camera comes back.
# Resuming a live broadcast is always a deliberate operator action:
# ~/bin/start-live-stream.sh.
#
# PROTECTED WINDOW (2026-11-18, operator decision): Subsplash ends an event ~90 s after our stream
# stops, and an ended event can't be restarted. So for the first LIVESTREAM_CAMERA_PROTECT_SEC
# (default 2 h) of a live session, losing the camera does NOT stop the stream: audio and slides /
# a placard are better than ending the event. It logs "CAMERA LOST while live" (-> phone alert via
# booth-alert-watch) and shows a banner in the livestream widget instead. After the window, camera
# loss ends the stream as before (a backstop; operators normally press Stop Livestream).
# A live session starts when the relay is first seen active, and ends after the relay has been
# inactive for LIVESTREAM_SESSION_GAP_SEC (default 300 s), so reconnects don't restart the window.
# State for the dashboard: ~/.local/state/soundbooth/camera-watch.json
#
# Env (optional, ~/.config/soundbooth/camera.conf or service Environment=):
#   CAMERA_NETWORK_IP              camera IP to ping (default 192.0.2.202)
#   LIVESTREAM_CAMERA_POLL_SEC     poll interval (default 30; network usage limit, 2026-12-20)
#   LIVESTREAM_CAMERA_GRACE_SEC    seconds unreachable before ending stream (default 60)
#   LIVESTREAM_CAMERA_WATCH_DISABLE=1   no-op loop (for testing)
#   LIVESTREAM_CAMERA_PROBE_TIMEOUT_SEC RTSP frame-probe timeout (default 6)
#   LIVESTREAM_CAMERA_PROTECT_SEC  live-session seconds during which camera loss never stops the stream (default 7200; 0 = off)
#   LIVESTREAM_SESSION_GAP_SEC     relay inactive this long = the live session is over (default 300)
#
# systemctl --user status livestream-camera-watch.service

set -uo pipefail

if [[ -f "${HOME}/.config/soundbooth/camera.conf" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/.config/soundbooth/camera.conf" 2>/dev/null || true
fi
CAMERA_NETWORK_IP="${CAMERA_NETWORK_IP:-192.0.2.202}"

POLL="${LIVESTREAM_CAMERA_POLL_SEC:-30}"
GRACE="${LIVESTREAM_CAMERA_GRACE_SEC:-60}"
PROBE_TIMEOUT="${LIVESTREAM_CAMERA_PROBE_TIMEOUT_SEC:-6}"
PROTECT="${LIVESTREAM_CAMERA_PROTECT_SEC:-7200}"
SESSION_GAP="${LIVESTREAM_SESSION_GAP_SEC:-300}"
STATE_DIR="${HOME}/.local/state/soundbooth"
STATE_FILE="${STATE_DIR}/camera-watch.json"

log() { echo "[livestream-camera-watch $(date +%H:%M:%S)] $*"; }

relay_live() { systemctl --user is-active --quiet ffmpeg-srt-relay.service 2>/dev/null; }

# Network usage limits (operator 2026-12-20, SYSTEM-STATE "Network usage limits"): this watcher only
# acts on a live stream, so it pings / pulls a frame ONLY while the relay is live, every 30 s.

# write_state LEVEL MESSAGE  (level: ok | warn | fail | idle) — read by dashboard /api/camera-watch
write_state() {
    mkdir -p "$STATE_DIR" 2>/dev/null || return 0
    local msg=${2//\\/\\\\}; msg=${msg//\"/\\\"}
    printf '{"ts": %s, "level": "%s", "message": "%s", "camera_ok": %s, "lost_since": %s, "live_since": %s, "protected_until": %s}\n' \
        "$(date +%s)" "$1" "$msg" "$([[ $down_since -eq 0 ]] && echo true || echo false)" "$down_since" \
        "$live_since" "$(( live_since > 0 && PROTECT > 0 ? live_since + PROTECT : 0 ))" > "${STATE_FILE}.tmp" \
        && mv -f "${STATE_FILE}.tmp" "$STATE_FILE"
}

hm() { date -d "@$1" +%H:%M; }

# Ping is a fast pre-check for a fully-dead network path. It is NOT
# sufficient on its own — this camera's RTSP server keeps responding even
# with the video encoder off — so a ping success falls through to an actual
# frame pull below before being trusted.
camera_reachable() {
    if ! ping -c 1 -W 1 "$CAMERA_NETWORK_IP" >/dev/null 2>&1; then
        return 1
    fi

    local probe_file
    probe_file="$(mktemp --suffix=.jpg 2>/dev/null)" || return 1
    # Two guards against a probe that never returns. Found 2026-11-29: with the camera's encoder off,
    # ffmpeg sat blocked on the RTSP socket and ignored timeout's SIGTERM, so this watcher hung inside
    # the probe from 2026-11-24 03:59 until it was restarted: no camera watching at all for 5 days,
    # two services included. -timeout makes ffmpeg give up on a silent socket itself (microseconds);
    # -k sends SIGKILL 2 s after the SIGTERM if it still hasn't exited.
    timeout -k 2 "$PROBE_TIMEOUT" ffmpeg -y -loglevel error -rtsp_transport tcp \
        -timeout "$(( PROBE_TIMEOUT * 1000000 ))" \
        -i "rtsp://${CAMERA_NETWORK_IP}" -frames:v 1 -q:v 2 "$probe_file" \
        >/dev/null 2>&1
    local got_frame=1
    [[ -s "$probe_file" ]] && got_frame=0
    rm -f "$probe_file"
    return "$got_frame"
}

down_since=0
ended_for_this_outage=0
warned_for_this_outage=0
live_since=0
inactive_since=0

log "watching camera ${CAMERA_NETWORK_IP} every ${POLL}s while the stream is live — camera loss ends the livestream after ${GRACE}s, except in the first $((PROTECT / 60)) min of a live session (alert only)"

while true; do
    sleep "$POLL"

    if [[ "${LIVESTREAM_CAMERA_WATCH_DISABLE:-0}" == "1" ]]; then
        continue
    fi

    now=$(date +%s)
    # Track the live session (reconnect gaps shorter than SESSION_GAP don't end it).
    if relay_live; then
        inactive_since=0
        if [[ "$live_since" -eq 0 ]]; then live_since=$now; fi
        live=1
    else
        live=0
        if [[ "$inactive_since" -eq 0 ]]; then inactive_since=$now; fi
        if [[ "$live_since" -ne 0 && $((now - inactive_since)) -ge "$SESSION_GAP" ]]; then live_since=0; fi
    fi

    if [[ $live -eq 0 ]]; then
        # Not live: no probe. Forget any half-counted outage, keep the state file fresh
        # (soundbooth-health FAILs "camera watcher STUCK" if it goes > 120 s without a report).
        if [[ "$down_since" -ne 0 ]]; then log "stream not live: camera checks paused"; fi
        down_since=0; ended_for_this_outage=0; warned_for_this_outage=0
        write_state idle "not checking: the stream is not live"
        continue
    fi

    if camera_reachable; then
        if [[ "$down_since" -ne 0 ]]; then
            if [[ "$warned_for_this_outage" -eq 1 ]]; then
                log "CAMERA BACK while live after $(( now - down_since ))s (${CAMERA_NETWORK_IP}) — switch the ATEM back to the camera when ready"
            else
                log "camera reachable again (${CAMERA_NETWORK_IP})"
            fi
        fi
        down_since=0
        ended_for_this_outage=0
        warned_for_this_outage=0
        write_state "$([[ $live -eq 1 ]] && echo ok || echo idle)" ""
        continue
    fi

    if [[ "$down_since" -eq 0 ]]; then
        down_since=$now
        log "camera unreachable (${CAMERA_NETWORK_IP}) — starting ${GRACE}s grace period"
        write_state "$([[ $live -eq 1 ]] && echo ok || echo idle)" ""
        continue
    fi

    elapsed=$((now - down_since))
    if [[ "$elapsed" -lt "$GRACE" ]]; then
        continue
    fi

    if [[ "$live" -eq 0 ]]; then
        if [[ "$ended_for_this_outage" -eq 0 ]]; then log "livestream already stopped — nothing to do"; fi
        ended_for_this_outage=1
        write_state idle ""
        continue
    fi

    # Protected window: keep the stream (Subsplash can't restart an ended event); alert once per outage.
    if [[ "$PROTECT" -gt 0 && $((now - live_since)) -lt "$PROTECT" ]]; then
        left=$(( (live_since + PROTECT - now + 59) / 60 ))
        if [[ "$warned_for_this_outage" -eq 0 ]]; then
            log "CAMERA LOST while live for ${elapsed}s (${CAMERA_NETWORK_IP}) — stream kept running (protected for another ${left} min); switch the ATEM to slides or a placard"
            warned_for_this_outage=1
        fi
        write_state fail "Camera lost since $(hm "$down_since"). The stream is still live (sound + whatever the ATEM shows). Switch the ATEM to slides or the placard; check the camera's power and network."
        continue
    fi

    # Only act once per outage — don't spam stop-live-stream.sh every poll
    # while the camera stays down.
    if [[ "$ended_for_this_outage" -eq 1 ]]; then
        continue
    fi

    log "camera unreachable for ${elapsed}s — ending livestream"
    if "${HOME}/bin/stop-live-stream.sh"; then
        log "livestream ended OK"
    else
        log "ERROR: stop-live-stream.sh failed"
    fi
    ended_for_this_outage=1
    write_state idle ""
done
