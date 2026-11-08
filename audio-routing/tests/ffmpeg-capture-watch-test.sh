#!/bin/bash
# Behaviour test for scripts/ffmpeg-capture-watch.sh — the watchdog that auto-restarts the capture
# (every TV + the livestream fan out of it). A false restart blips the stream; a missed one leaves
# the stream glitching. Runs the REAL script against fakes: a process literally named "ffmpeg"
# (busy = healthy CPU, sleepy = stalled), fake ATEM PCM status + -progress files driven by
# generators, and shims for systemctl/journalctl. Poll 1 s, sample 2 s. Touches nothing real.
# exit 0 = pass.   Run: bash audio-routing/tests/ffmpeg-capture-watch-test.sh   (~3-4 min)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$HERE/../scripts/ffmpeg-capture-watch.sh"
T=$(mktemp -d)
cleanup() { kill $(jobs -p) 2>/dev/null; [[ -f "$T/pid" ]] && kill "$(cat "$T/pid")" 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$T/bin" "$T/state"
cp "$(command -v bash)" "$T/ffmpeg"          # so /proc/<pid>/comm == "ffmpeg"
FAILS=0

# ---------- fake capture process ----------
spawn() {  # busy|sleepy|notyet
    [[ -f "$T/pid" ]] && kill "$(cat "$T/pid")" 2>/dev/null
    case "$1" in
        busy)   "$T/ffmpeg" -c 'while :; do :; done' & ;;
        sleepy) "$T/ffmpeg" -c 'while :; do sleep 1; done' & ;;
        notyet) bash -c 'while :; do sleep 1; done' & ;;      # start script still waiting (comm=bash)
    esac
    echo $! > "$T/pid"; date '+%a %Y-%m-%d %H:%M:%S %Z' -d '-120 sec' > "$T/active"
}

# ---------- shims ----------
cat > "$T/bin/systemctl" <<EOF
#!/bin/bash
a="\$*"
case "\$a" in
  *is-active*ffmpeg-capture*) exit 0 ;;
  *show*ffmpeg-capture*MainPID*) cat "$T/pid" ;;
  *show*ffmpeg-capture*ActiveEnterTimestamp*) cat "$T/active" ;;
  *restart*ffmpeg-capture*)
      echo restart >> "$T/restarts"
      if [[ \$(cat "$T/fix_on_restart") == 1 ]]; then echo ok > "$T/pcm_mode"; echo ok > "$T/prog_mode"; : > "$T/journal"; fi
      ;;
esac
exit 0
EOF
cat > "$T/bin/journalctl" <<EOF
#!/bin/bash
cat "$T/journal" 2>/dev/null; [[ \$(cat "$T/journal_sticky" 2>/dev/null) == 1 ]] || true
EOF
chmod +x "$T/bin/"*

# ---------- generators: ATEM PCM status + ffmpeg -progress ----------
pcm_gen() { local t=0 hw=0 ap=0
    while :; do
        m=$(cat "$T/pcm_mode")
        case "$m" in
            ok)     hw=$((hw+24000)); ap=$((hw-12000)); st=RUNNING ;;
            wedge)  st=RUNNING; (( t%10 >= 4 )) && st=XRUN; [[ $st == RUNNING ]] && hw=$((hw+24000)) ;;  # appl frozen
            missing) rm -f "$T/pcm"; sleep 0.5; t=$((t+1)); continue ;;
        esac
        printf 'state: %s\nhw_ptr      : %d\nappl_ptr    : %d\n' "$st" "$hw" "$ap" > "$T/pcm.tmp"; mv "$T/pcm.tmp" "$T/pcm"
        t=$((t+1)); sleep 0.5
    done; }
prog_gen() { local f=0 d=0 o=0
    while :; do
        m=$(cat "$T/prog_mode")
        if [[ "$m" == ok || "$m" == dup || ( "$m" == stall && $f -lt 90 ) ]]; then   # stall: 3 blocks then nothing; never: nothing
            f=$((f+30)); o=$((o+1000000)); [[ "$m" == dup ]] && d=$((d+15))
            printf 'frame=%d\ndup_frames=%d\nout_time_us=%d\nprogress=continue\n' $f $d $o >> "$T/prog"
        fi
        sleep 1
    done; }

scenario() {  # name  pcm_mode prog_mode proc fix_on_restart  run_seconds  [extra env...]
    local name=$1; echo "$2" > "$T/pcm_mode"; echo "$3" > "$T/prog_mode"; echo "$5" > "$T/fix_on_restart"
    : > "$T/restarts"; : > "$T/journal"; : > "$T/prog"; rm -f "$T/alert.json"
    rm -rf "$T/state"; mkdir -p "$T/state"; [[ -n "${PRESEED:-}" ]] && printf '%s\n' $PRESEED > "$T/state/restarts.log"
    spawn "$4"
    pcm_gen & PG=$!; prog_gen & RG=$!
    env "${@:7}" PATH="$T/bin:$PATH" FFMPEG_CAPTURE_WATCH_POLL_SEC=1 FFMPEG_CAPTURE_WATCH_SAMPLE_SEC=2 \
        FFMPEG_CAPTURE_WATCH_GRACE_SEC=0 FFMPEG_CAPTURE_WATCH_STALL_SEC=4 \
        FFMPEG_CAPTURE_WATCH_PCM_STATUS="$T/pcm" FFMPEG_CAPTURE_WATCH_PROGRESS_LOG="$T/prog" \
        FFMPEG_CAPTURE_WATCH_ALERT_FILE="$T/alert.json" FFMPEG_CAPTURE_WATCH_STATE_DIR="$T/state" \
        bash "$SCRIPT" > "$T/log" 2>&1 & WP=$!
    sleep "$6"
    kill $WP $PG $RG 2>/dev/null; wait $WP $PG $RG 2>/dev/null
}
expect() {  # name restarts alert_level [message_substring]
    local n lvl msg; n=$(grep -c restart "$T/restarts"); n=${n:-0}
    lvl=$(python3 -c "import json;print(json.load(open('$T/alert.json'))['level'])" 2>/dev/null || echo none)
    msg=$(python3 -c "import json;print(json.load(open('$T/alert.json'))['message'])" 2>/dev/null || echo)
    if [[ "$n" == "$2" && "$lvl" == "$3" && ( -z "${4:-}" || "$msg" == *"$4"* ) ]]; then
        echo "PASS  $1 (restarts=$n, alert=$lvl)"
    else
        echo "FAIL  $1: restarts=$n (want $2), alert=$lvl (want $3${4:+, msg~'$4'}) msg='$msg'"
        sed 's/^/      /' "$T/log" | tail -8; FAILS=$((FAILS+1))
    fi
}

scenario healthy ok ok busy 0 12;                     expect "healthy capture: no restart"                0 ok "healthy"
scenario wedge wedge ok busy 1 14;                    expect "ATEM audio wedge -> 1 restart, then warn"    1 warn "auto-restarted"
echo wedge > "$T/pcm_mode"
scenario blip ok ok busy 0 1;  # (reset) then a single bad poll:
echo wedge > "$T/pcm_mode"; spawn busy; pcm_gen & PG=$!; prog_gen & RG=$!
PATH="$T/bin:$PATH" FFMPEG_CAPTURE_WATCH_POLL_SEC=1 FFMPEG_CAPTURE_WATCH_SAMPLE_SEC=2 FFMPEG_CAPTURE_WATCH_GRACE_SEC=0 \
  FFMPEG_CAPTURE_WATCH_PCM_STATUS="$T/pcm" FFMPEG_CAPTURE_WATCH_PROGRESS_LOG="$T/prog" FFMPEG_CAPTURE_WATCH_ALERT_FILE="$T/alert.json" \
  FFMPEG_CAPTURE_WATCH_STATE_DIR="$T/state" bash "$SCRIPT" > "$T/log" 2>&1 & WP=$!
sleep 3.5; echo ok > "$T/pcm_mode"; sleep 9; kill $WP $PG $RG 2>/dev/null; wait $WP $PG $RG 2>/dev/null
expect "single bad audio poll is tolerated"          0 ok

# journal-only: PCM looks fine but ffmpeg logs xruns every window
scenario jx ok ok busy 0 0
printf 'ALSA buffer xrun.\nALSA buffer xrun.\nALSA buffer xrun.\n' > "$T/journal"
echo ok > "$T/pcm_mode"; echo ok > "$T/prog_mode"; echo 1 > "$T/fix_on_restart"; : > "$T/restarts"; spawn busy
pcm_gen & PG=$!; prog_gen & RG=$!
PATH="$T/bin:$PATH" FFMPEG_CAPTURE_WATCH_POLL_SEC=1 FFMPEG_CAPTURE_WATCH_SAMPLE_SEC=2 FFMPEG_CAPTURE_WATCH_GRACE_SEC=0 \
  FFMPEG_CAPTURE_WATCH_PCM_STATUS="$T/pcm" FFMPEG_CAPTURE_WATCH_PROGRESS_LOG="$T/prog" FFMPEG_CAPTURE_WATCH_ALERT_FILE="$T/alert.json" \
  FFMPEG_CAPTURE_WATCH_STATE_DIR="$T/state" bash "$SCRIPT" > "$T/log" 2>&1 & WP=$!
sleep 10; kill $WP $PG $RG 2>/dev/null; wait $WP $PG $RG 2>/dev/null
expect "xruns in log (PCM ok) -> restart"           1 warn

scenario stall ok stall busy 1 14;                    expect "encoder output stalled -> restart"          1 warn "stalled"
scenario never ok never busy 1 12;                   expect "no progress ever written -> restart"        1 warn "no progress"
scenario dup ok dup busy 1 12;                        expect "frozen video (50% dups) -> restart"         1 warn "duplicated"
scenario cpu ok ok sleepy 0 8;                        expect "CPU stall (sleepy ffmpeg) -> restart"       1 warn "CPU"
scenario notyet ok stall notyet 0 9;                  expect "start script still waiting: hands off"      0 ok "starting"
scenario nocard missing ok busy 0 9;                  expect "ATEM audio card absent, video ok: no restart" 0 ok "healthy"
scenario debounce wedge ok busy 0 22;                 expect "fault persists after restart: debounced, red" 1 fail
now=$(date +%s); PRESEED="$((now-100)) $((now-200)) $((now-300)) $((now-400))"
scenario capped wedge ok busy 0 10;                   expect "4 restarts this hour: capped, red, no restart" 0 fail "limit"
PRESEED=""
scenario disabled wedge ok busy 0 10 FFMPEG_CAPTURE_WATCH_DISABLE=1; expect "DISABLE=1: alert only"  0 fail "OFF"

echo; if (( FAILS )); then echo "=== $FAILS failed ==="; exit 1; else echo "=== all passed ==="; fi
