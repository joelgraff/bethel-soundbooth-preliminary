# Handoff — 2026-12-16 08:34 CST

## 1. Why
Operator is rebooting the booth PC (remotely, over Tailscale SSH) to finish pending kernel/package updates
(`/var/run/reboot-required`; running 7.0.0-44, 198 updates waiting, 0 security). Midweek, no stream.

## 2. State (nothing half-applied)
- **machine-audit kit installed on both machines** (operator's kit, sha256 `7b407eed…c50f04`, copy in `~/machine-audit/`).
  Booth `--with-review` (timers: audit Tue 03:00, Claude review Tue 06:00, media room report fetch hourly :50).
  Media room `--intermittent`. Configs set and approved by the operator (SYSTEM-STATE.md "machine-audit"; media room:
  `media-room/SYSTEM-STATE.md` "Machine audit"). First runs: booth REVIEW 0 alerts / 3 warnings, media room 0 / 1.
  Review test wrote `~/machine-audit-reviews/latest.md`.
- **Baselines NOT approved** on either machine. Never run `machine-audit approve` yourself; the operator does.
- Operator then removed (2026-12-16 ~08:24): postgresql-17 + redis (purged, no backup; `postgres` account left),
  `presonus-usb-reset` helper + sudo grant, and (probably) root's `~/.cache/ms-playwright` (unverified, root-only).
  Checked afterwards: key binaries link fine, PipeWire holds intact, audio/capture services active.
- `presonus-foh-bridge` is in its normal retry loop: the 32SX is off/unplugged midweek (since before today). Not a fault.

## 3. Next steps
1. After boot, read-only checks: `uname -r` (expect newer than 7.0.0-44), `systemctl --user --failed`,
   `systemctl --user is-active ffmpeg-capture ffmpeg-display lineout-fallback ensure-audio-routes`,
   `systemctl list-timers 'machine-audit*'`, `~/bin/display-layout-guard.py --check`, booth tile sizes
   (`journalctl --user -b | grep -i 'wrong sizes'`; see STATUS "Booth tiles came up wrong after the 2026-12-05 reboot").
2. Tell the operator the result, then remind them: `sudo machine-audit run` → read
   `/var/lib/machine-audit/latest/inventory/` → `sudo machine-audit approve` (booth, then `ssh mediaroom` and same).
3. Open audit findings to decide with the operator (STATUS item "machine-audit kit"): logrotate fails nightly
   (duplicate `/var/log/cloud-init.log` in `cloud-init-base`), libvirt still installed (disabled), dangling
   `/usr/local/{bin,sbin}/companion-*` symlinks, sshd password auth on 0.0.0.0:22 with ufw off, duplicate Spotify
   apt source, media room 46 security updates.

## 4. Waiting on the operator
- Approving both baselines (sudo). Optional: `sudo deluser postgres`; `sudo ls /root/.cache` to confirm Playwright gone.
- Booth sudo needs a password: never work around it; give exact commands. Media room has passwordless sudo.

## 5. Cautions
- No restarts/changes to services, no reboots by Claude. Live-service rule: during a stream, read-only only.
- The kit checks **system** units only; the livestream stack is user units (`soundbooth.target`), not covered by it.
- Claude review's guesses that were wrong: `python -> 192.168.1.202:5678` is the PTZ camera (VISCA TCP), not a
  debugger; `2.1.337` process is Claude Code; `192.168.1.20` SMB is the WD NAS.

## 6. Pointers
- STATUS.md top Open item "machine-audit kit (2026-12-16)"; SYSTEM-STATE.md "machine-audit (2026-12-16)" bullet.
- Setup script: `replicability/provision/machine-audit-booth-setup.sh`. Kit README: `~/machine-audit/README.md`.
- Commits: 2b1abaf, 291f807, 50e333c, bdeb296 (all machine-audit), before that 1bbdc3a (media room UI-1).
