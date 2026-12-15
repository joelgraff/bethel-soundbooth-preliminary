# Sermon Podcast Wizard — Design Note (2026-12-08)

Goal: revive the weekly sermon podcast, which lapsed because Audacity
kept crashing. An operator finishes an episode a few minutes after the
service, and the trainee can run it without Joel. This is a booth
feature; the media room doesn't exist yet.

Episode format: the pastor's voiceover intro (two files, one per
pastor), then the sermon from its start to the end of the recording.
It publishes on the church's existing Spotify for Creators show.

Audio source:
- Primary: the PreSonus mixer recording, which the booth PC captures
  automatically. It shares the PC's clock with the FreeShow slide log.
- Fallback: the ATEM's video recording on its external drive; extract
  the audio track with ffmpeg. Its clock may not match the PC's.

Decisions:
- A wizard, not full automation. The system pre-fills its guesses and
  the operator confirms. Communion and special weeks are edited in the
  wizard, not handled by special rules.
- Its own Sway panel (Vivaldi), sized to FreeShow's position, since
  FreeShow isn't needed after the service. Not on the web dashboard,
  which isn't used day to day.
- The sermon is the last image-based PDF show in the FreeShow service.
  An announcement PDF can appear, but always earlier.
- Title: the text on page one of the sermon PDF (imported from a
  network location). Fallback: OCR of the first slide image.
- Pastor: not named on the slides, so the operator taps one of two
  intros. Maybe try PDF Author metadata later. No voice recognition.
- Upload stays manual in Spotify for Creators; no public upload API.

Wizard steps:
1. Source: today's mixer recording (ATEM file if there's none).
2. Sermon start: playhead at the suggested point; operator scrubs and
   marks the in-point.
3. End: defaults to the end of the recording.
4. Fades: default fade-in at the start, adjustable.
5. Intro: tap a pastor.
6. Title and description: title from the PDF, AI-drafted description,
   both editable.
7. Render and preview: play the intro-to-sermon transition, approve.

How the pieces fit:
- Trigger: the end of the livestream (stop-live-stream.sh), or the
  operator opening the panel.
- FreeShow listener logs slide changes with timestamps during service.
- Prep job after recording stops: whisper.cpp transcript; precomputed
  waveform (e.g. audiowaveform); suggested start = the sermon's first
  slide time, refined to the nearest pause or sentence start within a
  minute or two using word timings. Transcript-only for the ATEM
  fallback.
- Editor: wavesurfer.js (regions, timeline, envelope) or Peaks.js.
- Render: the browser sends only the decisions; ffmpeg cuts, fades,
  attaches the intro, normalizes to about -16 LUFS, exports MP3.
- Output: MP3 + title + description in a phone-reachable folder.

Fallbacks: no mixer file → use the ATEM recording. No PDF sermon show
or no slide log → transcript-only start suggestion, AI-drafted title,
episode flagged for review.

Open questions: answered in Phase 0 (below).

---

## Phase 0 findings (2026-12-13, read-only investigation after the service)

Nothing on the machine was changed. Checked after the stream ended (relay stopped 10:31:26).

### 1. The automatic PreSonus recording

- **What starts/stops it:** `stream-audio-follow.service` (`~/bin/stream-audio-follow.sh`) polls
  `ffmpeg-srt-relay.service` every 5 s. It starts `stream-audio-record.service` ~10 s after the relay goes
  active and stops it **120 s after the relay ends** (`STREAM_AUDIO_STOP_GRACE`). A hand-stop while live
  stays stopped for that stream. Crashes or USB drops are retried (back-off 5 s → 2 min).
- **Where and how it's named:** `~/Recordings/stream-audio/stream-audio-YYYY-MM-DD_HHMM.flac`, with HHMM =
  the start time on the PC clock. Stereo, 24-bit, 48 kHz FLAC of USB channels 33/34 (the stream mix, the same
  mix the livestream gets). From 2026-12-13 it also writes per-channel mono FLACs under
  `channels/<file name>/chNN.flac` (kept 28 days).
- **When it's finalized:** on stop, SIGTERM goes to the script only (`KillMode=mixed`). arecord exits, ffmpeg
  sees EOF and writes the FLAC totals, then `ExecStopPost` marks the state idle. "Done" signals: 
  `~/.local/state/soundbooth/stream-audio.json` shows `"recording": false`, the unit is inactive, and the
  journal says `Stopped stream-audio-record.service`. In a normal week the file is final at **relay stop + ~2 min**.
- **One service can produce several files.** A failed start (the board's `-71` refusal) or a USB drop starts a
  new file. Today: 09:23–09:25 failed (no files kept), the real file starts 09:27. The wizard has to list all of
  today's files, not assume one.
- **Clock:** the board's sample clock and the PC clock agree. Today: start 09:27:29, stop 10:33:23 = 3954 s
  wall clock vs **3953.25 s** of audio. 12-06: mtime − birth = 4328.2 s vs 4328.6 s. The file's **birth
  time** (`stat %W`, ext4) is a sub-second start anchor that also works for old files. `stream-audio.last`
  only keeps the latest file's start epoch. Phase 2 should write a sidecar with the exact start epoch.
- **The recording runs ~2 min past the end of the stream** (the stop grace). "End = end of recording" would
  include that 2 min of after-service room sound. Better default: **relay stop time** (from the journal),
  i.e. the recording's end minus ~120 s.
- Reliability: the board refused USB capture on 2026-11-22 (all service) and 2026-12-13 (first 4 min, fixed by
  a board power cycle). So the ATEM fallback is real and needed, not theory.

### 2. Sway panels and FreeShow's position

- DP-1 is 3440×1440; waybar takes the top 36 px. `sway-booth-layout.sh` tiles the `booth` workspace:
  **FreeShow 0,36 1640×1404** | Spotify 1640,36 860×1404 | widget column 2500,36 940×1404. Live geometry
  matches (`swaymsg -t get_tree`).
- FreeShow's main window is a **tile** (class `freeshow`, title `FreeShow`). Primary/Stage are on their own
  workspaces (DP-2/DP-3), so covering the main window doesn't affect the outputs.
- A ready-made mechanism already exists: **`sway-slot.sh`** gives DP-1 three slots. The LEFT slot
  (`0 36 1640 1404`) has FreeShow as its base and **web/terminal as floating overlays** that show/hide
  over it via the scratchpad. The wizard fits as one more left-slot overlay (`sway-slot.sh podcast`, a bar
  button / Super+key). FreeShow stays running underneath, and nothing in the tiled layout or its size check changes.
- Cockpit panels are Vivaldi `--app=` windows with their own profile and an X11 class
  (`start-widget-panel.sh`), loading `widget-<name>.html` from the dashboard backend (FastAPI on :8420,
  static files + `/api/*`). A `widget-podcast.html` + `/api/podcast/*` follows the same pattern. It's a
  separate panel, not a dashboard page, but served by the same backend (no new server). **Decision needed**
  (see the end of this note).

### 3. FreeShow API (FreeShow 1.6.1 AppImage; read from its bundled code)

- **Not enabled.** Settings → Connection → the API toggle is the `companion` key in `settings.json`, which
  is absent, so it's off. Only RemoteShow :5510 listens.
- When enabled: socket.io WebSocket **:5505**, REST **:5506** (`POST /` with `{"action": ...}`), OSC
  UDP :5505, all on **0.0.0.0 with no password**. That is the same exposure as ControlShow, which was turned
  off on 2026-11-17 for exactly that reason. ufw status needs sudo to read. Enabling it needs either
  a ufw rule limiting those ports to localhost, or acceptance of the risk.
- **No push events.** The server relays an `API_DATA` IPC channel to socket clients, but nothing in 1.6.1
  ever sends on it. Clients only get answers to their own requests, so a listener **has to poll**:
  `get_output` returns the live `out.slide` = `{id: showId, layout, index}`. Polling that every 1 s gives
  slide-change times to ±1 s. `get_project(s)` and `get_show` exist too.
- **Polling-free alternative needing no FreeShow change:** `hdmi-preview-grim.service` already writes the
  DP-2 (FreeShow Primary) picture to `/dev/shm/soundbooth-dashboard/dp2.jpg` every 2 s. A listener can
  compare that frame with the sermon show's page JPGs (below) and log when page 1 first appeared. That gives
  ±2 s, opens no port and leaves FreeShow and the display services alone (it only reads a file).
  Weakness: matching images (transitions/overlays). Recommended to start with; the API is the upgrade if
  matching proves flaky.
- **Imported PDF shows do NOT keep the source path.** The sermon is imported "as images":
  show category `converted`, `origin: null`, one slide per page, media = 
  `~/Documents/FreeShow/Imports/PDF/<PDF name>/<n>.jpg` (2160×1215). (Older services, before ~April, used
  `type: "pdf"` project items that *did* keep the path; none recently.)
- **Where the PDF really comes from: the pastor's USB stick, not a network share.** GTK's
  `~/.local/share/recently-used.xbel` lists `/run/media/soundbooth/PastorFlash/Sermon 2026-12-13.pdf` (and
  every week since 11-01). The stick was still plugged in today. The network share
  `\\192.168.1.20\Sunday Sermons` (GVFS-mounted) holds only the announcement video/pptx and old intro folders,
  no sermon PDFs. Imports happen during the week too (12-06's was imported Wed 12-03).
- **Identifying the sermon show:** FreeShow's projects file (`~/Documents/FreeShow/Config/projects.json`)
  holds today's project (name `12/13/26`). Its item list in order: announcement video, songs, **`f8c00843a4a`
  = "Sermon 2026-12-13" (category `converted`)**, closing song. "Last `converted` show in today's project"
  works on both 12-06 and 12-13.
- **Title source works without OCR:** the PDF has a text layer. `pdftotext -f 1 -l 1` gives
  "Imitating Christ's Humility: / Humble Obedience / Philippians 2:1-11 / Pg 1827 in pew Bible". Every PDF since
  10-11 follows the pattern *Series: Subtitle / Scripture ref / "Pg N in pew Bible"*. So title = lines before the
  scripture line, and the reference is a bonus for the description. The PDF has to be copied while the stick
  is mounted: match `<show name>.pdf` in recently-used.xbel, or scan `/run/media/*/` for it. **OCR fallback:**
  tesseract is not installed; the page-1 JPG (white text over a photo) is always available.
- **PDF Author is not a pastor signal:** it is the same name on all 10 sermon PDFs since October (the person
  who builds the slides). The operator keeps choosing the intro by tapping.
- FreeShow records no slide history: the show only has `timestamps.used` (today 10:22:01, the last click).
  **Slide times exist only from the week the listener starts running.** Past Sundays can't be back-tested
  against slides, only against the transcript.

### 4. Can the PC read the ATEM's external drive?

- **Yes, over the network, without unplugging anything.** The ATEM Mini Extreme serves its recording disk by
  **anonymous FTP** (TCP 21; 445 and 80 are open too). `ftp://<ATEM_NETWORK_IP>/T9/` lists
  `Service 2026-12-13 01.mp4` (6.1 GB), `Service 2026-12-06 01.mp4`, … plus macOS `._*` files. The PC doesn't
  see the T9 as a USB disk (it's on the ATEM's port).
- Files are **world-writable over FTP**. The wizard must only ever read (`curl`/ffmpeg GET) and never delete
  or upload.
- Clock: FTP `Last-Modified` 16:31:30 GMT = 10:31:30 CST vs relay stop 10:31:26. The ATEM clock is within a
  few seconds of the PC's (UTC on the disk). Its recording starts with the relay (`atem-record-follow`).
- Transfer: the booth→ATEM link is 1 GbE (`enp4s0`), so ~6 GB takes ~1 min. Pulling only the audio still reads
  the whole interleaved file. Do it after recording stops (`atem-record.json` `recording: false`), never
  while the ATEM is recording.
- Seen on the way (not caused by this check): `atem-record-follow` logs ~300 "Got FTDC without transfer
  active" lines today from 09:39. Harmless pyatem noise, worth a look separately.

### 5. Phone-reachable folder for finished MP3s

- No phone is on the tailnet (only the booth and one offline Linux box), so Tailscale is out for now.
- **The dashboard backend on :8420 already serves phones** on the soundbooth Wi-Fi (PIN login; listens on
  0.0.0.0; the portal quick reference documents `http://<booth PC>:8420/`). Proposal: finished episodes live in
  `~/Recordings/podcast/<date>/` (MP3 + `episode.json` with title/description), and a PIN-gated
  `/podcast.html` page lists them with **Download** and **Copy title/description** buttons. The phone then
  uploads to Spotify for Creators. No new service, no new port. (Open since 11-18: which Wi-Fi do volunteers'
  phones join; documentation-plan Q35.)
- Alternatives: Telegram (the bot API caps uploads at 50 MB; a 45 min episode at 96 kbps mono ≈ 32 MB fits,
  but it posts the sermon into the volunteer group); the church file server share (writability untested; would
  need a write to test); or upload from the booth PC's own browser, so no phone is needed at all.

### Other facts for later phases

- **Intros exist:** `~/Music/blurb_nathan_kennedy (1).mp3` (30.4 s, −20.0 LUFS) and `~/Music/blurb_ron_west.mp3`
  (30.9 s, −16.4 LUFS), both 44.1 kHz stereo. Their loudness differs by 3.6 LU, so the render levels the intro and
  the sermon separately, then joins them.
- Tools present: ffmpeg (loudnorm, ebur128, afade, acrossfade, silencedetect, libmp3lame), pdftotext/pdfinfo,
  node/npm, python3. **Missing:** whisper.cpp, audiowaveform, tesseract (Phase 2 installs or builds them).
- Machine: 12 threads, ~25 GB RAM free, 494 GB free on /home. A whisper.cpp transcript of ~70 min must run
  niced and **never while the relay is live** (the encoder needs ~4–5 cores during a stream).
- Last Sunday's test file for Phase 1: `~/Recordings/stream-audio/stream-audio-2026-12-06_0923.flac` (72 min);
  ATEM copy `Service 2026-12-06 01.mp4`.

### Decisions for the operator (before Phase 1)

1. **Slide listener:** match DP-2 preview frames to the sermon page images (no FreeShow change, recommended),
   or turn on FreeShow's API (no password, all interfaces) plus a localhost-only firewall rule?
2. **Sermon PDF copy:** OK for the prep job (or a mount watcher) to copy `Sermon *.pdf` from the pastor's USB
   stick into `~/Recordings/podcast/` when it's plugged in?
3. **Panel:** left-slot overlay over FreeShow via `sway-slot.sh` + a bar button, page served by the existing
   dashboard backend (:8420), OK?
4. **Phone delivery:** PIN-gated `/podcast.html` download page on :8420, or one of the alternatives?
5. **Default end point:** relay stop time (≈ recording end − 2 min) instead of the very end of the file?
6. **AI-drafted description:** which API key (STATUS already lists a church-owned key as pending for the
   Telegram bot)? Until there is one, the description field starts from the title + scripture reference.
7. **MP3 format:** proposal 44.1 kHz, mono, 96 kbps CBR (speech; ~43 MB/h), −16 LUFS integrated, −1.5 dBTP.
   Stereo 128 kbps if the operator prefers.
8. Are the two blurbs in `~/Music` the current intros? (The first one is dated 2025-07.)

### Operator answers (2026-12-13, after Phase 0)

1. Slide listener: operator OK with opening FreeShow up (ControlShow), suggested the podium speaker as a clue
   ("pastor speaks the longest and is usually the last speaker at the pulpit"). **Built on RemoteShow instead**
   (already on, PIN): it pushes every output change, so nothing new is opened. See Phase 2.
2. Sermon PDF: "copied in on a Thursday, typically when the Sunday service is set up". So the copy happens
   when FreeShow imports it (path unit), with a backstop at prep time.
3. Panel: **yes**, a custom panel in FreeShow's space (left-slot overlay, `sway-slot.sh`).
4. Phone delivery: **no download page.** Episodes must be saved as **files** for the Spotify upload. Open: which
   device does the upload (booth PC browser, a phone, another computer), and so where the files go.
5. End: **yes**, default = stream stop, then fade to silence where the sound ends and trim the rest.
6. AI description: **on hold** (no API key). The description starts from title + scripture reference.
7. MP3: **128 kbps** (stereo, 44.1 kHz CBR).
8. Intros: **yes**, the two blurbs are current.

---

## Phase 1: render script (2026-12-13, done)

`audio-routing/scripts/podcast-render.py` (stdlib Python + ffmpeg; test `audio-routing/tests/podcast-render-test.sh`,
in `tests/run-all.sh`). Runs from the repo; the installer will put it in `~/bin` with everything else.

    podcast-render.py SOURCE --in 34:02.8 --intro "<name>" [--out auto|TIME] [--title "..."] [-o file.mp3]
                     [--fade-in 1.5] [--fade-out 3] [--gap 0.5] [--start-epoch EPOCH] [--dry-run] [--list-intros]

- **Times:** source position (`2043.3`, `34:02.8`, `1:02:13`) or PC-clock time on the day (`@10:02:15`, via the
  file's birth time), so slide-log times can be passed straight in.
- **Auto end:** last relay stop in the journal (else end − 122 s) → last second > room level + 6 dB within 45 s
  before it. Digitally silent seconds don't count as room sound (12-13: the stream mix went to exact zeros 25 s
  after the stop). Checked by hand on both Sundays: 12-06 → 1:09:58.6 (closing music ends), 12-13 → 1:03:43.7.
- **Chain:** sermon = highpass 70 Hz → dynaudnorm (slow leveller) → limiter −6 dBFS → loudnorm 2-pass (linear) →
  fades; intro = loudnorm 2-pass on its own; 0.5 s gap; MP3 128k CBR 44.1 kHz stereo; ID3 title + date. Written
  to a temp name, then renamed; `<name>.json` sidecar records every decision and the measured result.
- **Polarity check (found in testing):** the `Nathan Kennedy` intro (also the original
  `~/Music/blurb_nathan_kennedy (1).mp3`) has its right channel **polarity-inverted** (L = −R exactly). It sounds
  normal in stereo but **cancels to silence on any mono speaker** (phone speaker, smart speaker, mono setting). The
  script detects this (L−R > L+R by 10 dB) and flips the channel back, for the intro and the sermon. The
  board recording is fine (side 20 dB under mid). The original file is untouched.
- Refuses to run while the relay is live (exit 3; `PODCAST_ALLOW_LIVE=1` overrides); ffmpeg at nice 10.
- Intros live in `~/Recordings/podcast/intros/` (copies of the two `~/Music` blurbs, named by pastor); output defaults
  to `~/Recordings/podcast/<date>/<date> sermon.mp3`.

**Test on 2026-12-06** (in-point 34:02.8 = first word after the song, found from the levels; operator to confirm
by ear): 0:36:26.8, **−16.4 LUFS, LRA 7.3 LU, −1.1 dBTP**, 35.0 MB, rendered in 96 s. Sermon level steady
(−16.9 … −15.9 LUFS per minute; the closing music −14.8). Join: intro voice ends 29.3 s, sermon fades in from 30.9 s.
First try peaked at −0.2 dBTP; the limiter fixed it. Raw speech in the stream mix sits ~−43 dBFS, ~20 dB under
the songs, so the levelling stage does most of the work.

---

## Phase 2: prep job (2026-12-13, done and installed)

| Piece | File | Runs |
|-------|------|------|
| Slide listener | `audio-routing/scripts/podcast-slide-listener.py`, `podcast-slide-listener.service` | always (boot, `soundbooth.target`) |
| PDF copy | `podcast-pdf-grab.sh`, `podcast-pdf-grab.path` + `.service` | when FreeShow creates `Imports/PDF/<name>/` |
| Prep | `podcast-prep.py`, `podcast-prep.timer` (every 2 min) + `.service` | after a recording is finished; never while live |
| Speech-to-text | whisper.cpp v1.9.6 + `small.en`, `replicability/provision/install-whisper-cpp.sh` | from prep |

**Slide listener.** FreeShow 1.6.1's RemoteShow server (5510, PIN) pushes `OUT` = `{show, slide index, layout}` to
connected remote clients on every output change (from FreeShow's code; confirmed live that it sends the current
state right after the PIN). The listener is a standard-library socket.io long-polling client: it sends the PIN
(read from FreeShow's settings.json) and answers pings, nothing else. Logs one JSON line per change to
`~/.local/state/soundbooth/podcast/slides/YYYY-MM-DD.jsonl` (kept 120 days). FreeShow's API and ControlShow stay
off. **Not yet seen during a real service:** no slides were clicked to test it (that would show on the sanctuary
screens). Next Sunday's log is the real check.

**PDF copy.** On a new FreeShow import folder, find `<name>.pdf` via GTK's recently-used list (where FreeShow's file
dialog records the full path; the stick is `/run/media/soundbooth/PastorFlash`), else mounted drives, ~/Documents,
~/Desktop, ~/Downloads; copy to `~/Recordings/podcast/pdfs/`. Both current PDFs copied.

**Prep** (`~/Recordings/podcast/prep/<recording>/`: `prep.json`, `waveform.json` (20 peaks/s), `transcript.json`):
1. First pass (~5 s): automatic end (as the renderer), waveform, sermon show (last `converted` show in the
   project named `MM/DD/YY`), title + scripture (page 1 of the PDF, minus "Pg N in pew Bible"), rough start =
   first sermon slide (listener) → else the last long talk on the **podium mic, board ch 24** (per-channel
   recording, first real run next Sunday) → else the last long speech-like stretch of the stream mix. `prep.json`
   is written with status `transcribing`, so the wizard can open at once.
2. Transcript (~6 min, nice 15): whisper.cpp from 90 s before the earliest clue to the end. Then the start is
   moved to the **hand-over**: a pause of 5 s or more after "amen", followed by "thank you" / "turn with me" /
   "your Bibles" / "today we're going to" (near the slide when there is one). The cut goes into the quietest
   100 ms before the first word. The intro is suggested from the words: "pray for Pastor X … message" = X preaches;
   "thank you Pastor Y" right after the hand-over = the other one.
3. Flags for the operator: no slide log, no PDF, no transcript, "check the start by ear".

Results with no slide log or podium channel (both Sundays):

| | Suggested in | First words | Intro | Title |
|--|--|--|--|--|
| 2026-12-06 | 38:38.1 | "Thank you, Pastor Ron, for sharing that prayer…" | Nathan Kennedy | Imitating Christ's Humility: Humble Service |
| 2026-12-13 | 30:24.6 | "Thank you, Scott, for that prayer this morning. You have your Bibles." | Nathan Kennedy | Imitating Christ's Humility: Humble Obedience |

The Phase 1 test render used 34:02.8 for 12-06, which the transcript showed to be the announcements before the
pastoral prayer: exactly the mistake this step is for.

**ATEM fallback:** `podcast-prep.py --atem YYYY-MM-DD` lists the ATEM disk over FTP, copies only the audio of the
day's largest `Service <date> NN.mp4` (`ffmpeg -vn -c:a copy`, read-only GET) to `~/Recordings/podcast/atem/`, start
time = FTP Last-Modified − duration, then the same prep. **The copy itself is untested:** the ATEM was switched off
(11:09) before it could be tried. The listing parser is tested on the real format. Not automatic yet: the wizard
will offer it when a day has no board recording.

**Privacy:** the transcript covers the end of the service, including the pastoral prayer (names, health concerns).
It stays in `~/Recordings/podcast/prep/` on this PC, never in git; the episode itself starts at the sermon. When an
AI description is added, send it only the sermon part.

Tests: `audio-routing/tests/podcast-prep-test.py` (22 checks: fake RemoteShow server, fake USB stick, synthetic
audio + fake whisper; in `tests/run-all.sh`). The installer now also installs `*.path` units.

**Corrected test episode (2026-12-06, from the prep job's start):** `~/Recordings/podcast/2026-12-06/2026-12-06 sermon.mp3`,
in 38:38.1 → out 1:09:58.6, Nathan Kennedy intro: 31:52, −16.4 LUFS, LRA 7.6, −1.4 dBTP, 30.6 MB. The levelling limiter
went from −5 to −6 dBFS here (this render peaked at −0.9 dBTP with −5).

## Phase 3: the wizard panel (2026-12-13, done and installed)

**Where:** bar button **Podcast** / **Super+P** (Super+8 was already the dashboard) → `sway-slot.sh podcast`, a new
overlay of FreeShow's left slot (like Web/Terminal) → `start-widget-panel.sh podcast` (Vivaldi app window, class
`SoundboothWidgetPodcast`, 1640x1404 at 0,36; a `for_window` rule floats it straight into place). **Super+1** brings
FreeShow back. Installed without a Sway reload: the key and the window rule were added at runtime with `swaymsg`,
the bar reloaded with SIGUSR2; `~/.config/sway/config` has both for the next login. Backup of the old configs:
`~/.local/state/soundbooth/backups/podcast-phase3-*`.

**Page:** `dashboard/backend/static/widget-podcast.html` + `js/widget-podcast.js` (no libraries; canvas waveforms
from `waveform.json`). One screen, four numbered steps:
1. **Start and end:** the whole service (linear peaks, so songs stand out from talk; click = listen there) with the
   kept part shaded, and two ±30 s zoom panes (dB scale) for the start and the end. Nudge −5/−1/−0.2/+0.2/+1/+5 s,
   "Play from start", "Play last 10 s" (stops at the end), "Set = playhead", "Suggested", and the transcript words
   around each marker: click a word to start just before it (or end right after it). Space = play/pause.
2. **Intro:** list of `intros/`, suggestion + reason, Listen.
3. **Title / description / fades.** Defaults follow the published episodes on Spotify: "Title (Scripture)" and
   "Pastor <intro name>" + "Bethel Church, Dixon, IL" (the description follows the intro until edited).
4. **Make episode MP3** → render job → saved line (length, MB, LUFS), a player for the result, the file path, and
   "Copy title + description". Edits are kept per recording (localStorage) until the episode is made.

**Backend:** `dashboard/backend/app/podcast.py` + routes in `main.py`: `GET /api/podcast/recordings`,
`/api/podcast/{id}` (prep + waveform + intros + episode + render state), `/transcript`, `/audio` (listening copy
`proxy.mp3`, 48 kbps mono, ~20 MB/hour, made by prep or on first open → 202 while being made; byte ranges for
seeking), `/api/podcast/intros/{name}/audio`, `POST/GET /render` (one at a time, `nice`, state in
`prep/<id>/render.json` + `render.log`; exit 3 = livestream on), `/episode.mp3`. Ids are checked against the prep
folder. Episode files: `~/Recordings/podcast/<date>/<date> sermon.mp3` + `.json` + `.txt` (render's new
`--description` → ID3 comment + `.txt`).

**Start cue improved:** the back catalog showed that the preacher's first words are "Thank you, <name>, for (sharing)
that prayer" every Sunday (Oct-Dec), and whisper often reports no pause before them, so the 5 s-pause rule picked the
elder's prayer instead on 3 of 6 Sundays. That phrase is now the first cue (`prayer_thanks`); all six land on it.
When no cue names the preacher, the intro is guessed from other Sundays of the same series ("guess: …").

Tests: `dashboard/backend/tests/podcast-api-test.py` (16 checks, fake renderer), prep test +5 (phrase cue x2, typed
titles, transcript reuse, ATEM date listing); `tests/run-all.sh` 21/21. Checked in a headless browser (render through
the page end to end) and on the real booth screen.

## Back catalog (2026-12-13): every sermon since 2026-07-12 that has audio

What exists (07-12 was the last episode published, `~/Documents/07-12-26.mp3`):

| Sunday | Audio | Title from |
|--|--|--|
| 07-19 … 08-02, 08-16 … 10-18 | **only on the ATEM** (no board recording before 10-25) | page-1 images → `titles.json` (07-19 … 10-04), PDFs (10-11, 10-18) |
| 08-09 | `~/Videos/Untitled 14.mp4` (ATEM file copied 08-13; `untitled.mp4` is a re-encode of the same service, checked by transcript) | `titles.json` |
| 10-25, 11-01, 11-08, 11-15, 11-29, 12-06, 12-13 | board FLAC | PDFs (copied from the stick / Documents / Downloads) |
| 11-22 | ATEM only (board capture failed that day) | `titles.json` |
| 11-25 (Wed) | board FLAC | Thanksgiving-eve testimonies, **no sermon**: not made |

Done: drafts of all board Sundays + 08-09 rendered through the wizard backend (so they show "episode saved" and
open with those choices): start = suggestion, end = automatic (stream stop → where the sound ends, so the closing
song is included, as decided), intro = suggestion, title "Title (Scripture)", description "Pastor <name>" + church
line. 08-09 was a baptism Sunday: sermon 37:36 → 57:21 (end of the closing prayer); the testimonies and baptisms
after it are left out; move the end in the wizard to include them.

Fixes found on the way: the "thank you for that prayer" cue (above); transcripts now start at 20:00 at the latest
(08-09's sermon was before the "last long talk"); intro cue "speak through Pastor X as he brings…"; same-series
intro guess; time display rounding. **Word times are not to be trusted at the start:** the stream mix is digital
silence while the pulpit mic is down, and whisper smears word times into that gap (12-06: "Thank you, Pastor Ron"
logged 7 s before the mic opened; 11-29: 6 s). So the start is (1) re-checked with a 40 s second whisper pass, then
(2) if it still lands in silence, moved to where the talking actually begins in the audio (3 x 100 ms > −42 dBFS),
cut 0.8 s before it. The "never cut into the previous word" rule only applies after a real pause. Final check:
whisper on the first 10 s after each episode's intro: all eight begin with the preacher's "Thank you, … for that
prayer".

| Episode | Title | Length | Start → end |
|--|--|--|--|
| 08-09 | I Have Decided to Follow Jesus (Acts 9:1-19) | 20:16 | 37:36 → 57:21 (before the baptisms) |
| 10-25 | An Unexpected Harvest: To Be Noticed (Ruth 2:15-23) | 34:49 | 46:05 → 1:20:24 |
| 11-01 | An Unexpected Harvest: What is a Kinsman Redeemer? (Ruth 3:1-13) | 36:03 | 35:50 → 1:11:21 (intro = series guess) |
| 11-08 | An Unexpected Harvest: Will not Rest (Ruth 3:14-18) | 32:05 | 33:35 → 1:05:09 |
| 11-15 | An Unexpected Harvest: Match Made In Heaven (Ruth 4:1-12) | 40:55 | 44:34 → 1:24:58 |
| 11-29 | Imitating Christ's Humility: Humble Unity (Philippians 2:1-2) | 35:59 | 36:35 → 1:12:03 |
| 12-06 | Imitating Christ's Humility: Humble Service (Philippians 2:1-11) | 31:51 | 38:39 → 1:09:59 |
| 12-13 | Imitating Christ's Humility: Humble Obedience (Philippians 2:1-11) | 33:50 | 30:25 → 1:03:44 |

All Nathan Kennedy intro, −16.3/−16.4 LUFS. `podcast-drafts.py` makes the same drafts for any prepared day without
an episode (used by the ATEM timer below).

ATEM part: `podcast-atem-backfill.timer` (transient, every 20 min until a reboot, script
`~/.local/state/soundbooth/podcast/atem-backfill.sh`) runs `podcast-prep.py --atem-since 2026-07-12` once the ATEM
answers, then `podcast-drafts.py --since 2026-07-12 --skip 2026-11-25` (days without an intro/title suggestion are
left for the wizard).

### Operator feedback round 1 (2026-12-13 evening)

- Zoom panes: dragging now moves only the yellow line over a still waveform; the view scrolls only when the line is
  pulled past an edge (or jumps to a word/suggestion off-screen). Tick labels are clock times. Fades sit in the
  Start/End panels. Less clutter: one warning line, ±1/±0.2 nudges only, intro beside title/description, word box
  keeps the highlighted word in view, whisper's "(applauding)" labels hidden.
- Intro "silent" in the wizard: the Nathan Kennedy file is polarity-inverted (L+R = −91 dB) and the booth PC's sound
  reaches the board in mono (ch 21), so the preview cancelled. Fixed copy `intros/Nathan Kennedy.flac` (R inverted
  back, lossless from the MP3); original kept in `intros/original/`. No Audacity needed. The copy in `~/Music` is
  still inverted (quiet if played through the board).
- ATEM: switched on; the pull found older names ('Untitled NN.mp4' Aug-Oct, dated by the UTC file time;
  'MM-DD-YY.mp4' before) and ffmpeg's ftp:// needs the raw name (spaces), not %20. On the disk since 07-13:
  08-09 (done from the PC copy), 08-23, 09-06, 09-13, 09-20, 09-27, 10-04, 10-18, 11-22 (+ board days). Not on it:
  07-19 (17 MB clip), 07-26, 08-02, 08-16, 08-30; 10-11 is a 277 MB fragment.

### Operator feedback round 2 (2026-12-13 evening): end with the applause; drag

- **End = after the applause, fading out with it.** After the band finishes there is usually a little cheering and
  applause; the operator keeps it and fades out with it. `podcast-prep.py` now runs a short whisper pass with sound
  labels over [stream stop − 20 s, + 40 s]; if it hears "(applause)/(cheering)/(clapping)", the end is where the
  1-s loudness falls back to the room chatter (+4 dB), plus 1 s, and the suggested fade-out covers the applause
  (3–8 s, `suggested_fade_out`). No applause heard → the old end (where the sound stops) and a 3 s fade.
  Checked on real days: 12-13 applause 1:03:43.7–1:03:49, 12-06 1:09:55.6–1:09:59, 11-15, 10-25 likewise; 11-08 none.
- All preps were refreshed with `--force` (transcripts reused) and the drafts re-made with
  `podcast-drafts.py --redo-before` (only drafts it made itself; 08-09 kept, its end is before the baptisms).
  `podcast-drafts.py` now writes `prep/<id>/render.json` so the wizard opens a draft with its choices.
- Drag: pointer capture on the window (moves follow the mouse even off the pane), one redraw per frame; the line
  moves over a still waveform and the view scrolls only past an edge.

### ATEM back catalog and endings (2026-12-13, night)

ATEM pull done: 08-23, 09-06, 09-13, 09-20, 09-27, 10-04, 10-18, 11-22. Lessons:
- **ATEM files have no stream journal**, and before 2026-10-11 (`atem-record-follow`) the recorder was stopped by
  hand, so "file end − 2 min" was wrong (10-18 cut the closing prayer, 09-13 cut a song). Now: the file end, moved
  back to where the audio fades out below −70 dB (09-20: the operator faded the audio and the recorder ran 2 min
  more at −87 dB), or to the last words when whisper hears only "(people chattering)" for 60 s+ after them
  (09-06: recorder left running 70 min). Whisper writes "." over silence; those are not words. Most ATEM files
  end in the closing applause (the operator stopped the recorder then), so the applause rule keeps it.
- **Intro cues** added: "speak through Ron as he has prepared", "as we hear from Pastor Ron now", "Thank you,
  Nathan, for the prayer" (= the other pastor preaches). `titles.json` can carry `"intro"` (typed for 09-13 and
  09-20, where the transcript names nobody; checked by reading it: on 09-13 the preacher says "Pastor Nathan said
  he was gonna be here … I would not be here").
- A shorter saved transcript is extended (only the missing minutes are transcribed).
- Import folder `~/Recordings/podcast/import/` for downloaded services (e.g. Subsplash videos of 07-19 … 08-30).

Final check (whisper on the first 10 s after the intro and the last 20 s of every MP3): every episode starts on
the preacher's first words; ends are the closing song + applause fading, except 08-09 (closing prayer, before the
baptisms), 09-06 ("Have a great week", recorder ran on) and 11-08/11-15/11-29/11-01 (music, no applause heard).

| Episode | Title | Intro | Length | Source start → end | Fade out |
|--|--|--|--|--|--|
| 08-09 | I Have Decided to Follow Jesus (Acts 9:1-19) | Nathan Kennedy | 20:16 | 37:36 → 57:21 | 3.0 s |
| 08-23 | Righteousness, Righteousness Is What I Long For (Matthew 5:17-20) | Nathan Kennedy | 37:05 | 36:27 → 1:13:01 | 7.0 s |
| 09-06 | Jesus Compares Lust with Adultery (Matthew 5:27-32) | Nathan Kennedy | 44:38 | 27:18 → 1:11:24 | 3.0 s |
| 09-13 | Follow Through on What You Say (Matthew 5:33-37) | Nathan Kennedy | 32:14 | 40:45 → 1:12:28 | 3.5 s |
| 09-20 | An Eye for an Eye Makes the Whole World Blind (Matthew 5:38-42) | Nathan Kennedy | 56:26 | 1:12 → 57:07 | 8.0 s |
| 09-27 | Tough Love & The Golden Rule (Matthew 5:43-48; Luke 6:27-31) | Ron West | 45:15 | 30:10 → 1:14:54 | 7.0 s |
| 10-04 | Cross-roads (Ruth 1:1-7) | Ron West | 45:19 | 34:52 → 1:19:40 | 4.6 s |
| 10-18 | An Unexpected Harvest: Making an Impact Through Grief (Ruth 2:1-14) | Nathan Kennedy | 40:22 | 35:05 → 1:14:56 | 8.0 s |
| 10-25 | An Unexpected Harvest: To Be Noticed (Ruth 2:15-23) | Nathan Kennedy | 34:51 | 46:06 → 1:20:26 | 5.5 s |
| 11-01 | An Unexpected Harvest: What is a Kinsman Redeemer? (Ruth 3:1-13) | Nathan Kennedy | 36:03 | 35:50 → 1:11:21 | 3.0 s |
| 11-08 | An Unexpected Harvest: Will not Rest (Ruth 3:14-18) | Nathan Kennedy | 32:05 | 33:35 → 1:05:09 | 3.0 s |
| 11-15 | An Unexpected Harvest: Match Made In Heaven (Ruth 4:1-12) | Nathan Kennedy | 40:58 | 44:34 → 1:25:01 | 4.0 s |
| 11-22 | God's Providence & the Big Picture! (Ruth 4:13-22) | Ron West | 55:03 | 41:56 → 1:36:28 | 4.6 s |
| 11-29 | Imitating Christ's Humility: Humble Unity (Philippians 2:1-2) | Nathan Kennedy | 36:04 | 36:35 → 1:12:08 | 4.3 s |
| 12-06 | Imitating Christ's Humility: Humble Service (Philippians 2:1-11) | Nathan Kennedy | 31:52 | 38:39 → 1:10:00 | 4.4 s |
| 12-13 | Imitating Christ's Humility: Humble Obedience (Philippians 2:1-11) | Nathan Kennedy | 33:56 | 30:25 → 1:03:50 | 6.3 s |

09-20: the ATEM recording starts at 09:58 (mid-prayer, sermon complete); communion (with ~10 min of music) comes
right after the sermon and is inside the episode — shorten in the wizard if wanted.

### Subsplash downloads (2026-12-15)

The operator downloaded the Sundays missing from the booth and the ATEM (Subsplash live archive, `Live_<date>_…mp3`;
08-30 as a 2:42 MP4, audio copied out). Copied to `~/Recordings/podcast/import/<date>.*`; the 2-min timer prepares
one per run (its run is limited to 45 min). What the files hold and what had to change:
- **08-02:** the file stops at 54:27, during the elder's prayer before the sermon. No sermon: no draft.
- **10-11:** stops mid-sermon at 1:11:13 ("When Naomi speaks of the Lord as her God…"); the ATEM's 277 MB 10-11
  file may be the end (not checked: ATEM off).
- **07-19:** stream audio muted for the last 22 min (−79 dB) → the fade-out search covers the whole file.
- **08-30:** ~1.5 h of rehearsal before the service (whisper looped one line for 20 min); start cue "Thank you,
  Rob. Appreciate that prayer" added.
- **08-16:** Ron preached; no prayer-thanks, the sermon opens with "Morning." after the elder's prayer. The pause
  rule now ignores whisper's sound labels inside the pause, and a pause right after a prayer that asks for "the
  message" scores higher. Intro cues: surnames ("Pastor Kennedy and his preparation"), "as he come/gives".
  Its show-name title lost to the typed title (typed titles now always win).
- **07-19:** "thank you, Ron" was timed 0.4 s before the re-checked start → the thank-you window opens 10 s earlier.

| Episode | Title | Intro | Length | Source start → end |
|--|--|--|--|--|
| 07-19 | Church History 101: Healing Power (Acts 3:11-16) | Nathan Kennedy | 40:58 | 30:03 → 1:10:30 |
| 07-26 | Church History 101: I Told You So (Acts 3:17-26) | Nathan Kennedy | 41:26 | 1:02:17 → 1:43:12 (2¾ min closing music) |
| 08-16 | Christians on Display: Salt & Light (Matthew 5:13-16) | Ron West | 41:53 | 31:37 → 1:12:59 |
| 08-30 | Jesus Compares Anger with Murder (Matthew 5:21-26) | Nathan Kennedy | 45:53 | 1:44:36 → 2:29:58 |
| 10-11 | An Unexpected Harvest: You’re God will be My God (Ruth 1:8-22) | Nathan Kennedy | 30:36 | 41:03 → 1:11:09 (**file ends mid-sermon**) |

Whisper check: all five start on the preacher's first words (08-16 on "I heard a story", one word after "Morning.").
