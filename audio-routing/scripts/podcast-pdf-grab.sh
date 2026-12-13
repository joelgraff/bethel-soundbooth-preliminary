#!/bin/bash
# podcast-pdf-grab.sh — keep a copy of each PDF FreeShow imports, for the sermon podcast title.
#
# FreeShow turns an imported PDF into page images (~/Documents/FreeShow/Imports/PDF/<name>/<n>.jpg) and
# forgets where the PDF was. The sermon PDF arrives on the pastor's USB stick, usually on Thursday when the
# service is set up, and the stick leaves again. So when a new import folder appears
# (podcast-pdf-grab.path), find "<name>.pdf" while it is still reachable and copy it to
# ~/Recordings/podcast/pdfs/. Where to look: GTK's recently-used list (FreeShow's file dialog records the
# full path there), then mounted removable drives, then ~/Documents, ~/Desktop, ~/Downloads.
# Read-only on the source. Only import folders from the last PODCAST_PDF_DAYS days (default 14) are tried.
# Also run by podcast-prep.py as a backstop (the stick is often still in on Sunday).
set -uo pipefail
IMPORTS="${PODCAST_FREESHOW_IMPORTS:-$HOME/Documents/FreeShow/Imports/PDF}"
DEST="${PODCAST_PDF_DIR:-$HOME/Recordings/podcast/pdfs}"
RECENT="${PODCAST_RECENT_XBEL:-$HOME/.local/share/recently-used.xbel}"
DAYS="${PODCAST_PDF_DAYS:-14}"
SEARCH=(${PODCAST_PDF_SEARCH:-/run/media/$USER /media/$USER $HOME/Documents $HOME/Desktop $HOME/Downloads})

[[ -d "$IMPORTS" ]] || exit 0
mkdir -p "$DEST"

# Paths of every recently used file ending in .pdf (URL-decoded), newest last.
recent_pdfs() {
    [[ -f "$RECENT" ]] || return 0
    python3 -I - "$RECENT" <<'EOF'
import sys, urllib.parse, xml.etree.ElementTree as ET
try:
    root = ET.parse(sys.argv[1]).getroot()
except Exception:
    sys.exit(0)
items = []
for b in root.iter("bookmark"):
    href = b.get("href", "")
    if href.startswith("file://") and href.lower().endswith(".pdf"):
        items.append((b.get("modified", ""), urllib.parse.unquote(href[7:])))
for _, p in sorted(items):
    print(p)
EOF
}

find_source() {  # <name> -> path of <name>.pdf, or nothing
    local name="$1" p d hit
    while IFS= read -r p; do
        [[ "$(basename "$p")" == "$name.pdf" && -f "$p" ]] && hit="$p"
    done < <(recent_pdfs)
    [[ -n "${hit:-}" ]] && { echo "$hit"; return; }
    for d in "${SEARCH[@]}"; do
        [[ -d "$d" ]] || continue
        p=$(find "$d" -maxdepth 3 -type f -iname "$name.pdf" -print -quit 2>/dev/null)
        [[ -n "$p" ]] && { echo "$p"; return; }
    done
}

while IFS= read -r -d '' dir; do
    name=$(basename "$dir")
    [[ -f "$DEST/$name.pdf" ]] && continue
    src=$(find_source "$name")
    if [[ -n "$src" ]]; then
        cp --preserve=timestamps "$src" "$DEST/.$name.pdf.part" && mv "$DEST/.$name.pdf.part" "$DEST/$name.pdf" \
            && echo "podcast-pdf-grab: copied $src"
    else
        echo "podcast-pdf-grab: $name.pdf not found (USB stick out, or the file is no longer on it); type the title in the wizard"
    fi
done < <(find "$IMPORTS" -mindepth 1 -maxdepth 1 -type d -mtime -"$DAYS" -print0)
exit 0
