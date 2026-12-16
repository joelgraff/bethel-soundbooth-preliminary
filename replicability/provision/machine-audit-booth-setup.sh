#!/bin/bash
# Install the machine-audit kit on the booth PC (operator-approved 2026-12-16). Needs root:
#     sudo bash ~/soundbooth-project/replicability/provision/machine-audit-booth-setup.sh
# Works over SSH (e.g. from a phone via Tailscale). Read-only for the AV pipeline: it restarts
# nothing, and refuses to start while the livestream relay is running.
#
#  1. Checks ~/machine-audit.tar.gz against the agreed sha256 and that ~/machine-audit is extracted.
#  2. ./install.sh --with-review (collector Tue 03:00, Claude review Tue 06:00, hourly media room fetch).
#  3. apt install debsums smartmontools shellcheck (smartmontools also enables smartd).
#  4. /etc/machine-audit.conf: PROJECT_DIRS, PEERS, REQUIRED_UNITS (backup kept as .orig).
#  5. First audit run (lowest CPU/disk priority), then the Claude review test.
# Does NOT run "machine-audit approve": review the inventory first.
set -euo pipefail

KIT_SHA=7b407eed516171936bd109d28ea6dfea356ee5a9b6b82ba3c9ea698c82c50f04
BOOTH_USER=soundbooth
HOME_DIR=/home/$BOOTH_USER
REQUIRED="NetworkManager.service systemd-resolved.service gdm.service user@1000.service tailscaled.service"

[[ $EUID -eq 0 && "${SUDO_USER:-}" == "$BOOTH_USER" ]] || { echo "Run with sudo from the $BOOTH_USER account."; exit 1; }

echo "== 1. kit"
echo "$KIT_SHA  $HOME_DIR/machine-audit.tar.gz" | sha256sum -c -
[[ -x "$HOME_DIR/machine-audit/install.sh" ]] || { echo "Missing $HOME_DIR/machine-audit (extract the tarball there)."; exit 1; }

relay=$(runuser -u "$BOOTH_USER" -- env XDG_RUNTIME_DIR=/run/user/1000 systemctl --user is-active ffmpeg-srt-relay.service 2>/dev/null || true)
[[ "$relay" != active ]] || { echo "The livestream relay is running. Not starting during a stream."; exit 1; }

echo "== 2. install"
(cd "$HOME_DIR/machine-audit" && ./install.sh --with-review)

echo "== 3. tools"
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends debsums smartmontools shellcheck

echo "== 4. config"
[[ -e /etc/machine-audit.conf.orig ]] || cp -p /etc/machine-audit.conf /etc/machine-audit.conf.orig
sed -i -e "s|^PROJECT_DIRS=.*|PROJECT_DIRS=\"$HOME_DIR/soundbooth-project\"|" \
       -e 's|^PEERS=.*|PEERS="mediaroom"|' \
       -e "s|^REQUIRED_UNITS=.*|REQUIRED_UNITS=\"$REQUIRED\"|" /etc/machine-audit.conf
grep -E '^(PROJECT_DIRS|PEERS|REQUIRED_UNITS)=' /etc/machine-audit.conf

echo "== 5. first run + review"
nice -n 19 ionice -c3 machine-audit run
systemctl list-timers 'machine-audit*' --no-pager
systemctl start machine-audit-review || echo "Review service FAILED: journalctl -u machine-audit-review"
echo "Review: $HOME_DIR/machine-audit-reviews/latest.md"
