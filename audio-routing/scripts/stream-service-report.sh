#!/bin/bash
# Facts for the step-2 go/no-go after a service: stream window, restarts/errors/drops in the journals,
# CPU summary, ATEM recording state. Arg 1: ISO time the stream went live. Output is plain text;
# viewer buffering reports and upload headroom still need a human / a speed test.
SINCE="${1:-$(date +%Y-%m-%d) 00:00}"
echo "== Service report (stream live since $SINCE; generated $(date '+%F %T'))"
for u in ffmpeg-srt-relay ffmpeg-capture ffmpeg-display; do
    echo "-- $u: starts=$(journalctl --user -u $u --since "$SINCE" --no-pager | grep -c 'Started ') stops=$(journalctl --user -u $u --since "$SINCE" --no-pager | grep -c 'Stopped ')"
    journalctl --user -u $u --since "$SINCE" --no-pager | grep -iE "error|drop|reconnect|queue|fail|timeout" | grep -viE "onfail|loglevel" | tail -8 | cut -c1-220
done
echo "-- CPU (this run's samples):"
python3 -I - <<'P'
import csv,glob,os,statistics
f=sorted(glob.glob(os.path.expanduser("~/.local/state/soundbooth/cpu-sample-*.csv")))[-1]
r=[x for x in csv.DictReader(open(f)) if x["relay_active"]=="active"]
c=[float(x["capture_cpu_pct"]) for x in r if x["capture_cpu_pct"]]
i=[float(x["cpu_idle_pct"]) for x in r if x["cpu_idle_pct"]]
sp=[float(x["ff_speed"]) for x in r if x.get("ff_speed") not in (None,"","N/A")]
dr=[int(x["ff_drop_frames"]) for x in r if (x.get("ff_drop_frames") or "").isdigit()]
if sp: print(f"   encoder speed min={min(sp):.2f}x avg={statistics.mean(sp):.2f}x  dropped frames={max(dr) if dr else '?'} (cumulative at end)  -- speed<1.0x or drops = encoder starved")
if c: print(f"   live samples={len(r)} (~{len(r)*0.5:.0f} min) capture CPU avg={statistics.mean(c):.0f}% max={max(c):.0f}%  min idle={min(i) if i else '?'}%  (warn threshold 700%)")
else: print("   no live samples")
P
echo "-- ATEM recording:"; ~/bin/atem-record.py status 2>&1 | grep -E '"recording"|"filename"|"disk"|"disk_hours_left"|not reachable'
echo "-- health:"; ~/bin/soundbooth-health.sh 2>&1 | grep -E "FAIL|WARN" | head -8
