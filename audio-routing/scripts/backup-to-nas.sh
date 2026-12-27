#!/usr/bin/env bash
# Weekly config backup with a copy on the church NAS (backup-to-nas.timer, Sun 14:00).
#
#   backup-to-nas.sh      make a new archive (soundbooth-backup-configs.sh), copy it to the NAS, verify
#                         the copy by checksum, keep the newest 8 archives here and on the NAS
#
# The copy is NOT encrypted (operator's decision, 2026-12-27). It holds stream keys and tokens, so
# anyone with the NAS login can read them.
#
# The NAS share is the desktop session's own mount (gvfs, saved password). It is mounted first if needed.
# A failure sends a phone alert and exits 1; the archive on this PC is still made when only the NAS fails.
# Pruning touches only soundbooth-config-soundbooth-<stamp>.tar.gz files (and their .sha256).
set -uo pipefail
umask 077

SHARE_URI="smb://192.168.1.20/soundbooth/"
SHARE="${BACKUP_NAS_SHARE:-/run/user/$(id -u)/gvfs/smb-share:server=192.168.1.20,share=soundbooth}"
DEST="$SHARE/Backups/booth-config"
LOCAL="${BACKUP_DIR:-$HOME/soundbooth-project/replicability/backups}"
KEEP=8

log() { echo "[backup-to-nas] $*"; }
fail() {
    log "FAILED: $*"
    "$HOME/bin/booth-notify.sh" --key backup-to-nas --priority 3 "Booth backup failed" "$*" || true
    exit 1
}
prune() {  # dir: names sort by date, so the newest are last
    local f old=()
    mapfile -t old < <(find "$1" -maxdepth 1 -type f -name 'soundbooth-config-soundbooth-*Z.tar.gz' | sort | head -n -"$KEEP")
    for f in "${old[@]}"; do rm -f -- "$f" "$f.sha256" && log "removed old $f"; done
}

BACKUP_DIR="$LOCAL" "$HOME/bin/soundbooth-backup-configs.sh" || fail "Could not make the backup archive on the booth PC."
archive="$(find "$LOCAL" -maxdepth 1 -type f -name 'soundbooth-config-soundbooth-*Z.tar.gz' | sort | tail -n 1)"
[[ -s "$archive" ]] || fail "The backup archive is missing on the booth PC."
prune "$LOCAL"

name="$(basename "$archive")"
timeout 30 test -d "$SHARE" || timeout 30 gio mount "$SHARE_URI" </dev/null || true
# Backups/ must already exist: never create it, or a wrong mount would look like a good backup
timeout 30 test -d "$SHARE/Backups" || fail "The NAS is not reachable. The backup is only on the booth PC."
timeout 30 mkdir -p "$DEST" || fail "Could not create the backup folder on the NAS."

timeout 300 cp -- "$archive" "$DEST/$name.part" || fail "Could not copy the backup to the NAS."
want="$(sha256sum < "$archive")"
got="$(timeout 300 sha256sum < "$DEST/$name.part")"
if [[ "$want" != "$got" ]]; then
    rm -f -- "$DEST/$name.part"
    fail "The copy on the NAS does not match the original; removed it."
fi
timeout 60 mv -f -- "$DEST/$name.part" "$DEST/$name" && timeout 60 cp -- "$archive.sha256" "$DEST/$name.sha256" ||
    fail "Could not finish the copy on the NAS."
prune "$DEST"
log "OK: $DEST/$name"
