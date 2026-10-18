#!/bin/bash
# One-off (2026-10-18; raw files are summarized+pruned by stream-metrics-housekeeping.py): log ffmpeg-capture / relay CPU + load every 30 s until END, for the step-2 go/no-go.
OUT=~/.local/state/soundbooth/cpu-sample-20261018.csv
END=$(date -d "2026-10-18 12:30" +%s)
echo "time,relay_active,capture_cpu_pct,relay_ffmpeg_cpu_pct,load1,cpu_idle_pct" > "$OUT"
while (( $(date +%s) < END )); do
    cpid=$(systemctl --user show ffmpeg-capture.service -p MainPID --value)
    rpid=$(systemctl --user show ffmpeg-srt-relay.service -p MainPID --value)
    relay=$(systemctl --user show ffmpeg-srt-relay.service -p ActiveState --value)
    pids=""; [[ "$cpid" != 0 ]] && pids="$cpid"; [[ "$rpid" != 0 ]] && pids="$pids${pids:+,}$rpid"
    t=$(top -bn2 -d 2 ${pids:+-p $pids} | awk '/^top -/{n++} n==2')
    c=$(echo "$t" | awk -v p="$cpid" '$1==p{print $9}')
    r=$(echo "$t" | awk -v p="$rpid" '$1==p && p!=0{print $9}')
    idle=$(top -bn2 -d 1 | awk '/^%Cpu/{v=$8} END{print v}')
    echo "$(date +%H:%M:%S),$relay,${c:-},${r:-},$(cut -d' ' -f1 /proc/loadavg),${idle:-}" >> "$OUT"
    sleep 25
done
