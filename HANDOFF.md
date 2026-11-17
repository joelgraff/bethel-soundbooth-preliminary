# Handoff — 2026-11-17 13:55 CST

## Why
Session switch. Everything committed and pushed (`git status` clean), `install-soundbooth-system.sh --check`
clean, no failed units. Operator is **remote**. Booth **idle**: PreSonus board and ATEM off.
Health: `pass=43 warn=0 fail=0 idle=hardware-off` (expected while off).

## In progress right now
Nothing half-applied. Running and enabled: `booth-alert-watch`, `booth-preflight.timer`, `wan-watch`,
`freeshow-gpu-watch`. `presonus-foh-bridge` retries ~once a minute while the board is off (by design).

## Done since the last handoff (13:55; details in STATUS 2026-11-17 entries)
- **Phone alerts** (new): `booth-notify.sh` -> **Pushover** (primary; operator's iPhone shows banners, confirmed)
  **and ntfy** (second channel/history; on the iPhone ntfy never showed banners). Keys/topic only in
  `~/.config/soundbooth/notify.conf` (mode 600, NOT in git; never print them).
  - `booth-alert-watch.service`: journal -> alerts (stream live / NOT started / dropped -> reconnected / ended,
    internet down/back, capture restarts, ATEM not recording, FreeShow GPU exits). Spooled + resent if offline.
  - `booth-preflight.timer` (5 min): "Ready / NOT ready" ~15 min before each scheduled start (keyed to
    `livestream-autostart.timer`), "Stream not live yet" ~12 min after. `booth-preflight.sh --now` = manual test.
  - Tests: `audio-routing/tests/booth-alerts-test.sh` (dry run, in run-all; 14/14 suites pass).
- Earlier today (in the previous handoff, still true): CMP removed; PreSonus USB recovery layer removed
  (ch 21 analog = regular path); widgets tiled; FreeShow AI + StageShow/ControlShow off; follower leak fixed;
  health idle mode; GPU + WAN watchers.

## Next steps
1. **Sunday 11-22, first real run of the alerts + today's changes.** Expect on the phone: readiness ~09:08,
   "Stream is live", "Stream ended". Afterwards check: alerts arrived and made sense (ask the operator);
   tiled layout survived boot; bridge reconnected after board power-on (`journalctl --user -u presonus-foh-bridge`);
   `journalctl --user -u booth-alert-watch -u wan-watch`; `.../freeshow-gpu/crashes.csv`; FreeShow CPU in
   `~/.local/state/soundbooth/cpu-sample-20261122.csv` (was ~200% during streams); RemoteShow on the phone;
   overflow-TV picture. Record in STATUS; tune noisy/missing alerts.
2. Recommended purchase still open (operator's call): **1 TB SATA SSD as a standby boot copy** (weekly
   automated bootable clone; B450M Pro4 has a free M.2 + SATA). Code can be written/tested before it arrives.
3. Ask what the two USB flash drives are (29 GB "USB DISK 3.2", 58.6 GB "Flash Disk").

## Waiting on the operator
- sudo at the booth: `sudo replicability/provision/root-setup.sh` (also removes the retired presonus-usb-reset
  helper + sudo grant); delete leftover `companion` + `testuser` accounts (commands in STATUS "Open items").
- At the booth: GNOME fallback check, latency test, OBS no-PC test.
- Decisions recorded (don't re-ask): keep FreeShow AI key; decode warning is upstream; no UPS; no hardware
  encoder; overflow TVs stay on the PC; ch 21 primary; Pushover primary for alerts.

## Cautions
- **No UI/AV changes while a service or stream is live** (Sundays ~09:00–11:00; stream autostarts 09:23).
- **After editing a script, run the installer** (`audio-routing/scripts/install-soundbooth-system.sh`) — a
  test against the old `~/bin` copy wasted a round today.
- **`pkill -f <pattern>` kills the calling shell** if its command line contains the pattern. Kill by PID.
- **No `cmd | grep -q` under pipefail** (random false negatives); capture, then match.
- Enabling boot units: the installer does it for units in `ENABLE_UNITS`; ad-hoc `systemctl enable` needs
  operator approval in chat.
- After `swaymsg reload`, run `~/bin/sway-booth-layout.sh`. Test layout changes with `audio-routing/tests/sway-config-test.sh`.
- Another Claude session sometimes edits this repo; check `git status` before committing.

## Pointers
- `STATUS.md` "Open items" + 2026-11-17 entries ("Phone alerts", "Simplifications", "Complexity analysis",
  "System review"); `SYSTEM-STATE.md` → "Phone alerts", audio policy, cockpit widgets.
- Recent commits:
  ```
  6479910 Phone alerts: Pushover as primary delivery (iPhone banners), ntfy kept as second channel
  da159b5 Phone alerts via ntfy: stream live/dropped/ended, internet, capture, recording; pre-service readiness check
  f091739 Simplify: drop the PreSonus USB recovery layer; tile the cockpit widgets instead of floating them
  ff4a032 Remove PTZOptics CMP (operator): units, launcher, watcher, health check, dashboard entries
  9f1cf76 FreeShow: StageShow + ControlShow servers off (operator); only RemoteShow :5510 stays
  ```
