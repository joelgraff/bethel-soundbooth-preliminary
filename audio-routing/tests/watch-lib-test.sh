#!/bin/bash
# Unit test for scripts/soundbooth-watch-lib.sh — the restart counting every watchdog's
# "max N restarts per hour" limit relies on. exit 0 = pass.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$HERE/../scripts/soundbooth-watch-lib.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
FAILS=0
eq() { if [[ "$2" == "$3" ]]; then echo "PASS  $1"; else echo "FAIL  $1: got '$2', want '$3'"; FAILS=$((FAILS+1)); fi; }
now=$(date +%s)

eq "missing log counts 0" "$(count_restarts_last_hour "$T/none")" 0
printf '%s\n' $((now-4000)) $((now-3601)) $((now-3599)) $((now-10)) > "$T/a"
eq "only the last hour counts (boundary 3600 s)" "$(count_restarts_last_hour "$T/a")" 2
: > "$T/b"; record_restart "$T/b"; record_restart "$T/b"
eq "record_restart appends now" "$(count_restarts_last_hour "$T/b")" 2
seq $((now-7200)) $((now-7000)) > "$T/c"            # 201 old lines
record_restart "$T/c"
eq "log pruned to 100 lines once over 200" "$(wc -l < "$T/c")" 100
eq "pruning keeps the newest entry" "$(count_restarts_last_hour "$T/c")" 1
printf 'garbage\n\n%s\n' "$now" > "$T/d"
eq "junk lines ignored" "$(count_restarts_last_hour "$T/d")" 1

echo; if (( FAILS )); then echo "=== $FAILS failed ==="; exit 1; else echo "=== all passed ==="; fi
