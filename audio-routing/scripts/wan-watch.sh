#!/usr/bin/env bash
# Log every internet / router outage with its start time and length, so the next stream drop can be
# timed and placed (2026-11-15: the SRT link to Subsplash dropped twice at 10:35/10:36 during an
# internet-side outage; the only evidence was Tailscale's connection resets).
#
# Every WAN_WATCH_INTERVAL_SEC (default 2) it pings the default gateway (the router) and two public
# hosts. Logs only state changes, to the journal:
#   internet DOWN (router OK)   -> the router answers but the internet doesn't: ISP / router WAN side
#   router DOWN                 -> the booth can't reach its own router: cable / switch / router
#   ... back after N s
# Read it with: journalctl --user -u wan-watch
#
# Overrides: WAN_WATCH_INTERVAL_SEC, WAN_WATCH_HOSTS ("1.1.1.1 8.8.8.8"), WAN_WATCH_FAILS (consecutive
# failed rounds before calling it down, default 2 = ~4 s, so one lost ping isn't logged as an outage).

set -uo pipefail

INTERVAL="${WAN_WATCH_INTERVAL_SEC:-2}"
HOSTS="${WAN_WATCH_HOSTS:-1.1.1.1 8.8.8.8}"
FAILS_NEEDED="${WAN_WATCH_FAILS:-2}"

log() { echo "[wan-watch $(date +%T)] $*"; }
up() { ping -n -q -c 1 -W 1 "$1" >/dev/null 2>&1; }

state=up; since=0; fails=0
log "watching router + internet (${HOSTS}) every ${INTERVAL}s"
while true; do
    gw="$(ip -4 route show default 2>/dev/null | awk '{print $3; exit}')"
    net=down
    for h in $HOSTS; do if up "$h"; then net=up; break; fi; done
    if [[ $net == up ]]; then
        now=up
    elif [[ -n "$gw" ]] && up "$gw"; then
        now=internet
    else
        now=router
    fi

    if [[ $now == up ]]; then
        fails=0
        if [[ $state != up ]]; then
            log "${state} back after $(( $(date +%s) - since )) s"
            state=up
        fi
    else
        fails=$((fails + 1))
        if [[ $state == up && $fails -ge $FAILS_NEEDED ]]; then
            since=$(( $(date +%s) - (fails - 1) * INTERVAL ))
            state=$now
            if [[ $now == internet ]]; then log "internet DOWN (router ${gw} OK): ISP / router WAN side"
            else log "router DOWN (${gw:-no default route}): cable / switch / router"; fi
        fi
    fi
    sleep "$INTERVAL"
done
