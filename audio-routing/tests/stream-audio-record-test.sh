#!/bin/bash
# stream-audio-record-test.sh — the board recorder keeps real recordings and leaves no junk when the
# board refuses capture (2026-11-22: hundreds of header-only FLACs in one service, no alert).
# Hermetic: a missing ALSA device stands in for the refusing board, ALSA's "null" device for a working
# one; temp output/state dirs; a fake kernel log. Never opens the PreSonus.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REC="$HERE/../scripts/stream-audio-record.sh"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
FAILED=0
check() { if eval "$2"; then echo "  ok   - $1"; else echo "  FAIL - $1"; FAILED=$((FAILED+1)); fi; }
export STREAM_AUDIO_OUT_DIR="$W/out" STREAM_AUDIO_STATE_DIR="$W/state" STREAM_AUDIO_KLOG_FILE="$W/klog"
echo "usb 3-1: 2:1: usb_set_interface failed (-71)" >"$W/klog"

echo "== board refuses capture"
for i in 1 2 3; do
    STREAM_AUDIO_ALSA_DEVICE=hw:CARD=NoSuchBoard,DEV=0 timeout 20 bash "$REC" >"$W/run$i.log" 2>&1
    echo $? >"$W/rc$i"
done
check "each failed run exits non-zero (systemd retries)"   '[[ $(cat "$W/rc1") != 0 && $(cat "$W/rc3") != 0 ]]'
check "no files left behind"                               '[[ -z "$(ls -A "$W/out")" ]]'
check "failure counted"                                    '[[ $(cat "$W/state/stream-audio-failcount") == 3 ]]'
check "no alert line before the 3rd failure"               '! grep -q "BOARD RECORDING FAILING" "$W/run2.log"'
check "alert line on the 3rd, with the kernel reason"      'grep -q "BOARD RECORDING FAILING.*usb_set_interface failed (-71)" "$W/run3.log"'
check "state file says why, and is valid JSON"             'python3 -I -c "import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if \"usb_set_interface\" in s[\"error\"] and s[\"recording\"] is False else 1)" "$W/state/stream-audio.json"'
STREAM_AUDIO_ALSA_DEVICE=x bash "$REC" --stopped >/dev/null 2>&1
check "--stopped keeps the reason, names no deleted file"  'python3 -I -c "import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if s[\"error\"] and s[\"file\"] == \"\" else 1)" "$W/state/stream-audio.json"'

echo "== working capture (ALSA null device)"
: >"$W/klog"
STREAM_AUDIO_ALSA_DEVICE=null bash "$REC" >"$W/ok.log" 2>&1 & P=$!
sleep 4; kill -TERM "$P"; wait "$P"; rc=$?
f=$(ls "$W/out"/*.flac 2>/dev/null | head -1)
check "stop is a clean exit"                               '[[ $rc == 0 ]]'
check "recording kept (at least 3 s long)"                  '[[ -n "$f" ]] && (( $(printf "%.0f" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f")") >= 3 ))'
check "failure count reset"                                '[[ $(cat "$W/state/stream-audio-failcount") == 0 ]]'

echo; if (( FAILED )); then echo "=== $FAILED failed ==="; exit 1; fi; echo "=== all passed ==="
