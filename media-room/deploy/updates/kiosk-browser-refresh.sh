#!/bin/bash
# kiosk-browser-refresh.sh — make the kiosk use a Vivaldi update. An update replaces the program on disk, but the
# kiosk's browsers run for weeks and keep the old version until they restart. If any kiosk browser runs a program
# file that has since been replaced, close it: kiosk-panels.py reopens the page about 2 s later. Otherwise do
# nothing. Runs nightly at 4:20 (mediaroom-browser-refresh.timer), as root.
#
#   kiosk-browser-refresh.sh            close outdated kiosk browsers
#   kiosk-browser-refresh.sh --check    only say whether there are any (exit 1 if so)
set -uo pipefail
KIOSK_USER="${KIOSK_USER:-kiosk}"
old=()
for pid in $(pgrep -u "$KIOSK_USER" -x vivaldi-bin); do
    exe=$(readlink "/proc/$pid/exe" 2>/dev/null) || continue
    [[ "$exe" == *vivaldi-bin*"(deleted)" ]] || continue
    # only the main process of each browser; its helpers (--type=...) close with it
    # (Chromium rewrites a helper's command line with spaces instead of NULs, so match either)
    [[ " $(tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null)" == *" --type="* ]] && continue
    old+=("$pid")
done
if ((${#old[@]} == 0)); then echo "kiosk browsers are current"; exit 0; fi
echo "outdated kiosk browser(s): ${old[*]}"
[[ "${1:-}" == --check ]] && exit 1
kill "${old[@]}" && echo "closed; the panel keeper reopens them on the new version"
