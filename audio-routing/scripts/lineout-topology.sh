#!/bin/bash
# lineout-topology.sh — check (and optionally repair) the wiring of the FOH line-out loopback.
#
# WHY THIS EXISTS
# Board channel 21 is a BALANCED input: it hears (tip − ring) = (left wire − right wire). The PC's
# analog line-out must therefore carry ONE mono sum (L+R) on the LEFT wire and nothing on the right.
# If both wires carry the stereo pair, channel 21 hears L−R and every centre-panned sound — speech,
# lead vocals — cancels out (2026-11-22: a RightNow Media video played music with no speech). If both
# wires carry the same mono signal, channel 21 hears nothing at all.
#
# PipeWire 1.6.2 (upgraded 2026-10-04) silently ignored the loopback's "[FL] only" setting and wired
# it stereo-through for seven weeks. So the wiring is now verified, not assumed:
#   - start-lineout-fallback.sh runs this with --fix every 30 s (live guard),
#   - soundbooth-health.sh runs it read-only,
#   - audio-routing/tests/lineout-mono-test.sh measures the actual audio in a private PipeWire.
#
# Correct wiring (what this checks, from `pw-link -l`):
#   playback node  output.<NAME>:<one port>  ->  <SINK>:playback_FL   (and NOTHING to any other sink port)
#   capture node   input.<NAME>:*            <-  <SOURCE>:monitor_FL AND <SOURCE>:monitor_FR  (summed)
#
# Usage: lineout-topology.sh [--fix] [--quiet]
#   exit 0 = correct, 1 = wrong (after --fix: still wrong, or was wrong and got fixed -> see output),
#   2 = loopback not running / pw-link unavailable.
#   --fix removes links from the loopback's playback node to anything other than <SINK>:playback_FL.
#   It never touches any other node's links.
# Env: LINEOUT_SOURCE (Mixer), LINEOUT_SINK (motherboard analog out), LINEOUT_NODE (FOH-Lineout-Fallback)

set -uo pipefail
SOURCE="${LINEOUT_SOURCE:-Mixer}"
SINK="${LINEOUT_SINK:-alsa_output.pci-0000_09_00.4.analog-stereo}"
NODE="${LINEOUT_NODE:-FOH-Lineout-Fallback}"
FIX=0 QUIET=0
for a in "$@"; do case "$a" in --fix) FIX=1 ;; --quiet) QUIET=1 ;; *) echo "unknown option: $a" >&2; exit 2 ;; esac; done

say() { (( QUIET )) || echo "$*"; }

command -v pw-link >/dev/null 2>&1 || { say "UNKNOWN: pw-link not available"; exit 2; }
links=$(pw-link -l 2>/dev/null) || { say "UNKNOWN: pw-link failed (PipeWire down?)"; exit 2; }

# Flatten into "port<TAB>dir<TAB>peer" rows: dir is -> (out) or <- (in).
rows=$(awk '
    /^[^ \t]/ { port = $0; next }
    /\|->/ { sub(/^[ \t]*\|->[ \t]*/, ""); print port "\t->\t" $0; next }
    /\|<-/ { sub(/^[ \t]*\|<-[ \t]*/, ""); print port "\t<-\t" $0; next }
' <<<"$links")

# Ports come from the full port lists: `pw-link -l` shows only ports that HAVE links, so a stereo
# loopback with its right port unlinked would otherwise look like a correct mono one.
play_ports=$(pw-link -o 2>/dev/null | awk -v p="output.${NODE}:" 'index($0, p) == 1')
cap_ports=$(pw-link -i 2>/dev/null | awk -v p="input.${NODE}:" 'index($0, p) == 1')
if [[ -z "$play_ports" && -z "$cap_ports" ]]; then
    say "UNKNOWN: line-out loopback ($NODE) not running"
    exit 2
fi

problems=()
good_target="${SINK}:playback_FL"

# Playback side: exactly one port, linked to the sink's left leg only.
n_play=$(grep -c . <<<"$play_ports")
(( n_play == 1 )) || problems+=("playback has $n_play ports (want 1 mono port): $(tr '\n' ' ' <<<"$play_ports")")
out_links=$(awk -F'\t' -v p="output.${NODE}:" 'index($1, p) == 1 && $2 == "->" { print $1 "\t" $3 }' <<<"$rows")
bad_links=$(awk -F'\t' -v g="$good_target" '$2 != g' <<<"$out_links" | grep -v '^$' || true)
grep -qF "$good_target" <<<"$out_links" || problems+=("nothing reaches $good_target (line-out left wire silent)")
if [[ -n "$bad_links" ]]; then
    while IFS=$'\t' read -r port peer; do
        [[ -n "$port" ]] || continue
        if (( FIX )) && pw-link -d "$port" "$peer" 2>/dev/null; then
            problems+=("FIXED: removed $port -> $peer")
        else
            problems+=("$port -> $peer (must only feed $good_target)")
        fi
    done <<<"$bad_links"
fi

# Capture side: fed from both sides of the source so the mono sum contains L and R.
in_peers=$(awk -F'\t' -v p="input.${NODE}:" 'index($1, p) == 1 && $2 == "<-" { print $3 }' <<<"$rows")
for side in FL FR; do
    grep -qxF "${SOURCE}:monitor_${side}" <<<"$in_peers" \
        || problems+=("capture not fed from ${SOURCE}:monitor_${side} (that side is missing from the mono sum)")
done

if (( ${#problems[@]} == 0 )); then
    say "OK: mono sum of ${SOURCE} L+R -> ${good_target} only"
    exit 0
fi
# Only fixes and nothing else wrong -> report as fixed but still exit 1 so callers can alert.
say "WRONG: $(printf '%s; ' "${problems[@]}" | sed 's/; $//')"
exit 1
