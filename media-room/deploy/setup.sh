#!/bin/bash
# setup.sh — make this Ubuntu 26.04 machine the media room PC. Idempotent: run it again after any change.
# Today it sets up the kiosk session (M0/M2 add the app, recorder and services to it).
#
#   sudo deploy/setup.sh            apply
#   sudo deploy/setup.sh --check    report what differs from the repo, change nothing (exit 1 if anything does)
#
# What it does:
#   1. packages: Sway, XWayland, grim, jq, tuigreet, qrencode; Vivaldi from its own apt repo
#   2. the `kiosk` account: no admin rights, no password (it only ever logs in automatically)
#   3. /etc/mediaroom/kiosk.conf: which output is the kiosk monitor and which the TV (created once with
#      defaults; edit it, then re-run this script); /etc/mediaroom/panels.json: what each screen shows (created
#      once from deploy/kiosk/panels.json; edit it on the PC and save, the kiosk applies it live)
#   4. the kiosk files: panel keeper (kiosk-panels.py), admin key script, placeholder pages, the kiosk's Sway
#      config (root-owned, so the kiosk account can't change its own session)
#   5. greetd starts the kiosk session as `kiosk` at boot; Ctrl+Alt+Shift+A on the kiosk ends it and shows the
#      admin login (tuigreet: `mediaroom`, GNOME desktop), which returns to the kiosk if nobody logs in.
#      GDM stays installed, disabled, without autologin.
#   6. never sleeps; GRUB doesn't wait forever after a power cut
#   7. the UI-1 clickable prototype (prototype/) as mediaroom-prototype.service on port 8000; the kiosk and TV
#      pages it serves are what panels.json shows (phones reach it on the room network for consent and review)
#   8. updates install themselves: Ubuntu, Vivaldi and Tailscale; a restart at 4 am only when a new kernel needs
#      one, and the kiosk's browsers reopen at 4:20 if Vivaldi was updated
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
missing=$(need_pkgs sway xwayland grim jq fonts-dejavu-core vivaldi-stable greetd tuigreet python3 qrencode)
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
if [[ -f "$CONF" ]]; then note "ok (kept; edit it to change which output is which screen)"
elif ((CHECK)); then drift "$CONF missing"
else
    mkdir -p "$(dirname "$CONF")"
    cat >"$CONF" <<'EOF'
# Media room kiosk settings, read by setup.sh and kiosk-panels.py. Re-run setup.sh after editing.
# Which output is which screen. Names: `swaymsg -t get_outputs` as the kiosk user, or /sys/class/drm/card*-*/status.
# What the screens show is in /etc/mediaroom/panels.json.
KIOSK_OUTPUT=HDMI-A-1
TV_OUTPUT=HDMI-A-2
EOF
    note "created with defaults (kiosk monitor HDMI-A-1, TV HDMI-A-2)"
fi
if [[ -f "$CONF" ]] && grep -qE '^(KIOSK|TV)_URL=' "$CONF"; then
    # the URLs moved to panels.json (2026-12-15)
    if ((CHECK)); then drift "$CONF still has KIOSK_URL/TV_URL (now in panels.json)"; else
        backup "$CONF"
        sed -i -E '/^(KIOSK|TV)_URL=/d; /^# Placeholders until the app exists/d; s/and kiosk-browser.sh \(URLs\)/and kiosk-panels.py/' "$CONF"
        note "removed the old URL lines (now in panels.json)"
    fi
fi
PANELS=/etc/mediaroom/panels.json
if [[ -f "$PANELS" ]]; then note "$PANELS ok (kept; it's the screen design, edit it on the PC)"
elif ((CHECK)); then drift "$PANELS missing"
else install -m 0644 "$HERE/kiosk/panels.json" "$PANELS"; note "created $PANELS (kiosk placeholder on both screens)"
fi
KIOSK_OUTPUT=HDMI-A-1; TV_OUTPUT=HDMI-A-2
# shellcheck source=/dev/null
[[ -f "$CONF" ]] && source "$CONF"

echo "== 4. kiosk files =="
put_file "$HERE/kiosk/kiosk-panels.py" "$LIB/kiosk-panels.py" 0755
put_file "$HERE/kiosk/kiosk-session.sh" "$LIB/kiosk-session.sh" 0755
put_file "$HERE/kiosk/kiosk-admin.sh" "$LIB/kiosk-admin.sh" 0755
if [[ -e "$LIB/kiosk-browser.sh" ]]; then   # replaced by kiosk-panels.py (2026-12-15)
    if ((CHECK)); then drift "$LIB/kiosk-browser.sh left over"; else rm -f "$LIB/kiosk-browser.sh"; note "removed the old kiosk-browser.sh"; fi
fi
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
put_file "$HERE/kiosk/admin-greeter.sh" "$LIB/admin-greeter.sh" 0755
put_file "$HERE/kiosk/return-to-kiosk" /usr/local/sbin/return-to-kiosk 0755
ADMIN_SESSIONS=$SHARE/admin-sessions   # the admin login offers only the GNOME desktop
if [[ "$(readlink "$ADMIN_SESSIONS/ubuntu.desktop" 2>/dev/null)" == /usr/share/wayland-sessions/ubuntu.desktop ]]; then :
elif ((CHECK)); then drift "$ADMIN_SESSIONS/ubuntu.desktop missing"
else mkdir -p "$ADMIN_SESSIONS"; ln -sfn /usr/share/wayland-sessions/ubuntu.desktop "$ADMIN_SESSIONS/ubuntu.desktop"; note "admin login offers GNOME only"; fi
put_file "$HERE/kiosk/return-to-kiosk.desktop" /usr/local/share/applications/mediaroom-return-to-kiosk.desktop 0644
SUDOERS=/etc/sudoers.d/91-mediaroom-greeter
if [[ -f "$SUDOERS" ]] && cmp -s "$HERE/kiosk/sudoers-greeter" "$SUDOERS"; then :
elif ((CHECK)); then drift "$SUDOERS missing or differs"
elif visudo -cf "$HERE/kiosk/sudoers-greeter" >/dev/null; then
    install -m 0440 "$HERE/kiosk/sudoers-greeter" "$SUDOERS"; note "installed $SUDOERS (the greeter may run return-to-kiosk)"
else drift "sudoers-greeter fails visudo -c; not installed"; fi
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

echo "== 7. UI prototype (UI-1) =="
PROTO_SRC="$HERE/../prototype"
PROTO=$SHARE/prototype
tree_sum() { [[ -d "$1" ]] && (cd "$1" && find . -type f ! -path '*/__pycache__/*' -print0 | sort -z | xargs -0 -r sha256sum | sha256sum) || echo none; }
before=$(tree_sum "$PROTO")
while IFS= read -r -d '' f; do
    rel=${f#"$PROTO_SRC"/}
    put_file "$f" "$PROTO/$rel" 0644
done < <(find "$PROTO_SRC" -type f ! -path '*/__pycache__/*' -print0 | sort -z)
put_file "$HERE/systemd/mediaroom-prototype.service" /etc/systemd/system/mediaroom-prototype.service 0644
if ((CHECK)); then
    systemctl is-active --quiet mediaroom-prototype.service || drift "mediaroom-prototype.service not running"
else
    systemctl daemon-reload
    if ! systemctl is-enabled --quiet mediaroom-prototype.service; then
        systemctl enable --now mediaroom-prototype.service >/dev/null 2>&1 && note "enabled mediaroom-prototype.service"
    elif [[ "$(tree_sum "$PROTO")" != "$before" ]] || ! systemctl is-active --quiet mediaroom-prototype.service; then
        systemctl restart mediaroom-prototype.service && note "restarted mediaroom-prototype.service"
    else note "ok"; fi
fi

echo "== 8. automatic updates =="
put_file "$HERE/updates/52mediaroom-upgrades" /etc/apt/apt.conf.d/52mediaroom-upgrades 0644
put_file "$HERE/updates/kiosk-browser-refresh.sh" "$LIB/kiosk-browser-refresh.sh" 0755
put_file "$HERE/systemd/mediaroom-browser-refresh.service" /etc/systemd/system/mediaroom-browser-refresh.service 0644
put_file "$HERE/systemd/mediaroom-browser-refresh.timer" /etc/systemd/system/mediaroom-browser-refresh.timer 0644
missing=$(need_pkgs unattended-upgrades)
auto=$(apt-config shell v APT::Periodic::Unattended-Upgrade); v=0; eval "$auto"
if [[ -n "$missing" || "$v" != 1 ]]; then drift "Ubuntu's automatic updates are off (sudo dpkg-reconfigure -plow unattended-upgrades)"; fi
if ((CHECK)); then
    systemctl is-active --quiet mediaroom-browser-refresh.timer || drift "mediaroom-browser-refresh.timer not running"
else
    systemctl daemon-reload
    systemctl enable --now mediaroom-browser-refresh.timer >/dev/null 2>&1 && note "ok"
fi

echo
if ((CHECK)); then
    ((DRIFTS == 0)) && echo "no drift" || { echo "$DRIFTS item(s) differ from the repo"; exit 1; }
else
    echo "done. Restart the kiosk with: sudo return-to-kiosk (or reboot)"
fi
