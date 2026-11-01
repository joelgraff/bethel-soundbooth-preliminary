#!/bin/bash
# Confirm, then power off the computer. The bar's "Shutdown" button.
zenity --question --title="Shut down" --text="Shut down the computer?\n\nThis closes all booth apps and turns the PC off." \
    --ok-label="Shut down" --cancel-label="Cancel" --width=320 || exit 0
exec systemctl poweroff
