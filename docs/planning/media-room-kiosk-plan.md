# Media room kiosk: hardware deployment and app plan

Status: **planning** (started 2026-12-15). Nothing bought, nothing built. This doc turns the design work
done in Claude into a build plan for this repo. It does not repeat that work; it links to it, records
what has changed since, and decides what the earlier docs left open.

## Sources (Claude docs, owner-only links)

| Doc | Holds | Date |
|---|---|---|
| [Church Media Room: Planning Doc](https://claude.ai/artifact/HQTgSCcBkTUF2mTMZgHoaN) | Purpose, use cases, room, equipment, budget, media computer, casting gateway | 2026-11-19 |
| [Media Room Production Wizard: Design](https://claude.ai/artifact/PLPRRbuWfJUPxU3d1ooMf1) | The five tiles, three routes, storyboard, eight wizard steps, pipeline, approval | 2026-12-02 |
| [Media Room Wizard: Development Plan](https://claude.ai/artifact/AEE8xAUjGhWgZUHYMwqjcf) | Principles, milestones M0–M6, failure table, stack, testing, deploy, diagnostics | 2026-12-02 |
| [Media Room Kiosk: Screen Mockups](https://claude.ai/artifact/Wn6gR67HVWrZaihXge2yCD) | Home, Storyboard, Diagnostics screens (1280×720, touch-sized) | 2026-12-03 |
| [Media room podcast demo](https://claude.ai/artifact/AMAzppdoVNNT6QZ6EzmmLY) | Demo before any software: gear, run card, mixer test | 2026-12-15 |
| Cost Estimate (Sheets), Acoustic Conversion Plan, Ministry Council Brief, Phase Concepts | Budget, room treatment, leadership pitch | Nov 2026 |
| `docs/planning/shared-tv-casting-plan.md` (this repo) | Casting to the church's TVs; the media room box was proposed as its server | 2026-11-15 |

The development plan's principles hold unchanged: never lose a recording, every job can resume, fail soft
then tell someone, check before starting, rebuildable from the repo, small and boring.

## What has changed since those docs

1. **The sermon podcast pilot is done, at the booth.** Dev plan M1 ("Pilot A, sermon pipeline") was built
   as a booth feature instead (SYSTEM-STATE "Sermon podcast"; `docs/planning/sermon-podcast-wizard.md`):
   whisper.cpp transcripts, start/end detection, intro attach, −16 LUFS MP3, a wizard panel on Super+P.
   It publishes to **Spotify for Creators** and does not use Auphonic. So M1 drops out of the kiosk plan;
   the kiosk reuses its pieces (below). Media room output still goes to Subsplash (see "Decision: publishing").
2. **Leadership (Dec 9) is most interested in podcasting.** The round-table conversation moves ahead of
   "Record my voice" and the media video in the build order.
3. **The demo comes first and needs no software** (run card, Windows PC with PreSonus Capture, DJI Osmo
   Action + iPhone SE). Its mixer test also answers the kiosk's biggest hardware question.
4. **The booth has taught us things about Linux and USB audio** that apply directly to the kiosk:
   - PreSonus over USB on this kernel: autosuspend and bridge restarts silence it, and can freeze the PC.
   - Capturing PreSonus channels through PipeWire read all zeros; raw ALSA (`hw:N,0`, all channels) works.
   - USB bandwidth: a multichannel interface and a video capture device on one bus can starve each other.
   - Display outputs must be pinned by connector name, and hotplug (a TV switched off) must be handled.
   The hardware gates below test each of these before money is spent.
5. **The booth runs Ubuntu 26.04 + Sway, Python 3.14, FastAPI, whisper.cpp, Vivaldi app windows**, all
   rebuilt from this repo. The kiosk should match, so scripts, packages and know-how carry over.

## Decision: where the code lives

**In this repo, as a top-level `mediaroom/` directory**, like `dashboard/`. Reasons: one place for the
shared knowledge files, the booth's reusable pieces are a relative path away, and one maintainer. Rules
that keep a later split cheap:

- `mediaroom/` imports nothing from `dashboard/` or `audio-routing/` at run time. Code worth sharing is
  **copied in deliberately** (with a note of where it came from) or moved to a small `shared/` package
  that both install. No reaching across directories.
- The kiosk gets its own knowledge files: `mediaroom/SYSTEM-STATE.md` (truth about the kiosk box) and a
  section in the top `STATUS.md`. The booth's SYSTEM-STATE stays about the booth.
- The kiosk's setup script installs from `mediaroom/` (plus `shared/`) only.
- If it ever needs its own repo (a second maintainer, church-owned GitHub org, different access rules):
  `git subtree split --prefix=mediaroom` keeps its history.

Proposed layout (from the dev plan, adjusted):

```
mediaroom/
  SYSTEM-STATE.md   truth about the kiosk box (hardware, outputs, devices, services)
  app/              FastAPI app: screens (HTML + htmx), project file, storyboard, API
  jobs/             job steps: ingest, sync, cleanup, transcript, render, package, deliver
  recorder/         ALSA multichannel capture to chunked files; level meters
  recipes/          ffmpeg / MLT templates (cards, transitions, loudness)
  health/           checks shared by the status light, admin screen and digest
  devices/          mixer, camera, display detection (udev rules too)
  cast/             reserved: casting service (README with the interface only; see "Decision: casting")
  deploy/           setup script, systemd units, Sway kiosk session, release/rollback
  tests/            unit, render, fault-injection; small sample media
  docs/             runbooks; volunteer pages go in portal/content/media-room-*.md
```

## Decision: publishing (Joel, 2026-12-15)

| Content | Destination | How |
|---|---|---|
| Sunday sermon podcast | **Spotify for Creators** (the church's show) | Booth wizard, manual upload; unchanged |
| Everything from the media room, **podcasts included** | **Subsplash** | On approval the wizard builds a package (media file, title, description, thumbnail, transcript); designated admins upload it by hand |

This leaves the church with two podcast destinations. Putting media room podcasts on the church's Spotify
account would mean rebuilding that show as an RSS target, which isn't worth doing now. To keep the option
cheap, the wizard's package is destination-neutral: the media file plus one metadata file (JSON) that a
Subsplash upload, an RSS feed or a Spotify upload can all be filled from, and the Subsplash step is one
"deliver" job step that can be swapped without touching the rest. Revisit if media room podcasts need to
appear in the same show as the sermons, or if Subsplash's podcast distribution falls short.

## Decision: casting is plumbed, not built

Live casting (a laptop to the room TV and to TVs around the building, `docs/planning/shared-tv-casting-plan.md`)
isn't needed yet. The kiosk is built so it can be added without rework:

1. **The room TV page is a receiver from day one.** `/tv` is one page whose state the server sets over a
   push channel (server-sent events): idle, playback, teleprompter, remote guest, and `cast` (play a
   WebRTC stream the server names). In K1 the `cast` state plays only a test stream.
2. **One display-control API** (`POST /api/displays/{id}/show` with a state and a source). The kiosk's own
   screens use it to drive the TV, so a casting service later calls the same thing. Displays come from a
   config list: the room TV now; TVs around the building join later as remote receivers.
3. **One "room busy" hold with priorities:** recording, then a live cast, then production jobs. The worker
   pauses for either of the first two. A cast can't take the room TV during a take unless the take is
   recording that cast ("Cast from my laptop").
4. **`mediaroom/cast/` is reserved** as its own service (`mediaroom-cast`, installed but disabled) with a
   README that fixes the interface above. The forwarder (LiveKit or mediasoup), login and room codes, the
   TV picker, multi-TV and the file library stay unbuilt.
5. **The network ask covers casting now** (G3): a TLS hostname for the box, phones and laptops on church
   Wi-Fi able to reach it (QR upload needs this anyway), and the UDP port range WebRTC would use, written
   down even if it isn't opened yet.
6. **The hardware is tested for it** (G2): one browser-to-browser screen share to the box's TV output.
7. **A health-check slot** for casting exists and reports "not enabled".

Building casting later: add the forwarder in `mediaroom/cast/`, enable the unit, open the ports, and run
the casting plan's receiver tests (Display Cast Pro web mode or another receiver per TV). The kiosk's
screens, job runner and TV page don't change.

## Part 1: hardware deployment

### What the room needs (Phase 1, from the planning doc)

| Role | Item | Status / decision |
|---|---|---|
| Kiosk computer | Intel N150 mini PC (16 GB / 512 GB) **or** the old Windows PC wiped to Ubuntu | Gate G2 decides |
| Audio in | PreSonus portable mixer (AR-series?, model unknown) **or** Zoom PodTrak P4next | Gate G1 decides |
| Mics, stands, headphones | 3 dynamic mics, 3–4 closed-back headphones | Buy after G1 (count depends on inputs) |
| Kiosk screen | Touch monitor ~22–24", 1920×1080 (mockups are touch-sized) | Touch is new; see G2 |
| Room TV | Second output: review, teleprompter, remote guest, casts (receiver page from day one) | On hand (unused room TV) |
| Cameras (Phase 1) | DJI Osmo Action + iPhone SE, files ingested after the take | Settled Dec 15 for the demo |
| Laptop capture | USB HDMI capture dongle | Only for "plug in my laptop"; defer |
| Card reader / USB | For camera cards and USB sticks | Add (~$15) |
| **UPS** | Small line-interactive UPS (~$60–90) for the PC and the audio interface | **Add to budget**: makes "power cut mid-take" a non-event instead of a recovery path |
| Network | Wired Ethernet, fixed address, NAS reachable | IT manager (gate G3) |
| Phase 2 | ATEM Mini Pro ISO, 2 lights, cameras | Unchanged; not in this plan's scope |

### Gates: test before buying

Each gate is a short test with a pass/fail line. Nothing in its row is bought until it passes.

**G1: the mixer on Ubuntu** (extends the demo doc's Test B; do it right after Test A).
1. Write down the model on the front panel.
2. Plug it into an Ubuntu 26.04 machine (the Linux laptop, or a live USB on the candidate kiosk box).
   `arecord -l`, then `cat /proc/asound/cardN/stream0`: how many capture channels, what rates.
3. Record 60 s from **raw ALSA**, all channels:
   `ffmpeg -f alsa -channels N -sample_rate 48000 -i hw:N,0 -c:a pcm_s24le test.wav`.
   Same speaking script as Test A (names in turn, fader down, mute). Split per channel, check each person
   is loudest on their own track, and note whether the fader/mute change the recorded track.
4. Also record through PipeWire (`pw-record` or Audacity) and compare. If PipeWire gives zeros or garbage
   (as the 32SX did), the recorder uses raw ALSA. Expect that.
5. Soak: record 2 hours with USB autosuspend **off** for that device (udev rule, as on the booth) and check
   `dmesg` for USB resets and the file for dropouts.
**Pass:** separate tracks for at least 3 mics, 48 kHz, 2 h with no reset or dropout. **Fail:** P4next
(4 mics, own card recording as backup; G1 again on it, from a store with easy returns).

**G2: the kiosk computer** (run the same script on both candidates; `mediaroom/deploy/bench.sh`, to write).
- Boots Ubuntu 26.04 from a live USB; Wi-Fi/Ethernet, both display outputs at 1080p at once.
- whisper.cpp `small.en` on a 30-minute file: time it (for scale, the booth's Ryzen 3600X transcribes a whole
  service recording in ~6 min at nice 15).
  Target: under 30 min for a 30-min recording, so a session is transcribed before the creator gets home.
- ffmpeg: a 10-minute 1080p30 render with crossfades and title cards, software x264 and VAAPI if present.
- Recording while transcribing: G1's recorder runs while whisper uses every core; no dropouts (recorder at
  realtime priority / nice −10, jobs at nice 15, as on the booth).
- **Fan noise in the room:** phone sound meter at the mic position, idle and under the whisper load, against
  the room's noise floor. A box you can hear on the recording fails, or goes in a cabinet / another room.
- USB: mixer and card reader on separate root ports (`lsusb -t`); no shared bus with a capture device.
- Casting smoke test: a laptop shares its screen in a browser to a test page on the box (direct WebRTC, no
  forwarder), shown on the TV output at 1080p. Note the delay and the box's CPU. Proves the box and its
  browser can be a receiver; nothing more is built for casting.
**Decision rule:** the old Windows PC wins if it passes (it is free and faster); the N150 wins if the
PC is loud or flaky. Either way, Ubuntu replaces Windows only **after** the demo (the demo records on it).

**G3: the network** (one conversation with the IT manager, using the planning doc's "managed" list).
Fixed address, wired port in the room, NAS share for the kiosk with its own account, outbound HTTPS for
Auphonic/AI, Tailscale for Joel's remote access (as the booth), and whether phones on church Wi-Fi may
reach the kiosk page (needed for QR upload and phone preview). For casting later, ask now: a TLS hostname
for the box, and agreement on the UDP port range WebRTC would use (documented, opened only when casting is
built).

### The build (once G1–G3 pass)

1. **Bench build** on Joel's desk, not in the room: Ubuntu 26.04, user `mediaroom` with autologin into
   Sway, `mediaroom/deploy/setup.sh` (idempotent; modelled on `replicability/provision/install.sh`).
2. **Displays:** kiosk screen and room TV pinned by connector name in the Sway config. Kiosk browser
   full-screen on the touch screen; a second browser window on the TV showing `/tv`, the receiver page
   (idle card, playback, teleprompter, cast). The TV switched off or unplugged must not move the kiosk window; the health check notices.
3. **Devices:** udev rules for the mixer (autosuspend off, stable name), card reader automount to a known
   path. The recorder refers to the mixer by its ALSA card **name**, never the number.
4. **Power:** BIOS "power on after AC loss", UPS with USB signalling (`nut` shuts down cleanly on low battery
   after closing the take). Test by pulling the plug mid-take.
5. **Services:** systemd user units with restart-on-failure: `mediaroom-web`, `mediaroom-worker`,
   `mediaroom-recorder`, `mediaroom-health.timer`, `mediaroom-backup.timer` (nightly SQLite + config to NAS);
   `mediaroom-cast` installed but disabled.
6. **Remote:** Tailscale SSH (as the booth). Alerts to Joel via the booth's Pushover/Telegram sender pattern
   (copied, own config file); volunteers get email (preview link, approval).
7. **Updates:** releases are git tags; the setup script installs one into `~/mediaroom/releases/<tag>` and
   flips a `current` symlink; rollback = flip it back. Updates only from the admin screen, only when idle,
   self-test after, automatic rollback on failure. Ubuntu security updates unattended; no major upgrades
   without a bench test.
8. **Move into the room**, wire it, label every cable and port (as `docs/booth-capture-day.md` did), take
   photos, and write `mediaroom/SYSTEM-STATE.md` from what is really there.
9. **Rebuild drill** before launch: wipe the SSD (or a spare), rebuild from the repo + NAS backup, time it.

## Part 2: the app

### Architecture (same pattern as the booth dashboard)

- **FastAPI** (pinned versions, venv, like `dashboard/backend`) serving server-rendered HTML with htmx;
  little JavaScript, works on the kiosk, the TV page and phones.
- **SQLite (WAL)** holds projects and a job table. Each job step is idempotent and records its state, so a
  restart resumes from the last finished step.
- **Recorder** is its own service, separate from the web app: raw ALSA → ffmpeg segment muxer writing
  1-minute chunks (FLAC) of all channels to local disk; per-mic WAVs are split out afterward. A crash or
  power cut loses at most the current chunk. Level meters come from the same process (peak per channel
  over a local socket), so the web app never opens the audio device.
- **Worker** runs job steps at nice 15 and pauses under the "room busy" hold (a take, or later a cast).
- **Displays:** the TV receiver page and the display-control API (see "Decision: casting").
- **Deliver** is one job step per destination; Subsplash package first (see "Decision: publishing").
- **Health** module: one JSON check run, cached (the booth's `/api/health` lesson: one run shared by every
  screen, not one per poller), feeds the status light, admin screen and daily digest.
- **AI** behind one interface: write-ups and change-request operations only, structured output, no file or
  publishing access. Church API key with a spending limit (local model only if G2 shows headroom).

### Reuse from the booth (copy, don't import)

| Booth piece | Kiosk use |
|---|---|
| `replicability/provision/install-whisper-cpp.sh` | Transcripts (local; Auphonic's as an option) |
| `podcast-render.py` loudness + intro attach | Audio renders, the "Record my voice" route |
| `podcast-prep.py` start/end and silence logic | Auto-trim of takes (head/tail) |
| `widget-podcast.js` wavesurfer editor | Trim screen, if a volunteer ever needs one |
| `dashboard/backend/app/health.py` cache | Health cache |
| `booth-notify.sh` spool + dedupe | Alerts to Joel |
| Sway kiosk session, Vivaldi `--app` windows | Kiosk shell |

### Build order (replaces dev plan M0–M6; each ends in a tagged release and a test that passes)

| Step | Delivers | Done when | Needs |
|---|---|---|---|
| **Demo** | No software (demo doc) | Leadership hears an episode + raw-vs-cleaned | G1 Test A |
| **K0 Foundations** | `mediaroom/` skeleton, setup script, job runner, project file schema, health framework, structured logs, CI (GitHub Actions: unit tests) | A job killed mid-run resumes; a fresh install builds with one command | none (can start now) |
| **K1 Kiosk shell + room check** | Sway kiosk, home screen (tiles disabled except one), status light, room check, admin screen (PIN), send-diagnostics, TV receiver page + display-control API + "room busy" hold (cast state plays a test stream) | Unplugging the mixer, network or TV shows the right plain message within 10 s and clears on replug | G1, G2 |
| **K2 Record audio (1–4 mics)** | Recorder, names per seat, level check, record/stop, ingest to NAS, Auphonic multitrack (ffmpeg fallback), transcript, write-up, phone preview, approve, deliver | Three volunteers finish a 3-person audio conversation and a solo voiceover without help; power cut mid-take loses ≤ 1 minute | K1 |
| **K3 Conversation with video** | Camera file ingest (card / USB), sync to the mixer by audio cross-correlation (clap as backup), simple camera switching from per-mic levels, title + lower thirds, MP4 | A 3-person, 30-minute session goes from record to approved with no touch from Joel | K2 |
| **K4 Media video** | Upload by QR, sorting, title cards, storyboard, MLT render, Canva door | Three volunteers finish a 3–5 minute video; render opens in Shotcut | K2 |
| **K5 Performance + multicam** | ATEM ISO ingest, auto switching | Phase 2 hardware funded | Phase 2 |

K2 covers both "Have a conversation" (audio) and "Record my voice": the recorder is the same code for one
mic or four, so building them together costs little and gets podcasting (leadership's interest) first.

### Development and testing on a live booth

The repo lives on the booth PC, which is live on Sundays and Wednesdays. So:
- Code and unit tests can be written here any time; **heavy tests (renders, whisper) run on the bench box**
  once it exists, or on the booth only off-hours (never Sun 07–13, Wed 17–21, never while the relay is live).
- Hardware tests (unplug the mixer, cut power) only on the kiosk box.
- Fault-injection, render and soak tests per the dev plan, before each step is called done.

## Open decisions (with a recommendation)

| Decision | Recommendation | Decided by |
|---|---|---|
| Repo | `mediaroom/` in this repo (above) | Joel, 2026-12-15 ("happy to keep it rolled in") |
| Kiosk computer | Old Windows PC if quiet and stable, else N150 | G2 |
| Audio interface | PreSonus if it gives per-mic tracks on raw ALSA, else P4next | G1 |
| Touch screen vs mouse | Touch (the mockups assume it); a mouse works as backup | Price; one test with a volunteer |
| Publish target | **Decided:** media room → Subsplash (podcasts too); sermons stay on Spotify for Creators | Joel, 2026-12-15 |
| Render engine | MLT (opens in Shotcut); editly only if MLT stalls K4 | K4 one-day trial |
| AI route | Church API key with a spending cap | Church; cost measured in K2 |
| Casting | **Decided:** plumbed (receiver page, display API, busy hold, reserved service, network ask), not built | Joel, 2026-12-15 |
| Kiosk box as the building-wide casting server | Room TV yes; other TVs only after K2 works and the casting plan's receiver test passes | After K2 |
| Second maintainer | Someone reads the runbooks and does the rebuild drill before launch | Joel |

## Next steps

1. Run the demo's mixer **Test A** (Windows) and, the same day, **G1** on the Linux laptop. Write the model
   down in this doc.
2. Decide the demo date and audience (still open in the demo doc).
3. Start **K0** in `mediaroom/`: skeleton, setup script, job runner with the resume test, CI. No hardware needed.
4. Run **G2** on the old Windows PC with a live USB after the demo; buy the N150 only if it fails.
5. Book the IT conversation (**G3**).
6. Add the UPS and card reader to the cost estimate sheet.
