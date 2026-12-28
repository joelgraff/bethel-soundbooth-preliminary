#!/bin/bash
# Open Spotify for Creators (the podcast upload page) in its own Vivaldi app window, in the MIDDLE column of the
# booth workspace on DP-1 (x 1640..2500, full height), so the podcast editor (left) and Nautilus / this window's
# file chooser (right) are all visible at once for copy/paste and uploading.
#
# Uses the default Vivaldi profile (no --user-data-dir), so the Spotify login the booth browser already has is shared.
# If the window is already open it is just raised and put back in place (no second copy).
# The podcast editor's "Open Spotify for Creators" button runs this (POST /api/podcast/open-spotify).
#
# Tunables (env): SPOTIFY_CREATORS_URL, BOOTH_CREATORS_X (1640), BOOTH_CREATORS_W (860), BOOTH_CREATORS_H (1404).
# The window is positioned here with swaymsg, not by a Sway rule, so ~/.config/sway/config is untouched.
set -u
URL="${SPOTIFY_CREATORS_URL:-https://creators.spotify.com/pod/dashboard/episodes}"
X="${BOOTH_CREATORS_X:-1640}"; W="${BOOTH_CREATORS_W:-860}"; H="${BOOTH_CREATORS_H:-1404}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
export SWAYSOCK="${SWAYSOCK:-$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*.sock 2>/dev/null | head -1)}"
SEL='[app_id="^vivaldi-creators\.spotify\.com.*"]'

place() {
    # move to the booth workspace, float, size and position (y 0: Vivaldi app windows carry their own 36 px title bar
    # offset, see the booth layout notes), then raise
    swaymsg "$SEL move container to workspace booth, floating enable, resize set $W $H, move position $X 0, focus" >/dev/null 2>&1
}

if swaymsg -t get_tree 2>/dev/null | grep -q '"app_id": "vivaldi-creators.spotify.com'; then
    place; echo "already open: raised"; exit 0
fi
nohup /usr/bin/vivaldi-stable --app="$URL" >/dev/null 2>&1 &
for _ in $(seq 1 60); do      # up to ~15 s for the window to appear
    sleep 0.25
    if swaymsg -t get_tree 2>/dev/null | grep -q '"app_id": "vivaldi-creators.spotify.com'; then
        sleep 0.5; place; echo "opened"; exit 0
    fi
done
echo "the window did not appear within 15 s" >&2; exit 1
