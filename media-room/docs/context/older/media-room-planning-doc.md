# Church Media Room — Planning Doc (condensed snapshot)

> **Condensed snapshot of the live planning doc, taken 2026-11-22.** The live doc is the source of truth and has more detail (diagrams, links, full tables):
> https://claude.ai/artifact/HQTgSCcBkTUF2mTMZgHoaN (doc id `84d8c470-bfe1-494f-9738-a4ec77cc3bf7`). Read it with the Docs tools before relying on details below.
> Companion: Basement Media Room — Acoustic Conversion Plan, https://claude.ai/artifact/6qjjBfkRZmZAFGFjdAg7NP (see `claude/media-room-acoustics.md`).

## Purpose and principles
A self-serve basement media room where anyone in the church can record a podcast segment, a video or narrated slides and walk out with a finished file. No media staff, so the room does the production work.
- Self-serve: a non-technical person follows the screen and gets a usable result.
- Transferable: documented and rebuildable like the soundbooth; not dependent on one volunteer.
- Simplicity over automation, except post-production (automated because users can't edit).
- A fixed pipeline, not an improvising agent; a person approves before anything publishes.
- Planning in docs; scripts and services are built and tested on the machine itself.

## Use cases
Phase 1: sermon podcast (pilot), monthly church podcast (missionary check-ins, behind the song, small group spotlight, member stories, kids' segment), narrated slides, voiceover / studio recording.
Phase 2: missionary update videos, worship parts tutorials, study intro videos, children's ministry promo and skits, soundbooth training videos.
Out of scope: responsive readings, livestream voiceover.

## Room
Chosen room: 26 x 13 x 10 ft basement classroom with the purple wall. Measured ~1.9 s reverb vs 0.3–0.4 s target. Treat a zone with DIY rolling gobos (voiceover: tight U; podcast: ring around a table for 2–4; video: lined up as a fabric backdrop). Six gobos and a freestanding cloud bring it to ~0.6 s; corner traps and wall panels later make it a dedicated room. Use dynamic mics, not condensers.
Checks: footsteps from above (answered: concrete floor, little traffic), HVAC rumble, humidity, noise floor, wired Ethernet and outlets.

## Equipment
| Item | Phase | Role |
| --- | --- | --- |
| Zoom PodTrak P4next | 1 | Recorder (4 XLR, per-mic tracks to microSD) and USB interface for the kiosk |
| 3 dynamic mics, stands, pop filters | 1 | One mic per speaker |
| 3–4 closed-back headphones | 1 | Monitoring |
| Intel N150 mini PC, 16 GB | 1 | Shared server: media room kiosk/processing and casting relay; two HDMI outputs |
| Kiosk monitor, keyboard, presentation clicker | 1 | Kiosk screen (HDMI 1), slide advance |
| Room TV | 1 | Review, teleprompter, incoming casts (HDMI 2) |
| USB HDMI capture device | 1 | Laptop-by-cable fallback |
| DIY rolling gobos + cloud | 1 | Acoustic treatment and backdrop |
| Blackmagic video switcher (Mini Pro ISO) | 2 | Video switcher and recorder |
| Camera(s) | 2 | Phone on tripod until funded |
| Two-light kit | 2 | Video lighting |
Open: confirm the P4next works as a USB audio interface on Ubuntu before buying.

## Budget
Phase 1 ~$1,560–2,160 (at the top of a $1,000–$2,000 funding ask), ~$130/yr subscriptions. Gobos (6) and cloud materials $500–800 (acoustic plan Stage 1). Phase 2 ~$700–800 before cameras (switcher ~$545, lights $150–250). Recurring: Auphonic S $11/mo billed yearly. Casting test budgeted separately: two Display Cast Pros at $279. Joel has enough gear for a barebones start; the sermon pilot can run before funding.

## Post-production pipeline
Sources (kiosk sessions, recorder card with per-mic tracks, booth board recordings) → ingest to church NAS (raw archived) → Auphonic cleanup (noise, leveling, loudness, intro) → whisper.cpp transcript per track → AI write-up + ffmpeg captions/render → human approval → publish. Local-only fallback: ffmpeg filters, whisper.cpp, AI write-up. Video is edited live on the switcher; post is trim, leveling, captions, title card. Narrated slides: ffmpeg holds each slide for its audio with crossfades.

## Media computer
One Intel N150 mini PC in the room runs the kiosk (Sway + browser in kiosk mode), a local web app, job workers, and a casting relay that forwards one laptop cast to Display Cast Pros on every TV (web mode, UniFi-managed). Booth PC stays separate; its only link is dropping recordings on the NAS. Casting has priority over production jobs. Offer the IT manager a separate segment, fixed address, auto updates, VPN-only remote access.

## Kiosk interface
Full-screen local web app, one decision per screen. Home: (1) Narrate my slides — load a PDF (QR or USB) and record slide by slide, cast from a laptop, or plug in by HDMI; (2) Record a conversation — segment type, names per mic, level check, record on the P4next, insert card to ingest; (3) Record voiceover — takes, keep/discard, produce. Every screen: Get help, idle return home, nothing deleted before NAS copy, no accounts (name + email per job). Room TV: review, teleprompter, Phase 2 camera feed, casts.

## Phasing and next steps
Pilot (sermon podcast via Auphonic) → Phase 1 (room, audio gear, computer, kiosk flows) → Phase 2 (video).
Next steps: run two sermons through Auphonic free tier; noise-test the room; test P4next on Ubuntu; test two Display Cast Pros in web mode; talk to the IT manager; plan first three episodes (lead with a missionary check-in); write the one-page pitch; carry decisions to the booth repo `STATUS.md`.

## Open questions (with answers so far)
- Who approves episodes and videos? Not known.
- Can church funding cover a subscription on a church account? Yes.
- Where does the sermon podcast publish today? Subsplash.
- Recording release form, especially for children? Not known.
- Can UniFi's own casting send one laptop to several Display Casts? Not likely.
- Will the IT manager accept a non-Ubiquiti server? Maybe.
