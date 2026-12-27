#!/usr/bin/env bash
# Hermetic test of backup-to-nas.sh: temp HOME, a folder as the NAS, stubbed backup / notify / gio.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$REPO/audio-routing/scripts/backup-to-nas.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" STUB="$T" BACKUP_DIR="$T/local" BACKUP_NAS_SHARE="$T/nas"
mkdir -p "$HOME/bin" "$T/bin" "$BACKUP_DIR" "$T/nas/Backups"
cat > "$HOME/bin/soundbooth-backup-configs.sh" <<'S'
#!/usr/bin/env bash
[[ -e "$STUB/backup_fails" ]] && exit 1
n="soundbooth-config-soundbooth-$(cat "$STUB/stamp")Z.tar.gz"
echo data > "$BACKUP_DIR/$n"; ( cd "$BACKUP_DIR" && sha256sum "$n" > "$n.sha256" )
S
printf '#!/usr/bin/env bash\necho "$*" >> "$STUB/alerts"\n' > "$HOME/bin/booth-notify.sh"
printf '#!/usr/bin/env bash\nexit 1\n' > "$T/bin/gio"
chmod +x "$HOME/bin/"* "$T/bin/"*; export PATH="$T/bin:$PATH"
D="$T/nas/Backups/booth-config"
pass=0; bad=0
check() { if eval "$2"; then echo "  ok   $1"; pass=$((pass+1)); else echo "  FAIL $1"; echo "$out" | sed 's/^/       /'; bad=$((bad+1)); fi; }
run() { echo "$1" > "$T/stamp"; rm -f "$T/alerts"; out=$("$SCRIPT" 2>&1); rc=$?; }
count() { find "$1" -name '*.tar.gz' | wc -l; }

run 20270101T000000
check "copies and verifies" '[[ $rc == 0 ]] && ( cd "$D" && sha256sum -c --quiet ./*.sha256 )'
check "no alert, no partial file" '[[ ! -e "$T/alerts" && -z "$(find "$D" -name "*.part")" ]]'
echo keep > "$D/other-file.tar.gz"; echo keep > "$T/nas/Backups/old.txt"
for i in 02 03 04 05 06 07 08 09 10; do run "202701${i}T000000"; done
check "keeps 8 on this PC" '[[ $(count "$BACKUP_DIR") == 8 ]]'
check "keeps the newest 8 on the NAS, never other files" \
    '[[ $(count "$D") == 9 && -e "$D/other-file.tar.gz" && -e "$T/nas/Backups/old.txt" && ! -e "$D/soundbooth-config-soundbooth-20270102T000000Z.tar.gz" && -e "$D/soundbooth-config-soundbooth-20270110T000000Z.tar.gz" ]]'
mv "$T/nas" "$T/away"; run 20270111T000000
check "NAS away: alert, exit 1, archive kept here, nothing faked" \
    '[[ $rc == 1 && -s "$T/alerts" && ! -e "$T/nas" && -e "$BACKUP_DIR/soundbooth-config-soundbooth-20270111T000000Z.tar.gz" ]]'
mv "$T/away" "$T/nas"; touch "$T/backup_fails"; run 20270112T000000
check "backup script fails: alert, exit 1" '[[ $rc == 1 && -s "$T/alerts" ]]'
echo "$pass passed, $bad failed"; (( bad == 0 ))
