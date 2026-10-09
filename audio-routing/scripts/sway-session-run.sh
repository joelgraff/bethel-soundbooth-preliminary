#!/bin/bash
# Bracket the Sway session for systemd --user (run once by the Sway config with `exec`):
# hand the session environment to systemd, start sway-session.target (which binds
# graphical-session.target, so the dashboard/preview units come up), then wait for Sway to
# shut down and undo both.
#
# Why the undo matters: soundbooth lingers, so the user manager outlives a logout. If
# graphical-session.target stayed active after leaving Sway, the next GNOME login would refuse to
# start ("A graphical session is already running!") — the 2026-10-04 login loop. `swaymsg -t
# subscribe '["shutdown"]'` returns when Sway exits (or crashes: the IPC connection just closes).
# Verified 2026-10-09 on a throwaway headless Sway with a test target.
VARS="WAYLAND_DISPLAY DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP XDG_SESSION_TYPE"

systemctl --user import-environment $VARS
dbus-update-activation-environment --systemd $VARS
systemctl --user start sway-session.target

swaymsg -t subscribe '["shutdown"]' >/dev/null 2>&1

systemctl --user stop sway-session.target
systemctl --user unset-environment $VARS
