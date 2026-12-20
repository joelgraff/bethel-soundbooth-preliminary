#!/usr/bin/env bash
# Hermetic test of the livestream one-time start (special event):
#   livestream-schedule.sh --once "YYYY-MM-DD HH:MM" / --once-clear [--quiet]
# and the shape of audio-routing/systemd/livestream-once.service.
#
# systemctl is a stub on PATH and HOME / XDG_RUNTIME_DIR are temp dirs, so this never
# touches the real user manager or the real livestream-once.timer. Safe any time, even live.
# What it can't cover: systemd itself firing the timer (checked by hand with dummy units,
# 2026-12-17; see SYSTEM-STATE "One-time start (special event) survives shutdown").
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="${REPO}/audio-routing/scripts/livestream-schedule.sh"
UNIT="${REPO}/audio-routing/systemd/livestream-once.service"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="${T}/home" XDG_RUNTIME_DIR="${T}/run" STUB_STATE="${T}/state"
mkdir -p "$HOME/.config/systemd/user" "$XDG_RUNTIME_DIR" "$STUB_STATE" "${T}/bin"
TIMER_FILE="$HOME/.config/systemd/user/livestream-once.timer"
WANTS_LINK="$HOME/.config/systemd/user/timers.target.wants/livestream-once.timer"
CALLS="${STUB_STATE}/calls"

# systemctl stub: records every call; models only what the --once path reads back
# (the one-time timer is "active" once enabled, unless STUB_ENABLE_FAIL=1).
cat > "${T}/bin/systemctl" <<'STUB'
#!/usr/bin/env bash
echo "$*" >> "${STUB_STATE}/calls"
[[ "${1:-}" == --user ]] && shift
cmd="${1:-}"; shift || true
args=" $* "
once=0; [[ "$args" == *" livestream-once.timer "* ]] && once=1
wants="${HOME}/.config/systemd/user/timers.target.wants"
case "$cmd" in
    show)
        # weekly timer: show() pipes TimersCalendar through grep under pipefail, so it needs a value
        [[ "$args" == *" TimersCalendar "* ]] && { echo "{ OnCalendar=Sun *-*-* 09:23:00 ; next_elapse=n/a }"; exit 0; }
        (( once )) || exit 0
        active=0
        [[ -f "${STUB_STATE}/enabled" && -z "${STUB_ENABLE_FAIL:-}" ]] && active=1
        case "$args" in
            *" ActiveState "*)            (( active )) && echo active || echo inactive ;;
            *" NextElapseUSecRealtime "*) (( active )) && echo "Thu 2099-12-24 16:56:00 CST" || echo "" ;;
        esac ;;
    enable)
        if (( once )); then touch "${STUB_STATE}/enabled"; mkdir -p "$wants"
            ln -sf "${HOME}/.config/systemd/user/livestream-once.timer" "${wants}/livestream-once.timer"; fi ;;
    disable)
        if (( once )); then rm -f "${STUB_STATE}/enabled" "${wants}/livestream-once.timer"; fi ;;
esac
exit 0
STUB
chmod +x "${T}/bin/systemctl"
export PATH="${T}/bin:${PATH}"

pass=0; fail=0
check() {  # name cmd...
    local name="$1"; shift
    if "$@"; then echo "  ok   - $name"; pass=$((pass + 1)); else echo "  FAIL - $name"; fail=$((fail + 1)); fi
}
has()     { grep -qF -- "$2" "$1"; }   # file, fixed string (no pipe: see pipefail_grep_q_race)
hasnt()   { ! grep -qF -- "$2" "$1"; }
count()   { [[ "$(grep -cF -- "$2" "$1")" == "$3" ]]; }
run()     { : > "$CALLS"; OUT="$(bash "$SCRIPT" "$@" 2>"${T}/err")"; RC=$?; }

WHEN1="$(date -d '+1 day' '+%Y-%m-%d %H:%M')"
WHEN2="$(date -d '+2 days' '+%Y-%m-%d %H:%M')"

echo "== set"
run --once "$WHEN1"
check "set: exit 0"                          test "$RC" -eq 0
check "set: timer file written"              test -f "$TIMER_FILE"
check "set: OnCalendar is the date"          has "$TIMER_FILE" "OnCalendar=${WHEN1}:00"
check "set: fires livestream-once.service"   has "$TIMER_FILE" "Unit=livestream-once.service"
check "set: Persistent=false (missed stays missed)" has "$TIMER_FILE" "Persistent=false"
check "set: AccuracySec=1s"                  has "$TIMER_FILE" "AccuracySec=1s"
check "set: WantedBy=timers.target (survives boot)" has "$TIMER_FILE" "WantedBy=timers.target"
check "set: daemon-reload called"            has "$CALLS" "--user daemon-reload"
check "set: enabled + started"               has "$CALLS" "--user enable --now --quiet livestream-once.timer"
check "set: enable link present"             test -L "$WANTS_LINK"
check "set: reports the time"                has <(echo "$OUT") "One-time start set for:"

echo "== replace"
run --once "$WHEN2"
check "replace: exit 0"                      test "$RC" -eq 0
check "replace: new date"                    has "$TIMER_FILE" "OnCalendar=${WHEN2}:00"
check "replace: old date gone"               hasnt "$TIMER_FILE" "OnCalendar=${WHEN1}:00"
check "replace: exactly one OnCalendar"      count "$TIMER_FILE" "OnCalendar=" 1

echo "== rejected input leaves the timer alone"
for bad in "tomorrow" "2026-12-24" "$(date -d '-1 day' '+%Y-%m-%d %H:%M')" "2027-02-30 10:00" \
           "$(date -d '+400 days' '+%Y-%m-%d %H:%M')"; do
    run --once "$bad"
    check "reject '$bad': exit 1"            test "$RC" -eq 1
    check "reject '$bad': says ERROR"        has "${T}/err" "ERROR"
    check "reject '$bad': timer unchanged"   has "$TIMER_FILE" "OnCalendar=${WHEN2}:00"
done

echo "== show"
run
check "show: lists the one-time start"       has <(echo "$OUT") "one-time:  Thu 2099-12-24 16:56:00"

echo "== clear (the path livestream-once.service runs after firing)"
run --once-clear --quiet
check "clear: exit 0"                        test "$RC" -eq 0
check "clear --quiet: no stdout"             test -z "$OUT"
check "clear: timer file removed"            test ! -e "$TIMER_FILE"
check "clear: enable link removed"           test ! -e "$WANTS_LINK"
check "clear: stopped first"                 has "$CALLS" "--user stop livestream-once.timer"
check "clear: daemon-reload"                 has "$CALLS" "--user daemon-reload"

run --once-clear --quiet
check "clear again: exit 0 (idempotent)"     test "$RC" -eq 0
check "clear again: no daemon-reload"        hasnt "$CALLS" "daemon-reload"

run --once-clear
check "clear (not quiet): confirms"          has <(echo "$OUT") "One-time start cleared."

echo "== leftover past-dated timer is reported"
printf '[Timer]\nOnCalendar=2020-01-01 10:00:00\n' > "$TIMER_FILE"
run
check "show: leftover flagged"               has <(echo "$OUT") "leftover timer with no future date"
run --once-clear --quiet
check "leftover: removed by --once-clear"    test ! -e "$TIMER_FILE"

echo "== timer that won't arm is an error"
STUB_ENABLE_FAIL=1 run --once "$WHEN1"
check "arm failure: non-zero exit"           test "$RC" -ne 0
check "arm failure: says so"                 has "${T}/err" "did not arm"
unset STUB_ENABLE_FAIL; bash "$SCRIPT" --once-clear --quiet 2>/dev/null

echo "== livestream-once.service shape"
check "unit: no [Install] (never boot-enabled)" bash -c '! grep -q "^\[Install\]" "$1"' _ "$UNIT"
check "unit: starts the autostart job, no-block" has "$UNIT" "ExecStart=/usr/bin/systemctl --user start --no-block livestream-autostart.service"
check "unit: cleans up after firing, failure ignored" has "$UNIT" "ExecStartPost=-%h/bin/livestream-schedule.sh --once-clear --quiet"

echo; echo "=== $((pass + fail)) checks, ${fail} failed ==="
(( fail == 0 ))
