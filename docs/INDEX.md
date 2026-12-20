# Documentation index

Every document in this repo, with one line on what it's for. Start at the top. When you add or retire a
document, update this list. Plan for the whole documentation effort: `docs/planning/documentation-plan.md`.

## Start here

| File | What it's for |
|------|---------------|
| `portal/field-guide.html` | **Entry point for newcomers:** the illustrated Field Guide (also published as a Claude artifact); embeds the intro video |
| `docs/video/README.md` | How the Field Guide and the intro video are built, published and rebuilt |
| `SYSTEM-STATE.md` | **The truth** about how the booth works now: hardware, audio policy, video, services, displays |
| `STATUS.md` | Open items at the top, then a dated log of work |
| `AGENTS.md` | Rules for AI agent sessions on this machine |

## Volunteers (portal/content/)

| File | What it's for |
|------|---------------|
| `portal/README.md` | What is in `portal/`: the pages, the Field Guide, the front page |
| `portal/content/quick-reference.md` | A normal Sunday, the booth screen, the fix-it ladder, key commands |
| `portal/content/sunday-checklist.md` | Before / during / after the service, for the sound operator and the computer operator (draft) |
| `portal/content/glossary.md` | Shared glossary: every word the pages and videos use |
| `portal/content/booth-screen.md` | The booth screen: layout diagram, what each part does, keys, what to do if it looks wrong (draft) |
| `portal/content/fix-it-ladder.md` | The fix-it ladder: restart a part → restart the PC → carry on without it → record only (draft) |
| `portal/content/thursday-prep.md` | Thursday: building Sunday's FreeShow project (songs, sermon, media, announcements) (draft) |
| `portal/content/fix-sound.md` | Sound problems on stage: the operator's checks by instrument/mic, cheapest first; workarounds (draft) |
| `portal/content/fix-livestream.md` | Livestream problems: symptom → what to press (draft, docs-only) |
| `portal/content/events.md` | Weddings, funerals and other events: request, plan, run, reset for Sunday (draft) |
| `portal/content/podcast.md` | Make the sermon podcast: the wizard (Super+P), check start/end by ear, intro, title, make the MP3, upload (draft) |
| `portal/content/_template.md` | Template for new volunteer pages |
| `docs/sway-keys.md` | Sway key commands (the booth desktop) |

## Hardware and wiring

| File | What it's for |
|------|---------------|
| `docs/booth-capture-day.md` | Printable worklist for a booth day: photos, labels, exports, footage |
| `docs/equipment-and-connections.md` | Equipment inventory and physical signal chain; items marked NEEDS VERIFICATION |
| `docs/mixer-channel-map.yaml` | **Source of truth for the board:** 32 channels, mixes, DCA groups, back-panel cables, AVB sends, input patch, ear mixes, stage boxes (operator read-out 2026-11-22) |
| `docs/mixer-channel-map.md` | Readable page generated from the YAML by `docs/tools/gen-mixer-channel-map.py` (never edit by hand; `--check` tells you if it is stale) |
| `docs/podium-feedback.md` | Podium mic ringing: EQ cuts and sermon mutes that worked (2026-12-06), evidence, next steps |
| `docs/house-eq.md` | House matrix EQ: settings that sounded right (2026-12-13), why the room may want extra top end, what to check |
| `docs/piano-mics.md` | Stage piano mics (ch 15/16): current placement from photos, what the stream showed, what to try next |
| `docs/network/2026-12-20-internet-drops.md` | For IT: the 23 short internet drops (12-13..12-20), proof the stream failed, the path to Comcast, what to check (modem event log) |
| `docs/facebook-link.md` | Facebook link via Subsplash: silent disconnects, monthly check, how to reconnect (2026-12-06) |
| `docs/planning/architecture-docs-design.md` | Design note (proposal): "head to toe" architecture docs as layers (overview, component, cable card, board, software) from the two YAML sources; decisions for the operator at the end |
| `docs/architecture/README.md` | **Booth architecture, head to toe** (generated): components, cables still to verify; one page per component and one cable card per link, from `docs/signal-chain.yaml` + the channel map via `docs/tools/gen-architecture.py` |
| `docs/display-investigation-2026-07-12.md` | Display/output investigation notes |
| `docs/second-camera-plan.md` | Plan for a second camera |
| `docs/av-upgrades-roadmap.md` | Upgrade roadmap (extenders, displays, …) |
| `docs/ups-plan.md`, `docs/church-power-backup-plan.md` | Power protection plans |

## Software, the PC and the dashboard

| File | What it's for |
|------|---------------|
| `dashboard/README.md` | The control dashboard and cockpit widgets |
| `dashboard/docs/agent-tools.md` | History: the retired dashboard chat panel's tool list |
| `docs/sway-booth-plan.md`, `docs/dp1-desktop-cockpit-plan.md` | Desktop layout design |
| `docs/spotify-frontend-plan.md` | Spotify front-end plan |
| `docs/upstream/freeshow-hw-decode-probe.md` | Draft upstream report (FreeShow decode probe) |
| `docs/ubuntu-26.04-upgrade-login-incident.md` | What broke in the last Ubuntu upgrade, and how to upgrade safely |
| `docs/system-analysis-2026-11-08.md` | System analysis and follow-ups |

## Maintenance, recovery and continuity

| File | What it's for |
|------|---------------|
| `docs/steward/troubleshooting-method.md` | How to troubleshoot: name it, follow the signal, cheapest first, work around during the service |
| `docs/steward/cable-management.md` | Cable management and stage maintenance; labelling scheme and spares kit (proposals) |
| `docs/duties.md` | Duty register: every recurring task, who, how often; budget, accounts, people the booth works with |
| `docs/planning/continuity-plan.md` | Running and maintaining the booth without the current operator: people, accounts, fallbacks |
| `docs/planning/documentation-plan.md` | The documentation and tutorial plan (modules, videos, booth-visit worklist, questions) |
| `replicability/README.md`, `replicability/REBUILD.md` | Rebuilding the PC; provisioning scripts |
| `docs/church-backup-plan.md` | Backups |
| `docs/claude-remote-continuity.md` | Reaching the booth's Claude session remotely |
| `docs/MULTI-SESSION.md` | How several agent sessions share this repo |
| `docs/handoffs/` | Archived session handoffs |
| `docs/status-archive-2026.md` | Older STATUS log entries |

## Planning (future work)

| File | What it's for |
|------|---------------|
| `docs/planning/sermon-podcast-wizard.md` | Sermon podcast wizard: design note, Phase 0 findings, operator decisions, Phases 1-3 as built (render script, prep job, wizard panel), back catalog |
| `docs/planning/shared-tv-casting-plan.md` | Casting to TVs around the building |
| `docs/planning/subsplash-notifications-api.md` | Subsplash push notifications for volunteer alerts |
| `docs/planning/telegram-troubleshooting-bot.md` | Telegram group bot that diagnoses booth problems; per-user rights, approved actions (plan) |
| `docs/planning/operator-enablement.md` | Pointer (moved into the continuity plan) |

## Media room (separate system, `media-room/`)

This repo is the master for the media room's hardware and software (since 2026-12-15).

| File | What it's for |
|------|---------------|
| `media-room/AGENTS.md` | Rules for media room work: read order, working rules, what's decided and open |
| `media-room/docs/decisions-log.md` | Every media room decision, newest first (the master record) |
| `media-room/docs/kiosk-plan.md` | Build status, hardware gates G1–G3, deployment, the room TV, reuse from the booth, render engine trial |
| `media-room/docs/development-plan.md` | Milestones (M0, M2, M3, M5, M4, M6), failure table, stack, testing, definition of done |
| `media-room/docs/wizard-design.md` | The production wizard: tiles and routes, storyboard, screens, pipeline, approval, AI limits, architecture |
| `media-room/docs/runbooks/kiosk-pc-install.md` | Installing Ubuntu beside Windows on the media PC: Joel's steps at the PC, then what Claude Code does over SSH |
| `media-room/deploy/bench.sh` | G2 acceptance test for the media PC (hardware info, whisper, render, recording, load) |
| `media-room/docs/ui-roadmap.md` | Media room kiosk UI: one path for every project, screen inventory, the look, roadmap UI-0 to UI-6 (approved; look: C's layout) |
| `media-room/prototype/README.md` | Media room UI-1: the clickable prototype of the recording flow on the kiosk and TV; keys, what's pretend, the three-person test |
| `media-room/deploy/kiosk/README.md` | Media room screens: designing the seamless panels (`panels.json`), admin mode to a GNOME desktop and back |
| `media-room/docs/context/` | Background snapshots from the claude.ai project (README, demo plan, render brief, mockups, older plans); not kept current |

## Tutorial build files

| File | What it's for |
|------|---------------|
| `docs/video/build-video.py`, `scenes.html`, `render.js`, `clone-tts.py` | Intro video pipeline |
| `docs/video/voice-calibration-script.md`, `voice-compare.py`, `voice-pack.py`, `atem-score.py`, `atem-pick.py` | Narration voice tuning (AI vs operator reading) |
