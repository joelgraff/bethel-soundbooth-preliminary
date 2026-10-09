#!/bin/bash
# Sway replacement for hdmi-preview-capture.py (which uses GNOME's Mutter ScreenCast and cannot
# run under Sway): every few seconds, grab FreeShow Primary (DP-2) and Stage (DP-3) with `grim`
# and write the same files the dashboard tiles already read (/dev/shm/soundbooth-dashboard/
# dp2.jpg, dp3.jpg, 640x360). An output that is absent (ATEM off) just keeps its last frame, which
# the dashboard's own staleness check reports honestly.
set -uo pipefail

OUT_DIR="${HDMI_PREVIEW_DIR:-/dev/shm/soundbooth-dashboard}"
INTERVAL="${HDMI_PREVIEW_GRIM_INTERVAL_SEC:-2}"
SCALE="${HDMI_PREVIEW_GRIM_SCALE:-0.3333}"   # 1920x1080 -> 640x360
PRIMARY_OUTPUT="${HDMI_PREVIEW_PRIMARY_CONNECTOR:-DP-2}"
STAGE_OUTPUT="${HDMI_PREVIEW_STAGE_CONNECTOR:-DP-3}"
mkdir -p "$OUT_DIR"

have_jpeg=0
grim -h 2>&1 | grep -q -- 'jpeg' && have_jpeg=1

grab() {  # output file
    local out="$1" dst="$2" tmp
    swaymsg -t get_outputs -r 2>/dev/null | grep -q "\"name\": *\"$out\"" || return 0
    tmp="$dst.tmp.$$"
    if grim -o "$out" -s "$SCALE" -t jpeg -q 70 "$tmp" 2>/dev/null; then
        mv -f "$tmp" "$dst"
    elif grim -o "$out" -s "$SCALE" -t png - 2>/dev/null | convert png:- -quality 70 "jpg:$tmp" 2>/dev/null; then
        mv -f "$tmp" "$dst"
    else
        rm -f "$tmp"
    fi
}

echo "hdmi-preview-grim: $PRIMARY_OUTPUT -> dp2.jpg, $STAGE_OUTPUT -> dp3.jpg every ${INTERVAL}s (jpeg in grim: $have_jpeg)"
while true; do
    grab "$PRIMARY_OUTPUT" "$OUT_DIR/dp2.jpg"
    grab "$STAGE_OUTPUT"   "$OUT_DIR/dp3.jpg"
    sleep "$INTERVAL"
done
