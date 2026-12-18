#!/usr/bin/env bash
# Show or change the recurring auto-start schedule for the Subsplash livestream.
#
# The livestream leg is NOT started at boot (see SYSTEM-STATE.md). This manages
# livestream-autostart.timer, which is the scheduled path; manual start/stop
# stays ~/bin/start-live-stream.sh and ~/bin/stop-live-stream.sh.
#
# Usage:
#   livestream-schedule.sh                     show schedule + next run
#   livestream-schedule.sh --set "Sun 09:23"   set a recurring day/time
#   livestream-schedule.sh --clear             revert to the shipped default
#   livestream-schedule.sh --enable            arm the schedule
#   livestream-schedule.sh --disable           disarm it (manual start only)
#   livestream-schedule.sh --once "2026-12-24 16:56"   one-time start (special event)
#   livestream-schedule.sh --once-clear        cancel the one-time start
#
# The spec is a systemd calendar expression, so these all work:
#   "Sun 09:23"            every Sunday at 09:23
#   "Sun,Wed 18:30"        Sundays and Wednesdays at 18:30
#   "Sun 09:23,17:00"      twice on Sundays
# Validate anything unfamiliar with: systemd-analyze calendar "<spec>"

set -euo pipefail

TIMER="livestream-autostart.timer"
DROPIN_DIR="${HOME}/.config/systemd/user/${TIMER}.d"
DROPIN="${DROPIN_DIR}/schedule.conf"

# One-time start (special event). A real unit file, so it survives the booth PC
# being shut down before the event — the dashboard used to make this a
# `systemd-run` transient timer, which lives in /run and was lost at every
# shutdown. Fires livestream-once.service, which starts livestream-autostart.service
# (camera wait included) and then calls --once-clear to delete this file.
# Persistent=false like the weekly timer: if the PC is off at that minute, the
# start is missed, never run late at the next boot.
ONCE_TIMER="livestream-once.timer"
ONCE_FILE="${HOME}/.config/systemd/user/${ONCE_TIMER}"
ONCE_TRANSIENT="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/systemd/transient/${ONCE_TIMER}"

usage() { sed -n '2,22p' "$0"; exit "${1:-0}"; }

# Always read state via `show -p`, never `is-active`/`is-enabled`: those print
# the state to stdout *and* exit non-zero for the inactive/disabled case, so the
# obvious `$(is-active || echo inactive)` idiom prints it twice.
prop() { systemctl --user show -p "$1" --value "$2" 2>/dev/null; }

show() {
    local enabled active spec next
    enabled="$(prop UnitFileState "$TIMER")"
    active="$(prop ActiveState "$TIMER")"

    echo "Livestream auto-start schedule"
    echo "  timer:     ${TIMER}  (${enabled:-not installed}, ${active:-unknown})"

    # Effective schedule, after any drop-in — not the shipped unit's line.
    # TimersCalendar looks like "{ OnCalendar=Sun *-*-* 09:23:00 ; next_elapse=... }",
    # one group per OnCalendar entry, so pull out just the specs.
    spec="$(prop TimersCalendar "$TIMER" \
            | grep -oE 'OnCalendar=[^;}]*' \
            | sed -e 's/^OnCalendar=//' -e 's/[[:space:]]*$//' \
            | paste -sd'; ' -)"
    echo "  schedule:  ${spec:-(none set)}"

    # On this systemd, NextElapseUSecRealtime --value is already a formatted
    # local-time string, not microseconds — print it as-is.
    next="$(prop NextElapseUSecRealtime "$TIMER")"
    if [[ -n "$next" && "$next" != "0" ]]; then
        echo "  next run:  ${next}"
    else
        echo "  next run:  never — schedule is not armed (--enable to arm)"
    fi

    [[ -f "$DROPIN" ]] && echo "  override:  ${DROPIN}"

    local once_next
    once_next="$(prop NextElapseUSecRealtime "$ONCE_TIMER")"
    if [[ "$(prop ActiveState "$ONCE_TIMER")" == "active" && -n "$once_next" && "$once_next" != "0" ]]; then
        echo "  one-time:  ${once_next}"
    elif [[ -f "$ONCE_FILE" ]]; then
        echo "  one-time:  leftover timer with no future date — remove: --once-clear"
    fi

    echo "  stream is: $(prop ActiveState ffmpeg-srt-relay.service)"
    echo
    echo "Manual control: ~/bin/start-live-stream.sh | ~/bin/stop-live-stream.sh"
}

set_schedule() {
    local spec="$1"
    [[ -n "${spec// }" ]] || { echo "ERROR: empty schedule spec" >&2; exit 1; }

    if ! systemd-analyze calendar "$spec" >/dev/null 2>&1; then
        echo "ERROR: '${spec}' is not a valid systemd calendar spec." >&2
        echo "  Try: systemd-analyze calendar \"${spec}\"" >&2
        exit 1
    fi

    mkdir -p "$DROPIN_DIR"
    # The bare "OnCalendar=" first is REQUIRED: systemd *accumulates* OnCalendar
    # entries across a unit and its drop-ins, so without the reset the old
    # schedule would keep firing alongside the new one.
    cat > "$DROPIN" <<EOF
# Written by livestream-schedule.sh — edit via that script, not by hand.
[Timer]
OnCalendar=
OnCalendar=${spec}
EOF

    systemctl --user daemon-reload
    # Only bounce the timer if it's meant to be running; don't silently arm a
    # schedule the operator had deliberately disabled.
    if systemctl --user is-enabled --quiet "$TIMER" 2>/dev/null; then
        systemctl --user restart "$TIMER"
    fi

    echo "Schedule set to: ${spec}"
    echo
    show
}

clear_schedule() {
    if [[ -f "$DROPIN" ]]; then
        rm -f "$DROPIN"
        rmdir "$DROPIN_DIR" 2>/dev/null || true
        systemctl --user daemon-reload
        systemctl --user is-enabled --quiet "$TIMER" 2>/dev/null && systemctl --user restart "$TIMER"
        echo "Override removed — back to the shipped default."
    else
        echo "No override in place; already on the shipped default."
    fi
    echo
    show
}

once_set() {
    local when="$1" ts now
    if [[ ! "$when" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}$ ]]; then
        echo "ERROR: one-time start must look like \"2026-12-24 16:56\" (local time)" >&2; exit 1
    fi
    ts="$(date -d "$when" +%s 2>/dev/null)" || { echo "ERROR: '${when}' is not a valid date/time" >&2; exit 1; }
    now="$(date +%s)"
    (( ts > now + 30 )) || { echo "ERROR: ${when} has already passed" >&2; exit 1; }
    (( ts <= now + 366 * 86400 )) || { echo "ERROR: ${when} is more than a year away — check the date" >&2; exit 1; }

    once_clear quiet
    cat > "$ONCE_FILE" <<EOF
# Written by livestream-schedule.sh --once (dashboard: livestream widget -> Change ->
# One-time start). Deleted by livestream-once.service after it fires, or by --once-clear.
[Unit]
Description=Livestream one-time start (${when})
Documentation=file://${HOME}/soundbooth-project/SYSTEM-STATE.md

[Timer]
OnCalendar=${when}:00
Unit=livestream-once.service
AccuracySec=1s
# MUST stay false: a start missed while the PC was off stays missed.
Persistent=false
RemainAfterElapse=no

[Install]
WantedBy=timers.target
EOF
    systemctl --user daemon-reload
    systemctl --user enable --now --quiet "$ONCE_TIMER"
    if [[ "$(prop ActiveState "$ONCE_TIMER")" != "active" ]]; then
        echo "ERROR: one-time timer did not arm — see: systemctl --user status ${ONCE_TIMER}" >&2; exit 1
    fi
    echo "One-time start set for: $(prop NextElapseUSecRealtime "$ONCE_TIMER")"
}

once_clear() {  # [quiet]
    # stop first: also removes an old-style transient timer of the same name
    # (and its transient livestream-once.service) left by the earlier dashboard.
    systemctl --user stop "$ONCE_TIMER" 2>/dev/null || true
    if [[ -f "$ONCE_FILE" || -L "${HOME}/.config/systemd/user/timers.target.wants/${ONCE_TIMER}" ]]; then
        systemctl --user disable --quiet "$ONCE_TIMER" 2>/dev/null || true
        rm -f "$ONCE_FILE" "${HOME}/.config/systemd/user/timers.target.wants/${ONCE_TIMER}"
        systemctl --user daemon-reload
    fi
    systemctl --user reset-failed "$ONCE_TIMER" livestream-once.service 2>/dev/null || true
    if [[ -e "$ONCE_TRANSIENT" ]]; then
        echo "WARNING: transient ${ONCE_TIMER} still present (${ONCE_TRANSIENT})" >&2
    fi
    [[ "${1:-}" == quiet ]] || echo "One-time start cleared."
}

case "${1:-}" in
    "")            show ;;
    --set)         [[ $# -ge 2 ]] || usage 1; set_schedule "$2" ;;
    --clear)       clear_schedule ;;
    --enable)      systemctl --user enable --now "$TIMER"; echo "Schedule armed."; echo; show ;;
    --disable)     systemctl --user disable --now "$TIMER"; echo "Schedule disarmed — manual start only."; echo; show ;;
    --once)        [[ $# -ge 2 ]] || usage 1; once_set "$2"; echo; show ;;
    --once-clear)  if [[ "${2:-}" == --quiet ]]; then once_clear quiet; else once_clear; echo; show; fi ;;
    -h|--help)     usage 0 ;;
    *)             echo "ERROR: unknown argument '$1'" >&2; usage 1 ;;
esac
