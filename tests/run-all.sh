#!/bin/bash
# Run every automated test in the project. exit 0 = all passed.
#
#   bash tests/run-all.sh           # hermetic suites only (fakes/stubs; safe any time, even live)
#   bash tests/run-all.sh --quick   # skip the slow behavioural suites (~5 min total otherwise)
#   bash tests/run-all.sh --live    # also run the live health smoke test against this machine
#
# Run this before copying anything into ~/bin or restarting a service with new code.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
QUICK=0; LIVE=0
for a in "$@"; do case "$a" in --quick) QUICK=1 ;; --live) LIVE=1 ;; esac; done

PY=dashboard/backend/.venv/bin/python
[[ -x "$PY" ]] || PY=python3
pass=0; fail=0; failed=()

run() {  # name slow(0/1) dir cmd...
    local name=$1 slow=$2 dir=$3; shift 3
    if (( QUICK && slow )); then printf '%-28s SKIP (--quick)\n' "$name"; return; fi
    local t0=$SECONDS out rc
    out=$(cd "$dir" && timeout 600 "$@" 2>&1); rc=$?
    if (( rc == 0 )); then
        printf '%-28s PASS  %3ss\n' "$name" $((SECONDS - t0)); pass=$((pass + 1))
    else
        printf '%-28s FAIL  %3ss (exit %s)\n' "$name" $((SECONDS - t0)) "$rc"; fail=$((fail + 1)); failed+=("$name")
        echo "$out" | tail -15 | sed 's/^/    | /'
    fi
}

R=$PWD
run health-check-unit     0 "$R" bash audio-routing/tests/health-check-unit-tests.sh
run watch-lib             0 "$R" bash audio-routing/tests/watch-lib-test.sh
run display-layout-guard  0 "$R" python3 -I audio-routing/tests/display-layout-guard-test.py
run av-sync-calibrate     0 "$R" bash audio-routing/tests/av-sync-calibrate-test.sh
run sway-config           0 "$R" bash audio-routing/tests/sway-config-test.sh
run booth-alerts          0 "$R" bash audio-routing/tests/booth-alerts-test.sh
run facebook-live-watch  0 "$R" bash audio-routing/tests/facebook-live-watch-test.sh
run lineout-mono          0 "$R" bash audio-routing/tests/lineout-mono-test.sh
run stream-audio-record   0 "$R" bash audio-routing/tests/stream-audio-record-test.sh
run podcast-render        0 "$R" bash audio-routing/tests/podcast-render-test.sh
run podcast-prep          0 "$R" python3 -I audio-routing/tests/podcast-prep-test.py
run output-status         0 "$R/dashboard/backend" "$R/$PY" tests/output-status-test.py
run health-cache          0 "$R/dashboard/backend" "$R/$PY" tests/health-cache-test.py
run podcast-api           0 "$R/dashboard/backend" "$R/$PY" tests/podcast-api-test.py
run ptz-visca             0 "$R/dashboard/backend" "$R/$PY" tests/ptz-visca-test.py
run camera-power          0 "$R" python3 -I audio-routing/tests/camera-power-test.py
run signal-chain-layout   0 "$R/dashboard/backend" "$R/$PY" tests/signal-chain-layout-check.py
run architecture-docs     0 "$R" bash -c 'python3 -I docs/tools/gen-architecture.py --check && python3 -I docs/tools/gen-mixer-channel-map.py --check'
run schedule-ui           0 "$R" node dashboard/tests/livestream-schedule-ui-test.js
run livestream-once       0 "$R" bash audio-routing/tests/livestream-once-test.sh
run livestream-autostart  0 "$R" bash audio-routing/tests/livestream-autostart-test.sh
run wan-watch             0 "$R" bash audio-routing/tests/wan-watch-test.sh
run livestream-window     0 "$R" bash audio-routing/tests/livestream-window-test.sh
run backup-to-nas         0 "$R" bash audio-routing/tests/backup-to-nas-test.sh
run ptz-widget-ui         0 "$R" node dashboard/tests/ptz-widget-ui-test.js
run podcast-editor-ui     0 "$R" env NODE_PATH="$HOME/node_modules" node dashboard/tests/podcast-editor-ui-test.js
run livestream-camera-watch 1 "$R" bash audio-routing/tests/livestream-camera-watch-test.sh
run boot-gate             1 "$R" bash audio-routing/tests/boot-gate-test.sh
run ffmpeg-capture-watch  1 "$R" bash audio-routing/tests/ffmpeg-capture-watch-test.sh
if (( LIVE )); then
    run smoke-health-LIVE 0 "$R" bash audio-routing/tests/smoke-health.sh
fi

echo; echo "=== $pass passed, $fail failed ==="
(( fail )) && { echo "failed: ${failed[*]}"; exit 1; }
exit 0
