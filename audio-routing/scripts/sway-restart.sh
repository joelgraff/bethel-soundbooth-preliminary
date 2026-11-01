#!/bin/bash
# Confirm, then reboot the computer. The bar's "Restart" button.
zenity --question --title="Restart" --text="Restart the computer?\n\nThis closes all booth apps and reboots the PC." \
    --ok-label="Restart" --cancel-label="Cancel" --width=320 || exit 0
exec systemctl reboot
