#!/bin/bash
# setup.sh — make this Ubuntu 26.04 machine the media room PC. Idempotent: run it again after any change.
# Today it sets up the kiosk session (M0/M2 add the app, recorder and services to it).
#
#   sudo deploy/setup.sh            apply
#   sudo deploy/setup.sh --check    report what differs from the repo, change nothing (exit 1 if anything does)
#
# What it does:
#   1. packages: Sway, XWayland, grim, jq; Vivaldi from its own apt repo
#   2. the `kiosk` account: no admin rights, no password (it only ever logs in automatically)
#   3. /etc/mediaroom/kiosk.conf: which output is the kiosk monitor and which the TV, and the two URLs
#      (created once with defaults; edit it, then re-run this script)
#   4. the kiosk files: browser keeper, placeholder pages, the kiosk's Sway config (root-owned, so the kiosk
#      account can't change its own session)
#   5. greetd starts the kiosk session as `kiosk` at boot (GDM stays installed, disabled, without autologin)
#   6. never sleeps; GRUB doesn't wait forever after a power cut
# Pattern from the booth's replicability/provision/root-setup.sh (put_file, backups, --check).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK=0; [[ "${1:-}" == --check ]] && CHECK=1
[[ $EUID -eq 0 ]] || exec sudo "$0" "$@"

KIOSK_USER=kiosk
CONF=/etc/mediaroom/kiosk.conf
LIB=/usr/local/lib/mediaroom
SHARE=/usr/local/share/mediaroom
STAMP=$(date +%Y%m%d-%H%M%S)
DRIFTS=0

note()   { echo "  $*"; }
drift()  { echo "  DRIFT: $*"; DRIFTS=$((DRIFTS + 1)); }
backup() { [[ -e "$1" ]] && cp -a "$1" "$1.bak-$STAMP" && note "backup $1.bak-$STAMP" || true; }

# put_file SRC DST MODE [OWNER]: install SRC at DST if it differs
put_file() {
    local src="$1" dst="$2" mode="$3" owner="${4:-root:root}"
    if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then return 0; fi
    if ((CHECK)); then drift "$dst missing or differs from the repo"; return 0; fi
    mkdir -p "$(dirname "$dst")"; backup "$dst"
    install -o "${owner%%:*}" -g "${owner##*:}" -m "$mode" "$src" "$dst" && note "installed $dst"
}

need_pkgs() {   # print the packages from $@ that aren't installed
    local p st; for p; do st=$(dpkg-query -W -f='${Status}' "$p" 2>/dev/null || true)
        [[ "$st" == *"ok installed"* ]] || echo "$p"; done   # no `| grep -q` under pipefail (booth lesson)
}

echo "== 1. packages =="
VIVALDI_KEYRING=/usr/share/keyrings/vivaldi.gpg
VIVALDI_LIST=/etc/apt/sources.list.d/vivaldi.sources
if [[ ! -f "$VIVALDI_LIST" ]]; then
    if ((CHECK)); then drift "Vivaldi apt source missing"; else
        curl -fsSL https://repo.vivaldi.com/archive/linux_signing_key.pub | gpg --dearmor --yes -o "$VIVALDI_KEYRING"
        printf 'Types: deb\nURIs: https://repo.vivaldi.com/stable/deb/\nSuites: stable\nComponents: main\nArchitectures: amd64\nSigned-By: %s\n' \
            "$VIVALDI_KEYRING" >"$VIVALDI_LIST"
        apt-get update -qq; note "added the Vivaldi apt source"
    fi
fi
missing=$(need_pkgs sway xwayland grim jq fonts-dejavu-core vivaldi-stable greetd)
if [[ -n "$missing" ]]; then
    if ((CHECK)); then drift "packages missing: $(echo $missing)"; else
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $missing >/dev/null && note "installed: $(echo $missing)"
    fi
else note "ok"; fi

echo "== 2. kiosk account =="
if id "$KIOSK_USER" >/dev/null 2>&1; then
    g=" $(id -nG "$KIOSK_USER") "
    [[ "$g" == *" sudo "* || "$g" == *" admin "* ]] && drift "$KIOSK_USER is an admin" || note "ok (no admin rights)"
elif ((CHECK)); then drift "no $KIOSK_USER account"
else
    useradd --create-home --shell /bin/bash --comment "Media Room kiosk" "$KIOSK_USER"
    passwd -d "$KIOSK_USER" >/dev/null; passwd -l "$KIOSK_USER" >/dev/null   # no password; can't log in by hand
    chmod 750 "/home/$KIOSK_USER"; note "created $KIOSK_USER (no password, no admin)"
fi

echo "== 3. $CONF =="
if [[ -f "$CONF" ]]; then note "ok (kept; edit it to change outputs or URLs)"
elif ((CHECK)); then drift "$CONF missing"
else
    mkdir -p "$(dirname "$CONF")"
    cat >"$CONF" <<'EOF'
# Media room kiosk settings, read by setup.sh (outputs) and kiosk-browser.sh (URLs). Re-run setup.sh after editing.
# Output names: `swaymsg -t get_outputs` as the kiosk user, or /sys/class/drm/card*-*/status.
KIOSK_OUTPUT=HDMI-A-1
TV_OUTPUT=HDMI-A-2
# Placeholders until the app exists (M2 points these at the app: http://127.0.0.1:8000/ and /tv).
KIOSK_URL=file:///usr/local/share/mediaroom/placeholder/kiosk.html
TV_URL=file:///usr/local/share/mediaroom/placeholder/tv.html
EOF
    note "created with defaults (kiosk monitor HDMI-A-1, TV HDMI-A-2)"
fi
KIOSK_OUTPUT=HDMI-A-1; TV_OUTPUT=HDMI-A-2
# shellcheck source=/dev/null
[[ -f "$CONF" ]] && source "$CONF"

echo "== 4. kiosk files =="
put_file "$HERE/kiosk/kiosk-browser.sh" "$LIB/kiosk-browser.sh" 0755
put_file "$HERE/kiosk/kiosk-session.sh" "$LIB/kiosk-session.sh" 0755
put_file "$HERE/kiosk/placeholder/kiosk.html" "$SHARE/placeholder/kiosk.html" 0644
put_file "$HERE/kiosk/placeholder/tv.html" "$SHARE/placeholder/tv.html" 0644
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
sed -e "s/@KIOSK_OUTPUT@/$KIOSK_OUTPUT/g" -e "s/@TV_OUTPUT@/$TV_OUTPUT/g" "$HERE/kiosk/sway.config" >"$TMP"
if id "$KIOSK_USER" >/dev/null 2>&1; then
    for d in "/home/$KIOSK_USER/.config" "/home/$KIOSK_USER/.config/sway"; do
        [[ -d "$d" ]] || { ((CHECK)) && drift "$d missing" || mkdir -p "$d"; }
    done
    ((CHECK)) || chown "$KIOSK_USER:$KIOSK_USER" "/home/$KIOSK_USER/.config"
    ((CHECK)) || { chown root:root "/home/$KIOSK_USER/.config/sway"; chmod 755 "/home/$KIOSK_USER/.config/sway"; }
    put_file "$TMP" "/home/$KIOSK_USER/.config/sway/config" 0644
fi

echo "== 5. greetd starts the kiosk session =="
put_file "$HERE/kiosk/greetd.toml" /etc/greetd/config.toml 0644
GDM=/etc/gdm3/custom.conf
if grep -qE '^\s*AutomaticLogin(Enable)?\s*=' "$GDM" 2>/dev/null; then
    # GDM is kept for rollback, but without autologin (its autologin into Sway lost the display, 2026-12-15)
    if ((CHECK)); then drift "$GDM still has autologin lines"; else
        backup "$GDM"; sed -i -E '/^\s*AutomaticLogin(Enable)?\s*=/d' "$GDM"; note "removed GDM autologin"
    fi
fi
[[ -f "/var/lib/AccountsService/users/$KIOSK_USER" ]] && { ((CHECK)) && drift "AccountsService file for $KIOSK_USER left over" ||
    { rm -f "/var/lib/AccountsService/users/$KIOSK_USER"; note "removed the AccountsService session file"; }; }
dm=$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)
if [[ "$dm" == */greetd.service ]]; then note "ok (greetd is the display manager)"
elif ((CHECK)); then drift "display manager is ${dm:-none}, not greetd"
else
    systemctl disable gdm.service >/dev/null 2>&1 || true
    systemctl enable greetd.service >/dev/null 2>&1 && note "greetd enabled, GDM disabled (next boot)"
fi

echo "== 6. power and boot =="
for t in sleep.target suspend.target hibernate.target hybrid-sleep.target; do
    if [[ "$(systemctl is-enabled "$t" 2>/dev/null)" == masked ]]; then continue; fi
    ((CHECK)) && drift "$t not masked" || { systemctl mask "$t" >/dev/null 2>&1; note "masked $t"; }
done
if grep -qx 'GRUB_RECORDFAIL_TIMEOUT=5' /etc/default/grub; then note "ok"
elif ((CHECK)); then drift "GRUB_RECORDFAIL_TIMEOUT not 5"
else
    backup /etc/default/grub
    sed -i '/^GRUB_RECORDFAIL_TIMEOUT=/d' /etc/default/grub; echo 'GRUB_RECORDFAIL_TIMEOUT=5' >>/etc/default/grub
    update-grub >/dev/null 2>&1; note "GRUB menu times out in 5 s after an unclean shutdown (power cut)"
fi

echo
if ((CHECK)); then
    ((DRIFTS == 0)) && echo "no drift" || { echo "$DRIFTS item(s) differ from the repo"; exit 1; }
else
    echo "done. Restart the kiosk with: sudo systemctl restart greetd (or reboot)"
fi
