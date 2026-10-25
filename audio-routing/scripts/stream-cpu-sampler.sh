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
# freeshow_cpu_pct / xwayland_cpu_pct / top_other are appended columns (2026-10-25): FreeShow was suspected of
# starving the encoder; top_other = busiest process that is not ffmpeg/freeshow/Xwayland ("name:pct").
[[ -s "$OUT" ]] || echo "time,relay_active,capture_cpu_pct,relay_ffmpeg_cpu_pct,load1,cpu_idle_pct,freeshow_cpu_pct,xwayland_cpu_pct,top_other,ff_speed,ff_drop_frames,ff_dup_frames,ff_fps" > "$OUT"
was_live=0; last_live=0; first_live=""
while (( $(date +%s) < END )); do
    cpid=$(systemctl --user show ffmpeg-capture.service -p MainPID --value)
    rpid=$(systemctl --user show ffmpeg-srt-relay.service -p MainPID --value)
    relay=$(systemctl --user show ffmpeg-srt-relay.service -p ActiveState --value)
    now=$(date +%s)
    if [[ "$relay" == active ]]; then was_live=1; last_live=$now; first_live=${first_live:-$(date +%Y-%m-%dT%H:%M:%S)}; fi
    if (( was_live )) && [[ "$relay" != active ]] && (( now - last_live >= END_GRACE )); then break; fi
    t=$(top -bn2 -d 2 -w 200 | awk '/^top -/{n++} n==2')
    c=$(echo "$t" | awk -v p="$cpid" '$1==p{print $9}')
    r=$(echo "$t" | awk -v p="$rpid" '$1==p && p!=0{print $9}')
    idle=$(top -bn2 -d 1 | awk '/^%Cpu/{v=$8} END{print v}')
    fs=$(echo "$t" | awk '$12=="freeshow"{s+=$9} END{printf "%.0f", s}')
    xw=$(echo "$t" | awk '$12=="Xwayland"{s+=$9} END{printf "%.0f", s}')
    oth=$(echo "$t" | awk -v c="$cpid" -v r="$rpid" '$1~/^[0-9]+$/ && $1!=c && $1!=r && $12!="freeshow" && $12!="Xwayland" && $12!~/^ffmpeg/ && $9+0>m {m=$9+0; n=$12} END{if(n!="") printf "%s:%.0f", n, m}')
    # Latest encoder progress block from start-ffmpeg-capture.sh (cumulative drop/dup frames, speed in "x").
    pg=$(tail -n 40 "${XDG_RUNTIME_DIR:-/tmp}/ffmpeg-capture-progress.log" 2>/dev/null | awk -F= '
        $1=="speed"{sp=$2} $1=="drop_frames"{dr=$2} $1=="dup_frames"{du=$2} $1=="fps"{f=$2}
        END{gsub(/[ x]/,"",sp); printf "%s,%s,%s,%s", sp, dr, du, f}')
    [[ "$pg" == ",,," ]] && pg=""
    echo "$(date +%H:%M:%S),$relay,${c:-},${r:-},$(cut -d' ' -f1 /proc/loadavg),${idle:-},${fs:-},${xw:-},${oth:-},${pg:-,,,}" >> "$OUT"
    sleep 25
done
if [[ -n "$first_live" ]]; then
    ~/bin/stream-service-report.sh "$first_live" > "$STATE/service-report-$(date +%Y%m%d).txt" 2>&1
    python3 ~/bin/stream-metrics-housekeeping.py --now
fi
