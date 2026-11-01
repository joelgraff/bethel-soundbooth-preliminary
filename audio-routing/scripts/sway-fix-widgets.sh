#!/bin/bash
# Put the floating cockpit widgets back at their fixed DP-1 spots. Sway drags sticky floating windows
# around whenever the usable area changes (waybar restart, swaymsg reload, gaps change).
# Run by sway after (re)load; run by hand (or `sway-fix-widgets.sh 0`) after restarting waybar.
# Coordinates match sway/config.
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || exit 0
sleep "${1:-3}"
for cmd in \
    '[class="SoundboothWidgetCamera"] move absolute position 2512 36' \
    '[class="SoundboothWidgetLivestream"] move absolute position 2980 36' \
    '[class="SoundboothWidgetOps"] move absolute position 2512 796' \
    '[class="SoundboothWidgetHealth"] move absolute position 2512 796' \
    '[class="SoundboothWidgetServices"] move absolute position 2980 936'; do
    swaymsg "$cmd" >/dev/null 2>&1
done
exit 0
sleep "${1:-3}"
swaymsg '[class="SoundboothWidgetCamera"] move absolute position 2512 36;
  [class="SoundboothWidgetLivestream"] move absolute position 2980 36;
  [class="SoundboothWidgetOps"] move absolute position 2512 796;
  [class="SoundboothWidgetHealth"] move absolute position 2512 796;
  [class="SoundboothWidgetServices"] move absolute position 2980 936' >/dev/null 2>&1
exit 0
