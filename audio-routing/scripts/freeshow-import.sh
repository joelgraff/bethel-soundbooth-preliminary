#!/bin/bash
# freeshow-import.sh — drop-folder -> FreeShow media folders.
# Anything put in ~/Documents/To-FreeShow is moved to FreeShow's Videos/Pictures media folder
# (drag-and-drop *into* FreeShow itself doesn't work on this sway/Electron setup).
# Non-MP4 video (webm/mkv/mov/avi) is converted via convert-for-freeshow.sh first.
# Run by freeshow-import.path/.service (user units); safe to run by hand. Never overwrites: a name clash gets "-2".
set -uo pipefail
DROP="${FREESHOW_DROP:-$HOME/Documents/To-FreeShow}"
VID="$HOME/Documents/FreeShow/Media/Videos"; PIC="$HOME/Documents/FreeShow/Media/Pictures"
mkdir -p "$DROP" "$VID" "$PIC"

stable() { local a b; a=$(stat -c %s "$1"); sleep 3; b=$(stat -c %s "$1" 2>/dev/null); [[ "$a" == "$b" ]]; }
dest() { local d="$1" f="$2" b e n=2; b="${f%.*}"; e="${f##*.}"; local o="$d/$f"
  while [[ -e "$o" ]]; do o="$d/$b-$n.$e"; n=$((n+1)); done; echo "$o"; }
note() { echo "freeshow-import: $*"; command -v notify-send >/dev/null && notify-send -a Soundbooth "FreeShow import" "$*" 2>/dev/null; true; }

shopt -s nullglob nocaseglob
for f in "$DROP"/*; do
  [[ -f "$f" ]] || continue; n=$(basename "$f")
  [[ "$n" == .* || "$n" == *.part || "$n" == *.crdownload ]] && continue
  stable "$f" || continue
  case "${n##*.}" in
    mp4|m4v) mv "$f" "$(dest "$VID" "$n")" && note "$n added to Videos";;
    webm|mkv|mov|avi)
      out="${f%.*}.mp4"; if "$HOME/bin/convert-for-freeshow.sh" "$f" "$out" >/dev/null 2>&1 && [[ -s "$out" ]]; then
        rm -f "$f"; mv "$out" "$(dest "$VID" "$(basename "$out")")" && note "$n converted and added to Videos"
      else rm -f "$out"; note "Could not convert $n (left in To-FreeShow)"; fi;;
    jpg|jpeg|png|gif|webp) mv "$f" "$(dest "$PIC" "$n")" && note "$n added to Pictures";;
    *) note "Skipped $n (not a video or picture)";;
  esac
done
