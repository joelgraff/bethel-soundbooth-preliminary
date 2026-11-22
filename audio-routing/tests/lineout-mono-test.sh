#!/bin/bash
# lineout-mono-test.sh — prove the FOH line-out still carries what board channel 21 needs.
#
# Board channel 21 is a balanced input: it hears (left wire − right wire). The line-out must carry the
# mono sum L+R on the left wire and silence on the right (see start-lineout-fallback.sh). A PipeWire
# upgrade broke this silently once (2026-10-04, found 2026-11-22: speech cancelled at the board), so
# this test measures the REAL script's audio after every change and at every boot.
#
# HOW: starts a private PipeWire + WirePlumber + pipewire-pulse on its own socket (no devices: the
# ALSA/Bluetooth/camera monitors are off), with two fake sinks "Mixer" and "test-analog-out". Runs
# start-lineout-fallback.sh against them, plays a test signal into Mixer and records both wires:
#     1 kHz in the centre (L and R) = speech     300 Hz left only     500 Hz right only
# PASS when what channel 21 would hear (left − right) has the centre tone at full level, both side
# tones present at about −6 dB (a true mono sum), the right wire silent, and the wiring check OK.
# Safe while live: it never connects to the session's PipeWire and never touches a sound card.
#
# Usage: lineout-mono-test.sh [--installed] [--lineout FILE] [--keep]
#   --installed     test ~/bin/start-lineout-fallback.sh (what is live) instead of the repo copy
#   --lineout FILE  test this line-out script (e.g. an old commit's copy, to prove the test fails on it)
#   --keep          keep the temp dir (logs, recordings) for inspection
# exit 0 = pass, 1 = fail, 2 = could not run (missing tool, daemon would not start)

set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS="$HERE/../scripts"
KEEP=0 LINEOUT=""
while (( $# )); do
    case "$1" in
        --installed) SCRIPTS="$HOME/bin" ;;
        --lineout) LINEOUT="$(readlink -f "$2")"; shift ;;
        --keep) KEEP=1 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done
LINEOUT="${LINEOUT:-$SCRIPTS/start-lineout-fallback.sh}"
TOPOLOGY="$SCRIPTS/lineout-topology.sh"

for t in pipewire wireplumber pw-loopback pw-play pw-record pw-link pactl ffmpeg python3; do
    command -v "$t" >/dev/null 2>&1 || { echo "SKIP: $t not installed"; exit 2; }
done
[[ -f "$LINEOUT" && -f "$TOPOLOGY" ]] || { echo "SKIP: $LINEOUT or $TOPOLOGY missing"; exit 2; }

# Unix socket paths are limited to 108 bytes, so the runtime dir must be short.
T=$(mktemp -d /tmp/lomt.XXXXXX) || exit 2
chmod 700 "$T"
PIDS=()
cleanup() {
    local p
    for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done   # by PID only: never pkill a pattern
    for p in "${PIDS[@]}"; do wait "$p" 2>/dev/null; done
    if (( KEEP )); then echo "kept: $T"; else rm -rf "$T"; fi
}
trap cleanup EXIT

mkdir -p "$T/rt" "$T/cfg/pipewire" "$T/cfg/wireplumber/wireplumber.conf.d" "$T/state" "$T/data"
chmod 700 "$T/rt"
cat >"$T/cfg/pipewire/pipewire.conf" <<'EOF'
context.properties = { core.daemon = true core.name = pipewire-0 default.clock.rate = 48000 }
context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert support.* = support/libspa-support }
context.modules = [
  { name = libpipewire-module-protocol-native }
  { name = libpipewire-module-metadata }
  { name = libpipewire-module-spa-node-factory }
  { name = libpipewire-module-client-node }
  { name = libpipewire-module-client-device }
  { name = libpipewire-module-access }
  { name = libpipewire-module-adapter }
  { name = libpipewire-module-link-factory }
  { name = libpipewire-module-session-manager }
]
context.objects = [
  { factory = spa-node-factory args = { factory.name = support.node.driver node.name = Dummy-Driver
      node.group = pipewire.dummy priority.driver = 20000 } }
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = Mixer
      media.class = Audio/Sink audio.position = [ FL FR ] monitor.channel-volumes = true } }
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = test-analog-out
      media.class = Audio/Sink audio.position = [ FL FR ] } }
]
EOF
cp /usr/share/pipewire/client.conf "$T/cfg/pipewire/"
# The session's own WirePlumber rules, for fidelity (they only match real devices, which are off here),
# then device monitors and D-Bus integrations off so nothing outside this sandbox is touched.
cp "$HOME"/.config/wireplumber/wireplumber.conf.d/*.conf "$T/cfg/wireplumber/wireplumber.conf.d/" 2>/dev/null
cat >"$T/cfg/wireplumber/wireplumber.conf.d/99-lineout-test-isolated.conf" <<'EOF'
wireplumber.profiles = {
  main = {
    monitor.alsa = disabled
    monitor.alsa-midi = disabled
    monitor.bluez = disabled
    monitor.bluez-midi = disabled
    monitor.v4l2 = disabled
    monitor.libcamera = disabled
    support.reserve-device = disabled
    support.portal-permissionstore = disabled
    support.logind = disabled
    monitor.bluez.seat-monitoring = disabled
  }
}
EOF

# Everything below talks only to the private daemon.
unset PIPEWIRE_REMOTE PULSE_SERVER
export XDG_RUNTIME_DIR="$T/rt" PIPEWIRE_RUNTIME_DIR="$T/rt" PULSE_RUNTIME_PATH="$T/rt/pulse"
export PIPEWIRE_CONFIG_DIR="$T/cfg/pipewire" XDG_CONFIG_HOME="$T/cfg" XDG_STATE_HOME="$T/state" XDG_DATA_HOME="$T/data"
export DBUS_SESSION_BUS_ADDRESS="disabled:" PIPEWIRE_DEBUG=1

pipewire >"$T/pipewire.log" 2>&1 & PIDS+=($!)
for _ in $(seq 50); do [[ -S "$T/rt/pipewire-0" ]] && break; sleep 0.1; done
[[ -S "$T/rt/pipewire-0" ]] || { echo "CANNOT RUN: private pipewire did not start"; tail -5 "$T/pipewire.log"; exit 2; }
wireplumber >"$T/wireplumber.log" 2>&1 & PIDS+=($!)
pipewire -c /usr/share/pipewire/pipewire-pulse.conf >"$T/pulse.log" 2>&1 & PIDS+=($!)
for _ in $(seq 50); do pactl list short sinks 2>/dev/null | grep -q test-analog-out && break; sleep 0.2; done
pactl list short sinks 2>/dev/null | grep -q test-analog-out \
    || { echo "CANNOT RUN: private pulse/wireplumber did not come up"; tail -3 "$T"/*.log; exit 2; }

LINEOUT_SINK=test-analog-out LINEOUT_GUARD_FIRST_SEC=2 LINEOUT_GUARD_SEC=2 \
    bash "$LINEOUT" >"$T/lineout.log" 2>&1 & PIDS+=($!)
for _ in $(seq 40); do pw-link -l 2>/dev/null | grep -q 'output.FOH-Lineout-Fallback' && break; sleep 0.25; done
sleep 1.5   # WirePlumber linking + one guard pass

# 4 s test signal, -30 dBFS per tone (well below clipping with the script's +6 dB makeup gain).
ffmpeg -v error -y -f lavfi -i "sine=f=1000:r=48000:d=4" -f lavfi -i "sine=f=300:r=48000:d=4" \
    -f lavfi -i "sine=f=500:r=48000:d=4" \
    -filter_complex "[0][1][2]amerge=inputs=3,pan=stereo|c0=0.25*c0+0.25*c1|c1=0.25*c0+0.25*c2" \
    -c:a pcm_s16le "$T/signal.wav" || { echo "CANNOT RUN: ffmpeg could not make the test signal"; exit 2; }
pw-record --target test-analog-out -P stream.capture.sink=true --channels 2 --rate 48000 --format s16 \
    "$T/lineout.wav" >/dev/null 2>&1 & REC=$!; PIDS+=($REC)
sleep 0.5
pw-play --target Mixer "$T/signal.wav"
sleep 0.3
kill "$REC" 2>/dev/null; wait "$REC" 2>/dev/null

topo=$(LINEOUT_SINK=test-analog-out bash "$TOPOLOGY" 2>&1); topo_rc=$?

python3 -I - "$T/lineout.wav" "$topo_rc" "$topo" "$(pipewire --version | grep -o 'libpipewire [0-9.]*' | tail -1)" \
    "$(wireplumber --version | grep -o 'libwireplumber [0-9.]*' | tail -1)" <<'EOF'
import sys, wave, array, math
path, topo_rc, topo, pwv, wpv = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4], sys.argv[5]
w = wave.open(path); n = w.getnframes(); ch = w.getnchannels()
d = array.array('h', w.readframes(n))
if ch != 2 or n < 48000 * 2:
    print(f"FAIL: recording unusable ({ch} ch, {n} frames)"); sys.exit(1)
L = [d[i] / 32768 for i in range(0, len(d), 2)][24000:72000]   # 1 s, skipping the first 0.5 s
R = [d[i + 1] / 32768 for i in range(0, len(d), 2)][24000:72000]
D = [a - b for a, b in zip(L, R)]                                   # what balanced ch 21 hears
def level(x, f):
    k = 2 * math.pi * f / 48000
    re = sum(v * math.cos(k * i) for i, v in enumerate(x)); im = sum(v * math.sin(k * i) for i, v in enumerate(x))
    a = 2 * math.hypot(re, im) / len(x)
    return 20 * math.log10(a) if a > 1e-9 else -180.0
rms = lambda x: 20 * math.log10(max(1e-9, math.sqrt(sum(v * v for v in x) / len(x))))
c, l, r = level(D, 1000), level(D, 300), level(D, 500)
right_wire = rms(R)
print(f"{pwv}, {wpv}")
print(f"ch 21 hears: centre {c:6.1f}  left-only {l:6.1f}  right-only {r:6.1f} dBFS;  right wire {right_wire:6.1f} dBFS")
print(f"wiring: {topo}")
fails = []
if c < -45: fails.append(f"centre (speech) missing at ch 21 ({c:.1f} dBFS) - stereo-through or silent line-out")
if right_wire > -80: fails.append(f"right wire not silent ({right_wire:.1f} dBFS)")
if l < c - 10 or r < c - 10: fails.append("a side is missing from the mono sum (left-only or right-only content lost)")
if not (3 <= c - l <= 9 and 3 <= c - r <= 9): fails.append(f"not a mono sum: centre-to-side {c-l:.1f}/{c-r:.1f} dB (want ~6)")
if topo_rc != 0: fails.append("wiring check failed")
if fails:
    print("FAIL: LINE-OUT SELF-TEST FAILED: " + "; ".join(fails)); sys.exit(1)
print("PASS: board ch 21 gets the full mono sum (speech intact), right wire silent")
EOF
rc=$?
if (( rc != 0 )); then
    echo "--- line-out script log:"; grep -v '^\[W\]' "$T/lineout.log" | tail -8
fi
exit $rc
