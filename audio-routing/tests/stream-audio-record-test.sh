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
mkdir -p "$W/out/channels/stream-audio-2000-01-01_0900"; touch -d '40 days ago' "$W/out/channels/stream-audio-2000-01-01_0900"
mkdir -p "$W/out/channels/stream-audio-2000-02-01_0900"; touch -d '3 days ago' "$W/out/channels/stream-audio-2000-02-01_0900"
touch -d '400 days ago' "$W/out/stream-audio-1999-01-01_0900.flac"
STREAM_AUDIO_ALSA_DEVICE=null bash "$REC" >"$W/ok.log" 2>&1 & P=$!
sleep 4; kill -TERM "$P"; wait "$P"; rc=$?
f=$(ls "$W/out"/stream-audio-2*.flac 2>/dev/null | grep -v 1999- | head -1)
check "stop is a clean exit"                               '[[ $rc == 0 ]]'
check "recording kept (at least 3 s long)"                  '[[ -n "$f" ]] && (( $(printf "%.0f" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f")") >= 3 ))'
cd_=$(ls -d "$W/out/channels"/stream-audio-*/ 2>/dev/null | grep -v 2000- | head -1)
check "per-channel folder made, one mono FLAC per default channel (23)" '[[ -n "$cd_" && $(ls "$cd_"/ch*.flac | wc -l) == 23 ]]'
check "no ch21 (PC audio)"                                 '[[ ! -e "$cd_/ch21.flac" ]]'
check "channel file is mono and has audio"                 '[[ $(ffprobe -v error -show_entries stream=channels -of csv=p=0 "$cd_/ch24.flac") == 1 ]] && (( $(printf "%.0f" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$cd_/ch24.flac")") >= 3 ))'
check "channel folders older than 28 days removed"         '[[ ! -e "$W/out/channels/stream-audio-2000-01-01_0900" ]]'
check "recent channel folders kept"                        '[[ -d "$W/out/channels/stream-audio-2000-02-01_0900" ]]'
check "old stream FLACs never removed"                     '[[ -e "$W/out/stream-audio-1999-01-01_0900.flac" ]]'
check "failure count reset"                                '[[ $(cat "$W/state/stream-audio-failcount") == 0 ]]'

echo; if (( FAILED )); then echo "=== $FAILED failed ==="; exit 1; fi; echo "=== all passed ==="
