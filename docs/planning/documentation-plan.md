# Soundbooth documentation and tutorial plan

Status: **draft for the operator's review**, 2026-11-18. Companion to `continuity-plan.md`. That plan
covers people, accounts and fallbacks; this one covers **what gets written, filmed and recorded**, in what
order, and how it is kept true.

---

## 1. Goal and the test for "done"

**Goal.** Someone who knows nothing about sound, video or Linux can learn to run a Sunday, keep the booth
healthy, fix common faults and plan changes **without any former operator or manager in the room**. The AI
agent on the booth PC handles troubleshooting and guidance. The documentation is what keeps the agent
accurate and what the person reads, watches and follows.

**Done means four tests pass, each run by someone who has not been taught in person:**

| Test | Who | Passes when |
|------|-----|-------------|
| T1. Sunday | A new volunteer, using only the guide, the videos and the dashboard chat | Runs a whole service (sound for PC playback, slides, stream, recording, end of service) with no help |
| T2. Fix | A new volunteer | Clears 5 staged faults (e.g. no PC sound at the board, overflow TV black, stream not starting) using the fix-it ladder and the agent |
| T3. Maintain | A trainee steward | Does the weekly, monthly and quarterly tasks from the maintenance docs, with the agent |
| T4. Change | A trainee steward | Plans and carries out a small change with the agent (e.g. add a display, move a cable): the docs are updated as part of the change |

These are the drills in `continuity-plan.md` section 12, made measurable. Each failure becomes a doc fix.

---

## 2. Principles

1. **One entry point.** The Field Guide (page + ~5 min intro video) is the front door. Every other doc and
   video is reachable from it in two clicks, and says where it sits ("You are here: Sound → The board").
2. **Never assume knowledge that hasn't been taught.** Every module lists its prerequisites (by link). A
   word appears in the glossary before it is used without explanation. Videos follow the same chain.
3. **Layers, not one big manual.** Each topic has up to four depths: *What it is* (overview), *How to use
   it* (procedure), *How to fix it* (fault table + agent prompt), *How it works* (steward depth).
   A volunteer can stop at layer 2.
4. **One source of truth.** `SYSTEM-STATE.md` and `docs/equipment-and-connections.md` hold the facts.
   Tutorials explain them; they never introduce a fact that isn't in those files first.
5. **Length follows purpose** (section 5): 30-second fix clips, 2–4 minute procedures, 5–8 minute
   concept explainers, 15–25 minute steward deep dives.
6. **The agent is a first-class reader.** Docs are written so the agent can quote them, link them and act
   on them (section 7). Every fix-it entry ends with "what to ask the agent".
7. **Plain language.** Short sentences, one action per step, the real button or label in **bold**, a photo
   or screenshot for every physical step.
8. **Verified, dated, owned.** Each page carries a "last verified" date and how it was verified (at the
   booth, from the live system, from memory). Unverified facts are marked, never presented as fact.
9. **Safe to publish.** No passwords, PINs, stream keys, IP addresses, street addresses or personal names
   in anything shown to volunteers. Secrets stay in LastPass and local config files.
10. **AI voice is disclosed.** Narration in the operator's cloned voice keeps the watermark on and a
    visible "AI-generated voice" note wherever it plays.

---

## 3. Audiences and learning paths

| Audience | Needs | Path (in order) |
|----------|-------|-----------------|
| **Newcomer / visitor** | What the booth is for, who to ask | Intro video → Field Guide "big picture" |
| **Sunday operator** | Run a normal service, recover from common faults | Intro → Operate track (O1–O8) → Fix-it ladder → drill T1/T2 |
| **Assistant / slides-only volunteer** | FreeShow only | Intro → O3 Slides → FreeShow fix clips |
| **Musicians** | Their in-ear mix (EarMix 16M) | One handout + one 3-minute video |
| **Steward (maintainer)** | Weekly/monthly/quarterly care; work with the agent; change control | Operate track → Understand track (U1–U9) → Maintain track (M1–M10) → Change track (C1–C4) → drills T3/T4 |
| **Account owner** | Where the keys are, who to appoint | One page: accounts, vault, succession (from the continuity plan) |
| **Church IT** | Network, NAS, Wi-Fi needs of the booth | One page: network map, backup share, what not to change |
| **The AI agents** | Accurate facts, procedures, limits | SYSTEM-STATE, equipment doc, runbooks, fault tables (section 7) |

---

## 4. Structure of the documentation

```
Field Guide + intro video  (entry point: what, who, where everything is)
│
├─ OPERATE    — a Sunday, step by step                     (volunteers)
├─ UNDERSTAND — how sound, picture and the stream flow    (curious volunteers, stewards)
├─ FIX        — symptom → cause → fix, plus "ask the agent" (everyone)
├─ MAINTAIN   — calendar, procedures, backups, updates    (stewards)
├─ CHANGE     — planning and making changes with the agent (stewards)
└─ REFERENCE  — inventory, wiring, channel map, settings, glossary, contacts
```

Where it lives: **source in this repo** (`portal/content/` for volunteer pages, `docs/` for steward and
reference material); published copies for reading anywhere (section 8).

### 4.1 Module list

Status key: ✅ exists and current · ◐ partial or stale · ○ missing · 📍 needs a booth visit.

**OPERATE** (volunteer)

| # | Module | Doc | Video | Status | Sources / gaps |
|---|--------|-----|-------|--------|----------------|
| O0 | Booth tour: what each box is and where it sits | Field Guide | Intro (5 min) ✅; real-footage tour (4 min) | ◐ 📍 | Needs real photos + footage |
| O1 | Before the service: power-on order, what "ready" looks like | Checklist card | 2 min | ◐ 📍 | `quick-reference.md` "A normal Sunday"; board-before-PC rule |
| O2 | The booth screen: windows, Sway keys, widgets, dashboard | Page + key card | 4 min screen recording | ◐ | `docs/sway-keys.md`, Field Guide; screen recording |
| O3 | Slides with FreeShow: shows, songs, media, Primary vs Stage | Page | 5 min + clips | ○ | Who builds the shows? (Q-section) |
| O4 | Playing music and video sound (Spotify, FreeShow audio, ch 21) | Page | 3 min | ◐ | SYSTEM-STATE audio policy |
| O5 | The livestream: countdown, auto start, watching it, ending it | Page | 4 min | ◐ | Widget behaviour, camera-off ends stream |
| O6 | Camera: presets, moving it, when not to | Page | 3 min | ○ 📍 | Preset list 1–9, who moves the camera |
| O7 | Recording: ATEM recording, stream-audio FLAC, where files go | Page | 2 min | ◐ | SYSTEM-STATE ATEM record + stream-audio |
| O8 | End of service: stop stream, recording, power-off order | Checklist card | 2 min | ◐ 📍 | |
| O9 | The board for PC operators: the faders a PC operator touches | Page | 4 min real footage | ○ 📍 | Channel map; is the PC operator also the sound mixer? |
| O10 | Live mixing basics (if the same person mixes the band) | Separate series | 3–5 clips | ○ 📍 | Scope decision (Q-section) |

**UNDERSTAND** (concepts; no commands)

| # | Module | Video | Status |
|---|--------|-------|--------|
| U1 | Signal types: sound, picture, stream, control (the colour code) | 4 min animated | ◐ (in intro) |
| U2 | Sound: stage → stagebox → AVB → board → amps → speakers; in-ears | 6 min animated + real | ○ 📍 |
| U3 | PC sound: Mixer, channel 21 line-out, USB return as spare | 4 min animated | ◐ |
| U4 | Picture: camera, slides, the ATEM, the screens (four PC outputs) | 6 min | ◐ |
| U5 | The livestream: stream mix (FlexMix 1–2) → ATEM → PC → Subsplash | 5 min | ◐ |
| U6 | The booth PC: what runs automatically, services, health, the dashboard | 6 min | ○ |
| U7 | Network: booth network, ATEM/camera control, internet, Wi-Fi | 4 min | ○ 📍 |
| U8 | Power: what's on which circuit/strip, UPS (when bought), safe order | 3 min | ○ 📍 |
| U9 | The AI agents: dashboard chat vs maintenance agent, what each can do | 4 min | ○ |

**FIX** (everyone)

| # | Module | Format | Status |
|---|--------|--------|--------|
| F0 | The fix-it ladder (restart a part → reboot → no-PC mode → record only) | Laminated card + 3 min video | ◐ (continuity plan, guide) |
| F1 | Symptom index: "no PC sound in the room", "stream not live", "overflow TV black", "slides frozen", "camera won't move", "clicking on stream", … | One page per symptom + 30–90 s clip each | ◐ (scattered in STATUS / memory notes) |
| F2 | Talking to the agent: how to describe a problem, what it can and can't see, approving its actions | Page + 4 min video | ○ |
| F3 | No-PC mode (laptop OBS stream, laptop slides, ATEM record, HDMI bypass) | Page + 6 min real footage | ○ 📍 (fallback not built yet) |
| F4 | Known hardware quirks: PreSonus USB port, power-on order, ATEM single opener, extender resets | Page | ◐ |

**MAINTAIN** (steward)

| # | Module | Video | Status |
|---|--------|-------|--------|
| M1 | Maintenance calendar (after service / weekly / monthly / quarterly / yearly) | 5 min | ◐ (continuity plan) |
| M2 | Health check and reading its output | 6 min screen recording | ◐ |
| M3 | Updates: monthly apt, held packages, release upgrades | 8 min | ○ |
| M4 | Backups: config backup, NAS, disk image (Clonezilla) and restoring | 10 min real footage | ○ 📍 (image not set up) |
| M5 | Recordings housekeeping: ATEM T9 copy-off, FLAC, disk space | 4 min | ○ |
| M6 | Firmware: board, ATEM, camera, BIOS — versions, tools, rules | Page per device | ○ 📍 |
| M7 | Displays and extenders: layout guard, replacing an extender, cabling | 6 min | ○ 📍 |
| M8 | Accounts and access: which accounts exist, where secrets live (no secrets in the doc) | Page | ◐ (continuity plan) |
| M9 | Weekly duties from the duty register (podcast, IEM training, cable care) | Page per duty | ○ |
| M10 | Rebuilding the PC from scratch (`REBUILD.md`, installer `--check`) | 20 min deep dive | ◐ |

**CHANGE** (steward + agent)

| # | Module | Status |
|---|--------|--------|
| C1 | How changes are made: repo, installer, one change per week, no changes Fri noon – Sun 13:00 | ◐ |
| C2 | Planning a change with the agent: write the goal, agent drafts a plan, review, test, update docs | ○ |
| C3 | Keeping the docs true: the "update SYSTEM-STATE first" rule, doc checks (section 9) | ○ |
| C4 | Worked examples (filmed): adding a display; replacing a cable run; a new FreeShow version | ○ |

**REFERENCE**

| # | Item | Status |
|---|------|--------|
| R1 | Equipment inventory (make, model, serial, location, purchase year, manual link) | ◐ 📍 |
| R2 | Wiring: every cable, both ends, label, run length — with diagrams | ◐ 📍 |
| R3 | Mixer channel map, buses (FlexMix, aux, mains), scenes | ○ 📍 (`docs/mixer-channel-map.md` never created) |
| R4 | Stagebox input patch (which mic goes where) | ○ 📍 |
| R5 | ATEM input/output map, settings export | ◐ 📍 |
| R6 | Camera presets 1–9 with stills | ○ 📍 |
| R7 | PC: ports (labelled photo), outputs, services list, scripts list | ◐ |
| R8 | Network map (no addresses in the published copy) | ○ 📍 |
| R9 | Power map: circuits, strips, UPS | ○ 📍 |
| R10 | Glossary (one, shared by guide, videos and agent) | ◐ (guide glossary) |
| R11 | Vendor and support contacts (roles, not people) | ○ |
| R12 | Manuals library (PDFs: 32SX, ATEM Mini Extreme, PT12X, NSB, EarMix, amps, extenders) | ○ |
| R13 | Decision log: why things are the way they are (from STATUS history) | ○ |

---

## 5. Video catalogue: kinds and lengths

| Kind | Length | Made with | Narration | Examples |
|------|--------|-----------|-----------|----------|
| **Entry overview** | 4–6 min | Animated scenes (existing pipeline) | Cloned voice | Intro (done) |
| **Concept explainer** | 4–8 min | Animated scenes + a few real shots | Cloned voice | U2 Sound path, U5 Livestream |
| **Procedure** | 1–4 min | Real footage (phone on a tripod) or screen recording, on-screen step numbers | Cloned voice, or live voice | O1 Power-on, O8 End of service |
| **Fix clip** | 30–90 s | Screen recording or footage, one symptom only | Cloned voice | "No PC sound in the room" |
| **Steward deep dive** | 15–25 min, with chapters | Screen recording at the booth, agent session shown | Live or cloned voice | M4 Disk image, M10 Rebuild |
| **Recorded drill** | as long as it takes | A real drill, lightly edited | Live | T2 fault drill |

Rules for every video: chapters for anything over 5 min; captions (`.srt`) for all; title card states the
audience and prerequisites; last card points to the next module and the written page; a date and "verified
on" in the description so stale videos are easy to find.

**Production pipeline** (extend what exists in `docs/video/`):
- Animated: `scenes.html` + `build-video.py` generalised to one script file per video (`docs/video/<id>/lines.py`),
  shared scene library (board, ATEM, PC, screens).
- Screen recordings: `wf-recorder` on Sway at the booth (weekday only), cursor highlighted, cropped to DP-1.
- Real footage: phone at 1080p30 landscape; a shot list per video (section 10.3); raw files in `~/Videos/raw/`,
  never in git.
- Captions: generated from the narration `LINES` (exact text, real timings) — free for animated videos;
  speech-to-text for live-voice videos, then checked.
- Re-rendering: cached per line, so a fact change re-speaks only that line (as done 2026-11-18).

---

## 6. Writing standard

- Page template: **Purpose** (one line) · **Before you start** (prerequisites, links) · **Steps** (numbered,
  one action each, photo per physical step) · **How you know it worked** · **If it didn't** (link to FIX) ·
  **Ask the agent** (a ready-made prompt) · **Last verified** (date, how).
- Reading level: aim for Grade 8 or below on volunteer pages (checked with a readability tool).
- Name things the way they are labelled at the booth (the label maker label, the dashboard tile, the
  board's channel name). Every label used in a doc must exist physically or on screen.
- Neutral pronouns; roles, not people ("the steward", "the operator").
- Printed cards: O1, O8, F0, Sway keys — A5, laminated, kept at the booth, with a QR code to the online page.

---

## 7. The AI agent's part

The goal says the agent carries much of the expertise. That only works if the agent's knowledge is
**complete, current and safe to act on**.

1. **Agent-readable docs.** Fault tables in a fixed shape (symptom → checks → likely cause → fix → risk →
   needs a human at the booth?). The agent quotes the matching entry instead of improvising.
2. **Dashboard chat (Sunday helper) gets the volunteer docs.** Today its `read_doc` allowlist is four files
   (`dashboard/docs/agent-tools.md`). Extend it to the OPERATE and FIX pages, still a fixed allowlist.
3. **Maintenance agent gets a map.** One index file (`docs/INDEX.md`) listing every doc with a one-line
   purpose, so a fresh session finds the right file fast. AGENTS.md points to it.
4. **Agent tells people what it can't see.** Every physical check in a fault entry says "ask the person to
   look at …" with the photo to compare against (R2, R7).
5. **Guidance mode.** A "teach me" prompt pattern: the agent walks a newcomer through a module, checking
   understanding, and links the video. Written as a short how-to (F2) plus a section in AGENTS.md.
6. **Change planning.** C2 gives the agent a checklist: goal, affected parts (from R1/R2), risk, test,
   rollback, docs to update, no-change windows.
7. **Rules for non-expert humans in the loop** (from the continuity plan): maintenance mode by default,
   explain each step, approval before acting, stop for physical checks, update SYSTEM-STATE before fixing.
8. **Test the agent too.** For each drill fault (T2), run the agent with only a volunteer's description and
   check it reaches the right fix entry. A wrong answer is a doc bug.

---

## 8. Publishing and access

| What | Where people read it | Notes |
|------|----------------------|-------|
| All source | This repo | Truth; reviewed with each change |
| Volunteer pages + Field Guide | Booth PC portal (works offline) **and** an online copy reachable from a phone | Online host to decide (Q-section) |
| Videos | Unlisted/private host that plays on phones (Subsplash media or YouTube unlisted) + local copies on the booth PC | The guide's built-in player failed on some phones |
| Printed cards | At the booth, laminated, with QR codes | Reprint when changed |
| Steward docs | Repo (GitHub) + booth PC | Repo moves to church ownership (continuity plan Phase 1) |

Offline copies matter: the guide must work at the booth when the internet is down, which is also when it is
most needed.

---

## 9. Keeping it true

- **Single sources.** Tutorials link to or quote `SYSTEM-STATE.md` / reference docs; no second copy of a fact.
- **Doc check script** (`tests/doc-check`): every screen label, service name, script name and file path
  mentioned in a doc must exist (dashboard labels, `systemctl --user` units, `~/bin` scripts). Run by the
  health check weekly and before publishing. Catches drift like "Sanctuary TV Display" → "Overflow TV Display".
- **Change rule.** A change isn't finished until the affected modules (found via an index of which module
  mentions which part) are updated and their videos flagged for re-render.
- **Quarterly review.** A steward and the agent walk the module list, re-verify anything older than 6 months,
  and re-run one drill.
- **"Last verified" on every page**, and a list of pages overdue for review in STATUS.md.

---

## 10. Booth visit worklist (needs someone on site)

### 10.1 Verify and record (fills R1–R9)

- [ ] Every rack/booth device: make, model, serial, firmware version, photo of front and back
- [ ] PC back panel: photo; label the PreSonus USB port (motherboard), ATEM USB port (Renesas card), DP-1..4, line-out
- [ ] Board: photo of the whole surface and back; channel labels 17–24 (missing); ch 26 blank?; two "Ac Gtar" on 2 and 4?
- [ ] Board buses: what each FlexMix, aux and main output feeds (FlexMix 1–2 = stream mix confirmed; which physical outputs, which ATEM inputs)
- [ ] Which board outputs feed the Crown XLS202 and Peavey GPS 2600; which Bose speakers on which amp channel
- [ ] NSB 16.8 stageboxes: which is stage left/right, which inputs carry which sources, channel ranges over AVB
- [ ] Behringer DI and TD-27 routing
- [ ] Wireless mics: receivers, count, frequencies band, batteries routine
- [ ] ATEM: what is on each HDMI input and output; settings export (needs the MacBook)
- [ ] SDI→HDMI converter: make/model and where it sits
- [ ] Camera 3 tap: splitter or extender output? Front TVs fed through the ATEM — confirm
- [ ] Extenders: every TX/RX, which port to which TV, run lengths if known, power supplies
- [ ] Nursery TV and conference room TV: model, inputs, what feeds them
- [ ] Network: switch(es) in the booth, which ports go where, Wi-Fi access point used by the booth
- [ ] Power: which strip/circuit feeds what; anything on a switched outlet
- [ ] Spares on hand (cables, extenders, batteries)
- [ ] Label everything with a label maker, matching names in R2 (bring a label list printed from the repo)

### 10.2 Export settings (fills R3, R5, R6)

- [ ] Board scenes / project file (Universal Control, MacBook)
- [ ] ATEM settings XML (ATEM Software Control, MacBook)
- [ ] Camera presets 1–9: a still of each + what it's for
- [ ] FreeShow settings and show library backup

### 10.3 Film (raw footage for O0, O1, O6, O8, O9, U2, F3, M4, M7)

- [ ] Walk-around tour of the booth and the room: board, rack, PC, screens, camera, stage boxes, TVs outside
- [ ] Power-on sequence and power-off sequence, start to finish
- [ ] The faders a PC operator touches (ch 21, stream mix master, mains)
- [ ] Moving the camera / recalling a preset, from the widget and (if used) the joystick
- [ ] ATEM front panel: switching cameras, record button, what the lights mean
- [ ] Each TV location, showing what it should look like during a service
- [ ] (Later, when built) the no-PC fallback, end to end

---

## 11. Phases

| Phase | Weeks | Delivers | Needs |
|-------|-------|----------|-------|
| **0. Agree the plan** | 1 | Answers to section 12; scope decided; video host chosen; module list frozen for v1 | Operator, remote |
| **1. Foundations** | 1–3 | Page template, glossary, `docs/INDEX.md`, doc-check script, captions for the intro, guide links to a phone-friendly video copy | Remote |
| **2. Booth capture day(s)** | 2–4 | Section 10 done: photos, labels, exports, raw footage; R1–R9 filled | **On site**, ~1 day, plus the MacBook |
| **3. Operate + Fix (volunteer core)** | 3–8 | O1–O9, F0–F2, F4 pages; procedure videos and fix clips; printed cards; dashboard chat reads them | Weekdays only for recordings |
| **4. Test with a newcomer** | 8–9 | T1 and T2 run with someone new; fixes from what went wrong | A volunteer who hasn't been trained |
| **5. Understand track** | 6–12 | U1–U9 explainers (animated + real shots) | Remote mostly |
| **6. Maintain + Change** | 9–16 | M1–M10, C1–C4, deep dives; disk image and fallback documented as they are built | Steward trainee; ties to continuity Phases 2–3 |
| **7. Steward handover test** | 16–20 | T3 and T4 with the trainee; agent tested on drills; gaps fixed | Trainee, operator absent |
| **8. Ongoing** | — | Quarterly review, doc check weekly, re-renders on change | Steward + agent |

The order puts the **Sunday operator material first**, because a Sunday without help is the most likely
first need, and the booth capture early, because almost every module depends on photos and verified wiring.

---

## 12. Questions for the operator

Answer by number; "don't know" is a useful answer (it becomes a booth-visit item). Round 1 (★) shapes the
plan; the rest can come as the work reaches them.

### Scope and people
1. ★ Who runs a Sunday today: one person doing PC + sound mixing, or separate people (sound board, PC/slides, camera)?
2. ★ Should the tutorials teach **live mixing** (gain, EQ, monitors, mixing a band) or only what a PC/stream operator touches on the board?
3. ★ How many volunteers will use this in the next six months, and roughly how comfortable are they with computers?
4. Who prepares the FreeShow slides (songs, sermon notes, announcements) — the operator on Sunday, or someone during the week? Should that workflow be documented?
5. Is the trainee steward available for the booth capture day and the drills? Weekday availability?
6. Are there other services or events (weddings, funerals, midweek, youth) that use the booth differently?

### Publishing
7. ★ Where should volunteers read the guide on their phones? (Claude artifact as now, a Subsplash page, Google Drive/Sites, a church website page, GitHub Pages — anything private-but-easy?)
8. ★ Where should videos live: Subsplash media (unlisted), YouTube (unlisted), Google Drive?
9. Should anything be public (e.g. the intro video for prospective volunteers), or all private?
10. Printed laminated cards at the booth — wanted? Any label maker or printer available?

### Voice and style
11. ★ Keep your cloned voice for all narrated videos, or use it for overviews only and live voice for procedures?
12. Are you willing to appear on camera / have your hands filmed, or should footage avoid people?
13. Any church branding (logo, colours, name) wanted on the guide and videos, or keep it neutral?

### Facts to confirm from memory (a booth visit will check them)
14. FlexMix 1–2 → ATEM: which ATEM inputs (the 3.5 mm mic inputs, or embedded in an HDMI input)? Any adapter/DI between?
15. Who controls the stream-mix level during a service, and is it different from the house mix (e.g. more music, less room)?
16. What feeds the house amps (main L/R, a FlexMix, a subgroup)? Sub on an aux?
17. Wireless mics: how many, what brand, who changes batteries and when?
18. Is the camera moved during the service, and by whom (widget, joystick, ATEM software)?
19. Who switches the ATEM during a service (camera vs slides to the front TVs and stream)? Is there a usual pattern?
20. Are the front TVs fed through the ATEM's HDMI output today (continuity plan lists this as unconfirmed)?
21. Is there anything you do every Sunday that isn't on the dashboard or in the quick reference?
22. What goes wrong most often on Sundays, in your experience, in rough order? (Drives the fix clips.)

### Maintenance and the agent
23. ★ Which agent should a volunteer reach first on a Sunday: the dashboard chat (needs a church API key) or the Claude app on their phone connected to the booth? Is a church Claude account in progress?
24. What do you do monthly or yearly that the docs should cover (from the duty register idea)?
25. Should the docs cover the podcast (Spotify) workflow now, or after it's revived?
26. How much should a steward be able to change on their own vs. ask a second person (continuity rule 5)?

---

## 13. Immediate next steps (no booth needed)

1. Operator answers the ★ questions.
2. Create `docs/INDEX.md` and the page template; start the shared glossary.
3. Add `.srt` captions to the intro video (from the narration lines).
4. Draft F0 (fix-it ladder) and the symptom index from STATUS history and the memory notes.
5. Print the section 10 worklist for the booth visit.
