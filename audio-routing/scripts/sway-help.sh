#!/bin/bash
# Show the Sway key list (docs/sway-keys.md) in a floating window. Bar "Help" button and Super+H.
f="$HOME/soundbooth-project/docs/sway-keys.md"
exec zenity --text-info --title="Soundbooth Help" --width=900 --height=700 --font="monospace 12" --filename="$f"
