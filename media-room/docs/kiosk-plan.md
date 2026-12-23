# Media room kiosk: hardware deployment and app plan

Status: **started** (planning since 2026-12-15). The media PC runs the kiosk with the clickable prototype; nothing bought. This is the repo-side build plan.
It doesn't repeat the design; it links to it and turns the development plan into concrete hardware and
build steps, and holds the build status. Decisions live in `decisions-log.md`; this plan follows it.

## Sources

| Read | For |
|---|---|
| `decisions-log.md` | Every decision, newest first (the master record) |
| `development-plan.md` | Milestones, failure table, stack, testing, definition of done |
| `wizard-design.md` | Tiles and routes, storyboard, eight wizard steps, pipeline, approval, AI limits |
| `context/README.md` | Background: church context, the room, gear on hand (snapshot from the claude.ai project, 2026-12-15) |
| `context/room-render-brief.md` | Storage room geometry, Option B layout, cameras, lights, outlets |
| `context/demo-plan.md` | The demo (no software) and the mixer test |
| `context/mockups/` | Home, Storyboard, Diagnostics screens (1280×720, touch-sized): **the screens follow these** |
| Budget sheet (live): https://claude.ai/artifact/AgAc4X7e6gorJuzqSzM5rZ | Line items by phase |
| Repo root `docs/planning/sermon-podcast-wizard.md`, SYSTEM-STATE "Sermon podcast" | The booth's sermon podcast, built |

## Build status

Updated whenever a gate or milestone moves. Nothing is bought yet.

| Item | Status | Notes |
|---|---|---|
| Demo | Planned | Date and audience not set (`context/demo-plan.md`) |
| G1 audio interfaces | Not started | 2i2 first, then the PreSonus; right after demo Test A |
| G2 media PC (old Windows PC) | In progress | ASUS Z97-A, i7-4790K, 16 GB, 500 GB SSD, 2× GT 720. Whisper: 30 min in 405 s (pass). Render: 10 min of 1080p in 224 s, CPU only (pass). Windows files backed up to the NAS; Ubuntu 26.04.1 installed beside Windows 2026-12-15, reached by SSH (see `SYSTEM-STATE.md`). Graphics: the GT 720s work for display only (no video decode or encode on their driver); recommended: try the CPU's own Intel graphics first (decisions log, screens). Next (needs Joel there): graphics/outputs, audio (G1), dongles, load, fan noise |
| G3 network | Not started | Wi-Fi with a protected login, not the booth's network and no wired drop (Joel, 2026-12-22). Needs a Wi-Fi adapter. To find out: signal in the room, phones reaching the PC, the NAS (decisions log, 2026-12-22) |
| M0 Foundations | Not started | Can start now; built and tested on the media PC once it's on Tailscale |
| M2 Kiosk shell + diagnostics | Started | Kiosk session done on the media PC (2026-12-15, `deploy/setup.sh`): greetd → Sway → panels from `panels.json` (seamless, Joel designs the screens; the TV has its own page since UI-1), admin key to a GNOME desktop; guide `deploy/kiosk/README.md`. App, status light, room check, admin screen still to build; needs G1 (2i2) |
| UI-1 clickable prototype | Built, on the kiosk | 2026-12-16: the M3 flow in C's layout with sample data (`prototype/`, `mediaroom-prototype.service`, port 8000); the kiosk and TV pages follow each other, phones agree and review by QR. Next: the three-person test (`prototype/README.md`), and a TV plugged in |
| M3 Record audio | Not started | |
| M5 Conversation video + Add photos | Not started | |
| M4 Media video | Not started | |
| M6 Performance + multi-camera | Not started | Needs Phase 2 hardware |

## What the booth already settles or teaches

1. **The sermon podcast is built at the booth** (decided 2026-12-15: it stays there and M1 is dropped), so
   the media room reuses its pieces instead of building M1.
2. **Booth lessons about Linux and USB audio** that apply to the media PC, each tested by a gate below:
   - PreSonus over USB on this kernel: autosuspend and bridge restarts silence it, and can freeze the PC.
   - Capturing PreSonus channels through PipeWire read all zeros; raw ALSA (`hw:N,0`, all channels) works.
   - USB bandwidth: a multichannel interface and a video capture device on one controller can starve each
     other. Phase 1 has both (audio interface + C1's capture dongle).
   - Display outputs must be pinned by connector name; a TV switched off must not move other windows.
3. **Same platform as the booth:** Ubuntu 26.04 + Sway (the booth's Sway setup is the base), Python 3.14,
   FastAPI (pinned), whisper.cpp, Vivaldi app windows, systemd user units, Tailscale.

## Code layout and repo rules

Code lives in this folder (`media-room/`), per `../AGENTS.md`: it installs and runs without the booth's
files; shared code is copied in on purpose (note the source) or moved to a shared package both install.
If it ever needs its own repo, `git subtree split --prefix=media-room` keeps its history.

```
media-room/
  AGENTS.md         rules for this folder
  SYSTEM-STATE.md   truth about the media PC once it exists (hardware, outputs, devices, services)
  app/              FastAPI app: screens (HTML + htmx), project file, storyboard, TV page, script view, API
  jobs/             job steps: ingest, sync, cleanup, transcript, render, check, package, deliver
  recorder/         ALSA multichannel capture to 1-minute chunks; level meters
  recipes/          ffmpeg / MLT templates (cards, transitions, loudness, fridge-hum filter)
  health/           checks shared by the status light, admin screen and digest
  devices/          audio interface, camera, capture, display, clicker detection (udev rules too)
  deploy/           setup script, systemd units (`mediaroom-*`), Sway kiosk session, release/rollback, bench.sh
  tests/            unit, render, fault-injection; small sample media
  docs/             decisions log, development plan, wizard design, this plan, runbooks;
                    context/ (background snapshots from the claude.ai project)
```

Volunteer pages go in the repo's `portal/content/media-room-*.md`, following its template.

## Publishing

| Content | Destination | How |
|---|---|---|
| Sunday sermon podcast | **Spotify for Creators** | Booth wizard, manual upload; unchanged |
| Everything from the media room, **podcasts included** | **Subsplash** | On approval the wizard builds a package (media file, title, description, thumbnail, transcript) and emails the designated admins, who upload it by hand |

The package is destination-neutral: the media file plus one metadata file (JSON) that a Subsplash upload,
an RSS feed or a Spotify upload can each be filled from. Delivery is one job step per destination, so a
second destination is a new step, not a rework. Revisit if media room podcasts need to sit in the same
show as the sermons, or Subsplash's podcast distribution falls short.

## The room TV (the room's monitor; no casting)

The media PC drives one TV, the room's own, directly over HDMI, and nothing else in the building. The TV
is the room's monitor: what people at the table see comes from the kiosk (Joel, 2026-12-15 night). What's
built for it:

1. **One TV page, `/tv`,** that follows the kiosk (Joel, 2026-12-16): the same content drawn room-sized, and
   different only where the room needs it. Its state the server sets over server-sent events: idle, narration view
   (slide, script line, record light, timer, what's next), playback, recording monitor, remote guest.
2. **One display-control API** (`POST /api/displays/{id}/show` with a state and a source). Every screen
   that puts something on the TV goes through it, so the TV's behaviour lives in one place. Sources: the
   TV page and, from M5, the laptop.
3. **One "room busy" hold with priorities:** a recording first, then production jobs. Jobs pause during a
   take (whisper and renders must not cause dropouts).

### A laptop on the TV (decided: through the media PC)

Joel chose this over an HDMI switch at the TV (decisions log, 2026-12-15 late night).
- The laptop's HDMI (the table hookup, along the baseboard) goes into a **second USB capture dongle** on
  the media PC; C1 has the first. A UVC dongle that takes 1080p30 with the HDMI sound is roughly $20–40
  (estimate, not priced).
- A volunteer taps **Show my laptop** on the kiosk or tablet, and the display API puts source `laptop` on
  the TV: one ffmpeg process reads the dongle and plays it full-screen on the TV output, the booth's
  capture-once pattern (`ffmpeg-capture` → `ffplay` on DP-4). **Stop** returns to the TV page. Picture
  and sound come through the same dongle, so they stay in sync; the small delay behind the laptop's own
  screen (about a tenth of a second or two with cheap dongles; measure in G2) is fine for slides, web
  pages and video.
- **Sound:** plays from the TV speakers. During a take it's muted on the speakers so it doesn't bleed into
  the mics, and recorded from the dongle as its own track instead.
- **Recording:** a take can record the laptop's screen alongside the mics and C1, so slides shown during a
  conversation can be cut in later.
- **Help on the TV:** with no picture from the dongle, the TV says "No picture from the laptop: check the
  cable, then on Windows press Win+P → Duplicate; on a Mac, Displays → Mirror." Health checks: dongle
  present (when plugged in, the picture isn't black).

**Not chosen: an HDMI switch in front of the TV.** It needs no software and works when the media PC is
down, but while the laptop is on, the kiosk can't show the record light, timer or busy messages, nothing
from the laptop is recorded, and an auto-switching model can take the TV away when a laptop is plugged in.

Wireless casting into the room or to other TVs stays out (decisions log, 2026-12-15 evening). If it's ever
wanted, it plugs in as one more source of the display API.

## Part 1: hardware deployment

### The room (from the render brief; storage room, Option B)

Right trapezoid about 19'1" × 12'6", 7'3" drop ceiling, carpet. Set on the set wall, guests facing the
kitchen wall. What the media PC connects to, and where:

| Thing | Where | Connects to the media PC by |
|---|---|---|
| Media PC (the old Windows PC, on Ubuntu) + kiosk monitor, keyboard | Kiosk desk, kitchen wall, toward the back corner | (itself); kitchen-wall outlet |
| Room TV, 55"–65", tilting mount | Kitchen wall, centered across from the set (y ≈ 6'8") | HDMI, second display output (short run) |
| Camera C1 (camcorder, clean HDMI) | Kitchen wall just above the TV, ≈ 5'4" | HDMI → USB capture dongle (Phase 1) |
| Audio interface: Focusrite 2i2 at minimum (2 mics); PreSonus or P4next for 3 + a VO condenser | Table / set, x ≈ 14'7" | USB, run along the back-wall baseboard |
| Laptop hookup (HDMI + power) | On the table | HDMI along the same baseboard run → second USB capture dongle (laptop on the TV) |
| Handheld clicker (start, next, pause, retake) | Table | USB RF receiver on the media PC |
| Script tablet + silent Bluetooth pedal | VO mic stand | Wi-Fi: browser on the script-view page (pedal pairs with the tablet) |
| C2, C3 (Phase 2) | Ceiling-grid tees | ATEM Mini Pro ISO records them; files ingested later |
| NAS, internet | A NAS is on the booth's subnet; reach from this room unknown | **Wi-Fi, protected login** (G3) |

Power: recorder and computer on one strip (ground-loop hum); light cords apart from mic cables. Whether the
back wall has an outlet is still unknown; the baseboard run assumes the set gear is powered from there or
from a cord cover across the walkway (render brief).

The kitchen fridge puts a 58 Hz tone (116 Hz harmonic) on recordings when it runs. Auphonic's hum
reduction handles it; the local fallback recipe is an 80–100 Hz high-pass plus a 116 Hz notch.

### Phases (from the log, 2026-11-30; budget sheet is the source for costs)

- **Pilot (6 months, $0–200):** on-hand gear. Starts with the demo. The old Linux laptop is the pilot kiosk.
- **Phase 1 ($1,492–2,201 with the card reader, held to $2,000):** gobos and door seals, mic arms, headphones, kiosk monitor,
  keyboard and clicker, TV wall mount and laptop hookup (with a second capture dongle, roughly $20–40, not priced and not yet in the totals), script tablet mount and pedal, camera C1 with
  capture, 2-light kit. The media PC line drops: it's the old Windows PC (Joel, 2026-12-15 evening).
- **Phase 2 ($1,065–1,359):** ATEM Mini Pro ISO, C2 and C3, ceiling mounts, HDMI runs, SSD.
- **Optional:** P4next (or another interface for 3+ mics), church-owned tablet, grid clamps. Display Cast
  Pro is no longer needed (no casting to the church's TVs).
- **Later, only if justified:** an Intel NUC to replace the Windows PC.
- **Card reader** (~$15, accepted 2026-12-15): Phase 1 is now $1,492–2,201, still held to $2,000.
- **UPS: back burner** (2026-12-15), not in the budget. The recorder can't count on one: a hard power cut
  must lose no more than the current 1-minute chunk.

### Gates: test before relying on it

**G1: audio interfaces on Ubuntu** (extends the demo plan's Test B; run it right after Test A).
1. **The floor first: the Focusrite Scarlett 2i2.** On Ubuntu 26.04 (the old Linux laptop, or a live USB on
   the Windows PC): `arecord -l`, `cat /proc/asound/cardN/stream0`, then 60 s from raw ALSA,
   `ffmpeg -f alsa -channels 2 -sample_rate 48000 -i hw:CARD=USB,0 -c:a pcm_s24le test.wav` (card name from
   `arecord -l`). Two people, one per input: each loudest on their own channel?
2. **Then the PreSonus** (write the model down): the same with all its channels (`-channels N`), using Test
   A's script (names in turn, fader down, mute). Do fader, EQ, mute change the recorded track? Phantom
   power on a fourth input for the VO condenser?
3. Record each through PipeWire too and compare. If PipeWire gives zeros (as the 32SX did), the recorder
   uses raw ALSA. Expect that.
4. Soak each: 2 hours with USB autosuspend off for the device (udev rule, as on the booth); `dmesg` for USB
   resets, the file for dropouts.

**Pass:** the 2i2 must pass (two clean tracks, 48 kHz, 2 h); it is what M3 is built against. For three or
more mics: the PreSonus if it gives one track per mic and volunteers can leave it alone, else the P4next,
bought where returns are easy, then G1 again.

**G2: the old Windows PC** (decided; this is its acceptance test). One script, `deploy/bench.sh`, run over
Tailscale SSH on the dual-boot install (`docs/runbooks/kiosk-pc-install.md` has the steps that need hands). Criteria from the log: fan noise, two display outputs, USB for
the interface and capture, RAM, GPU for whisper.
- Both outputs at 1080p at once (kiosk monitor + TV); hotplug the TV and check nothing else moves.
- Audio interface and C1's capture dongle **recording at the same time** for 30 min, on separate USB
  controllers (`lsusb -t`); no dropouts on either. Then again with the laptop dongle added (all three at
  once), and measure the laptop's delay on the TV.
- whisper.cpp `small.en` on a 30-minute file. Target: well under 30 min (for scale, the booth's Ryzen
  3600X does a whole service recording in ~6 min at nice 15). Note whether the GPU helps.
- ffmpeg: a 10-minute 1080p30 render with crossfades and title cards, x264 and VAAPI if present.
- Recording while transcribing and rendering: recorder at high priority, jobs at nice 15; no dropouts.
- **Chunk length vs CPU:** the recorder with 60 s, 10 s and 2 s chunks, under that load. Note CPU and any
  dropouts; shorter chunks only if the cost is small (Joel: 1 minute is fine).
- **Fan noise:** phone sound meter at the back seat, idle and under whisper load, against the room's
  noise floor. Audible on a recording: move the box away from the set or quiet its fans.

**If it fails:** fix what can be fixed (fans, placement, a USB card for a second controller). An Intel NUC
only if that can't be done, or real use later shows the load justifies it. Ubuntu goes on **beside**
Windows (dual-boot, 2026-12-15); Windows comes off after the demo, which records on it.

**G3: the network** (one conversation with the IT manager): Wi-Fi with a password login (no wired drop, Joel 2026-12-22);
signal in the storage room; a Wi-Fi adapter for the PC; fixed address (or a DHCP reservation; since 2026-12-23 nothing in the repo needs one, everything uses `mediaroom.local` / `mediaroom`, but test that mDNS reaches phones on the room's Wi-Fi); NAS share with its own account (the NAS is a WD My Cloud Pro at 192.168.1.20: can the room reach it,
and how much space can the media room have?); outbound HTTPS (Auphonic, AI API); Tailscale for remote
admin (as the booth); phones and tablets on church Wi-Fi reaching the media PC (QR upload, script view,
phone preview).

### The build (bench at the booth now; the room once G1–G3 pass)

1. **Bench build** at the booth (from 2026-12-15): Ubuntu 26.04 beside Windows on the old Windows PC, user
   `mediaroom` (admin, passwordless sudo: Claude Code's administrator account, reached by Tailscale SSH), installed
   by Claude Code over SSH from the live USB session (runbook `docs/runbooks/kiosk-pc-install.md`); then a separate
   `kiosk` account with no admin rights, started into Sway at boot by greetd (not GDM: its autologin into Sway
   lost the display), all by `deploy/setup.sh` (idempotent, `--check`; modelled on the repo's
   `replicability/provision/root-setup.sh`). Done 2026-12-15; details in `SYSTEM-STATE.md`.
2. **Displays:** kiosk monitor and TV pinned by connector name, in a Sway config built from the booth's.
   Each screen is laid out as seamless panels from `/etc/mediaroom/panels.json` (`kiosk-panels.py`, done
   2026-12-15; Joel designs the screens). One kiosk panel holds focus (the clicker's keys go to the focused
   window); the TV is never focused and by default shows the same panels as the kiosk (`same_as`), as its own
   copies; the app keeps them in step. Admin mode (Ctrl+Alt+Shift+A) leaves for a GNOME desktop as `mediaroom`.
   Graphics: test the CPU's Intel graphics (motherboard outputs) before relying on the two GT 720s.
3. **Devices:** udev rules for the audio interface (autosuspend off, stable name), capture dongles (C1, laptop; each by a stable name),
   clicker; card reader automount to a known path. The recorder names the interface by ALSA card **name**,
   never number.
4. **Power:** BIOS "power on after AC loss"; no UPS (back burner), so the recorder, the job runner and the
   SQLite database must survive a hard power cut. Test by pulling the plug mid-take, more than once.
5. **Services** (systemd user units, restart on failure): `mediaroom-web`, `mediaroom-worker`,
   `mediaroom-recorder`, `mediaroom-health.timer`, `mediaroom-backup.timer` (nightly SQLite + config to
   the NAS).
6. **Remote and alerts:** Tailscale SSH (the tailnet's SSH policy is "accept"; key-only OpenSSH on the local network as a fallback). Alerts to Joel with the booth's Pushover/Telegram sender pattern
   (copied, own config); volunteers get email (preview link, approval); daily digest by email.
7. **Updates:** releases are git tags; setup installs one into `~/media-room/releases/<tag>` and flips a
   `current` symlink; rollback flips it back. Only from the admin screen, only when idle, self-test after,
   automatic rollback on failure. Ubuntu security updates unattended; major upgrades after a bench test.
8. **Install in the room:** mount, wire, label every cable and port, photograph, and write
   `SYSTEM-STATE.md` from what is really there.
9. **Rebuild drill** before launch: wipe, rebuild from the repo + NAS backup, time it. The second
   maintainer does it.

## Part 2: the app

### Architecture

The booth dashboard is the **back-end prototype** (FastAPI app structure, PIN login, service control,
logs, health cache). Its screen layout is not the model: it was built for diagnostics, and the media
room's screens follow the mockups.

- **FastAPI** (pinned, venv) with server-rendered HTML and htmx; works on the kiosk, the TV, tablets, phones.
- **SQLite (WAL)**: projects and a job table. Each job step is idempotent and records its state, so a
  restart resumes from the last finished step.
- **Recorder**, its own service: raw ALSA → ffmpeg segment muxer writing **1-minute FLAC chunks** of all
  the interface's channels (2 on the 2i2) to local disk; the chunk length is a setting, shortened only if
  G2's CPU measurement allows. A crash or power cut loses at most the current chunk (Joel: up to 1 minute
  is fine). Per-mic WAVs are split out afterward; ingest copies raw files to the NAS before anything
  else. Level meters come from the same process over a local socket, so the web app never opens the audio
  device. C1 is recorded alongside from the capture dongle (Phase 1).
- **Worker** runs job steps at nice 15 and pauses under the "room busy" hold.
- **Displays:** the TV page, the display-control API (TV page or laptop as the source), and the script view for tablets.
- **Health (critical):** every device, service, disk, NAS, network and cloud dependency has a check with a
  plain fix. One JSON run, cached and shared by every screen (the booth's `/api/health` lesson), feeds the
  status light on every screen, the room check before every take, the admin screen and the daily digest.
  Each health check gets a fault-injection test (development plan).
- **AI** behind one interface: write-ups and edits from the fixed list only, structured output, no file or
  publishing access. Church API key with a spending limit.
- **Deliver:** one step per destination; Subsplash package first.

### Reuse from the booth (copy, don't import)

| Booth piece | Media room use |
|---|---|
| `dashboard/backend/` app structure, `auth.py` PIN login, `systemctl_client.py`, `health.py` cache | Back-end prototype: admin screen, service control, health cache (not the screen layout) |
| `soundbooth-health.sh --json` | Pattern for the checks |
| `audio-routing/sway/` config and app-window launchers | Base for the kiosk session |
| `replicability/provision/install-whisper-cpp.sh` | Transcripts (local; Auphonic's as an option) |
| `podcast-render.py` loudness + intro attach | Audio renders |
| `podcast-prep.py` silence and start/end logic | Auto-trim of take heads and tails |
| `booth-notify.sh` spool + dedupe | Alerts to Joel |

### Render engine: chosen in M0 (Joel has no preference)

Trial MLT (`melt`) and editly on the same storyboard: ten photos and two clips, title cards at the start,
middle and end, crossfades, narration under it. Pick on, in order: the output opens and edits in Shotcut
(the "send to Joel" escape hatch); render time on the Windows PC; quality of crossfades, cards and
photo pans; how much code the recipes need; how well it's maintained and packaged for Ubuntu. Record the
choice and the measurements in `decisions-log.md`, here and in `SYSTEM-STATE.md`.

### Build order (decided 2026-12-15; milestone details in `development-plan.md`)

| Milestone | Delivers | Done when | Needs |
|---|---|---|---|
| **Demo** | No software (demo plan) | Leadership hears an episode + raw vs cleaned | Test A |
| **M0 Foundations** | Skeleton, setup script, job runner, project file schema, health framework, structured logs, CI (unit tests); render engine trial and choice | A job killed mid-run resumes; a fresh install builds with one command | Nothing (can start now, on the old Linux laptop) |
| ~~M1 Sermon pipeline~~ | Dropped: built at the booth | | |
| **M2 Kiosk shell + diagnostics** | Sway kiosk, home screen (one tile live), status light, room check, admin screen (PIN), self-test, send-diagnostics; TV page, display API, busy hold | Unplugging the audio interface, a camera, the network or the TV shows the right plain message within 10 s and clears on replug | G1 (2i2), G2 |
| **M3 Record audio (2 mics on the 2i2; 3 with a bigger interface)** | Recorder, names per seat, level check, clicker, script view, record/retake, ingest, Auphonic multitrack (ffmpeg fallback), transcript, write-up, consent, phone preview, plain-words change requests (title, write-up, caption fix, cut or restore a range), approve, Subsplash package | Three volunteers finish a 2-person audio conversation and a solo voiceover without help; a power cut mid-take loses no more than one chunk (1 minute) | M2 |
| **M5 Conversation video + Add photos** | C1 recording, camera sync to the audio (cross-correlation, clap as backup), titles and lower thirds, MP4, media inserts on the storyboard, change request "switch camera", laptop on the TV | A 30-minute conversation (as many people as the interface allows) goes from record to approved with no touch from Joel | M3 |
| **M4 Media video** | QR upload, sorting, title cards, storyboard, render, Canva door | Three volunteers finish a 3–5 minute video; the render opens in Shotcut | M3 |
| **M6 Performance + multi-camera** | ATEM ISO ingest, auto camera switching | Camera cuts judged watchable on three sessions | Phase 2 |

### Developing on the booth PC

The repo lives on the booth PC, which runs live services. Writing code and unit tests here is fine any
time. Heavy tests (renders, whisper) run on the old Linux laptop or the media PC, or on the booth only
off-hours (never Sun 07–13, Wed 17–21, never while the relay is live). Hardware tests only on the media PC.
Never change booth services or configs for media room work.

## Still open

| Question | Recommendation | Decided by |
|---|---|---|
| Interface for 3+ mics | PreSonus if G1 passes and volunteers can leave it alone, else P4next. The 2i2 covers 2 mics meanwhile | G1, then Joel |
| Render engine | Chosen in M0 by the trial above | Build session (Joel has no preference) |
| AI spending limit | Set on the church key; measure real cost in M3 | Church |
| Intel NUC | Only if G2 or real use justifies it | Joel |
| Graphics | Buy nothing: test the CPU's Intel graphics with both GT 720s out; else one GT 720 for both screens; a ~$100 card only if both fail | Next visit, then Joel |
| Second maintainer | Does the rebuild drill before launch | Joel |

## Next steps

0. **UI:** roadmap approved 2026-12-16 (`ui-roadmap.md`); the look is C's layout (Joel, 2026-12-16; colours open). UI-1,
   the clickable prototype of the M3 flow, is on the real kiosk (2026-12-16, `prototype/README.md`): next, three
   people who haven't seen it walk it without help, with a TV connected; each stall becomes a fix.
1. **Media PC install** (today, at the booth): Joel preps Windows and boots the Ubuntu stick with SSH on;
   Claude Code shrinks Windows, installs Ubuntu beside it and puts it on Tailscale
   (`docs/runbooks/kiosk-pc-install.md`).
2. **G2** over SSH: `bench.sh info`, `whisper`, `render` (done); then the parts that need hands: graphics
   (enable the Intel graphics in the BIOS, pull both GT 720s, monitor on the motherboard's HDMI or DVI and a TV
   on DisplayPort or HDMI), the admin key on the real keyboard, dongles, fan noise. **G1** on the same PC: the 2i2 first, then the PreSonus. Record the PreSonus model.
3. Demo mixer **Test A** on the same PC's Windows side; demo date and audience (still open in the demo plan).
4. **M0** in this folder, built and tested on the media PC: skeleton, setup script, job runner with the
   resume test, CI, render engine trial.
5. **G3** with the IT manager: the Wi-Fi login and signal in the storage room, and the NAS on the booth's
   subnet (reach from the room, a share and account, space).
6. Move the PC to the room and connect the TV once the room is set up.
