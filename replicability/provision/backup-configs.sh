#!/bin/bash
# backup-configs.sh — snapshot soundbooth config into a dated archive
#
# Usage (from anywhere):
#   ~/soundbooth-project/replicability/provision/backup-configs.sh
#   BACKUP_DIR=/path/to/backups ./backup-configs.sh
#
# Captures scripts, PipeWire/WirePlumber, systemd user units, patchbay,
# project tree, booth settings (~/.config/soundbooth, sway, waybar, freeshow) and FreeShow's shows —
# not FreeShow's media folder (1 GB+), recordings or the rest of home.
#
# THE ARCHIVE HOLDS SECRETS (stream keys, dashboard token, GitHub token): it is created readable by
# this user only. Do not put an unencrypted copy where others can read it.

set -euo pipefail
umask 077
renice -n 15 -p $$ >/dev/null 2>&1 || true   # the booth may be busy

STAMP=$(date -u +%Y%m%dT%H%M%SZ)
HOST=$(hostname -s 2>/dev/null || echo soundbooth)
BACKUP_DIR="${BACKUP_DIR:-$HOME/soundbooth-project/replicability/backups}"
ARCHIVE="${BACKUP_DIR}/soundbooth-config-${HOST}-${STAMP}.tar.gz"
STAGING=$(mktemp -d)
trap 'rm -rf "$STAGING"' EXIT

mkdir -p "$BACKUP_DIR"
mkdir -p "$STAGING/home" "$STAGING/meta"

log() { echo "[backup] $*"; }

# Manifest of what we intend to back up (paths relative to $HOME unless absolute)
PATHS=(
    "bin"
    "soundbooth-project"
    "patchbay_profile"
    # "booth_ai" retired 2026-11-15: May 2026 notes (VLC/qpwgraph services as boot units) that would
    # bring stale facts back on restore; every hardware fact in it is in docs/equipment-and-connections.md.
    ".config/wireplumber"
    ".config/pipewire"
    ".config/systemd/user"
    ".config/qpwgraph"
    ".local/share/applications"
    ".config/soundbooth"
    ".config/sway"
    ".config/waybar"
    ".config/freeshow"
    "Documents/FreeShow/Config"
    "Documents/FreeShow/Shows"
)

# .git is left out: git history is on GitHub, and a partial .git would break the repo on restore.
# The rest are FreeShow's (Chromium) caches, rebuilt by itself.
EXCLUDES=(
    --exclude='.git' --exclude='node_modules' --exclude='__pycache__' --exclude='/soundbooth-project/replicability/backups'
    --exclude='/freeshow/media-cache' --exclude='/freeshow/*Cache' --exclude='/freeshow/Service Worker'
    --exclude='/freeshow/Crashpad' --exclude='/freeshow/DIPS*' --exclude='/freeshow/blob_storage'
    --exclude='/freeshow/VideoDecodeStats' --exclude='/freeshow/sentry' --exclude='/freeshow/.org.chromium.*'
)

log "Staging from HOME=$HOME"
for rel in "${PATHS[@]}"; do
    src="$HOME/$rel"
    if [[ -e "$src" ]]; then
        log "  + $rel"
        mkdir -p "$STAGING/home/$(dirname "$rel")"
        rc=0
        rsync -a "${EXCLUDES[@]}" "$src" "$STAGING/home/$(dirname "$rel")/" || rc=$?
        # 24 = a file vanished while copying (normal with FreeShow running); anything else is a failure
        (( rc == 0 || rc == 24 )) || { log "FAILED copying $rel (rsync exit $rc)"; exit 1; }
    else
        log "  - (missing) $rel"
    fi
done

# Metadata for restore
{
    echo "created_utc=$STAMP"
    echo "hostname=$HOST"
    echo "user=$USER"
    echo "home=$HOME"
    uname -a
    echo "---"
    pactl info 2>/dev/null | head -20 || true
    echo "---"
    systemctl --user list-unit-files 2>/dev/null | egrep -i 'qpwgraph|vlc|ardour|virtual|soundbooth' || true
} > "$STAGING/meta/backup-info.txt"

# File list
( cd "$STAGING" && find . -type f | sort ) > "$STAGING/meta/file-list.txt"

log "Creating $ARCHIVE"
tar -C "$STAGING" -czf "$ARCHIVE" .
# Side-car checksum
( cd "$BACKUP_DIR" && sha256sum "$(basename "$ARCHIVE")" > "$(basename "$ARCHIVE").sha256" )

log "OK: $ARCHIVE"
ls -lh "$ARCHIVE"
echo "$ARCHIVE"
