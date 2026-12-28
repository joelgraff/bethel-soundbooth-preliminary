#!/bin/bash
# podcast-render-test.sh — the sermon podcast renderer (audio-routing/scripts/podcast-render.py).
# Hermetic: synthetic audio made with ffmpeg (a "song", gated-tone "speech", closing "music", then
# 130 s of quiet room noise, like the 2 min the recorders run past the stream), a polarity-inverted
# synthetic intro, and fake systemctl/journalctl on PATH. Never touches real recordings or services.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
R="$HERE/../scripts/podcast-render.py"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
FAILED=0
check() { if eval "$2"; then echo "  ok   - $1"; else echo "  FAIL - $1"; FAILED=$((FAILED+1)); fi; }
num() { python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2], {}, {'d': d}))" "$@"; }

mkdir -p "$W/bin" "$W/intros" "$W/out"
cat >"$W/bin/systemctl" <<'EOF'
#!/bin/bash
echo "${FAKE_RELAY_STATE:-inactive}"
EOF
cat >"$W/bin/journalctl" <<'EOF'
#!/bin/bash
[[ -n "${FAKE_RELAY_STOP_EPOCH:-}" ]] && echo "$FAKE_RELAY_STOP_EPOCH.000000 host systemd[1]: Stopped ffmpeg-srt-relay.service - relay."
exit 0
EOF
chmod +x "$W/bin/"*
export PATH="$W/bin:$PATH" PODCAST_INTRO_DIR="$W/intros" PODCAST_OUT_DIR="$W/out"
unset PODCAST_ALLOW_LIVE

# Source (200 s): song 0-10, silence 10-12, speech 12-60, closing music 60-70, room noise 70-200.
ffmpeg -v error -filter_complex "
 anoisesrc=d=10:c=pink:a=0.15[a];
 anullsrc=r=48000:cl=mono,atrim=0:2[b];
 aevalsrc='0.03*sin(2*PI*220*t)*lt(mod(t\,0.6)\,0.4)':s=48000:d=48[c];
 anoisesrc=d=10:c=pink:a=0.1[d];
 anoisesrc=d=130:c=pink:a=0.003[e];
 [a][b][c][d][e]concat=n=5:v=0:a=1,aformat=sample_fmts=s32:channel_layouts=stereo:sample_rates=48000" \
 -c:a flac "$W/source.flac" || { echo "cannot make test audio"; exit 2; }
# Intro (5 s, 44.1 kHz): right channel = left inverted, like the real intro found 2026-12-13.
ffmpeg -v error -f lavfi -i "aevalsrc='0.1*sin(2*PI*330*t)*lt(mod(t\,0.5)\,0.35)|-0.1*sin(2*PI*330*t)*lt(mod(t\,0.5)\,0.35)':s=44100:d=5" \
 -c:a libmp3lame -b:a 128k "$W/intros/Pastor Test.mp3"
START=1800000000   # a fixed "recording started" epoch for @ times

echo "== intros, times, end detection (dry run)"
check "--list-intros shows the intro by name" '"$R" --list-intros | grep -q "^Pastor Test"'
out=$("$R" "$W/source.flac" --in 12 --intro pastor --start-epoch $START --dry-run 2>&1)
end=$(sed -n 's/.*sound ends \([0-9:.]*\),.*/\1/p' <<<"$out")
check "auto end: stream stop = file end - 122 s when the journal has nothing" 'grep -q "stream stop 0:01:18.0 (file end - 122 s)" <<<"$out"'
check "auto end moves back to where the closing music ends (~70 s), got $end" '[[ "$end" =~ ^0:01:(09|10|11)\. ]]'
out=$(FAKE_RELAY_STOP_EPOCH=$((START + 75)) "$R" "$W/source.flac" --in 12 --intro pastor --start-epoch $START --dry-run 2>&1)
check "auto end: stream stop taken from the journal when it has one" 'grep -q "stream stop 0:01:15.0 (journal)" <<<"$out"'
clock=$(TZ=UTC date -d @$((START + 12)) +%H:%M:%S)
out=$(TZ=UTC "$R" "$W/source.flac" --in "@$clock" --out 1:00 --intro pastor --start-epoch $START --dry-run 2>&1)
check "@clock in-point maps onto the source (@$clock = 12 s)" 'grep -q "sermon 0:00:12.0 -> 0:01:00.0" <<<"$out"'

echo "== refusals"
"$R" "$W/source.flac" --in 50 --out 40 --intro pastor --start-epoch $START --dry-run >/dev/null 2>&1
check "in-point after out-point is refused (exit 2)" '[[ $? == 2 ]]'
"$R" "$W/source.flac" --in 12 --intro nobody --dry-run >/dev/null 2>&1
check "unknown intro is refused (exit 2)" '[[ $? == 2 ]]'
FAKE_RELAY_STATE=active "$R" "$W/source.flac" --in 12 --intro pastor --dry-run >/dev/null 2>&1
check "refuses while the livestream is live (exit 3)" '[[ $? == 3 ]]'

echo "== render"
"$R" "$W/source.flac" --in 11.5 --intro pastor --start-epoch $START --title "Test Title" -o "$W/out/ep.mp3" >"$W/render.log" 2>&1
rc=$?
check "render succeeds" '[[ $rc == 0 ]]' || sed 's/^/    | /' "$W/render.log"
M="$W/out/ep.mp3"; J="$W/out/ep.json"
check "MP3 128 kbps, 44.1 kHz, stereo" '[[ "$(ffprobe -v error -show_entries stream=codec_name,bit_rate,sample_rate,channels -of csv=p=0 "$M")" == "mp3,44100,2,128000" ]]'
check "title tag set" '[[ "$(ffprobe -v error -show_entries format_tags=title -of csv=p=0 "$M")" == "Test Title" ]]'
want=$(num "$J" 'd["intro_seconds"] + d["gap"] + d["out"] - d["in"]'); got=$(num "$J" 'd["result"]["duration"]')
check "length = intro + gap + sermon ($got vs $want s)" 'python3 -I -c "import sys; sys.exit(abs($got - $want) > 0.2)"'
lufs=$(num "$J" 'd["result"]["integrated_lufs"]'); tp=$(num "$J" 'd["result"]["true_peak_dbtp"]')
flip=$(num "$J" 'd["polarity_fixed"]["intro"]'); auto=$(num "$J" '"end" in d and d["out_mode"] == "auto"')
check "loudness -16 LUFS +/- 1 ($lufs)" 'python3 -I -c "import sys; sys.exit(abs($lufs + 16) > 1)"'
check "true peak at or below -0.9 dBTP ($tp)" 'python3 -I -c "import sys; sys.exit(not $tp <= -0.9)"'
check "inverted intro detected and fixed" '[[ $flip == True ]]'
mono=$(ffmpeg -hide_banner -nostats -t 5 -i "$M" -af "pan=mono|c0=0.5*c0+0.5*c1,volumedetect" -f null - 2>&1 | sed -n 's/.*mean_volume: \(-*[0-9.]*\) dB/\1/p')
check "intro audible in mono (L+R mean $mono dB)" 'python3 -I -c "import sys; sys.exit(not float(\"${mono:--200}\") > -40)"'
# Fade-in: the sermon starts after intro + gap; its first 0.1 s must be far quieter than 1.4 s later.
s0=$(num "$J" 'd["intro_seconds"] + d["gap"]')
lv() { ffmpeg -hide_banner -nostats -ss "$1" -t 0.1 -i "$M" -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-*[0-9.]*\) dB/\1/p'; }
a=$(lv "$(python3 -I -c "print($s0 + 0.6)")"); b=$(lv "$(python3 -I -c "print($s0 + 2.0)")")
check "fade-in (0.6 s in: ${a} dB, 2.0 s in: ${b} dB)" 'python3 -I -c "import sys; sys.exit(not float(\"${a:-0}\") < float(\"${b:-0}\") - 6)"'
check "fade-out to near silence at the very end" 'python3 -I -c "import sys; sys.exit(not float(\"$(lv "$(python3 -I -c "print($got - 0.12)")")\") < -40)"'
check "sidecar JSON records the auto end" '[[ $auto == True ]]'
check "no partial file left" '[[ -z "$(ls -A "$W/out" | grep partial)" ]]'

# Progress file (the editor's bar): stages in order, fraction rising to ~1, written atomically
PF="$W/progress.json"; rm -f "$PF"
"$R" "$W/source.flac" --in 12 --out 40 --intro pastor --start-epoch $START --progress "$PF" -o "$W/out/prog.mp3" >/dev/null 2>&1
check "progress file written, finishing in the last stage near 1" '[[ "$(num "$PF" "d[\"stage\"]")" == verify ]] && python3 -I -c "import json,sys; f=json.load(open(sys.argv[1]))[\"fraction\"]; sys.exit(not 0.9 <= f <= 1.0)" "$PF"'
check "progress has a readable label" '[[ -n "$(num "$PF" "d[\"label\"]")" ]]'
check "no leftover .tmp progress file" '[[ ! -e "$PF.tmp" ]]'
check "progress does not change the result (mp3 made)" '[[ -s "$W/out/prog.mp3" ]]'

echo
(( FAILED )) && { echo "$FAILED check(s) failed"; exit 1; }
echo "all passed"
