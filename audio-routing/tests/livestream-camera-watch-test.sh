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
# RTSP frame probe: the output file is the last argument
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
        bash "$SCRIPT" > "$T/log" 2>&1 &
    WPID=$!
}
stop_watch() { kill "$WPID" 2>/dev/null; wait "$WPID" 2>/dev/null; }
stops() { local n; n=$(grep -c stop "$T/stops" 2>/dev/null); echo "${n:-0}"; }
check() {  # name expected_stops
    local n; n=$(stops)
    if [[ "$n" == "$2" ]]; then echo "PASS  $1 (stops=$n)"; else echo "FAIL  $1: stops=$n, expected $2"; sed 's/^/      /' "$T/log"; FAILS=$((FAILS+1)); fi
}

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

echo; if (( FAILS )); then echo "=== $FAILS failed ==="; exit 1; else echo "=== all passed ==="; fi
