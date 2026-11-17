# Handoff — 2026-11-17 11:15 CST

## Why
Session switch at the end of a long session (11-15 → 11-17). Everything is committed and pushed; `git status` clean;
`install-soundbooth-system.sh --check` clean. Operator is **remote**. Booth is **idle**: PreSonus board and ATEM off.
Health: `pass=44 warn=0 fail=0 idle=hardware-off` (expected).

## In progress right now
Nothing half-applied. Two watchers are collecting evidence (nothing to do until they log something):
- **`freeshow-gpu-watch.service`** (new 11-17, enabled): FreeShow's GPU process exited 5x on 11-15/16
  (`exit_code=512` = status 2, no dump, no kernel errors). Samples GPU every 30 s to
  `~/.local/state/soundbooth/freeshow-gpu/gpu-samples.csv`; per exit a `crash-<time>/` bundle + `crashes.csv` line.
  **100 MB cap** on that dir (operator). None since the AI button was turned off (11-17 10:30) — see whether they stop.
- **`wan-watch.service`** (11-15, enabled): logs router/internet outages. None logged yet.

## Done 11-17 (installed + verified)
- `atem-record.py`: socket/thread leak fixed (follower crashed ~every 2 h with the ATEM off). `close_atem()`.
- Health check **idle mode**: board + ATEM both off and no stream -> one INFO line, exit 0; Health widget shows
  "Booth Hardware Off". `SOUNDBOOTH_HEALTH_IDLE_MODE=0` = old behaviour. 12 new unit checks.
- **FreeShow idle CPU ~228% -> 5%**: its AI assistant's floating button animated nonstop. Set `ai.enabled=false` in
  `~/.config/freeshow/settings.json` (backup `.bak-20261117-before-ai-off`), FreeShow restarted, windows back in place.
- Draft upstream report (not filed): `docs/upstream/freeshow-hw-decode-probe.md`.
(11-15/16 work — camera panel fix, SRT reconnect speed-up, latency test, continuity doc gaps — is in STATUS.)

## Next steps
1. **After Sunday 11-22** (first service with the faster SRT reconnect and FreeShow AI off):
   - `journalctl --user -u wan-watch`, `journalctl --user -u freeshow-gpu-watch`, `cat ~/.local/state/soundbooth/freeshow-gpu/crashes.csv`
   - CPU during the stream: `~/.local/state/soundbooth/cpu-sample-20261122.csv` (FreeShow column was ~200% before;
     expect much lower) and whether the localhost "Packet corrupt" / corrupt MJPEG frames went away.
   - Record results in STATUS.
2. If GPU exits recur: compare `gpu-samples-before.csv` in the bundles (VRAM/GTT growth? temp? load?) and the
   journals; check the timing against what FreeShow was doing.
3. Ask the operator how the overflow TVs look with the new picture settings.

## Waiting on the operator
- At the booth (weekday, sudo): delete leftover `companion` + `testuser` accounts; `sudo replicability/provision/root-setup.sh --check`;
  GNOME fallback check; latency test (`~/bin/latency-test.py measure`); OBS no-PC fallback test.
- Decisions recorded (don't re-ask): **keep** the FreeShow AI API key; the decode-probe warning is **upstream's**;
  **no UPS**. Continuity Phase 1 (accounts) "next few weeks"; gap 10 "coming months".
- Open review item: FreeShow remote servers on all interfaces (5510 has a 4-digit PIN; 5511/5512 none) — not decided.

## Cautions
- **No UI/AV changes while a service or stream is live** (Sundays ~09:00–11:00; stream autostarts 09:23). An install
  waits until the relay has been off ≥5 min (a reconnect is not "ended").
- **Enabling new boot units is blocked by the permission classifier** unless the operator approves in chat.
- **`pkill -f <pattern>` kills the calling shell** if the pattern is in its own command line. Kill by PID.
- Clicking FreeShow remotely: xdotool clicks do NOT reach it; `swaymsg 'seat seat0 cursor set X Y'` + `cursor press/release
  button1` does. FreeShow ignores SIGTERM until its "Are you sure you want to quit?" dialog is answered.
- FreeShow rewrites `settings.json` on quit: edit it only while FreeShow is closed.
- Another Claude session sometimes edits this repo; check `git status` and don't commit its files without asking.

## Pointers
- `STATUS.md` → "Open items" (top); 2026-11-17 entry "System review"; 2026-11-15 entries (double audio, camera widget).
- `SYSTEM-STATE.md` → "Livestream relay" (internet blips), session apps (FreeShow AI off).
- `docs/planning/continuity-plan.md`, `docs/planning/shared-tv-casting-plan.md`, `docs/upstream/freeshow-hw-decode-probe.md`.
- Recent commits:
  ```
  8552460 freeshow-gpu-watch: 100 MB cap on its state dir (oldest bundles first, then samples); enabled at boot
  aa0ab40 freeshow-gpu-watch: record context on FreeShow GPU process exits; upstream draft for the decode-probe warning
  64e4393 FreeShow AI assistant off: idle CPU ~228% -> 5% (floating button animation); STATUS + SYSTEM-STATE
  b974221 Fix atem-record-follow socket/thread leak; health check reports "booth hardware off" once
  778637f HANDOFF for the next session; STATUS: outage confirmed by IT, overflow TV settings changed
  ```
