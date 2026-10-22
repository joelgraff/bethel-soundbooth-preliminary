#!/bin/bash
# Confirm, then end the Sway session (back to the GDM login screen). The bar's "Logout" button.
zenity --question --title="Log out" --text="Log out of Sway?\n\nThis closes all booth apps." \
    --ok-label="Log out" --cancel-label="Cancel" --width=320 || exit 0
exec swaymsg exit
