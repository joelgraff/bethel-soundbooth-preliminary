# Media room kiosk: hardware deployment and app plan

Status: **planning** (started 2026-12-15, revised the same day against the claude.ai project export in
`docs/context/`). Nothing bought, nothing built. This is the repo-side build plan. It doesn't repeat the
design; it links to it and turns the development plan into concrete hardware and build steps. Decisions
live in the master decisions log (snapshot: `docs/context/decisions-log.md`); the ones made in repo sessions
are its "2026-12-15 (later)" entry.

## Sources

| Read | For |
|---|---|
| `docs/context/README.md`, `decisions-log.md` | Status, every decision (newest first; the 2026-12-15 (later) entry is this plan's) |
| `docs/context/development-plan.md` | Milestones M0–M6, failure table, stack, testing, definition of done |
| `docs/context/wizard-design.md` | Tiles and routes, storyboard, eight wizard steps, pipeline, approval, AI limits |
| `docs/context/room-render-brief.md` | Storage room geometry, Option B layout, cameras, lights, outlets |
| `docs/context/demo-plan.md` | The demo (no software) and the mixer test |
| `docs/context/mockups/` | Home, Storyboard, Diagnostics screens (1280×720, touch-sized) |
| Budget sheet (live): https://claude.ai/artifact/AgAc4X7e6gorJuzqSzM5rZ | Line items by phase |
| Repo root `docs/planning/sermon-podcast-wizard.md`, SYSTEM-STATE "Sermon podcast" | The booth's sermon podcast, built |
| Repo root `docs/planning/shared-tv-casting-plan.md` | Casting to the building's TVs |

## 2026-12-15 (later): sermon podcast settled, publishing, casting plumbed, repo plan
- **Sermon podcast (Joel): the booth wizard stands.** Sunday sermons publish to Spotify for Creators from
  the booth (built: soundbooth repo docs/planning/sermon-podcast-wizard.md). M1 is dropped from the media
  room plan; the wizard design's Pilot A is superseded. Resolves the open conflict in the entry below.
- **Publishing (Joel):** everything from the media room, podcasts included, goes to Subsplash through the
  admins, as designed. Two podcast destinations is a known fragmentation; putting media room podcasts on
  the church's Spotify would mean rebuilding that account as an RSS target, which isn't necessary now.
  The wizard's package stays destination-neutral (media file + one metadata file) so this can change later.
- **Casting (Joel):** not an immediate need, but plumbed in partially so the path exists: the room TV
  page is a receiver from day one, one display-control API, a "room busy" priority hold, a reserved
  casting service, and the network ask covers it. The forwarder, login, TV picker and other TVs are not
  built. Whether the media PC relays to the building's TVs (README) or a dedicated server does (repo
  casting plan) stays open.
- **Code:** the media-room/ folder of the soundbooth repo; this context pack lives at media-room/docs/context/;
  the repo-side build plan is media-room/docs/kiosk-plan.md (hardware gates G1–G3, deployment steps).
- **Build order (proposal):** M0, M2, M3 widened to 1–3-mic audio (conversation audio plus Record my voice:
  the recorder is the same code), then M5 (conversation video, add media), M4 (media video), M6. Gets
  podcasting, leadership's interest, first.
- **Added to hardware (proposal):** a small UPS for the media PC and mixer; a card reader.
- **Out of date now:** development plan M1, its milestone order and its repository section; wizard design
  Pilot A and its build order; README "Open conflict" and "Pilot" lines.
```

## What the booth already settles or teaches

1. **Sermon podcast is built at the booth** (decided 2026-12-15: it stays there and M1 is dropped), so the media room reuses its pieces instead of
   building M1.
2. **Booth lessons about Linux and USB audio** that apply to the media PC, each tested by a gate below:
   - PreSonus over USB on this kernel: autosuspend and bridge restarts silence it, and can freeze the PC.
   - Capturing PreSonus channels through PipeWire read all zeros; raw ALSA (`hw:N,0`, all channels) works.
   - USB bandwidth: a multichannel interface and a video capture device on one controller can starve each
     other. Phase 1 has both (mixer + C1's capture dongle).
   - Display outputs must be pinned by connector name; a TV switched off must not move other windows.
3. **Same platform as the booth:** Ubuntu 26.04 + Sway, Python 3.14, FastAPI (pinned), whisper.cpp,
   Vivaldi app windows, systemd user units, Tailscale. Scripts and know-how carry over.

## Code layout and repo rules

Code lives in this folder (`media-room/`), per `../AGENTS.md`: it installs and runs without the booth's
files; shared code is copied in on purpose (note the source) or moved to a shared package both install.
If it ever needs its own repo, `git subtree split --prefix=media-room` keeps its history.

```
media-room/
  AGENTS.md         rules for this folder (from the export)
  SYSTEM-STATE.md   truth about the media PC once it exists (hardware, outputs, devices, services)
  app/              FastAPI app: screens (HTML + htmx), project file, storyboard, TV page, script view, API
  jobs/             job steps: ingest, sync, cleanup, transcript, render, check, package, deliver
  recorder/         ALSA multichannel capture to chunked files; level meters
  recipes/          ffmpeg / MLT templates (cards, transitions, loudness, fridge-hum filter)
  health/           checks shared by the status light, admin screen and digest
  devices/          mixer, camera, capture, display, clicker detection (udev rules too)
  cast/             reserved: casting service (README with the interface only)
  deploy/           setup script, systemd units (`mediaroom-*`), Sway kiosk session, release/rollback, bench.sh
  tests/            unit, render, fault-injection; small sample media
  docs/             this plan, runbooks, context/ (snapshots, don't edit)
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

## Casting: plumbed, not built

The README has the media PC as the casting relay; the repo casting plan has a dedicated server. That stays
open. Either way the kiosk is built so casting can be added without rework:

1. **The room TV page is a receiver from day one.** `/tv` is one page whose state the server sets over a
   push channel (server-sent events): idle, narration view (slide, record light, timer, what's next),
   playback, recording monitor, remote guest, and `cast` (play a WebRTC stream the server names). In M2
   the `cast` state plays only a test stream.
2. **One display-control API** (`POST /api/displays/{id}/show` with a state and a source). The wizard's own
   screens drive the TV through it, so a casting service later calls the same thing. Displays come from a
   config list: the room TV now; other TVs later as remote receivers.
3. **One "room busy" hold with priorities:** recording, then a live cast, then production jobs. Jobs pause
   for either of the first two. A cast can't take the room TV during a take unless the take is recording
   that cast. (The wizard design already says casting takes priority over production jobs.)
4. **`cast/` is reserved** as its own service (`mediaroom-cast`, installed, disabled) with a README that
   fixes the interface above. The forwarder (LiveKit or mediasoup), login and room codes, the TV picker,
   multi-TV and the file library stay unbuilt.
5. **The network ask covers it** (G3): a TLS hostname for the media PC, Wi-Fi devices able to reach it
   (QR upload and the script view need that anyway), and the UDP port range WebRTC would use, written down
   but not opened.
6. **The hardware is tested for it** (G2): one browser-to-browser screen share shown on the TV output.
7. **A health check slot** for casting reports "not enabled".

Building it later: add the forwarder in `cast/`, enable the unit, open the ports, run the casting plan's
receiver tests. The wizard's screens, jobs and TV page don't change. The laptop hookup at the table
(HDMI cable to the media PC's capture) stays the wired fallback.

## Part 1: hardware deployment

### The room (from the render brief; storage room, Option B)

Right trapezoid about 19'1" × 12'6", 7'3" drop ceiling, carpet. Set on the set wall, guests facing the
kitchen wall. What the media PC connects to, and where:

| Thing | Where | Connects to the media PC by |
|---|---|---|
| Media PC + kiosk monitor, keyboard | Kiosk desk, kitchen wall, toward the back corner | (itself); kitchen-wall outlet |
| Room TV, 55"–65", tilting mount | Kitchen wall, centered across from the set (y ≈ 6'8") | HDMI, second display output (short run) |
| Camera C1 (camcorder, clean HDMI) | Kitchen wall just above the TV, ≈ 5'4" | HDMI → USB capture dongle (Phase 1) |
| Mixer (PreSonus or P4next), 3 dynamic mics on arms; condenser in VO mode | Table / set, x ≈ 14'7" | USB, run along the back-wall baseboard |
| Laptop hookup (HDMI + power) | On the table | HDMI along the same baseboard run → capture |
| Handheld clicker (start, next, pause, retake) | Table | USB RF receiver on the media PC |
| Script tablet + silent Bluetooth pedal | VO mic stand | Wi-Fi: browser on the script-view page (pedal pairs with the tablet) |
| C2, C3 (Phase 2) | Ceiling-grid tees | ATEM Mini Pro ISO records them; files ingested later |
| NAS, internet | Unknown in this room | **Ethernet drop: to confirm** (G3) |

Power: recorder and computer on one strip (ground-loop hum); light cords apart from mic cables. Whether the
back wall has an outlet is still unknown; the baseboard run assumes the set gear is powered from there or
from a cord cover across the walkway (render brief).

The kitchen fridge puts a 58 Hz tone (116 Hz harmonic) on recordings when it runs. Auphonic's hum
reduction handles it; the local fallback recipe is an 80–100 Hz high-pass plus a 116 Hz notch.

### Phases (from the log, 2026-11-30; budget sheet is the source for costs)

- **Pilot (6 months, $0–200):** on-hand gear. Starts with the demo. The old Linux laptop is the pilot kiosk.
- **Phase 1 ($1,477–2,186, held to $2,000):** gobos and door seals, mic arms, headphones, media PC with
  kiosk monitor, keyboard and clicker, TV wall mount and laptop hookup, script tablet mount and pedal,
  camera C1 with capture, 2-light kit.
- **Phase 2 ($1,065–1,359):** ATEM Mini Pro ISO, C2 and C3, ceiling mounts, HDMI runs, SSD.
- **Optional:** P4next, Display Cast Pro, church-owned tablet, grid clamps.
- **Proposed additions** (this plan; add to the sheet if accepted): small UPS (~$60–90) so a power cut
  mid-take is a non-event; card reader (~$15) for camera cards and USB sticks.

### Gates: test before buying

**G1: the mixer on Ubuntu** (extends the demo plan's Test B; run it right after Test A).
1. Write down the model on the front panel.
2. On Ubuntu 26.04 (the old Linux laptop, or a live USB on a media PC candidate): `arecord -l`, then
   `cat /proc/asound/cardN/stream0`: capture channels and rates.
3. Record 60 s from **raw ALSA**, all channels:
   `ffmpeg -f alsa -channels N -sample_rate 48000 -i hw:N,0 -c:a pcm_s24le test.wav`.
   Test A's script (names in turn, fader down, mute). Split per channel: each person loudest on their own
   track? Do fader, EQ, mute change the recorded track?
4. Record the same through PipeWire and compare. If PipeWire gives zeros (as the 32SX did), the recorder
   uses raw ALSA. Expect that.
5. Phantom power on the fourth input for the VO condenser.
6. Soak: 2 hours with USB autosuspend off for the device (udev rule, as on the booth); `dmesg` for USB
   resets, the file for dropouts.

**Pass:** one track per mic for 3 mics (+ the condenser), 48 kHz, 2 h clean, and tape-marked gains a
volunteer can leave alone. **Fail** (or too complex for volunteers, per the log): the P4next, bought where
returns are easy, then G1 again.

**G2: the media PC** (one script, `deploy/bench.sh`, on the old Windows PC via live USB first, the N150
only if that fails). Criteria from the log: fan noise, two display outputs, USB for the mixer and capture,
RAM, GPU for whisper and a local model.
- Both outputs at 1080p at once (kiosk monitor + TV); hotplug the TV and check nothing else moves.
- Mixer and C1's capture dongle **recording at the same time** for 30 min, on separate USB controllers
  (`lsusb -t`); no dropouts on either.
- whisper.cpp `small.en` on a 30-minute file. Target: well under 30 min (for scale, the booth's Ryzen
  3600X does a whole service recording in ~6 min at nice 15). Note whether a GPU helps.
- ffmpeg: a 10-minute 1080p30 render with crossfades and title cards, x264 and VAAPI if present.
- Recording while transcribing: recorder at high priority, jobs at nice 15; no dropouts.
- A local model for write-ups: tokens/s on a small instruct model, only to decide the AI route.
- Casting smoke test: a laptop shares its screen in a browser to a test page on the box (direct WebRTC,
  no forwarder), shown on the TV output at 1080p; note delay and CPU.
- **Fan noise:** phone sound meter at the back seat, idle and under whisper load, against the room's
  noise floor. Audible on a recording = fail, or the box moves away from the set.

**Decision rule:** the Windows PC wins if it passes (free, strong CPU). Ubuntu replaces Windows only
**after** the demo, which records on it.

**G3: the network** (one conversation with the IT manager): Ethernet drop in the storage room (or a run);
fixed address; NAS share with its own account; outbound HTTPS (Auphonic, AI); Tailscale for remote admin
(as the booth); phones and tablets on church Wi-Fi reaching the media PC (QR upload, script view, phone
preview); a TLS hostname and the WebRTC UDP range for casting later.

### The build (once G1–G3 pass)

1. **Bench build** off-site (Joel's desk): Ubuntu 26.04, user `mediaroom`, autologin into Sway,
   `deploy/setup.sh` (idempotent; modelled on the repo's `replicability/provision/install.sh`).
2. **Displays:** kiosk monitor and TV pinned by connector name. Kiosk browser full-screen on the monitor and
   always holding focus (the clicker's keys go to the focused window); a second, never-focused browser
   window on the TV showing `/tv`.
3. **Devices:** udev rules for the mixer (autosuspend off, stable name), capture dongle, clicker; card
   reader automount to a known path. The recorder names the mixer by ALSA card **name**, never number.
4. **Power:** BIOS "power on after AC loss"; UPS with USB signalling (`nut` closes the take, then shuts
   down on low battery). Test by pulling the plug mid-take.
5. **Services** (systemd user units, restart on failure): `mediaroom-web`, `mediaroom-worker`,
   `mediaroom-recorder`, `mediaroom-health.timer`, `mediaroom-backup.timer` (nightly SQLite + config to
   the NAS), `mediaroom-cast` (installed, disabled).
6. **Remote and alerts:** Tailscale SSH. Alerts to Joel with the booth's Pushover/Telegram sender pattern
   (copied, own config); volunteers get email (preview link, approval); daily digest by email.
7. **Updates:** releases are git tags; setup installs one into `~/media-room/releases/<tag>` and flips a
   `current` symlink; rollback flips it back. Only from the admin screen, only when idle, self-test after,
   automatic rollback on failure. Ubuntu security updates unattended; major upgrades after a bench test.
8. **Install in the room:** mount, wire, label every cable and port, photograph, and write
   `SYSTEM-STATE.md` from what is really there.
9. **Rebuild drill** before launch: wipe, rebuild from the repo + NAS backup, time it. The second
   maintainer does it.

## Part 2: the app

### Architecture (same pattern as the booth dashboard)

- **FastAPI** (pinned, venv) with server-rendered HTML and htmx; works on the kiosk, the TV, tablets, phones.
- **SQLite (WAL)**: projects and a job table. Each job step is idempotent and records its state, so a
  restart resumes from the last finished step.
- **Recorder**, its own service: raw ALSA → ffmpeg segment muxer writing short FLAC chunks of all
  channels to local disk (**chunk length not decided**: see "Still open"; don't build it until Joel answers); per-mic WAVs split out afterward; ingest copies raw files to the NAS before
  anything else. A crash or power cut loses at most the current chunk, so the chunk length is the loss limit. Level meters come from the same
  process over a local socket, so the web app never opens the audio device. C1 is recorded alongside from
  the capture dongle (Phase 1).
- **Worker** runs job steps at nice 15 and pauses under the "room busy" hold.
- **Displays:** the TV receiver page, the display-control API, and the script view for tablets.
- **Health:** one JSON check run, cached and shared by every screen (the booth's `/api/health` lesson),
  feeding the status light, admin screen and digest.
- **AI** behind one interface: write-ups and edits from the fixed list only, structured output, no file or
  publishing access. Church API key with a spending limit, or a local model if G2 shows headroom.
- **Deliver:** one step per destination; Subsplash package first.

### Reuse from the booth (copy, don't import)

| Booth piece | Media room use |
|---|---|
| `replicability/provision/install-whisper-cpp.sh` | Transcripts (local; Auphonic's as an option) |
| `podcast-render.py` loudness + intro attach | Audio renders |
| `podcast-prep.py` silence and start/end logic | Auto-trim of take heads and tails |
| `widget-podcast.js` wavesurfer editor | A trim view, if ever needed |
| `dashboard/backend/app/health.py` cache; `auth.py` PIN login | Health cache; admin screen login |
| `soundbooth-health.sh --json` | Pattern for the checks |
| `booth-notify.sh` spool + dedupe | Alerts to Joel |
| Sway config and app-window launchers | Kiosk session |

### Build order (development plan milestones; this order and M3's wider scope are a proposal in the log)

| Milestone | Delivers | Done when | Needs |
|---|---|---|---|
| **Demo** | No software (demo plan) | Leadership hears an episode + raw vs cleaned | Test A |
| **M0 Foundations** | Skeleton, setup script, job runner, project file schema, health framework, structured logs, CI (unit tests); MLT vs editly trial | A job killed mid-run resumes; a fresh install builds with one command | Nothing (can start now, on the old Linux laptop) |
| ~~M1 Sermon pipeline~~ | Dropped: built at the booth | | |
| **M2 Kiosk shell + diagnostics** | Sway kiosk, home screen (one tile live), status light, room check, admin screen (PIN), self-test, send-diagnostics; TV receiver page, display API, busy hold (test stream) | Unplugging the mixer, a camera, the network or the TV shows the right plain message within 10 s and clears on replug | G1, G2 |
| **M3 Record audio (1–3 mics)** | Recorder, names per seat, level check, clicker, script view, record/retake, ingest, Auphonic multitrack (ffmpeg fallback), transcript, write-up, consent, phone preview, approve, Subsplash package | Three volunteers finish a 3-person audio conversation and a solo voiceover without help; a power cut mid-take loses no more than the agreed limit (open: seconds or up to 1 minute) | M2 |
| **M5 Conversation video + Add media** | C1 recording, camera sync to the mixer (cross-correlation, clap as backup), titles and lower thirds, MP4, media inserts on the storyboard | A 3-person, 30-minute session goes from record to approved with no touch from Joel | M3 |
| **M4 Media video** | QR upload, sorting, title cards, storyboard, render, Canva door | Three volunteers finish a 3–5 minute video; the render opens in Shotcut | M3 |
| **M6 Performance + multi-camera** | ATEM ISO ingest, auto camera switching | Camera cuts judged watchable on three sessions | Phase 2 |

### Developing on the booth PC

The repo lives on the booth PC, which runs live services. Writing code and unit tests here is fine any
time. Heavy tests (renders, whisper) run on the old Linux laptop or the bench box, or on the booth only
off-hours (never Sun 07–13, Wed 17–21, never while the relay is live). Hardware tests only on the media PC.
Never change booth services or configs for media room work.

## Still open (from `../AGENTS.md` and the log, with this plan's recommendation)

| Decision | Recommendation | Decided by |
|---|---|---|
| Media PC | Old Windows PC if quiet and stable, else N150 | G2 |
| Mixer | PreSonus if it gives per-mic tracks on raw ALSA and volunteers can leave it alone; else P4next | G1 |
| Render engine | MLT (opens in Shotcut); editly if MLT stalls | M0 trial |
| AI route | Church API key with a spending cap | Church; cost measured in M3 |
| Casting server | Media PC (README) or dedicated (repo casting plan); plumbing works for both | After M3 and the casting receiver test |
| Build order | M0, M2, M3 (1–3 mics), M5, M4, M6 (proposal in the log) | Joel |
| How much of a take a power cut may lose | Not decided (log, 2026-12-15 later): the development plan says the last few seconds, this plan had 1 minute. Sets the recorder's chunk length; nothing is built until Joel answers. A UPS makes it rare either way | Joel |
| UPS, card reader | Add to the Phase 1 sheet (proposal in the log) | Joel |
| Second maintainer | Does the rebuild drill before launch | Joel |

## Next steps

1. Demo mixer **Test A** (Windows) and, the same day, **G1** on the old Linux laptop. Record the model.
2. Demo date and audience (still open in the demo plan).
3. **M0** in this folder: skeleton, setup script, job runner with the resume test, CI, on the old laptop.
4. **G2** on the old Windows PC after the demo; buy the N150 only if it fails.
5. **G3** with the IT manager, starting with whether the storage room has an Ethernet drop.
6. Joel: decide how much of a take a power cut may lose (sets the recorder's chunk length, needed in M3).
