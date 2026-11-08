#!/bin/bash
# Sway replacement for hdmi-preview-capture.py (which uses GNOME's Mutter ScreenCast and cannot
# run under Sway): every few seconds, grab FreeShow Primary (DP-2) and Stage (DP-3) with `grim`
# and write the same files the dashboard tiles already read (/dev/shm/soundbooth-dashboard/
# dp2.jpg, dp3.jpg, 640x360). An output that is absent (ATEM off) just keeps its last frame, which
# the dashboard's own staleness check reports honestly.
set -uo pipefail
# `cmd | grep -q` under `set -o pipefail` is racy: grep exits at its first match, cmd gets SIGPIPE,
# and pipefail turns FOUND into not-found (measured 2026-11-08: 293/2000 with `ss | grep -q`).
# pipe_has drains the whole input first, then greps it — same flags/semantics as grep.
pipe_has() { local _in; _in=$(cat); grep "$@" <<< "$_in"; }

OUT_DIR="${HDMI_PREVIEW_DIR:-/dev/shm/soundbooth-dashboard}"
INTERVAL="${HDMI_PREVIEW_GRIM_INTERVAL_SEC:-2}"
SIZE="${HDMI_PREVIEW_GRIM_SIZE:-640x360}"
PRIMARY_OUTPUT="${HDMI_PREVIEW_PRIMARY_CONNECTOR:-DP-2}"
STAGE_OUTPUT="${HDMI_PREVIEW_STAGE_CONNECTOR:-DP-3}"
mkdir -p "$OUT_DIR"

# Cost (measured 2026-11-08, 1080p output): grim's own `-s` downscale is software and costs
# ~0.29 CPU-s per grab, and this build has grim's JPEG support disabled (so the old path was
# scaled PNG -> ImageMagick, ~0.30 CPU-s, every 1 s x 2 outputs). Grabbing full-size uncompressed
# PPM is ~0.01 CPU-s; ImageMagick `-scale` (box average, fine for thumbnails) to 640x360 + JPEG
# ~0.06. Pipeline ~0.09 CPU-s per grab, and every 2 s: ~6-7x less CPU next to the encoder.
grab() {  # output file
    local out="$1" dst="$2" tmp
    swaymsg -t get_outputs -r 2>/dev/null | pipe_has -q "\"name\": *\"$out\"" || return 0
    tmp="$dst.tmp.$$"
    if grim -o "$out" -t ppm - 2>/dev/null | convert ppm:- -scale "$SIZE" -quality 70 "jpg:$tmp" 2>/dev/null; then
        mv -f "$tmp" "$dst"
    else
        rm -f "$tmp"
    fi
}

echo "hdmi-preview-grim: $PRIMARY_OUTPUT -> dp2.jpg, $STAGE_OUTPUT -> dp3.jpg every ${INTERVAL}s at ${SIZE}"
while true; do
    grab "$PRIMARY_OUTPUT" "$OUT_DIR/dp2.jpg"
    grab "$STAGE_OUTPUT"   "$OUT_DIR/dp3.jpg"
    sleep "$INTERVAL"
done
