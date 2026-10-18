#!/bin/bash
# Switch to the `files` workspace on DP-1, opening a Nautilus window there only if none exists.
# Bound to Super+4 in audio-routing/sway/config; also run at login so the bar shows a "files" button.
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || exit 1
if ! swaymsg -t get_tree -r | grep -q '"app_id": *"org.gnome.Nautilus"'; then
    nohup nautilus --new-window "$HOME" >/dev/null 2>&1 &
    for _ in $(seq 1 20); do
        swaymsg -t get_tree -r | grep -q '"app_id": *"org.gnome.Nautilus"' && break
        sleep 0.25
    done
fi
[[ "${1:-}" == "--no-switch" ]] || swaymsg workspace files >/dev/null
