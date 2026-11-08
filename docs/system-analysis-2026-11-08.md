# System analysis — 2026-11-08 (after service, post-reboot)

Read-only sweep: running units/processes, packages/snaps, disk, project tree, full test suite, live
pipeline parameters. Nothing was changed. Priorities: **P1** = do soon (risk during a service),
**P2** = worthwhile, **P3** = tidy-up.

## What is working well

- **Tests:** all 10 automated suites pass (health unit 27/27, sway-config, display-layout-guard,
  av-sync-calibrate, output-status, ptz-visca, signal-chain layout, schedule UI, PTZ widget UI).
  Live health: 51 pass / 1 warn / 0 fail. Most use fakes/stubs; none touch real hardware.
- **Capture architecture:** one capture process, four `onfail=ignore` UDP tee legs, SRT relay
  split out (a Subsplash outage cannot take the TVs down). Restarts keep the Subsplash event
  (verified live today).
- **Layered recovery:** capture watchdog (CPU/audio/video), SRT watch, PreSonus USB watch,
  ffplay audio guard, camera watch. Shared, rate-limited restart logic (`soundbooth-watch-lib.sh`).
- **Boot gate verified on a real reboot:** ATEM sends no video until ~60 s uptime; gate held 55 s →
  2 dup frames (vs 495), 0 xruns.
- **Hardware topology:** PreSonus (bus 3) and ATEM (bus 5, Renesas card) on separate controllers.
- **Headroom:** 28 GB RAM available; capture ~440% CPU steady at `medium`/6000k.
- **Observability:** encoder CPU/dup CSV per service, metrics housekeeping, health JSON on dashboard.
- **Docs discipline:** SYSTEM-STATE / STATUS / memory kept current.

## 1. Edge cases & missing tests

The **safety-net layer is the least tested code** — every watchdog has 0 automated tests, and
two of them take drastic action on their own.

| P | Component | Lines | Risk if wrong | Edge cases to cover |
|---|-----------|------:|---------------|---------------------|
| P1 | `livestream-camera-watch.sh` | 120 | **Ends the Subsplash stream** on a false positive | camera ping loss vs real power-off; network blip < threshold; camera rebooting; watch started mid-stream |
| P1 | `ffmpeg-capture-watch.sh` | 335 | Needless stream blips / restart loops | (ad-hoc fakes passed today — codify) PID change mid-sample; progress file reset on restart; ATEM unplugged (PCM "missing"); hourly cap shared across reasons; watcher restarted mid-incident |
| P1 | `start-ffmpeg-capture.sh` boot gate | — | Feed delayed / never starts | ATEM off at boot (gate burns 90 s on every restart inside the 5-min window, then device-missing loop); probe while device busy; `set -e` paths |
| P2 | `ffplay-audio-guard.sh` | 217 | Program audio in house speakers | HDMI card parks `off`; DP-4 extender hotplug mid-stream (see memory: hdmi-audio-card-parks-off) |
| P2 | `ffmpeg-srt-watch.sh` | 87 | Relay restart loop / not restarting | intentionally-stopped relay; Subsplash 401; DNS down |
| P2 | `soundbooth-watch-lib.sh` | 38 | All watchdogs' rate limits | pruning at 200 lines, hour boundary — trivial unit test |
| P2 | `presonus-usb-watch.sh` | 312 | FOH silent / freeze escalation | loopback check "nothing holds device" (logged 2x this morning) |
| P3 | `capture_watch.py`, `stream_audio.py`, `docs_editor.py` | — | Wrong dashboard status | stale/missing/corrupt state file (capture_watch tested ad hoc today) |

Process gaps:
- **No single test runner / no CI.** Ten suites are run one by one; `pytest` is not installed in the
  dashboard venv. → add `tests/run-all.sh` (exit non-zero on any failure) and run it before every
  `~/bin` install.
- **Health false alarm:** `XAUTHORITY unset` WARN is a GNOME-era check, meaningless under sway —
  the only warning in a clean run, so it trains people to ignore WARN. Remove/adjust (P2).
- ~~Untracked live scripts~~ — **correction:** `~/bin/soundbooth-{backup,restore}-configs.sh` and `av-sync-calibrate` are
  symlinks into tracked files (`replicability/provision/`, `audio-routing/scripts/`). Not an issue.
- **Not regression-tested:** lip-sync after any capture change (av-sync-calibrate is manual only);
  glass-to-glass latency never measured.

## 2. Bloat

### System services running with nothing to do (P2 — also attack surface)
| Service | Evidence | Suggestion |
|---------|----------|------------|
| libvirtd, virtlockd, virtlogd (+ 192.168.122.1 network) | `virsh list --all` empty | disable |
| smbd | no shares (only `[printers]`); listening on 0.0.0.0:139/445 | disable |
| cups, cups-browsed | `lpstat`: no printers | disable |
| ModemManager | no modems | disable |
| gnome-remote-desktop, spice-vdagent (user, enabled) | GNOME/VM era, inactive | disable |
| ubuntu-insights collect/upload timers, ubuntu-report.path | telemetry | disable |
| **Docker + Open WebUI** container | 800 MB RSS, **0.0.0.0:8080** | ask operator — remove if unused |
| Bitfocus Companion | 0.0.0.0:8000 admin, ports 16622/16759 | keep if Stream Deck in use |

### Booth-level processes
| P | Item | Cost | Suggestion |
|---|------|------|------------|
| P1 | Dashboard preview tiles (`hdmi-preview-dp4/-livestream`) decode **full 1080p30 H.264 24/7** to make 2 fps thumbnails; `fifo_size=5000000` | **~60% CPU, ~1.7 GB RSS** | `-skip_frame nokey` (decode keyframes only — GOP is 2 s) + `fifo_size` ~50000; or stop tiles when no viewer |
| P1 | `hdmi-preview-grim` — grim's JPEG support is **disabled in this build**, so every **1 s** it grabs DP-2 + DP-3 as PNG (zlib level 6) and pipes through ImageMagick | spikes to ~78% CPU | `-t ppm` (no compression) into `convert`, interval 2 s (agent_tools comment already says 2 s) |
| P2 | `hdmi-preview.service` enabled (GNOME damage-based; superseded by grim under sway) | none (inactive) | disable + remove from manifest |
| P2 | `display-layout-guard` enabled (Mutter D-Bus; sway config now owns placement) | none (inactive) | disable; retire with its test |
| P3 | gnome-terminal-server alongside foot-server | small | fold Claude session into foot when convenient |

### Disk — root filesystem 85% (6.5 GB free) (P1 before it bites an upgrade)
- ~~4 kernels~~ — **correction:** only -34 and -38 are installed; -28/-31 and six 6.17 kernels are `rc` leftovers (config only, small).
- Snaps 4.5 GB incl. 2 revisions of ffmpeg-2404, firefox, firmware-updater, lxqt-support, snap-store;
  likely unused snaps: `dragon`, `snap-store`, `firefox` (Vivaldi is the browser), `lxqt-support-core24`.
- `/var/log` 1.2 GB → cap journald (`SystemMaxUse=300M`).
- Two Java runtimes (openjdk-21 + -25 JRE) — consumer unknown; check before removing.
- `/home` is fine (39%); `~/Videos` 7.8 GB, `~/Downloads` 4.3 GB are operator media.

### Project files no longer relevant (P3)
- Dead (0 references): `audio-routing/scripts/start-vlc.sh`, `vlc-display-guard.sh`,
  `vlc-display.conf.example`, `keyring-blank-password.py` (one-off).
- GNOME era: `audio-routing/gnome-shell-extensions/` (GNOME is no longer the session),
  `display-layout-guard.py` + test, `capture-screen.py`, damage-based `hdmi-preview`.
- Superseded 2026-09-01: `booth-multiview.py`, `start-booth-multiview.sh`, `tests/multiview-checklist.md`
  (still referenced by `configure-dashboard-workspace.sh` — remove together).
- Keep but rename: `vlc-display-lib.sh` is still sourced by 10 scripts (display env helpers) — the
  name is misleading, not the code.
- `STATUS.md` is 192 KB / ~2,300 lines and loaded by every session → archive pre-October sections
  to `docs/status-archive-2026.md`.
- `~/bin`: 11 `*.bak*` files and a `__pycache__`.

## 3. Latency

| P | Path | Finding | Suggestion |
|---|------|---------|------------|
| P1 | All (CPU contention) | Preview tiles + grim burn ~1 core continuously next to the encoder that every output depends on; today's wedge began with a starved encoder | the two bloat fixes above |
| P2 | FOH software audio (FreeShow/Spotify → board) | Mixer (PW quantum 1024 = 21 ms, min forced 1024) → `parec --latency 20 ms` → pipe → `aplay -B 20 ms` → 64ch S32 plug → USB: est. **~60–70 ms** before console DSP. FreeShow **videos** on the projector will show audio ~60 ms late (lip-sync noticeable > ~45 ms) | measure (loopback/clap test), then try quantum 512 + 10 ms bridge buffers in a rehearsal; native PW path blocked by the known XRUN issue |
| P2 | Back TVs (DP-4) | ATEM MJPEG → decode → x264 superfast/zerolatency → MPEG-TS/UDP → ffplay (nobuffer, framedrop). Settings already low-latency; the inherent ATEM UVC video lag is compensated by `adelay 250 ms` on audio | measure glass-to-glass once (phone filming a clock on camera + TV) to have a baseline; no change recommended without it |
| P3 | Stream leg | `medium`, 2 B-frames, rc-lookahead, 1 s VBV ≈ <1 s encoder delay — irrelevant next to HLS/Subsplash latency | none |
| P3 | Boot | gate + ATEM warm-up ≈ 70 s to feed | expected; avoid rebooting < 2 min before service |

## 4. Operational risks found along the way (P1)
- **Snap auto-refresh window is `00:00~24:00/4`** — last refresh today **07:56 (pre-service)**. A
  refresh of `spotify` or `docker` kills the running app/containers. → `snap set system
  refresh.timer=mon-fri,02:00-04:00` (or `refresh.hold` on Sundays).
- **unattended-upgrades** runs daily ~06:00–07:00 incl. Sunday (before service; libraries swap under
  running apps until restart). → exclude Sundays or move to a weekday window.
- Network exposure on 0.0.0.0: dashboard 8420 (PIN/token-protected), Open WebUI 8080, Companion
  8000, Samba 139/445. Tailscale is present for remote access.

## Suggested order
1. P1 quick wins (no service risk, after a service): preview-tile `-skip_frame nokey`, grim ppm/2 s,
   snap refresh window, Sunday-free upgrades, commit the untracked backup/restore scripts.
2. P1 tests: `livestream-camera-watch`, `ffmpeg-capture-watch`, boot gate + `tests/run-all.sh`.
3. P2 disable idle services (operator confirms Open WebUI/Companion), disk cleanup (kernels, snaps, journald).
4. Latency measurements (FOH lip-sync, back-TV glass-to-glass) at a rehearsal; tune only with numbers.
5. P3 repo cleanup + STATUS archive.
