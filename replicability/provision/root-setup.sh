#!/usr/bin/env bash
# Root-level settings for the booth PC that no user-level installer can apply.
#
# Before this script these lived only on the machine (continuity plan, gap 6): a rebuild booted to
# a login screen, with USB autosuspend back on the PreSonus and no password-less USB reset.
#
# Usage:
#   sudo replicability/provision/root-setup.sh           apply (idempotent; backs up anything it changes)
#   replicability/provision/root-setup.sh --check        report what differs, change nothing (exit 1 on drift)
#
# Applies:
#   1. GDM autologin for `soundbooth`           /etc/gdm3/custom.conf
#   2. journald size cap (300M)                 /etc/systemd/journald.conf.d/soundbooth.conf
#   3. PreSonus USB autosuspend off             /etc/udev/rules.d/99-presonus-usb-power.rules
#   4. PreSonus USB reset helper + sudo grant   /usr/local/sbin/presonus-usb-reset, /etc/sudoers.d/presonus-usb-reset
#   5. apport (crash pop-ups) off               /etc/default/apport
#   6. user lingering for `soundbooth`          loginctl enable-linger
#
# NOT done here (manual, see replicability/REBUILD.md "Root-level checklist"): BIOS "Restore on AC
# power loss = Power On", Tailscale login, third-party apt sources, the firewall.

set -uo pipefail

CHECK=0
[[ "${1:-}" == "--check" ]] && CHECK=1
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BOOTH_USER="${BOOTH_USER:-soundbooth}"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRIFT=0

note()  { echo "  $*"; }
drift() { echo "  DRIFT: $*"; DRIFT=1; }

if (( ! CHECK )) && [[ $EUID -ne 0 ]]; then
    echo "Run with sudo to apply, or with --check to only report." >&2
    exit 2
fi

backup() { [[ -e "$1" ]] && cp -a "$1" "$1.bak-$STAMP" && note "backup: $1.bak-$STAMP"; }

# Install file $1 (content) to $2 with mode $3, if it differs.
put_file() {
    local src="$1" dst="$2" mode="$3"
    if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then return 0; fi
    if (( CHECK )); then drift "$dst missing or differs from repo"; return 0; fi
    mkdir -p "$(dirname "$dst")"; backup "$dst"
    install -o root -g root -m "$mode" "$src" "$dst" && note "installed $dst"
}

echo "== 1. GDM autologin ($BOOTH_USER) =="
GDM=/etc/gdm3/custom.conf
if grep -qx "AutomaticLoginEnable=true" "$GDM" 2>/dev/null && grep -qx "AutomaticLogin=$BOOTH_USER" "$GDM" 2>/dev/null; then
    note "ok"
elif (( CHECK )); then
    drift "$GDM does not autologin $BOOTH_USER"
else
    backup "$GDM"
    # Drop any existing (commented or not) autologin lines, then add ours under [daemon].
    sed -i -E '/^#?\s*AutomaticLogin(Enable)?\s*=/d' "$GDM"
    sed -i -E "s/^\[daemon\]\$/[daemon]\nAutomaticLoginEnable=true\nAutomaticLogin=$BOOTH_USER/" "$GDM"
    note "autologin set (takes effect at next boot)"
fi

echo "== 2. journald cap =="
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
printf '[Journal]\nSystemMaxUse=300M\n' > "$TMP"
put_file "$TMP" /etc/systemd/journald.conf.d/soundbooth.conf 0644
(( CHECK )) || systemctl restart systemd-journald 2>/dev/null || true

echo "== 3. PreSonus USB autosuspend off =="
put_file "$REPO/audio-routing/udev/99-presonus-usb-power.rules" /etc/udev/rules.d/99-presonus-usb-power.rules 0644
(( CHECK )) || { udevadm control --reload-rules && udevadm trigger --subsystem-match=usb; } 2>/dev/null || true

echo "== 4. PreSonus USB reset helper + sudo grant =="
put_file "$REPO/audio-routing/scripts/presonus-usb-reset" /usr/local/sbin/presonus-usb-reset 0755
SUDO_DST=/etc/sudoers.d/presonus-usb-reset
SUDO_SRC="$REPO/audio-routing/sudoers.d/presonus-usb-reset"
if (( CHECK )); then
    # The installed file is root-only (0440); compare only when readable.
    if [[ ! -e "$SUDO_DST" ]]; then drift "$SUDO_DST missing"
    elif [[ -r "$SUDO_DST" ]]; then cmp -s "$SUDO_SRC" "$SUDO_DST" || drift "$SUDO_DST differs from repo"
    else note "$SUDO_DST present (root-only; run --check with sudo to compare)"; fi
elif ! cmp -s "$SUDO_SRC" "$SUDO_DST" 2>/dev/null; then
    # A malformed sudoers.d file can lock everyone out of sudo: validate before it goes live.
    if visudo -cf "$SUDO_SRC" >/dev/null; then
        backup "$SUDO_DST"; install -o root -g root -m 0440 "$SUDO_SRC" "$SUDO_DST" && note "installed $SUDO_DST"
    else
        echo "  ERROR: $SUDO_SRC fails visudo -c; NOT installed" >&2; DRIFT=1
    fi
fi

echo "== 5. apport off =="
if grep -qx "enabled=0" /etc/default/apport 2>/dev/null || [[ ! -e /etc/default/apport ]]; then
    note "ok"
elif (( CHECK )); then
    drift "apport enabled"
else
    backup /etc/default/apport; sed -i 's/^enabled=.*/enabled=0/' /etc/default/apport
    systemctl disable --now apport.service 2>/dev/null || true; note "apport disabled"
fi

echo "== 6. lingering for $BOOTH_USER =="
if [[ -e "/var/lib/systemd/linger/$BOOTH_USER" ]]; then
    note "ok"
elif (( CHECK )); then
    drift "lingering off for $BOOTH_USER"
else
    loginctl enable-linger "$BOOTH_USER" && note "lingering on"
fi

echo
if (( DRIFT )); then echo "Root-level drift found."; exit 1; fi
echo "Root-level settings match the repo."
