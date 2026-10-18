#!/bin/bash
# Samples ffmpeg-capture / relay CPU + load every ~30 s into ~/.local/state/soundbooth/cpu-sample-YYYYMMDD.csv.
# Ends when the livestream has ended (relay inactive >= END_GRACE s after being live) or at the hard
# stop (arg 1: "HH:MM" today, or a number of seconds; default 4 h from start), then writes a service report and summarizes the raw
# samples (stream-service-report.sh, stream-metrics-housekeeping.py --now). Started by livestream-autostart.sh
# (as the transient unit stream-cpu-sampler.service) or by hand; raw files are pruned by stream-metrics-housekeeping.timer.
STATE=~/.local/state/soundbooth
OUT="${STREAM_SAMPLER_OUT:-$STATE/cpu-sample-$(date +%Y%m%d).csv}"
if [[ "${1:-}" =~ ^[0-9]+$ ]]; then END=$(( $(date +%s) + $1 ))
elif [[ -n "${1:-}" ]]; then END=$(date -d "today $1" +%s)
else END=$(( $(date +%s) + 4 * 3600 )); fi
END_GRACE=300
[[ -s "$OUT" ]] || echo "time,relay_active,capture_cpu_pct,relay_ffmpeg_cpu_pct,load1,cpu_idle_pct" > "$OUT"
was_live=0; last_live=0; first_live=""
while (( $(date +%s) < END )); do
    cpid=$(systemctl --user show ffmpeg-capture.service -p MainPID --value)
    rpid=$(systemctl --user show ffmpeg-srt-relay.service -p MainPID --value)
    relay=$(systemctl --user show ffmpeg-srt-relay.service -p ActiveState --value)
    now=$(date +%s)
    if [[ "$relay" == active ]]; then was_live=1; last_live=$now; first_live=${first_live:-$(date +%Y-%m-%dT%H:%M:%S)}; fi
    if (( was_live )) && [[ "$relay" != active ]] && (( now - last_live >= END_GRACE )); then break; fi
    pids=""; [[ "$cpid" != 0 ]] && pids="$cpid"; [[ "$rpid" != 0 ]] && pids="$pids${pids:+,}$rpid"
    t=$(top -bn2 -d 2 ${pids:+-p $pids} | awk '/^top -/{n++} n==2')
    c=$(echo "$t" | awk -v p="$cpid" '$1==p{print $9}')
    r=$(echo "$t" | awk -v p="$rpid" '$1==p && p!=0{print $9}')
    idle=$(top -bn2 -d 1 | awk '/^%Cpu/{v=$8} END{print v}')
    echo "$(date +%H:%M:%S),$relay,${c:-},${r:-},$(cut -d' ' -f1 /proc/loadavg),${idle:-}" >> "$OUT"
    sleep 25
done
if [[ -n "$first_live" ]]; then
    ~/bin/stream-service-report.sh "$first_live" > "$STATE/service-report-$(date +%Y%m%d).txt" 2>&1
    python3 ~/bin/stream-metrics-housekeeping.py --now
fi
