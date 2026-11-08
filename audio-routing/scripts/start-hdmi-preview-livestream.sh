#!/bin/bash
# Low-fps JPEG preview capture for the dashboard's "Livestream" tile.
# Reads the ffmpeg-capture UDP encode tee — same technique as
# start-hdmi-preview-dp4.sh (see that file for why: ScreenCast on DP-4 was
# damage-starved, so this reuses the proven encode-tap approach).
#
# Uses the ":5001" free-preview port (see start-ffmpeg-capture.sh's
# LOCAL_UDP_PREVIEW — "created so a preview consumer doesn't fight ffplay on
# :5000"). Deliberately NOT :5003 — that port is the actual SRT relay's
# exclusive input leg (start-ffmpeg-srt-relay.sh); a second reader there
# would compete with the real broadcast to Subsplash for an exclusive
# unicast port. This tile shows the same encode the relay sends out, just
# via its own non-competing tap, not a literal read of the relay's output.
#
# Install: ~/bin/start-hdmi-preview-livestream.sh + hdmi-preview-livestream.service (user)

set -euo pipefail

OUT_DIR="${HDMI_PREVIEW_DIR:-/dev/shm/soundbooth-dashboard}"
OUT_FILE="${OUT_DIR}/livestream.jpg"
UDP_URL="${HDMI_PREVIEW_LIVESTREAM_UDP:-udp://127.0.0.1:5001?fifo_size=100000&overrun_nonfatal=1&timeout=0}"
# 2 fps (was 0.5): the tile is a glance, not a video wall, but 2 s felt frozen.
FPS="${HDMI_PREVIEW_LIVESTREAM_FPS:-2}"
WIDTH="${HDMI_PREVIEW_WIDTH:-640}"
HEIGHT="${HDMI_PREVIEW_HEIGHT:-360}"

mkdir -p "$OUT_DIR"

# Decode cost (2026-11-08): this tile decoded the full 1080p30 stream 24/7 (~25-40% CPU, ~1.1 GB
# RSS from fifo_size=5000000 x 188-byte packets). Now: skip H.264 deblocking (invisible at 640x360)
# and a 100000-packet (~19 MB) UDP fifo. HDMI_PREVIEW_KEYFRAMES_ONLY=1 decodes only keyframes
# (GOP 2 s -> one update per 2 s, ~4% vs ~35% CPU) — ON by default since 2026-11-08 (operator: 2 s refresh is fine).
DEC_OPTS=(-skip_loop_filter all)
[[ "${HDMI_PREVIEW_KEYFRAMES_ONLY:-1}" == "1" ]] && DEC_OPTS+=(-skip_frame nokey)

echo "hdmi-preview-livestream: capturing ${UDP_URL} -> ${OUT_FILE} @ ${FPS}fps"

# Mid-stream MPEG-TS join needs a large probe (same reasoning as
# booth-multiview's encode feeder and av-sync-calibrate's capture_udp) or it
# fails to latch SPS/PPS and produces nothing.
exec /usr/bin/ffmpeg \
    -hide_banner -loglevel warning \
    -fflags +genpts+discardcorrupt \
    -analyzeduration 5000000 -probesize 5000000 \
    "${DEC_OPTS[@]}" \
    -i "$UDP_URL" \
    -an \
    -vf "fps=${FPS},scale=${WIDTH}:${HEIGHT}:force_original_aspect_ratio=decrease,pad=${WIDTH}:${HEIGHT}:(ow-iw)/2:(oh-ih)/2" \
    -update 1 -atomic_writing 1 -y \
    "$OUT_FILE"
