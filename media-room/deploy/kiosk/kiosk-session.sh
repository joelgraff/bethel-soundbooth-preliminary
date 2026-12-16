#!/bin/bash
# kiosk-session.sh — the kiosk's whole session. greetd starts it at boot as `kiosk` (initial_session in
# /etc/greetd/config.toml, installed by deploy/setup.sh). It runs Sway, and starts Sway again if it ever exits
# or crashes. It ends only when the admin key (Ctrl+Alt+Shift+A, kiosk-admin.sh) asked for the admin login;
# greetd then shows admin-greeter.sh. To stop the kiosk for maintenance, over SSH: `sudo systemctl stop greetd`
# (`sudo return-to-kiosk` to resume; a plain start/restart shows the admin login, see return-to-kiosk).
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway XDG_SESSION_DESKTOP=sway
FLAG="${XDG_RUNTIME_DIR:-/tmp}/mediaroom-admin"
rm -f "$FLAG"

# Leftovers from an earlier kiosk session (its browsers, its panel keeper) outlive it: greetd doesn't kill a
# finished session's processes, and on 2026-12-15 old keepers opened their windows in the new Sway. Kill the
# kiosk's processes that sit in another login session's scope; the user services (user@.service) are left alone.
own=$(grep -o 'session-[^/]*\.scope' /proc/$$/cgroup)
for d in /proc/[0-9]*; do
    [[ -O "$d" ]] || continue
    cg=$(grep -o 'session-[^/]*\.scope' "$d/cgroup" 2>/dev/null) || continue
    [[ -n "$own" && "$cg" != "$own" ]] && kill "${d#/proc/}" 2>/dev/null && echo "killed leftover ${d#/proc/} ($cg)"
done | systemd-cat -t kiosk-session
while :; do
    systemd-cat -t kiosk-sway /usr/bin/sway
    if [[ -e "$FLAG" ]]; then rm -f "$FLAG"; exit 0; fi
    sleep 3
done
