> **Master copy** since 2026-12-15 (moved into the repo from the claude.ai doc, which is no longer updated). Decisions behind it: `decisions-log.md`. Hardware gates, deployment steps and build status: `kiosk-plan.md`.

# Media Room Wizard — Development Plan

Dec 2, 2026 · @Joel Graff

## Approach

Build the wizard in six milestones, robustness first. Each milestone ships with its failure tests, diagnostics and run book, not after them. The design is in `wizard-design.md`.

**Principles:**

- **Never lose a recording.** Raw files are written to disk as they're captured and copied to the NAS before anything else happens. Nothing raw is deleted by software.
- **Every job can resume.** Each step saves its state, so a crash, power cut or reboot picks up where it stopped.
- **Fail soft, then tell someone.** Retry, then the local fallback, then a plain message to the volunteer and an email to Joel. Never a stack trace on screen.
- **Check before starting.** The room check runs before any recording, so problems show up before someone talks for 20 minutes.
- **Rebuildable from the repository.** A fresh machine plus one setup command plus the NAS backup restores the system.
- **Small and boring.** Few moving parts, well-known tools, no custom code where a standard tool works.

## Milestones

Six milestones, in build order: M0, M2, M3, M5, M4, M6, so podcasting comes first. There is no M1: the soundbooth makes the Sunday sermon podcast itself. A milestone is done only when its test passes, not when its code is written. The timing targets below are proposals to adjust after M0.

| Milestone | Delivers | Done when |
| --- | --- | --- |
| Demo (before M0, no software) | A printed run card in place of the kiosk; round-table, solo devotional and (stretch) remote guest at one table; mixer recorded on the Windows PC with PreSonus Capture; Joel's DJI and iPhone SE as cameras; post-production by hand with Auphonic. Plan in `context/demo-plan.md`. | Leadership sees and hears a recorded episode and a raw-versus-cleaned comparison, on gear the church already owns, within the Pilot's $0–200 |
| M0 Foundations | Repo, dev setup, CI, project-file schema, job runner, health-check framework, structured logs, setup script | CI passes; a test job killed mid-run resumes on restart; a fresh Ubuntu install builds with one command |
| M2 Kiosk shell and diagnostics | Sway kiosk, home screen, status light, room check, admin screen (PIN), self-test, "send diagnostics to Joel"; TV page the server controls, display-control API and "room busy" hold | Unplugging the audio interface, a camera, the TV or the network shows the right plain message within 10 seconds and clears on replug |
| M3 Record audio, 1–3 mics (conversation audio and Record my voice) | Names per seat, level check, record, retake, clicker, script view, consent, cleanup, transcript, write-up, plain-words change requests (title, write-up, caption fix, cut or restore a range), phone preview, approve, Subsplash package. Built and tested on the Focusrite 2i2 (2 mics); 3 mics once a bigger interface passes G1 | Three volunteers finish a 2-person audio conversation (3-person with a bigger interface) and a solo voiceover without help; a power cut mid-take loses no more than the last minute |
| M5 Conversation video, and Add photos to a recording (a My projects button, 2026-12-16) | C1 video synced to the mics, auto-trim, titles and name captions, media inserts on the storyboard, change request "switch camera", laptop on the room TV | A 3-person, 30-minute session goes from record to approved with no touch from Joel |
| M4 Make a video from photos and clips | Media upload, AI sorting and title cards, storyboard, render, Canva bundle door | Three volunteers finish a 3–5 minute video; the render opens in Shotcut |
| M6 Record a performance, and multi-camera | ATEM ISO ingest, auto camera switching (Phase 2 hardware) | Camera cuts judged watchable on three sessions |

Runbooks and volunteer how-to pages are written inside each milestone, not at the end.

## How problems are handled

Every known failure has a detection, an automatic response and a plain message. Each row becomes a fault-injection test (see Testing).

| Failure | Detected by | Automatic response | Volunteer sees |
| --- | --- | --- | --- |
| Crash, reboot or power cut mid-job | Job state in SQLite on restart | Resume from the last finished step | Nothing, or "Still working on your project" |
| Power cut mid-recording | Recorder writes 1-minute chunks to disk | Keep every finished chunk; rebuild the take | "Your recording was saved up to 12:41" |
| Audio interface or camera unplugged | Device events plus a 2-second poll | Stop the take safely; keep what was recorded | "Mic input lost. Check the USB cable at the mixer." |
| Internet down | Health check | Queue cloud jobs; run local fallbacks (ffmpeg, auto-editor, whisper.cpp) | "Working offline; your project will finish when the internet is back" |
| Auphonic or AI service error, or quota hit | API response codes | Retry with backoff, then the local fallback, then flag the job | Nothing unless it's still stuck after an hour |
| Disk nearly full | Check before every recording and upload | Refuse to start; delete only intermediate files already archived on the NAS | "Not enough space. Joel has been notified." |
| NAS unreachable | Health check | Hold files locally and retry; email Joel after 24 hours | Nothing |
| Bad or odd media (corrupt, unusual codec, huge) | ffprobe on upload | Convert to a standard format; reject only what can't be read | "This file couldn't be read: IMG\_2231.MOV" |
| Render fails | Exit code plus output checks | Retry once, then the other renderer, then "send to Joel" | "This needs a person; Joel has the files" |
| A software update breaks something | Self-test after every update | Roll back to the last good version | Nothing |
| The computer dies | — | Rebuild from the repo plus the NAS backup | Room out of service until rebuilt |

## Repository and tech stack

The media-room folder of the private soundbooth repository (joelgraff/bethel-soundbooth-preliminary) holds the code, the configuration, the setup script, the tests and the runbooks. It installs and runs without the booth's files.

```
media-room/
  app/          web app: screens, project file, storyboard, TV page
  jobs/         job steps: ingest, cleanup, transcript, render, package
  recorder/     multichannel capture to 1-minute files (shorter if CPU allows); level meters
  recipes/      ffmpeg and MLT templates (cards, transitions, loudness)
  health/       checks shared by the status light, admin screen and digest
  devices/      audio interface, camera, capture and display detection
  deploy/       setup script, systemd units, kiosk session
  tests/        unit, render, fault-injection; small sample media
  docs/         runbooks and volunteer how-tos
```

| Layer | Choice | Why |
| --- | --- | --- |
| Language | Python 3 | Fits Ubuntu; good for media scripting and AI clients |
| Web app | FastAPI with server-rendered pages (htmx) | Simple screens, little JavaScript, works on kiosk and phones |
| State and queue | SQLite (WAL mode) and a small job runner | One file, survives crashes, nothing extra to run |
| Services | systemd with restart on failure | Comes back by itself after crashes and reboots |
| Media | ffmpeg, MLT (melt) or editly (chosen in M0), whisper.cpp, auto-editor | Standard tools with local fallbacks |
| Cloud | Auphonic API; AI behind one interface, using a church API key | The interface keeps the provider swappable; no local model unless there's a reason |
| Kiosk | Sway (built from the booth's setup) and a browser in kiosk mode | Locked full screen; boots straight into the wizard |
| Setup | One idempotent setup script (or Ansible) | Same result on every run; rebuilds a machine |

## Testing

Five kinds of test. The first three run automatically on every change; the last two run before each milestone is called done.

1. **Unit tests:** project-file rules, recipe building, health checks and the change-request operations.
2. **Render tests:** a small set of sample photos, clips and audio goes through each recipe. Outputs are checked for duration, loudness, resolution and no black or frozen frames, not pixel by pixel.
3. **Fault-injection tests:** one per row of the failure table. Kill a worker mid-job, block the network with a firewall rule, fill the disk, feed a corrupt file, make the AI service return errors.
4. **Hardware tests (in the room):** pull the audio interface's USB mid-take, unplug a camera, switch off the TV, cut power during a recording. Each must produce its planned message and recovery.
5. **Soak and volunteer tests:** run 20 projects overnight with no failures. Then three volunteers who haven't seen the wizard finish the milestone's flow while Joel watches and doesn't help. Every place they stall becomes an issue.

## Deployment, updates and recovery

The kiosk runs only tagged releases, updates only when idle, and can always step back one version.

- **Releases:** each milestone ends with a tagged release. The kiosk never runs untested code.
- **Updates:** started from the admin screen, and only when no recording or job is running. The self-test runs after every update; if it fails, the kiosk rolls back by itself.
- **Ubuntu updates:** security updates install automatically. Major upgrades are done by hand after testing on Joel's desktop.
- **Backups:** every night, the database, configuration and templates go to the NAS. Raw and finished media already live there.
- **Rebuild:** fresh Ubuntu, clone the repo, run the setup script, restore the nightly backup. The runbook walks through it step by step. Practice it once before launch.
- **Secrets:** the Auphonic and AI keys live in one file outside the repo, with a copy in the church's password manager.

## Diagnostics and monitoring

One set of health checks feeds three views, so the volunteer, Joel and the daily email always agree.

Health checks are critical (Joel): every device and dependency gets a check with a plain fix, and every check gets a fault-injection test.

**The checks:** audio interface found with all channels; each camera has a signal; TV connected; free disk space; NAS reachable; internet, Auphonic and AI reachable; every service running; no job stuck longer than its limit.

- **Status light (every screen):** green, yellow or red. Tapping it lists the problems with a plain fix for each. The room check runs it automatically before every session.
- **Admin screen (PIN):** every service with a restart button; the job queue with retry and cancel; the last 20 jobs; logs filtered by project; storage use; full self-test (5 seconds from each mic plus a test render); "send diagnostics to Joel."
- **Daily digest (email to Joel):** health summary, jobs finished and failed, and the intervention count.
- **Logs:** structured, one line per event, tagged with the project and job IDs, so one project's whole story can be pulled up at once.
- **Intervention log:** every time Joel steps in, the reason is recorded. Steps that keep needing him get simplified or made manual on purpose.

The soundbooth dashboard (built) uses the same pattern (service status, restart controls, health cache) and is the back-end prototype for the admin screen. Its screen layout is not the model: it was built for diagnostics; the media room's screens follow the mockups.

## Working method

Joel builds with Claude Code in the soundbooth repo, one issue at a time. Heavy tests run on the old Linux laptop or the media PC, never on the booth during services. Each change is tested before it reaches the kiosk. Decisions go into `decisions-log.md` the session they're made; build status lives in `kiosk-plan.md`; each finished chunk of work is committed and pushed.

- **Issues:** one per feature or failure case, grouped by milestone. Volunteer stalls and interventions become issues too.
- **Branches:** work on a branch, merge when CI passes, tag at the end of a milestone.
- **Claude Code:** Joel's own subscription is fine for building the app. The running wizard uses the church's API key.
- **Second maintainer:** recruit one other person by M3 to read the runbooks and do a practice rebuild, so the system doesn't depend on one volunteer.

**Definition of done (every feature):**

- [ ] Unit and render tests pass in CI
- [ ] Its rows in the failure table have fault-injection tests
- [ ] The status light and admin screen show its health
- [ ] Runbook and volunteer how-to updated
- [ ] Tried once on the kiosk hardware

## Open decisions

- [x] **Kiosk hardware:** the old Windows PC running Ubuntu, for now (acceptance test G2 in `kiosk-plan.md`). An Intel NUC later, only if justified. No N150.
- [ ] **Render engine:** MLT or editly. Joel has no preference; the build session settles it with the M0 trial in `kiosk-plan.md` and logs why.
- [x] **AI route:** a church API key with a spending limit (the limit is the church's to set).
- [x] **Casting:** none to the church's TVs. The media PC drives only the room TV, directly over HDMI; the TV is the room's monitor (2026-12-15 night).
- [x] **Laptop on the room TV:** through the media PC, with a second capture dongle, shown and recorded as a display-API source (`kiosk-plan.md`). Built in M5 (2026-12-15 late night).
- [x] **Screens:** two. The room TV is the room's monitor; the kiosk desk keeps its own monitor for the controls (2026-12-15 late night).
- [x] **Repository host:** Joel's GitHub account, in the soundbooth repo's `media-room/` folder (a church organization account may matter later for handing off).
- [ ] **Second maintainer:** who.
- [ ] **Audio interface for 3+ mics:** the Focusrite 2i2 is the floor (2 mics) and M3 is built on it. For three or more: the PreSonus portable mixer if it records one track per mic on Ubuntu and volunteers can leave it alone (G1), else the P4next.
- [x] **Plain-words change requests:** the text operations (title, write-up, caption fix, cut or restore a range) in M3; switch camera in M5 (2026-12-15 night).
