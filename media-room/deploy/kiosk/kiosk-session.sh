#!/bin/bash
# kiosk-session.sh — the kiosk's whole session. greetd starts it at boot as `kiosk` (initial_session in
# /etc/greetd/config.toml, installed by deploy/setup.sh). It runs Sway, and starts Sway again if it ever exits
# or crashes. To stop the kiosk for maintenance, over SSH: `sudo systemctl stop greetd` (start it to resume).
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway XDG_SESSION_DESKTOP=sway
while :; do
    systemd-cat -t kiosk-sway /usr/bin/sway
    sleep 3
done
