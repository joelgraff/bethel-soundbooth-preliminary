#!/usr/bin/env bash
# Hermetic test of livestream-autostart.sh: the scheduled start must not depend on the camera
# (operator decision 2026-12-22). systemctl / systemd-run / ping / ffmpeg are stubs on PATH and HOME is
# a temp dir, so nothing real is started or probed. Safe any time, even live.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="${REPO}/audio-routing/scripts/livestream-autostart.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" STUB="$T"
mkdir -p "$HOME/bin" "$HOME/.config/soundbooth" "$T/bin"
echo 'CAMERA_NETWORK_IP=192.0.2.1' > "$HOME/.config/soundbooth/camera.conf"

cat > "$T/bin/systemctl" <<'S'
#!/usr/bin/env bash
[[ "$*" == *"is-active"*"ffmpeg-srt-relay.service"* ]] && exit "$(cat "$STUB/relay_rc")"
exit 0
S
for c in ping ffmpeg; do printf '#!/usr/bin/env bash\necho %s >> "$STUB/probes"\nexit 1\n' "$c" > "$T/bin/$c"; done
printf '#!/usr/bin/env bash\nexit 0\n' > "$T/bin/systemd-run"
printf '#!/usr/bin/env bash\necho start >> "$STUB/starts"\nexit "$(cat "$STUB/start_rc")"\n' > "$HOME/bin/start-live-stream.sh"
chmod +x "$T/bin/"* "$HOME/bin/"*
export PATH="$T/bin:$PATH"

pass=0; fail=0
check() { if eval "$2"; then echo "  ok   $1"; pass=$((pass+1)); else echo "  FAIL $1"; echo "$out" | sed 's/^/       /'; fail=$((fail+1)); fi; }
run() {  # relay_rc start_rc [ENV=..]
    echo "$1" > "$T/relay_rc"; echo "$2" > "$T/start_rc"; shift 2
    rm -f "$T/starts" "$T/probes"
    out=$(env "$@" timeout 10 "$SCRIPT" 2>&1); rc=$?
}
started() { [[ -f "$T/starts" && $(wc -l < "$T/starts") == 1 ]]; }

echo "== livestream-autostart: camera dead (ping and frame pull both fail)"
run 3 0
check "starts the stream at once"            'started && [[ $rc == 0 ]]'
check "never probes the camera"              '[[ ! -e "$T/probes" ]]'
check "logs the lines booth-alert-watch reads" '[[ "$out" == *"starting livestream via start-live-stream.sh"* && "$out" == *"livestream started OK"* ]]'
run 3 0 LIVESTREAM_AUTOSTART_REQUIRE_CAMERA=1
check "old REQUIRE_CAMERA=1 can't bring the wait back" 'started'
echo "== other paths"
run 0 0
check "already live -> no second start"      '! started && [[ $rc == 0 ]]'
run 3 0 LIVESTREAM_AUTOSTART_DISABLE=1
check "DISABLE=1 in the environment -> no start" '! started'
echo 'LIVESTREAM_AUTOSTART_DISABLE=1' > "$HOME/.config/soundbooth/livestream-schedule.conf"
run 3 0
check "DISABLE=1 in the conf -> no start"    '! started'
run 3 0 LIVESTREAM_AUTOSTART_DISABLE=0
check "environment beats the conf"           'started'
rm "$HOME/.config/soundbooth/livestream-schedule.conf"
run 3 1
check "failed start -> ERROR line, exit 0"   '[[ "$out" == *"ERROR: start-live-stream.sh failed (exit 1)"* && $rc == 0 ]]'

echo; echo "passed=$pass failed=$fail"
(( fail == 0 ))
