#!/bin/bash
# kiosk-admin.sh — leave the kiosk for the admin login. Sway runs it on Ctrl+Alt+Shift+A (kiosk Sway config).
# It ends the kiosk session; greetd then shows its login screen (admin-greeter.sh), where Joel logs in as
# `mediaroom` and picks the Ubuntu (GNOME) desktop. Nobody logging in within a few minutes returns to the kiosk.
touch "${XDG_RUNTIME_DIR:-/tmp}/mediaroom-admin"   # tells kiosk-session.sh not to restart Sway
logger -t kiosk-admin "admin key pressed: ending the kiosk session for the admin login"
exec swaymsg exit
