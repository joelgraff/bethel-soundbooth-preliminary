> **Background snapshot** (claude.ai project, 2026-12-15). Not kept current. The master copies are in `media-room/docs/`: `decisions-log.md`, `kiosk-plan.md`, `development-plan.md`, `wizard-design.md`; where this page disagrees, they win.

# Church Media Room — Start Here

A self-serve media room in the church basement where volunteers can record a podcast, a performance or a voiceover, or produce a narrated slideshow or video, and leave with a finished file. Joel plans it, builds the acoustic treatment himself and runs it at first. It has to be documented well enough that others can use it, maintain it and rebuild it.

## Church context
- About 170–200 people attend; one Sunday service, plus weekly Bible studies. That is well above the U.S. median congregation (about 70 weekly, 2025) but below the size where churches usually have staffed media departments, so this room runs on volunteers.
- A dedicated media room is uncommon at this size. The pitch: uncommon, but cheap and tied to things the church already does.
- **Anchor use (proposed):** a weekly Bible study companion, either a recorded lesson or a short follow-up for people who missed it, shut-ins and Sunday workers. It gives the room a reason to be booked every week. Secondary uses: devotionals, pastor Q&A, missionary updates, announcement videos, testimony recordings, and member media projects (memorial slideshows, mission-trip and VBS videos). Community use is a possibility later, once the room is proven.

## Status (2026-12-15)
- **Code (2026-12-15):** the kiosk and wizard are built by a Claude Code project in the `media-room/` folder of the private soundbooth repo, `joelgraff/bethel-soundbooth-preliminary`. It works from exported copies of these docs (`media-room/docs/context/`) and its own build plan (`media-room/docs/kiosk-plan.md`). Nothing is bought or built yet.
- **Sermon podcast (decided 2026-12-15):** stays at the booth, which has its own wizard and uploads to Spotify for Creators. Milestone M1 is dropped here.
- **Build order (decided 2026-12-15):** M0, M2, M3 (widened to 1–3 mics), M5, M4, M6, so podcasting comes first.
- **Casting (decided 2026-12-15):** plumbed in, not built. Which machine would relay to the building's other TVs is still open.
- **Leadership (2026-12-09):** the idea was presented and generally well received ("innovative"). Leadership's interest centers on podcasting. **Next: a demo** of three podcast-route uses (round-table conversation, solo devotional or announcement, remote guest or "one recording, four outputs") on on-hand gear, with the kiosk replaced by a run card and post-production done by hand. See the 2026-12-09 decisions-log entry.
- **Room:** the basement storage room, a right trapezoid about 19 x 12.5 ft with a 7'3" tile drop ceiling, carpet, and paneling on two walls. It measured about 0.5 s of echo (target 0.3–0.4 s), is unaffected by the furnace and has no outside wall. The purple-wall classroom was dropped (1.8 s echo, furnace and outside noise).
- **Use cases (kiosk home screen):** Have a conversation; Record my voice; Record a performance; Make a video from photos and clips; Add media to a recording. They run on three routes underneath: podcast, audio, media video.
- **Layout:** Option B: one set with the guests' backs to the 12'6" paneled set wall, facing the kitchen wall. Three physical modes: table (podcast and narration), performance, VO booth. A 55–65" TV on the kitchen wall with C1 just above it; C2 and C3 on ceiling-grid mounts; kiosk edit desk on the kitchen wall. Joel's 8 panels go on the walls; 3–4 rolling gobos for the VO booth. A script display (tablet on a mic-stand mount plus a silent foot pedal) is proposed for VO.
- **Gear on hand:** Focusrite 2-channel interface, an older portable PreSonus mixer with USB (model to confirm), spare mics, an old Linux laptop (pilot kiosk), a TV from an unused room, Joel's 8 panels. Also an old Windows PC with a strong processor, to be evaluated as the Ubuntu kiosk.
- **Budget (estimate, 2026-12-15):** see the budget sheet. Pilot (6 months, on-hand gear) $0–200; Phase 1 (treatment, computer, camera C1, lights, mounts, card reader) $1,492–2,201, held to a $2,000 cap; Phase 2 (two more cameras and the video switcher) $1,065–1,359; maintenance about $170–190/yr. Not yet in the sheet: an AI API key (church account, low spending limit), Canva for Nonprofits (free), a small UPS (on the back burner), and savings if the Windows PC replaces the N150.
- **Software:** a production wizard on the media PC with a storyboard (not a timeline), a Canva door for one-off designs, and diagnostics on every screen. Design doc: `media-room/docs/wizard-design.md`. Development plan (milestones M0–M6 without M1, robustness first): `media-room/docs/development-plan.md`.
- **Publishing:** everything made in the media room, podcasts included, goes to Subsplash. Creators approve their own projects; designated admins decide what is published to Subsplash and upload it by hand (Subsplash's API is enterprise-level, about $800/month).
- **Room swap:** proposed to the church: move the stored items into the large room so no storage is lost.
- **Pilot:** runs on gear already on hand, before any money is approved. A free trial run in the storage room needs only the existing panels. The demo is the Pilot's first step.
- **Pitch:** ministry council brief for Leah: https://claude.ai/artifact/WdRzeqCFUtkZyCAHkX9xfD. Reworked 2026-11-30 (Joel's intro and FAQ edits, bullet list of uses, Pilot / Phase 1 / Phase 2 costs). Presented 2026-12-09.
- **Demo cameras:** Joel's DJI Osmo Action (wide) and iPhone SE (angle), each recording its own file. Demo plan: https://claude.ai/artifact/AMAzppdoVNNT6QZ6EzmmLY.
- **Waiting on:** the demo's date and audience; whether the storage room has an Ethernet drop; whether there's an outlet on the back wall; what heats the storage room; the hallway door test; REW sweeps in the storage room; clearing the stored items; TV purchase or donation; camera models; the PreSonus mixer's model and its USB multitrack on Ubuntu; the Windows PC's specs; the development plan's open decisions.

## Where things are
Live docs are the source of truth. Files under `claude/` are snapshots and may lag behind them.

| What | Where | Holds |
| --- | --- | --- |
| Decisions log | `media-room/docs/decisions-log.md` (moved; master) | Every decision so far, what's superseded, test results, next steps. Read first. |
| Budget sheet (live) | https://claude.ai/artifact/AgAc4X7e6gorJuzqSzM5rZ | Line-item cost estimate by phase, each line marked Quoted or Estimate (Nov 2026 prices) |
| Planning doc (live) | https://claude.ai/artifact/HQTgSCcBkTUF2mTMZgHoaN | Purpose, use cases, equipment, post-production pipeline, media computer, software stack, kiosk screens, phasing, open questions. **Room section, budget, equipment list, use cases and kiosk flow are out of date.** |
| Production wizard design | `media-room/docs/wizard-design.md` (moved; master) | Home screen and routes, storyboard, wizard screens, what's automated, QC and approval, architecture, AI engine, diagnostics, human touchpoints, scope guardrails |
| Development plan | `media-room/docs/development-plan.md` (moved; master) | Milestones M0–M6 with "done when" tests, failure handling table, repo and stack, testing, deployment and rebuild, diagnostics, working method, open decisions |
| Kiosk build plan (repo) | `media-room/docs/kiosk-plan.md` in the soundbooth repo | Hardware gates G1–G3, deployment steps, build order, casting plumbing, what's reused from the booth |
| Planning doc (snapshot) | `claude/media-room-planning-doc.md` | Condensed copy of the planning doc (out of date; no software stack or wizard) |
| Acoustic plan (live) | https://claude.ai/artifact/6qjjBfkRZmZAFGFjdAg7NP | **Written for the large room; out of date.** Panel build and re-measuring steps still apply. |
| Acoustic plan (snapshot) | `claude/media-room-acoustics.md` | Condensed copy of the above (out of date) |
| Concept drawings | https://claude.ai/artifact/Dfnb1P4tHJarQYCc2apboZ | Current boards: "Storage room, Option B (current)" and the performance/VO modes board. |
| Render brief | `claude/room-render-brief.md` | Storage room geometry, wall contents, doors, outlets and the Option B layout, written for drawings or a 3D model |
| Ministry council brief | https://claude.ai/artifact/WdRzeqCFUtkZyCAHkX9xfD | One-page pitch for Leah to present |

## Conventions
- **Wall names (storage room):** door wall (19'1", block, hallway doors D1 and D2), back wall (12'3", paneling), set wall (12'6", paneling, behind the guests), kitchen wall (angled, about 14'3", drywall).
- **Positions:** x along the door wall from the kitchen-wall corner; y from the door wall toward the back wall.
- **Doors:** D1 (32 in, starts 22 in from the kitchen-wall corner, swings out into the hallway); D2 (32 in, ends 16 in from the set-wall corner, swings into the room); kitchen door (24 in, in the corner beside D1, swings into the kitchen, normally blocked).
- **The large room** (old plan) keeps its old names: purple TV wall, coat-rack wall (furnace room door), window wall, door wall.
- **Phases (hardware and budget):** Pilot (6 months) = gear on hand, starting with the demo. Phase 1 = treatment, media PC and kiosk, TV mount, script display, camera C1 and lights. Phase 2 = video switcher and cameras C2 and C3.
- **Milestones (software):** M0–M6 in the development plan, without M1 (dropped 2026-12-15). M6 needs Phase 2 hardware.
- **Software:** everything runs on Ubuntu; code and configuration live in a subfolder of the soundbooth git repository, with a setup script.

## Key choices at a glance
- Dynamic mics for podcasts. A condenser for the VO booth goes into the recorder's fourth input.
- Zoom PodTrak P4next recorder, with one track per mic (now optional; the PreSonus mixer is tried first).
- Three cameras on fixed mounts, recorded separately on the Blackmagic video switcher (Phase 2). A script cuts to whoever is talking afterward; a live operator is possible later.
- One media PC running Ubuntu as the kiosk, wizard server, processing machine and script-view server (possibly the casting relay later): an Intel N150 mini PC, or Joel's old Windows PC if it passes evaluation.
- Production wizard: storyboard on a shared project file, rendered with MLT or editly (trial in M0); Auphonic API for audio cleanup and cuts (including an 80–100 Hz low-cut and hum reduction for the kitchen fridge's 58/116 Hz tone); whisper.cpp for transcripts; AI (church API key or local model) for drafting, write-ups and change requests; automated QC and diagnostics; creator approval; admins publish to Subsplash.

## Related
- **Soundbooth project:** a separate system that shares the git repository. The booth makes and publishes the sermon podcast itself. Its dashboard (already built: FastAPI, PIN login, health checks) is a pattern to reuse.
- **Raw materials to add as project files:** room photos and panoramas, clap and noise recordings (New Recording 14–25), Room EQ Wizard exports, and site measurements.

## Keeping this current
When a decision changes, update `decisions-log.md` and this page's Status section, and note which drawings or snapshots are now out of date.
