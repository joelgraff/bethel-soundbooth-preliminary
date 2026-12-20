#!/usr/bin/env bash
# Hermetic test of wan-watch.sh (internet diagnostics when the stream fails).
# ping / ip / mtr are stubs on PATH; a host is "down" while ${T}/down/<host> exists. The web check
# uses localhost ports (a python listener = works, a closed port = fails). Nothing goes on the network.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="${REPO}/audio-routing/scripts/wan-watch.sh"
T="$(mktemp -d)"
LISTENER=""
cleanup() { [[ -n "$LISTENER" ]] && kill "$LISTENER" 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$T/bin" "$T/down" "$T/state"
export STUB_DOWN="$T/down"

cat > "$T/bin/ping" <<'EOF'
#!/usr/bin/env bash
host="${!#}"; echo "$host" >> "${STUB_DOWN}/../ping-calls"
[[ -e "${STUB_DOWN}/${host}" ]] && exit 1; exit 0
EOF
cat > "$T/bin/ip" <<'EOF'
#!/usr/bin/env bash
echo "default via 10.9.9.1 dev eth0 proto static"
EOF
cat > "$T/bin/mtr" <<'EOF'
#!/usr/bin/env bash
cat <<R
Start: 2026-12-20T12:00:00-0600
HOST: booth                  Loss%   Snt   Last   Avg  Best  Wrst StDev
  1.|-- 10.9.9.1              0.0%     5    0.2   0.2   0.2   0.2   0.0
  2.|-- 203.0.113.7           0.0%     5    9.0   9.0   9.0   9.0   0.0
  3.|-- ???                  100.0     5    0.0   0.0   0.0   0.0   0.0
  4.|-- 1.1.1.1               0.0%     5   19.0  19.0  19.0  19.0   0.0
R
EOF
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"

# Fast settings: 0.2 s rounds, short windows (deadlines are whole seconds), outages capped at 3 s.
export WAN_WATCH_TEST=1 WAN_WATCH_INTERVAL_SEC=0.2 WAN_WATCH_DIAG_SEC=1.2 WAN_WATCH_DIAG_MAX_SEC=3 \
       WAN_WATCH_MAX_PER_DAY=4 WAN_WATCH_TRACE_GAP_SEC=0
export WAN_WATCH_STATE_DIR="$T/state" WAN_WATCH_HOSTS="1.1.1.1 8.8.8.8"
CLOSED="127.0.0.1:9"                      # nothing listens: web check fails
export WAN_WATCH_TCP="$CLOSED"

pass=0; fail=0
check() { local n="$1"; shift; if "$@"; then echo "  ok   - $n"; pass=$((pass+1)); else echo "  FAIL - $n"; fail=$((fail+1)); fi; }
has()   { grep -qF -- "$2" "$1"; }
hasnt() { ! grep -qF -- "$2" "$1"; }
down()  { rm -f "$T/down/"*; for h in "$@"; do : > "$T/down/$h"; done; }
diag()  { rm -f "$T/state/wan-watch.deadline"; bash "$SCRIPT" --diagnose > "$T/out" 2>&1; }

echo "== all up"
down
diag
check "all up: no DOWN logged"                hasnt "$T/out" "DOWN"
check "all up: summary 0 outages"             has "$T/out" "diagnostics done: 0 outage(s)"
check "all up: path trace logged"             has "$T/out" "path: 2.|-- 203.0.113.7"
check "all up: next hop learned from trace"   test "$(cat "$T/state/wan-next-hop")" = "203.0.113.7"
check "all up: router not pinged (internet answered)" hasnt "$T/ping-calls" "10.9.9.1"

echo "== internet down, next hop answering"
down 1.1.1.1 8.8.8.8
: > "$T/ping-calls"
diag
check "beyond hop: DOWN line (alert-compatible)" has "$T/out" "] internet DOWN (router 10.9.9.1 OK; next hop 203.0.113.7 answering): beyond the first ISP hop"
check "beyond hop: window extended, then capped"  has "$T/out" "internet STILL DOWN after"
check "beyond hop: cap is a hard stop (3 s / 0.2 s = 15 rounds, +2 slack)" bash -c '[[ $(grep -cx "1.1.1.1" "$1") -le 17 ]]' _ "$T/ping-calls"

echo "== internet and next hop down"
down 1.1.1.1 8.8.8.8 203.0.113.7
diag
check "modem/line: DOWN line"                 has "$T/out" "next hop 203.0.113.7 not answering): router WAN / modem / cable line"

echo "== outage that ends inside the window"
down 1.1.1.1 8.8.8.8
( sleep 0.9; rm -f "$T/down/"* ) &
diag
check "recovers: back after N s"              has "$T/out" "internet back after"
check "recovers: summary 1 outage"            has "$T/out" "diagnostics done: 1 outage(s)"

echo "== router down"
down 1.1.1.1 8.8.8.8 10.9.9.1 203.0.113.7
diag
check "router: DOWN line (alert-compatible)"  has "$T/out" "] router DOWN (10.9.9.1): cable / switch / router"

echo "== pings lost but the web works"
python3 -c 'import socket,sys,time
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1",0)); s.listen(50)
print(s.getsockname()[1], flush=True)
while True:
    c,_=s.accept(); c.close()' > "$T/port" &
LISTENER=$!
for _ in $(seq 50); do [[ -s "$T/port" ]] && break; sleep 0.05; done
WAN_WATCH_TCP="127.0.0.1:$(cat "$T/port")"
export WAN_WATCH_TCP
down 1.1.1.1 8.8.8.8
diag
check "icmp only: noted"                      has "$T/out" "pings lost but a web connection"
check "icmp only: not an outage"              hasnt "$T/out" "DOWN"
export WAN_WATCH_TCP="$CLOSED"

echo "== limits"
down
: > "$T/ping-calls"; diag
check "one round = one ping when the internet answers" bash -c '! grep -q 8.8.8.8 "$1"' _ "$T/ping-calls"
rm -f "$T/state/wan-watch.last-trace"
WAN_WATCH_TRACE_GAP_SEC=1800 bash "$SCRIPT" --diagnose > "$T/out" 2>&1
check "trace: first window traces"            has "$T/out" "path: 2.|-- 203.0.113.7"
WAN_WATCH_TRACE_GAP_SEC=1800 bash "$SCRIPT" --diagnose > "$T/out" 2>&1
check "trace: second within 30 min is skipped" has "$T/out" "path: not traced (last trace 0 min ago"
check "trace: skipped window traced nothing"  hasnt "$T/out" "path: 2.|--"
# Policy clamps: without WAN_WATCH_TEST, overrides can only make it quieter.
out="$(env -u WAN_WATCH_TEST WAN_WATCH_INTERVAL_SEC=2 WAN_WATCH_DIAG_MAX_SEC=7200 WAN_WATCH_MAX_PER_DAY=50 \
       WAN_WATCH_LOG_CMD="true" timeout 5 bash "$SCRIPT" 2>&1)"
check "clamp: interval at least 10 s"         grep -q "one check per 10s" <<<"$out"
check "clamp: window at most 15 min"          grep -q "at most 15 min" <<<"$out"
check "clamp: at most 4 a day"                grep -q "4 a day" <<<"$out"

echo "== idle until the stream fails (journal follower)"
down
: > "$T/ping-calls"
cat > "$T/feed.sh" <<'EOF'
sleep 0.6
echo "ffmpeg-srt-relay.service: Main process exited, code=exited, status=251/n/a"
echo "ffmpeg-srt-relay.service: Failed with result 'exit-code'."
sleep 0.5
echo "[ffmpeg-srt-watch 09:41:12] SRT hang/failure detected — restarting ffmpeg-srt-relay (x)"
sleep 5
EOF
WAN_WATCH_DIAG_SEC=3 WAN_WATCH_LOG_CMD="bash $T/feed.sh" timeout 8 bash "$SCRIPT" > "$T/out" 2>&1
check "idle: says no routine checks"          has "$T/out" "idle: no routine checks"
check "trigger: diagnostics on relay failure" has "$T/out" "diagnostics (stream failed)"
check "trigger: second failure extends, no second window" has "$T/out" "stream failed again: diagnostics extended"
check "trigger: exactly one window"           test "$(grep -c 'diagnostics (stream failed)' "$T/out")" -eq 1
check "trigger: window finished"              has "$T/out" "diagnostics done: 0 outage(s)"

echo "== daily limit"
rm -f "$T/state/wan-watch.runs"; now=$(date +%s)
printf '%s\n' $((now - 90000)) $((now - 600)) $((now - 500)) $((now - 400)) $((now - 300)) > "$T/state/wan-watch.runs"
printf 'echo "ffmpeg-srt-relay.service: Failed with result x"\nsleep 0.3\necho "ffmpeg-srt-relay.service: Failed with result x"\nsleep 1\n' > "$T/feed.sh"
: > "$T/ping-calls"
WAN_WATCH_LOG_CMD="bash $T/feed.sh" timeout 4 bash "$SCRIPT" > "$T/out" 2>&1
check "limit: 4 in 24 h -> no diagnostics"    has "$T/out" "no diagnostics (limit of 4 a day reached)"
check "limit: logged once, not per failure"   test "$(grep -c "limit of 4" "$T/out")" -eq 1
check "limit: nothing pinged"                 test ! -s "$T/ping-calls"
check "limit: entries older than 24 h pruned" test "$(wc -l < "$T/state/wan-watch.runs")" -eq 4
rm -f "$T/state/wan-watch.runs"

: > "$T/ping-calls"
printf 'sleep 2\n' > "$T/feed.sh"
WAN_WATCH_LOG_CMD="bash $T/feed.sh" timeout 4 bash "$SCRIPT" > "$T/out" 2>&1
check "idle: no pings without a stream failure" test ! -s "$T/ping-calls"

echo; echo "=== $((pass + fail)) checks, ${fail} failed ==="
(( fail == 0 ))
