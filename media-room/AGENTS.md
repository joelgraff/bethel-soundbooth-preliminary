# Media room (kiosk and production wizard)

Rules and context for work in this folder. It sits in the soundbooth repo, but it is a different system on a different
computer, in a different room.

**What it is:** software for a self-serve media room in the church basement. A volunteer picks a tile on a kiosk, is
walked through recording or building something, and leaves with a finished, approved file. Joel builds and maintains it;
other volunteers must be able to run and rebuild it.

## Read first

| Order | File | Why |
| --- | --- | --- |
| 1 | `docs/context/README.md` | Project overview and current status |
| 2 | `docs/context/decisions-log.md` | Every decision, newest first, with what each one replaced |
| 3 | `docs/context/development-plan.md` | Milestones M0-M6, failure table, stack, testing, definition of done |
| 4 | `docs/context/wizard-design.md` | Screens, routes, storyboard, pipeline, AI limits |
| 5 | `docs/kiosk-plan.md` | Repo-side build plan: hardware gates, deployment, build order, casting plumbing, reuse from the booth |

As needed: `demo-plan.md` (the demo that comes before any software, and the mixer test), `room-render-brief.md` (room
layout, cameras, seats), `mockups/` (home, storyboard and diagnostics screens; HTML source to read, they don't run on
their own). `older/` holds early plans for a room that was dropped; use it only for background.

**When files disagree:** the newest decisions-log entry wins, then the development plan, then the wizard design, then
everything else.

**These are snapshots from 2026-12-15.** The masters are in the "Church media room" project on claude.ai and the live
docs linked at the top of each export. Don't edit `docs/context/`. When work here changes a decision, tell Joel so the
master log gets updated, then re-export. Paths written as `claude/<name>.md` inside these files mean
`docs/context/<name>.md` (or `docs/context/older/<name>.md`).

## Which repo-root rules apply

- The root `AGENTS.md`, `SYSTEM-STATE.md` and `STATUS.md` describe the **booth PC**. Its audio routing (PreSonus 32SX),
  displays and services are not the media room's. The media room has its own, smaller PreSonus mixer.
- Never change booth services, configs or scripts as part of media room work. The booth runs live services.
- Work here must install and run without the booth's files. Copy or share code on purpose, not by reaching into
  `audio-routing/` or `dashboard/` at run time.

## Requirements that don't bend

- Never lose a recording. Raw files go to disk as they're captured and to the NAS before anything else. Software never
  deletes raw files.
- Every job resumes after a crash, power cut or reboot.
- Volunteers see plain messages with a fix, never a stack trace. One decision per screen; "Next" is always safe.
- Nothing publishes by itself. The creator approves; designated admins decide on Subsplash and upload by hand.
- The running wizard uses a church API key or a local model, never Joel's personal Claude login.
- AI returns write-ups and edits from a fixed list only. It can't touch files or publish.
- Everything runs on Ubuntu and rebuilds from the repo with one setup command. Secrets stay out of git.
- Volunteers edit a storyboard, never a timeline.

## Not decided (ask Joel, don't assume)

1. ~~**Sermon podcast.**~~ **Decided 2026-12-15 (Joel):** the booth wizard stands; sermons go to Spotify for Creators
   from the booth. M1 is dropped. Media room output, podcasts included, goes to Subsplash. See `docs/kiosk-plan.md`.
2. **Kiosk hardware:** the old Windows PC running Ubuntu, or an Intel N150 mini PC.
3. **Mixer:** exact PreSonus model, and whether it records one track per mic on Ubuntu. Gates M3 and M5.
4. **Render engine:** MLT or editly, by a one-day trial of each in M0.
5. **AI route:** church API key with a spending limit, or a local model.
6. **TV casting:** early plans have the media room PC also relay casts to the building's TVs. The repo's
   `docs/planning/shared-tv-casting-plan.md` calls for a dedicated server. Which box relays is still open.
   **Decided 2026-12-15 (Joel):** casting is plumbed in, not built (receiver TV page, display-control API, busy
   hold, reserved `cast/` service; see `docs/kiosk-plan.md`). Don't build the forwarder or multi-TV casting.
7. **How much of a take a power cut may lose** (decisions log, 2026-12-15 later): seconds (development plan) or up to
   a minute (kiosk plan). It sets the recorder's chunk length. Don't build the chunking until Joel answers.

The next step for the project is a live demo with a printed run card in place of the kiosk. It needs no software.

## Already built in this repo, worth a look (suggestions)

- `dashboard/`: FastAPI backend, PIN login, service status and restart, logs. Close to the planned admin screen.
- `audio-routing/scripts/soundbooth-health.sh` (has `--json`): a pattern for the health checks.
- `audio-routing/sway/`: a working Sway setup for the kiosk session.

## Layout

The development plan's tree (`app/`, `jobs/`, `recipes/`, `health/`, `devices/`, `deploy/`, `tests/`, `docs/`) was drawn
for a separate repo. Use it inside this folder.

## Architecture diagram, in words

The wizard design's diagram didn't survive export. Top to bottom:

- **People touch:** kiosk screen and TV (Sway and a browser, clicker, pedal); phones and tablets (QR upload, script view,
  review); recorders and cameras (mixer or P4next, C1, ATEM ISO).
- **Wizard web app on the media PC:** one decision per screen; holds project state.
- **Job workers on the media PC:** ingest, sync, clean, cut, transcribe, switch cameras, titles, render, check.
- **Workers reach:** church NAS (raw and finished files); Auphonic API (cleanup, cuts, sync); AI, API or local
  (write-ups, edit lists); admins by email (publish to Subsplash).
