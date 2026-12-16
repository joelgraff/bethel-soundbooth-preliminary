#!/bin/bash
# admin-greeter.sh — the login screen greetd shows when the kiosk session ends (the admin key, Ctrl+Alt+Shift+A).
# Runs as greetd's `_greetd` account (default_session in /etc/greetd/config.toml).
#   - Log in as `mediaroom` with its password: the Ubuntu (GNOME) desktop. It is the only session offered
#     (admin-sessions/ holds just ubuntu.desktop; the full list put Sway first, which `mediaroom` has no setup for).
#   - If nobody logs in within ADMIN_GREETER_TIMEOUT seconds (default 180), the kiosk comes back
#     (return-to-kiosk; /etc/sudoers.d/91-mediaroom-greeter allows `_greetd` exactly that one command).
# Leaving GNOME: "Return to kiosk" in the app grid, or log out and wait.
TIMEOUT="${ADMIN_GREETER_TIMEOUT:-180}"
timeout --foreground "$TIMEOUT" /usr/bin/tuigreet --time --asterisks --remember --remember-user-session \
    --sessions /usr/local/share/mediaroom/admin-sessions --window-padding 2 \
    --greeting "Media Room admin: log in as mediaroom for the desktop. Back to the kiosk in $((TIMEOUT / 60)) min if nobody logs in."
rc=$?
if [[ $rc -eq 124 ]]; then
    logger -t admin-greeter "no login in $TIMEOUT s: back to the kiosk"
    exec sudo -n /usr/local/sbin/return-to-kiosk
fi
exit "$rc"   # 0: someone logged in, greetd starts their session now
