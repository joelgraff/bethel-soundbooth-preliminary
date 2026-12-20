#!/bin/bash
# soundbooth-health.sh — Diagnostics for the church soundbooth PC.
#
# Checks against SYSTEM-STATE.md policies:
#   - Software audio → Mixer / Presonus (default sink preference)
#   - Program: FFmpeg SRT + ffplay on DP-4 / HDMI TV
#   - ATEM capture device + USB
#   - ATEM network control (ping ATEM_NETWORK_IP, default 192.0.2.252)   } before / during a livestream
#   - Camera network (ping CAMERA_NETWORK_IP, default 192.0.2.202)      } only (livestream-window.sh)
#   - Program livestream audio path (ALSA capture + AAC in pipeline + journal xruns)
#   - FOH graph: Mixer monitor → Presonus AUX0/1 (not only app → Mixer)
#   - VLC must not run as a systemd service (manual media player only)
#   - Livestream auto-start schedule armed (livestream-autostart.timer), and the
#     relay NOT boot-enabled (boot autostart removed 2026-09-13)
#   - Key user services
#   - Session apps: sway config launches them; key windows on the right outputs (sway tree)
#
# Usage:
#   soundbooth-health.sh           # human report; exit 0=ok, 1=warn, 2=fail
#   soundbooth-health.sh --quiet   # summary line + exit code only
#   soundbooth-health.sh --json    # machine-readable (one JSON object)
#
# Source of truth: ~/soundbooth-project/SYSTEM-STATE.md
# Livestream verify (browser): https://dashboard.subsplash.com/-d/#/media/live

set -uo pipefail
# `cmd | grep -q` under `set -o pipefail` is racy: grep exits at its first match, cmd gets SIGPIPE,
# and pipefail turns FOUND into not-found (measured 2026-11-08: 293/2000 with `ss | grep -q`).
# pipe_has drains the whole input first, then greps it — same flags/semantics as grep.
pipe_has() { local _in; _in=$(cat); grep "$@" <<< "$_in"; }

export DISPLAY="${DISPLAY:-:0}"

# GNOME Wayland: xrandr/window checks need Mutter's Xwayland cookie (not just DISPLAY=:0).
# Same helper used by start-ffmpeg-display (lib name is legacy "vlc-display"; VLC services removed).
if [[ -f "${HOME}/bin/display-env-lib.sh" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/bin/display-env-lib.sh"
    soundbooth_export_display_env || true
elif [[ -f "${HOME}/soundbooth-project/audio-routing/scripts/display-env-lib.sh" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/soundbooth-project/audio-routing/scripts/display-env-lib.sh"
    soundbooth_export_display_env || true
fi

QUIET=false
JSON=false
for arg in "$@"; do
    case "$arg" in
        --quiet|-q) QUIET=true ;;
        --json) JSON=true ;;
        --help|-h)
            sed -n '2,18p' "$0" | sed 's/^# \?//'
            exit 0
            ;;
    esac
done

# --- config (align with SYSTEM-STATE) ---
# Program target connector (config key still VLC_OUTPUT_CONNECTOR; used by ffplay on DP-4)
PREFERRED_VLC_CONNECTOR="${VLC_OUTPUT_CONNECTOR:-DP-4}"
if [[ -f "${HOME}/.config/soundbooth/vlc-display.conf" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/.config/soundbooth/vlc-display.conf" 2>/dev/null || true
    PREFERRED_VLC_CONNECTOR="${VLC_OUTPUT_CONNECTOR:-$PREFERRED_VLC_CONNECTOR}"
fi
VIDEO_DEV="${VLC_VIDEO_DEV:-/dev/video0}"
# Network devices (override via env or ~/.config/soundbooth/*.conf)
ATEM_NETWORK_IP="${ATEM_NETWORK_IP:-192.0.2.252}"
CAMERA_NETWORK_IP="${CAMERA_NETWORK_IP:-192.0.2.202}"
if [[ -f "${HOME}/.config/soundbooth/atem.conf" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/.config/soundbooth/atem.conf" 2>/dev/null || true
    ATEM_NETWORK_IP="${ATEM_NETWORK_IP:-192.0.2.252}"
fi
if [[ -f "${HOME}/.config/soundbooth/camera.conf" ]]; then
    # shellcheck disable=SC1091
    source "${HOME}/.config/soundbooth/camera.conf" 2>/dev/null || true
    CAMERA_NETWORK_IP="${CAMERA_NETWORK_IP:-192.0.2.202}"
fi
EXPECTED_SERVICES=(
    ffmpeg-capture.service
    ffmpeg-display.service
    ffmpeg-display-guard.service
    ffplay-audio-guard.service
    spotify-volume-guard.service
    ffmpeg-srt-watch.service
    livestream-camera-watch.service
    ensure-audio-routes.service
)
# Optional services: only PASS when active; inactive is silent (not a warn).
# Ardour is off by default — start manually when recording.
# ffmpeg-srt-relay is the Subsplash livestream leg (split from capture 2026-08-23)
# — intentionally stopped between services via stop-live-stream.sh, so its
# absence is not a health problem.
OPTIONAL_SERVICES=(ardour.service qpwgraph.service ffmpeg-srt-relay.service)
# VLC user units must not exist/run — see check_no_vlc_service.

PASS=0
WARN=0
FAIL=0
declare -a RESULTS=()   # "level|section|message"

log_result() {
    local level="$1" section="$2" msg="$3"
    RESULTS+=("${level}|${section}|${msg}")
    case "$level" in
        PASS) PASS=$((PASS + 1)) ;;
        WARN) WARN=$((WARN + 1)) ;;
        FAIL) FAIL=$((FAIL + 1)) ;;
    esac
}

have_cmd() { command -v "$1" >/dev/null 2>&1; }

# --- USB hardware ---
check_usb() {
    local lsusb_out
    lsusb_out=$(lsusb 2>/dev/null || true)

    if echo "$lsusb_out" | pipe_has -qi 'PreSonus.*StudioLive\|StudioLive.*32SX\|194f:0809'; then
        log_result PASS "usb" "PreSonus StudioLive 32SX present"
    else
        log_result FAIL "usb" "PreSonus StudioLive 32SX not found on USB (power on before/with boot)"
    fi

    if echo "$lsusb_out" | pipe_has -qi 'Blackmagic\|1edb:'; then
        log_result PASS "usb" "Blackmagic ATEM present"
    else
        log_result FAIL "usb" "Blackmagic ATEM not found on USB"
    fi
}

# Network checks only before / during a livestream (operator 2026-12-20). The dashboard runs this
# script every ~10 s, so without the window the ATEM and camera were pinged around the clock.
# shellcheck source=livestream-window.sh
source "$(dirname "${BASH_SOURCE[0]}")/livestream-window.sh"

# Ping helper: section label, human name, IP. FAIL if unreachable.
check_host_ping() {
    local section="$1" name="$2" ip="$3"
    if ! in_livestream_window; then
        log_result PASS "$section" "${name} not checked: no livestream now or within 30 min (network checks run only then)"
        return
    fi
    if [[ -z "$ip" ]]; then
        log_result WARN "$section" "${name}: IP empty; skip network check"
        return
    fi
    if ! have_cmd ping; then
        log_result WARN "$section" "ping not available; skip ${name} network check (${ip})"
        return
    fi
    # Network usage limit (2026-12-20): the dashboard runs this script every ~10 s, so a ping result is
    # reused for HEALTH_PING_CACHE_SEC (60) instead of pinging on every run. 2 probes, 1 s timeout each.
    local dir="${HEALTH_STATE_DIR:-$HOME/.local/state/soundbooth}" ts="" rc="" cip="" now age note
    local cache="${dir}/health-ping-${section}"
    now=$(date +%s)
    read -r ts rc cip < "$cache" 2>/dev/null || true
    age=$(( now - ${ts:-0} ))
    if [[ "$cip" == "$ip" && "$rc" =~ ^[01]$ ]] && (( age >= 0 && age < ${HEALTH_PING_CACHE_SEC:-60} )); then
        note="ping, ${age}s ago"
    else
        if ping -c 2 -W 1 "$ip" >/dev/null 2>&1; then rc=0; else rc=1; fi
        mkdir -p "$dir" 2>/dev/null && echo "$now $rc $ip" > "$cache" 2>/dev/null
        note="ping"
    fi
    if (( rc == 0 )); then
        log_result PASS "$section" "${name} reachable at ${ip} (${note})"
    else
        log_result FAIL "$section" "${name} not reachable at ${ip} (${note} failed — check Ethernet/power/IP)"
    fi
}

check_atem_network() {
    check_host_ping "atem-net" "ATEM" "${ATEM_NETWORK_IP}"
}

check_camera_network() {
    check_host_ping "camera-net" "Camera" "${CAMERA_NETWORK_IP}"
}

# Livestream auto-start schedule (added 2026-09-13). ffmpeg-srt-relay.service is
# deliberately NOT boot-enabled, so livestream-autostart.timer is the only
# automatic start path — a disarmed timer means the scheduled stream silently
# never starts, which nothing else would surface until someone noticed no stream.
# Read state via `show -p`, not is-active/is-enabled: those print the state AND
# exit non-zero for inactive/disabled, which would need extra `|| true` handling.
check_livestream_schedule() {
    local section="livestream"
    local timer="livestream-autostart.timer"

    if ! systemctl --user cat "$timer" &>/dev/null; then
        return
    fi

    local enabled active next
    enabled=$(systemctl --user show -p UnitFileState --value "$timer" 2>/dev/null) || true
    active=$(systemctl --user show -p ActiveState --value "$timer" 2>/dev/null) || true

    if [[ "$enabled" == "enabled" && "$active" == "active" ]]; then
        next=$(systemctl --user show -p NextElapseUSecRealtime --value "$timer" 2>/dev/null) || true
        log_result PASS "$section" "auto-start schedule armed${next:+ (next: ${next})}"
    else
        log_result WARN "$section" "auto-start schedule NOT armed (timer ${enabled:-unknown}/${active:-unknown}) — scheduled stream will not start; arm it: ~/bin/livestream-schedule.sh --enable"
    fi

    # Regression guard: the relay used to carry WantedBy=soundbooth.target, which
    # made every boot (including midweek maintenance) push to Subsplash. Expected
    # state is "static" — no [Install] section at all.
    local relay_state
    relay_state=$(systemctl --user show -p UnitFileState --value ffmpeg-srt-relay.service 2>/dev/null) || true
    if [[ "$relay_state" == "enabled" ]]; then
        log_result WARN "$section" "ffmpeg-srt-relay.service is boot-enabled — every boot will start a livestream (expected 'static'); fix: systemctl --user disable ffmpeg-srt-relay.service"
    fi
}

# --- Capture device ---
# ATEM record-to-disk (2026-10-11): atem-record-follow.service starts the ATEM recorder when the
# livestream is live. It writes its last view of the recorder to a JSON state file; read that
# rather than opening another ATEM session from here.
ATEM_RECORD_STATE="${ATEM_RECORD_STATE:-$HOME/.local/state/soundbooth/atem-record.json}"
check_atem_recording() {
    local section="atem-record"
    if [[ ! -f "$ATEM_RECORD_STATE" ]]; then
        log_result WARN "$section" "no recorder state — is atem-record-follow.service running?"
        return
    fi
    local out
    out=$(python3 -I - "$ATEM_RECORD_STATE" <<'PY'
import json, sys, time
s = json.load(open(sys.argv[1]))
age = time.time() - float(s.get("updated") or 0)
print(int(age), s.get("atem", "?"), int(bool(s.get("live"))), int(bool(s.get("recording"))),
      s.get("disk") or "-", s.get("disk_hours_left") if s.get("disk_hours_left") is not None else -1)
PY
) || { log_result WARN "$section" "recorder state unreadable"; return; }
    local age atem live rec disk hours
    read -r age atem live rec disk hours <<<"$out"
    if (( age > 60 )); then
        log_result WARN "$section" "recorder state is ${age}s old — atem-record-follow.service stuck or stopped?"
    elif [[ "$atem" != "ok" ]]; then
        log_result WARN "$section" "ATEM not reachable for record-to-disk control"
    elif [[ "$disk" == "-" ]]; then
        log_result WARN "$section" "no recording disk in the ATEM — services will not be recorded"
    elif (( live == 1 && rec == 0 )); then
        log_result FAIL "$section" "livestream is live but the ATEM is NOT recording to disk"
    elif awk -v h="$hours" 'BEGIN{exit !(h >= 0 && h < 3)}'; then
        log_result WARN "$section" "recording disk ${disk} nearly full (${hours} h left)"
    elif (( rec == 1 )); then
        log_result PASS "$section" "recording to disk ${disk} (${hours} h left)"
    else
        log_result PASS "$section" "recorder ready on ${disk} (${hours} h left); starts with the stream"
    fi
}

# Livestream audio recorder (USB 33/34 -> FLAC, stream-audio-follow.service). State file is written
# every ~5 s by stream-audio-record.sh with file size, arecord overruns and kernel USB errors.
STREAM_AUDIO_STATE="${STREAM_AUDIO_STATE:-$HOME/.local/state/soundbooth/stream-audio.json}"
check_stream_audio() {
    local section="stream-audio"
    local live=0 rec_state
    systemctl --user is-active --quiet ffmpeg-srt-relay.service && live=1
    rec_state=$(systemctl --user is-active stream-audio-record.service 2>/dev/null)
    if ! systemctl --user is-active --quiet stream-audio-follow.service; then
        log_result WARN "$section" "stream-audio-follow.service not running — livestream audio will not record by itself"
    fi
    if [[ "$rec_state" != active && "$rec_state" != activating ]]; then
        if [[ "$rec_state" == failed ]]; then
            log_result FAIL "$section" "stream-audio-record.service failed — PreSonus off/busy? (journalctl --user -u stream-audio-record)"
        elif (( live == 1 )); then
            log_result WARN "$section" "livestream is live but audio-only recording is not running (stopped by hand, or about to start)"
        else
            log_result PASS "$section" "idle; records with the stream"
        fi
        return
    fi
    local out age bytes kbps overruns usb recording err
    out=$(python3 -I - "$STREAM_AUDIO_STATE" <<'PY'
import json, sys, time
s = json.load(open(sys.argv[1]))
print(int(time.time() - float(s.get("updated") or 0)), int(s.get("bytes") or 0),
      int(s.get("kbps") or 0), int(s.get("overruns") or 0), int(s.get("usb_errors") or 0),
      1 if s.get("recording") else 0, (s.get("error") or "").replace("\n", " "))
PY
) || { log_result WARN "$section" "recording but state file unreadable"; return; }
    read -r age bytes kbps overruns usb recording err <<<"$out"
    # Between retries (systemd back-off) the recorder is "activating" with the last failure's reason.
    if (( ! recording )) && [[ -n "$err" ]]; then
        log_result FAIL "$section" "board audio NOT recording: $err"
    elif (( age > 30 )); then
        log_result WARN "$section" "recording but monitor silent for ${age}s"
    elif (( overruns > 0 || usb > 0 )); then
        log_result WARN "$section" "recording with USB trouble: ${overruns} overruns, ${usb} kernel USB errors since start (gaps possible)"
    elif (( kbps == 0 )) && (( bytes > 0 )); then
        log_result WARN "$section" "recording but the file is not growing"
    else
        log_result PASS "$section" "recording $((bytes / 1048576)) MB, ${kbps} kB/s, no overruns or USB errors"
    fi
}

check_video() {
    if [[ -e "$VIDEO_DEV" ]]; then
        log_result PASS "video" "Capture device $VIDEO_DEV exists"
    else
        log_result FAIL "video" "Capture device $VIDEO_DEV missing (wait after ATEM USB cycle, then restart ffmpeg-capture + ffmpeg-display)"
    fi
}

# --- Displays / program target (DP-4 ffplay) ---
check_displays() {
    if ! have_cmd xrandr; then
        log_result WARN "display" "xrandr not available; skip display checks"
        return
    fi

    local mon_list conn_line
    # Re-export in case auth appeared after script start (late graphical session)
    if declare -F soundbooth_export_display_env >/dev/null 2>&1; then
        soundbooth_export_display_env || true
    fi

    local mon_list conn_line
    mon_list=$(xrandr --listmonitors 2>/dev/null || true)
    if [[ -z "$mon_list" ]]; then
        log_result FAIL "display" "No monitors from xrandr (DISPLAY=${DISPLAY:-unset} XAUTHORITY=${XAUTHORITY:-unset})"
        return
    fi

    local count
    count=$(echo "$mon_list" | awk '/^Monitors:/{print $2; exit}')
    log_result PASS "display" "Monitors reported: ${count:-unknown}"

    # Connected connectors from xrandr full output
    local connected
    connected=$(xrandr 2>/dev/null | awk '/ connected/{print $1}' | tr '\n' ' ')
    if echo " $connected " | pipe_has -q " ${PREFERRED_VLC_CONNECTOR} "; then
        log_result PASS "display" "Program target connector ${PREFERRED_VLC_CONNECTOR} connected"
    else
        log_result FAIL "display" "Program target connector ${PREFERRED_VLC_CONNECTOR} not connected (have: ${connected})"
    fi

    for c in DP-1 DP-2 DP-3; do
        if echo " $connected " | pipe_has -q " ${c} "; then
            log_result PASS "display" "Connector ${c} connected"
        else
            log_result WARN "display" "Connector ${c} not connected (FreeShow/booth map may be incomplete)"
        fi
    done

    # Resolve geometry for program connector (DP-4 / ffplay) via shared display lib
    local mon_idx="" mon_geom=""
    if declare -F soundbooth_resolve_vlc_monitor >/dev/null 2>&1; then
        local mon
        mon=$(soundbooth_resolve_vlc_monitor 2>/dev/null || true)
        if [[ -n "$mon" ]]; then
            mon_idx=$(echo "$mon" | awk '{print $1}')
            mon_geom=$(echo "$mon" | awk '{print $3"x"$4"+"$5"+"$6}')
            log_result PASS "display" "Program resolve: connector=${PREFERRED_VLC_CONNECTOR} qt-screen=${mon_idx} geom=${mon_geom}"
        else
            log_result WARN "display" "Could not resolve program monitor via display-env-lib"
        fi
    fi

    # Program display: ffmpeg encode + ffplay on preferred connector
    local has_ffmpeg=0 has_ffplay=0
    pgrep -x ffmpeg &>/dev/null && has_ffmpeg=1
    pgrep -x ffplay &>/dev/null && has_ffplay=1

    if [[ $has_ffmpeg -eq 0 ]]; then
        if systemctl --user is-active --quiet ffmpeg-capture.service 2>/dev/null; then
            log_result WARN "program-display" "ffmpeg-capture active but no ffmpeg process yet"
        else
            log_result WARN "program-display" "No FFmpeg process (ffmpeg-capture may be stopped)"
        fi
        return
    fi
    log_result PASS "program-display" "FFmpeg encode process present"

    if [[ $has_ffplay -eq 1 ]]; then
        log_result PASS "program-display" "ffplay display process present (target ${PREFERRED_VLC_CONNECTOR})"
        # Confirm launch args include preferred geometry when possible
        local fp_args
        fp_args=$(ps -eo args= 2>/dev/null | grep -E '[/]ffplay ' | head -1 || true)
        if echo "$fp_args" | pipe_has -qE -- '-left[[:space:]]+0|-left 0' \
            && echo "$fp_args" | pipe_has -qE -- '-top[[:space:]]+1080|-top 1080'; then
            log_result PASS "program-display" "ffplay geometry left=0 top=1080 (DP-4 map)"
        elif [[ -n "$fp_args" ]]; then
            log_result PASS "program-display" "ffplay running (check geometry if TV blank)"
        fi
    else
        if systemctl --user is-active --quiet ffmpeg-display.service 2>/dev/null; then
            log_result WARN "program-display" "ffmpeg-display active but no ffplay process"
        else
            log_result WARN "program-display" "ffplay not running (enable ffmpeg-display.service)"
        fi
    fi
}

# --- User services ---
check_services() {
    local unit state
    for unit in "${EXPECTED_SERVICES[@]}"; do
        if ! systemctl --user cat "$unit" &>/dev/null; then
            log_result FAIL "service" "${unit}: unit file not found"
            continue
        fi
        state=$(systemctl --user is-active "$unit" 2>/dev/null) || true
        state=${state:-unknown}
        if [[ "$state" == "active" ]]; then
            log_result PASS "service" "${unit}: active"
        else
            log_result FAIL "service" "${unit}: ${state} (expected active)"
        fi
    done
    for unit in "${OPTIONAL_SERVICES[@]}"; do
        if ! systemctl --user cat "$unit" &>/dev/null; then
            continue
        fi
        state=$(systemctl --user is-active "$unit" 2>/dev/null) || true
        state=${state:-unknown}
        if [[ "$state" == "active" ]]; then
            log_result PASS "service" "${unit}: active (optional)"
        fi
        # inactive optional units: silent (Ardour off by default is OK)
    done
}

# VLC must never own ATEM capture via systemd. Manual GUI use as a media player is fine.
check_no_vlc_service() {
    local unit
    for unit in vlc.service vlc-display-guard.service; do
        if systemctl --user cat "$unit" &>/dev/null; then
            if systemctl --user is-active --quiet "$unit" 2>/dev/null; then
                log_result FAIL "service" "${unit}: active — steals /dev/video0 from FFmpeg; stop and remove unit"
            elif systemctl --user is-enabled --quiet "$unit" 2>/dev/null; then
                log_result WARN "service" "${unit}: still enabled — disable/remove (program path is FFmpeg)"
            else
                log_result WARN "service" "${unit}: unit file present but inactive — remove leftover from ~/.config/systemd/user/"
            fi
        fi
    done
    if ! systemctl --user cat vlc.service &>/dev/null \
        && ! systemctl --user cat vlc-display-guard.service &>/dev/null; then
        log_result PASS "service" "No VLC user services (manual media player only)"
    fi
}

# FOH path: virtual Mixer must feed Presonus USB returns (today's silent-house failure mode).
check_foh_links() {
    # Preferred FOH path: presonus-foh-bridge (parec Mixer.monitor → ALSA plug →
    # USB 1–2). PipeWire multichannel sinks stick at 0% volume on this board.
    if systemctl --user is-active --quiet presonus-foh-bridge.service 2>/dev/null \
        || { pgrep -x parec >/dev/null 2>&1 && pgrep -x aplay >/dev/null 2>&1; }; then
        if grep -q 'pcm.presonus_foh' "${HOME}/.asoundrc" 2>/dev/null; then
            log_result PASS "foh-graph" "FOH bridge active (Mixer.monitor → ALSA presonus_foh → USB 1–2)"
        else
            log_result WARN "foh-graph" "FOH bridge process up but ~/.asoundrc missing pcm.presonus_foh"
        fi
        return
    fi

    # Fallback: PipeWire Mixer→Presonus links (often silent on 64ch HARDWARE volume)
    if ! have_cmd pw-link; then
        log_result FAIL "foh-graph" "FOH bridge not running and pw-link missing"
        return
    fi
    local links pres
    links=$(pw-link -l 2>/dev/null || true)
    pres=$(pactl list short sinks 2>/dev/null | awk '/PreSonus|StudioLive/ && /output/ {print $2; exit}')
    if [[ -z "${pres:-}" ]]; then
        log_result FAIL "foh-graph" "FOH bridge inactive and no PreSonus PW sink — start presonus-foh-bridge"
        return
    fi

    local fl_ok=0 fr_ok=0
    if echo "$links" | awk '
        /Mixer:monitor_FL/ { getline; if ($0 ~ /playback_AUX0|playback_1|playback_FL/) ok=1 }
        /playback_AUX0|:playback_1|playback_FL/ { getline; if ($0 ~ /Mixer:monitor_FL/) ok=1 }
        END { exit !ok }
    '; then
        fl_ok=1
    fi
    if echo "$links" | awk '
        /Mixer:monitor_FR/ { getline; if ($0 ~ /playback_AUX1|playback_2|playback_FR/) ok=1 }
        /playback_AUX1|:playback_2|playback_FR/ { getline; if ($0 ~ /Mixer:monitor_FR/) ok=1 }
        END { exit !ok }
    '; then
        fr_ok=1
    fi

    if [[ "$fl_ok" -eq 1 && "$fr_ok" -eq 1 ]]; then
        log_result WARN "foh-graph" "Mixer → PreSonus PW links only (prefer presonus-foh-bridge; PW volume often 0%)"
    else
        log_result FAIL "foh-graph" "FOH path down — systemctl --user start presonus-foh-bridge"
    fi
}

# Line-out into board ch 21 (balanced input): must be the mono sum on the LEFT wire only, or the
# board hears L-R and speech/vocals cancel (PipeWire 1.6.2 regression, found 2026-11-22).
# Read-only here; lineout-fallback's own guard repairs it.
check_lineout_wiring() {
    local topo="${HOME}/bin/lineout-topology.sh" out rc
    [[ -x "$topo" ]] || topo="$(dirname "$(readlink -f "$0")")/lineout-topology.sh"
    if [[ ! -f "$topo" ]]; then
        log_result WARN "lineout" "lineout-topology.sh not installed (cannot verify board ch 21 feed)"
        return
    fi
    out=$(bash "$topo" 2>&1); rc=$?
    case $rc in
        0) log_result PASS "lineout" "PC line-out to board ch 21: mono sum, left wire only" ;;
        1) log_result FAIL "lineout" "PC line-out MISWIRED - board ch 21 loses speech/vocals: ${out#WRONG: }" ;;
        *) log_result WARN "lineout" "PC line-out not running (${out#UNKNOWN: }) - systemctl --user start lineout-fallback" ;;
    esac
}

# Camera watcher must be making progress, not just "active": 2026-11-24..29 it sat inside a hung RTSP
# probe for 5 days (service active, no camera watching). It rewrites its state file every poll (~15-25 s).
check_camera_watch() {
    local f="${CAMERA_WATCH_STATE:-$HOME/.local/state/soundbooth/camera-watch.json}" out
    if ! systemctl --user is-active --quiet livestream-camera-watch.service 2>/dev/null; then
        return   # check_services already reports the unit
    fi
    out=$(python3 -I - "$f" <<'PY' 2>/dev/null
import json, sys, time
d = json.load(open(sys.argv[1]))
print(int(time.time() - float(d.get("ts") or 0)), d.get("level", "?"), (d.get("message") or "").replace("\n", " "))
PY
) || { log_result WARN "camera-watch" "camera watcher has not reported yet (no state file)"; return; }
    local age level msg; read -r age level msg <<<"$out"
    if (( age > 120 )); then
        log_result FAIL "camera-watch" "camera watcher STUCK: no report for ${age}s - systemctl --user restart livestream-camera-watch"
    elif [[ "$level" == fail ]]; then
        log_result FAIL "camera-watch" "camera lost while live: $msg"
    else
        log_result PASS "camera-watch" "camera watcher reporting (${age}s ago)"
    fi
}

# --- PipeWire / Pulse sinks ---
check_audio() {
    if ! have_cmd pactl; then
        log_result FAIL "audio" "pactl not available"
        return
    fi

    local sinks
    sinks=$(pactl list short sinks 2>/dev/null || true)
    if [[ -z "$sinks" ]]; then
        log_result FAIL "audio" "No Pulse/PipeWire sinks"
        return
    fi

    if echo "$sinks" | pipe_has -qi 'Mixer'; then
        log_result PASS "audio" "Virtual sink 'Mixer' present"
    else
        log_result FAIL "audio" "Virtual sink 'Mixer' missing (virtual-audio / null sinks?)"
    fi

    # PreSonus may be owned by ALSA bridge (not a PipeWire sink) — either is OK
    if echo "$sinks" | pipe_has -qi 'PreSonus\|StudioLive\|presonus'; then
        log_result PASS "audio" "PreSonus PipeWire sink present"
    elif lsusb 2>/dev/null | pipe_has -qi 'PreSonus\|StudioLive\|194f:0809'; then
        if systemctl --user is-active --quiet presonus-foh-bridge.service 2>/dev/null; then
            log_result PASS "audio" "PreSonus USB present (FOH via ALSA bridge, not PW sink)"
        else
            log_result WARN "audio" "PreSonus USB present but no PW sink / FOH bridge inactive"
        fi
    else
        log_result FAIL "audio" "PreSonus not found (USB/power?)"
    fi

    # LocalLive = VLC program → HDMI bus; System virtual sink was removed (unused)
    if echo "$sinks" | pipe_has -qi 'LocalLive'; then
        log_result PASS "audio" "Virtual sink 'LocalLive' present (program/TV path)"
    else
        log_result WARN "audio" "Virtual sink 'LocalLive' not found (optional program bus)"
    fi
    if echo "$sinks" | pipe_has -qiE '(^| )System($| )|node.name = "System"'; then
        # leftover null-sink from older configs — not used
        log_result WARN "audio" "Legacy virtual sink 'System' still present (safe to remove; unused)"
    fi

    local def_sink
    def_sink=$(pactl get-default-sink 2>/dev/null || pactl info 2>/dev/null | awk -F': ' '/Default Sink/{print $2}')
    if [[ -z "$def_sink" ]]; then
        log_result WARN "audio" "Could not read default sink"
    elif echo "$def_sink" | pipe_has -qiE 'Mixer|PreSonus|StudioLive'; then
        log_result PASS "audio" "Default sink is board path: ${def_sink}"
    else
        log_result WARN "audio" "Default sink is NOT Mixer/Presonus: ${def_sink} (streams with no explicit sink land on the default sink and may go to speakers)"
    fi

    # Active non-VLC sink inputs: warn if not on Mixer/Presonus
    local bad_routes=0 total_sw=0
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        local sid app sink
        sid=$(echo "$line" | cut -f1)
        sink=$(echo "$line" | cut -f2)
        app=$(echo "$line" | cut -f3-)
        app_l=$(echo "$app" | tr '[:upper:]' '[:lower:]')
        # Program TV (ffplay/ffmpeg/vlc) and session noise must not be forced to Mixer
        if echo "$app_l" | pipe_has -qiE 'vlc|ffplay|ffmpeg|mutter|speech-dispatcher|chrome_input'; then
            continue
        fi
        # skip empty / internal
        [[ -z "$app" ]] && continue
        total_sw=$((total_sw + 1))
        # sink id → name (4294967295 = unset / graph-managed in PipeWire)
        local sink_name
        if [[ "$sink" == "4294967295" ]]; then
            sink_name="(unset/graph)"
            # Best-effort: look for app in pw-link toward Mixer
            if have_cmd pw-link && pw-link -l 2>/dev/null | grep -i "${app}" | pipe_has -qi 'Mixer\|Presonus\|StudioLive'; then
                log_result PASS "audio-route" "Stream '${app}' appears linked toward Mixer/Presonus (pw-link)"
            else
                log_result WARN "audio-route" "Stream '${app}' has no Pulse sink (id unset); check qpwgraph / ensure-audio-routes.sh"
                bad_routes=$((bad_routes + 1))
            fi
            continue
        fi
        sink_name=$(echo "$sinks" | awk -v id="$sink" '$1==id {print $2; exit}')
        if echo "${sink_name}" | pipe_has -qiE 'Mixer|PreSonus|StudioLive'; then
            log_result PASS "audio-route" "Stream '${app}' → ${sink_name}"
        else
            bad_routes=$((bad_routes + 1))
            log_result WARN "audio-route" "Stream '${app}' on ${sink_name:-sink#$sink} (want Mixer/Presonus); try ensure-audio-routes.sh"
        fi
    done < <(
        # tab-separated: input_id sink_id app_name (portable awk, no gawk arrays)
        pactl list sink-inputs 2>/dev/null | awk '
            BEGIN { id=""; sink=""; app="" }
            /^Sink Input #/ {
                if (id != "" && app != "") print id "\t" sink "\t" app
                id=$3; gsub("#","",id); sink=""; app=""
            }
            /application\.name/ {
                # extract "value" after =
                n = index($0, "\"")
                if (n > 0) {
                    s = substr($0, n + 1)
                    m = index(s, "\"")
                    if (m > 0) app = substr(s, 1, m - 1)
                }
            }
            /^[[:space:]]*Sink:[[:space:]]/ { sink=$2 }
            END {
                if (id != "" && app != "") print id "\t" sink "\t" app
            }
        '
    )

    if [[ "$total_sw" -eq 0 ]]; then
        log_result PASS "audio-route" "No software playback streams active (nothing to route-check)"
    fi
}

# --- FFmpeg encode / program pipeline health ---
check_vlc_journal() {
    local ff_pid ff_cpu
    if systemctl --user is-active --quiet ffmpeg-capture.service 2>/dev/null; then
        ff_pid=$(systemctl --user show ffmpeg-capture.service -p MainPID --value 2>/dev/null || true)
        if [[ -n "$ff_pid" && "$ff_pid" != "0" ]]; then
            ff_cpu=$(ps -p "$ff_pid" -o pcpu= 2>/dev/null | tr -d ' ' || echo 0)
            ff_cpu=${ff_cpu%%.*}
            ff_cpu=${ff_cpu:-0}
            if [[ "$ff_cpu" -ge 700 ]]; then
                log_result WARN "ffmpeg-capture" "FFmpeg CPU ~${ff_cpu}% (pid ${ff_pid}) — encode heavy"
            else
                log_result PASS "ffmpeg-capture" "ffmpeg-capture active (pid ${ff_pid}, CPU ~${ff_cpu}%)"
            fi
            if pgrep -x ffmpeg &>/dev/null; then
                log_result PASS "ffmpeg-capture" "FFmpeg process present (local UDP; livestream relay is a separate process)"
            else
                log_result WARN "ffmpeg-capture" "Unit active but no ffmpeg process"
            fi
        fi
        if have_cmd ss && ss -uln 2>/dev/null | pipe_has -qE '127\.0\.0\.1:5000|:5000'; then
            log_result PASS "stream" "Local MPEG-TS UDP on :5000 (ffplay feed)"
        else
            # Producer may not show as listen; still OK if ffmpeg + ffplay running
            if pgrep -x ffplay &>/dev/null; then
                log_result PASS "stream" "ffplay consuming program feed"
            else
                log_result WARN "stream" "No UDP :5000 / ffplay feed observed"
            fi
        fi
    elif systemctl --user is-enabled --quiet ffmpeg-capture.service 2>/dev/null; then
        log_result WARN "ffmpeg-capture" "ffmpeg-capture.service enabled but not active"
    fi
}

# --- Program livestream audio (catches intermittent ATEM/ALSA dropouts) ---
# Historical failure (2026-07): ALSA buffer xrun → underrun → "cannot recover" → broken pipe
# on plughw:Extreme,0 while video continued → Subsplash/TV intermittent or silent audio.
# stdin: `journalctl -o short-unix -a` of the capture unit. Prints "<xruns> <xruns in last window> <start-up xruns>".
# Start-up = the first GRACE seconds after ffmpeg's first "Input #0" / "frame=" entry; those are not counted
# in the first two numbers.   usage: xrun_counts GRACE_SEC WINDOW_SEC NOW_EPOCH
xrun_counts() {
    awk -v g="$1" -v rw="$2" -v now="$3" '
        { line = tolower($0) }
        t0 == "" && line ~ /input #0|frame=/ { t0 = $1 + 0 }
        { n = gsub(/alsa buffer xrun|alsa read error/, "&", line)
          if (n) { if (t0 != "" && $1 - t0 >= 0 && $1 - t0 < g) s += n
                   else { x += n; if (now - $1 < rw) r += n } } }
        END { print x + 0, r + 0, s + 0 }'
}

check_ffmpeg_program_audio() {
    local section="program-audio"
    local ff_cmd ff_pid since_arg xrun_n underrun_n broken_n demux_n total_bad

    if ! systemctl --user is-active --quiet ffmpeg-capture.service 2>/dev/null; then
        return
    fi

    ff_pid=$(systemctl --user show ffmpeg-capture.service -p MainPID --value 2>/dev/null || true)
    ff_cmd=$(ps -p "${ff_pid:-0}" -o args= 2>/dev/null || pgrep -af '[f]fmpeg' | head -1 || true)

    # 1) Pipeline shape: must open ATEM audio + encode AAC
    if echo "$ff_cmd" | pipe_has -qiE 'plughw:Extreme|hw:Extreme|-f alsa|-f pulse'; then
        log_result PASS "$section" "FFmpeg has ATEM audio input (ALSA/Pulse) in cmdline"
    else
        log_result FAIL "$section" "FFmpeg cmdline missing ATEM audio input (video-only risk)"
    fi
    if echo "$ff_cmd" | pipe_has -qiE 'aac|-c:a'; then
        log_result PASS "$section" "FFmpeg encodes audio (aac / -c:a present)"
    else
        log_result FAIL "$section" "FFmpeg cmdline has no audio encoder — stream will be silent"
    fi
    if echo "$ff_cmd" | pipe_has -qiE 'aresample|async'; then
        log_result PASS "$section" "Audio clock drift compensation present (aresample/async)"
    else
        log_result WARN "$section" "No aresample/async in FFmpeg filter — USB clock drift may cause intermittent audio"
    fi

    # 2) ATEM USB audio hardware visible
    if have_cmd arecord && arecord -l 2>/dev/null | pipe_has -qiE 'Extreme|ATEM|Blackmagic'; then
        log_result PASS "$section" "ATEM USB audio card present (arecord -l)"
    else
        log_result FAIL "$section" "ATEM USB audio card not listed — intermittent/no program audio likely"
    fi

    # 3) Journal: ALSA xrun / underrun / broken pipe since this unit start (or 2h)
    since_arg="2 hours ago"
    local active_ts
    active_ts=$(systemctl --user show ffmpeg-capture.service -p ActiveEnterTimestamp --value 2>/dev/null || true)
    if [[ -n "$active_ts" && "$active_ts" != "n/a" ]]; then
        since_arg="$active_ts"
    fi
    # -a is REQUIRED: ffmpeg writes the xrun warning on the same line as its \r progress
    # output, so journald stores it as "[blob data]" and a plain grep sees nothing.
    # (2026-11-08: without -a this counted 1 xrun; with -a, 1366 — check PASSed while
    # the stream and back TV clicked every ~5 s.)
    local jlog jlog_ts recent_n startup_n=0
    local recent_min="${HEALTH_XRUN_RECENT_MIN:-5}"
    local grace="${HEALTH_XRUN_STARTUP_GRACE_SEC:-30}"
    jlog=$(journalctl --user -u ffmpeg-capture.service --since "$since_arg" --no-pager -a 2>/dev/null | tr '\r' '\n' || true)
    # xruns counted per journal entry with its time, so the first seconds after ffmpeg starts can be left out:
    # the ATEM's USB audio settles then and one xrun there is normal (2026-11-19: 1 xrun 3 s after the ATEM came
    # on, none in the next hour, yet a standing WARN). ffmpeg's start = its first "Input #0" / "frame=" entry in
    # this unit run; the service itself can start long before (it waits for /dev/video0 while the ATEM is off).
    # Count ALSA-specific failures only (do not treat SRT 401 "Input/output error" as audio path death).
    jlog_ts=$(journalctl --user -u ffmpeg-capture.service --since "$since_arg" --no-pager -a -o short-unix 2>/dev/null || true)
    read -r xrun_n recent_n startup_n < <(xrun_counts "$grace" "$((recent_min * 60))" "$(date +%s)" <<< "$jlog_ts")
    underrun_n=$(echo "$jlog" | grep -aciE 'cannot recover from underrun|snd_pcm_prepare failed' || true)
    broken_n=$(echo "$jlog" | grep -aciE 'ALSA.*Broken pipe|Broken pipe' || true)
    demux_n=$(echo "$jlog" | grep -aiE 'in#1/alsa|\[alsa @' | grep -aciE 'Error during demuxing|Input/output error|Broken pipe' || true)
    xrun_n=${xrun_n:-0}
    recent_n=${recent_n:-0}
    underrun_n=${underrun_n:-0}
    broken_n=${broken_n:-0}
    demux_n=${demux_n:-0}
    total_bad=$((xrun_n + underrun_n + demux_n + broken_n))

    if [[ "$total_bad" -eq 0 && "$startup_n" -gt 0 ]]; then
        log_result PASS "$section" "No ALSA errors since capture start-up (${startup_n} xrun in its first ${grace} s, normal settling)"
    elif [[ "$total_bad" -eq 0 ]]; then
        log_result PASS "$section" "No ALSA xrun/underrun demux errors in journal since process start"
    elif [[ "$underrun_n" -gt 0 || "$demux_n" -gt 0 || "$broken_n" -gt 0 ]]; then
        log_result FAIL "$section" "Program audio path failed in journal (xrun=${xrun_n} underrun=${underrun_n} alsa-broken=${broken_n} demux=${demux_n}) — restart: systemctl --user restart ffmpeg-capture"
    elif [[ "$recent_n" -ge 3 ]]; then
        # Ongoing: audible clicks on livestream + back TV right now.
        log_result FAIL "$section" "ATEM audio xrunning NOW (${recent_n} in last ${recent_min} min, ${xrun_n} since start) — stream + back TV clicking; fix: systemctl --user restart ffmpeg-capture (~5 s blip, relay reattaches)"
    elif [[ "$xrun_n" -ge 3 ]]; then
        log_result WARN "$section" "Repeated ALSA buffer xruns (${xrun_n}) since start, ${recent_n} in last ${recent_min} min — audio may go intermittent"
    elif [[ "$xrun_n" -gt 0 ]]; then
        log_result WARN "$section" "ALSA buffer xrun seen (${xrun_n}) — watch for intermittent program audio"
    fi

    # 3b) Live ALSA state: is ffmpeg actually draining the ATEM capture buffer?
    # Wedge signature (2026-11-08): appl_ptr frozen while hw_ptr advances → buffer
    # fills → state XRUN for seconds → recover → repeat. Independent of the journal.
    local pcm_status="/proc/asound/Extreme/pcm0c/sub0/status"
    if [[ -r "$pcm_status" ]]; then
        local s1 s2 st1 st2 hw1 hw2 ap1 ap2
        s1=$(cat "$pcm_status" 2>/dev/null); sleep 1; s2=$(cat "$pcm_status" 2>/dev/null)
        st1=$(awk '/^state:/{print $2}' <<<"$s1"); st2=$(awk '/^state:/{print $2}' <<<"$s2")
        hw1=$(awk '/hw_ptr/{print $3}' <<<"$s1");  hw2=$(awk '/hw_ptr/{print $3}' <<<"$s2")
        ap1=$(awk '/appl_ptr/{print $3}' <<<"$s1"); ap2=$(awk '/appl_ptr/{print $3}' <<<"$s2")
        if [[ -z "$st2" || "$st2" == "closed" ]]; then
            log_result FAIL "$section" "ATEM ALSA capture is closed — ffmpeg is not reading program audio"
        elif [[ "$st1" == "XRUN" || "$st2" == "XRUN" ]]; then
            log_result FAIL "$section" "ATEM ALSA capture in XRUN state (ffmpeg not draining buffer) — restart: systemctl --user restart ffmpeg-capture"
        elif [[ "$st2" == "RUNNING" && -n "$hw1" && -n "$ap1" ]] && (( hw2 > hw1 && ap2 == ap1 )); then
            log_result FAIL "$section" "ATEM ALSA capture stalled: hw advancing but ffmpeg read 0 frames in 1 s — restart: systemctl --user restart ffmpeg-capture"
        elif [[ "$st2" == "RUNNING" ]]; then
            log_result PASS "$section" "ATEM ALSA capture RUNNING and being drained (read $(( ap2 - ap1 )) frames/s, lag $(( hw2 - ap2 )) frames)"
        else
            log_result WARN "$section" "ATEM ALSA capture state '${st2}' (expected RUNNING)"
        fi
    fi

    # 4) Sample local MPEG-TS for audio packets (only if nothing holds exclusive UDP bind,
    #    or use a short decode that shares — skip exclusive probe if ffplay owns the port)
    local udp_busy=0
    if have_cmd ss && ss -ulnp 2>/dev/null | pipe_has -qE ':5000'; then
        if pgrep -x ffplay &>/dev/null; then
            udp_busy=1
        fi
    fi
    if [[ $udp_busy -eq 1 ]]; then
        log_result PASS "$section" "Local feed in use by ffplay (skip exclusive UDP audio sample)"
    elif have_cmd ffmpeg && systemctl --user is-active --quiet ffmpeg-capture.service; then
        local sample_out audio_kb
        sample_out=$(timeout 5 ffmpeg -hide_banner -loglevel error \
            -i "udp://@127.0.0.1:5000?fifo_size=1000000&overrun_nonfatal=1&timeout=3000000" \
            -t 2 -vn -f null - 2>&1 || true)
        # If we got size= with audio, good; if only errors, warn
        if echo "$sample_out" | pipe_has -qiE 'error|Invalid|bind failed'; then
            log_result WARN "$section" "Could not sample local UDP for audio (bind/stream busy or down)"
        else
            log_result PASS "$section" "Local UDP feed accepts short audio-only sample (or idle)"
        fi
    fi

    # 5) TV path: ffplay audio must not be on Mixer (FOH)
    if pgrep -x ffplay &>/dev/null && have_cmd pactl; then
        local mixer_id ff_on_mixer=0 ff_on_hdmi=0 ff_found=0 sink_id sink_name
        mixer_id=$(pactl list short sinks 2>/dev/null | awk '$2=="Mixer"{print $1; exit}')
        while read -r line; do
            # format: id sink client ...
            local iid isink
            iid=$(echo "$line" | awk '{print $1}')
            isink=$(echo "$line" | awk '{print $2}')
            local bin
            bin=$(pactl list sink-inputs 2>/dev/null | awk -v want="$iid" '
                $1=="Sink" && $2=="Input" { cur=$3; gsub("#","",cur) }
                cur==want && /application.process.binary/ {
                    line=$0; sub(/[^"]*"/, "", line); sub(/".*/, "", line); print line; exit
                }
            ')
            [[ "$bin" == "ffplay" ]] || continue
            ff_found=1
            sink_name=$(pactl list short sinks 2>/dev/null | awk -v s="$isink" '$1==s{print $2; exit}')
            if [[ "$isink" == "$mixer_id" || "$sink_name" == "Mixer" ]]; then
                ff_on_mixer=1
            fi
            if echo "$sink_name" | pipe_has -qiE 'hdmi-stereo|pro-output-7|LocalLive'; then
                ff_on_hdmi=1
            fi
        done < <(pactl list short sink-inputs 2>/dev/null || true)
        if [[ $ff_found -eq 0 ]]; then
            log_result WARN "$section" "ffplay running but no Pulse sink-input (audio may be silent or non-Pulse)"
        elif [[ $ff_on_mixer -eq 1 ]]; then
            log_result FAIL "$section" "ffplay audio is on Mixer (FOH) — should be HDMI TV; run ensure-audio-routes / restart ffmpeg-display"
        elif [[ $ff_on_hdmi -eq 1 ]]; then
            log_result PASS "$section" "ffplay audio routed to HDMI/LocalLive (not Mixer)"
        else
            log_result WARN "$section" "ffplay audio on unexpected sink (not Mixer, not recognized HDMI)"
        fi
    fi
}

# --- Upgrade-regression guard: nothing may activate graphical-session.target ---
check_graphical_session_activation() {
    local section="session-guard"
    local hits
    # sway-session.target is allowed: it is the Sway session's own target (the role gnome-session's
    # units play) and is only started by the Sway config after login - never by soundbooth.target
    # at boot, which is what broke GNOME 50 login.
    hits=$(grep -rEl '^(Wants|Requires|BindsTo|Upholds)=.*graphical-session\.target' \
        "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user" 2>/dev/null \
        | grep -v '/sway-session\.target$' || true)
    if [[ -n "$hits" ]]; then
        log_result FAIL "$section" "user unit(s) activate graphical-session.target (breaks GNOME 50 login): $(echo "$hits" | xargs -n1 basename | tr '\n' ' ')— use PartOf="
    else
        log_result PASS "$section" "no user unit activates graphical-session.target"
    fi
}

# --- Session apps (sway) — launched by ~/.config/sway/config, placed by sway rules ---
# Replaced 2026-11-08: the old checks looked at GNOME autostart .desktop files (sway never reads
# them) and X11 window positions via xwininfo (native-Wayland windows are invisible to it).
SWAY_CONFIG="${SOUNDBOOTH_SWAY_CONFIG:-${HOME}/.config/sway/config}"
check_booth_session_apps() {
    local section="session-apps"
    local sway_sock tree line want out label

    # 1) sway config launches every booth app at login
    if [[ -f "$SWAY_CONFIG" ]]; then
        for want in start-booth-dashboard-view.sh start-freeshow.sh spotify start-booth-browser.sh \
                    start-widget-camera.sh start-widget-livestream.sh sway-booth-layout.sh; do
            if grep -E '^\s*exec(_always)?\s' "$SWAY_CONFIG" | pipe_has -qF "$want"; then
                log_result PASS "$section" "sway config launches ${want}"
            else
                log_result WARN "$section" "sway config does not launch ${want} (${SWAY_CONFIG})"
            fi
        done
    else
        log_result WARN "$section" "sway config missing: ${SWAY_CONFIG}"
    fi

    # 2) the session is reachable and key windows are on the right screens
    sway_sock="${SWAYSOCK:-$(ls "/run/user/$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
    if [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
        # GNOME fallback session: apps come from XDG autostart (install-booth-autostart.sh), not sway.
        local f autostart="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
        log_result WARN "$section" "running the GNOME FALLBACK session (sway is the primary) — checking autostart files only"
        for f in soundbooth-spotify.desktop soundbooth-freeshow.desktop soundbooth-browser.desktop soundbooth-dashboard.desktop; do
            if [[ -f "${autostart}/${f}" ]]; then log_result PASS "$section" "GNOME autostart ${f} installed"
            else log_result WARN "$section" "GNOME autostart missing ${f} — run ~/bin/install-booth-autostart.sh"; fi
        done
        return
    fi
    if [[ -z "$sway_sock" ]] || ! tree=$(SWAYSOCK="$sway_sock" swaymsg -t get_tree 2>/dev/null) || [[ -z "$tree" ]]; then
        log_result WARN "$section" "sway session not reachable — window placement not checked"
        return
    fi
    log_result PASS "$section" "sway session reachable (${sway_sock##*/})"
    # One line per window: output|app_id-or-class|title ; plus connected outputs.
    local windows outputs
    windows=$(python3 -c '
import json, sys
def walk(n, out=None):
    if n.get("type") == "output": out = n.get("name")
    if n.get("pid"):
        p = n.get("window_properties") or {}
        print("|".join([str(out), n.get("app_id") or p.get("class") or "", n.get("name") or ""]))
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c, out)
walk(json.load(sys.stdin))' <<< "$tree" 2>/dev/null)
    outputs=$(python3 -c '
import json, sys
def walk(n):
    if n.get("type") == "output" and not n.get("name", "").startswith("__"): print(n["name"])
    for c in n.get("nodes", []): walk(c)
walk(json.load(sys.stdin))' <<< "$tree" 2>/dev/null)
    #  label | output | regex on "app|title"
    while IFS='|' read -r label out want; do
        if ! pipe_has -qx "$out" <<< "$outputs"; then
            log_result PASS "$section" "${label}: ${out} not connected (nothing to check)"
            continue
        fi
        line=$(pipe_has -E "^[^|]*\|(${want})" <<< "$windows" | head -1)
        if [[ -z "$line" ]]; then
            log_result WARN "$section" "${label} window not found (expected on ${out})"
        elif [[ "${line%%|*}" == "$out" ]]; then
            log_result PASS "$section" "${label} on ${out}"
        else
            log_result WARN "$section" "${label} is on ${line%%|*}, expected ${out} — ~/bin/sway-booth-layout.sh"
        fi
    done <<'EXPECT'
Program (overflow TVs)|DP-4|ffplay\|Soundbooth Program
FreeShow Primary|DP-2|freeshow\|Primary$
FreeShow Stage|DP-3|freeshow\|Stage$
Dashboard|DP-1|[^|]*\|Soundbooth Control
Livestream widget|DP-1|SoundboothWidgetLivestream\|.*
Camera widget|DP-1|SoundboothWidgetCamera\|.*
EXPECT
}

# --- Booth idle (hardware off) ---
# With the PreSonus board AND the ATEM both off (normal between services), ~9 FAIL + ~7 WARN used to
# cascade from those two facts alone (one missing ATEM alone gave six, incl. "stream will be silent"),
# which teaches people to ignore red. If both are absent from USB and no stream is live, drop the
# non-PASS results that only follow from that, and say it once. One device missing, or a live stream,
# is still reported in full: that is a real fault. SOUNDBOOTH_HEALTH_IDLE_MODE=0 disables this.
HW_IDLE=false
IDLE_SKIPPED=0
IDLE_SECTIONS=" usb atem-net atem-record video program-display audio foh-graph stream program-audio "
apply_idle_mode() {
    [[ "${SOUNDBOOTH_HEALTH_IDLE_MODE:-1}" == 1 ]] || return 0
    local lsusb_out
    lsusb_out=$(lsusb 2>/dev/null || true)
    echo "$lsusb_out" | pipe_has -qi 'PreSonus.*StudioLive\|StudioLive.*32SX\|194f:0809' && return 0
    echo "$lsusb_out" | pipe_has -qi 'Blackmagic\|1edb:' && return 0
    systemctl --user is-active --quiet ffmpeg-srt-relay.service 2>/dev/null && return 0
    HW_IDLE=true
    local -a kept=()
    local r level rest section msg
    PASS=0; WARN=0; FAIL=0
    for r in "${RESULTS[@]}"; do
        level="${r%%|*}"; rest="${r#*|}"; section="${rest%%|*}"; msg="${rest#*|}"
        if [[ "$level" != PASS ]] && { [[ "$IDLE_SECTIONS" == *" $section "* ]] \
                || [[ "$section" == display && "$msg" == *DP-2* ]] \
                || [[ "$section" == session-apps && "$msg" == Program* ]] \
                || [[ "$section" == ffmpeg-capture ]] \
                || [[ "$section" == service && "$msg" =~ ^ffmpeg-(capture|display)\.service: && "$msg" != *"not found"* ]]; }; then
            # (capture restart-loops while /dev/video0 is missing; a run in the ~8 s gap saw it "inactive")
            IDLE_SKIPPED=$((IDLE_SKIPPED + 1))
            continue
        fi
        kept+=("$r")
        case "$level" in
            PASS) PASS=$((PASS + 1)) ;;
            WARN) WARN=$((WARN + 1)) ;;
            FAIL) FAIL=$((FAIL + 1)) ;;
        esac
    done
    RESULTS=("INFO|booth|Booth hardware off: PreSonus board and ATEM not on USB, no stream live. ${IDLE_SKIPPED} results that only follow from that are hidden. Power on the board first, then the ATEM." "${kept[@]}")
}

# --- Output ---
print_human() {
    $QUIET && return
    echo "=== Soundbooth health $(date -Iseconds) ==="
    echo "Policy: software → Mixer/Presonus; program → FFmpeg SRT + ffplay on ${PREFERRED_VLC_CONNECTOR}; capture ${VIDEO_DEV}"
    echo
    local prev=""
    local r level section msg
    for r in "${RESULTS[@]}"; do
        level="${r%%|*}"
        rest="${r#*|}"
        section="${rest%%|*}"
        msg="${rest#*|}"
        if [[ "$section" != "$prev" ]]; then
            echo "--- ${section} ---"
            prev="$section"
        fi
        case "$level" in
            PASS) printf '  [\033[32mPASS\033[0m] %s\n' "$msg" ;;
            WARN) printf '  [\033[33mWARN\033[0m] %s\n' "$msg" ;;
            FAIL) printf '  [\033[31mFAIL\033[0m] %s\n' "$msg" ;;
            INFO) printf '  [\033[36mINFO\033[0m] %s\n' "$msg" ;;
            *)    printf '  [%s] %s\n' "$level" "$msg" ;;
        esac
    done
    echo
    echo "Summary: ${PASS} pass, ${WARN} warn, ${FAIL} fail"
    echo "Hints:"
    echo "  FOH silent (apps on Mixer, no board):  ~/bin/ensure-audio-routes.sh"
    echo "  Default sink:                         pactl set-default-sink Mixer"
    echo "  Program TV / capture:                  systemctl --user restart ffmpeg-capture ffmpeg-display"
    echo "  Program audio xruns:                  journalctl --user -u ffmpeg-capture -b | grep -iE 'alsa|xrun'"
    echo "  End livestream now:                   ~/bin/stop-live-stream.sh"
    echo "  (Re)start livestream:                 ~/bin/start-live-stream.sh"
    echo "  Browser on DP-1:                      ~/bin/start-booth-browser.sh"
    echo "  Dashboard window:                     ~/bin/start-booth-dashboard-view.sh"
    echo "  Re-place booth windows:               ~/bin/sway-booth-layout.sh"
    echo "  GNOME fallback autostart refresh:     ~/bin/install-booth-autostart.sh"
    echo "  Livestream verify (browser):          https://dashboard.subsplash.com/-d/#/media/live"
    echo "  Eyeball outputs: use the control dashboard's HDMI preview tiles (Super+Alt+2)"
}

print_json() {
    # Minimal JSON without jq dependency
    echo -n '{"pass":'"$PASS"',"warn":'"$WARN"',"fail":'"$FAIL"',"idle":'"$HW_IDLE"',"idle_skipped":'"$IDLE_SKIPPED"',"checks":['
    local first=1 r level section msg
    for r in "${RESULTS[@]}"; do
        level="${r%%|*}"
        rest="${r#*|}"
        section="${rest%%|*}"
        msg="${rest#*|}"
        # escape quotes in msg
        msg=${msg//\\/\\\\}
        msg=${msg//\"/\\\"}
        [[ $first -eq 1 ]] || echo -n ','
        first=0
        printf '{"level":"%s","section":"%s","message":"%s"}' "$level" "$section" "$msg"
    done
    echo ']}'
}

print_quiet_summary() {
    echo "soundbooth-health: pass=${PASS} warn=${WARN} fail=${FAIL}$($HW_IDLE && echo " idle=hardware-off")"
}

# --- run ---
# SOUNDBOOTH_HEALTH_SELFTEST=1: skip run+exit so tests can `source` this file
# and call individual check_* functions directly against faked PATH commands.
# See audio-routing/tests/health-check-unit-tests.sh. Unset (normal use) is
# a no-op change — behavior below is identical to before this guard existed.
if [[ "${SOUNDBOOTH_HEALTH_SELFTEST:-0}" != "1" ]]; then

check_usb
check_atem_network
check_camera_network
check_livestream_schedule
check_atem_recording
check_stream_audio
check_video
check_displays
check_services
check_no_vlc_service
check_audio
check_foh_links
check_lineout_wiring
check_camera_watch
check_vlc_journal
check_ffmpeg_program_audio
check_booth_session_apps
check_graphical_session_activation
apply_idle_mode

if $JSON; then
    print_json
elif $QUIET; then
    print_quiet_summary
else
    print_human
fi

if [[ "$FAIL" -gt 0 ]]; then
    exit 2
elif [[ "$WARN" -gt 0 ]]; then
    exit 1
fi
exit 0

fi
