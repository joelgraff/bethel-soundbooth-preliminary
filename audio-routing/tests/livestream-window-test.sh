#!/usr/bin/env bash
# Hermetic test: network checks run only before / during a livestream (operator 2026-12-20).
#   - livestream-window.sh: in_livestream_window / livestream_next_start
#   - soundbooth-health.sh: ATEM / camera pings skipped outside the window
#   - livestream-camera-watch.sh: no ping or frame pull unless the stream is live
#   - soundbooth-health.sh: ping results reused for 60 s (network usage limits)
# systemctl, ping and ffmpeg are stubs on PATH; nothing touches the real system or network.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="${REPO}/audio-routing/scripts"
T="$(mktemp -d)"; WPID=""
cleanup() { [[ -n "$WPID" ]] && kill "$WPID" 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$T/bin" "$T/units" "$T/home/bin"
export STUB_UNITS="$T/units"

# systemctl stub: `show -p PROP --value UNIT` answers from $STUB_UNITS/<unit>.<PROP>; is-active from
# <unit>.ActiveState. Everything else succeeds silently.
cat > "$T/bin/systemctl" <<'EOF'
#!/usr/bin/env bash
[[ "${1:-}" == --user ]] && shift
case "${1:-}" in
    show) prop=""; unit=""; shift
          while (( $# )); do case "$1" in -p) prop="$2"; shift 2 ;; --value) shift ;; *) unit="$1"; shift ;; esac; done
          cat "${STUB_UNITS}/${unit}.${prop}" 2>/dev/null; exit 0 ;;
    is-active) for u in "$@"; do [[ "$u" == -* ]] && continue; [[ "$(cat "${STUB_UNITS}/${u}.ActiveState" 2>/dev/null)" == active ]] && exit 0; done; exit 3 ;;
esac
exit 0
EOF
cat > "$T/bin/ping" <<'EOF'
#!/usr/bin/env bash
echo "${!#}" >> "${STUB_UNITS}/../ping-calls"; exit 0
EOF
cat > "$T/bin/ffmpeg" <<'EOF'
#!/usr/bin/env bash
echo frame >> "${STUB_UNITS}/../frame-calls"; out="${!#}"; echo x > "$out"; exit 0
EOF
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"

pass=0; fail=0
check() { local n="$1"; shift; if "$@"; then echo "  ok   - $n"; pass=$((pass+1)); else echo "  FAIL - $n"; fail=$((fail+1)); fi; }
reset() { rm -f "$T/units/"* "$T/ping-calls" "$T/frame-calls"; }
unit()  { echo "$3" > "$T/units/$1.$2"; }     # unit prop value
fmt()   { date -d "@$1" '+%a %Y-%m-%d %H:%M:%S %Z'; }
inwin() { ( source "$S/livestream-window.sh"; in_livestream_window ); }
outwin(){ ! inwin; }
NOW=$(date +%s)

echo "== in_livestream_window"
reset
check "nothing scheduled, nothing running -> out"      outwin
unit ffmpeg-srt-relay.service ActiveState active
check "relay active -> in"                             inwin
unit ffmpeg-srt-relay.service ActiveState activating
check "relay restarting (activating) -> in"            inwin
reset; unit livestream-autostart.service ActiveState activating
check "scheduled-start job waiting for the camera -> in" inwin
reset; unit livestream-autostart.timer ActiveState active
unit livestream-autostart.timer NextElapseUSecRealtime "$(fmt $((NOW + 20*60)))"
check "weekly start in 20 min -> in"                   inwin
unit livestream-autostart.timer NextElapseUSecRealtime "$(fmt $((NOW + 40*60)))"
check "weekly start in 40 min -> out"                  outwin
check "LIVESTREAM_WINDOW_BEFORE_SEC=3600 widens it -> in" env LIVESTREAM_WINDOW_BEFORE_SEC=3600 bash -c "source '$S/livestream-window.sh'; in_livestream_window"
unit livestream-once.timer ActiveState active
unit livestream-once.timer NextElapseUSecRealtime "$(fmt $((NOW + 10*60)))"
check "one-time start in 10 min (weekly in 40) -> in"  inwin
check "next start = the one-time start" test "$( source "$S/livestream-window.sh"; livestream_next_start )" -eq "$(date -d "$(fmt $((NOW + 10*60)))" +%s)"
unit livestream-once.timer ActiveState inactive
check "inactive one-time timer is ignored -> out"      outwin
check "LIVESTREAM_WINDOW=1 forces in"                  env LIVESTREAM_WINDOW=1 bash -c "source '$S/livestream-window.sh'; in_livestream_window"
unit ffmpeg-srt-relay.service ActiveState active
check "LIVESTREAM_WINDOW=0 forces out"                 env LIVESTREAM_WINDOW=0 bash -c "source '$S/livestream-window.sh'; ! in_livestream_window"

echo "== soundbooth-health.sh ATEM / camera pings"
health_net() {  # prints the atem-net/camera-net results
    ( export SOUNDBOOTH_HEALTH_SELFTEST=1 HEALTH_STATE_DIR="$T/hstate"; source "$S/soundbooth-health.sh" >/dev/null 2>&1
      # shellcheck disable=SC2034  # read by the sourced check functions
      RESULTS=(); ATEM_NETWORK_IP=192.0.2.252; CAMERA_NETWORK_IP=192.0.2.202
      check_atem_network; check_camera_network; printf '%s\n' "${RESULTS[@]}" )
}
reset
out="$(health_net)"
check "outside: no pings"                              test ! -s "$T/ping-calls"
check "outside: PASS 'not checked' for the ATEM"       grep -q "^PASS|atem-net|ATEM not checked" <<<"$out"
check "outside: PASS 'not checked' for the camera"     grep -q "^PASS|camera-net|Camera not checked" <<<"$out"
unit ffmpeg-srt-relay.service ActiveState active
out="$(health_net)"
check "live: ATEM pinged"                              grep -q "192.0.2.252" "$T/ping-calls"
check "live: camera pinged"                            grep -q "192.0.2.202" "$T/ping-calls"
check "live: reachable PASS"                           grep -q "^PASS|camera-net|Camera reachable" <<<"$out"
: > "$T/ping-calls"; out="$(health_net)"
check "live again within 60 s: cached, no new ping"    test ! -s "$T/ping-calls"
check "live again: says how old the result is"         grep -q "Camera reachable at 192.0.2.202 (ping, [0-9]*s ago)" <<<"$out"
echo "$(( $(date +%s) - 120 )) 0 192.0.2.202" > "$T/hstate/health-ping-camera-net"
: > "$T/ping-calls"; out="$(health_net)"
check "result older than 60 s: pinged again"           grep -q "192.0.2.202" "$T/ping-calls"
rm -rf "$T/hstate"

echo "== livestream-camera-watch.sh"
watch() {  # seconds
    HOME="$T/home" LIVESTREAM_CAMERA_POLL_SEC=1 LIVESTREAM_CAMERA_GRACE_SEC=3 LIVESTREAM_CAMERA_PROBE_TIMEOUT_SEC=2 \
        CAMERA_NETWORK_IP=192.0.2.1 bash "$S/livestream-camera-watch.sh" > "$T/log" 2>&1 &
    WPID=$!; sleep "$1"; kill "$WPID" 2>/dev/null; wait "$WPID" 2>/dev/null; WPID=""
}
STATEF="$T/home/.local/state/soundbooth/camera-watch.json"
reset; watch 3.5
check "outside: camera not pinged"                     test ! -s "$T/ping-calls"
check "outside: no frame pulled"                       test ! -s "$T/frame-calls"
check "outside: state file kept fresh (idle)"          grep -q '"level": "idle", "message": "not checking' "$STATEF"
reset; unit livestream-autostart.service ActiveState active; watch 3.5
check "before a start (not live yet): camera not pinged" test ! -s "$T/ping-calls"
reset; unit ffmpeg-srt-relay.service ActiveState active; watch 3.5
check "live: camera pinged"                            grep -q "192.0.2.1" "$T/ping-calls"
check "live: frame pulled"                             test -s "$T/frame-calls"

echo; echo "=== $((pass + fail)) checks, ${fail} failed ==="
(( fail == 0 ))
