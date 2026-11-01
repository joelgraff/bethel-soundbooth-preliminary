#!/bin/bash
# Files overlay (right slot, over the widgets). Thin wrapper: see sway-slot.sh. --no-switch parks it at login.
exec "$HOME/bin/sway-slot.sh" files "$([[ "${1:-}" == --no-switch ]] && echo --park)"
