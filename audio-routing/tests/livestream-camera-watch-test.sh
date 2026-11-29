#!/bin/bash
# Behaviour test for scripts/livestream-camera-watch.sh — the watcher that ENDS the Subsplash
# livestream on its own when the program camera stops delivering video. A false positive cuts a
# live service, so every path that can (or must not) call stop-live-stream.sh is covered here.
#
# Runs the REAL script with PATH shims (ping, ffmpeg, systemctl) and a fake $HOME holding a fake
# stop-live-stream.sh; poll 1 s, grace 3 s. Touches nothing real. exit 0 = pass.
# Run: bash audio-routing/tests/livestream-camera-watch-test.sh
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$HERE/../scripts/livestream-camera-watch.sh"
T=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/home/bin"
FAILS=0

# --- shims: state lives in files so the test can flip it while the watcher runs ---
cat > "$T/bin/ping" <<EOF
#!/bin/bash
exit \$(cat "$T/ping")            # 0 = camera answers on the network
EOF
cat > "$T/bin/ffmpeg" <<EOF
#!/bin/bash
# RTSP frame probe: the output file is the last argument. frame=hang: block forever and ignore SIGTERM,
# like the real ffmpeg did 2026-11-24..29 with the camera's encoder off.
if [[ \$(cat "$T/frame") == hang ]]; then trap '' TERM; while :; do sleep 1; done; fi
[[ \$(cat "$T/frame") == 1 ]] && echo jpeg > "\${@: -1}"
exit 0
EOF
cat > "$T/bin/systemctl" <<EOF
#!/bin/bash
[[ "\$*" == *is-active*ffmpeg-srt-relay* ]] && exit \$(cat "$T/relay")   # 0 = live
exit 0
EOF
cat > "$T/home/bin/stop-live-stream.sh" <<EOF
#!/bin/bash
echo stop >> "$T/stops"; echo 3 > "$T/relay"     # like the real one: relay goes inactive
EOF
chmod +x "$T/bin/"* "$T/home/bin/"*

set_state() { echo "$1" > "$T/ping"; echo "$2" > "$T/frame"; }   # ping_rc frame(1/0)
start() {
    : > "$T/stops"; echo "${1:-0}" > "$T/relay"
    HOME="$T/home" PATH="$T/bin:$PATH" LIVESTREAM_CAMERA_POLL_SEC=1 LIVESTREAM_CAMERA_GRACE_SEC=3 \
        LIVESTREAM_CAMERA_PROBE_TIMEOUT_SEC=2 CAMERA_NETWORK_IP=192.0.2.1 \
        LIVESTREAM_CAMERA_PROTECT_SEC="${PROTECT:-0}" LIVESTREAM_SESSION_GAP_SEC="${GAP:-300}" \
        bash "$SCRIPT" > "$T/log" 2>&1 &
    WPID=$!
}
stop_watch() { kill "$WPID" 2>/dev/null; wait "$WPID" 2>/dev/null; }
stops() { local n; n=$(grep -c stop "$T/stops" 2>/dev/null); echo "${n:-0}"; }
check() {  # name expected_stops
    local n; n=$(stops)
    if [[ "$n" == "$2" ]]; then echo "PASS  $1 (stops=$n)"; else echo "FAIL  $1: stops=$n, expected $2"; sed 's/^/      /' "$T/log"; FAILS=$((FAILS+1)); fi
}

# Cases 1-8 run with the protected window OFF (PROTECT=0): the plain "camera loss ends the stream"
# backstop. Cases 9-12 test the protected window (2026-11-18 decision, built 2026-11-29).

# 1. Camera healthy the whole time -> never ends the stream
set_state 0 1; start; sleep 7; stop_watch; check "healthy camera never ends stream" 0

# 2. Camera powered off (no ping) -> ends the stream once, after grace, not every poll
set_state 1 0; start; sleep 9; stop_watch; check "camera off ends stream exactly once" 1

# 3. Encoder off but network + RTSP handshake up (2026-08-30 case) -> must still end it
set_state 0 0; start; sleep 9; stop_watch; check "ping ok but no frames ends stream" 1

# 4. Short blip (< grace) then back -> must NOT end the stream
set_state 1 0; start; sleep 2.5; set_state 0 1; sleep 5; stop_watch; check "blip shorter than grace is ignored" 0

# 5. Flapping (down 2 s / up 1 s, never 3 s continuous) -> must NOT end the stream
set_state 0 1; start
for _ in 1 2 3 4; do set_state 1 0; sleep 2; set_state 0 1; sleep 1.2; done
stop_watch; check "flapping camera never reaches grace" 0

# 6. Outage while the relay is already stopped -> no stop call
set_state 1 0; start 3; sleep 8; stop_watch; check "relay already off: no stop call" 0

# 7. Outage -> ended; camera back; operator restarts stream; second outage -> ended again
set_state 1 0; start; sleep 7; set_state 0 1; sleep 3; echo 0 > "$T/relay"; set_state 1 0; sleep 8; stop_watch
check "second outage after recovery ends the restarted stream" 2

# 8. Disabled flag -> never acts
set_state 1 0; : > "$T/stops"; echo 0 > "$T/relay"
HOME="$T/home" PATH="$T/bin:$PATH" LIVESTREAM_CAMERA_POLL_SEC=1 LIVESTREAM_CAMERA_GRACE_SEC=2 \
    LIVESTREAM_CAMERA_WATCH_DISABLE=1 bash "$SCRIPT" > "$T/log" 2>&1 & WPID=$!
sleep 6; stop_watch; check "DISABLE=1 never ends stream" 0

logcheck() {  # name pattern expected_count
    local n; n=$(grep -c -- "$2" "$T/log"); n=${n:-0}
    if [[ "$n" == "$3" ]]; then echo "PASS  $1 ($n)"; else echo "FAIL  $1: '$2' x$n, expected $3"; sed 's/^/      /' "$T/log"; FAILS=$((FAILS+1)); fi
}
state_level() { python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["level"])' "$T/home/.local/state/soundbooth/camera-watch.json" 2>/dev/null; }

# 9. Protected window: camera lost while live -> stream NOT stopped, one CAMERA LOST alert line, banner state "fail"
PROTECT=60 set_state 1 0; PROTECT=60 start; sleep 9
lvl=$(state_level); stop_watch
check "protected: camera loss does not end the stream" 0
logcheck "protected: one CAMERA LOST line (not every poll)" "CAMERA LOST while live" 1
[[ "$lvl" == fail ]] && echo "PASS  protected: banner state is fail" || { echo "FAIL  banner state '$lvl', expected fail"; FAILS=$((FAILS+1)); }

# 10. Protected: camera comes back -> CAMERA BACK logged, state ok
set_state 1 0; PROTECT=60 start; sleep 7; set_state 0 1; sleep 3
lvl=$(state_level); stop_watch
logcheck "protected: CAMERA BACK when video returns" "CAMERA BACK while live after" 1
[[ "$lvl" == ok ]] && echo "PASS  protected: banner clears (ok)" || { echo "FAIL  banner state '$lvl', expected ok"; FAILS=$((FAILS+1)); }

# 11. Window expires while the camera is still lost -> the backstop ends the stream once
set_state 1 0; PROTECT=8 start; sleep 14; stop_watch
check "after the window, camera loss ends the stream (once)" 1

# 12. A short relay gap (reconnect) does not restart the window. Live 8 s, off 2 s, live again, camera
#     lost at ~10 s. Window 12 s from the FIRST start ends at ~13 s -> stopped by ~17 s. Had the gap
#     restarted it, the window would run to ~22 s and nothing would be stopped yet.
set_state 0 1; PROTECT=12 GAP=30 start; sleep 8; echo 3 > "$T/relay"; sleep 2; echo 0 > "$T/relay"
set_state 1 0; sleep 7; stop_watch
check "reconnect gap does not restart the protected window" 1

# 13. Probe that hangs and ignores SIGTERM (2026-11-29 finding) -> watcher must still get past it, see
#     the camera as lost and act (protection off here: ends the stream). Probe timeout 2 s + kill 2 s.
set_state 0 hang; start; sleep 22; stop_watch
check "hung RTSP probe does not freeze the watcher" 1

echo; if (( FAILS )); then echo "=== $FAILS failed ==="; exit 1; else echo "=== all passed ==="; fi
