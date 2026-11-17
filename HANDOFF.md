# Handoff — 2026-11-17 12:25 CST

## Why
Session switch. Everything committed and pushed (`git status` clean), `install-soundbooth-system.sh --check`
clean, no failed units. Operator is **remote**. Booth **idle**: PreSonus board and ATEM off.
Health: `pass=43 warn=0 fail=0 idle=hardware-off` (expected while off).

## In progress right now
Nothing half-applied. Watchers collecting evidence (none have logged anything yet):
- `freeshow-gpu-watch.service` (enabled, 100 MB cap): FreeShow GPU-process exits -> `~/.local/state/soundbooth/freeshow-gpu/`.
- `wan-watch.service` (enabled): router / internet outages.
- `presonus-foh-bridge` is in a slow retry loop (every ~60 s) while the board is off — by design now (see below).

## Done today, 11-17 (all installed + verified; details in STATUS 11-17 entries)
- atem-record follower socket leak fixed; health check idle mode ("Booth hardware off").
- FreeShow: AI assistant off (idle CPU ~228% -> 5%); StageShow + ControlShow servers off (only RemoteShow :5510).
- **CMP removed** (repo, units, health, dashboard, app on disk; config archived in ~/.local/share/soundbooth/).
- **PreSonus USB recovery layer removed** (usb-watch, recover, root reset helper + sudo grant, loopback check).
  The bridge never gives up now (back-off 5 s -> 60 s). **Channel 21 (analog) is the regular app-audio path**; USB secondary.
- **Cockpit widgets are TILED** (not floating): FreeShow 1640 | Spotify 860 | [Camera 470x760 / Ops] | Livestream 470,
  built by `sway-booth-layout.sh` (nested pairs; `--widgets` re-places the column when a widget appears). Guard,
  fixers and the 940 px gap removed. Applied live 12:13; booth looks as before.
- Off-screen "Subsplash Dashboard" = the booth browser; re-parked (Super+5 shows it in place).
- Complexity analysis summarized in STATUS ("Complexity analysis; PTZOptics CMP removed").

## Next steps
1. **After Sunday 11-22** (first service with all of this): check
   - the booth layout survived boot (widgets tiled in the right column; `swaymsg -t get_tree`),
   - the bridge reconnected after the board powered on (`journalctl --user -u presonus-foh-bridge`),
   - `journalctl --user -u wan-watch`, `.../freeshow-gpu/crashes.csv`, FreeShow CPU in
     `~/.local/state/soundbooth/cpu-sample-20261122.csv` (was ~200% during streams), SRT drops/reconnects.
   - Ask whether RemoteShow still connects on the operator's phone, and how the overflow TVs look.
   Record results in STATUS.
2. Remaining simplification candidates (operator to choose): GNOME fallback (after a disk image).

## Waiting on the operator
- **sudo at the booth:** `sudo replicability/provision/root-setup.sh` (now also REMOVES the retired presonus-usb-reset
  helper + sudo grant); delete leftover `companion` + `testuser` accounts (commands in STATUS "Open items").
- At the booth: GNOME fallback check; latency test (`~/bin/latency-test.py measure`); OBS no-PC test.
- Decisions recorded (don't re-ask): keep FreeShow AI key; decode warning is upstream; no UPS; no hardware encoder;
  overflow TVs stay on the PC (ATEM HDMI 2 = Camera 3 to FOH, HDMI 1 = multiview); ch 21 primary.
- Continuity Phase 1 (accounts) "next few weeks"; gap 10 "coming months".

## Cautions
- **No UI/AV changes while a service or stream is live** (Sundays ~09:00–11:00; stream autostarts 09:23).
- **`pkill -f <pattern>` kills the calling shell** if its command line contains the pattern (happened 3x). Kill by PID.
- **Enabling boot units needs operator approval in chat** (permission classifier blocks it otherwise).
- After `swaymsg reload`, run `~/bin/sway-booth-layout.sh` (or Super+Shift+L) — the layout is not in the config.
- Remote clicks into FreeShow: only `swaymsg 'seat seat0 cursor set X Y'` + `cursor press/release button1` work.
  FreeShow quits only via its "Are you sure?" dialog; edit `~/.config/freeshow/settings.json` only while it's closed.
- Headless Sway tests: `audio-routing/tests/sway-config-test.sh` (real config, stand-in windows) — use it before
  touching the live layout.
- Another Claude session sometimes edits this repo; check `git status` before committing.

## Pointers
- `STATUS.md` "Open items" + the three 2026-11-17 entries; `SYSTEM-STATE.md` audio policy, cockpit widgets, FreeShow.
- `docs/planning/continuity-plan.md`, `docs/upstream/freeshow-hw-decode-probe.md`.
- Recent commits:
  ```
  91f0ff9 STATUS: stranded booth browser re-parked (was the off-screen Subsplash window)
  f091739 Simplify: drop the PreSonus USB recovery layer; tile the cockpit widgets instead of floating them
  ff4a032 Remove PTZOptics CMP (operator): units, launcher, watcher, health check, dashboard entries
  9f1cf76 FreeShow: StageShow + ControlShow servers off (operator); only RemoteShow :5510 stays
  64e4393 FreeShow AI assistant off: idle CPU ~228% -> 5% (floating button animation)
  ```
