#!/bin/bash
# Unit tests for individual soundbooth-health.sh check_* functions, using
# fake systemctl/lsusb/ss stubs (PATH-shimmed) instead of live hardware.
#
# Every check in soundbooth-health.sh was previously only ever exercised
# against real system state — a parsing regression (e.g. a systemctl/lsusb
# output format change, or a logic bug in a new check) would only be caught
# by silently mis-reporting on the live booth. This covers a slice of the
# higher-risk / recently-changed checks with controllable inputs instead:
#   - check_usb              (lsusb parsing)
#   - check_services          (EXPECTED_SERVICES active/inactive/missing)
#   - check_no_vlc_service    (multi-branch active/enabled/leftover/absent)
#   - check_camera_management (2026-08-23: "active" service with a silently
#                               dead RTSP pipeline — the exact failure mode
#                               that motivated this check's existence)
#
# How: sources soundbooth-health.sh with SOUNDBOOTH_HEALTH_SELFTEST=1, which
# skips the script's own top-level run-and-exit (see bottom of that file),
# leaving check_*/log_result/RESULTS callable directly in this shell.
#
# Usage: ./health-check-unit-tests.sh
# Exit: 0 = all assertions passed, 1 = one or more failed.

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Test the REPO copy first (catch bugs before install); fall back to the installed one.
HEALTH="${HERE}/../scripts/soundbooth-health.sh"
[[ -f "$HEALTH" ]] || HEALTH="${HOME}/bin/soundbooth-health.sh"
if [[ ! -f "$HEALTH" ]]; then
    echo "FAIL: soundbooth-health.sh not found" >&2
    exit 1
fi

FAKEBIN="$(mktemp -d)"
trap 'rm -rf "$FAKEBIN"' EXIT
export PATH="${FAKEBIN}:${PATH}"

# --- fake systemctl ----------------------------------------------------
# Controlled via env:
#   FAKE_SYSTEMCTL_KNOWN_UNITS   space list — `cat UNIT` succeeds only for these
#   FAKE_SYSTEMCTL_ACTIVE_UNITS  space list — `is-active UNIT` prints active
#   FAKE_SYSTEMCTL_ENABLED_UNITS space list — `is-enabled UNIT` succeeds
#   FAKE_SYSTEMCTL_ACTIVE_ENTER_TS / FAKE_SYSTEMCTL_MAIN_PID — `show -p ...`
cat > "${FAKEBIN}/systemctl" <<'STUB'
#!/bin/bash
sub="" unit="" prop="" want_prop=0 quiet=0
for a in "$@"; do
    case "$a" in
        --user|--value) ;;
        --quiet) quiet=1 ;;
        cat|is-active|is-enabled|show|restart|start|stop|try-restart)
            [[ -z "$sub" ]] && sub="$a" ;;
        -p) want_prop=1 ;;
        *)
            if [[ "$want_prop" == "1" ]]; then prop="$a"; want_prop=0
            elif [[ -z "$unit" && "$a" != -* ]]; then unit="$a"
            fi
            ;;
    esac
done
known=" ${FAKE_SYSTEMCTL_KNOWN_UNITS:-} "
active=" ${FAKE_SYSTEMCTL_ACTIVE_UNITS:-} "
enabled=" ${FAKE_SYSTEMCTL_ENABLED_UNITS:-} "
case "$sub" in
    cat)
        [[ "$known" == *" $unit "* ]] && { echo "# fake $unit"; exit 0; }
        exit 1 ;;
    is-active)
        if [[ "$active" == *" $unit "* ]]; then [[ $quiet == 1 ]] || echo active; exit 0
        else [[ $quiet == 1 ]] || echo inactive; exit 3; fi ;;
    is-enabled)
        if [[ "$enabled" == *" $unit "* ]]; then [[ $quiet == 1 ]] || echo enabled; exit 0
        else [[ $quiet == 1 ]] || echo disabled; exit 1; fi ;;
    show)
        case "$prop" in
            ActiveEnterTimestamp) echo "${FAKE_SYSTEMCTL_ACTIVE_ENTER_TS:-n/a}" ;;
            MainPID) echo "${FAKE_SYSTEMCTL_MAIN_PID:-0}" ;;
            # check_livestream_schedule reads state via `show -p` rather than
            # is-active/is-enabled. Derived from the same lists so cases only need
            # the existing knobs: enabled => "enabled", otherwise known => "static".
            UnitFileState)
                if [[ "$enabled" == *" $unit "* ]]; then echo "enabled"
                elif [[ "$known" == *" $unit "* ]]; then echo "static"
                else echo ""; fi ;;
            ActiveState)
                if [[ "$active" == *" $unit "* ]]; then echo "active"; else echo "inactive"; fi ;;
            NextElapseUSecRealtime) echo "${FAKE_SYSTEMCTL_NEXT_ELAPSE:-}" ;;
            *) echo "" ;;
        esac
        exit 0 ;;
    restart|start|stop|try-restart) exit 0 ;;
    *) exit 1 ;;
esac
STUB
chmod +x "${FAKEBIN}/systemctl"

# --- fake lsusb ----------------------------------------------------------
cat > "${FAKEBIN}/lsusb" <<'STUB'
#!/bin/bash
echo "${FAKE_LSUSB_OUTPUT:-}"
STUB
chmod +x "${FAKEBIN}/lsusb"

# --- fake ss ---------------------------------------------------------------
cat > "${FAKEBIN}/ss" <<'STUB'
#!/bin/bash
if [[ "${FAKE_SS_PORT_BOUND:-0}" == "1" ]]; then
    echo "LISTEN 0      511          *:${FAKE_SS_PORT:-9999}          *:*"
fi
STUB
chmod +x "${FAKEBIN}/ss"

# --- load check_* functions without auto-running ----------------------------
export SOUNDBOOTH_HEALTH_SELFTEST=1
# shellcheck disable=SC1090
source "$HEALTH"

TESTS=0
FAILURES=0

reset_state() {
    PASS=0; WARN=0; FAIL=0
    RESULTS=()
    unset FAKE_SYSTEMCTL_KNOWN_UNITS FAKE_SYSTEMCTL_ACTIVE_UNITS FAKE_SYSTEMCTL_ENABLED_UNITS
    unset FAKE_SYSTEMCTL_ACTIVE_ENTER_TS FAKE_SYSTEMCTL_MAIN_PID
    unset FAKE_SYSTEMCTL_NEXT_ELAPSE
    unset FAKE_LSUSB_OUTPUT FAKE_SS_PORT_BOUND FAKE_SS_PORT
}

# assert_result LEVEL SECTION SUBSTRING — true if a matching RESULTS entry exists
assert_result() {
    local level="$1" section="$2" substr="$3" r
    for r in "${RESULTS[@]}"; do
        [[ "$r" == "${level}|${section}|"*"${substr}"* ]] && return 0
    done
    return 1
}

# refute_result — inverse of assert_result, for "this must NOT be reported" cases.
refute_result() { ! assert_result "$@"; }

no_results() { [[ ${#RESULTS[@]} -eq 0 ]]; }
no_fail()    { [[ "$FAIL" -eq 0 ]]; }

check() {
    local desc="$1"; shift
    TESTS=$((TESTS + 1))
    if "$@"; then
        echo "  ok   - $desc"
    else
        echo "  FAIL - $desc"
        FAILURES=$((FAILURES + 1))
    fi
}

echo "=== check_usb ==="
reset_state
export FAKE_LSUSB_OUTPUT=$'Bus 003 Device 004: ID 194f:0809 PreSonus StudioLive 32SX\nBus 003 Device 005: ID 1edb:beef Blackmagic Design ATEM'
check_usb
check "PreSonus present -> PASS" assert_result PASS usb "PreSonus"
check "ATEM present -> PASS"     assert_result PASS usb "ATEM"

reset_state
export FAKE_LSUSB_OUTPUT=""
check_usb
check "PreSonus absent -> FAIL"  assert_result FAIL usb "PreSonus"
check "ATEM absent -> FAIL"      assert_result FAIL usb "ATEM"

echo "=== check_services (EXPECTED_SERVICES) ==="
reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="${EXPECTED_SERVICES[*]}"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="${EXPECTED_SERVICES[*]}"
check_services
check "all expected active -> no FAIL" no_fail

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="${EXPECTED_SERVICES[*]}"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="ffmpeg-capture.service"   # only one of several active
check_services
check "inactive expected service -> FAIL" assert_result FAIL service "ffmpeg-display.service"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS=""
export FAKE_SYSTEMCTL_ACTIVE_UNITS=""
check_services
check "missing unit file -> FAIL" assert_result FAIL service "unit file not found"

echo "=== check_no_vlc_service ==="
reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS=""
check_no_vlc_service
check "no VLC units -> PASS" assert_result PASS service "No VLC user services"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="vlc.service"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="vlc.service"
check_no_vlc_service
check "vlc.service active -> FAIL steals" assert_result FAIL service "steals"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="vlc.service"
export FAKE_SYSTEMCTL_ENABLED_UNITS="vlc.service"
check_no_vlc_service
check "vlc.service enabled but inactive -> WARN still enabled" assert_result WARN service "still enabled"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="vlc.service"
check_no_vlc_service
check "vlc.service present/inactive/disabled -> WARN leftover" assert_result WARN service "leftover"

echo "=== check_camera_management ==="
reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS=""
check_camera_management
check "unit not installed -> no result logged (optional check)" no_results

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="camera-management.service"
check_camera_management
check "unit installed but inactive -> PASS manual only" assert_result PASS camera-mgmt "manual only"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="camera-management.service"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="camera-management.service"
export FAKE_SS_PORT_BOUND=0
check_camera_management
check "active, :9999 NOT bound -> PASS active"        assert_result PASS camera-mgmt "active"
check "active, :9999 NOT bound -> WARN not listening" assert_result WARN camera-mgmt "not listening"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="camera-management.service"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="camera-management.service"
export FAKE_SS_PORT_BOUND=1
export FAKE_SS_PORT=9999
check_camera_management
check "active, :9999 bound -> PASS bound" assert_result PASS camera-mgmt "bound"

echo "=== check_atem_recording ==="
ATEM_RECORD_STATE=$(mktemp)
rec_state() { printf '{"updated": %s, "atem": "ok", "live": %s, "recording": %s, "disk": %s, "disk_hours_left": %s}\n' "$(date +%s)" "$1" "$2" "$3" "$4" > "$ATEM_RECORD_STATE"; }
reset_state; rec_state true true '"T9"' 413; check_atem_recording
check "live + recording -> PASS" assert_result PASS atem-record "recording to disk"
reset_state; rec_state true false '"T9"' 413; check_atem_recording
check "live + NOT recording -> FAIL" assert_result FAIL atem-record "NOT recording"
reset_state; rec_state false false null null; check_atem_recording
check "no disk -> WARN" assert_result WARN atem-record "no recording disk"
reset_state; rec_state false false '"T9"' 1.5; check_atem_recording
check "disk nearly full -> WARN" assert_result WARN atem-record "nearly full"
rm -f "$ATEM_RECORD_STATE"

echo "=== check_livestream_schedule ==="
TIMER_UNIT="livestream-autostart.timer"

reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS=""
check_livestream_schedule
check "timer not installed -> silent" no_results

# Armed: timer enabled + active, relay present but NOT boot-enabled (static).
reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="${TIMER_UNIT} ffmpeg-srt-relay.service"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="${TIMER_UNIT}"
export FAKE_SYSTEMCTL_ENABLED_UNITS="${TIMER_UNIT}"
export FAKE_SYSTEMCTL_NEXT_ELAPSE="Sun 2026-09-20 09:23:00 CDT"
check_livestream_schedule
check "armed -> PASS"                    assert_result PASS livestream "schedule armed"
check "armed -> next run shown"          assert_result PASS livestream "2026-09-20 09:23:00"
check "armed + relay static -> no FAIL"  no_fail
check "armed + relay static -> no boot-enabled warn" \
    refute_result WARN livestream "boot-enabled"

# Disarmed: timer installed but neither enabled nor active.
reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="${TIMER_UNIT} ffmpeg-srt-relay.service"
export FAKE_SYSTEMCTL_ACTIVE_UNITS=""
export FAKE_SYSTEMCTL_ENABLED_UNITS=""
check_livestream_schedule
check "disarmed -> WARN not armed" assert_result WARN livestream "NOT armed"

# Regression guard: relay boot-enabled again would stream at every boot.
reset_state
export FAKE_SYSTEMCTL_KNOWN_UNITS="${TIMER_UNIT} ffmpeg-srt-relay.service"
export FAKE_SYSTEMCTL_ACTIVE_UNITS="${TIMER_UNIT}"
export FAKE_SYSTEMCTL_ENABLED_UNITS="${TIMER_UNIT} ffmpeg-srt-relay.service"
check_livestream_schedule
check "relay boot-enabled -> WARN" assert_result WARN livestream "boot-enabled"

# ---- session-apps (sway, 2026-11-08): sway config launches the apps; key windows on the right outputs ----
SWAYCONF="${FAKEBIN}/sway-config"
cat > "${FAKEBIN}/swaymsg" <<STUB
#!/bin/bash
cat "${FAKEBIN}/tree.json"
STUB
chmod +x "${FAKEBIN}/swaymsg"
mk_tree() {  # args: "OUTPUT:app:title" ...  (outputs listed = connected)
    python3 - "$@" > "${FAKEBIN}/tree.json" <<'PY'
import json, sys
outs = {}
for spec in sys.argv[1:]:
    o, app, title = spec.split(":", 2)
    outs.setdefault(o, [])
    if app: outs[o].append({"pid": 1, "app_id": None, "window_properties": {"class": app}, "name": title, "nodes": [], "floating_nodes": []})
tree = {"type": "root", "nodes": [{"type": "output", "name": o, "nodes": [{"type": "workspace", "nodes": w, "floating_nodes": []}], "floating_nodes": []} for o, w in outs.items()]}
print(json.dumps(tree))
PY
}
ALL_WINDOWS=("DP-4:ffplay:Soundbooth Program" "DP-2:freeshow:Primary" "DP-3:freeshow:Stage" "DP-1:vivaldi:Soundbooth Control" "DP-1:SoundboothWidgetLivestream:Livestream" "DP-1:SoundboothWidgetCamera:Camera")
printf 'exec ~/bin/%s\n' start-booth-dashboard-view.sh start-freeshow.sh start-booth-browser.sh start-widget-camera.sh start-widget-livestream.sh sway-booth-guard.py > "$SWAYCONF"
echo 'exec ~/bin/wait-for-network.sh /usr/bin/spotify' >> "$SWAYCONF"

reset_state; SWAY_CONFIG="$SWAYCONF"; export SWAYSOCK=/fake.sock
mk_tree "${ALL_WINDOWS[@]}"
check_booth_session_apps
check "sway: all apps launched -> PASS"          assert_result PASS session-apps "launches spotify"
check "sway: program on DP-4 -> PASS"            assert_result PASS session-apps "Program (overflow TVs) on DP-4"
check "sway: widgets on DP-1 -> PASS"            assert_result PASS session-apps "Livestream widget on DP-1"
check "sway: healthy layout -> no WARN"          refute_result WARN session-apps ""

reset_state; mk_tree "DP-1:freeshow:Primary" "DP-2::" "DP-3:freeshow:Stage" "DP-4:ffplay:Soundbooth Program" "DP-1:vivaldi:Soundbooth Control"
check_booth_session_apps
check "sway: Primary on wrong output -> WARN"    assert_result WARN session-apps "FreeShow Primary is on DP-1, expected DP-2"
check "sway: missing widget -> WARN"             assert_result WARN session-apps "Camera widget window not found"

reset_state; mk_tree "DP-1:vivaldi:Soundbooth Control" "DP-1:SoundboothWidgetLivestream:L" "DP-1:SoundboothWidgetCamera:C"
check_booth_session_apps
check "sway: DP-2/3/4 disconnected -> not a WARN" refute_result WARN session-apps "FreeShow Stage"
check "sway: disconnected output reported"        assert_result PASS session-apps "DP-4 not connected"

reset_state; grep -v spotify "$SWAYCONF" > "${SWAYCONF}.2"; SWAY_CONFIG="${SWAYCONF}.2"; mk_tree "${ALL_WINDOWS[@]}"
check_booth_session_apps
check "sway: app not launched by config -> WARN" assert_result WARN session-apps "does not launch spotify"

reset_state; SWAY_CONFIG="$SWAYCONF"; : > "${FAKEBIN}/tree.json"
check_booth_session_apps
check "sway: session unreachable -> WARN, no crash" assert_result WARN session-apps "not reachable"
unset SWAYSOCK

reset_state; FAKE_AUTOSTART="$(mktemp -d)"; mkdir -p "$FAKE_AUTOSTART/autostart"
touch "$FAKE_AUTOSTART/autostart/soundbooth-"{spotify,freeshow,browser}.desktop
SWAYSOCK="" XDG_CURRENT_DESKTOP="ubuntu:GNOME" XDG_CONFIG_HOME="$FAKE_AUTOSTART" HOME="$FAKE_AUTOSTART" check_booth_session_apps
check "GNOME fallback: flagged as fallback"        assert_result WARN session-apps "GNOME FALLBACK"
check "GNOME fallback: autostart present -> PASS"  assert_result PASS session-apps "soundbooth-spotify.desktop installed"
check "GNOME fallback: missing autostart -> WARN"  assert_result WARN session-apps "missing soundbooth-dashboard.desktop"
rm -rf "$FAKE_AUTOSTART"

# --- apply_idle_mode (2026-11-17): board + ATEM both off and no stream = one INFO line, not ~16 alarms ---
idle_results() {
    RESULTS=(); PASS=0; WARN=0; FAIL=0; HW_IDLE=false; IDLE_SKIPPED=0
    log_result FAIL usb "PreSonus StudioLive 32SX not found on USB"
    log_result FAIL program-audio "FFmpeg cmdline has no audio encoder"
    log_result FAIL service "ffmpeg-capture.service: inactive (expected active)"
    log_result WARN display "Connector DP-2 not connected"
    log_result FAIL service "ffmpeg-display.service: unit file not found"
    log_result FAIL service "spotify-volume-guard.service: failed (expected active)"
    log_result PASS audio "Mixer is the default sink"
}
reset_state; idle_results; FAKE_LSUSB_OUTPUT="" apply_idle_mode
check "idle: both devices off -> idle mode"            test "$HW_IDLE" = true
check "idle: one INFO line first"                      assert_result INFO booth "Booth hardware off"
check "idle: hardware-only FAIL hidden"                refute_result FAIL program-audio "no audio encoder"
check "idle: capture inactive hidden"                  refute_result FAIL service "ffmpeg-capture.service: inactive"
check "idle: DP-2 (ATEM input) hidden"                 refute_result WARN display "DP-2"
check "idle: missing unit file still reported"         assert_result FAIL service "unit file not found"
check "idle: unrelated failure still reported"         assert_result FAIL service "spotify-volume-guard"
check "idle: counts recomputed (2 fail, 0 warn)"       test "$FAIL/$WARN" = "2/0"

reset_state; idle_results; FAKE_LSUSB_OUTPUT="Bus 001 Device 002: ID 194f:0809 PreSonus StudioLive 32SX" apply_idle_mode
check "idle: board on, ATEM off -> NOT idle"          test "$HW_IDLE" = false
check "idle: board on -> everything still reported"    test "$FAIL" = 5

reset_state; idle_results; FAKE_LSUSB_OUTPUT="" FAKE_SYSTEMCTL_ACTIVE_UNITS="ffmpeg-srt-relay.service" apply_idle_mode
check "idle: stream live -> NOT idle"                  test "$HW_IDLE" = false

reset_state; idle_results; FAKE_LSUSB_OUTPUT="" SOUNDBOOTH_HEALTH_IDLE_MODE=0 apply_idle_mode
check "idle: SOUNDBOOTH_HEALTH_IDLE_MODE=0 disables"   test "$HW_IDLE" = false

echo
echo "=== ${TESTS} checks, ${FAILURES} failed ==="
[[ "$FAILURES" -eq 0 ]]
