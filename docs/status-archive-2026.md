# STATUS archive — sections before 2026-11-19 (Jul–Sep moved out of STATUS.md on 2026-11-08; Oct–2026-11-18 on 2026-12-23)

Newest first, unchanged text. Live status: ../STATUS.md. Architecture truth: ../SYSTEM-STATE.md.

## 2026-11-18 — Stream mix confirmed: FlexMixes 1 & 2 -> ATEM
- Operator: the board sends a **stereo stream mix to the ATEM via the 32SX's FlexMixes 1 & 2**. Guide
  (`portal/field-guide.html`: wire now solid, labelled "FlexMix 1–2 (stereo)", note + sound-paths card) and the
  video (`scenes.html` wire + label, narration line in "The livestream") updated; video rebuilt `--engine clone`
  (previous copy `~/Videos/soundbooth-intro.prev.mp4`). Recorded in `docs/equipment-and-connections.md` and
  SYSTEM-STATE. **Republished 2026-11-22 (v7, repo copy incl. FlexMix 1-2, Stop Livestream, chat retired)**: publish
  `portal/field-guide.html` to the guide URL and upload the new MP4, or fold into the video-link change.

## 2026-11-18 — Newcomer intro video (synthetic narration)
- `~/Videos/soundbooth-intro.mp4` (4.5 min, 1080p, 9 MB; not in git). Embedded at the top of the Field Guide
  artifact (asset store; guide now declares the `assets` capability). Built by `docs/video/build-video.py`:
  48 narration lines (each = one visual step in `scenes.html`), Piper TTS (`~/.local/share/soundbooth/tts-venv`,
  voice `en_US-lessac-high` in `~/.local/share/soundbooth/tts-voices/`), `render.js` renders transition frames,
  ffmpeg holds + muxes (loudnorm, peak -1.2 dB). Rebuild after editing lines: ~1.5 min (voice cached in
  `~/.cache/soundbooth-video/tts`). Never build during a service.
- Unconfirmed claim in the narration (same as the guide's dashed line): "the board sends a separate stream mix
  to the ATEM". Confirm the cable, then fix the line if wrong.
- **Narration now in the operator's own voice** (operator approved the samples): Chatterbox voice clone (MIT, CPU,
  `~/.local/share/soundbooth/clone-venv`, Python 3.11 via uv; needed `setuptools<81` for the Perth watermarker,
  which stays on). Reference: 18.6 s of the operator's own recording, in `~/.local/share/soundbooth/voice-ref/`
  (mode 700, not in git). `build-video.py --engine clone` -> 5.0 min video; 48 lines in ~25 min of CPU, cached.
  Stock-voice version kept as `~/Videos/soundbooth-intro-stock.mp4`. Guide's player now plays the cloned version
  (old asset deleted) and says it is AI-generated from the steward's recordings.
- Voice test page (private): https://claude.ai/artifact/RemU5LwRsEFeXEt87veiET

## 2026-11-18 — Soundbooth Field Guide (illustrated) + portal refresh
- **Field Guide** published as a private Claude artifact (operator's account; share from its Share menu):
  https://claude.ai/artifact/QBqCgCXdSXsFWmjT56ZKXf . Source kept in the repo as `portal/field-guide.html`
  (the artifact's publish source: no <!doctype>, the publisher wraps it; opens fine from file:// too).
  Sections: signal flow, a normal Sunday, four screens, booth screen, sound paths, phone alerts, fixes, helpers,
  glossary. No addresses/keys/names. **To confirm:** the cable carrying the board's stream mix into the ATEM
  (drawn dashed) — not documented anywhere. Keep the guide in step with SYSTEM-STATE when the booth changes.
- `portal/index.html` rewritten: points to the guide; stale GNOME keys, USB-as-FOH, VLC and qpwgraph removed.
- Dashboard Services label "Sanctuary TV Display" -> **"Overflow TV Display"** (+ the stop-confirm text);
  dashboard restarted to reload its cached list; verified through the API.

## 2026-11-17 — Phone alerts (ntfy) built and live
- Operator's choice from the "one thing with significant benefit" discussion (runner-up to a standby boot SSD,
  which is still recommended: spare 1 TB SSD + weekly bootable copy). Public ntfy.sh, random topic in
  `~/.config/soundbooth/notify.conf` (not in git); operator has the app.
- New: `booth-notify.sh` (send, dedupe, auto priority, spool + resend when offline), `booth-alert-watch.service`
  (journal -> alerts; no existing service changed), `booth-preflight.timer/.service` (ready/not ready 15 min
  before each scheduled start; "not live yet" 12 min after). Installed, enabled, running 12:51.
- Tested: `booth-alerts-test.sh` 18 checks (dry run); real sends 12:51: "Booth alerts: test" and a live
  readiness check ("NOT ready": board + ATEM off) — both accepted by ntfy (HTTP 200). **Operator to confirm they
  arrived.** First real use: Sunday 11-22 (readiness ~09:08, live, ended).
- Slip: the first test used `cmd | grep -q` under pipefail (the known race); fixed to capture-then-match.
- **iPhone: ntfy messages arrived in the app but never as banners** (resubscribed; Focus allowed; banners on;
  all 4 messages confirmed on the ntfy.sh server). **Switched primary delivery to Pushover** (operator already had
  it): app "Soundbooth", keys in notify.conf; validate OK (device "iphone"); **banner confirmed by the operator**.
  booth-notify sends to every configured service; an alert counts as sent if either accepts it.
  Slip: the first Pushover test went out through the old ~/bin copy (repo edited, not installed) — always run the
  installer after editing a script.

## 2026-11-17 (afternoon) — Simplifications: USB recovery layer out, widgets tiled
- **Overflow TVs stay on the PC (operator):** ATEM HDMI 2 carries Camera 3 (FreeShow) to the FOH TVs most of the
  time and is switched to the camera only occasionally; the overflow TVs need program. Different content, so no
  splitter; the ffplay/DP-4 path stays. No hardware encoder either.
- **USB audio escalation/recovery removed (operator):** deleted `presonus-usb-watch` (+unit, no-reset drop-in),
  `presonus-recover.sh`, `presonus-usb-reset` + `install-usb-reset-helper.sh` + `sudoers.d/presonus-usb-reset`,
  `presonus-loopback-check.py`, `tests/usb-reset-checklist.md`. Watcher stopped/disabled, installed copies removed.
  The watcher's one useful job (restart the bridge when the board powers on) moved into the bridge unit:
  `StartLimitIntervalSec=0`, `RestartSteps=6`, `RestartMaxDelaySec=60` (measured retries 10/14/20/28/42/62/62 s with
  the board off). Channel 21 (analog) is the regular path; USB return secondary. SYSTEM-STATE audio policy corrected.
  **Operator, with sudo:** `sudo replicability/provision/root-setup.sh` now REMOVES `/usr/local/sbin/presonus-usb-reset`
  and `/etc/sudoers.d/presonus-usb-reset` (copies to /root); `--check` flags them until then.
- **Widgets tiled, not floating (operator never wanted floating):** booth = FreeShow 1640 | Spotify 860 |
  [Camera 470x760 / Ops] | Livestream 470, built as nested pairs (Sway's `resize set` spreads over all siblings; a
  flat row never converged). `assign` to booth + `for_window ... exec sway-booth-layout.sh --widgets` re-places the
  column after a widget restart; layout runs serialized with flock. Removed: `gaps right 940`, `sway-booth-guard.py`,
  `sway-fix-widgets.sh`, the waybar fix-widgets drop-in; widget launchers skip `settle` under Sway (GNOME unchanged);
  Files overlay geometry 2500,36 940x1404. `sway-config-test.sh` now checks exact geometry, restart re-placement,
  floating->tiled conversion and unplug. **Applied live 12:13** (reload + layout); looks as before (widgets 10 px
  wider, 12 px gap gone, Ops 24 px taller). Widgets now only on the booth workspace (dash/panels use full width).
  Slips while doing it: the first live run missed the still-floating widgets (fixed + tested); a test `pkill -f`
  killed the caller shell (test now kills by PID; orphaned headless test sway cleaned up).
- **Off-screen "Subsplash Dashboard" window = the booth web browser** (Vivaldi, the Super+5 Web overlay) stranded at
  x=390178 (cause unknown; it was already there before the reload). Re-parked with `sway-slot.sh web --park`
  (operator chose this over closing): browser and tabs untouched; Super+5 shows it at 0,36 1640x1404 (verified).

## 2026-11-17 — Complexity analysis; PTZOptics CMP removed
- **CMP removed (operator):** launcher, watcher, both units, the health check `camera-mgmt` + its unit tests,
  the installer's must-not-enable entries, the dashboard "Camera Preview" group + "Restart Camera Preview" quick
  action, and the app on disk (`~/AppImage/Camera-Management-Platform-1.9.7*`, ~375 MB) + `~/.cmp_config`.
  Config kept as `~/.local/share/soundbooth/cmp-config-20261117.tar.gz` (24 KB; may hold preset names). Camera
  control = the camera widget (`ptz.py`); presets live on the camera. Dashboard restarted to drop the cached list.
- **Complexity analysis (scripts ~10.1k lines, 38 units):** about half is accidental, from design choices rather
  than needs. By area: PC as video path (ATEM USB capture, ffplay on DP-4, SRT encode) ~2.6k; app audio over the
  PreSonus USB link ~1.9k; floating widget windows + placement ~1.4k; GNOME fallback ~0.9k; livestream automation
  ~0.9k; health/installer ~1.6k. Commits and STATUS mentions concentrate in capture, Sway/widgets and PreSonus.
  Agent-hard parts are not the code volume but physical-layer faults, interactions between guards, and faults that
  only reproduce live.
- **Operator answers (2026-11-17), shaping what is worth doing:**
  - ATEM outputs: USB 1/2 = recording SSD + PC; HDMI 1 = multiview monitor; HDMI 2 = probably the **FOH TVs**
    (camera/program on them). **To verify at the booth** — the equipment doc says DP-2 drives the FOH extender
    directly. If the FOH TVs show ATEM program, a 1x2 HDMI splitter on that output could also feed the overflow
    extender and retire the ffplay/DP-4 path.
  - **Channel 21 (analog line-out) is used regularly** for app audio; the USB return is "nice to have", kept
    working for occasional use. SYSTEM-STATE still calls USB the default FOH path: correct it after confirming.
    Note: the stream mix **is** recorded over USB every service (`stream-audio-follow`, ~700 MB/week since 10-25).
  - Floating widgets were chosen for modular columns; a single tiled page is fine if it looks the same.
  - No hardware encoder for now (ATEM SRT unreliable; one PC keeps flexibility and automation).
- **Candidate simplifications left:** splitter for the overflow TVs (after verifying HDMI 2); demote the PreSonus
  USB bridge's self-healing layer if ch 21 is primary; widgets as tiled containers or one page; GNOME after a disk image.

## 2026-11-17 — System review: two bugs fixed (follower socket leak, health check noise when idle)
- **`atem-record-follow` socket/thread leak (fixed, installed, follower restarted 08:4x):** pyatem has no close(); each
  `AtemProtocol` opens a UDP socket + a socketpair + an "atem-udp" thread that never ends. `connect()` dropped failed
  attempts without releasing them, and the follow loop abandoned the old session on every reconnect (incl. the
  deliberate idle refresh, so it leaked with the ATEM on too). With the ATEM off it hit 1024 fds and died with
  "Too many open files" every ~1 h 54 min (10-13x/day since 2026-11-08). New `close_atem()` stops the thread via
  pyatem's own OSError exit path and closes all three sockets. Test: 4 failed connects left 12 sockets + 4 threads
  before, 0 + 0 after; live follower steady at 2-5 sockets over 3 min (was +9/min).
- **Health check idle mode (fixed, installed):** board + ATEM both off and no stream live -> one INFO line
  ("Booth hardware off ... N results hidden") instead of ~9 FAIL / ~7 WARN; exit 0. One device missing or a live
  stream still reports in full. Also hides capture "inactive" (it restart-loops without /dev/video0).
  `SOUNDBOOTH_HEALTH_IDLE_MODE=0` restores the old output. JSON gains `idle`, `idle_skipped`; the Health widget
  shows "Booth Hardware Off" + the INFO line. 12 new unit checks (health-check-unit: 52/52); all 13 suites pass.
- **Review findings still open** (see Open items): FreeShow idle CPU, FreeShow remote ports.

## 2026-11-15 — Viewer reported "double audio" that cleared up by itself
- **Our side, from the journal:** the SRT link to Subsplash broke **twice**: 10:35:20 and 10:36:51
  (`Error submitting a packet to the muxer: Input/output error` → relay exit 251). systemd restarted
  the relay after 8 s each time; the stream ran on from 10:37:07. The capture never stopped (no audio
  wedge, `ffmpeg-capture-watch` silent), so nothing in our encode can double the audio: it is one ATEM
  input, no mixing.
- **Most likely:** Subsplash's player re-joining the reconnected stream replayed or overlapped a few
  seconds of audio, which would sound doubled and then clear up. Not confirmed: ask the viewer for the time,
  and listen to the Subsplash recording around 10:35-10:37.
- Also seen: stream-leg UDP "Packet corrupt" 10:08-10:16 (video only, dropped by the relay) and 7 corrupt
  ATEM MJPEG frames during the service; load average 14-17 that morning.
- **Root cause (2026-11-15 analysis): a short internet-side outage, not the PC and not Subsplash.** In the same
  minute Tailscale's TCP connections to two unrelated hosts (control 192.200.0.106, DERP 199.38.182.118) were
  reset by peer (10:35:35, 10:35:59, 10:36:07). The LAN stayed up: the camera (other subnet, through the router)
  never went unreachable, so the router was routing; the WAN/NAT side or the ISP dropped. CPU, encoder speed,
  frame drops and upload (~7 Mbps of a 25 Mbps line) were all normal. The relay has no other I/O failures in the
  logs since October; earlier Tailscale resets were all overnight (02:00-04:00: ISP/router maintenance).
- **Why it became an audible fault:** libsrt declares the link dead after 5 s without the peer (its default
  peer-idle timeout), the relay exits, systemd waits 8 s, and the relay reconnects. Subsplash's player re-joining
  the new connection is what viewers heard as doubled audio.
- **Internet outage confirmed by church IT (operator, 2026-11-15).** Remediation (2)-(4) superseded by the
  2026-11-15 ~16:55 reconnect speed-up + wan-watch (open items). Original proposal: (1) church IT: router/ISP logs for 10:35-10:37 to name the WAN event;
  (2) let SRT ride through short outages instead of reconnecting: test after a service whether ffmpeg's SRT
  `timeout` raises the peer-idle timeout, with a local listener paused for 8 s; (3) RestartSec 8 -> 2 s for
  faster recovery when it does break; (4) log a WAN probe (gateway + public host every 2 s) while live,
  so the next drop is timed and placed.

## 2026-11-15 — Camera widget lands in the middle of DP-1 after boot (fixed; installed 2026-11-15 10:54; verified after the 11:09 reboot: settled at 2512,36 in 10 s)
- **Cause (reproduced on a headless test sway with real Vivaldi):** under Sway an X11 move (`xdotool windowmove`, and
  Chromium's own `--window-position`) is a configure request; Sway answers it for a floating window by **re-centring it
  in the workspace** (2512,28 -> 1020,358). `widget-window-ctl.sh settle` kept doing that, and `--sync` then **hung**
  waiting for a move Sway never makes (camera's settle ran 08:10 -> 08:21 on 2026-11-15). The guard and
  `sway-booth-layout.sh` fixed it at 08:10, then the late settle re-centred it with nothing left to fix it.
- **Fix:** `widget-window-ctl.sh move` uses `swaymsg ... move absolute position` under Sway (xdotool kept for GNOME).
  Also unified the Sway y to **36** (below waybar): `sway-booth-guard.py` and the camera/livestream launchers still used 28.
  Tested: patched settle -> 2512,36 in ~9 s, no hang. `tests/run-all.sh` 13/13 pass.
- **To install (after service):** copy `audio-routing/scripts/{widget-window-ctl.sh,sway-booth-guard.py,start-widget-camera.sh,start-widget-livestream.sh}`
  to `~/bin`, restart the guard (`pkill -f sway-booth-guard.py; swaymsg exec ~/bin/sway-booth-guard.py`); verify at next reboot.

## 2026-11-08 (afternoon) — System analysis follow-through (see docs/system-analysis-2026-11-08.md)
- **Done + installed:**
  - Preview tiles: `-skip_loop_filter all`, UDP fifo 100000 → RSS **2.2 GB → 0.4 GB**, CPU 66% → 56%.
    Keyframes-only is now the **default** (operator: 2 s refresh is fine) → **~3% CPU, ~140 MB per tile** (was ~35%/~1.1 GB).
  - `hdmi-preview-grim`: full-size PPM + ImageMagick `-scale`, every 2 s (grim's `-s` scaler was the cost; its JPEG is
    disabled in this build) → ~0.09 vs 0.30 CPU-s per grab, ~6-7x less overall.
  - **pipefail + `cmd | grep -q` race** (SIGPIPE → false "not found", 293/2000 measured): 12 scripts now use `pipe_has`.
    Health check was flaky (~1 in 4 runs warn/fail) → 10/10 clean (52/0/0). Also ensure-audio-routes PreSonus port detection.
  - Health: sway-aware display check replaces the GNOME XAUTHORITY false WARN.
  - watch-lib: junk lines no longer count as restarts; capture watchdog catches an ffmpeg that never writes progress.
  - New tests: livestream-camera-watch (8), ffmpeg-capture-watch (13), boot-gate (9), watch-lib (6); **`bash tests/run-all.sh`**
    (`--quick`, `--live`) — all pass. Run it before any `~/bin` install.
  - User units: masked spice-vdagent, ubuntu-insights timers, ubuntu-report. Dashboard manifest DP-2/DP-3 preview →
    `hdmi-preview-grim.service`. (gnome-remote-desktop / hdmi-preview / display-layout-guard were briefly disabled, then
    **restored** in the GNOME-leftovers pass — they are the GNOME fallback's units, gated to GNOME.)
  - Repo: removed VLC launchers, keyring one-off, booth-multiview; `~/bin` copies renamed `*.retired-20261108`.
    STATUS pre-October → `docs/status-archive-2026.md`.
- **System cleanup APPLIED by operator (verified 2026-11-08):** snap refresh Mon–Fri 02:00–04:00 (next: Mon 02:00); package
  upgrades Mon–Sat 03:00 only; Open WebUI + docker removed (8080 closed); Companion removed (8000 closed); libvirt/Samba/CUPS/
  ModemManager disabled (139/445/631 closed); dragon/snap-store/kf6/lxqt snaps + old revisions removed; journald capped 300M;
  rc configs purged. **Root fs 85% → 65% (16 GB free).** AV services all still active, no failed units.
- **Measured FOH software-audio latency ≈ 73 ms** before the console (PW graph 21 + parec 21 + aplay/USB 31). FreeShow video
  audio lags picture noticeably (> ~45 ms). Rehearsal experiment (not live): PipeWire min-quantum 512 + `PRES_FOH_LATENCY_MS=10`
  (est. ~37 ms) — watch bridge underruns + PreSonus USB health; revert if any dropout.
- **GNOME leftovers pass (done):** operator chose to **keep GNOME as a working fallback**. Restored display-layout-guard (+test,
  unit) and the GNOME preview mapping I had removed; installer enables the GNOME-gated units again; all GNOME-only files labelled
  `GNOME FALLBACK ONLY`; SYSTEM-STATE "GNOME fallback session" documents the set. Removed `capture-screen.py` (grim/Playwright
  replace it). `vlc-display-lib.sh` → `display-env-lib.sh` (compat symlink in `~/bin`). Health `session-apps` rewritten for sway
  (sway config launches each app + key windows on the right outputs; GNOME branch for the fallback) — 13 new unit checks; the health
  unit tests now test the repo copy first, not `~/bin`. Live health 59/0/0 with gear on.
- **Still open:** back-TV glass-to-glass measurement (phone filming a clock on camera + TV).

## 2026-11-08 (after service) — Boot-settle gate + watchdog + banner INSTALLED
- Installed to `~/bin` (backups `*.bak-20261108`): `soundbooth-health.sh`, `ffmpeg-capture-watch.sh` (restarted), `start-ffmpeg-capture.sh`
  (new boot-settle gate; takes effect at next boot — later restarts skip it). Dashboard backend restarted; livestream widget relaunched.
- Hypothesis check across 17 boots: only today's start exceeded ~16 s of startup dup frames (495 = 16.5 s; next worst 12.9 s → 6 xruns),
  and only it wedged — consistent with the ~16 s audio thread_queue tipping point. Capture started 14 s after boot, same 3 s as sway/FreeShow.
- Verified: gate end-to-end (settled: passes in 10 s; 12 cores loaded: holds to cap then starts), watchdog shows "Capture starting" during the
  gate (no false stall), widget banner red/amber/hidden on the real DP-1 widget (grim), `/api/capture-health` live.
- Decided (see chat): **not** shrinking `thread_queue_size` (doesn't fix the mechanism; 8192 was a July fix). **Wallclock timestamps
  (`-use_wallclock_as_timestamps 1`)**: only after a reproduction + lip-sync A/B on a non-service day.
- **Reboot test 10:51 (camera on): PASS.** Gate held 55 s: CPU idle was fine (55-73%) by uptime 40 s, but the **ATEM delivered 0/90 video
  frames until ~uptime 60 s** — so the old script started ffmpeg ~40 s before any video existed, which is the likely real trigger of the
  startup dups (not only CPU). Passed 2/2 at uptime 66 s. Result: dup_frames=2 (vs 495 this morning), 0 ALSA xruns, PCM RUNNING and drained,
  watchdog "Capture healthy" (cpu ~509%). Boot-to-feed now ~70 s.
- **Next boot — verify the gate (operator rebooting with camera on, 2026-11-08):**
  ```bash
  journalctl --user -u ffmpeg-capture -b --no-pager -a -o short-precise | tr '\r' '\n' | grep -a -E "gate|Started ffmpeg"   # how long it held, why
  journalctl --user -u ffmpeg-capture -b --no-pager -a -o cat | tr '\r' '\n' | grep -a -oE "speed= *[0-9.]+x|dup=[0-9]+" | head -14   # startup speed/dups (want dup << 480)
  journalctl --user -u ffmpeg-capture -b --no-pager -a | tr '\r' '\n' | grep -aci "ALSA buffer xrun"   # want single digits
  cat ~/.local/state/soundbooth/capture-watch.json; journalctl --user -u ffmpeg-capture-watch -b --no-pager -o cat | tail -5
  ```
  Pass = gate logged pass/timeout, startup dups well under ~480, xruns single digits, watchdog ok, widget banner hidden.
- UI checks: Playwright 1.65.0 in `~/node_modules` (`NODE_PATH=$HOME/node_modules`), headless Chromium works.

## 2026-11-08 — Live: clicking on livestream + back TV = ffmpeg-capture ATEM audio wedge (FIXED live by restart; fixes installed after service — see above)
- **Symptom:** clicking on Subsplash stream AND back TV (DP-4) — both fan out of `ffmpeg-capture`, so the fault is at/before capture.
- **Cause:** ffmpeg stopped draining `plughw:Extreme,0`. `/proc/asound/Extreme/pcm0c/sub0/status` showed appl_ptr frozen while hw_ptr ran,
  the 2 s buffer (96000 frames) hit XRUN, sat ~2.5 s, recovered, repeat (~5 s cycle). **1366** "ALSA buffer xrun" lines 07:51-09:46 vs 13 on
  11-01. Wedged from capture start; machine had **fresh-booted at 07:51:38** (so not a stale week-long session). CPU/load matched 11-01
  (capture ~473%, load1 ~19-21), USB topology fine (32SX bus 3, ATEM bus 5), USB drives idle. Root cause of the input-thread block still unknown
  (suspect ffmpeg internal queue / mux interleave backpressure).
- **Fix (operator-approved, live):** `systemctl --user restart ffmpeg-capture` at 09:46:19; display + relay back 09:46:24; Subsplash event
  survived; operator confirmed audio good in room and online. 0 xruns afterward, appl_ptr tracks hw_ptr ~0.25 s behind.
- **Why nothing alarmed:** `soundbooth-health.sh` program-audio grepped `journalctl` without `-a`; ffmpeg's xrun warning shares a line with its
  `\r` progress output so journald stores it as `[blob data]` → counted **1** instead of 1366 → PASS. `ffmpeg-capture-watch` only checks CPU
  (stayed high).
- **Done (repo, committed):** health check now uses `journalctl -a` + `grep -a`, adds a last-5-min rate (≥3 → FAIL "xrunning NOW"), and a live
  PCM probe (XRUN state, or hw advancing with 0 frames read in 1 s → FAIL). Replayed against this morning: FAIL (59 in 5 min); post-restart: PASS.
- **Operator decision:** alert **and auto-restart** when the feed is unconsumable (audio/video corruption or failure).
- **Done (repo, committed, NOT INSTALLED):** `ffmpeg-capture-watch.sh` now also checks (a) ATEM audio wedge — 1 Hz PCM samples (XRUN state /
  appl_ptr frozen) + `journalctl -a` xrun count, 2 consecutive bad polls (~70 s) → restart; (b) encoder output stalled (progress out_time not
  advancing >15 s) → restart at once; (c) frozen input video (>30% dup frames per poll) x2 → restart. Same rate limits (≥180 s apart, ≤4/h).
  Writes `~/.local/state/soundbooth/capture-watch.json`; dashboard `GET /api/capture-health` (`app/capture_watch.py`); livestream widget
  shows a red banner (problem now / limit reached) or amber (auto-restarted in last 15 min); stale file → amber "watchdog not reporting".
  Tested: dry run vs live (ok), fakes for audio wedge / frozen video / stalled encoder (all fail+would-restart), healthy fakes (ok). Banner not
  yet seen rendered (needs backend restart).
- **AFTER SERVICE (install):**
  1. `cp ~/bin/soundbooth-health.sh{,.bak-20261108} && cp audio-routing/scripts/soundbooth-health.sh ~/bin/`
  2. `cp ~/bin/ffmpeg-capture-watch.sh{,.bak-20261108} && cp audio-routing/scripts/ffmpeg-capture-watch.sh ~/bin/ && systemctl --user restart ffmpeg-capture-watch`
     (restarts only the watcher, not the capture)
  3. restart the dashboard backend, reload the livestream widget; check banner with a fake state file; then update SYSTEM-STATE (watchdog section).
- **Likely cause (hypothesis, from data):** this morning's capture started at 0.16x speed and duplicated ~470 video frames (~16 s) in its first
  minute — right after boot, with everything launching at once. Audio input queue `-thread_queue_size 8192` × 94-frame packets ≈ **16 s**: ffmpeg's
  scheduler keeps audio/video in timestamp step, so with video ~16 s "behind" it stops pulling audio, the queue fills, the ALSA demux thread
  blocks, and the 2 s ALSA buffer overflows every cycle (self-sustaining). Restart on a settled system: 1 dup, 0 xruns. 11-01 had ~300 startup
  dups and only 13 xruns (below the tipping point). Mitigations to try: delay capture start after boot until video is flowing; smaller audio
  thread_queue; `-use_wallclock_as_timestamps 1` on both inputs. The watchdog covers it meanwhile (auto-fix ~2-3 min after boot).

## 2026-11-01 — Booth app slots + numbered bar buttons (INSTALLED, committed ab056c1)
- `sway-slot.sh <app>` (installed in `~/bin`): base layout **FreeShow | Spotify | panels** (panels = camera/livestream/ops widgets); overlays swap in per slot, one at a time: **left** (over FreeShow) Web, Terminal; **middle** (over Spotify) Claude; **right** (over panels) Files. Geometry: left 0,36 1640x1404; middle 1640,36 860x1404; right 2512,36 928x1404.
- Bar: left = `1 FreeShow 2 Spotify 3 Panels 4 Claude 5 Web 6 Terminal 7 Files` + Apps; centre = Help, Hide, Windows, Close; right = clock/Logout/Restart/Shutdown. Keys Super+1..7 match; Super+8 dashboard ws, Super+9 Recording/Schedule/Chat ws, Super+0 booth. `docs/sway-keys.md` updated.
- Claude gap fix: old script used x=1800 (Spotify column starts 1640). New Claude/Terminal launches use `foot -o resize-by-cells=no` so they fill the slot exactly; the already-running gnome-terminal Claude session snaps to character cells (854x1396) until restarted.
- Not done: active-tab highlight on the bar.

## 2026-11-01 — Widgets drift off DP-1 when the bar/area changes (workaround INSTALLED)
- Restarting waybar or `swaymsg reload` drags the sticky floating widgets (camera/livestream/ops) off DP-1 (seen at x~4961). `~/bin/sway-fix-widgets.sh [delay]` puts them back; sway config runs it via `exec_always` after reload. Manual run: `~/bin/sway-fix-widgets.sh 0`. A systemd drop-in now runs it after every waybar start: `~/.config/systemd/user/waybar.service.d/fix-widgets.conf` (copy in `audio-routing/systemd/waybar-fix-widgets.conf`), so a manual restart is covered too.

## 2026-11-01 — Bar: Hide / Windows buttons (INSTALLED)
- **Hide** (`sway-hide-window.sh`) sends the focused window to the Sway scratchpad (refuses FreeShow Primary/Stage and ffplay). **Windows** (`sway-recall-window.sh`) lists hidden windows in a zenity picker and restores the chosen one. Installed to `~/bin`; waybar reloaded with SIGUSR2.

## 2026-11-01 — Waybar: single instance, 2x text, bar is 36 px (INSTALLED)
- Two waybars ran: `waybar.service` (systemd user unit) + the sway `exec_always sh -c 'pkill -x waybar; exec waybar'`. Sway now does `exec_always systemctl --user restart waybar.service`; reload via `systemctl --user reload waybar` or `pkill -SIGUSR2 waybar`.
- Font 13px -> 26px; the bar renders **36 px** tall (config `height` 36). Everything that sat at y=24/28 moved to **y=36**: floating widgets (camera/livestream/ops rules in sway config, `sway-booth-layout.sh`, `start-widget-*.sh`), Claude terminal, file browser; livestream/Claude/file-browser heights now 1404.
- `swaymsg reload` pushes sticky floating widgets off DP-1 -- re-run `sway-booth-layout.sh` (Super+Shift+L) afterwards. Installed to `~/bin` and `~/.config/{sway,waybar}`; sway config backup `config.bak-20261101b`.
- Web browser (Vivaldi, app_id `vivaldi-stable`) now opens **floating, centered, 1400x900 on the current workspace**; the old `assign ... workspace web` hid it (bar has no workspace switcher). `web` workspace still exists but is unused.
- Added `sway-restart.sh` (Restart button, zenity confirm -> `systemctl reboot`).

## 2026-11-01 — Sway bar replaced with waybar (hover highlight)
- swaybar can't do hover, so DP-1 bar is now **waybar** (apt `waybar`). Config `audio-routing/sway/waybar/{config.jsonc,style.css}`, installed to `~/.config/waybar/`.
  Sway config starts it via `exec_always` (swaybar `bar {}` block removed; old live config backed up to `~/.config/sway/config.bak-20261101`).
  Left: Terminal/Claude/Files/Apps/Help/Close. Right: clock, Logout, Shutdown. Hover = blue (Shutdown red). `sway-bar-status.py` is now unused.
- Live: waybar running. Edit config then `pkill -SIGUSR2 waybar` to reload (don't `pkill -n waybar`).

## 2026-11-01 — Sway bar: Shutdown button added
- Bar had no way to power off. Added `sway-shutdown.sh` (zenity confirm -> `systemctl poweroff`) and a "Shutdown" button after "Logout" in `sway-bar-status.py`.
  Repo copies in `audio-routing/scripts/`, installed to `~/bin`. **Not live until the bar reloads** (`swaymsg reload` or next Sway login); not reloaded to avoid disturbing a live service. Uncommitted.

## 2026-10-25 — Operator clarifications (boot check)
- USB layout confirmed as already in SYSTEM-STATE: PreSonus on system USB (bus 3), ATEM on the Renesas card (bus 5). Board takes audio over analog and USB.
- FreeShow dev confirmed templates are assignable by type. **TODO (not live):** replace the `{meta_title}` workaround with a per-category template; consider 1.6.6. Back up Shows + Config first.
- Committed `.claude/skills/frontend-design` (`99812ec`). Unpushed.

## 2026-10-25 — Livestream audio recorder (USB 33/34 -> FLAC) built and installed
- Details in SYSTEM-STATE ("Livestream audio recording"). Tested while idle: 12 s FLAC (decodes, header OK), follower logic against a fake
  relay (auto-start, hand-stop holds, next stream restarts, stops after grace), API start/stop, Board Recording exclusion, health PASS.
- **Not yet seen:** a real service end to end; the panel card in a browser (dashboard restarted, JS served live - reload the panel);
  bandwidth over a full hour on the shared USB link (watch overruns/usb_errors in the first few services).
- Board Recording -> stream recorder exclusion only checked one way in code (stream start refuses while Board Recording runs).

## 2026-10-25 — Recording button disabled: follower hung at boot (FIXED)
- `atem-record-follow` blocked forever in `connect()` (pyatem `loop()` waits for a packet, so the deadline never fired on a silent ATEM).
  State file stayed at Oct 18 -> widget said "unknown" and disabled Start Recording. Fix: SIGALRM-bounded connect (`atem-record.py`, copied to
  `~/bin`, follower restarted while idle). Widget button now stays enabled when status is unknown (manual start/stop uses its own ATEM session).
- Autostart with the stream unchanged. Not yet seen: a real service with the new connect timeout; widget click not tested in a browser.
- Consider a health WARN when the state file is stale (>30 s) while the follower is active.

## 2026-10-25 — AFTER SERVICE checklist (Spotify 50% + layout INSTALLED to ~/bin after service, backups *.bak-20261025; FreeShow GPU: config flag now false, restart pending)
- **Spotify 50%**: `audio-routing/scripts/ensure-audio-routes.sh` now has `SPOTIFY_VOLUME_PCT` (default 50) for the Spotify stream and the
  WirePlumber "Music" restore level; other software stays at `SOFTWARE_VOLUME_PCT` (33). Install: `cp` to `~/bin`, then
  `systemctl --user restart ensure-audio-routes`. (Live now: Spotify node set to 0.50 by hand with `wpctl`; Spotify resets it on its own.)
- **Layout**: Spotify was 700 px and cut off its volume control. Operator approved 860 px (FreeShow 1640). Applied live with a sway resize;
  `sway-booth-layout.sh` default `BOOTH_FREESHOW_W` is now 1640 so the layout survives a rerun. Install to `~/bin`.
- **FreeShow GPU**: set `disableHardwareAcceleration` back to `false` (operator turned it on to silence the warning). Steps are in the
  entry below; operator wants it ON again. Close FreeShow first (it rewrites config.json on exit), back up config.json, restart via
  `~/bin/start-freeshow.sh`, check `gpu_compositing=enabled` and that Primary/Stage are not black; roll back if they are. The
  GPU-health warning will probably return (false alarm, see 2026-10-22). Upstream: ChurchApps/FreeShow issues #3900 (Kubuntu 1.6.6/1.6.7b, same warning, GPU in use, probably cosmetic) and #3831 (NVIDIA, decode stays on CPU).

## 2026-10-25 — Design decision: keep the encode on this one PC (two-computer split considered, not pursued)
- Operator: **ATEM SRT support is poor** (so native ATEM streaming is not an option) and the **network stack appears unreliable**.
- Consequence: a split (second machine doing capture + encode) would put the TV leg and/or the encoded stream on the LAN, replacing a local
  USB path with the least trustworthy link. The ATEM's USB/HDMI output can feed only one machine, and the TV leg runs through the DP-4 HDMI
  extender on this PC. Not worth the rewiring, second-box upkeep (replicability, dashboard, health) or new failure points.
- Path instead: read the encoder-speed/drops log from the next service, then tune presets / VAAPI on one leg, then the AM4 CPU drop-in
  (B450M Pro4). Only revisit a dedicated encoder box for isolation reasons, and only a direct-attached one (no network between capture and TV).
- Operator's encode philosophy: maximum quality, minimum encoding per target (TV: libx264 superfast crf 18; stream: libx264 medium CBR 6000k).

## 2026-10-25 — Encoder health logging (INSTALLED, first data at the next livestream)
- `start-ffmpeg-capture.sh` now passes `-progress $XDG_RUNTIME_DIR/ffmpeg-capture-progress.log -stats_period 5` (tmpfs, truncated at each start).
  Applies the next time ffmpeg-capture really starts (capture was in its ATEM-off restart loop, no encode running, when installed).
- `stream-cpu-sampler.sh` reads the latest block into new CSV columns `ff_speed, ff_drop_frames, ff_dup_frames, ff_fps`; `stream-service-report.sh`
  prints min/avg encoder speed and cumulative dropped frames. **Speed < 1.0x or rising drops = the encoders are starving.** Not yet verified
  against a real capture (tested with a fake progress file and a synthetic ffmpeg run). Backups `~/bin/*.bak-20261025b`.
- Encode design is intentional (operator: maximum quality, minimum encoding per target): TV leg `libx264 superfast crf 18 (max 20M)`, livestream leg
  `libx264 medium CBR 6000k`, one capture split two ways. No settings were changed. Today's journal had no "Thread message queue blocking"/overrun
  warnings during the service, weak evidence the encoders kept up despite load1 up to 20.
- Candidate (not applied): VAAPI H.264 on the WX 3200 for one leg; AM4 CPU upgrade (B450M Pro4; check ASRock's CPU support list vs BIOS) if the log shows starvation.

## 2026-10-25 — CPU during service + ATEM capture loop (findings)
- **Today's live service (09:23-10:48, from `cpu-sample-20261025.csv`)**: ffmpeg-capture averaged **430%** CPU (max 481%) on the 12-thread
  3600X, load1 up to **20.4**, idle min **16.7%** - the box was saturated at peaks, consistent with the choppy output seen live. The warn
  threshold in the report is 700% for the capture alone, so that alarm would not have fired. FreeShow was not measured separately.
- `stream-cpu-sampler.sh` now also logs `freeshow_cpu_pct`, `xwayland_cpu_pct`, `top_other` (appended columns; report/housekeeping parse by
  column name, unaffected). Installed to `~/bin` (backup `.bak-20261025`); takes effect at the next livestream (started by
  `livestream-autostart.sh`). Post-service idle snapshot: FreeShow ~235%, Xwayland ~30%.
- **ffmpeg-capture restart loop (benign, expected while gear is off)**: since 11:09:32 `/dev/video0` is missing -> `start-ffmpeg-capture.sh`
  waits ~58 s, exits, systemd restarts it (counter ~51 by 12:06); ffmpeg-display/ffplay on DP-4 restarts with it ("bind failed: Address already
  in use" for a few seconds each cycle). Kernel log: ATEM (usb 5-1) AND PreSonus (usb 3-1) disconnected in the same second (11:09:32), i.e.
  both powered down by the operator after service (confirmed), not a USB fault; the ATEM still answers on the network. Check whether the loop stops once the
  ATEM is powered back on; if the gear was NOT powered off, treat as the USB-drop problem (see memory: PreSonus USB instability).

## 2026-10-25 — FreeShow "Smart" (AI) option: investigated, parked (not in use)
- Settings -> Smart: mic -> local speech-to-text (Nemotron via sherpa-onnx) -> LLM (Anthropic/OpenAI/Google/Ollama) that suggests/auto-presents
  scripture ("Auto present" confidence levels), plus a chat panel for slide/overlay/template edits (chat needs no mic or STT).
- Operator's config: `settings.json` `ai.enabled=true`, LLM anthropic `claude-haiku-5-5`, STT engine nemotron; Claude key saved in
  `~/.config/freeshow/ACCESS.json` (`secrets.aiProviders.anthropic`). It did nothing because the Nemotron model (~680 MB from Hugging Face +
  a small VAD file) is not on disk, so STT never starts and the LLM is never called. No model files found anywhere on the machine.
- Also missing: a usable mic. Only input is the motherboard analog jack; the PreSonus capture is broken via PipeWire (see memory note), so
  the house mix is not available as a source.
- Privacy: with a cloud provider the transcribed speech is uploaded to the provider. Ollama would stay local.
- Decision (2026-10-25): operator sees no use for it now. Do not spend time on it unless asked; consider turning Smart off and removing the
  stored key if unused.

## 2026-10-25 (after service) — Spotify volume guard + FreeShow relaunch layout (INSTALLED)
- **`spotify-volume-guard.service`** (new; `audio-routing/scripts/spotify-volume-guard.sh`, enabled, in `soundbooth.target`, health-checked):
  reacts to `pactl subscribe` sink-input events + a 10 s sweep and lowers any Spotify stream above `SPOTIFY_VOLUME_PCT` (50) to it; never
  raises, never touches other apps. Tested with a fake "spotify" stream on LocalLive (100% -> 50% in ~3 s). `ensure-audio-routes.sh` also
  uses 50 for Spotify.
- **Test mishap, fixed**: a first test pointed the guard at `ffplay` (`SPOTIFY_GUARD_APP=ffplay ... --once`) and really lowered the program-TV
  ffplay stream from 100% to 50% for ~8 s (stream was off air); restored to 100% right away. Never test the guard against a real
  non-Spotify stream.
- **`start-freeshow.sh`** now reruns `sway-booth-layout.sh` ~3 s after the FreeShow window appears (only when Sway is >2 min old), so a
  relaunch no longer leaves Spotify left / FreeShow right at 1250 px each. Backups of replaced `~/bin` files: `*.bak-20261025`.
- Operator confirmed the 860 px Spotify width is good (volume control no longer cut off).
- Operator: hardware acceleration improved FreeShow performance (my CPU-% comparison was not the right measure).

## 2026-10-25 (after service) — FreeShow hardware acceleration back ON: verified
- Closed FreeShow, backed up config (`config.json.bak-20261025`), restarted via `start-freeshow.sh` with `disableHardwareAcceleration: false`.
  Log: `gpu_compositing/rasterization/webgl/video_decode = enabled` at t=10s; no GPU-process crashes; Primary (DP-2) and Stage (DP-3)
  render slides, not black. The GPU-health warning returned (probe=false) and shows a modal "Hardware video decoding is unavailable" - known
  false alarm (upstream #3900), click the check to dismiss.
- CPU unchanged: FreeShow renderer/GPU procs ~108% + ~92% vs ~117% + ~83% in software mode, so hardware decode is NOT actually
  reducing CPU; benefit is compositing only. Check playback of an H.264 clip if choppiness persists.
- After the restart sway put Spotify left / FreeShow right at 1250 px each; `sway-booth-layout.sh` fixed it (FreeShow 1640, Spotify 860).
  Consider running the layout script from `start-freeshow.sh` or the guard when FreeShow is relaunched.

## 2026-10-25 — FreeShow hardware acceleration is OFF by operator choice (diagnosed)
- `~/.config/freeshow/config.json` has `"disableHardwareAcceleration": true`. The operator set it via Settings -> "Disable hardware
  acceleration" to silence the 1.6.x GPU-health warning (confirmed by the operator). Effect: `app.disableHardwareAcceleration()` at
  launch = no GPU process, software compositing (`--disable-gpu-compositing`), FreeShow's own VA-API switches skipped (they are gated
  on that flag), our `--enable-features=VaapiVideoDecoder` is moot, and the GPU-health check no longer runs (warning hidden, not fixed).
- The warning itself is the `mediaCapabilities powerEfficient` probe (see 2026-10-22 entry); VA-API/radeonsi works. Separate issue
  to rule out before re-enabling: GPU process launch failures (`error_code=1002`, Oct 22 18:56, killed FreeShow + Spotify) and
  exit 139/512 loops (Oct 18, GNOME). Next: throwaway headless-Sway test with accel ON (separate user-data-dir) to see if the GPU
  process is stable; only then flip the toggle back and restart FreeShow (not while live).

## 2026-10-25 — FreeShow hardware acceleration: ROOT CAUSE found, re-enabled by operator
- Cause of the "hardware acceleration not working" warning, software compositing and CPU bursts (slow screen updates, choppy stream while
  live): `~/.config/freeshow/config.json` had `"disableHardwareAcceleration": true`. FreeShow logs "Hardware Acceleration Disabled" at startup and
  its `[GPU-STATUS]` lines read `gpu_compositing/gpu_rasterization/video_decode=disabled_software`. The 2026-10-22 headless-Sway test used a fresh
  config (default enabled), which is why it looked fine there. Who/when it was disabled is unknown (guess: the 10-04 GPU-loop incident, whose cause was the
  removed `--use-gl=desktop` flag). Edit only with FreeShow closed (it rewrites config.json on exit).
- Operator set it to `false` and restarted FreeShow (10:54). Verified: the GPU process now holds `/dev/dri/renderD128`, `gpu_busy_percent` 10-60%.
  **Still to confirm:** Primary + Stage outputs are not black; slide-change CPU vs the earlier ~5-core bursts (steady state now ~1 core with something on
  screen); the `[GPU-STATUS]` line (this launch's stdout was not in the journal). Roll back = set `true` + restart.
- Same day, live: stream looked choppy, back-TV audio slightly late, FreeShow screen updates slow. CPU: load 8-17 on 12 threads, CPU pressure ~16%;
  `ffmpeg-capture` ~430-510% **continuously, even with the relay stopped** (the stream leg is always encoded). Idea: encode the stream leg only while
  streaming (frees ~4 cores for FreeShow/ffplay between and before services). Not done.
- First real run of the stream-audio recorder: 82 min FLAC, 672 MB, 0 overruns, 0 USB errors, auto start/stop OK.

## 2026-10-22 — FreeShow "hardware acceleration not working" warning (investigated, NOT fixed)
- FreeShow 1.6 (Electron 37 / Chrome 138) logs `[GPU-HEALTH] degraded: issue=video-decode ... probe=false` (journal, ~25 s after
  start). Its probe is `mediaCapabilities.decodingInfo(avc1.640028 1080p).powerEfficient`, which is false. GPU compositing/video_decode
  report `enabled`, the radeonsi VA driver opens in the GPU process, and `ffmpeg -hwaccel vaapi` decodes H.264 High at ~14.6x.
- Reproduced in a throwaway headless Sway (fresh `XDG_CONFIG_HOME`, no booth outputs touched). Playback works (0 dropped frames) but no
  GPU decode-engine activity, so decode is software. Flags tried, none changed the probe: `--enable-features=VaapiVideoDecoder`,
  `VaapiVideoDecodeLinuxGL`, `AcceleratedVideoDecodeLinuxZeroCopyGL`, `--use-angle=gl`, `--use-angle=gl-egl` (worse: software
  compositing), `--disable-gpu-sandbox`, `--ignore-gpu-blocklist`, `--ozone-platform=wayland`, `--disable-features=UseSkiaRenderer`.
- Same under Sway; unknown whether GNOME differed (FreeShow stdout was not kept there). Practical mitigation: H.264 media via
  `convert-for-freeshow.sh` (CPU decode of 1080p H.264 is cheap); next idea: check CPU use during real playback.

## 2026-10-22 — Sway: Close/Help buttons, Claude hidden again (PREPARED; Sway config not reloaded)
- Floating foot had no way to close it. Added bar buttons **Help** and **Close** (Close only closes a focused foot/zenity window),
  `Super+Q` (kill focused), `Super+H` (help sheet = `docs/sway-keys.md` via `sway-help.sh`). Layout script hides the Claude terminal
  again (Super+5 / bar "Claude" brings it back; `BOOTH_SHOW_CLAUDE=1` to show). Scripts copied to `~/bin`; the bar
  needs a Sway reload/restart and the config needs `Super+Shift+C` to take effect - do this when not live.
- **IDEA / TODO: a "Help" workspace** (how-to space): key commands, booth/monitor layout diagram, the Claude window, quick
  how-tos for volunteers. Not built yet; `docs/sway-keys.md` is the seed.

## 2026-10-22 — Sway login usability fixes (UNTESTED on a real login)
- Reported: after Sway login the terminal is hidden, no way to launch apps / log out, no mouse cursor, and GNOME not selectable.
- Found: AccountsService `Session` was `sway`, so GDM autologin went straight to Sway (no greeter). Claude terminal was parked
  in the scratchpad on purpose (Super+5 only) and the config was keyboard-only.
- Done: AccountsService Session/XSession set to `ubuntu` (next boot/login = GNOME; Sway = pick it from the greeter gear, or
  `busctl call org.freedesktop.Accounts /org/freedesktop/Accounts/User1000 org.freedesktop.Accounts.User SetSession s sway`).
  Clickable bar (`sway-bar-status.py`: Terminal/Claude/Files/Apps/Logout), `sway-app-menu.sh` (zenity launcher, Super+D),
  `sway-logout.sh` (Super+Shift+E), foot floats on Super+Return; layout script now SHOWS the Claude terminal after the layout
  (`BOOTH_HIDE_CLAUDE=1` to hide). Cursor: `seat seat0 xcursor_theme Adwaita 24` + `~/.config/environment.d/90-sway-cursor.conf`
  (WLR_NO_HARDWARE_CURSORS=1; cause not confirmed - sway was VT-suspended so inputs could not be inspected). Backup `config.bak-20261022`.

## 2026-10-18 FreeShow: title line only for shows that have a title (workaround; feature request filed upstream)

- Problem: the output style's metadata template printed `{show_name}`, so every show (PDFs, sermon slides) got a title line at the bottom.
  FreeShow has no per-category metadata display (per-show only). Operator filed a feature request (per-category default).
- Done (FreeShow closed and restarted, backup `~/freeshow-backups/pre-meta-title-20261018.tar.gz` of Shows + Config): `Config/templates.json`
  template `metadata` now shows `{meta_title}` (the show's Title metadata field). Added a Title to 7 song shows that had none (Calling on the
  Name, Hymn of Heaven, I Pledge Allegiance to the Lamb 3, Michel Funeral, Praise, Run to the Father, palm sunday). Left alone: `Unnamed`,
  `Unnamed 2` (no title -> no line), 2 presentation shows that have titles ("go make disciples", "Prep time 2" -> still show a line; clear their
  Title field if unwanted). 60 converted + 15 presentation shows have no title -> no line.
- NOT yet seen on screen: check one lyric show (title appears on the first slide) and one PDF/converted show (nothing). If `{meta_title}`
  renders blank for lyrics on 1.6.4 (an old 1.5.8 bug did this), restore `templates.json` from the backup or pick the value from the template
  editor's right-click dynamic values. FreeShow 1.6.6 is out (booth runs the 1.6.4 .deb).

## Installed 2026-10-18 after the service: Super+5 Claude terminal overlay

- Spotify ("audio panel") fills the whole right tile column (x 1800-2500); the Claude terminal is a scratchpad overlay over that column,
  toggled with Super+5 (tested show/hide/show). Files (Super+4) covers the widget strip; the two do not overlap.
- Files: `sway-claude-terminal.sh` (new), `sway-booth-layout.sh` (parks the terminal BEFORE the rebuild; first version parked it after and
  left gaps in the tiles; `BOOTH_TILE_CLAUDE=1` restores the old column), `sway/config` (`bindsym $mod+5`). Config backup:
  `~/.config/sway/config.bak-20261018b`. Login autostart path (layout script parks the terminal) not yet tested on a real login.

## 2026-10-18 service incident — ATEM recording did not auto-start

- Stream went live 09:23; the ATEM did not record. `atem-record-follow` logged "start recording" at 09:23/09:24/09:25 with no effect and its
  state file still showed the ATEM as of 6 days earlier (filename "Follower test", recording False). Its ATEM session (up since 2026-10-11)
  had gone stale; a fresh connection (`atem-record.py status`) saw the truth. Operator started recording by hand on the ATEM.
  Follower restarted 09:26 (before "no system changes" was requested): it re-synced and adopted the running recording.
- **Fix installed 2026-10-18 10:42 (after the service)** in `~/bin/atem-record.py`: reconnects after 2 start attempts that did not produce a
  recording, and refreshes an idle session older than 4 h. Tested: stopped the follower, ran a test follower against a fake "live" unit
  (`ATEM_RECORD_RELAY_UNIT`) -> it started the ATEM recording; stopped it by hand; the real follower is running again. (The test left a
  ~40 s recording on T9 named like the service file.) The reconnect branch itself can only be exercised by a real stale session.
- Possible extra: health WARN when the follower's view disagrees with a fresh `atem-record.py status`.

## 2026-10-18 — summary of the day (details in the sections below; SYSTEM-STATE updated to match)

- Stream quality step 1 live (5000k, `medium`); first look under load: ~420% CPU, no drops; health "encode heavy" threshold now 700%.
  **Still to do:** watch a full service, then step 2 (6000k) a week later; cap 6000k.
- Livestream widget: countdown panel + Change editor (weekly + one-time start), Start/Stop Recording button, buttons on the status
  rows, full-height right column. Cockpit left column: camera + Ops tabs (Health | Services | Troubleshooting).
- PTZ: fixed the camera "did not answer in time" failures (one persistent VISCA connection + lock). Operator confirmed it works.
- Files overlay on Super+4; FreeShow tile 1800 wide; second-camera plan written (`docs/second-camera-plan.md`).
- Untested on a real login: autostart of `ops` and the Files overlay. Second-camera open items remain (docs note).
- Pushed to origin/main (`9e504ae` and earlier today's commits).

## 2026-10-17 — Sway Files overlay (Super+4)

- [x] **Super+4 shows Nautilus over the right-hand widget strip** (x 2512, 928 x 1408, topmost over the
  sticky widgets) and pressing it again hides it; works from any workspace, booth tiles untouched.
  Nautilus lives in Sway's scratchpad, started hidden at login (`sway-file-browser.sh --no-switch`).
  Replaced my first attempt (a separate `files` workspace) at the operator's request: files and the
  widgets are never needed at the same time. Script: `audio-routing/scripts/sway-file-browser.sh`
  (installed to `~/bin/`). Live-tested show/hide + geometry; login autostart not yet tested on a real
  Sway login. Config backup: `~/.config/sway/config.bak-20261017`.

- [x] 2026-10-18: livestream widget shows a countdown to the next auto-start under the Start button ("Starting…" while the
  autostart waits for the camera; "not armed" if disarmed; hidden while live). Backend adds `next_run_epoch` / `autostart_running`
  to `/api/livestream/schedule`. Seen rendered 2026-10-18. "Change" opens an editor: weekly days/time + arm/disarm, and a
  one-time event start (transient `livestream-once.timer` -> `livestream-autostart.service`; POST/DELETE
  `/api/livestream/schedule/once`). Widget also has a manual Start/Stop Recording button (POST `/api/atem/recording/{start,stop}` -> `~/bin/atem-record.py`;
  while live the follower restarts a stopped recording within ~1 min). Symbol: ↻ recurring, ① one-time (soonest of the two is shown).

- [x] 2026-10-18: left column = camera + **Ops tabs** (Health | Services | Troubleshooting, `widget-ops.html`, class
  `SoundboothWidgetOps`, 2512,796 460x620; Health tab badge = warn/fail count); right column = livestream widget 460x1408.
  Sway config (backup `config.bak-20261018`), `start-widget-panel.sh`, `sway-booth-layout.sh`, `sway-booth-guard.py`,
  `start-widget-livestream.sh` updated and installed to `~/bin`. Troubleshooting no longer autostarts on `panels` (Super+3).
  Login autostart of `ops` untested (needs a real Sway login).

- [x] 2026-10-18: camera widget stopped responding after Home + one preset ("camera did not answer in time"). Cause (reproduced):
  the PT12X tolerates one VISCA client at a time; the backend opened parallel connections (status poll + recall + drive
  resends) -> 5 parallel clients gave 14/50 failures, sequential 0/40. Fix in `dashboard/backend/app/ptz.py`: one global lock
  around all VISCA traffic (status / recall hold it across their sequence) + one retry on a late answer. Parallel test now 0 errors;
  tests/ptz-visca-test.py passes. **That was not the whole cause** — it still broke after Home + several presets. Real cause (seen in
  `ss`): the camera never closes its end of a connection we close, so each command on a fresh connection leaked a session
  on the camera (~10 FIN-WAIT-2 to :5678) until it stopped answering on :5678 (HTTP/RTSP/ping kept working; it recovered
  by itself after the dashboard restart dropped its sockets). Fix #2 in `ptz.py`: ONE persistent VISCA connection under the lock,
  reopened only on failure (frame-buffered reads, late ACK/completion drained). 4 threads x 40 status polls (480 inquiries):
  0 errors, one connection. Fake camera in the test now serves frames per connection. Not yet re-tried by the operator on the live widget;
  if it recurs, check `ss -tan | grep :5678` and whether CMP / the phone app also hold sessions.

## Plan (2026-10-15 — stream quality step-up; step 1 applied 2026-10-15, seen under load 2026-10-18)

- Live stream is 1080p30 x264 `fast`, 4000k CBR (matches Subsplash's *recommended starting* settings;
  their page also lists 6000/8000k in the recording-duration table, so higher rates are accepted).
- Operator's understanding: Subsplash passes the ingest bitrate through to viewers, no transcode
  (not verified by me — confirm with Subsplash support if it matters).
- **Operator decision: cap at 6000k.** Step weekly, between services: 4000k -> 5000k -> 6000k, and
  preset `fast` -> `medium` at the first step. Config: `FFMPEG_STREAM_VBITRATE` / `FFMPEG_STREAM_PRESET`
  (`~/.config/soundbooth/ffmpeg-srt.conf`; restart `ffmpeg-capture` + `ffmpeg-display`).
- After each service check: relay/capture restarts + SRT drops, CPU / dropped frames, viewer buffering
  reports. Revert = one config line. Recording cap on Subsplash: 7.5 GB / 8 h (~2.75 h at 6000k).
- Second camera (same PTZOptics model, balcony) via the ATEM is planned — see `docs/second-camera-plan.md`;
  4K deferred (ATEM Mini Extreme is HD-only).
- [x] Upload test 2026-10-15 21:05 (single TCP stream to Cloudflare, 3 x 25 s): ~5.1 MB/s (~41 Mbps)
  sustained, 0% ping loss, ~20 ms RTT. 6000k (~7.5 Mbps with SRT overhead) is ~15-20% of that.
- [x] **Step 1 applied 2026-10-15 21:06:** `FFMPEG_STREAM_VBITRATE=5000k`, `FFMPEG_STREAM_PRESET=medium`
  appended to `~/.config/soundbooth/ffmpeg-srt.conf` (backup: `ffmpeg-srt.conf.bak-20261015`);
  capture + display restarted. **NOT yet verified under load: the ATEM was off (`/dev/video0` missing),
  so capture is in its wait loop.** Next time the ATEM is on: confirm the `encode:` log line shows 5000k
  medium, CPU and drops are fine, then run a service. Step 2 (6000k) a week later if clean.
- [x] **Step 1 seen under load 2026-10-18 08:15** (ATEM on): ffmpeg-capture ~420% CPU (~4 of 12 cores, box ~56% idle),
  no drops/queue warnings in 20 min. Health WARN "encode heavy" threshold raised 300 -> 700% (`soundbooth-health.sh`).
  Still to confirm over a full service before step 2.

### Metric files stay small (2026-10-18)
- **After-service automation (2026-10-18):** `stream-cpu-sampler.sh [HH:MM hard stop, default 14:00]` now ends when the stream has ended
  (relay inactive 5 min after being live), then runs `stream-service-report.sh` -> `~/.local/state/soundbooth/service-report-YYYYMMDD.txt`
  (restarts / errors / drops in the relay, capture and display journals, CPU avg/max while live, ATEM recording state, health WARN/FAIL)
  and `stream-metrics-housekeeping.py --now` (summary row). Ask Claude to read that report for the go/no-go; viewer buffering
  and upload headroom still need a human. **Now started automatically (2026-10-18):** `livestream-autostart.sh` launches it as the transient
  unit `stream-cpu-sampler.service` once the stream starts OK (so Thursday/Sunday timer starts are covered; hand/dashboard starts are NOT -
  run `systemd-run --user --unit=stream-cpu-sampler ~/bin/stream-cpu-sampler.sh`). A second launch is refused while one runs. Hard stop 4 h
  after launch (arg: HH:MM or seconds). Tested as a transient unit against a scratch file; the autostart hook itself runs at the next timer start.
- `stream-cpu-sampler.sh` (30 s CPU/load samples, started by hand for a service; ends at a fixed time) writes
  `~/.local/state/soundbooth/cpu-sample-YYYYMMDD.csv` (~20 KB per service).
- `stream-metrics-housekeeping.timer` (Sun 13:00 + Thu 22:00, Persistent, enabled; `~/bin/stream-metrics-housekeeping.py`) appends ONE summary row per raw
  file to `stream-metrics-summary.csv` (kept; avg/p95/max capture CPU while live, min idle, max load) and deletes a raw file only
  after it is summarized AND older than 14 days (or oldest-first if raw files exceed 5 MB). Files touched in the last 10 min are left alone.
  Today's raw file: analyse it after the service; it is summarized at Sunday 13:00 and removed ~2026-11-01.

### Step 2 APPLIED 2026-10-18 10:59 (stream off, ATEM off)
`FFMPEG_STREAM_VBITRATE=6000k` (preset still `medium`) in `~/.config/soundbooth/ffmpeg-srt.conf` (backup `ffmpeg-srt.conf.bak-20261018-step2`);
`ffmpeg-capture` + `ffmpeg-display` restarted (capture is in its wait loop: no `/dev/video0`). **Not yet verified under load** - when the ATEM is next on,
confirm the capture log `encode:` line shows 6000k/medium and watch CPU/drops; start `stream-cpu-sampler.sh` for the next service and read its
report. Revert: set 5000k, restart the same two services. Operator chose to proceed without viewer feedback from the 5000k service.

### Step 2 (6000k) go/no-go — target Sunday 2026-10-25 or later (never while live)

After the 2026-10-18 service, apply only if ALL are clean (else stay at 5000k and note what failed):
- [ ] Relay/capture: no unexpected restarts or SRT drops —
  `journalctl --user -u ffmpeg-srt-relay -u ffmpeg-capture --since "Sun 09:00" | grep -iE "error|drop|reconnect|restart|queue"`
- [ ] CPU: no "encode heavy" health warning (fires at 700%; seen ~420%).
- [ ] Viewers: no buffering/stutter reports on Subsplash.
- [ ] ATEM recorded the whole service.
- [ ] Upload healthy on the 25 Mbps line (Oct 15 test: ~41 Mbps; 6000k ~ 7.5 Mbps with SRT overhead = ~15-20%).

**Result of the 2026-10-18 service (09:23-10:40, 5000k/medium; from `service-report-20261018.txt` + journals):**
- [x] Relay: one start/stop, 1:16:43 at speed=1x, 138,063 frames, avg 5,379 kbit/s, 3.0 GB, no errors/reconnects. Capture + display journals: no
  errors, drops or restarts during the stream.
- [x] CPU: capture avg 429% / p95 465% / max 483%, no "encode heavy". BUT whole machine: avg idle 20%, min idle ~5%, load1 avg 17 (max 26) on 12
  cores - thin margin at peaks (Vivaldi widgets, previews, sampler overhead). Preset drives x264 CPU, not bitrate, so 6000k adds little.
- [ ] Recording: FAILED to auto-start (stale follower session, see incident above); started by hand at ~09:26+, so the first minutes are missing.
  Fix installed after the service.
- [ ] Viewers: no feedback recorded yet (operator to say whether anyone reported buffering).
- [ ] Upload: nothing wrong seen on our side; Subsplash-side quality unknown.
Recommendation: go for 6000k during the week if viewers reported no problems; keep an eye on the CPU margin.

Apply (Mon-Sat, stream off, ATEM on for the check):
```
cp ~/.config/soundbooth/ffmpeg-srt.conf ~/.config/soundbooth/ffmpeg-srt.conf.bak-$(date +%Y%m%d)
sed -i 's/^FFMPEG_STREAM_VBITRATE=.*/FFMPEG_STREAM_VBITRATE=6000k/' ~/.config/soundbooth/ffmpeg-srt.conf
systemctl --user restart ffmpeg-capture ffmpeg-display
```
Then confirm the capture log `encode:` line shows 6000k + medium and watch CPU / dropped frames a few minutes.
Next Sunday: same checks. Subsplash recording cap 7.5 GB / 8 h = ~2.75 h at 6000k (~4 h at 4000k) — fine for a normal
service, would cut off a long event. Revert: set `FFMPEG_STREAM_VBITRATE=5000k`, restart the same two services.
6000k is the cap (operator decision): no step 3; later gains come from camera/lighting or a slower preset if CPU allows.

## Current State (2026-10-09 21:30 — GNOME verified after reboot; RDP enabled)

- [x] GNOME boot verified per handoff: session `ubuntu:GNOME`, sway-session inactive, apps autostarted
  on DP-1, no keyring/profile prompts, layout guard ok, health fails only from board/ATEM power-off.
- [ ] `hdmi-preview` hit its restart limit with DP-2 absent (ATEM off): after ATEM on, run
  `systemctl --user reset-failed hdmi-preview && systemctl --user start hdmi-preview`.
- [x] GNOME Remote Desktop (RDP, full control) enabled for the operator over Tailscale — see
  SYSTEM-STATE "Remote access". Not yet confirmed from the operator's client.
- Decision: stay on GNOME for Sunday; Sway Phase 3 live trial after the service.

## Current State (2026-10-09 night — Sway phase 2 built and tested headless)

- [x] **`audio-routing/sway/config` + `sway-session.target` + `hdmi-preview-grim.{sh,service}` +
  `sway-config-test.sh`** (real config run headless: 16/16 pass incl. unplug/re-plug of the DP-2
  stand-in, nothing shifts, Primary returns fullscreen). GNOME-only units are now
  `ConditionEnvironment=XDG_CURRENT_DESKTOP=ubuntu:GNOME`; `start-ffmpeg-display.sh` has a Sway
  branch (no xrandr DP-4 lookup). Installer deploys the config; `--check` in sync; GNOME unaffected.
- [ ] **Phase 3 (live trial) needs the operator at the booth** — checklist in
  `docs/sway-booth-plan.md`. Prereq: Claude sessions must not live only in the GNOME terminal
  (enable `claude-remote.service` or tmux) because logging out of GNOME ends them.

## Current State (2026-10-09 night — operator completed sudo items; Sway + Tailscale installed)

- [x] Operator did: Sway + tools installed (sway 1.11, swaybg, grim, wayvnc, python3-i3ipc; session
  `sway.desktop` present), Tailscale up (`soundbooth` = 100.86.108.70), apport/autorandr/venv-bak
  cleanup. Soak test of the USB swap running (operator monitoring).
- [x] **Camera widget: buttons greyed out after naming presets (operator).** Cause: any single failed
  status poll flipped the whole page to "unreachable" — the camera goes quiet for a few seconds after
  a recall / a preset write — and the grid was rebuilt every 3 s poll (can swallow a click). Fix in
  `widget-camera.js`: controls stay enabled until 3 polls in a row fail, no status poll for 4 s after
  our own command, grid rebuilt only when what it shows changes. 9 new test cases (all UI tests pass).

## Current State (2026-10-11 Sunday ~12:30 — power backup plan for the whole church)

- [x] Operator clarified the "backup system" question was about **power**, not data (they already have
  a NAS). `docs/church-power-backup-plan.md`: goals (clean shutdown vs keep running), critical-load
  tiers, options (UPS, portable generator + interlock, standby generator + ATS, battery, hybrid),
  cost ranges from residential guides (standby 20–22 kW $10–18k, 30 kW+ $18–30k+, Powerwall-class
  $13–16.5k, interlock $400–900, manual transfer switch $1–2.2k), church-specific issues, next steps.
  Sources are residential/low quality; commercial quotes needed. Linked from `ups-plan.md`.
  The data-backup doc is marked as data-only.

## Current State (2026-10-11 Sunday ~12:10 — repo is PUBLIC; backup plan drafted)

- [x] **`joelgraff/bethel-soundbooth-preliminary` was PUBLIC** (operator believed private; 0 forks,
  0 stars, no Pages). Switched to **private** (2026-10-11 ~11:37, verified via the API) and then
  pushed: `origin/main` = `f012f12`, 32 commits. History scan beforehand: no keys, tokens or
  passwords. The history up to 2026-10-04 had been publicly visible. Secrets in
  `~/.config/soundbooth/` are not in the repo (back them up separately, encrypted).
- [x] `docs/church-backup-plan.md`: whole-church backup design (3-2-1, immutable cloud copy, NAS +
  rotated drive, SaaS exports, bootable PC image), roll-out order, 3 cost levels (~$330–$600 one-time
  + ~$15–$20/mo; ~$760–$1,450 + ~$55–$95/mo; ~$1,610–$2,400 + ~$130–$220/mo — estimates, drive/UPS/
  SaaS prices not looked up), and the questions needed to size it.

## Current State (2026-10-11 Sunday ~11:50 — ATEM at 1080p30)

- [x] Operator set the ATEM video standard to **1080p30** (was 1080p24; read back from the ATEM:
  `video-mode mode=26 1080p30`) and its streaming quality to "HyperDeck Low". Capture re-attached by
  itself at 11:06:42 (USB re-enumerated): input mjpeg 1080p30 -> TV leg and stream leg 30 fps; stream leg
  measured **29.9 fps, 3991 kbit/s, High@4.0, keyframes every 2.0 s** (GOP = 2 x fps = 60). Capture
  ~3.3 cores, 0 drops. ATEM recording time available fell 413 h -> 158 h (30p records at a higher
  bitrate than 24p). Recorder follower reconnected on its own.
- The ATEM's own "streaming quality" only concerns its built-in RTMP streamer (Ethernet, service
  "Custom URL H.264" -> the Subsplash/StreamSpot ingest, currently idle): our stream goes through
  this PC's relay, not the ATEM's streamer, and the USB UVC output follows the video standard.
- Still unverified: A/V lip-sync at 30 fps (audio delay 0.25 s was tuned at 24 fps) and that the
  camera's SDI output rate matches (PT12X web UI) — judder if it is, e.g., 25/60.

## Current State (2026-10-11 Sunday ~11:45 — dashboard output tiles faster)

- [x] Tiles were stale-feeling: capture side = one frame per 2 s (`HDMI_PREVIEW_MIN_INTERVAL_SEC` 2.0;
  ffmpeg tiles 0.5 fps), browser polled every 2.5 s. Measured (stage screen changing 10x/s): DP-3 file
  updated exactly every 2.0 s. Now: screen-capture throttle 0.5 s, ffmpeg tiles 2 fps
  (`HDMI_PREVIEW_DP4_FPS` / `_LIVESTREAM_FPS`), grim 1 s, browser poll 1 s. Measured after: ~1.5–2
  updates/s per tile; preview pipelines ~50% of one core combined.
- **GNOME-specific weakness (unchanged):** Mutter ScreenCast is damage-based — a static screen produces
  no frames, and the throttle can drop the *last* frame of a change (tile stays on a mid-transition
  frame until the next change). 0.5 s makes that rare, not impossible. Sway's `grim` samples
  unconditionally, so it cannot go stale that way.
- Capture with a live camera picture: 3.2 cores, speed 0.998x, 0 drops (split encode).

## Current State (2026-10-11 Sunday ~11:30 — UPS plan saved)

- [x] `docs/ups-plan.md`: battery-backup proposal after the 10:34 outage (what to protect and in what
  order, sizing method, `nut` setup notes, BIOS "restore on AC power loss"). Proposal only — nothing
  bought; wattages still to be measured.

## Current State (2026-10-11 Sunday ~11:15 — root filesystem was 98% full: dashboard access log)

- [x] `/` (46 GB) at **98%**, 1.3 GB free. `/var/log/syslog.1` was **2.6 GB** (rotation 10-11): the
  dashboard's uvicorn access log, ~30 lines/s from the cockpit widgets/panels polling every 2–8 s.
  **Fixed at the source:** `dashboard/backend/run.py` now runs uvicorn with `access_log=False`
  (`DASHBOARD_ACCESS_LOG=1` re-enables). Verified: 0 request lines after the restart.
- [ ] **Needs root (operator):** the space is not freed yet. Biggest: `/var/lib/snapd` 6.1 GB (old snap
  revisions), `/var/log/journal` 4.0 GB, `syslog.1` 2.6 GB, `/var/crash` 118 MB (apport reports of the
  shutdown crashes). Suggested: `sudo rm /var/log/syslog.1`; `sudo journalctl --vacuum-size=500M` and
  `SystemMaxUse=500M` in `/etc/systemd/journald.conf.d/`; remove disabled snap revisions
  (`snap list --all | awk '/disabled/{print $1, $3}'` then `sudo snap remove NAME --revision=REV`);
  `sudo rm /var/crash/*.crash`.

## Current State (2026-10-11 Sunday ~10:55 — after a power outage: split encode live, recorder follower fixed)

- [x] **Power outage + failed reboot at 10:34** (operator). Machine back up 10:37 in GNOME; remount rw
  after the journal recovered; health 50/0/0 once the FOH bridge restarted itself. **Today's ATEM
  recording was cut by the outage** (started 10:26:50, so it covers only ~8 min of the service in any
  case; the file on T9 may be unplayable — check it from the ATEM/Mac).
- [x] **Bug found and fixed in my recorder follower:** `pyatem`'s `loop()` blocks until the ATEM sends a
  packet; an idle ATEM sends none, so with nothing recording the follower would never have reached its
  "stream live -> start" check (it only worked while a recording was producing packets). Now a reader
  thread runs the receive loop and the decisions run on a timer. Verified: state file updates every
  5 s idle; **real start/stop cycle** on the ATEM using an always-active unit as a stand-in for the relay
  (`ATEM_RECORD_RELAY_UNIT`, `ATEM_RECORD_NAME`, `ATEM_RECORD_STOP_GRACE_SEC` are test overrides).
- [x] **Encoder split is live** (`FFMPEG_ENCODE_MODE=split` in `ffmpeg-srt.conf`, backup
  `.bak.20261011-1050`): TV leg superfast CRF 18; stream leg tapped on :5003 = H.264 High@4.0 1080p24
  4033 kbit/s, keyframes every 2.0 s. Capture process ~1.3 cores. Not yet seen through Subsplash —
  needs a test stream (Subsplash must accept High profile CBR; their 1080p profile says it does).
  Rollback: `FFMPEG_ENCODE_MODE=x264` + `systemctl --user restart ffmpeg-capture`.

## Current State (2026-10-11 Sunday ~10:40 — ATEM records to disk automatically)

- [x] ATEM was **not recording** mid-service. Started it at 10:26:50 on operator's go (file
  `Service 2026-10-11`, disk T9, ~413 h free), verified duration counting.
- [x] **Record-to-disk follows the livestream** (operator policy): `atem-record.py` +
  `atem-record-follow.service` (enabled, running; adopted today's recording, so it stops ~2 min after
  the stream ends). Ethernet + USB-link fallback both verified read-only. Livestream widget shows a
  "Recording to disk" line (screenshot-verified); health `atem-record` (+4 tests, 50/0/0 now);
  installer creates the pyatem venv and enables the unit. See SYSTEM-STATE "ATEM record-to-disk".
- [ ] Watch at end of service: recording stops ~2 min after the stream ends
  (`journalctl --user -u atem-record-follow`). Then switch on the split encode (below).

## Current State (2026-10-11 Sunday ~10:00 — overflow audio fixed; split encode ready to switch on)

- [x] Overflow TVs "a bit quiet": HDMI sink (DP-4 audio) was at 40%. Raised live to 100% in steps
  (09:46); `start-ffmpeg-display.sh` now sets it every start (`522c0f9`). Operator: "great".
- [x] Operator decisions: **no audio changes** to the stream; **livestream improvements go in at the end
  of the service.** Subsplash 1080p live profile (their help article 9085541): H.264 High@4.0,
  2800–4000 kb/s CBR, 2 s keyframes, AAC 160 kb/s 48 kHz. We sent Main@4.0 4500k low-delay.
- [x] **`FFMPEG_ENCODE_MODE=split`** added to `start-ffmpeg-capture.sh` (repo, **not installed, conf still
  `x264`**): TV leg (:5000/:5002) superfast zerolatency CRF 18 (max 20M); stream leg (:5003 relay,
  :5001 tile) `fast` High@4.0 CBR 4000k, B-frames, look-ahead. Measured on real 1080p24 footage: stream
  4.13 Mbit/s SSIM 0.978 vs old 4.64 Mbit/s SSIM 0.973; TV leg SSIM 0.982; ~2.8 cores total (old ~1.9).
  End-to-end test on spare ports 5100–5103: both legs decode, 4.05 Mbit/s CBR on the stream leg.
- [ ] **Switch at end of service:** install script; in `~/.config/soundbooth/ffmpeg-srt.conf` set
  `FFMPEG_ENCODE_MODE=split` (backup first); restart `ffmpeg-capture` (its ExecStartPost re-attaches
  display/relay). Rollback: `FFMPEG_ENCODE_MODE=x264` + restart. Then a Subsplash test event.

## Current State (2026-10-11 Sunday 08:45 — FOH screens showed the desktop: FreeShow Primary at 640x480)

- [x] **Cause:** my display-layout-guard "FreeShow main -> home" rule matched FreeShow's *output* windows
  while they were still titled "FreeShow" (startup), resized the Primary output to 1200x900, FreeShow
  persisted that, and then recreated Primary at its minimum 640x480 on every start (window managers
  can't resize it). DP-2 therefore showed the bare desktop into the ATEM / FOH screens.
- [x] **Fix:** stopped the guard; quit FreeShow; corrected `Primary.bounds` in
  `~/.config/freeshow/settings.json` (backup `.bak.20261011-0830`) to 3440,0 1920x1080; relaunched with
  `start-freeshow.sh`. Primary/Stage now 1919x1079 at DP-2/DP-3 origins, program feed on DP-4 shows the
  lyrics keyed over the camera. Guard rule now waits until every active output has its own titled window
  (+3 tests) and the guard was restarted.
- [ ] Open: DP-2/DP-3 ScreenCast captures still black under GNOME (not investigated); `hdmi-preview`
  had failed (restarted); why `~/.config/freeshow/settings.json` bounds can be rewritten by a displaced
  window — FreeShow saves them on move/resize; a parked/hidden Primary (ATEM off) can corrupt them.

## Current State (2026-10-09 18:35 — is GNOME still intact? yes, plus one login-loop risk fixed)

- [x] Checked the GNOME path after the Sway work: GNOME exports `XDG_CURRENT_DESKTOP=ubuntu:GNOME`
  (confirmed from today's GNOME boots), exactly what `hdmi-preview` / `display-layout-guard` require;
  `start-ffmpeg-display.sh` only takes its Sway branch on `*sway*`; GNOME autostart entries unchanged
  (camera + livestream widgets; the new panels are Sway-only); installer `--check` in sync.
- [x] **Fixed a real risk:** Sway started `sway-session.target` (binds `graphical-session.target`) and
  nothing stopped it on exit. With lingering, logging out of Sway and into GNOME *without a reboot*
  would have hit the 2026-10-04 "graphical session already running" login loop. New
  `sway-session-run.sh` (Sway `exec`) imports the env, starts the target, waits for Sway's `shutdown`
  IPC event, then stops the target and unsets the Sway env. Tested on a throwaway headless Sway with
  a test target (active while running, inactive after exit). A one-off watcher was attached to the
  current live session too (it was started before the fix).

## Current State (2026-10-09 18:20 — Sway previews working; dashboard split into panels)

- [x] **Sway preview tiles:** `hdmi-preview-grim.service` had never started (condition expected
  `XDG_CURRENT_DESKTOP=sway`; Sway exports `sway:wlroots`). Fixed; DP-3 refreshes every 2 s. Dashboard
  accepts either capturer for DP-2/DP-3 and reports a stale grim frame as "DP-2 not connected (ATEM
  off?)" (grim refreshes continuously, so staleness = output gone). `tests/output-status-test.py` (5).
- [x] **Dashboard panels** (operator idea): Health panel under the camera widget (2512,796 460x620),
  Services panel under the livestream widget (2980,936 460x480); see `docs/sway-booth-plan.md`. Shared
  `js/service-state.js` extracted from `dashboard.js`; main dashboard re-checked (renders; schedule UI +
  PTZ UI tests pass). Screenshot-verified on DP-1. Not yet clicked by a human.
- [x] **All other cards converted too:** Schedule, Recording, Troubleshooting (+ service log viewer) and
  AI chat are panels tiled on DP-1's `panels` workspace (Super+3). Shared `schedule.js`, `recording.js`,
  `service-log.js` moved out of `dashboard.js` (verified nothing lost); schedule UI test repointed and
  passing. All four render live data (screenshot). Full dashboard still on `dash`.

## Current State (2026-10-09 18:05 — operator remote; first ATEM off/on under Sway)

- [x] **ATEM off/on under Sway (operator, ~17:21):** DP-1 unaffected (as designed: outputs keep fixed
  positions, the `primary` workspace parks hidden on DP-4 and the FreeShow Primary window stayed mapped
  — under GNOME FreeShow hid it). **Bug: both floating widgets were thrown off-screen** (x~9600/11300).
  Fixed by `sway-booth-guard.py` (i3ipc; on output changes / widget window events, settles 2 s and
  moves the widgets back to 2512,28 / 2980,28; single instance via a lock; `--once` for a manual fix).
  Started from the Sway config. Verified: a widget moved to 9000,500 by hand went back.
- [x] **Board + ATEM switched off at 17:21:45** (operator confirmed). `presonus-usb-watch` treated "card
  not present" as unhealthy: it kept restarting the bridge (and could escalate to a USB reset) into an
  absent device, and when the board came back it logged RECOVERED without noticing the bridge was down
  at its start limit — FOH would have stayed silent after power-on. Now: absent = wait quietly; present
  + bridge not running -> `reset-failed` + restart (debounced, hourly cap). Installed; it logs
  "PreSonus not on USB (board off?) — waiting". **Verify when the board is powered on** that the bridge
  comes back on its own (`journalctl --user -u presonus-usb-watch`).
- [ ] Not verifiable remotely: DP-2/DP-3/DP-4 content after the ATEM returns (screenshots via `grim -o
  DP-n` work under Sway and can be sent).

## Current State (2026-10-09 night — first live Sway session: layout fixed)

- [x] Operator logged into the Sway session (config from phase 2). Found: six apps tiled side by side
  (573 px each) with the floating widgets on top of the right ones; dashboard on `booth` instead of
  `dash`. Fixed live then in `audio-routing/sway/config`: `workspace_layout tabbed`, a 940 px right gap
  (via `exec_always swaymsg 'gaps right all set 940'` — config `gaps`/`workspace gaps` don't apply to
  existing workspaces on 1.11), dashboard rule by title, arrow-key focus/move + Super+W/E. Verified by
  clearing the gap and reloading from the file. Cheat sheet in `docs/sway-booth-plan.md`.
- [x] Health `session-guard` no longer flags `sway-session.target` (48/0/0).
- [x] **Tiled booth layout (operator request):** FreeShow 1500 px wide full height | right column
  1000 px: Claude terminal (700 tall) over Spotify; camera + livestream widgets keep their sizes in the
  940 px strip. `sway-booth-layout.sh` builds it (login + Super+Shift+L); browser -> `web`, extra
  terminal -> `term`, dashboard on `dash`. Startup now also opens a Claude Code terminal. Replaced the
  tabbed layout from earlier tonight. Next idea (operator's): split the web dashboard into individual
  panels in the free area under the widgets.
- [ ] Still to look at under Sway: dashboard preview tiles for DP-2/DP-3 (hdmi-preview is the Mutter
  ScreenCast path; grim backend from phase 2 not yet verified live), FreeShow Primary/Stage placement
  was correct, ATEM off/on behaviour, full reboot into Sway via autologin (still GNOME default).

## Current State (2026-10-09 late — USB swap: ATEM on the Renesas card, PreSonus on the motherboard)

- [x] **PreSonus on the Renesas card failed again on BIOS P10.62** (same xhci `0x11` / "Not enough bandwidth
  for altsetting 1" on every playback open; bridge restart-looped; link itself fine at 5.0 GT/s x1 — no
  BIOS/PCIe setting involved). Operator swapped the two devices (idea: the ATEM only needs 1080p MJPEG +
  stereo, much lighter than the 32SX's 64-ch audio).
- [x] **New topology (verified 16:21, health 48/0/0):** ATEM on the **Renesas card (bus 5)**, PreSonus
  **alone on the Matisse controller (bus 3, 09:00.3)**, chipset controller (02:00.0, buses 1/2) free.
  ATEM enumerated on bus 5 with no bandwidth errors; `ffmpeg-capture` re-attached by itself and the DP-4
  preview resumed; `presonus-foh-bridge` needed `reset-failed` (the earlier loop had tripped the start
  limit). The PreSonus now has a controller to itself, so the old shared-bus Audacity hang cannot recur.
- [ ] **Soak test still to do:** audio actually reaching FOH for a full service (Spotify/FreeShow ->
  Mixer -> bridge -> board), the ATEM stream for a Sunday stream, and a reboot (ports must keep the same
  controllers). If the ATEM misbehaves on the Renesas card later, the fallback is ATEM on the chipset
  controller (02:00.0) — try any other rear/front port until `lsusb -t` shows bus 1/2.

## Current State (2026-10-09 evening — BIOS P3.90 -> P10.62; Vivaldi keystore fixed for real)

- [x] **BIOS updated to P10.62** by the operator (was P3.90, 2019). After the reboot: health 48 pass /
  0 warn / 0 fail; PreSonus + ATEM present on USB. **Not yet checked (BIOS may have reset them):**
  auto power-on after power loss, boot order, memory speed, the Renesas card's PCIe settings. The RTC
  came up ~5 min behind and NTP stepped it at boot (journal timestamps jump) — probably the flash
  resetting CMOS; re-check the BIOS clock/timezone setting (RTC is UTC, Linux-side is fine).
- [x] **Real cause of "Vivaldi asks for a profile" + dashboard/browser failing the key check:** the two
  older profiles (main, dashboard) have `os_crypt: portal` in Local State = their key lives in the
  desktop secret portal (keyring item `com.vivaldi.Vivaldi`). `--password-store=basic` (which reached
  the live scripts only when I installed from the repo on Oct 8) makes Vivaldi use a different key, so
  its own keystore check says "changed ... profile unusable" and offers a profile picker — it was
  *not* the keyring lock. Fix: flag removed from `start-booth-browser.sh` and
  `start-booth-dashboard-view.sh` (widget profiles are new and keep it). Verified: relaunch shows no
  keystore errors; main browser restored its tabs. The blank keyring password is still right (no
  prompts at autologin).
- [x] The "internal error" dialog = apport report of the previous **shutdown** (FreeShow/Vivaldi/Spotify
  SIGTRAP when GDM tears the session down, report dated e.g. 16:02:03 = reboot). Harmless; dismiss with
  "Ignore future problems of this type" or root: `enabled=0` in /etc/default/apport.
- [x] `wait-for-network.sh` now uses `$SECONDS` (the 334 s it logged was a clock step, not a wait).

## Current State (2026-10-09 — first boot after the widgets/guard work; keyring + network ordering)

- [x] **Boot looked right:** after reboot with the ATEM already on, widgets, FreeShow outputs,
  program window and previews came up in place; CMP did not start (as intended).
- [x] **Network-dependent apps now wait for the internet:** `wait-for-network.sh` (polls
  NetworkManager `CONNECTIVITY=full`, 240 s cap, then starts anyway) wraps Spotify and the booth
  browser in their autostart entries. Measured this boot: link/`network-online.target` at 15:33:34,
  real internet (`CONNECTED_GLOBAL`) at 15:34:06. **GNOME 50 ignores `X-GNOME-Autostart-Delay`**
  (all autostart apps launched within the same second despite delays of 8/12/20) — the wrapper's
  `--delay` is the replacement if ordering is ever needed.
- [x] **Root cause of the password prompts + missing dashboard window:** autologin never unlocks the
  login keyring (`gkr-pam: couldn't unlock the login keyring`, every boot). Vivaldi's keystore
  check ("Encrypted keystore changed or is now unavailable ... Profile validation failed") ran at
  15:33:38 against the locked keyring for the **main and dashboard profiles** (the widget profiles,
  created later, are fine) — the dashboard window never appeared. Keyring items: Vivaldi/Chrome
  Safe Storage, gh token, an SMB password, Spotify portal key.
- [x] **Login keyring password set to empty (2026-10-09 ~16:00)** via GNOME's own change-password
  dialog (`audio-routing/scripts/keyring-blank-password.py` pops it; typed into the dialog, never
  seen by a script). Backup of the old encrypted keyring: `~/keyring-backup-20261009/`. Stored
  unencrypted now (0600, soundbooth only) — the usual autologin-kiosk trade-off. Affects: gh token,
  an SMB password (192.168.1.20), Vivaldi/Chrome Safe Storage key, Spotify's portal key.
  **Verify at the next reboot:** no password prompts, no Vivaldi profile picker, dashboard on ws 2.
- [x] The "Ubuntu has experienced an internal error ... spotify crashed with SIGTRAP" dialog is
  apport's report of the *previous* shutdown: FreeShow, Vivaldi and Spotify all SIGTRAP when the
  session ends (reports in /var/crash dated at each shutdown), shown by update-notifier at the
  next login. Not a live Spotify failure. Suppress with root: `enabled=0` in /etc/default/apport.

## Current State (2026-10-08 night — reboot-proof Claude sessions: built, awaiting opt-in)

- [x] `/handoff` command + SessionStart hook (`.claude/settings.json`, `.claude/hooks/handoff-context.sh`):
  a `HANDOFF.md` left by the previous session is injected into the next one, which archives it.
  Pipe-tested (silent without the file; valid JSON with it); fires from the next session start.
- [ ] `claude-remote.service` + `claude-remote-session.sh` (remote-control server in tmux, boot via
  lingering, survives logouts): **installed but disabled** — auto mode blocked starting an always-on
  auto-permission agent without operator sign-off. Needs `--spawn same-dir` (first-run prompt) and
  `systemctl --user enable --now claude-remote`. See `docs/claude-remote-continuity.md`.

## Current State (2026-10-08 night — Sway migration planned; headless prototype)

- [x] **Plan: `docs/sway-booth-plan.md`** — replace GNOME with Sway for declarative output/
  window placement (operator: volunteers don't care about the desktop). **Headless prototype
  passed** (Sway 1.11 unpacked to scratch, 4 virtual outputs): rules put Primary/Stage/Program
  fullscreen on their outputs; unplugging the DP-2 stand-in moved **nothing** else and hid the
  `primary` workspace; on replug it returned fullscreen automatically; `grim` per-output
  capture ~0.24 s. Untested: XWayland apps (FreeShow/ffplay), real hotplug.
- [ ] **Phase 0 needs the operator (sudo):** `apt install sway swaybg grim wayvnc
  xdg-desktop-portal-wlr python3-i3ipc wl-clipboard gir1.2-gtk4layershell-1.0`; Tailscale is
  installed but **logged out** (`NeedsLogin`) — `sudo tailscale set --operator=soundbooth` then
  `tailscale up`. sshd is up on the LAN (:22, password auth; `authorized_keys` empty).
- Note: this Claude session runs inside gnome-terminal — a GNOME logout (to try Sway) kills it.
  Run agents in tmux before the live trial.

## Current State (2026-10-08 late — housekeeping, widgets autostart, CMP manual, SYSTEM-STATE pass)

- [x] **Livestream + camera widgets autostart** (`audio-routing/autostart/soundbooth-widget-*.desktop`,
  delay 20 s). Livestream at DP-1's right edge (2980,28), camera to its left (2512,28); both
  undecorated and **sticky (all workspaces)** via new `widget-window-ctl.sh sticky|settle`
  (the reassert loop moved there from the livestream launcher). Camera launcher now X11 +
  positioned like the livestream one. Launched live and screenshot-verified.
- [x] **CMP removed from startup:** `camera-management(-watch)` disabled, dropped from
  `soundbooth.target` `Wants=`, installer `MUST_NOT_ENABLE`s them; health PASS when stopped
  (23/23 health unit tests). CMP is still running this session; it won't start next boot.
- [x] Drift fixed (`install-booth-autostart.sh`, `start-booth-browser.sh` installed from repo);
  `--check` in sync. Old `auto-move-windows-soundbooth-patch/` deleted from the repo.
  Dashboard deps pinned (`requirements.txt` + `requirements.lock`).
- [ ] **Left for the operator:** `rm -rf dashboard/backend/.venv.py312.bak` (74 MB, untracked;
  auto-mode refused an irreversible delete) and `sudo systemctl disable autorandr.service`
  (system unit, needs root; harmless as is).
- [x] **SYSTEM-STATE pass:** qpwgraph/CMP manual, widgets + capture tool documented, VLC-era
  limitations removed, autologin + workspace extension verified by the 17:17 boot.
  **WirePlumber 0.5.13 re-test** (silent pacat on a temp null sink): plain stream falls back to
  Mixer and stays there (unchanged, ffplay-audio-guard still needed); `node.dont-fallback=true`
  now **kills** the stream (0.4 ignored it). Still unverified on 0.5: restore-stream stale
  channelVolumes replay. Test left inert `zz_*` entries in WirePlumber's restore-stream state.

## Current State (2026-10-08 — PTZ widget tested on the real camera; preset buttons; stop race fixed)

- [x] **Real-camera test:** pan/tilt/zoom/Home confirmed working by the operator.
- [x] **Preset grid (operator request, 19:50):** the widget always shows **9 buttons, 3x3, for
  camera slots 1-9** -- the presets already stored on the camera; nothing to re-save. Unnamed
  = "Preset N" and still recalls (backend now allows recall of slots 1-9 without a name;
  other unnamed slots still refused). "Edit names": a name box per tile (Enter saves; empty =
  back to "Preset N"; never touches the camera) + a confirmed "Save view" per tile.
  **Verified slot mapping on the real camera:** VISCA recall 1/2/3 gave three distinct stored
  positions, and the camera's parked position equals preset 1 -> camera presets 1-9 = slots 1-9.
  Tests: grid cases added to `ptz-widget-ui-test.js` (19) and `ptz-visca-test.py`.
  Not yet seen on screen (operator was using the desktop remotely on the other workspace).
- [x] **Preset buttons (superseded by the grid above):** presets now show as big one-tap buttons; an **Edit** mode adds a
  button for a slot the camera *already* stores (`save_position=false`, camera untouched),
  renames inline, and keeps Update view / remove there, out of reach during service.
  Slot picker now includes slot 0.
- [x] **Bug (operator, high speed): release sometimes kept the camera moving.** A stop could
  overtake an in-flight drive (drive does a power inquiry first; requests run on a thread
  pool), so the drive landed after the stop and ran until the 1.5 s watchdog. Fixed both
  ends: `ptz.py` drops a drive that started before the latest stop (generation counter
  under a lock); the widget sends a second stop once any in-flight drive returns.
  New race cases in `backend/tests/ptz-visca-test.py`. **Needs operator re-test at high speed.**
- [x] **Stale pages after deploys:** static files had no Cache-Control, so Chromium cached
  heuristically and the relaunched widget kept the old HTML/JS. Static mount now sends
  `Cache-Control: no-cache` (ETag revalidation). Dashboard restarted.
- [x] **DP-1 goes low-res/"zoomed" when the ATEM is off** (operator report). DP-2 is the
  ATEM's HDMI input; ATEM off removes DP-2, and the old `monitors.xml` (only `.bak` left)
  stored that 3-screen set as a **1920x1080 mirror with DP-4 primary**. Wrote a new
  `~/.config/monitors.xml` from `replicability/provision/generate-monitors-xml.py` (all 8
  subsets incl. DP-1; 4-screen layout identical to live). **Takes effect at next login/reboot;
  then verify** by powering the ATEM off and checking DP-1 stays 3440x1440. Note: if anything
  persists a display change via GNOME Settings before that reboot, Mutter rewrites the file
  from memory and drops these entries -- just re-run the script. Hardware alternative if
  window shuffling still bothers: an HDMI EDID emulator between DP-2 and the ATEM keeps DP-2
  "connected" so nothing changes at all.
- [x] **ATEM unplug/replug left the outputs wrong** (operator test, 19:00). Found: every
  display reconfiguration (even re-applying an identical layout) makes Mutter move the
  fullscreen ffplay program window onto DP-1, and moves FreeShow's Primary output to DP-1
  (760,180); FreeShow also *hides* Primary when DP-2 vanishes and never re-shows it. On
  replug, capture recovery restarted ffplay while DP-4 was temporarily at x=5360, so it
  landed wrong too. Result: booth covered by program video, FOH TVs (via ATEM) showing the
  desktop/FreeShow UI. Recovered by hand (windowmap/move, restart ffmpeg-display).
- [x] **New `display-layout-guard.service`** (`audio-routing/scripts/display-layout-guard.py`,
  installed + enabled, `WantedBy=graphical-session.target`, `PartOf=` per convention).
  Event-driven on Mutter `MonitorsChanged` + 60 s sweep: (1) DP-1 layout as above, applied
  TEMPORARY; (2) program window not on DP-4 -> restart ffmpeg-display, DP-4 gone -> minimise;
  (3) FreeShow Primary/Stage hidden or misplaced while their screen is present and the
  output is `active` in FreeShow's settings -> map + move. Window actions need two sightings
  3 s apart and are rate-limited. `--check` prints verdicts, changes nothing. Tests:
  `audio-routing/tests/display-layout-guard-test.py` (25). **Verified live** by re-applying
  the layout: both displaced windows put back automatically within ~5 s. **Still to verify:**
  a real ATEM unplug/replug, and that turning an output off in FreeShow sets `active:false`
  (the guard relies on that to leave a deliberately-off output alone -- unverified).
- [x] **FreeShow main window was fullscreen on DP-2** after the replug (operator photo: FOH TV
  showing FreeShow's "New show" dialog). Moved back to DP-1 (120,100 1200x900, un-fullscreened);
  guard rule 4 added: main window anywhere but DP-1 -> un-fullscreen + put back (29 tests).
- [x] **`capture-screen.py CONNECTOR out.jpg [--width N]`** (`audio-routing/scripts`, in `~/bin`):
  one-shot screenshot of a whole monitor via Mutter ScreenCast (works for DP-1; X11 grabs
  can't see the desktop or Electron windows). Read-only.
- [ ] **ScreenCast of DP-2/DP-3 returns black since ~19:00** (fresh sessions too; dashboard tiles
  frozen at 19:00:14), while DP-1 captures fine and FreeShow's own preview shows live slides.
  Started with the ATEM replug + my temporary DP-2-primary test (Mutter now reports two
  primaries). Expect it to clear at next login; if not, investigate. Physical DP-2 output not
  confirmed either way at the time of writing.
- [x] **Real ATEM shutdown observed (20:06:24):** DP-2 dropped; DP-1 stayed 3440x1440,
  primary, 0,0 (screenshot confirmed, nothing zoomed); DP-3/DP-4 shifted left to 3440/5360;
  guard moved FreeShow Stage onto DP-3's new position within 3 s; FreeShow hid Primary (expected);
  ffmpeg-capture lost the ATEM and ffmpeg-display restarted aimed at DP-4's new spot, with no
  window until video returns. Mutter now reports only DP-1 as primary (the oddity below cleared).
  **Still unobserved: the ATEM coming back** -- expect DP-4 to move back to 7280 and the guard
  to restart ffplay onto it and re-show FreeShow Primary on DP-2. Check
  `journalctl --user -u display-layout-guard` after the next power-on.
- **Mutter oddity (my test):** after temporarily making DP-2 primary, Mutter keeps reporting
  DP-2 *and* DP-1 as primary through every later apply (incl. `gdctl set`); the shell behaves
  as if DP-1 is the only primary. Should clear at next login. The guard deliberately does not
  require a single primary (it would loop).
- **Note:** the monitor layout differs from the 2026-10-04 widget notes: DP-1 is
  3440x1440 at +0+0 (DP-2 +3440, DP-3 +5360, DP-4 +7280). Widget currently placed by
  hand at ~2985,131 (launched with `--ozone-platform=x11` so it can be moved); placement
  and autostart still undecided. Check SYSTEM-STATE's display section against this.

## Current State (2026-10-04 night — PTZ camera control widget built)

- [x] **PTZ control app with named presets** (`dashboard/backend/app/ptz.py`, `static/widget-camera.html`,
  `~/bin/start-widget-camera.sh`). VISCA over TCP :5678 direct to the PT12X (confirmed with read-only inquiries;
  the camera is in **standby**, which is why CMP's preview was waiting). Press-and-hold pad + zoom + home, named
  presets mapped to camera slots (`~/.config/soundbooth/ptz-presets.json`), saves confirm because they overwrite
  the camera's slot. Safety: resend-while-held, stop on release/blur/hidden, 1.5 s backend watchdog, refuses in
  standby. Tests: `tests/ptz-visca-test.py` (fake camera, 38 checks) and `tests/ptz-widget-ui-test.js` (13).
  Dashboard service restarted to serve it; live `/api/ptz/status` → standby, move correctly refused.
- [x] **AI chat widget + Subsplash window launchers** (same session): chat client extracted to
  `static/js/agent-chat.js` (shared; main dashboard chat confirmed still rendering), `widget-chat.html`,
  `start-widget-chat.sh`, `start-widget-subsplash.sh`. Chat needs `ANTHROPIC_API_KEY` (not set); Subsplash needs a
  one-time login at the booth. Not positioned/autostarted.
- [x] PreSonus disconnected at 18:09:53 because the operator switched the board off (not the instability). If FOH is silent after it is powered back on: `~/bin/presonus-recover.sh`, or `systemctl --user reset-failed presonus-foh-bridge && systemctl --user start presonus-foh-bridge` (the watcher is rate-limited to 10 restarts/hour).
- [ ] **Real-camera test needed** (someone at the booth, camera powered on): move/zoom/home, save + recall a
  preset, check the page looks right on DP-1. Not yet decided: where the widget sits (zones), whether to add
  preset recall to the AI chat tools.

## Current State (2026-10-04 evening — remote follow-ups after the 26.04 upgrade)

- [x] **FreeShow black outputs fixed.** `start-freeshow.sh` passed `--use-gl=desktop`, which Electron on
  26.04 rejects (`Requested GL implementation (gl=none,angle=none) not found in allowed implementations:
  [(gl=egl-angle,angle=default)]` — GPU process died in a loop). Flag removed (installed to `~/bin`).
  Separately, `~/.config/freeshow/settings.json` had Primary at x=2789 (landed on DP-1, the booth monitor)
  and Stage at y=1080 (hung off DP-3's bottom). Reset to Primary (3440,0) / Stage (5360,0); backup
  `settings.json.bak.20261004-prefix`. Verified window positions with `xwininfo`; **not verified on the
  physical TVs** (they were off) — put a slide live and look. Why the saved bounds were wrong is unknown
  (file predates the upgrade, 11:35). `~/.config/monitors.xml` is missing (only `.bak`/`~` copies).
- [x] **qpwgraph no longer starts at boot** (not on the FOH path; the ALSA bridge is). Removed from
  `soundbooth.target`, `ensure-audio-routes.service` and the installer's enable list; now an
  `OPTIONAL_SERVICES` entry in health. Manual: `systemctl --user start qpwgraph`. Backup of the old units:
  `~/systemd-user-backup-20261004-qpw`.
- [x] **Health guard `session-guard`**: FAILs if any user unit `Wants=/Requires=/BindsTo=/Upholds=`
  `graphical-session.target` (the 26.04 login-loop cause).
- [x] **PreSonus: the Renesas uPD720201 PCIe card (06:00.0) is the fault.** On it, opening playback fails
  every time (`xhci-pci-renesas: unexpected command completion code 0x11` → `usb 5-1: Not enough
  bandwidth for altsetting 1`, bridge restart-loops); same errors on the 24.04 boots, so not the upgrade;
  a new cable changed nothing. On a motherboard port (bus 3, Matisse, shared with the ATEM) it enumerates
  clean and `presonus-foh-bridge` runs. **Audio end-to-end not verified** (nothing playing). The card's firmware is fine:
  `setpci -s 06:00.0 6c.l` = `00202609` → FW **2.0.2.6** (latest) loaded from its own ROM, so the
  `failed to load firmware renesas_usb_fw.mem, fallback to ROM` line is benign — no file needed. Cause of the
  `0x11` (xHCI "Parameter Error" on Configure Endpoint) is **unknown**; suspect this controller can't schedule
  the board's 64-ch high-bandwidth iso endpoints (unproven). Leave the board off this card.
  Bus 3 shares bandwidth with the ATEM (see the Audacity note) — a chipset-controller port (`02:00.0`,
  buses 1/2) is the preferred long-term home.
- [x] **Spotify: snap replaced by the apt `spotify-client`.** The snap's AppArmor blocked FreeShow's MPRIS
  polling (logged every second). Spotify rotated its repo key; upgrade left `spotify.sources` pointing at a
  0-byte key. Autostart now `/usr/bin/spotify`. Snap login data (`~/snap/spotify`) may still exist.
- [x] **Autologin restored** (operator ran the `sed` with sudo; backup `/etc/gdm3/custom.conf.bak-20261004`). Needs a real boot to verify: `journalctl -b -g 'already running'` should be empty and the session should start without the greeter.
- [ ] Still open: `camera-management` `:9999`, PreSonus audio end-to-end, TVs
  check of FreeShow, dashboard AI chat, stale WirePlumber 0.4 / GNOME 46 claims, autorandr cosmetic.

## RESUME HERE (handoff written 2026-10-04 ~14:50 CDT, before moving to a remote session)

Context: the 24.04 → 26.04 upgrade earlier today broke GDM login and several booth pieces. Read
`docs/ubuntu-26.04-upgrade-login-incident.md` (timeline, root cause, evidence) and SYSTEM-STATE.md's
"Ubuntu 26.04 upgrade" section first. Everything below was done and committed (`45fc39f`, `9b71208`,
`a6c7936`); working tree is clean except two intentionally-untracked items.

**Done + verified live:** login loop fixed (five units `PartOf=` not `Wants/Requires=`; clean login on
the next boot) · dashboard venv rebuilt on Python 3.14 (service up, HTTP 200) · WirePlumber Lua rules
ported to 0.5 `.conf` (ATEM rule verified after a live restart) · GNOME user extensions re-enabled.

**Open, in suggested order:**
1. **Reboot-verify** (operator was going to reboot): dashboard window lands on workspace 2;
   `soundbooth-multiview-workspace` extension no longer OUT OF DATE (`gnome-extensions info`); no
   `journalctl -b -g 'already running'`; ATEM card absent from `pactl list cards`; `ffmpeg-capture` up.
2. **Autologin is off** — `/etc/gdm3/custom.conf` has `AutomaticLoginEnable`/`AutomaticLogin=soundbooth`
   commented out (done 14:13 today during troubleshooting; not by an agent). Booth waits at the greeter
   after boot. Restoring needs root (operator's call). Safe to restore now the login loop is fixed;
   expect `gkr-pam: couldn't unlock the login keyring` under autologin (also happened on 24.04).
3. **PreSonus 32SX is not on USB** (`lsusb` empty; health FAIL; `presonus-foh-bridge` restart-loops,
   `presonus-usb-watch` says power-cycle) — power/cable, looks unrelated to the upgrade. Once it is back:
   confirm the PreSonus soft-mixer WirePlumber rule applies (`51-presonus-soft-mixer.conf`, never tested)
   and that FOH audio works (`~/bin/soundbooth-health.sh`, then `ensure-audio-routes.sh`).
4. **CMP preview:** `camera-management.service` is active but nothing listens on `:9999`
   (health WARN). Not investigated; `camera-management-watch` is supposed to recover it. Check whether
   it's upgrade-related (Electron/AppImage under GNOME 50, DISPLAY=:0 / Xwayland).
5. **Dashboard AI chat** untested after the venv rebuild (anthropic SDK jumped 1.4 → 1.11). Consider
   pinning `dashboard/backend/requirements.txt`.
6. **Stale 0.4-era claims** in SYSTEM-STATE.md (WirePlumber 0.4.17 behaviours — ffplay fallback to Mixer,
   `restore-stream`, `node.dont-fallback`; GNOME 46 extension-reload notes) are unverified on WP 0.5 /
   GNOME 50. Re-verify and correct as encountered. `ffplay-audio-guard` logged a failed park attempt
   during the WirePlumber restart — worth a look when the room is quiet.
7. **Cosmetic/cleanup:** `autorandr.service` failed (no profiles; disable or ignore); empty GNOME
   wallpaper URI; drop `tiling-assistant` per the cockpit plan (both tiling extensions are enabled, as
   before the upgrade); delete `dashboard/backend/.venv.py312.bak/` (74 MB, untracked) when satisfied;
   delete the obsolete `audio-routing/gnome-shell-extensions/auto-move-windows-soundbooth-patch/`
   (targets the retired Multiview; do not reapply).

**Known drift, not from today's work:** `install-soundbooth-system.sh --check` reports
`~/bin/install-booth-autostart.sh`, `start-booth-browser.sh`, `start-booth-dashboard-view.sh` differ
from the repo (looks like in-progress DP-1 widget work from earlier today). Resolve deliberately.

**Cautions for the next session:** don't restart `wireplumber` mid-service (ffplay audio can fall onto
Mixer/FOH). Nothing may `Wants=/Requires=/BindsTo=/Upholds=` `graphical-session.target` in a user unit.
Backups of today's edits: `~/systemd-user-backup-20261004-142803`,
`~/wireplumber-lua-retired-20261004/`.

## Current State (2026-10-04 — GNOME login blocked by user units starting graphical-session.target)

- [x] **Bug:** GNOME refused login ("A graphical session is already running!") because
  `Wants=`/`Requires=graphical-session.target` in five user units started the target before GNOME.
  Replaced with `PartOf=` in `ardour`, `qpwgraph`, `soundbooth-dashboard`, `hdmi-preview`,
  `camera-management`; `qpwgraph` `WantedBy=default.target` → `graphical-session.target`
  (`reenable`d). Repo copies in `audio-routing/systemd/` and `dashboard/systemd/` updated to match;
  convention recorded in SYSTEM-STATE.md. `verify` clean, no cycle warnings, nothing restarted.
  Backup: `~/systemd-user-backup-20261004-142803`.
- [x] **Verified by a real boot (14:33):** login succeeds, no "already running", no ordering-cycle
  warnings. Mechanism and timeline: `docs/ubuntu-26.04-upgrade-login-incident.md` (this was the
  24.04 → 26.04 upgrade made at 13:32–13:55 the same day; SYSTEM-STATE.md has a new
  "Ubuntu 26.04 upgrade" section listing what is now stale).
- [ ] **Post-upgrade problems found in the logs, NOT fixed** (details in the incident doc):
  1. ~~`soundbooth-dashboard` down~~ — **FIXED 14:39**: venv rebuilt on Python 3.14, service up,
     HTTP 200. Old venv at `dashboard/backend/.venv.py312.bak`. Agent chat (anthropic SDK
     1.4→1.11) not exercised.
  2. ~~WirePlumber 0.5 ignores the Lua rules~~ — **PORTED 2026-10-04** to
     `audio-routing/wireplumber/5{1,2}-*.conf` (live in `~/.config/wireplumber/wireplumber.conf.d/`,
     installer deploys them). **ATEM rule verified live** (WirePlumber restarted 14:42:
     `pactl list cards | grep -i extreme` now empty, capture unaffected, ffplay stayed on HDMI).
     PreSonus rule still unverified — needs the board on USB. Old Lua in `~/wireplumber-lua-retired-20261004/`.
  3. ~~GNOME user extensions disabled~~ — **FIXED 14:45**: `disable-user-extensions` → false,
     tilingshell + auto-move-windows ACTIVE. `soundbooth-multiview-workspace` metadata/`ws.index`
     fixed in repo + deployed but reads OUT OF DATE until the **next login** (shell caches
     metadata); verify the dashboard lands on workspace 2 after the next reboot.
  4. Autologin commented out of `/etc/gdm3/custom.conf` at 14:13 (operator troubleshooting);
     decide whether to restore. Needs root.
  5. PreSonus not on USB; `presonus-foh-bridge` restart-looping (power, not the upgrade).
  6. Cosmetic: `autorandr.service` start-limit-hit, empty wallpaper URI, assorted vendor noise.

## Current State (2026-10-04 even later — undecorated widget was landing under the top panel; fixed)

- [x] **Bug, caught live by the operator right after the decoration work
  above shipped:** the undecorated widget's top edge landed under/behind
  GNOME's top status bar on DP-1. Two separate problems, both fixed in
  `start-widget-livestream.sh` / `widget-window-ctl.sh`:
  1. **No panel clearance in the position math.** The script positioned
     using raw monitor Y (`POS_Y=$Y`, i.e. DP-1's own top edge, 1080) with
     no margin for the bar. `_NET_WORKAREA` can't be used to compute this on
     this box — it reports the full virtual desktop with nothing reserved
     (`0,0,7280,2520`), apparently because the bar is Shell/Wayland-native
     UI, not an X11 panel with strut hints, so Mutter never publishes a
     reduced workarea for XWayland clients to read. Fixed empirically
     instead: other DP-1 windows placed by Mutter's own (decorated) default
     placement — FreeShow, Spotify — land with their frame-top at
     monitor-Y + 28px. Added `TOP_PANEL_MARGIN` (default 28, override via
     `SOUNDBOOTH_WIDGET_TOP_MARGIN`) and apply it to `POS_Y`. If the booth's
     panel height/theme ever changes, re-derive this from a
     currently-correctly-placed window's Y, not by guessing.
  2. **Mutter re-decorated the window *after* the first successful
     undecorate**, during Chromium's own startup settling (GPU/vsync errors
     were logging around the same time) — confirmed live, not theoretical:
     watched it happen on a cold launch. No confirmed root cause (which
     internal Chromium map/configure event triggers Mutter to re-evaluate
     decoration isn't nailed down), so rather than chase it,
     `undecorate_when_ready()` now **keeps reasserting** undecorate+move for
     ~8s after the first success instead of trusting a single good read —
     same philosophy as `vlc-display-lib.sh`'s same-value-twice debounce for
     the DP-4 boot race elsewhere in this codebase. Watched a full cold
     launch catch and correct a real re-decoration mid-sequence, then stay
     clean 15s+ past the end of the reassertion window.
  - **New `move` action on `widget-window-ctl.sh`** (`CLASS move X Y`,
    absolute root coords via `xdotool windowmove --sync`) to support the
    reassertion above; also usable standalone for manual repositioning.
  - Verified visually at every step using the booth's own screenshot method
    — and specifically **screenshotted the outer frame window, not the
    inner client**, after catching myself making the same mistake once
    already this session (`import -window` on the client ID always shows
    clean content regardless of whether Mutter has it wrapped in a frame —
    it only proves the page itself renders, not that the frame is actually
    gone on screen).
  - **Unrelated housekeeping note found while fixing this:** `pkill -f
    "<pattern>"` self-matched the wrapping shell invocation **twice** more
    this session (the pattern text is also literally present in the
    submitted command's own argv) — confirms this isn't a one-off, it's a
    real recurring footgun for this kind of live-system work. Prefer
    killing a captured exact PID over `pkill -f` whenever the pattern might
    also appear in the current command's own text.

## Current State (2026-10-04 later — widget decorations stripped; reusable window-control script)

- [x] **`start-widget-livestream.sh` now launches undecorated** — no
  titlebar, no minimize/maximize/close buttons — so it reads as a fixed
  cockpit panel rather than a browser window. Two changes made together:
  1. Added `--ozone-platform=x11` to the Vivaldi launch (was native Wayland).
     Needed because X11 tools (`xdotool`/`xprop`) cannot see or manipulate a
     native-Wayland Vivaldi window at all — confirms/extends
     [[booth_gui_screenshot_method]] beyond "for screenshotting only": this
     is now how the widget runs permanently, not just a one-off capture
     trick. Same XWayland path several other booth apps (FreeShow, Camera
     Management Platform, Spotify) already use per earlier `wmctrl` output,
     so this isn't a new pattern for the machine.
  2. On launch, a backgrounded poll (`undecorate_when_ready()` in the
     script) waits for the window then calls the new
     **`widget-window-ctl.sh`** to strip it via a live `_MOTIF_WM_HINTS`
     property change. **Confirmed Mutter honors this live, no relaunch
     needed** — toggling `decorations=0`/`1` on the already-mapped window
     immediately drops/restores its `mutter-x11-frames` wrapper. Verified
     round-trip (undecorate → decorate → undecorate) on the real running
     widget without disturbing it.
- [x] **New `audio-routing/scripts/widget-window-ctl.sh`** (installed to
  `~/bin`) — generic by WM_CLASS (defaults to `SoundboothWidgetLivestream`):
  `status` / `decorate` / `undecorate` / `close`. This is the safety valve
  the operator asked for, since an undecorated window has no clickable
  close button: `widget-window-ctl.sh SoundboothWidgetLivestream decorate`
  gets the titlebar (and with it drag/resize/close-by-click) back by hand at
  any time; `... close` closes it outright. Operator's stated direction:
  fine with no close button long-term (`/thinking` toward a future custom
  tile manager that fills the screen with fixed panels, no open/close/drag
  needed), but wanted *some* recovery path — this is it.
- [x] **Found and fixed a real bug while building this:** `xdotool search
  --class "$CLASS" | head -1` is not reliable — Vivaldi/Chromium creates a
  second, hidden **10x10 helper window carrying the same `--class` string**
  as the real content window (name `vivaldi-stable`, instance
  `vivaldi-stable`; the real one's instance is the page URL). Matching by
  class alone and taking the first result silently grabbed the helper once
  and no-op'd on the actual window (titlebar stayed). Fixed by picking the
  **largest-area** match among same-class windows instead of the first —
  robust regardless of title text, which the widget's own `<title>` controls
  and could change independently.
- [x] **Verified visually, not just structurally** — screenshotted the real
  production widget (not a throwaway copy) before and after, via the
  established `--ozone-platform=x11` + `import -window` method: titlebar
  fully gone, content starts flush at the top edge, DP-2 tile still showing
  live real content throughout. Confirmed the live widget's browser process
  stayed healthy through the whole decorate/undecorate round-trip.
- **Minor, not yet addressed:** each decorate/undecorate toggle nudges the
  window's position/size slightly (Chromium re-lays-out its content bounds
  when the frame appears/disappears — observed drift was a few tens of
  pixels, not large). Not corrected automatically; if `widget-window-ctl.sh
  decorate` gets used for real troubleshooting, expect to reposition
  afterward rather than assuming it snaps back exactly.
- **Earlier in this same session:** also did the deferred first real
  launch-and-eyeball pass (see entry below) and found/worked around a
  stability issue where a parallel throwaway verification browser killed the
  real widget's process (cause not confirmed — leading suspects a `pkill -f`
  pattern self-match or GPU contention). That risk is unchanged by today's
  decoration work; still avoid running a second Vivaldi verification
  instance at the same time as the real widget.

## Current State (2026-10-04 — livestream widget launched and eyeballed for the first time)

- [x] **Launched `~/bin/start-widget-livestream.sh` live on DP-1** (positioned
  top-right of the ultrawide, 4900,1080 / 460x900 per the script's placeholder
  geometry) — confirmed with the operator first that no service was in
  progress (Sunday, late morning) before doing it, per the prior session's
  deferral note below.
- [x] **Visually verified via a throwaway `--ozone-platform=x11` capture**
  (same method as [[booth_gui_screenshot_method]]): title bar reads
  "Livestream", status correctly shows **"Off air / Not streaming"** with a
  **Start Livestream** button, and the DP-outputs tiles render — **DP-2
  (FreeShow Primary) showed real, current lyrics text**, confirming the
  preview pipeline behind the widget is genuinely live, not stale/placeholder.
  DP-4/LIVESTREAM tiles were black, consistent with no program feed /
  relay-off at the time. DP-3 wasn't scrolled into view this pass.
- [x] **Deliberately did not click Start/Stop** — that control hits the real
  `/api/services/.../start` endpoint regardless of which browser window
  triggers it, so exercising it from a throwaway verification instance would
  have started the actual broadcast to Subsplash. Confirm-modal / real
  start-stop behavior is still **not yet exercised**.
- [x] **Found and worked around a reproducible-once stability issue:**
  running the throwaway X11 verification browser *alongside* the real widget
  killed the real widget's browser process with no crash report and no OOM
  in `dmesg` — cause not confirmed. Leading suspects, neither confirmed:
  (a) a `pkill -f "user-data-dir=/tmp/..."` cleanup command matching more
  than the throwaway instance (the pattern text was also present in the
  wrapping shell invocation's own command line — a pkill/pgrep self-match
  footgun worth remembering for future cleanup commands: prefer killing a
  captured exact PID over `pkill -f` with a pattern that may also appear in
  the current command's own argv); (b) GPU/compositor resource contention
  between two simultaneous Vivaldi instances on this machine's single WX3200
  (same class of fragility as CMP's documented GPU-process crashes). Worked
  around by not running a verification instance and the real widget at the
  same time going forward. Relaunched the real widget afterward; confirmed
  stable on its own.
- [ ] **Still not done:** disable `tiling-assistant`, real Start/Stop +
  confirm-modal click-through, DP-3 tile visual check, decide autostart
  wiring once zone geometry is picked.


### 2026-12-06 — FreeShow drop folder
- Drag-and-drop *into* FreeShow doesn't work here (sway/Electron). New: drop files in **`~/Documents/To-FreeShow`** →
  `freeshow-import.path/.service` (user units, enabled) run `~/bin/freeshow-import.sh`, which moves mp4 → FreeShow
  Videos, images → Pictures (`~/Documents/FreeShow/Media/*`, the FreeShow media folders); webm/mkv/mov/avi are converted first.
  Tested with an mp4. Not yet in volunteer docs / SYSTEM-STATE helpers list.

### 2026-12-13 — service-morning issues (to look at after service)
- **ATEM auto-record did not take at first:** follower sent start at 09:23:09 via 172.27.13.169 (USB network);
  at 09:24:09 "2 start attempts without a recording -> reconnecting", reconnected via 192.168.2.252; operator also
  pressed Start Recording. Recording confirmed ("Service 2026-12-13", T9). Check why the USB-network path didn't start it.
- **Board USB capture refused again** (`usb_set_interface failed (-71)`, same as 2026-11-22): stream-audio recording
  failed 4x from 09:23. No board audio today; mix analysis to be done from the ATEM recording instead.

- **Board power-cycled 09:26 (operator) fixed the -71 refusal**; recording resumed 09:27 (`stream-audio-2026-12-13_0927.flac`).
- **Per-channel board recording (operator decision 2026-12-13):** channels 1-24 except 21 (21/25/26 = PC audio), one mono
  FLAC each under `~/Recordings/stream-audio/channels/<stream file name>/chNN.flac`, kept **28 days**; the stream FLAC is kept
  forever. Same 64-ch capture as the stream mix (no extra USB load). Built + tests pass in the repo
  (`audio-routing/scripts/stream-audio-record.sh`, `audio-routing/tests/stream-audio-record-test.sh`); **Installed to ~/bin
  2026-12-13 10:33** after the stream ended (atomic replace); first real run = next stream. Env: `STREAM_AUDIO_CHANNELS`,
  `STREAM_AUDIO_CHANNEL_KEEP_DAYS`.

## Current State (2026-09-27 — DP-1 cockpit: plan + first widget)

- [x] **Plan written:** `docs/dp1-desktop-cockpit-plan.md` — DP-1 desktop
  reorg (zoning FreeShow/Spotify vs. a fixed widget column), tiling-extension
  cleanup (drop `tiling-assistant`, keep `tilingshell`), widget approach
  (small Vivaldi `--app=` pages, same pattern as the existing dashboard/
  FreeShow launchers), and a camera-control widget design (VISCA/HTTP
  direct to the PT12X, no video, replaces CMP for day-to-day preset recall).
  Window-to-DP-1 "locking" deliberately deferred — see the doc.
- [x] **Built: livestream cockpit widget** —
  `dashboard/backend/static/widget-livestream.html` /
  `js/widget-livestream.js` (relay start/stop + DP-2/DP-3/DP-4/LIVESTREAM
  preview tiles, no other dashboard chrome). Extracted the shared
  `js/hdmi-grid.js` out of `dashboard.js` in the process so the grid isn't
  duplicated between pages. Launcher `start-widget-livestream.sh` installed
  to `~/bin` and wired into `install-booth-autostart.sh`'s copy step (no
  autostart `.desktop` yet — manual launch only:
  `~/bin/start-widget-livestream.sh &`).
- [x] **Verified backend-level only:** JS syntax check on all three touched
  files; live dashboard service (already running) correctly serves the new
  page/JS and still serves the unchanged main dashboard after the refactor.
- [ ] **Not done, on purpose:** this landed while a service was likely still
  in progress, so no GNOME extension was disabled and no new on-screen
  window was launched — didn't want a surprise window appearing mid-service.
  **Next session should:** disable `tiling-assistant`, actually launch the
  widget and eyeball it (real Start/Stop click, confirm modal, tile
  freshness), then decide autostart wiring once zone geometry is picked.
- [ ] Camera control widget, Subsplash status widget, AI chat widget, and
  the actual DP-1 zone layout are all still pending — see the doc's build
  order.

## Current State (2026-09-27 — Stage (DP-3) went black during worship; dashboard tile agrees, points away from the extender)

- [ ] **Incident (Sun 2026-09-27, during worship):** the physical Stage monitor
  (fed by the GoFanco extender on **DP-3**) went black. Operator reset the
  transmitter; it came back briefly, then went black again. The dashboard's
  own **Stage preview tile** (captures DP-3 directly off the GPU via Mutter
  `RecordMonitor`, *before* the extender — see "Control dashboard" /
  `hdmi-preview-capture.py` in SYSTEM-STATE.md) also showed black at the same
  time, while **FreeShow itself indicated Stage output was fine**.
- [x] **Checked (this session, after the fact) — nothing flapped at the OS/GPU
  level on DP-3 during the service window (~08:06 boot through ~10:04):**
  - No kernel DRM hotplug/link-training/EDID messages for any connector,
    filtered broadly (`amdgpu|edid|dp_aux|link.train|dpcd|hotplug`).
  - No GNOME Shell monitors-changed/reconfigure event for DP-3 (`tilingshell`'s
    monitor-name refresh at 09:53 just re-queried existing geometry, coords
    unchanged from boot).
  - `hdmi-preview.service`'s **`stage`** ScreenCast session (PipeWire node 146)
    ran the entire window with **zero errors/restarts** — it stayed healthy
    and kept capturing real frames from DP-3 the whole time.
- **Read on this:** because the capture pipeline never errored and the GPU
  never logged a disconnect, the dashboard tile's black frames were **real
  frames of DP-3's actual composited output at that moment** — not a stale
  image and not a capture-side failure. That means the fault most likely
  isn't a source-side (GPU↔transmitter) HDMI link drop — it looks more like
  **FreeShow's Stage output window itself was rendering black** (or not
  rendering) while the rest of FreeShow (and the operator's view of it) looked
  normal. This would also explain why resetting the transmitter looked like it
  "briefly restored" it: coincidence, or the reset-driven activity nudged a
  redraw, rather than the extender itself being the root cause.
- **Not fully confirmed** — no direct visibility into the extender's own link
  state (no telemetry from that hardware), so a downstream RX-side fault
  that doesn't produce a source-side HPD toggle can't be ruled out
  completely. But the OS-side evidence points at the **Stage output window**,
  not the extender, as the first thing to check next time.
- **Next occurrence — do this to disambiguate:** watch
  `journalctl --user -u hdmi-preview.service -f` and the dashboard Stage tile
  *before* touching the transmitter. If the tile is still updating (fresh
  timestamps) but black, that confirms FreeShow's Stage output window is the
  fault, not the hardware link — try toggling FreeShow's Stage output off/on
  from within FreeShow rather than power-cycling the transmitter. If the
  dashboard tile instead reports the capture service down/erroring, that
  points back to the extender/GPU link after all.
- **Operator's read (post-service):** believes it was the extender; can't
  explain the black screen otherwise, but also noted that **switching to a
  different presentation in FreeShow may be what actually fixed it** — not
  the transmitter reset. That detail leans toward the FreeShow-output-window
  theory above (an app-level action wouldn't repair a hardware link fault),
  but is not confirmed either way. Recovered on its own by the sermon; no
  recurrence same session.
- **Not yet identified:** which presentation/slide was on screen when it went
  black (worth checking for video/embedded media — would explain a
  render-stuck output window). Ask next time it comes up.
- No fix applied yet — diagnostic only.

### Extender hardware — upgrade options discussed (not yet decided)

- Operator asked what's better than the current **GoFanco** units (2020
  hardware) given today's incident on the DP-3/pulpit unit specifically.
  Two directions, not yet chosen between:
  1. **Real HDBaseT extender** (already the planned upgrade in this doc's
     "Known limitations" section) — e.g. Monoprice Blackbird 4K series,
     J-Tech Digital, OREI. Proper HDBaseT chipset vs. GoFanco's Cat-balun
     tech: sturdier EDID/link-training handshake, more distance headroom,
     usually single-cable PoC power.
  2. **Drop the extender box entirely for the DP-3/pulpit run specifically,
     if it's short** — an active fiber-optic HDMI cable (one cable, no
     separate TX/RX pair) has fewer failure points than any extender kit.
  - **Blocking fact, still unverified:** DP-3's actual cable run length.
    `docs/equipment-and-connections.md` flags this `NEEDS VERIFICATION` —
    only the *other* extender (DP-4 → outside TVs) has a confirmed length
    (~200 ft). Measure/estimate the pulpit run before buying either way.

## Current State (2026-09-20 — program audio leaked to FOH after HDMI extender reset)

- [x] **Incident (Sun 2026-09-20, ~09:25, live stream running):** the operator reset
  the HDMI-over-Cat extender feeding the back TVs. DP-4 dropped and returned
  (journal: "Silicon Image 36\"" monitor gone 09:25:11, back 09:25:16), and the
  livestream/program audio came out of the house speakers. Operator rebooted at
  09:25:39 (~30 s later) to stop it. Third occurrence of "ffplay audio on Mixer"
  (also 2026-09-13, and an earlier entry below) — first time the cause is known.
- [x] **Root cause (reproduced, not merely inferred):** ffplay is pinned to the
  HDMI sink only by `PULSE_SINK` at startup. When that sink vanishes, WirePlumber
  0.4.17 moves the stream to the default sink, **Mixer → PreSonus/house speakers**,
  and does not move it back when the sink returns. Reproduced with a silent
  `paplay` stand-in on a temporary null sink. One link is *not* directly observed:
  WirePlumber logs nothing at default level, so the sink vanishing at 09:25:11 is
  inferred from the monitor event, the symptom and the reproduction.
- [x] **Fix: `ffplay-audio-guard.service`** (`audio-routing/scripts/ffplay-audio-guard.sh`).
  Event-driven (`pactl subscribe`) + periodic sweep. HDMI sink missing → park ffplay
  on **LocalLive** (null sink) first, then try to restore the card profile; sink
  back → move ffplay onto it. Touches only streams named `ffplay`. Measured with
  silent stand-ins: ~40 ms on Mixer before parking, ~40 ms to restore. It cannot
  reduce that gap to zero (races WirePlumber's own fallback).
  - Bugs found by testing, worth knowing: `pactl subscribe` block-buffers on a pipe
    (needs `stdbuf -oL`, otherwise events arrive minutes late); every `pactl` call
    emits client events, so a naive loop wakes itself and a chatty client can starve
    the sweep (the coalescing window is capped); the sink's "new" event can precede
    it appearing in `pactl list` (hence a 1 s sweep while parked).
  - **Not tested on the real card:** the actual profile-repair call and a real
    hotplug. Do that once, with the room quiet and the stream off: watch
    `journalctl --user -u ffplay-audio-guard -f`, then
    `pactl set-card-profile alsa_card.pci-0000_07_00.1 off` and back to
    `output:hdmi-stereo-extra1`.
- [x] **Removed dead code:** `audio-routing/wireplumber/50-soundbooth-software-to-mixer.lua`.
  Both its rules lived in `alsa_monitor.rules` (ALSA devices only); verified
  neither ever applied `node.target` to a live stream. Also dropped the health
  check that only looked for that file. Software reaches Mixer because Mixer is the
  default sink. `51-`/`52-` are real device rules and stay.
- [x] **Dead end, don't retry:** `node.dont-fallback=true` reaches the stream but
  WirePlumber 0.4.17 falls back regardless.
- **Quick live remedy if it ever recurs without the guard:**
  `pactl move-sink-input <ffplay id> LocalLive` (silences instantly), then
  `pactl set-card-profile alsa_card.pci-0000_07_00.1 output:hdmi-stereo-extra1` and
  `systemctl --user restart ffmpeg-display.service`. No reboot needed.
- Residue: my test sinks left four inert `Audio/Sink:node.name:zz_repro_sink:*` lines in
  `~/.local/state/wireplumber/restore-stream` (WirePlumber rewrites the file from memory,
  so deleting them live doesn't stick). Harmless; purges on a `wireplumber` restart.


## Current State (2026-09-14 — MacBook formally added to architecture; ATEM switcher research)

- [x] **Decision: MacBook is now part of the documented architecture, as a
  maintenance-only workstation.** Formalizes what was already true in practice —
  ATEM Software Control, PreSonus Universal Control, and (optionally) H2R Layouts
  have no Linux build and run from an old MacBook kept around for exactly this.
  **Explicitly non-operational**: nothing in `soundbooth.target`, the livestream
  path, or `livestream-autostart.timer` depends on it. If the Mac is dead or
  missing on a Sunday, that is expected and does not block a service.
- [ ] **Not yet merged:** full write-up ready for `SYSTEM-STATE.md` — new section
  covering role/boundary, the `/dev/video0` USB-contention risk (Mac-side ATEM work
  must use the network address in `atem.conf`, never USB, while
  `ffmpeg-capture.service` is running), archived-installer policy, tiered backup
  strategy, and rebuild steps. Drafted in a planning conversation; needs a human
  read-through and merge, not a direct paste — verify section numbers/anchors
  don't collide with existing SYSTEM-STATE.md content before merging.
- [ ] **First real action item from that doc:** test whether `openswitcher`
  (`apt install openswitcher`) can read the ATEM's macro pool and SuperSource
  config over the network (address in `atem.conf`). If yes, ATEM backup can become
  a scheduled job on the booth PC with **no Mac involved at all** — extend
  `soundbooth-backup-configs.sh` rather than building something parallel, and
  deploy any change through `install-soundbooth-system.sh` (not a hand copy, per
  the existing REBUILD.md caution about stale hardcoded IPs). If OpenSwitcher can't
  do it, fall back to a `launchd`-pushed folder on the Mac (`~/SoundboothBackups/`)
  syncing to the booth PC over SSH — push, not pull, since the Mac is the
  intermittent party.
- [ ] **Mixer channel map in progress**, from board photos — channels 1–16 and
  25–32 plus FX returns/aux/tape/talkback captured. **Still needed:** a third
  photo for channels 17–24. **Needs verification at the board:** channel 26 reads
  as unlabeled/blank — confirm that's intentional; channels 2 and 4 both read
  "Ac Gtar" — confirm two acoustic guitar channels is correct and not a misread.
  Save as `docs/mixer-channel-map.md` once complete.
- [x] **ATEM switcher replacement explored, no decision made.** Operator dislikes
  the Extreme's overlay/scene-layout workflow (text-based macro authoring vs.
  a visual editor) and its livestreaming/networking performance — both already
  solved on this system by routing livestream through ffmpeg/SRT rather than the
  ATEM's own encoder, so the networking complaint is largely moot for this booth
  specifically. Options surfaced: **H2R Layouts** (free graphical SuperSource
  layout builder, exports ATEM XML macros, native Mac app available given the
  maintenance workstation decision above) as a way to keep the current ATEM but
  fix the authoring workflow; **Roland V-80HD/V-160HD** as a hardware alternative
  with front-panel scene-memory recall (no computer needed to change looks) and a
  documented ASCII remote-control protocol, at the cost of losing SuperSource-style
  versionable config; **ATEM Television Studio HD8** as an in-family upgrade that
  doesn't fix the authoring complaint. No purchase decision — next step if pursued
  is trying H2R Layouts against the current hardware before spending on new
  switcher hardware.
- **Process note for `repo-pointer.md`:** the instruction to "fetch [the repo]
  before offering architecture opinions" assumes web-fetched GitHub content is
  current. In this session it repeatedly returned a stale cached copy (same
  `meta-request-id` across multiple fetches, several days behind actual repo
  state) with no visible indication it was stale. `project_knowledge_search`
  against the project's GitHub connector returned correct, current content
  instead. Worth updating the pointer to check project knowledge first and treat
  web-fetched repo state as possibly several days stale.

Updated: 2026-09-13 (rebuild reproducibility closed; livestream schedule added)

## Current State (2026-09-13 — a fresh rebuild now actually reproduces this machine)

- [x] **`install-soundbooth-system.sh` replaces the hand-copy rebuild step.** Installs
  scripts → `~/bin`, units → `~/.config/systemd/user` (incl. `dashboard/systemd/` and
  the flat-stored `*.service.d-*.conf` drop-in), then enables the 19 units that should
  run. `--check` reports drift read-only and exits 1 — runnable against the live booth
  any time. Never starts/stops anything, so it's safe to run mid-service.
- [x] **The old flow did not reproduce this machine.** It copied units and enabled only
  `soundbooth.target`. But `enable`-created `.wants` symlinks don't exist on a fresh
  box, so everything wired only that way — `soundbooth-dashboard`, all three
  `hdmi-preview*`, `camera-management`, `ffmpeg-capture-watch` — was never enabled at
  all on a rebuild.
- [x] **Three load-bearing units existed only on the live box, not in git:**
  `qpwgraph.service` and `virtual-sinks-loaded.target` (both named in
  `soundbooth.target`'s `Wants=`, so a rebuild would have failed to start them) and
  `ardour.service`, plus its `start-ardour.sh`. All now in the repo, with their
  hardcoded `/home/soundbooth/bin/...` normalised to `%h/bin/...`.
- [x] **Found and fixed real drift while doing it:** `~/bin`'s copies of
  `camera-management-watch.sh`, `livestream-camera-watch.sh` and
  `start-camera-management.sh` predated commit 78da888 and still carried the **real
  camera LAN IP** as their fallback default, long after the repo had externalised it.
  Verified empirically that `camera.conf`'s plain assignment overwrites the fallback
  before installing, so the effective IP was unchanged; restarted the three services
  afterwards (`install` rewrites the same inode, and these are long-running scripts).
  `~/bin` now contains no real LAN IPs.
  - REBUILD.md step 4 previously said to restore `~/bin` from backup — which is how
    that drift survived. It now says to install those from the repo instead, and
    restore from backup only what genuinely isn't in git.
- [x] **Assertion, not just omission:** the installer fails if `ffmpeg-srt-relay.service`,
  `ardour.service` or `virtual-sinks-loaded.target` is ever enabled. The first is the
  boot-streaming regression; the other two are manual/ordering-only by design.
- [x] **Retired Grok surface removed from the live box** (commit 78da888 retired it in
  git; the machine still carried it). Deleted `~/.config/systemd/user/sunday-grok.service`,
  `~/bin/sunday-grok-session.sh`, `~/.config/soundbooth/sunday-grok.conf`, and the staged
  `~/grok-sudoers-{full,limited}`. None were in git, so a rebuild never recreated them.
- [x] **SECURITY: `/etc/sudoers.d/grok-agent` was still installed and active — removed.**
  Despite being labelled "limited" it granted `soundbooth` **passwordless** `rm`, `chown`,
  `chmod`, `visudo`, `systemctl`, `apt-get`, `dpkg`, `snap` and `cat` — i.e. root-equivalent:
  `visudo` rewrites sudoers, `chown`/`chmod` take any file, `cat` reads `/etc/shadow`.
  It directly contradicted the reasoning already written into
  `audio-routing/sudoers.d/presonus-usb-reset` ("Deliberately NOT granted: systemctl,
  modprobe, usbreset, tee, or any general-purpose binary — each trivially escapable into
  a full root shell").
  - Verified before removing that `soundbooth` is in the `sudo` group, so normal password
    sudo is unaffected; `visudo -c` parsed clean beforehand; confirmed afterwards that a
    previously-granted command (`sudo -n df`) is now refused, and that the narrow
    `presonus-usb-reset` grant still works.
  - Worth considering a `soundbooth-health.sh` check that flags any broad NOPASSWD grant
    for this user, so a future agent install can't quietly reintroduce one.
- [x] **Grok CLI credential dropped, tool kept** (operator's call): removed
  `~/.grok/auth.json`; the 544 MB install stays. Confirmed no `xai-`/`sk-` style secret
  remains anywhere in `~/.grok` (the one credential-shaped hit in `config.toml` was a
  plugin marketplace git URL). Note `/` is at **88 %** (5.5 GB free) if space is ever needed.

Updated: 2026-09-13 (livestream boot-autostart removed; recurring schedule added)

## Current State (2026-09-13 — livestream no longer auto-starts at boot; Sunday 09:23 schedule)

- [x] **The livestream no longer starts at boot.** `ffmpeg-srt-relay.service` had
  `WantedBy=soundbooth.target`, and `stop-live-stream.sh` is a runtime `systemctl
  stop` that does **not** survive a reboot — so *every* boot, including midweek
  maintenance, started pushing to Subsplash (then `livestream-camera-watch` killed
  it ~75s later, so it showed up as ~75s of unattended dead air per boot rather
  than an obvious fault). Relay is now `static` (no `[Install]`).
  - **Two changes were required, not one.** Dropping the relay's `[Install]` alone
    did nothing observable at boot, because `ffmpeg-srt-watch.service` is itself
    boot-enabled and carried `Wants=ffmpeg-srt-relay.service`, which pulled the
    relay up anyway. Caught by checking `list-dependencies --reverse` rather than
    trusting the disable. `Wants=` removed (kept `After=`); safe because
    `ffmpeg-srt-watch.sh`'s `do_restart()` already no-ops while the relay is
    inactive. Verified via `show -p Wants/Requires` on `soundbooth.target` — the
    only remaining reverse edge is `ConsistsOf` (from `PartOf=`), which propagates
    stop/restart but never starts.
  - [x] **`soundbooth.target`'s `Wants=` line corrected** (2026-09-13). It still named
    the retired pre-split `ffmpeg-srt.service`, which had resolved to `not-found` on
    every start since 2026-08-23, and omitted `ffmpeg-capture`/`livestream-camera-watch`.
    Replaced the dead name with `ffmpeg-capture.service` (its always-on half) and added
    `livestream-camera-watch.service`. Every name in the line now resolves.
    - This was **not** purely cosmetic: on a from-scratch rebuild, REBUILD.md enables
      only `soundbooth.target`, so that `Wants=` line — not the `.wants` symlinks,
      which don't exist yet on a fresh machine — is what pulls units in. `ffmpeg-capture`
      being absent meant a rebuilt booth would not have started capture from the target.
    - `ffmpeg-srt-relay.service` is deliberately **still absent**, with a comment in the
      unit saying so: adding it would restore boot-time streaming, the regression this
      session removed. Verified after the change that the target's resolved `Wants` does
      not contain the relay, and that nothing started or stopped as a result.
- [x] **Recurring auto-start schedule: every Sunday 09:23** (`livestream-autostart.timer`
  → `livestream-autostart.service` → `~/bin/livestream-autostart.sh`). Managed with
  **`~/bin/livestream-schedule.sh`** (show / `--set "<calendar spec>"` / `--clear` /
  `--enable` / `--disable`), which validates specs and writes a timer drop-in.
  `Persistent=false` so a missed trigger stays missed instead of starting a stream
  late on the next boot; `AccuracySec=1s` so 09:23 means 09:23.
- [x] **The trigger waits for a real camera frame before starting the relay** (up to
  20 min, reusing the RTSP frame-pull probe — ping alone is untrustworthy on this
  camera). Without it the scheduled start and `livestream-camera-watch` fight: the
  stream comes up at 09:23 with the camera still off and gets killed ~75s later.
  On timeout it does not start and logs a WARNING. Manual start is unaffected.
- [x] **Health + tests.** New `check_livestream_schedule` (`livestream` section):
  WARNs if the schedule is disarmed, and WARNs if the relay ever reads `enabled`
  again (regression guard for exactly the bug above). 7 new cases in
  `health-check-unit-tests.sh` (23 total, all passing); its fake `systemctl` gained
  `UnitFileState`/`ActiveState`/`NextElapseUSecRealtime` plus a `refute_result` helper.
- [x] **Verified:** schedule armed and reporting `next: Sun 2026-09-20 09:23:00 CDT`;
  `--set`/`--clear` round-trip with no `OnCalendar` accumulation; invalid specs
  rejected; the trigger's disable and camera-timeout paths both exit 0 **without**
  starting a stream (relay confirmed still inactive after each).
  - Found and fixed while testing: the script sourced `camera.conf` *after* reading
    the environment, and `camera.conf` hard-assigns `CAMERA_NETWORK_IP` — so conf
    silently beat env, inverting the house `env > conf > default` order and making
    a dry-run override probe the real camera. Now captures env first and reapplies,
    matching `soundbooth-health.sh`'s idiom.
- [x] **Dashboard panel for the schedule** (added later the same day). New
  `dashboard/backend/app/livestream_schedule.py` + `GET/POST /api/livestream/schedule`
  and `POST /api/livestream/schedule/arm`; "Livestream Schedule" card in the left
  column with day toggles, a time picker, and an arm/disarm button.
  - Reads via `systemctl --user show -p`; writes via `~/bin/livestream-schedule.sh`
    so the OnCalendar-reset rule lives in exactly one place. Deliberately **not** in
    `units_manifest.json` — that models start/stop/restart on a service, not "set a
    recurring time", so `ConfirmStore` doesn't apply; the frontend confirms
    *disarming* with its own modal (same precedent as `recording.py`/`calibrate.py`).
  - Specs are validated twice before reaching a unit file (character allowlist, then
    `systemd-analyze calendar`), always passed as a single argv element. Confirmed
    `systemd-analyze` alone already rejects newline/`;`/backtick/`$(...)` payloads.
  - The day/time controls only render for a simple weekly spec; anything richer is
    shown read-only with a pointer to the CLI, so the UI can't silently rewrite a
    schedule set deliberately. Panel also warns if the relay ever reads `enabled`.
  - **Verified:** all three endpoints over real HTTP with a session — GET, set
    (valid / invalid → 400 / injection → 400), disarm → re-arm → restore, and no
    `OnCalendar` accumulation through the API path. New HTML/JS/CSS confirmed served
    (not stale); every `sched-*` ID cross-checked between HTML and JS; the two pure
    functions (`parseSimpleSpec`/`buildSpec`) unit-tested in Node, 13 cases incl. the
    negative ones.
  - **Frontend behaviour is tested, appearance is not.** New
    `dashboard/tests/livestream-schedule-ui-test.js` (`node` it; exit 0 = pass, 34
    assertions) slices the schedule block out of the real `dashboard.js` and runs it
    against a DOM stub, covering every `refreshSchedule()` branch — armed, disarmed,
    streaming-now, the relay-boot-enabled warning, timer-not-installed, and the
    important one: a spec too complex for the controls renders **read-only** so the
    UI can't rewrite it. It re-reads the source each run (no copied fixture to drift)
    and fails loudly if the section marker comments are renamed.
- [x] **Rendered and visually verified** — both the editable state (armed pill, Sun
  highlighted, 09:23 AM, Save/Disarm) and the read-only state (raw spec shown, day/time
  controls correctly hidden), confirming the complex-spec branch end to end against a
  real CLI-set schedule. Found and fixed one cosmetic bug only a render would catch:
  a stray "." left floating after the inline "switch to a simple weekly time" button;
  both buttons now sit on one row.
  - **How to screenshot a GUI app on this machine** (non-obvious, cost a lot of dead
    ends — see [[booth_gui_screenshot_method]]): launch it with
    **`vivaldi --ozone-platform=x11`** + a temp `--user-data-dir`, then capture with
    ImageMagick **`import -window <id>`**. Vivaldi normally runs *native Wayland*, so
    X11 tools can't see it — forcing the X11 ozone backend puts it in the XWayland
    tree where `xdotool search` and `import` work. Make the window taller than the
    page (`--window-size=1450,2350`) and crop afterwards: synthetic scroll/key events
    do **not** reach these windows reliably, so never depend on scrolling.
  - Dead ends, for the record: no Chrome (the claude-in-chrome skill needs it);
    Vivaldi strips headless support (`--headless` / `--headless=new` both hang);
    Firefox `--screenshot` exits 0 writing nothing (its `-CreateProfile` silently
    fails to register, so `-P` then finds no profile and it exits); GNOME 46 denies
    `org.gnome.Shell.Screenshot` over D-Bus to unsandboxed callers.

Updated: 2026-09-06 (dashboard AI agent bridge wired to Claude)

## Current State (2026-09-06 — dashboard AI agent chat is live code, not a stub)

- [x] **`/ws/agent` now runs a real Claude session.** New
  `dashboard/backend/app/agent.py` (`AgentBridge`): one shared session for
  every connected chat panel, official `anthropic` SDK, async manual
  streaming loop. Model `claude-sonnet-5` at `effort: low`
  (`AGENT_MODEL` in `dashboard.conf` overrides). Tool surface built in
  `agent_tools.py` (`build_tool_specs` / `call_tool`): health, service
  list/logs, HDMI output status, `read_doc`, `restart_service`, and
  *staging only* for the livestream `start`/`stop`. Every unit/action
  still passes `units.check_action_allowed` + `confirm_store` — the agent
  can't touch anything the buttons can't.
- [x] **Livestream start/stop from chat = model stages, human clicks.** A
  confirm-gated tool call comes back as `requires_confirmation`; the
  bridge strips the token out of the model's view, emits a
  `confirm_request`, and the frontend runs the real action via the same
  `POST /api/services/{unit}/{start,stop}` endpoint a button uses.
  `operator_confirmed()` feeds the outcome back so the agent can react.
- [x] **Verified without a key** (unconfigured path: panel loads, disabled,
  notice shown) **and with a mocked Anthropic client** (tool-call loop,
  streaming, staging with token withheld, confirm-feedback turn). Live
  end-to-end needs `ANTHROPIC_API_KEY` in `~/.config/soundbooth/dashboard.conf`
  — see "Getting an API key" in `dashboard/README.md`.
- [ ] Not done: retire `sunday-grok.service`'s terminal launch once trusted;
  "New chat" control in the panel (`reset` is handled backend-side);
  conversation does not survive a dashboard restart (in-memory).

Updated: 2026-09-04 late night (HDMI preview honest-staleness fix; PreSonus USB recurrence — improved, not eliminated)

## Current State (2026-09-04 late night)

- [x] **DP-2/DP-3 dashboard preview tiles no longer flash "unavailable" on
  long static slides.** Root cause: Mutter's damage-based ScreenCast only
  emits a frame when the screen's pixels change, so the old age-based
  staleness check flagged normal static content as broken. Fixed by
  checking whether the responsible capture service is actually running
  instead — holds the last frame indefinitely while alive, only reports
  unavailable if the service is genuinely down. Verified both directions
  live (including manually stopping the service and confirming it
  correctly flips to unavailable).
- [x] **PreSonus 32SX instability recurred once more (~17:53), after
  ~2h15m clean.** Same signature, same fix (power-cycle). Operator
  suspected the new board-recording feature as a cause; checked the
  kernel log across the entire window of that day's recording activity
  and found zero correlated USB errors — recording does not appear to be
  a contributing factor. The autosuspend + restart-cadence fixes from
  earlier improved the recurrence interval (hours instead of well under
  an hour) but did not fully eliminate it — see
  [[presonus_32sx_usb_instability]] for the updated status. Treat further
  recurrences at roughly this multi-hour cadence as the new baseline, not
  a sign the fixes failed.

## Current State (2026-09-04 night — per-channel recording split option; FreeShow embedded-VLC volume fix)
## Current State (2026-09-04 night — per-channel recording; FreeShow's real volume bug found)

- [x] **Recording tool (CLI + dashboard) can now write one file per channel**
  instead of only one multichannel file — `record-board.sh --split
  <channels> [name]`, dashboard has a "Separate file per channel"
  checkbox. Both use a single `arecord | ffmpeg` pipeline with `asplit`
  internally (the capture device only supports one reader, so this is
  NOT N separate arecord processes). Verified end-to-end both ways
  (CLI and through the real dashboard API).
- [x] **Root-caused why FreeShow's volume kept coming back maxed after
  being turned down.** Not the `FREESHOW_VOLUME_PCT`/33% tuning from
  2026-08-02 — that only ever applied to FreeShow's `Chromium`-identified
  PipeWire stream. FreeShow also embeds LibVLC for its own video/media
  playback, which appears in PipeWire as `application.name = "VLC media
  player (LibVLC ...)"` — indistinguishable by name from a standalone VLC
  process — and is already correctly routed to the `Mixer` sink. But
  `ensure-audio-routes.sh`'s `apply_software_levels()` unconditionally
  skipped anything VLC-named (a policy written for when VLC was the
  program-display path, long since retired in favor of ffmpeg/ffplay),
  so this stream's volume was never managed at all — it just sat at
  PipeWire's fresh-stream default (unity gain). Compounding factor:
  `ensure-audio-routes.service` is a boot-only `oneshot`, and this
  particular stream only exists while a video is actively playing in
  FreeShow, so it was structurally almost never present at boot to catch
  anyway.
  - Fix: `apply_software_levels()` now only skips a VLC-named stream when
    it's NOT already on the Mixer sink (preserves the original intent —
    leave a genuine standalone/manual VLC session alone — while catching
    FreeShow's embedded player). Re-tuned `FREESHOW_VOLUME_PCT` default
    33% → 50% per operator's ear tuning. Applied live via
    `~/bin/ensure-audio-routes.sh` (confirmed idempotent/safe to re-run
    anytime) — FreeShow's `Chromium` stream confirmed at 50% live. The
    embedded-LibVLC stream itself wasn't live at time of fix (transient —
    only exists during playback) so it couldn't be verified end-to-end in
    the same session; will self-correct the next time FreeShow plays
    video with audio — worth a spot-check next time that happens.

## Current State (2026-09-04 late evening — board recording added to dashboard — PipeWire capture root-caused broken, raw ALSA used instead)
## Current State (2026-09-04 late evening — board recording built; PipeWire capture confirmed broken for this device)

- [x] **Root-caused why "record from the board" kept reading silence: it
  was never the board.** Board's USB Sends confirmed correctly mapped 1:1
  to channels 1-32 (operator-confirmed; also confirmed by this project
  history recording successfully via Ardour in the past). Controlled test:
  operator fed known signal landing on channels 17-20 (room mics) and
  21/25/26 (test source); PipeWire-based capture (both
  `input:multichannel-input` and `pro-audio` card profiles) read **zero
  signal on all 32 channels**; raw ALSA (`arecord -D hw:3,0 -c 64`,
  bypassing PipeWire entirely) read real signal at **exactly** those
  channel numbers. The raw hardware device is fixed at 64 channels
  (`CHANNELS: 64`, not negotiable) — PipeWire's 32-channel abstraction on
  top of it is where the bug lives. See
  [[presonus_32sx_pipewire_capture_broken]].
- [x] **Built `record-board.sh`** (`audio-routing/scripts/`) — CLI tool,
  `record-board.sh <channels> [name]`. arecord does the hardware capture
  (ffmpeg's own ALSA input demuxer can't negotiate this device's
  required S32_LE format on its own — confirmed, "cannot set sample
  format ... Invalid argument"), piped to ffmpeg for channel selection
  (pan filter) + WAV encoding. Verified: correct channels, correct order,
  real signal, zero disruption to `presonus-foh-bridge.service`'s
  concurrent playback on the same device.
- [x] **Added board recording to the dashboard** — new "Board Recording"
  card: 32-channel picker, name field, start/stop, past-recordings list
  with download. Backend: `dashboard/backend/app/recording.py`, same
  raw-ALSA approach as the CLI tool, not PipeWire. One recording at a
  time (device is exclusive), clean SIGINT-based stop via process-group
  signaling, 6h safety auto-stop (`RECORDING_MAX_DURATION_SEC` in
  `dashboard.conf`) so an unattended recording can't silently fill the
  disk, path-traversal guard on the download endpoint. Verified
  end-to-end through the real HTTP API (not just unit-level): start →
  live status polling → stop → correct file → download → path-traversal
  attempt correctly 404s → FOH bridge unaffected throughout.
- [ ] **Not yet done:** channel labeling is purely numeric (1-32) in the
  UI — no semantic labels (e.g. "Room Mic 1", "Main L") since that
  mapping isn't documented anywhere yet. Worth revisiting once/if the
  operator wants to formalize it.

## Current State (2026-09-04 evening — PreSonus root-caused to the Linux PC; capture-stall watchdog; cleanup started)
## Current State (2026-09-04 evening — PreSonus root-caused to the Linux PC; capture-stall watchdog; cleanup started)

- [x] **PreSonus 32SX instability — corrected root cause, fixed, verified
  stable.** Earlier the same day a single quick MacBook test was
  misread as "fault is in the board" (see STATUS.md morning entries). A
  more extensive same-board/same-cable comparison overturned that: zero
  failures on the Mac over a sustained period, while it kept failing on
  this PC across cable/port changes and power cycles. Two Linux-PC-side
  causes found and fixed: **USB autosuspend enabled system-wide**
  (fixed via `audio-routing/udev/99-presonus-usb-power.rules`, disables
  it for this device specifically — needs manual `sudo` install, done
  live this session) and **`presonus-foh-bridge.service` retrying every
  2s** when the device struggled, hammering it with fresh connection
  attempts (bumped `RestartSec` 2s → 5s). Verified with a 6-minute
  continuous watch post-fix: zero restarts, clock-validity control
  stayed locked (`on`) the entire window. See
  [[presonus_32sx_usb_instability]] (corrected).
- [x] **Added `ffmpeg-capture-watch.service`** — `ffmpeg-capture.service`
  had `Restart=always` but nothing caught "alive but not actually
  encoding," even though this one process is the single point of
  failure for DP-4/back-TVs, both dashboard preview tiles, and the SRT
  relay simultaneously. Watches the process's own CPU ticks (not a UDP
  tee leg — every leg already has exactly one exclusive reader, and a
  port-based check risks the same kind of collision that broke Audacity
  earlier the same day). Verified against the live process (reads
  ~119% CPU as healthy) and a 2.5-minute false-trigger check (clean).
- [x] **Started on the "unnecessary services/files" pass** (item 3 of
  the operator's backlog — full A/V pipeline review, not yet a full
  session): disabled `sunday-grok.service` (confirmed no longer needed —
  opened an interactive troubleshooting terminal, unrelated to the core
  pipeline); archived three orphaned `~/bin` scripts to
  `~/bin/.deprecated-2026-09-04/` (not deleted — untracked in git, so
  that directory is the only undo path) after confirming zero live
  references: `_autostart-ardour.sh` and `_autostart-qpwgraph.sh`
  (pre-systemd autostart shims, fully superseded), and
  `configure-multiview-workspace.sh` (retired along with booth
  multiview — its only remaining referrer, `start-booth-multiview.sh`,
  is itself unreferenced by anything active). Repo-tracked multiview
  leftovers (`booth-multiview.py`, `start-booth-multiview.sh`,
  `configure-multiview-workspace.sh` in `scripts/`,
  `tests/multiview-checklist.md`) were **not** touched — flagged for the
  operator rather than removed unilaterally, since deleting tracked
  source is a bigger step than archiving untracked deploy artifacts.
- [x] **Added `audio-routing/scripts/usb-port-map.sh`** — interactive
  tool to build a permanent physical-port → USB bus/controller reference
  (not yet run against real hardware; operator opted in, not yet
  scheduled).
- [ ] **Not started:** full A/V pipeline audit beyond the above (test
  coverage gaps against failure modes actually hit this session;
  systematic check of other watcher services for the same "checks the
  wrong signal" blind spot `ffmpeg-display-guard` had); a non-Audacity
  board recording tool (deprioritized — operator unclear it's worth
  building given Audacity's crash cause is now understood, may revisit);
  livestream-vs-back-TV audio latency tuning (separate open item, not
  yet started — see `FFMPEG_TV_EXTRA_AUDIO_DELAY_SEC` in
  `start-ffmpeg-display.sh` for the existing per-leg delay mechanism,
  which only covers the back-TV leg today).

## Current State (2026-09-04 — back TVs showing desktop: DP-4 boot-race root-caused + fixed)

- [x] **Real production bug, caught live: back-of-house TVs were showing the
  Ubuntu desktop instead of program/livestream content**, and had been all
  morning. `ffplay` (the process that drives DP-4, which feeds the back TVs
  via a GoFanco HDMI-over-Cat splitter) was alive the whole time — so
  `ffmpeg-display-guard.service` never flagged anything, because by design
  it **only checks that the ffplay process exists**, not where its window
  landed (its own comment explains why: wmctrl/window introspection under
  Wayland caused false-restart loops in the past, so that check was
  deliberately left out).
- [x] **Root cause:** `vlc-display-lib.sh`'s `soundbooth_wait_for_vlc_display[_into]()`
  accepts the **first** successful `xrandr`-based geometry resolution for
  the preferred connector (DP-4) with no stability check. At boot
  (07:56:59 this session), it resolved DP-4 as `+0+0` instead of the real
  `+0+1080` — Mutter hadn't finished laying out the full 4-monitor virtual
  desktop yet — and `start-ffmpeg-display.sh` launched `ffplay -left 0 -top
  0 ... -fs`, which fullscreened onto whatever's at the origin instead of
  DP-4. Confirmed via `ps`/`pgrep -af ffplay` (`-top 0` in the live cmdline)
  and cross-checked against `xrandr --query` (`DP-4 connected
  1920x1080+0+1080`). Verified visually with a one-off Mutter ScreenCast
  grab of DP-4 showing the church's holding slide.
- [x] **Immediate fix:** `systemctl --user restart ffmpeg-display.service`
  re-resolved the geometry correctly (`-top 1080` in the new process) —
  confirmed live via a fresh ScreenCast grab of DP-4 showing real program
  content, not the desktop.
- [x] **Durable fix:** `soundbooth_wait_for_vlc_display()` and
  `soundbooth_wait_for_vlc_display_into()` in
  `audio-routing/scripts/vlc-display-lib.sh` now require the **same**
  resolved geometry on two consecutive 1s polls before trusting it — a
  same-value debounce that targets the actual race (a transient bad read at
  boot) without reintroducing the window-manager-introspection flakiness
  `ffmpeg-display-guard.sh` deliberately avoids. Deployed to `~/bin`.
- [x] **Dashboard HDMI preview tiles reworked**, per direction:
  - Removed the `DP-1` tile from `dashboard.js`'s `HDMI_OUTPUTS` — the
    frontend was listing it despite the backend (`PREVIEW_FILES` in
    `agent_tools.py`) and the capture script's own docstring both saying
    DP-1 is deliberately not captured. Frontend and backend now agree.
  - Added a 4th tile, **Livestream** — new
    `hdmi-preview-livestream.service` /
    `start-hdmi-preview-livestream.sh`, reading `ffmpeg-capture`'s
    `:5001` tee leg (`LOCAL_UDP_PREVIEW` — previously unused, already
    purpose-built so a preview consumer doesn't compete with ffplay's
    `:5000` for its exclusive unicast port). Deliberately **not** `:5003`
    (the SRT relay's own exclusive input leg) — a second reader there
    would risk the real broadcast to Subsplash. New backend key
    `PREVIEW_FILES["LIVESTREAM"] = "livestream.jpg"` (not a real xrandr
    connector; `get_output_status()` only does a file-mtime check, no
    xrandr dependency, so this works with zero backend logic changes).
  - Relabeled the `DP-4` tile "Back TVs" (was "Sanctuary TV") to match —
    it already reads a dedicated tee leg (`:5002`) that's the same
    content ffplay/back-TVs gets, just via a non-competing tap.
  - `units_manifest.json`: added `hdmi-preview-livestream.service` to the
    `preview` group (restart action) so it's visible/controllable from
    the dashboard's service list.
  - Verified end-to-end: both new/changed tiles report `available: true`
    via `/api/outputs/{DP-4,LIVESTREAM}`, `DP-1` correctly reports
    `not captured`.
- [x] **PreSonus 32SX moved to a different USB port** (operator action,
  cable swap) — now back on its own controller (`Bus 001`), separate from
  the ATEM (`Bus 003`). Confirmed via `lsusb -t`, clean re-enumeration (no
  more `error -71`), and `StudioLive Internal Clock Validity` reads `on`
  (was returning `Protocol error` before the move) — see
  [[presonus_32sx_usb_instability]]. Also explains an earlier Audacity
  crash this session: monitoring in Audacity opened a second simultaneous
  stream on the 32SX while it was still sharing a controller with the
  ATEM's continuous SDI capture — kernel logged `Not enough bandwidth for
  altsetting 1` / `usb_set_interface failed (-28)`. Should not recur now
  that the two are on separate controllers; still avoid enabling
  Audacity's software-playthrough/monitoring on this device as a matter of
  practice (redundant anyway — the room already hears the board live).
- [ ] **Backlog, not yet started:** a way to record from the board that
  doesn't rely on Audacity's flakier paths; physically rewiring which USB
  ports map to which controller/bus (so this doesn't need rediscovering
  after every cable swap); a full audit pass for unnecessary
  services/files, missing tests, and A/V pipeline failure points.

## Current State (2026-09-04 — PreSonus USB protocol errors; CMP restart loop gated on real camera stream)

- [x] **FOH silent (Spotify playing, nothing at the board) — root cause was
  a flaky USB link to the 32SX, not routing.** All software checks passed
  (`soundbooth-health.sh` foh-graph PASS, Spotify unmuted 54%, Mixer 100%,
  `parec`/`aplay` bridge alive, real signal measured on `Mixer.monitor`
  — RMS ~430/32767). Kernel log showed the 32SX failing enumeration twice
  at boot (`usb 1-1: device descriptor read/64, error -71`) before
  succeeding on a 3rd attempt, matching 11 failed
  `presonus-foh-bridge.service` restarts ("Cannot get card index for
  S32SX"). Even after it "settled," `amixer -c 3 cget numid=1` (the board's
  `StudioLive Internal Clock Validity` control) returned **"Protocol
  error"** — the board was never actually locking to the USB clock, so
  `aplay` could hand it samples with zero reported xruns while the board
  rendered nothing. Not the known ATEM-shares-a-USB-bus issue (32SX is on
  bus 1 root port 1; ATEM is on bus 3) — a genuinely marginal
  cable/port/connection to the 32SX itself.
  - **Fix: power-cycling the 32SX board resolved it** (confirmed by the
    operator). If it recurs, next steps are swapping the USB cable and/or
    trying a different port.
- [x] **camera-management.service (CMP / PTZOptics Camera Management
  Platform) was crash/restart-looping — distracting flashing on the booth
  screen — whenever the PTZ camera has no active stream.** Two compounding
  causes: (1) CMP's own GPU/zygote process dies on every forced
  stop/restart while the camera is off (`status=5/TRAP`, "GPU process
  isn't usable. Goodbye."); (2) `camera-management-watch.service`
  force-restarts the service every ~150-180s because `:9999` never binds
  with no camera to transcode — which it was treating as "stuck," but is
  actually expected with the camera off.
  - **Fix:** new `~/bin/start-camera-management.sh` wraps the real binary
    and waits for an actual RTSP frame pull to succeed before exec'ing
    it — no window ever opens, nothing crashes, while the camera has no
    stream. `camera-management.service`'s `ExecStart` now points at this
    wrapper. **Ping alone is not a valid reachability check for this
    camera** — same gotcha already documented in
    `livestream-camera-watch.sh`: its RTSP server keeps answering
    DESCRIBE/handshake requests with the video encoder off, so the check
    must pull a real frame via `ffmpeg -rtsp_transport tcp ... -frames:v
    1`. Verified live: ping succeeds against the camera right now, but the
    frame-probe correctly returns "no stream." Updated
    `camera-management-watch.sh` to use the same frame-probe instead of
    treating `:9999` unbound as automatically "stuck," so it no longer
    force-restarts CMP while the camera is legitimately off.
  - Verified: service settles at `NRestarts=0`, wrapper process alone
    (no Electron/GPU children) polling quietly, watcher stays quiet too.
  - Files: `audio-routing/scripts/start-camera-management.sh` (new),
    `audio-routing/scripts/camera-management-watch.sh`,
    `audio-routing/systemd/camera-management.service`.

## Current State (2026-09-01 — Dashboard local auto-login)

- [x] **Local dashboard viewer now skips the PIN screen**, per direction —
  the booth PC already auto-logs-in at the OS level
  (`AutomaticLoginEnable=true`/`AutomaticLogin=soundbooth` in
  `/etc/gdm3/custom.conf`, confirmed), so a second credential just for the
  local dashboard view added friction with no real security benefit; the
  PIN still gates LAN access.
- [x] **Deliberately not an IP check.** While verifying, found that at
  least one local browser context's requests to `127.0.0.1:8420` arrive at
  the server showing the machine's real LAN IP (redacted) instead of
  loopback — no proxy configured, cause not fully root-caused (traced it as
  far as: it's not the dashboard-viewer's own dedicated process tree, which
  *does* correctly show `127.0.0.1`; some other/older browser context on
  the same machine is also polling the API over the LAN-facing address for
  reasons unresolved). Built the bypass on a shared secret instead
  (`LOCAL_TOKEN` in `dashboard.conf`, same trust tier as the PIN/session
  secret) so it's unaffected by whatever that is.
- [x] **New `POST /api/login/local`** (`dashboard/backend/app/auth.py`,
  `main.py`) — fail-closed like `check_pin`, exchanges a valid
  `LOCAL_TOKEN` for a normal session. `start-booth-dashboard-view.sh`
  reads the token from `dashboard.conf` and passes it once in the launch
  URL (`?local_token=...`); `static/js/api.js`'s `bootstrapLocalToken()`
  exchanges it on page load and immediately scrubs it from the address bar
  via `history.replaceState`. Generated a real token, added it to the live
  `dashboard.conf`, deployed, restarted `soundbooth-dashboard.service`.
- [x] **Verified end-to-end**: no token/cookie → 401; wrong token → 401;
  correct token → 200 + session cookie works for subsequent calls; relaunched
  the real `start-booth-dashboard-view.sh` and confirmed via the live
  service journal it exchanged the token and loaded fully authenticated
  with no PIN prompt.

## Current State (2026-09-01 — FreeShow window fix, multiview retired, dashboard on workspace 2)

- [x] **Diagnosed and fixed FreeShow's main window spawning invisible.** Matched
  the same "dead zone / remote TV" pattern documented in memory
  (`docs/display-investigation-2026-07-12.md`): the window had landed on
  DP-4 (a remote sanctuary TV, not the booth seat) at x=980,y=1174.
  Repositioned it onto DP-1 live (`wmctrl -e` + `-a`) and, per direction,
  **added permanent force-placement to `start-freeshow.sh`** (same
  re-assert-for-~20s pattern `start-booth-browser.sh` already uses),
  matching the *exact* title `"FreeShow"` only — the Primary/Stage output
  windows must stay on DP-2/DP-3, never get swept onto DP-1. Deployed to
  `~/bin/start-freeshow.sh`; did not restart the already-running FreeShow
  instance (already manually fixed, didn't want to disrupt a live app).
- [x] **Retired booth multiview** ("the DP viewer"), per direction — its
  role (glanceable preview of the outputs) is now the web dashboard's HDMI
  preview tiles. Stopped the running process, removed its autostart +
  `~/.local/share/applications` entries (live and repo source), removed
  `soundbooth-health.sh`'s `check_multiview` (~110 lines) and every other
  multiview reference in that script (header comment, hints, autostart
  file list), updated `install-booth-autostart.sh`'s manifest. Did **not**
  delete `booth-multiview.py`/`start-booth-multiview.sh` themselves —
  kept in the repo, just no longer autostarted or health-checked, in case
  ever wanted again.
- [x] **Web dashboard now opens in Vivaldi on GNOME workspace 2**, per
  direction — replacing multiview's old spot exactly. New
  `start-booth-dashboard-view.sh` (Vivaldi `--app=http://127.0.0.1:8420/`,
  own profile `~/.config/vivaldi-dashboard`, `--class=SoundboothDashboard`),
  new `soundbooth-dashboard.desktop` (autostart + app entry), new
  `configure-dashboard-workspace.sh` (replaces
  `configure-multiview-workspace.sh`, deleted). Workspace-2 placement reuses
  the same Wayland-native Shell extension multiview used
  (`soundbooth-multiview-workspace@soundbooth`), repurposed in place to
  title-match "Soundbooth Control" (Vivaldi `--app=` mode titles the window
  after the page `<title>`) instead of "Soundbooth Multiview," plus Auto
  Move Windows as a backup path (`soundbooth-dashboard.desktop:2`).
  **Found while verifying:** `gnome-extensions disable/enable` — and even
  the proper `org.gnome.Shell.Extensions` D-Bus `EnableExtension`/
  `DisableExtension` calls — report success but do **not** reliably reload
  already-loaded extension JS in this GNOME 46 session (`ReloadExtension`
  is advertised in the D-Bus introspection but not actually implemented;
  confirmed via `GetExtensionErrors` returning empty and `gnome-extensions
  show` still displaying the old name/description after reload attempts).
  The Auto Move Windows backup path **is** gsettings-data-driven (no code
  to reload) and appears to be what's actually placing the window on this
  already-running session (workspace 2 became and stayed the active
  workspace across two independent test launches); the Shell extension's
  updated code will take over cleanly on the next login/reboot. Documented
  in SYSTEM-STATE.md.
- [x] **Found and fixed a real live bug while re-running health checks
  after all this:** ffplay's audio had drifted onto Mixer/FOH instead of
  the HDMI TV (`wpctl status` showed `ffplay → Mixer:playback_FL/FR`,
  should be `→ HDMI 1`). Fixed with the documented remedy,
  `systemctl --user restart ffmpeg-display.service`; confirmed re-routed to
  HDMI 1 afterward. Root cause not confirmed — first noticed right after
  this session's earlier service restarts, but multiview/dashboard changes
  don't touch audio routing, so plausibly unrelated/pre-existing; worth
  watching for recurrence.
- [x] **`soundbooth-health.sh` clean**: 47 pass / 0 warn / 1 fail (ATEM
  unreachable — expected outside service hours) after all of the above.
  Deployed the updated script to `~/bin/soundbooth-health.sh`.

## Current State (2026-09-01 — Control dashboard: deployed as real systemd services)

- [x] **Installed and enabled all three dashboard services for real**
  (`systemctl --user enable --now`, all `graphical-session.target` — not
  `soundbooth.target`, deliberately, so the dashboard's own lifecycle stays
  independent of the audio/video chain):
  - `hdmi-preview.service` (DP-2/DP-3 capture)
  - `hdmi-preview-dp4.service` (DP-4 capture)
  - `soundbooth-dashboard.service` (backend + frontend, bound `0.0.0.0:8420`
    — the soundbooth LAN subnet, per the earlier access-model decision)
  Scripts copied to `~/bin/`, units copied to `~/.config/systemd/user/`.
- [x] **Real config created** at `~/.config/soundbooth/dashboard.conf`
  (mode 600) with a freshly generated PIN and session secret — not a
  placeholder. **PIN is not written here or in any repo file** — operator
  has it from the session that generated it; change it any time by editing
  that conf file and restarting `soundbooth-dashboard.service`.
- [x] **Verified against the live, persistent services** (not ad-hoc test
  processes this time): dashboard reachable on the LAN, real PIN login
  works, health check live (58 pass/0 warn/1 fail at verification time —
  ATEM unreachable, expected outside service hours), DP-3/DP-4 previews
  showing fresh real frames, DP-1 correctly "not captured", DP-2 correctly
  reported stale (that output's screen genuinely hasn't changed since
  capture started — not a bug).
- [ ] Still not done: Claude Agent SDK wiring behind `/ws/agent` (the last
  major stubbed piece — see `dashboard/docs/agent-tools.md`).

## Current State (2026-09-01 — Control dashboard: HDMI preview capture + A/V calibration)

- [x] **Built real HDMI live preview capture** for the dashboard's output
  tiles: `audio-routing/scripts/hdmi-preview-capture.py` (DP-2/DP-3, via
  independent `org.gnome.Mutter.ScreenCast` `RecordMonitor` sessions — same
  technique as `booth-multiview.py`, confirmed to run **alongside** it
  without conflict) and `start-hdmi-preview-dp4.sh` (DP-4, via the
  `ffmpeg-capture` UDP `:5002` free-probe tee). **DP-1 intentionally not
  captured** (per direction — lowest value remotely, no existing capture
  path). Neither installed as a service yet; both proven against the real
  live system (real JPEGs captured from the actual dark/idle sanctuary —
  DP-4 showed the real program feed, DP-2/DP-3 showed the real FreeShow
  outputs).
- [x] **Real bug found and fixed while building it:** the obvious design
  (GStreamer's `videorate` to cap output at a fixed low fps) silently stalls
  the pipeline in `PAUSED` forever against a mostly-static screen — never
  reaches `PLAYING`, never writes a frame, no error. `videorate` needs a
  couple of real timestamped buffers before it emits anything, and
  `RecordMonitor`'s `is-recording: true` does not force a fixed frame rate
  regardless of content the way it reads. Verified by isolating the cause
  (briefly stopped `booth-multiview.py` to rule out session contention —
  restored immediately after, confirmed healthy) before finding the real
  culprit. Fixed with a plain wall-clock pad probe throttle instead — no
  preroll requirement, first real frame still writes immediately.
- [x] **Rolled `av-sync-calibrate.py` into the dashboard**, per direction:
  `:5002` is a shared, exclusive (one-reader) UDP port that both the DP-4
  preview capture and the calibration tool's manual `capture-udp` mode
  want. `POST /api/calibrate` (`dashboard/backend/app/calibrate.py`) now
  owns both consumers — stops `hdmi-preview-dp4.service`, runs the
  calibration script, restarts the preview capture after, regardless of
  outcome. Confirmed against the real system: a real calibration run
  (against the actual `:5002` tee) correctly triggered the script's own
  built-in port-stealing safety net (since the preview service isn't
  installed yet), completed, and returned a real parsed result (`verdict:
  no_markers` — expected, no calibration pattern on program right now).
  Deliberately **read-only**: reports the measured offset + suggested
  delay, never writes it to the live config or restarts the program
  encode — applying a fix stays a manual step.
- [x] **Frontend wired to all of the above:** the 4 HDMI tiles poll real
  captured JPEGs every ~2.5s (DP-1 stays an honest "not captured"
  placeholder); a new "Run A/V Sync Check" button on the dashboard calls
  `/api/calibrate` and renders the real verdict/offset/suggested delay.
- [ ] **Not yet done:** installing/enabling `hdmi-preview.service` and
  `hdmi-preview-dp4.service` as real systemd `--user` units (written, not
  deployed); the dashboard backend itself is still not installed as a
  service either (from the previous session).

## Current State (2026-09-01 — Control dashboard: frontend wired to backend)

- [x] **Converted the static design mockup into a real, working frontend**
  at `dashboard/backend/static/` (plain HTML/CSS/JS, no build step — served
  directly by the FastAPI backend) and wired every page to the real API
  from the earlier scaffolding session: PIN login, live health banner +
  troubleshooting list, grouped services with real restart/start/stop
  controls, a service detail page, and a service-log viewer.
- [x] **Kept the placeholders honest instead of faking data:** the HDMI
  preview tiles show real DP-1..4 labels but say "preview not available
  yet" (the capture subsystem isn't built); the AI agent chat panel
  connects over `/ws/agent`, shows the backend's real "not wired up yet"
  message, and leaves the input disabled — no scripted fake conversation.
  The service detail page only shows fields the API actually returns
  (active/sub state, result), not fabricated uptime/CPU numbers.
- [x] **Confirm-token flow has a real UI now:** starting/stopping the
  livestream relay pops an actual confirm dialog with the manifest's
  warning text before the second, confirmed request fires.
- [x] **Smoke-tested end-to-end** (test PIN, cleaned up after): all static
  pages 200, `/api/session` correctly reflects login state, `/api/services`
  returns real status for all 13 units, `/api/outputs/DP-1` returns the
  honest stub, and a real WebSocket client received the `/ws/agent` stub
  message over an authenticated session cookie. Also verified: every
  `getElementById` in the JS has a matching id in its HTML (caught nothing,
  but worth having as a check), all JS files pass `node --check`, unknown
  API and static paths both 404 correctly. Fixed one real bug found during
  this pass — a health-issue "Quick Fix" button could fire against the
  wrong check once any earlier check lacked a mapped fix (index misalignment
  between the rendered buttons and the full issues list).
- [ ] **Not yet built:** the actual Claude Agent SDK wiring behind
  `/ws/agent`, HDMI live-preview capture, and installing/enabling
  `dashboard/systemd/soundbooth-dashboard.service` for real.

## Current State (2026-09-01 — Control dashboard: design + backend scaffolding)

- [x] **Designed a web control dashboard** for the booth PC: system health at
  a glance, grouped service start/stop/restart controls, a 4-way HDMI output
  preview grid (DP-1..4), an AI agent chat panel, and troubleshooting/logs —
  aimed at non-technical Sunday volunteer operators. Two-screen static
  mockup (Dashboard + Service Detail) built as a Claude Design canvas.
- [x] **Access model decided:** reachable from the booth PC *and* the
  soundbooth LAN subnet (confirmed password-protected, separate from guest
  Wi-Fi) — gated by a PIN. Controls (start/stop/restart) are in scope from
  the first real build, not a later phase.
- [x] **AI agent decision:** using **Claude**, not Grok, as the dashboard's
  agent going forward. Because the panel is LAN-reachable (not just
  physically-at-the-booth like today's terminal `sunday-grok.service`), the
  web-facing agent gets a **fixed, code-enforced toolset** — not the shell
  access the terminal session has — mirroring exactly what the dashboard's
  own buttons can do. One shared session (no per-device agent instances).
  Full tool list + reasoning: `dashboard/docs/agent-tools.md`.
- [x] **Backend scaffolded** at `dashboard/backend/` (FastAPI): PIN-gated
  session auth, `GET /api/health` (wraps `soundbooth-health.sh --json` —
  already supported that flag, no script changes needed), `GET
  /api/services` (live status of every unit in
  `dashboard/backend/app/units_manifest.json` — the single allowlist shared
  by the REST API and the future agent tools), restart/start/stop routes,
  log tail, and a **confirm-token gate** for anything the manifest marks
  destructive (currently just `ffmpeg-srt-relay.service` start/stop —
  stopping it ends the live Subsplash broadcast immediately). `/ws/agent` is
  a stub; the actual Claude Agent SDK wiring is not done yet.
- [x] **Smoke-tested locally** (booth PC, test PIN, cleaned up after):
  unauthenticated/wrong-PIN requests correctly 401; `/api/health` returned
  real live output (**58 pass / 0 warn / 1 fail** at test time — ATEM not
  reachable at its LAN IP (redacted), expected outside service hours); `/api/services`
  returned real `systemctl --user` status for all 13 units; a restart request
  for a unit not on the manifest was rejected before ever calling
  `systemctl`; a stop request for the livestream relay correctly staged a
  confirmation token instead of executing. No real restart/start/stop was
  invoked against any production unit during testing.
- [x] Installed `python3.12-venv` / `python3-pip` system packages (were
  missing entirely) so the backend's venv could be created.
- [ ] **Not yet built:** frontend wired to the API (mockup is static only),
  HDMI live-preview capture (plan: reuse `booth-multiview.py`'s GNOME
  ScreenCast / ffmpeg UDP-tee pipeline rather than new capture code), the
  Claude Agent SDK integration behind `/ws/agent`, and the systemd unit
  (`dashboard/systemd/soundbooth-dashboard.service`) is written but not
  installed/enabled.
- Added a `dashboard/` row to `AGENTS.md`'s "Where work goes" table.

## Current State (2026-08-30 — Sunday service boot)

- [x] `~/bin/soundbooth-health.sh` at 08:16 CDT: **59 pass / 1 warn / 0 fail**.
- [x] Core path up: Presonus + ATEM USB, `/dev/video0`, DP-1..4, ffmpeg-capture (~88% CPU), ffplay on DP-4, FOH ALSA bridge, Mixer default, livestream relay **active**, multiview on workspace 2, session apps (Spotify / FreeShow / Vivaldi).
- [x] **1 WARN (non-blocking):** CMP `camera-management.service` active but RTSP-MPEG websocket `:9999` not listening yet (~1 min after start). Watcher grace is 150s (`camera-management-watch.service`). PTZ IP preview only — program is still SDI → ATEM. Manual if still blank after ~3 min: `systemctl --user restart camera-management`.
- Stay ready this session: audio routing, FFmpeg SRT/ffplay DP-4, ATEM, FreeShow, displays.

## Current State (2026-08-23 — livestream auto-ends when the camera is powered off)

- [x] **Follow-up to the split above:** operators power the camera off well
  before the booth PC/ATEM at end of service, so `/dev/video0` never
  disappears and can't signal "camera off". Confirmed the PTZOptics camera
  at its LAN IP (redacted) is the *same physical unit* feeding the ATEM's SDI
  program input, so its network reachability is a safe proxy for "camera
  lost power" — no false-positive risk from just showing a dark scene.
- [x] **Built `livestream-camera-watch.service`** (`livestream-camera-watch.sh`):
  pings the camera every 15s; after 60s of sustained unreachability, calls
  `stop-live-stream.sh` automatically (once per outage). Never restarts the
  stream when the camera comes back — resuming stays a deliberate
  `~/bin/start-live-stream.sh`. Added to `soundbooth-health.sh`
  `EXPECTED_SERVICES` (always-on watcher, independent of whether the stream
  itself is live).
- [x] **Verified end-to-end** with a simulated unreachable IP and short
  grace period: relay stopped cleanly after the grace period, capture + TV
  unaffected, no repeat/spam stop calls while camera stayed down.
- [ ] Still deferred: ATEM Mini button → `stop-live-stream.sh`.

## Current State (2026-08-23 — livestream can now be ended independently)

- [x] **Problem:** Subsplash keeps a live event open for up to 8 hours unless
  the stream is explicitly ended from our side. There was no quick, safe way
  to do that — `ffmpeg-srt.service` was one process that both fed Subsplash
  (SRT) AND fed the sanctuary TV (local UDP), so stopping it to end the
  stream also blacked out the TV.
- [x] **Split `ffmpeg-srt.service` into two independent services** (old
  service/script removed, not just renamed):
  - `ffmpeg-capture.service` (`start-ffmpeg-capture.sh`) — owns ATEM
    `/dev/video0`, always-on, encodes once, tees to 4 local UDP ports:
    `:5000` DP-4 display, `:5001` multiview, `:5002` av-sync-calibrate probe,
    `:5003` **new** — dedicated feed for the livestream relay.
  - `ffmpeg-srt-relay.service` (`start-ffmpeg-srt-relay.sh`) — the *only*
    process that talks to Subsplash. Reads `:5003`, stream-copies (no
    re-encode, ~2.6% CPU) to SRT. Stopping it ends the live event on
    Subsplash's side immediately without touching capture or the TV.
  - Each local UDP port is unicast (exclusive, one reader) — confirmed the
    live conf actually uses unicast `127.0.0.1`, not the multicast address
    the old script defaulted to, so the relay needed its own port rather
    than sharing `:5000` with ffplay.
- [x] **New operator commands:** `~/bin/stop-live-stream.sh` (end the stream
  now) and `~/bin/start-live-stream.sh` (resume it) — just start/stop
  `ffmpeg-srt-relay.service`. Capture + DP-4 TV are unaffected either way.
- [x] **`ffmpeg-srt-relay.service` added to `soundbooth-health.sh`'s
  `OPTIONAL_SERVICES`** (like Ardour) — silent when stopped between services,
  PASS when live. Its absence is not a health failure.
- [x] **Found + fixed while testing:** ffmpeg's SIGTERM handler exits 255
  even on a clean stop, which made `systemctl stop` show as "failed" instead
  of a clean stop on both `ffmpeg-capture.service` and
  `ffmpeg-srt-relay.service` — added `SuccessExitStatus=255` to both units so
  an intentional stop reads as a clean "inactive", not an alarming "failed".
- [x] **Cutover done live** (with explicit confirmation the Sunday service
  had ended, stream had been running since 08:16 CDT): stopped old
  `ffmpeg-srt.service`, brought up the split services, ran
  `soundbooth-health.sh` (59 pass / 0 warn / 0 fail with stream live, 58/0/0
  with it intentionally stopped), verified TV + capture stayed up through a
  stop/start/stop cycle of the relay. Stream left **stopped** at the end of
  this session (service was over).
- [ ] **Not yet built:** tying `stop-live-stream.sh` to a physical ATEM Mini
  button press. Deferred by request — command-line control first, hardware
  trigger as a follow-up (candidate approach: poll the ATEM's own unused
  Stream/Record button state over its control protocol, since this booth
  streams via ffmpeg/SRT rather than the ATEM's native encoder).
- Renamed throughout (scripts, systemd units, health check, WirePlumber
  comments, av-sync-calibrate, Sunday Grok session check): `ffmpeg-srt` →
  `ffmpeg-capture` for the capture/local-only process. `ffmpeg-srt-watch.service`
  keeps its name but now watches `ffmpeg-srt-relay.service` instead.

## Current State (2026-08-16 — Sunday service)

- [x] Health: **55 pass / 0 warn / 0 fail**. Encode, DP-4 ffplay, FOH bridge, multiview, session apps up.
- [x] **CMP detected PT12X at its LAN IP (redacted) but showed no video.** Phone PTZ app OK.
  - Snapshot path is empty (`/snapshot.jpg` Content-Length 0). Switching to RTSP-MPEG removed the error GIF but stayed blank.
  - Real RTSP-MPEG fault: packed AppImage `import("get-port")` → `ENOTDIR` on `app.asar/node_modules/get-port`. No ffmpeg, no `:9999`.
  - Fix: extracted AppImage + unpacked `app.asar` to `~/AppImage/Camera-Management-Platform-1.9.7.extracted/`; unit runs that binary; loosened ffmpeg flags (`-timeout 3` / 250M analyze were also fatal). Verified: ffmpeg 1080p→mpeg1, WS `:9999`, renderer connected.
  - Unit source: `audio-routing/systemd/camera-management.service`. WantedBy=`graphical-session.target` (was a pasted install snippet on `default.target`).

## Current State (2026-08-02 — av-sync-calibrate tool validated)

## Current State (2026-08-02 — av-sync-calibrate tool validated)

- [x] **Confirmed the A/V sync calibrator actually works, not just that it
  runs.** Synthetic mode: measured a known injected 250ms delay to within
  15ms, zero variance across all pairs — detector + production filter logic
  confirmed sound. `capture-udp`: confirmed working end-to-end against the
  real live encode (captured `:5002`, correctly reported `no_markers` with
  no cal pattern on program).
- [x] **Fixed 2 UX bugs in `audio-routing/scripts/av-sync-calibrate.py`**
  (deployed to `~/bin/av-sync-calibrate.py`):
  1. `capture-udp`/`capture-atem` printed hundreds of raw
     `non-existing PPS`/`decode_slice_header error` lines to the console —
     looked like a fault but is normal mid-GOP-join noise already discarded
     by `+discardcorrupt` (captured files decode with zero errors). Now
     collapsed into one summary line.
  2. Synthetic mode printed a misleading "suggested delay: 0.0s" — an
     artifact of testing against an intentionally injected delay, not a real
     recommendation. Now prints `n/a in this mode` with an explanation.
- [ ] **Documented, unverified caveat**: live-mode offset measurement uses
  `frame_index / fps` for video timing, not real PTS. This ATEM has been
  observed to drift frame rate mid-session (30→24fps, seen in ffmpeg-srt
  journal same day) — could skew a live capture-udp/capture-atem measurement
  without warning. Not reproduced; flagged in code + skill doc for future
  live calibration sessions to watch for (inconsistent offsets across pairs
  = suspect this).
- See `.grok/skills/av-sync-calibrate/SKILL.md` for full detail.

## Current State (2026-08-02 post-reboot — audio confirmed + gain re-tuned)

- [x] **Audio confirmed working at the board after reboot.** Both the WirePlumber
  volume fix and the ALSA-bridge stability held across the reboot.
- [x] **Board preamp/gain trim confirmed to do nothing for this channel** — expected,
  since USB return channels are digital and bypass the analog preamp stage. Not
  a bug. **The board's channel fader is the correct control** and works fine.
- [x] **Gain staging re-tuned by ear (operator, via pavucontrol) now that the FOH
  path passes clean unity gain:** old `ensure-audio-routes.sh` defaults
  (`FREESHOW_VOLUME_PCT=150`, `SOFTWARE_VOLUME_PCT=50`) were tuned to compensate
  for the broken/attenuated pre-fix signal and now clip hard. New defaults:
  **both 33%**. FreeShow's own in-app volume stays at 1.0 (unchanged);
  Spotify's pavucontrol slider matches its PipeWire volume directly. Deployed
  to `~/bin/ensure-audio-routes.sh` and applied live. Docs updated:
  `SYSTEM-STATE.md` audio policy section, `portal/content/quick-reference.md`.
- [ ] **Still open: native PW playback path ALSA XRUN** (see evening entry below)
  — not blocking since the bridge is stable and confirmed working; pick up
  separately when convenient, not urgent.
- [x] **`ffmpeg-srt.service` fixed (2 unrelated bugs, both found via health check
  after reboot):**
  1. **systemd ordering cycle** — `ffmpeg-srt-watch.service` had a redundant
     `WantedBy=graphical-session.target` (already correctly pulled in via
     `soundbooth.target`/`PartOf=`). That gave it an implicit
     `Before=graphical-session.target`, which combined with its own
     `After=ffmpeg-srt.service` and `ffmpeg-srt.service`'s own
     `After=graphical-session.target` formed a 3-way cycle
     (`ffmpeg-srt.service` → `graphical-session.target` →
     `ffmpeg-srt-watch.service` → `ffmpeg-srt.service`). systemd silently
     deleted `ffmpeg-srt.service`'s start job every boot to break it — it
     never started. Fixed by removing the redundant `WantedBy=` line
     (`audio-routing/systemd/ffmpeg-srt-watch.service`) + removing the stale
     `graphical-session.target.wants/` symlink + `daemon-reload`.
  2. **PipeWire claimed the ATEM's own audio capture device**
     (`/dev/snd/pcmC1D0c`), so ffmpeg's direct ALSA open
     (`plughw:Extreme,0`) failed with "Device or resource busy" every
     restart. Architecture requires ffmpeg to have this device exclusively
     (Pulse capture is unreliable with FFmpeg for it) — nothing legitimately
     needs it inside PipeWire, unlike the PreSonus card. Fixed with a new
     rule `audio-routing/wireplumber/52-atem-audio-ignore.lua`
     (`device.disabled=true` matched on
     `alsa_card.usb-Blackmagic_Design_ATEM_Mini_Extreme*`), installed to
     `~/.config/wireplumber/main.lua.d/`.
  - Note: initially suspected USB bandwidth contention with the PreSonus
    bridge (both devices share USB Bus 003, confirmed via `lsusb -t`) because
    stopping the bridge coincided with video capture starting to succeed —
    but after fixing bug #2, bridge + ffmpeg-srt run fine simultaneously, so
    that was most likely a timing coincidence during retries, not a real
    bandwidth ceiling. Worth keeping in mind if ENOSPC-style errors resurface
    under heavier simultaneous load, but not treated as confirmed today.
  - Verified: `ffmpeg-srt.service` active and encoding (audio+video streams
    opened, CPU ~110%), `presonus-foh-bridge.service` active concurrently,
    health 0 fail.

## Current State (2026-08-02 evening — FOH root-cause session)

**Read this before touching FOH audio again.** Corrects the "PreSonus full PW
restored... bridge stopped/disabled" line further down — that never actually
held; live system was on the bridge again by this afternoon.

- [x] **Root-caused and FIXED: WirePlumber volume-restore bug.**
  `~/.local/state/wireplumber/restore-stream` had stale **32-element**
  `channelVolumes`/`channelMap` entries for the PreSonus playback nodes
  (`...multichannel-output`, `...pro-output-0`), while the live node is
  **64-channel**. WirePlumber's stock `restore-stream.lua` replays whatever
  length array it last saved onto the node with **zero validation** — that
  mismatch is what caused "volume stuck at 0%/-inf" on the native PW path.
  Likely source of the truncation: `ensure-audio-routes.sh`'s
  `presonus_force_unity_volume()` used to call `pactl set-sink-mute`/
  `set-sink-volume` (libpulse, hard-capped at 32 channels) right before its
  own correct 64-element `pw-cli` write — **removed those pactl calls**, kept
  only the `pw-cli set-param` path. Confirmed fix: after clearing the stale
  restore-stream lines + restarting wireplumber, AUX0/AUX1 read **100%/0.00dB**
  on both `output:multichannel-output` and canonical `pro-audio` profiles.
- [ ] **Found but NOT fixed: native PW playback path still produces no audible
  signal at the board**, despite volume now correct and Mixer→AUX0/1 linked.
  ALSA-level check (`/proc/asound/cardN/pcm0p/sub0/status`) showed the
  playback PCM enters **XRUN immediately on open and never recovers**
  (`hw_ptr` frozen ~1 period in) — a second, separate, deeper bug from the
  volume issue. Native path is NOT ready to be made canonical yet.
- [x] **Swept all 64 USB playback channels** (0–63, one test tone at a time,
  via `aplay -D presonus_foh_raw -t raw -f S32_LE -r 48000 -c 64`) with the
  ALSA bridge stopped so the raw device was free. Confirmed via
  `/proc/asound/card3/pcm0p/sub0/status` that the computer genuinely
  transmits PCM data over USB with no XRUN (`state: RUNNING`, `hw_ptr`
  advancing) when using the bridge's normal 2ch path — but **the operator
  saw zero meter/channel activity on the board across all 64 channels**.
  Checked `StudioLive Internal Clock Validity` ALSA control — reports `on`
  (clock is locked, not the cause).
- [ ] **This points to a board-side issue, not a computer software bug**:
  either the console needs "USB Return"/USB input explicitly selected or
  patched into a monitored bus (check the 32SX's own routing screen /
  UC Surface), or something else on the hardware side. Software-side data
  path (Spotify/tone → Mixer → parec → aplay → USB channels 0/1) is fully
  verified healthy — this is no longer a PipeWire/ALSA config problem to
  chase further from the computer alone.
- [x] **Bridge crash-loop found + fixed mid-session:** restarting WirePlumber
  during testing left `presonus-foh-bridge.service` crash-looping every ~30s
  (`parec: Stream error: Timeout`) regardless of whether audio was playing.
  Fixed by `systemctl --user restart pipewire pipewire-pulse wireplumber`
  (full stack, not just wireplumber) + re-running `ensure-audio-routes.sh`.
  Bridge ran stable 2.5+ min afterward with `NRestarts=0`.
- [x] Operator power-cycled the physical board; computer rebooted right after
  (this session) for a fully clean state on both sides before continuing.
- **Next when resuming:** run `~/bin/soundbooth-health.sh` first (expect
  **foh-graph PASS** via bridge, bridge stable). Then check the board's own
  routing for USB Return 1/2 (or whichever bus/channel strip is meant to
  monitor it) — this is the open thread. Do NOT switch the PreSonus card
  profile to `pro-audio`/`output:multichannel-output` for production use
  until the ALSA XRUN (native path) is separately root-caused — bridge stays
  default. Plan file (if still present):
  `~/.claude/plans/pure-crafting-beacon.md`.

## Current State (2026-08-02 later)
- [x] **PreSonus full PW restored (2026-08-02 afternoon):** removed `device.disabled`; soft-mixer only. pro-audio 64ch in/out back for Ardour/qpwgraph. ALSA FOH bridge stopped/disabled (was exclusive). Mixer→AUX0/1 linked. Playback volume-at-0 FOH bug still under investigation.
- [x] **Livestream mid-stream drop:** SRT tee slave failed I/O ~35 min into session; local UDP OK; no reconnect with `onfail=ignore`
- [x] **`ffmpeg-srt-watch.service`:** journal watch → restart encode+display on `Slave muxer #N failed` (backup)
- [x] **SRT `onfail=abort`** (default): mid-stream SRT death exits ffmpeg → systemd `Restart=always` + `ExecStartPost` restarts `ffmpeg-display`. Override: `FFMPEG_SRT_ONFAIL=ignore` in conf

## Current State (2026-08-02)
- [x] **FreeShow → FOH silent root cause:** FreeShow was already on **PipeWire** (`pipewire-pulse`, app name Chromium) → Mixer @150%. Not ALSA.
- [x] **Real fault:** StudioLive USB is **64ch S32_LE only**. PipeWire sink channel volumes stick at **0%/-inf** → Mixer→board graph links carry silence. Health foh-graph could still PASS on links alone.
- [x] **Fix:** `presonus-foh-bridge.service` — `parec Mixer.monitor | aplay -D presonus_foh` (ALSA plug maps stereo→ch0/1). Enabled in `soundbooth.target`.
- [x] WP `51-presonus-soft-mixer.lua` disables stock PreSonus ACP nodes; `~/.asoundrc` pcm.presonus_foh
- [x] Health **foh-graph** checks bridge; ensure-audio-routes notes bridge


# Soundbooth Project — Cross-Session Status

Updated: 2026-07-30 (FFmpeg lip-sync delay restored to 0.25)

## Current State (2026-07-30)
- [x] **Livestream A/V sync A/B:** delay **0** → operator audio **leads ~0.25s**; restored **0.25** (raw path early audio). Persisted:
  - live `~/.config/soundbooth/ffmpeg-srt.conf` → `FFMPEG_AUDIO_DELAY_SEC=0.25`
  - script default + example + SYSTEM-STATE; stack restarted
  - Note: earlier “lag at 0.25” may have been conf confusion or different reference; current A/B favors **0.25** for lead-at-zero
- [x] **Prior (2026-07-26):** same **0.25s** baseline; synthetic @0.25 measured **265 ms** (OK). Fine-tune with `/av-sync-calibrate` if needed.
- [x] **A/V sync automator** (`av-sync-calibrate.py` → `~/bin/av-sync-calibrate`):
  - synthetic + live capture-udp on tee **:5002**; write-cal / --apply-restart for ATEM-path recalibration
  - **Grok skill** (manual only): `.grok/skills/av-sync-calibrate/` → `/av-sync-calibrate`; **never auto-run**

## Priority Order
1. Audio routing (default all sources → Presonus; program audio → HDMI TV via FFmpeg/ffplay)
2. Replicability + soundbooth-project bootstrap + setup system foundation
3. Portal / wiki (local only) + docs

## Later / backlog

### Multiview: true ffplay / DP-4 ScreenCast (optional R&D)
- [ ] **Not for live service default.** Tiles 3+4 currently tee **encode** (`:5001`); tile 3 is *not* true DP-4 pixels.
- [ ] Revisit **ScreenCast of real ffplay output** so operators can see “what’s actually on sanctuary TV” (wrong window, black player, browser on DP-4).
- [ ] Prior attempts: `RecordMonitor DP-4` ~**0–2 fps** / freeze until workspace switch; FreeShow monitors OK ~20 fps with `is-recording=true`.
- [ ] Try next (off-service):
  1. `RecordWindow` of window title **Soundbooth Program** / ffplay (may work better than FreeShow Electron case)
  2. Flag `MULTIVIEW_PROGRAM_MODE=encode|screencast` (default **encode**)
  3. Rate log + **auto-fallback to encode** if program ScreenCast &lt; ~2 fps for N seconds
  4. Keep tile 4 as encode/SRT always; only tile 3 optional true DP-4
- [ ] Accept only if stable ≥ ~5–8 fps without workspace thrashing; otherwise leave encode tee.
- Context: Sunday 2026-07-19 session; SYSTEM-STATE multiview section.

## Current State (2026-07-19)

### Session GUI autostart (2026-07-19)
- [x] XDG autostart desktops: Spotify, FreeShow (`start-freeshow.sh`), Vivaldi browser, **multiview**
- [x] Source under `audio-routing/autostart/`; install via `~/bin/install-booth-autostart.sh`
- [x] Live: `~/.config/autostart/soundbooth-*.desktop` (delays 8–18s for PipeWire/displays/ffmpeg)
- [x] Health: `soundbooth-health.sh` auto-discovers Mutter Xwayland cookie (no false display FAIL)
- [x] Multiview not running → health **FAIL** (was false PASS “optional”); root cause: never in autostart

### Booth multiview (2026-07-19)
- [x] x11grab black under Wayland; RecordWindow grabbed **wrong surface** (Grok terminal)
- [x] Fixed: **one Mutter ScreenCast session per monitor** (RecordMonitor DP-2/3/4) + encode :5001  
  Multi-stream single session left DP-2/DP-3 black
- [x] Live verify: Primary/Stage tiles show FreeShow slides; Program/encode non-black
- [x] Health: `check_multiview` (connectors, :5001, process/window when running)
- [x] Multiview → **workspace 2**: Wayland needs Mutter API; patched Auto Move Windows (title/GStreamer match)
- [x] Browser: `start-booth-browser.sh` forces Vivaldi onto **DP-1** (not program DP-4)
- [ ] After GNOME extension updates: re-run `~/bin/configure-multiview-workspace.sh` if multiview sticks to ws1
- [x] Encode tile black: feeder used `-fflags nobuffer` mid-stream → no H.264 SPS/PPS lock; fixed with probesize/analyzeduration + restart loop
- [x] **Encode tile still black (Sunday 2026-07-19):** feeder decoded fine (~8 fps, non-zero luma) but appsrc used **synthetic pts=0…n** while ScreenCast pads use live clock → compositor dropped sink_3 as late. Fix: stamp buffers with pipeline running time; `sink_3::max-lateness=-1`; stderr to file (not PIPE); UDP `timeout=0`. Installed `~/bin/booth-multiview.py`; multiview restarted (SRT untouched). Verified `frames=480 push=OK sample_avg≈98`.
- [x] **Program tile frozen until workspace switch (Sunday 2026-07-19):** encode tile updated on camera move; DP-4 ScreenCast stayed stale. Measured FreeShow ScreenCast ~20 fps but **program ~0–2 fps** (Mutter damage path + ffplay/Xwayland). Fix: stop RecordMonitor of DP-4; **tee encode into tiles 3+4**; FreeShow only ScreenCast with `is-recording=true` + `target-object=serial` + always-copy + PTS probes. Labels: “3 Program (encode live)” / “4 FFmpeg encode / SRT”.
- [ ] **Later:** optional true DP-4/ffplay ScreenCast (see **Later / backlog** above) — encode tee remains default
- [x] Health expanded: multiview feeder flags, workspace patch, session autostart, browser DP-1
- [x] Tests: `tests/manual-test.md` rewritten; `tests/smoke-health.sh`; `tests/multiview-checklist.md`

### Cleanup / optimization (2026-07-19 afternoon)
- [x] **Health:** `foh-graph` FAIL if Mixer→Presonus AUX0/1 missing; no VLC services PASS; Ardour inactive no longer WARNs
- [x] **Boot:** `ensure-audio-routes.service` oneshot after qpwgraph (WantedBy `soundbooth.target`)
- [x] **VLC services removed** completely (`vlc.service`, `vlc-display-guard` units + live files); optional manual `start-vlc.sh` remains for future media-player use only
- [x] **Ardour off by default** (not WantedBy default; start manually when recording)
- [x] Patchbay slimmed (no VLC edges); project copy under `audio-routing/patchbay/`
- [x] `virtual-audio.service` fixed (was setting removed **System** sink → fail); now Mixer
- [x] Portal/REBUILD/SYSTEM-STATE/AGENTS updated; Subsplash verify URL in health hints
- Health after cleanup: **37 pass / 0 warn / 0 fail**

### Sunday service boot (2026-07-19)
- [x] **Root cause:** `soundbooth.target` still `Wants=vlc.service` → VLC owned `/dev/video0` → `ffmpeg-srt` crash-looped
- [x] Stopped VLC; started `ffmpeg-srt` + `ffmpeg-display` + guard
- [x] Fixed live unit: `~/.config/systemd/user/soundbooth.target` now Wants FFmpeg stack (not VLC)
- [x] Camera health IP corrected (redacted; was pointed at the wrong default); ping OK
- [x] **Post-reboot races fixed:**
  - Sunday Grok skipped: **calendar-day stamp** from earlier session → now **once per `boot_id`**
  - Grok waits for **network/DNS** (default 180s) + settle, then opens terminal for diagnostics
  - Livestream: SRT tee open failed with `Name or service not known` when WAN/DNS late; local UDP survived (`onfail=ignore`) but SRT never retried → `start-ffmpeg-srt.sh` now waits for SRT hostname DNS (default 120s) + openable video0
  - Guard: removed `BindsTo=ffmpeg-srt` (first srt crash permanently stopped guard)
- [x] **FOH silent while Spotify “on Mixer”:** `spotify→Mixer` linked but **Mixer→Presonus AUX0/1 missing**. Fixed live + now covered by health **foh-graph** + boot oneshot.

## Current State (2026-07-12)

### audio-routing/
- [x] WirePlumber Lua rule installed (`~/.config/wireplumber/main.lua.d/50-soundbooth-software-to-mixer.lua`)
- [x] `ensure-audio-routes.sh`, `start-qpwgraph.sh` in `~/bin` + project
- [x] Live verify: Spotify / FreeShow route to Presonus after reboot/restart
- [x] qpwgraph start crash mitigated (wrapper); restart clean
- [x] **Spotify intermittent silence (2026-07-12):** qpwgraph **exclusive** (`-x`) + stale patchbay (`Mxier`/`vMixer`) disconnected Spotify after brief audio. Fixed: patchbay rewritten (Mixer→Presonus, Spotify→Mixer, ATEM→VLC); start with `-a` only; ensure-audio-routes finds Spotify.
- [x] FreeShow webm stutter root cause: WX 3200 has no VP9 HW decode (VAAPI H.264/HEVC only)
- [x] Converted Downloads webms → H.264/AAC MP4:
  - `Downloads/Skit Guys - Being Mom [H-Kw6cOwh2c].mp4` (h264 854x480)
  - `Downloads/yt-dlp_linux (2)/Girls Captain…2026….mp4` (h264 3840x2160)
- [x] Batch converter: `~/bin/convert-for-freeshow-batch.sh`
- [x] FreeShow-friendly downloader: `~/bin/yt-dlp-freeshow.sh`
- [x] **Diagnostics toolkit:** `audio-routing/scripts/soundbooth-health.sh` → `~/bin/soundbooth-health.sh`
  - Checks: USB, ATEM/camera net, `/dev/video0`, FFmpeg SRT + ffplay DP-4, **program-audio** (ALSA xrun/underrun journal, AAC path, ffplay≠Mixer), Mixer policy, services
  - Exit: 0=ok, 1=warn, 2=fail; also `--quiet` / `--json`
- [x] **Default sink → Mixer** (live `wpctl`/`pactl` + WP `default-nodes` state; `ensure-audio-routes.sh` re-applies; Mixer `priority.session=2000` in pipewire-pulse virtual-controllers)
- [x] **VLC pipeline lightened:** display path no longer re-encodes; HTTP `:8081` is separate x264 ultrafast/zerolatency branch (`start-vlc.sh`)
  - Before: ~327% CPU, thousands of late-frame msgs/hour  
  - After: ~140% CPU, **0** late-frame msgs since restart; stream still produces TS
- [x] **VLC A/V sync tuning (2026-07-12):** ATEM video=v4l2 + audio=Pulse input-slave (no shared clock). Auto-detect full Pulse source; `--audio-desync` + live-caching via conf; HTTP audio 48 kHz; `clock-synchro=0`. Calibrated **+2000 ms** via A/V Sync Test — **confirmed correct** by operator.
- [x] **Sunday auto-Grok:** `sunday-grok.service` + `~/bin/sunday-grok-session.sh` — on **Sunday** graphical session, open Grok TUI (health-ready prompt) after settle delay. Conf: `~/.config/soundbooth/sunday-grok.conf`. Enabled for next Sunday boot.
- [ ] Optional: further cut VLC CPU (disable HTTP when unused, lower bitrate, or real HW encode if VLC gains h264_vaapi)
- [x] **Virtual sink cleanup (2026-07-12):** removed unused **System** null sink; fixed Mixer description typo (Mxier→Mixer); tidy patchbay backups; keep Mixer + LocalLive only.
- [x] **FreeShow / Spotify levels (2026-07-12):** FreeShow `settings.json` **volume 0.1→1.0** (root cause of quiet media); PipeWire FreeShow **150%**, Spotify **50%** via `ensure-audio-routes.sh`.
- [x] **FFmpeg SRT + DP-4 display (2026-07-12):** `ffmpeg-srt` = ATEM → SRT + UDP `:5000`; `ffmpeg-display` = **ffplay** fullscreen on DP-4. VLC **disabled**.
- [x] **ffplay restart loop fixed (2026-07-12):** guard used `xlsclients|grep ffplay` (always false on Wayland) → restart every 20s + `-alwaysontop` stole focus. Guard now only checks `pgrep -x ffplay` + debounce; removed alwaysontop.
- [x] **ffplay audio → HDMI TV (2026-07-12):** was forced to Mixer via `*player*` WP rule + pro-audio sinks. Now HDMI card `hdmi-stereo-extra1` (HDMI TV); ffplay `PULSE_SINK` + ensure-routes; ATEM audio via **ALSA hw:Extreme,0**.
- [x] **program-audio diagnostic (2026-07-19):** `soundbooth-health.sh` section **program-audio** — ATEM ALSA in cmdline, AAC encode, aresample, journal **ALSA xrun/underrun** (root cause of intermittent SRT/TV audio), ffplay not on Mixer.
- [ ] Confirm Subsplash accepts SRT streamid (resolve 401 if seen); tune bitrate/A-V delay if needed
- [ ] Optional: FreeShow audio device selection audit vs Mixer virtual

### replicability/
- [x] Project scaffold + provision (install.sh, package lists, REBUILD.md)
- [x] `backup-configs.sh` / `restore-configs.sh` (+ `~/bin/soundbooth-*-configs.sh`)
- [x] First config backup written under `replicability/backups/`
- [x] Git init + initial commit of `soundbooth-project/` (local identity)
- [ ] Practice restore dry-run on spare/VM when convenient
- [ ] webui/ollama cleanup when ready

### portal/
- [x] Skeleton + quick-reference (audio policy, FreeShow webm/mp4, backup cmds)
- [ ] More content from `booth_ai/booth-context.md` (startup checklists, diagrams)
- [ ] Desktop launcher polish / local serve on high port if desired

## How to pick up next session
```bash
cd ~/soundbooth-project
# 1) Architecture + policies (shared by ALL session types)
cat SYSTEM-STATE.md
# 2) Progress
cat STATUS.md
# See docs/MULTI-SESSION.md for diagnostics / troubleshooting / feature intents
# Backup: ~/bin/soundbooth-backup-configs.sh
```

## Display / VLC robustness (2026-07-12)
- [x] Diagnosed VLC on wrong output after HDMI hotplug (hard-coded `--qt-fullscreen-screennumber=3`)
- [x] `start-vlc.sh` resolves target by connector **DP-4** (config: `~/.config/soundbooth/vlc-display.conf`)
- [x] `vlc-display-guard.service` enabled — restarts VLC if window leaves DP-4
- [x] Shared helpers: `~/bin/vlc-display-lib.sh`
- [x] **Post-reboot race fixed:** cold boot had no `XAUTHORITY` → empty xrandr → fallback screen 1 (desktop); guard also blind. Now: discover Mutter Xwayland auth, wait for DP-4, fail/retry (no wrong-screen fallback); guard re-exports auth each loop + qt-screen desync check. Units WantedBy=`graphical-session.target`.
- [x] **XAUTHORITY subshell regression fixed (2026-07-12):** wait used `MON=$(soundbooth_wait_for_vlc_display)` → cookie exported only in subshell → parent launched VLC with `XAUTHORITY=unset` (desktop / no proper window; HTTP still encoded). Now `soundbooth_wait_for_vlc_display_into MON` + re-export before exec; guard restarts if active VLC has no window; `StartLimit*` moved to `[Unit]`. Live verify: window `+0+1080` on DP-4, health **PASS** VLC geometry.
- [x] **Post-boot verify (2026-07-12 ~15:53):** Display ready 1s with XAUTHORITY set; journal shows cookie at exec; window `0 1080` on DP-4; health **24 pass / 2 warn / 0 fail**.
- See `docs/display-investigation-2026-07-12.md` and portal quick-reference

## Diagnostics findings (2026-07-12 — post-boot)

| Area | Result | Detail |
|------|--------|--------|
| Hardware / ATEM / 4 displays | OK | Presonus + ATEM USB; video0; DP-1..4 |
| VLC placement | **OK** | qt-screen=3 = DP-4; window on DP-4; XAUTHORITY set at start |
| Default sink | **OK** | Mixer |
| VLC performance | expected | ~**137%** CPU (HTTP x264); **0** late frames this process |
| Remaining warns | optional | ardour inactive; VLC CPU elevated (encode branch) |

## Next Recommended
1. In FreeShow, swap playlists to the new `.mp4` files and confirm no stutter
2. Expand portal volunteer checklists from booth-context.md
3. Optional: further VLC HTTP cost reduction; remove unused open-webui/ollama

## Notes
- Policy: all software audio → Presonus StudioLive 32SX; VLC → HDMI TVs.
- Hardware: Ryzen 5 3600X, AMD Radeon PRO WX 3200, PreSonus StudioLive 32SX.
- Health: `~/bin/soundbooth-health.sh`
- Recovered prior session ID: `019f3379-9910-7140-a338-5548dbed8fc1` (see docs/SESSION-RECOVERY.md).
