#!/bin/bash
# Behaviour test for the boot-settle gate in scripts/start-ffmpeg-capture.sh (2026-11-08): right
# after boot, hold the capture until the CPU has headroom AND the ATEM delivers full-rate video
# (two passes in a row), capped; skip entirely outside the boot window. Runs the REAL script with a
# fake uptime/stat file, a fake video device, and shims for fuser/ffmpeg (the probe); exits right
# after the gate (FFMPEG_CAPTURE_EXIT_AFTER_GATE=1), so no real capture ever starts. exit 0 = pass.
# Run: bash audio-routing/tests/boot-gate-test.sh   (~1.5 min)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$HERE/../scripts/start-ffmpeg-capture.sh"
T=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/home"
: > "$T/video0"
FAILS=0

cat > "$T/bin/fuser" <<'EOF'
#!/bin/bash
exit 1          # device never busy
EOF
# Probe shim: emit -progress output with the frame count the test sets; "hang" simulates a wedged probe.
cat > "$T/bin/ffmpeg" <<EOF
#!/bin/bash
f=\$(cat "$T/frames")
[[ "\$f" == hang ]] && exec sleep 60
echo "frame=\$f"; echo "progress=end"
EOF
chmod +x "$T/bin/"*

# Fake /proc/stat whose idle share is whatever $T/idle says (cumulative counters, 100 ticks/0.2 s).
stat_gen() { local busy=0 idle=0
    while :; do i=$(cat "$T/idle"); idle=$((idle + i)); busy=$((busy + 100 - i))
        printf 'cpu  %d 0 0 %d 0 0 0 0 0 0\n' "$busy" "$idle" > "$T/stat.tmp"; mv "$T/stat.tmp" "$T/stat"; sleep 0.2; done; }
uptime_gen() { local u=$1; while :; do echo "$u.00 0.00" > "$T/uptime"; u=$((u+1)); sleep 1; done; }

run_gate() {  # start_uptime idle frames maxsec [extra env...]  -> sets OUT, SECS
    echo "$2" > "$T/idle"; echo "$3" > "$T/frames"
    stat_gen & SG=$!; uptime_gen "$1" & UG=$!; sleep 0.5
    local t0=$SECONDS
    OUT=$(env "${@:5}" HOME="$T/home" PATH="$T/bin:$PATH" FFMPEG_VIDEO_DEV="$T/video0" \
        FFMPEG_BOOT_GATE_UPTIME_FILE="$T/uptime" FFMPEG_BOOT_GATE_STAT_FILE="$T/stat" \
        FFMPEG_BOOT_GATE_MAX_SEC="$4" FFMPEG_BOOT_GATE_MIN_UPTIME_SEC=40 FFMPEG_CAPTURE_EXIT_AFTER_GATE=1 \
        timeout 120 bash "$SCRIPT" 2>&1)
    SECS=$((SECONDS - t0))
    kill $SG $UG 2>/dev/null; wait $SG $UG 2>/dev/null
}
check() {  # name condition-description bool
    if eval "$3"; then echo "PASS  $1 ($2; ${SECS}s)"; else echo "FAIL  $1 ($2; ${SECS}s)"; echo "$OUT" | sed 's/^/      /' | tail -8; FAILS=$((FAILS+1)); fi
}

run_gate 9999 10 0 30
check "outside boot window: no gate" "skipped instantly" '[[ "$OUT" != *"Boot-settle gate"* && $SECS -le 3 && "$OUT" == *EXIT_AFTER_GATE* ]]'

run_gate 100 80 90 30 FFMPEG_BOOT_GATE=0
check "FFMPEG_BOOT_GATE=0 disables it" "skipped" '[[ "$OUT" != *"Boot-settle gate"* ]]'

run_gate 100 80 90 60
check "settled box + full video: passes after 2 checks" "passed" '[[ "$OUT" == *"gate passed"* && "$OUT" == *"pass 2/2"* && $SECS -le 15 ]]'

run_gate 30 80 90 60
check "waits for MIN_UPTIME (40 s) before probing" "first probe at >=40" '[[ "$OUT" == *"gate passed"* && "$(echo "$OUT" | grep -m1 "^  gate: uptime" | grep -oE "uptime [0-9]+" | cut -d" " -f2)" -ge 40 ]]'

run_gate 100 80 0 12
check "no video from ATEM: never passes, starts at cap" "timed out" '[[ "$OUT" == *"not settled after 12s"* && "$OUT" == *EXIT_AFTER_GATE* ]]'

run_gate 100 80 70 12
check "partial video (70/90 < 81 needed) is not enough" "timed out" '[[ "$OUT" == *"not settled"* ]]'

run_gate 100 20 90 12
check "CPU busy (20% idle): never passes, starts at cap" "timed out" '[[ "$OUT" == *"not settled after 12s"* ]]'

# Video appears mid-gate (real boot 2026-11-08: ATEM sent nothing until ~60 s uptime)
echo 80 > "$T/idle"; echo 0 > "$T/frames"; stat_gen & SG=$!; uptime_gen 100 & UG=$!; sleep 0.5
( sleep 8; echo 90 > "$T/frames" ) &
t0=$SECONDS
OUT=$(HOME="$T/home" PATH="$T/bin:$PATH" FFMPEG_VIDEO_DEV="$T/video0" FFMPEG_BOOT_GATE_UPTIME_FILE="$T/uptime" \
      FFMPEG_BOOT_GATE_STAT_FILE="$T/stat" FFMPEG_BOOT_GATE_MAX_SEC=60 FFMPEG_CAPTURE_EXIT_AFTER_GATE=1 timeout 120 bash "$SCRIPT" 2>&1)
SECS=$((SECONDS - t0)); kill $SG $UG 2>/dev/null; wait $SG $UG 2>/dev/null
check "video arrives mid-gate: passes once it flows" "passed after waiting" '[[ "$OUT" == *"gate passed"* && $SECS -ge 8 && $SECS -le 30 ]]'

run_gate 100 80 hang 12
check "wedged probe is killed; gate still ends near cap" "<= cap + one probe" '[[ "$OUT" == *"not settled"* && $SECS -le 30 ]]'

echo; if (( FAILS )); then echo "=== $FAILS failed ==="; exit 1; else echo "=== all passed ==="; fi
