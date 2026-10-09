# Handoff — 2026-10-09 ~18:45, rebooting into GNOME to verify it for Sunday

## Why the handoff
The operator is remote and needs to know the **GNOME session** (the default, used for Sunday)
works after tonight's Sway work. The previous session ran inside Sway, so it ends with this reboot.

## State right before the reboot
- Autologin session switched back to GNOME: AccountsService `Session=ubuntu` (it had become `sway`
  after the operator logged into Sway). Next boot should autologin into GNOME.
- Board (PreSonus) and ATEM are **powered off** (operator, 17:21). Expect health FAILs for usb /
  atem / FOH bridge / program audio — those are not regressions.
- Remote access: Tailscale up (`soundbooth`, 100.86.108.70, Tailscale SSH on);
  `claude-remote.service` fixed tonight (`--spawn same-dir`) — verify it shows "Connected".
- Last commits: `git log --oneline -8` (Sway layout/panels, previews, guards, sway-session-run.sh).

## Verify, in this order (send the operator screenshots: `~/bin/capture-screen.py DP-1 out.png`
under GNOME — `grim` does not work in GNOME)
1. Session is GNOME: `echo $XDG_CURRENT_DESKTOP` in a user service env
   (`systemctl --user show-environment | grep XDG_CURRENT`) = `ubuntu:GNOME`;
   `systemctl --user is-active graphical-session.target sway-session.target` -> active / inactive.
   No "already running" in `journalctl -b | grep -i 'already running'`.
2. GNOME units up: `hdmi-preview`, `display-layout-guard` active; `hdmi-preview-grim` inactive
   (condition). `soundbooth-dashboard` active.
3. Autostart apps on DP-1: FreeShow (main window on DP-1, Primary/Stage windows exist),
   dashboard on workspace 2, camera + livestream widgets top-right, Spotify + browser after the
   network wait. **No keyring / password prompt, no Vivaldi profile picker.**
4. `~/bin/soundbooth-health.sh` — only the expected power-off failures.
5. `~/bin/display-layout-guard.py --check` — DP-1 ok.
6. Screenshot DP-1 to the operator.

## Waiting on the operator (physical)
- Power on the board -> FOH bridge should come back by itself within ~30 s
  (`journalctl --user -u presonus-usb-watch`).
- Power on the ATEM -> DP-2 + program window; check the outputs.
- BIOS settings after the P10.62 flash (auto power-on after AC loss, boot order).

## Cautions
- Sunday 09:23 livestream schedule is armed. Don't leave anything half-done before then.
- Do not switch sessions without a reboot unless `sway-session-run.sh` cleanup is in place
  (it is now, for Sway logins started after 18:35).
- After reading this, archive it: `git mv HANDOFF.md docs/handoffs/$(date +%Y%m%d-%H%M)-handoff.md`.
