# Handoff — 2026-11-17 08:15 CST

## Why
Session switch. Long session (2026-11-15 → 11-17) is wrapping up; all work is committed and pushed.
The booth is **idle**: PreSonus board and ATEM are **powered off** (operator, 11-17).

## In progress right now
Nothing half-applied. `git status` clean, `install-soundbooth-system.sh --check` clean (no drift).
Expected "failures" while the hardware is off, **not bugs**:
- `presonus-foh-bridge.service` = failed (start limit hit at 11-15 11:13, board off). `presonus-usb-watch`
  does `reset-failed` + restart when the board returns (worked 11-12 17:44).
- `ffmpeg-capture.service` restart-loops waiting for `/dev/video0` (ATEM off). Normal.

## Done this session (all installed + verified unless noted)
- **Camera widget centred after boot:** fixed (`widget-window-ctl.sh move` uses `swaymsg` under Sway; xdotool
  made Sway re-centre the window). Verified after the 11-15 11:09 reboot.
- **2026-11-15 SRT drops (10:35, 10:36) = internet outage**, confirmed by church IT; viewer heard doubled audio
  (Subsplash player re-join). libsrt's 5 s peer-idle can't be raised (tested). Relay now reconnects faster:
  `RestartSec=2` + back-off, no settle sleep, `-analyzeduration 2.5 s` (start 12.4 → 7.9 s).
  **`wan-watch.service`** (new, enabled) logs router/internet outages: `journalctl --user -u wan-watch`.
- `~/bin/latency-test.py` + `~/Videos/latency-test-1080p30.mp4` (DP-2 → DP-4 latency; not yet run for real).
- Continuity plan merged (`docs/planning/continuity-plan.md`, PR #1); doc gaps 1–9, 11, 12 fixed (REBUILD for
  26.04, package lists, `replicability/provision/root-setup.sh`, dashboard venv step, quick reference for Sway,
  STATUS "Open items" block). Gap 10 needs a booth session.
- DP-4 TVs are now called **"overflow TVs"** (2× Sony KD-70X690E, chapel / fellowship area) everywhere.
- **11-17 review fixes:** `atem-record.py` socket/thread leak (follower crashed ~every 2 h with the ATEM off) and
  health-check idle mode (board + ATEM off -> one INFO line, exit 0). See STATUS 2026-11-17. Open from the review:
  FreeShow idle CPU (~2.2 cores) and FreeShow remote ports.
- Dashboard venv: stale `.venv-new` shebangs fixed. `sway-bar-status.py` deleted. Casting plan committed.

## Next steps
1. **Sunday 11-22:** first service with the faster reconnect. Afterwards check
   `journalctl --user -u wan-watch` and `journalctl --user -u ffmpeg-srt-relay | grep -E "I/O error|Started"`.
   Record results in STATUS.
2. Ask the operator how the overflow TVs look with the new settings; if still blocky → extender bypass test.
3. When the operator is at the booth (weekday): GNOME fallback check, latency test, sudo items (below).

## Waiting on the operator
- **sudo (weekday, at booth):** delete leftover accounts `companion` (Bitfocus Companion remnants) and `testuser`;
  `sudo replicability/provision/root-setup.sh --check` once. Commands are in STATUS "Open items".
- **GNOME fallback check** (log out of Sway → "Ubuntu" → check apps/outputs → back to Sway); OBS test for the no-PC fallback.
- **Continuity Phase 1** (accounts to church ownership): operator starting "in the next few weeks". UPS: declined.
- Gap 10 (photos, channel map, settings exports): "coming months".
- Overflow-TV glass-to-glass latency: "at some point".

## Cautions
- **No UI/AV changes while a service or stream is live** (Sundays ~09:00–11:00; stream autostarts 09:23).
  Repo edits + read-only checks only; install after the relay has been off ≥5 min (a 8 s reconnect is not "ended").
- **`pkill -f <pattern>` kills the calling shell** if the pattern appears in the command line (happened twice).
  Kill by PID, or use `pgrep` on a pattern the command itself doesn't contain.
- Enabling new boot units was blocked by the permission classifier once; ask the operator first.
- Another Claude session sometimes edits this repo in parallel; check `git status` before committing and don't
  sweep up its uncommitted files without asking.

## Pointers
- `STATUS.md` → "Open items" (top), plus the 2026-11-15 entries: "Viewer reported double audio", "Camera widget".
- `SYSTEM-STATE.md` → "Livestream relay" (internet blips paragraph).
- `docs/planning/continuity-plan.md`, `docs/planning/shared-tv-casting-plan.md`.
- Recent commits:
  ```
  e1c2567 STATUS: camera panel fix verified after reboot; close the open item
  4879008 Shared-TV casting plan (roadmap A8): dedicated media server + identical receiver per TV
  a31391b STATUS: wan-watch enabled at boot (operator approved)
  0def991 Stream: faster reconnect after internet blips; wan-watch outage logger; latency test tool
  a21c40e Dashboard: DP-4 tile is "Overflow TVs"; STATUS: camera fix installed after the service
  ```
