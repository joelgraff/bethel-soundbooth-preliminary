#!/usr/bin/env bash
# Fixes for the machine-audit findings of 2026-12-16. Safe to run again; removed files are backed up first.
#
#   replicability/provision/audit-fixes-2026-12-16.sh --check          report only, no root, changes nothing
#   sudo replicability/provision/audit-fixes-2026-12-16.sh             all steps below, in order
#   sudo replicability/provision/audit-fixes-2026-12-16.sh STEP...     only these steps
#   sudo replicability/provision/audit-fixes-2026-12-16.sh keep-firewall
#                                                                      keep the firewall on (see below)
# Steps:
#   logrotate  remove the obsolete /etc/logrotate.d/cloud-init that makes logrotate fail every night
#   ssh        OpenSSH: keys only, no passwords. Tailscale SSH does not go through sshd and is unaffected
#   spotify    keep spotify.sources (signed-by), drop the duplicate spotify.list and its global keys
#   links      remove the dangling companion-* links in /usr/local
#   libvirt    purge libvirt/QEMU/virt-manager (apt shows the list and asks). Refuses if VM files exist
#   firewall   ufw on: everything from Tailscale; from the LAN only the dashboard (8420) and FreeShow
#              RemoteShow (5510). Turns itself OFF again after 5 minutes unless you run keep-firewall.
set -uo pipefail

ALL=(logrotate ssh spotify links libvirt firewall)
SSHD_DROPIN=/etc/ssh/sshd_config.d/10-soundbooth.conf
APT=/etc/apt
BACKUP="/var/backups/soundbooth-audit-fixes-$(date +%Y%m%d-%H%M%S)"
ROLLBACK=soundbooth-ufw-rollback
VM_PACKAGES=(libvirt-daemon-system libvirt-clients qemu-system-x86 virt-manager)
FAILED=()

say()  { echo "  $*"; }
fail() { echo "  FAILED: $*" >&2; FAILED+=("$*"); }

# Move a file out of the way, keeping its full path under $BACKUP.
retire() {
    [[ -e "$1" || -L "$1" ]] || return 0
    if mkdir -p "$BACKUP$(dirname "$1")" && mv "$1" "$BACKUP$1"; then
        say "moved $1 to $BACKUP$1"
    else
        fail "could not move $1"
    fi
}

dangling_companion() { find /usr/local/bin /usr/local/sbin -maxdepth 1 -name 'companion-*' -xtype l; }

fix_logrotate() {
    if [[ ! -e /etc/logrotate.d/cloud-init ]]; then
        say "already removed"
    elif ! cmp -s /etc/logrotate.d/cloud-init /etc/logrotate.d/cloud-init-base; then
        fail "cloud-init and cloud-init-base rules differ; not touching them"; return
    else
        retire /etc/logrotate.d/cloud-init
    fi
    if systemctl start logrotate.service; then say "logrotate ran without errors"
    else fail "logrotate still fails: journalctl -u logrotate -n 20"; fi
}

fix_ssh() {
    cat > "$SSHD_DROPIN" <<'CONF'
# Soundbooth: OpenSSH accepts keys only. Remote access is Tailscale SSH, which does not use sshd.
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
CONF
    chmod 644 "$SSHD_DROPIN"
    if ! sshd -t; then
        rm -f "$SSHD_DROPIN"; fail "sshd rejected the new settings; removed them again"; return
    fi
    systemctl reload ssh.service || { fail "could not reload ssh.service"; return; }
    if [[ "$(sshd -T 2>/dev/null | awk '$1 == "passwordauthentication" {print $2}')" == no ]]; then
        say "OpenSSH no longer accepts passwords"
    else
        fail "sshd still reports passwords as allowed"
    fi
}

fix_spotify() {
    if ! grep -qs '^Signed-By: /etc/apt/keyrings/spotify.gpg' "$APT/sources.list.d/spotify.sources" ||
       [[ ! -s "$APT/keyrings/spotify.gpg" ]]; then
        fail "spotify.sources or its key is missing; not removing the other source"; return
    fi
    retire "$APT/sources.list.d/spotify.list"
    retire "$APT/sources.list.d/spotify.list.bak"
    retire "$APT/trusted.gpg.d/spotify.gpg"
    retire "$APT/trusted.gpg.d/spotify-2025-11-21-5384CE82BA52C83A.gpg"
    local out
    out="$(apt-get update 2>&1)"
    if grep -E '^(E:|W:|Err:)' <<<"$out"; then fail "apt-get update reported the problems above"
    else say "apt-get update is clean with the single Spotify source"; fi
}

fix_links() {
    local link found=0
    while IFS= read -r link; do
        found=1
        if rm "$link"; then say "removed $link"; else fail "could not remove $link"; fi
    done < <(dangling_companion)
    (( found )) || say "none left"
}

fix_libvirt() {
    local files pkg installed=()
    files="$(find /var/lib/libvirt/images /etc/libvirt/qemu -maxdepth 1 -type f 2>/dev/null)"
    if [[ -n "$files" ]]; then
        echo "$files"; fail "the VM files above exist; libvirt left alone"; return
    fi
    for pkg in "${VM_PACKAGES[@]}"; do
        [[ "$(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null)" == installed ]] && installed+=("$pkg")
    done
    if (( ! ${#installed[@]} )); then say "already removed"; return; fi
    say "apt will list about 100 virtualization packages (libvirt, qemu, ovmf, spice, lvm2, iscsi) and ask."
    if apt-get purge --auto-remove "${installed[@]}"; then say "libvirt and QEMU removed"
    else fail "libvirt not removed (answered no, or apt failed)"; fi
}

fix_firewall() {
    say "rules already stored in ufw:"; ufw show added | sed 's/^/    /'
    if ! { ufw default deny incoming >/dev/null &&
           ufw default allow outgoing >/dev/null &&
           ufw allow in on tailscale0 comment 'Tailscale' &&
           ufw allow 41641/udp comment 'Tailscale direct connections' &&
           ufw allow 8420/tcp comment 'Dashboard (PIN)' &&
           ufw allow 5510/tcp comment 'FreeShow RemoteShow (PIN)'; }; then
        fail "could not add the rules; firewall not turned on"; return
    fi

    systemctl stop "$ROLLBACK.timer" 2>/dev/null
    systemctl reset-failed "$ROLLBACK.service" 2>/dev/null
    systemd-run --quiet --unit="$ROLLBACK" --on-active=5min --timer-property=AccuracySec=1s \
        "$(command -v ufw)" disable ||
        { fail "could not arm the automatic switch-off; firewall not turned on"; return; }
    if ! ufw --force enable; then
        systemctl stop "$ROLLBACK.timer"; fail "ufw did not start"; return
    fi
    ufw status verbose
    cat <<MSG

  FIREWALL IS ON, AND WILL TURN ITSELF OFF IN 5 MINUTES.
  Open a NEW SSH connection to the booth. If it works, run there:
      sudo $(readlink -f "$0") keep-firewall
MSG
}

keep_firewall() {
    if ! grep -q '^ENABLED=yes' /etc/ufw/ufw.conf; then
        fail "the firewall is off (the 5 minutes ran out?); run the firewall step again"; return
    fi
    systemctl stop "$ROLLBACK.timer" 2>/dev/null
    if systemctl is-active --quiet "$ROLLBACK.timer"; then fail "the automatic switch-off is still armed"
    else say "firewall stays on, also after a reboot"; fi
}

check() {
    local n
    [[ -e /etc/logrotate.d/cloud-init ]] && echo "TODO logrotate: duplicate cloud-init rule" || echo "ok   logrotate"
    grep -qs '^PasswordAuthentication no' "$SSHD_DROPIN" && echo "ok   ssh" || echo "TODO ssh: passwords accepted"
    [[ -e $APT/sources.list.d/spotify.list ]] && echo "TODO spotify: two apt sources" || echo "ok   spotify"
    n="$(dangling_companion | wc -l)"
    (( n )) && echo "TODO links: $n dangling companion-* links" || echo "ok   links"
    [[ "$(dpkg-query -W -f='${db:Status-Status}' libvirt-daemon-system 2>/dev/null)" == installed ]] &&
        echo "TODO libvirt: installed" || echo "ok   libvirt"
    if ! grep -q '^ENABLED=yes' /etc/ufw/ufw.conf; then echo "TODO firewall: off"
    elif systemctl is-active --quiet "$ROLLBACK.timer"; then echo "TODO firewall: on, not confirmed (keep-firewall)"
    else echo "ok   firewall"; fi
}

if [[ "${1:-}" == --check ]]; then check; exit 0; fi
for step in "$@"; do
    [[ " ${ALL[*]} keep-firewall " == *" $step "* ]] || { echo "Unknown step: $step (see the header)" >&2; exit 2; }
done
[[ $EUID -eq 0 ]] || { echo "Run with sudo, or with --check to only report." >&2; exit 2; }

(( $# )) || set -- "${ALL[@]}"
for step in "$@"; do
    echo "== $step"
    if [[ $step == keep-firewall ]]; then keep_firewall; else "fix_$step"; fi
done
if (( ${#FAILED[@]} )); then
    echo; echo "Finished with ${#FAILED[@]} problem(s):"; printf '  - %s\n' "${FAILED[@]}"; exit 1
fi
