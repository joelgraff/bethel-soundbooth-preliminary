#!/bin/bash
# Claude overlay (middle slot, over Spotify). Thin wrapper: see sway-slot.sh. --no-switch parks it at login.
exec "$HOME/bin/sway-slot.sh" claude "$([[ "${1:-}" == --no-switch ]] && echo --park)"
