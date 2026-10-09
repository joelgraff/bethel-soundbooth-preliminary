#!/bin/bash
# Launch a command once the internet is actually reachable (not just "link up").
#
# Why: on this box network-online.target is reached ~4 s after boot (link + DHCP) but
# NetworkManager only reports CONNECTED_GLOBAL ~30 s later (2026-10-09: 15:33:34 vs
# 15:34:06), and GNOME 50 ignores X-GNOME-Autostart-Delay (everything started in the
# same second). Apps that need the internet (Spotify, the browser's Subsplash tabs)
# otherwise start offline and sit broken.
#
# Usage: wait-for-network.sh [--timeout SEC] [--delay SEC] COMMAND [ARGS...]
#   --timeout  max wait for connectivity (default 240); the command starts anyway after
#              that, so an offline booth still comes up
#   --delay    extra seconds to wait after connectivity (default 0)
set -uo pipefail

TIMEOUT=240
DELAY=0
while [[ "${1:-}" == --* ]]; do
    case "$1" in
        --timeout) TIMEOUT="${2:?}"; shift 2 ;;
        --delay)   DELAY="${2:?}";   shift 2 ;;
        *) break ;;
    esac
done
[[ $# -ge 1 ]] || { echo "usage: $0 [--timeout SEC] [--delay SEC] COMMAND [ARGS...]" >&2; exit 2; }

online() {
    if command -v nmcli >/dev/null 2>&1; then
        [[ "$(nmcli -g CONNECTIVITY general 2>/dev/null)" == "full" ]] && return 0
    fi
    # NetworkManager's check can be disabled/behind a proxy: fall back to a real request.
    curl -s -o /dev/null -m 4 https://claude.ai 2>/dev/null
}

# $SECONDS (monotonic): the wall clock can step at boot when NTP corrects a wrong RTC
# (2026-10-09, after a BIOS update the RTC was ~5 min behind and the logged wait read 334 s).
SECONDS=0
until online; do
    if (( SECONDS >= TIMEOUT )); then
        echo "wait-for-network: still offline after ${TIMEOUT}s; starting $1 anyway" >&2
        break
    fi
    sleep 2
done
waited=$SECONDS
(( DELAY > 0 )) && sleep "$DELAY"
echo "wait-for-network: online after ${waited}s (+${DELAY}s delay); starting $*" >&2
exec "$@"
