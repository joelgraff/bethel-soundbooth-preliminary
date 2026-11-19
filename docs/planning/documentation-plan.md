# Soundbooth documentation and tutorial plan

Status: **draft**, 2026-11-18; round 1 questions answered the same day (section 1a). Companion to
`continuity-plan.md`. That plan covers people, accounts and fallbacks; this one covers **what gets written,
filmed and recorded**, in what order, and how it is kept true.

---

## 1a. Decisions so far (operator, 2026-11-18)

| Topic | Decision |
|-------|----------|
| Sunday crew | **Two roles**: **sound operator** (the board) and **computer operator** (PC, FreeShow, ATEM, camera). One person can do both, but not well. The sound operator is hands-off during the sermon and can step out during the worship set (3–4 songs in a row), so they are the one who chases problems. |
| Live mixing | **Must be covered** as a deep-dive track (MIX): operating the 32SX, EQ, compression, FX, buses. Doesn't need to be exhaustive, but every part of the board gets documented. |
| Audience size | 3–4 volunteers; all comfortable with computers, at different levels. |
| Where docs live | **Local first:** served by the booth PC as a local web site, reachable from any Wi-Fi device on the booth subnet. **Subsplash second**, only if its access control is good enough. |
| Where videos live | Local copies on the booth PC (served with the docs); Subsplash too, ideally. |
| Narration | **Compare first:** the AI and the operator read the same calibration script (`docs/video/voice-calibration-script.md`), judged side by side. The operator is willing to record. Speech: Midwestern, nothing strongly regional. **The operator's cloned voice** for production efficiency; live voice-over only once a script is fixed. Current quality issues (pacing, inflection, inconsistent "ATEM") need a voice workstream (section 5a). **"ATEM" is always "AY-tem"** (long A, stress on the first syllable). |
| AI agent | **Retire the dashboard chat** (proposed). One Claude session on the booth PC, reachable from the phone app and visible on the desktop, serves Sunday help and maintenance alike. |
| ATEM + camera | Run by the **computer operator**. Camera PTZ through the booth's own camera widget; ATEM switched by hand, recording by the widgets. |
| Most common fault | **Livestream failures.** Also: **overflow TVs very quiet** — the Sony doesn't keep its volume in step with its Klipsch soundbar; fix is TV volume to 0, then back up. |
| Events (typical year) | **5 funerals, 2 weddings, 2 recitals, 2 graduations, 1 week-long AWANA event, the annual congregational meeting.** Notice: funerals ~1 week, weddings ~1 month, others 1 week to 2 months. The operator talks to the organizer about their needs today. |
| Event policy (current practice) | **Fees** for funerals, weddings and other third-party uses. **Everything recorded locally by default**; recordings given to the organizer however they like. **Streaming on request**, with consent from the designated event organizer; usually an **unlisted Subsplash landing page** per event (information, media, unlisted live stream). |
| Music licensing | The church has streaming licences, but YouTube/Facebook didn't honour them (DMCA takedowns anyway), so the **digital CCLI licence was discontinued** and streams go to **Subsplash** only. |
| Event request form | A long-standing idea: a web form where organizers submit needs and upload media or links. In scope here (E1). |
| Computer operator extras | Handles incidental requests (slideshows / movies on the overflow TVs) and gets ready for the service, including **arranging the stage and microphones** (ideally in the days before). Arrive **30 min** early with little or no setup, **1 hour** in most cases. |
| Board scenes | **Not used today.** Events between Thursday rehearsal and Sunday need re-wiring, moved mics and changed board settings, and that **regularly causes problems on Sunday.** A Sunday baseline (scene + stage layout + reset checklist) is a priority (section 4.2). |
| Round 3 (2026-11-18) | **Stage layout is the same every week** (one stage plot = the baseline). **Sunday baseline board scene: approved** (test on a weekday). Subsplash forms: operator believes the plan has them, **to verify**. **Recordings to organizers:** MP4 on a USB stick or file sharing today; could become an unlisted Subsplash upload with a link. **Events: all booth staff should be able to run one** (the operator runs most today). **Weddings:** the operator wears a **headset to talk to the coordinators** through the parts of the ceremony. **Photographers** sometimes want to record straight off the board; the operator would rather give them the board's **stereo USB capture** instead. **AWANA week:** unique presentations and music each night; a production that needs **one dedicated operator**. **Capture day:** schedules vary; the operator often takes time off work for booth days; a retired volunteer is occasionally available. |
| Round 4 (2026-11-18) | **Overflow-TV slideshows/movies:** played in **FreeShow full screen on Camera 3** (through the ATEM program). **Wedding headset:** inexpensive wireless headsets (brand not recorded), **not connected to the board**; tying them into talkback is a possible later idea, not a need. **Events without a stream are recorded on the ATEM.** A separately startable local recording of USB 33/34 (for events) is wanted but is **a separate feature, outside this plan** (STATUS open item). |
| Round 5 (2026-11-18) | **Subsplash ends an event ~90 s after our stream stops; an ended event can't be restarted** → "keep the stream open" is the first rule on the livestream page. ATEM recordings are copied **over the booth network** from the ATEM. Most common stream fault: **drops mid-service** (internet failures; viewers then may hear doubled audio); a recent audio dropout was the one-off ATEM USB buffer problem. **Event fees** are set by the office coordinator or pastor, whoever meets the third party. |
| Duties interview 1 (2026-11-18) | **Thursday prep** (FreeShow project named by Sunday's date; songs texted by the worship leader; sermon, media; the **announcements slideshow on a network drive is the item most often forgotten**), mic dial-in at rehearsal, fixing last week's problems, AI-assisted improvements, planning stage changes around events. Monthly maintenance happens only when remembered → needs a calendar. Budget ~$2,500/yr equipment line in the Worship Commission budget (coordinator tracks; finance lead for overspend); subscriptions separate. Recorded in `docs/duties.md`. |
| Interviews 2–3 (2026-11-18) | **Cable management** (rats' nests, right lengths, shorter runs, spares; only length labels today; vocal mics move most; pulpit/stage gear moved a couple of times a year; drum and DI-rack line connections the usual faults; batteries forgotten) → `docs/steward/cable-management.md`. **Troubleshooting** (the operator's checks by instrument; work around during the service; headphones + splitter for EarMix; Claude for booth/PC, rarely stage; others only in their own domain; everyone else waits on the operator) → `portal/content/fix-sound.md`, `docs/steward/troubleshooting-method.md`. Idea: rack-mount 32SX at stage right (roadmap A9). |
| Booth Wi-Fi | A password-protected booth Wi-Fi exists. Its name and password are **kept out of the docs and repo** (LastPass); the docs say "the booth Wi-Fi". |
| Undocumented duties | Many and hard to list: cable management, budgeting, planning expansions, troubleshooting, rethinking the architecture. These become the **Steward craft** modules (S1–S6) and are gathered by interviews over time. |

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
| **Sound operator** | Run the board for a service; chase problems during the sermon and worship set | Intro → O1, O8, O9 → MIX track (X1–X10) → Fix-it ladder → drill T1/T2 |
| **Computer operator** | PC, FreeShow, ATEM switching, camera, stream, recording | Intro → Operate track (O1–O8) → Fix-it ladder → drill T1/T2 |
| **One person alone** (fallback) | Both roles at once, with the minimum done well | "Running solo" page: what to drop, what to automate, what to set before the service |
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
├─ MIX        — live mixing on the 32SX                    (sound operators; deep dive)
├─ EVENTS     — weddings, funerals, other public events   (operators + whoever books events)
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
| O9 | Sound operator's Sunday: board on, scene recall, line check, soundcheck, during the service, after | Page + checklist | 5 min real footage | ○ 📍 | Channel map, scenes |
| O10 | Running solo: one person doing both roles | Page | 3 min | ○ | What can be set and left |
| O11 | Overflow TVs: what they show, the soundbar volume quirk; incidental requests (a slideshow or movie: FreeShow full screen on Camera 3, ATEM program switched to it — check what the front TVs and stream show meanwhile) | Page + fix clip | 1 + 3 min | ◐ 📍 | Klipsch soundbar fix |
| O13 | **Thursday prep**: the FreeShow project for Sunday, songs, sermon, media, announcements | Page + checklist | 5 min screen recording | ◐ | `portal/content/thursday-prep.md` (draft) |
| O12 | Getting the stage ready: the Sunday stage layout (photo + plot), mic placement, cable runs, line check; arrive 30–60 min early | Page + stage plot | 4 min real footage | ○ 📍 | Baseline photos (4.2) |

**MIX** (sound operator; live mixing deep dive on the PreSonus StudioLive 32SX)

| # | Module | Video | Status |
|---|--------|-------|--------|
| X1 | Tour of the 32SX surface: channel strip, selected-channel area, fader banks/layers, mute groups, the screen | 8 min real footage | ○ 📍 |
| X2 | How sound gets in: stageboxes over AVB, the input patch, phantom power, DI boxes | 6 min | ○ 📍 |
| X3 | Gain staging: setting input gain, meters, headroom (and why USB returns have no preamp) | 6 min | ○ |
| X4 | EQ: high-pass, the four bands, cutting before boosting, common fixes for vocals and guitars | 8 min | ○ |
| X5 | Dynamics: gate, compressor (threshold, ratio, attack, release, makeup), limiter | 8 min | ○ |
| X6 | FX: FX buses A–D, the vocal reverb on FX A, sends, returns, why the stream doesn't get reverb | 6 min | ○ |
| X7 | Buses and outputs: main bus, FlexMixes (stream mix on 1–2, house matrix on 3), matrix mixes, subgroups, which output feeds what | 8 min animated + real | ◐ (facts recorded 2026-11-18) |
| X8 | The stream mix vs the house mix: audience/choir mics stream-only, reverb house-only; checking the stream mix on headphones | 5 min | ◐ |
| X9 | Monitors: EarMix 16M for musicians, monitor mixes, talkback | 6 min + musician handout | ○ 📍 |
| X10 | Scenes and presets: saving, recalling, what "safe" channels mean; the board's settings backup; **the Sunday baseline scene** (4.2) | 5 min | ○ 📍 |
| X11 | Mixing a worship set: priorities, balance, riding vocals, feedback hunting | 10–15 min | ○ |
| X12 | Board reference: every screen and menu, by section (written, with photos) | Reference pages | ○ 📍 |

Sources: the 32SX owner's manual (R12), the board's own scene export (R3), and footage at the board.

**EVENTS** (non-Sunday functions: weddings, funerals, other public events; operator, 2026-11-18)

| # | Module | Format | Status |
|---|--------|--------|--------|
| E0 | Event protocol: from request to tear-down — booking, who runs it, planning meeting, setup, run, reset the booth for Sunday | Page + checklist | ○ |
| E1 | **Event request form with media upload/links**: date/time, type, stream or not (with organizer consent), recording delivery, slides/video/music, mics needed (officiant, readers, musicians, lapel/handheld), screens used, media files or links and deadline, fee acknowledgement | Online form + printable copy | ○ (host to choose, see 4.3) |
| E2 | Weddings: processional/recessional music cues, officiant lapel mic, vows audibility, unity candle/photo slideshow, recording for the couple, streaming consent; **headset comms with the coordinators** (inexpensive wireless headsets, stand-alone, not on the board: charging, pairing, cue words); **photographer audio**: offer the stereo USB capture file instead of a feed off the board | Page + 4 min | ○ 📍 (headset kit) |
| E3 | Funerals / memorials: slideshow/tribute video from the family (formats, deadlines, test playback), music, streaming for absent family, recording handover, extra care with timing | Page + 4 min | ○ |
| E4 | Other public events (recitals, graduations, concerts, guest speakers, the congregational meeting): stage plot, input list, monitor needs, stream or not | Page | ○ |
| E4a | **AWANA week**: a nightly production with unique presentations and music; one dedicated operator; prep schedule with the AWANA leaders, building each night's show in FreeShow | Page + 4 min | ○ |
| E4b | **Audio for others** (photographers, videographers, families): give them the board's stereo USB capture rather than a cable off the board; how to start it and hand it over | Page + 2 min | ◐ (automatic only with a stream; the event start control is a separate feature) |
| E5 | Off-schedule livestream and recording: the event's **unlisted Subsplash landing page** and unlisted live stream, starting the stream outside the Sunday schedule, ending it; local recording by default (**the ATEM's recording** for events without a stream); **handing the recording over** (MP4 on a USB stick / file share today; proposed standard: an unlisted Subsplash upload and its link) | Page + 3 min | ○ |
| E6 | Resetting the booth for Sunday after an event: scene recall, mic batteries, cables back, displays, schedule | Checklist card | ○ |
| E7 | Guest media: accepted file types, converting for FreeShow (`convert-for-freeshow.sh`), checking audio levels, a test run | Page + 2 min | ◐ |
| E8 | Event policy page (current practice, for leadership to confirm): fees, recording by default, streaming on request with organizer consent, Subsplash-only streaming and the licensing reason, who may run events | Page | ◐ (practice known 2026-11-18) |
| E9 | Event calendar view: the typical year (funerals, weddings, recitals, graduations, AWANA week, congregational meeting) with lead times and what each usually needs | Page | ○ |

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
| U9 | The AI agent: the one booth session (phone app + desktop), what it can and can't do | 4 min | ○ |

**FIX** (everyone)

| # | Module | Format | Status |
|---|--------|--------|--------|
| F0 | The fix-it ladder (restart a part → reboot → no-PC mode → record only) | Laminated card + 3 min video | ◐ (continuity plan, guide) |
| F1 | Symptom index: **livestream problems first** (not live, dropped, frozen, no sound, clicking), then "overflow TVs quiet", "no PC sound in the room", "overflow TV black", "slides frozen", "camera won't move", … | One page per symptom + 30–90 s clip each | ◐ (scattered in STATUS / memory notes) |
| F6 | Camera lost mid-service: put up the **placard** (a ready-made FreeShow slide, "camera problem — audio continues") on the ATEM's Camera 3. Rewrite the camera parts of `fix-livestream.md` once the 2 h protected window is built (STATUS) | Page + 1 min clip | ○ (placard slide to make; wording: operator) |
| F5 | The livestream, end to end, for troubleshooting: every link from the stream mix to Subsplash, and how to test each one | Page + 8 min | ◐ |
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

**STEWARD CRAFT** (the judgement work nobody has written down)

| # | Module | Status |
|---|--------|--------|
| S1 | Troubleshooting method: split the chain in half, change one thing, write down what you saw; when to stop and fall back | ○ |
| S2 | Cable management: labelling scheme, dressing cables, replacing a run, what not to unplug | ○ 📍 |
| S3 | Budgeting: yearly costs (subscriptions, accounts, consumables like batteries), replacement cycles, how to ask for money | ○ |
| S4 | Planning expansions: needs → options → cost → impact on the booth; using the roadmap (`docs/av-upgrades-roadmap.md`) | ◐ |
| S5 | Architecture reviews: when to rethink (pain points, end-of-life parts), how past decisions were made (R13) | ○ |
| S6 | Duty register (`docs/duties.md`): every recurring task, how often, how-to; filled by short interviews | ○ |

These are filled the way the continuity plan proposes for duties: **15-minute interviews** with the operator,
one topic at a time; the agent writes the page, the operator corrects it.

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

### 4.2 The Sunday baseline (priority)

Events between Thursday rehearsal and Sunday move mics, re-wire and change board settings, and Sunday
suffers. The fix is a known-good **baseline** that anyone can restore, documented once:

1. **Board scene "Sunday baseline"** saved on the 32SX (and exported with Universal Control as a backup),
   plus scenes per event type later (wedding, funeral, recital).
2. **Stage plot**: a photo from the booth and from the stage of the Sunday layout, every mic and DI labelled,
   matching the input patch (R4).
3. **Event reset checklist** (E6): recall the scene, put mics/stands/cables back to the plot, check
   batteries, line check every Sunday input, confirm the stream mix (FlexMix 1–2) and house matrix
   (FlexMix 3).
4. Rule: **whoever runs an event resets the booth afterwards**, or hands the checklist to the next operator.

Needs: a booth session to save and export the scene and take the photos (section 10). Board scenes are new
to this booth, so the first scene save is a step to test on a weekday with someone at the board.

### 4.3 The event request form

A form organizers fill in themselves, with media upload or links. The booth PC is local only, so the form
**must not be hosted on it** (public uploads to the booth PC would expose it to the internet). Options to
compare: a Subsplash form (if the church's Subsplash plan has forms with file upload), Google Forms (file
upload needs the organizer to sign in to Google), or a form service such as Jotform or Tally. Files land in a
church-owned folder; the operator downloads them to the booth PC. To decide with the operator.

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

### 5a. Narration quality (voice workstream)

The intro's cloned narration has awkward pacing and inflection in places, and "ATEM" is said several
different ways. Today the pipeline uses **one 18.6 s reference clip, one take per line, default settings**
(exaggeration 0.5, cfg 0.5) and no pronunciation control, so there is a lot of room to improve before
deciding on live voice-over. The model doesn't learn from more samples; it copies the voice of one clip, so
**better samples help by giving a better clip to copy**, not by training.

**Method (operator's idea, 2026-11-18): AI and operator read the same script.** `docs/video/voice-calibration-script.md`
(13 short paragraphs, ~3 min, booth vocabulary, a question, numbers, instructions). `docs/video/voice-compare.py`
speaks it in the cloned voice with different settings. The operator's reading gives (a) the target for
pacing, pauses and pronunciation, judged paragraph by paragraph, and (b) better reference clips. First
renders (2026-11-18): `~/Videos/voice-compare/` — ATEM spelling test, baseline, lexicon.

**Round 1 findings (2026-11-18).** Operator's notes on the AI reading: a bit nasal, flat, little emotion; a
rising tone at the end of statements (the operator doesn't do that) but no rise on the question in paragraph 7;
"ATEM" spelled out letter by letter once, said right once. ATEM spellings: "Eight-em" was closest but came out
"ate 'em"; "Aytem"/"Ay-tem" came out with a long I. The operator's description: long A as in "hay", and on
reflection perhaps stressed "a-TEM"; **the operator's own recording is the reference** for it.
Measured against the operator's reading (2 min 48 s, `~/.local/share/soundbooth/voice-ref/`, not in git):
- The AI speaks **15–40 % faster** (e.g. paragraph 1: 6.2 s vs 10.7 s; paragraph 11: 10.9 s vs 15.7 s).
- **Pauses:** operator 0.6–0.9 s between sentences, 0.45–0.65 s at commas, ~0.5–0.6 s between list items;
  AI 0.2–0.5 s.
- Operator pace varies with content: 1.4 words/s for the word list, 1.7 for the welcome, 2.5–2.9 for
  instructions.
- **The model takes pacing and intonation from only the first 6 s of the reference clip** (timbre from the
  first 10 s; Chatterbox `ENC_COND_LEN`/`DEC_COND_LEN`), so the opening of the clip matters most.
Round 2 (rendering): sentence-by-sentence with operator-length pauses; reference clips = first 10 s of the
operator's paragraphs 2, 7 and 9; cfg 0.3 (steadier, slower); one livelier variant (exaggeration 0.7).
ATEM spellings are scored against the operator's own "ATEM" by `docs/video/atem-score.py` (MFCC + DTW),
as a guide for the ear.

**Round 2 verdict (operator, 2026-11-19).** All versions "sound ok". **A** (old reference) is the cleanest and
most balanced; **B** (paragraph-2 reference) sounds most like the operator but "recorded in a car or a box", and
sometimes Australian; **C** is good for paragraph 7 and never sounded Australian; **E**'s pacing is liked.
Every clone sounds boxy / tin-can with no low end: **the clone copies the room of its reference recording**
(the calibration reading was recorded in a car). "ATEM" was wrong most of the time; of the scored takes, the
plain spelling "ATEM" (best take) was the closest.
**Round 3 (rendering):** prosody from the operator's paragraph 7 (T3 prompt) + voice sound from the old, clean
reference (S3Gen) — `clone-tts.py` now takes a separate `timbre_ref`. Next for ATEM: several takes of each line
that contains it, keep the take whose "ATEM" scores closest to the operator's (`atem-score.py` method).
**Round 3 verdict (operator, 2026-11-19):** **F and G** (pacing from the operator's paragraph 7 + voice sound
from the old clean clip) sound better than every boxy clone; **H** (F + best-of-5 ATEM takes) gets ATEM right
except one sentence-final ATEM. Fix: the picker compares a sentence-final ATEM with the operator's own
sentence-final one: the re-pick was **confirmed right** by the operator (the rejected take had spelled the word out letter by letter). **Working method:** prosody clip + clean timbre clip + best-of-N
takes for ATEM, picked by position-matched reference. Next: the operator re-records the calibration script
somewhere that doesn't colour the voice; redo the comparison with clips from it.
**Better reference recording:** record again somewhere that doesn't colour the voice (a room with soft
furnishings, or at the booth with a good vocal mic through the board), not in a car.

Experiments, cheapest first (weekdays only; each one judged by the operator on a short sample page):

1. **Pronunciation lexicon** — spell words for the voice only ("ATEM" → "Ay-tem", "FlexMix" → "Flex Mix",
   "DP-4" → "D P four"); captions keep the real spelling. Fixes the ATEM problem everywhere at once.
2. **Write for speaking** — shorter sentences, commas where a breath belongs, one idea per line; numbers
   spelled out. Many pacing problems come from long lines.
3. **Several takes per line, best one kept** — e.g. 4 takes; a speech-to-text check throws out takes with
   wrong or dropped words and odd speed (words per second outside a range); the operator picks by ear
   only where takes disagree. A review page shows the takes side by side.
4. **Settings sweep** — try lower exaggeration and cfg for calmer, steadier delivery on a 6-line sample.
5. **Better reference clip** — the operator records **2–3 minutes** of natural, relaxed reading (quiet
   room, phone is fine, same distance from the mic throughout). We cut several 10–20 s candidates and
   compare them on the same sample lines; the best one becomes the reference.
6. **Paced pauses** — explicit silences between sentences and before key words, set in the script.
7. **Other voice models** — if the above isn't good enough, compare another open voice-clone model on the same
   sample lines.
8. **Live voice-over** — for the intro and any video whose script has stopped changing.

Keep the AI watermark and the on-page disclosure whatever the method.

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
2. **One agent, not two (operator direction 2026-11-18).** Retire the dashboard chat panel (it was never
   switched on: no API key). The Sunday helper is the same Claude session on the booth PC, reachable from the
   phone app (`claude-remote.service`) and visible on the desktop (Super+4), maybe later the desktop GUI.
   Consequences to document and settle: who signs in on Sunday (church account, continuity plan), what the
   agent may do without asking during a service (restart parts: yes; redesign: no), and that a volunteer
   must approve each action. Retiring the panel is its own change (dashboard + guide + videos mention it).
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
| Volunteer pages + Field Guide | **Local web site on the booth PC** (decided): any Wi-Fi device on the booth subnet; works with the internet down | Second: Subsplash, if its access control fits (to investigate) |
| Videos | **Served locally with the docs** (decided), plus Subsplash media if possible | Plays on phones from the local site; the artifact player failed on some phones |
| Field Guide artifact | Stays as a preview until the local site exists | Then point people to the local site |
| Printed cards | At the booth, laminated, with QR codes | Reprint when changed |
| Steward docs | Repo (GitHub) + booth PC | Repo moves to church ownership (continuity plan Phase 1) |

Offline copies matter: the guide must work at the booth when the internet is down, which is also when it is
most needed.

**Local site, proposed shape** (to design in Phase 1): a static site built from Markdown in `portal/content/`
(plus the Field Guide page and videos), served read-only on the booth PC. Options to weigh: the existing
dashboard backend serving a `/guide/` path, or a separate tiny web server. Requirements: no login to read on
the booth subnet (or a simple shared PIN), nothing secret in it, videos stream to phones (HTTP range
requests), a search box, works from the booth PC itself with the internet down. Open: which subnet the
volunteers' phones join, and whether the booth PC is reachable from it (round 2 questions).

**Subsplash (second):** find out what its website/app offers for restricted content (groups, private
pages, private media), whether media can be unlisted, and whether a page can embed or link the local site.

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
| **1b. Local site + voice** | 1–4 | Local docs site on the booth PC (videos included); voice experiments 1–5 (section 5a) and a decision | Operator listens to samples; records 2–3 min of reading |
| **3. Operate + Fix (volunteer core)** | 3–8 | O1–O11, F0–F5 (livestream first); procedure videos and fix clips; printed cards | Weekdays only for recordings |
| **3b. MIX track** | 5–14 | X1–X12; board footage; scene export | Board footage on site; 32SX manual |
| **3c. EVENTS track** | 6–10 | E0–E8; intake form; policy questions to leadership | Operator interview on how events run today |
| **4. Test with a newcomer** | 8–9 | T1 and T2 run with someone new; fixes from what went wrong | A volunteer who hasn't been trained |
| **5. Understand track** | 6–12 | U1–U9 explainers (animated + real shots) | Remote mostly |
| **6. Maintain + Change + Steward craft** | 9–16 | M1–M10, C1–C4, S1–S6 (interviews), deep dives; disk image and fallback documented as they are built | Steward trainee; operator interviews; ties to continuity Phases 2–3 |
| **7. Steward handover test** | 16–20 | T3 and T4 with the trainee; agent tested on drills; gaps fixed | Trainee, operator absent |
| **8. Ongoing** | — | Quarterly review, doc check weekly, re-renders on change | Steward + agent |

The order puts the **Sunday operator material first**, because a Sunday without help is the most likely
first need, and the booth capture early, because almost every module depends on photos and verified wiring.

---

## 12. Questions for the operator

Answer by number; "don't know" is a useful answer (it becomes a booth-visit item). **Round 1 (★) answered
2026-11-18** (section 1a), plus Q14 (FlexMix 1–2 → ATEM rear-left stereo mic input), Q15 (both mixes from the
main bus; house = matrix on FlexMix 3; audience/choir mics stream-only; FX A reverb house-only), Q18–19
(computer operator runs the ATEM and camera), Q21–22 (livestream failures most common; TV soundbar quirk).
Round 2 is at the end of this section.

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

### Round 2 (asked and answered 2026-11-18; answers in section 1a)

**Events**
27. Roughly how many non-Sunday events a year, and of which kinds? Which use streaming, recording, slides?
28. Who books an event and tells the booth today, and how much notice do you usually get?
29. Who runs the booth for events — the same volunteers, you, or someone hired? Is there a fee or honorarium?
30. Are funerals/weddings streamed by default, on request, or never? Who gives consent?
31. Is there a CCLI / streaming licence for music, and does it cover events?

**The Sunday crew**
32. Does the sound operator have a fixed routine before the service (line check, soundcheck with the band)? How long before the start?
33. Are there board scenes for different service types (normal Sunday, special music, events)?
34. Is anything about the board set once and never touched (e.g. FlexMix 3 matrix, stream-mix sends), which a volunteer should be told not to change?

**Local site and access**
35. Which network do volunteers' phones join at the booth (church staff Wi-Fi, guest Wi-Fi, a booth-only network)? Is the booth PC reachable from it today (the dashboard on :8420 works from a phone)?
36. Should the local docs site need a PIN, or be open to anyone on that network?

**Voice**
37. Can you record 2–3 minutes of relaxed reading (a script I'll write: a mix of instructions and explanation) in a quiet room on your phone? Any other words besides "ATEM" that you say a particular way (Subsplash, FreeShow, PreSonus, EarMix, FlexMix…)?

**Agent**
38. OK to retire the dashboard chat panel now (code stays in git history), or keep it until the church Claude account exists?

### Round 3 (asked and answered 2026-11-18; answers in section 1a)

39. Slideshows and movies on the overflow TVs: how do you do it today (FreeShow → ATEM → program, a USB stick
    in the TV, something else)? Does the sound go through the board?
40. Is the Sunday stage layout the same every week (same mics, same places), so one stage plot can be the baseline?
41. OK to introduce a saved **"Sunday baseline" board scene**? It's a change to how the board is used, so it
    needs a weekday at the board and someone to test-recall it before a Sunday.
42. Event form: does the church's Subsplash plan include forms with file upload? If not, which do you prefer:
    Google Forms, or a form service (Jotform, Tally)? Where should submitted files land (church Google Drive?)
43. How do organizers usually receive their recording (USB stick, a download link, the Subsplash page)?
44. Who besides you runs events today, and who should be able to in future?
45. The AWANA week: what does it use from the booth (sound only, slides, video, stream)?
46. When could someone be at the booth on a weekday for the capture day (photos, labels, exports, footage)?

### Round 4 (asked and answered 2026-11-18; answers in section 1a)

47. A slideshow or movie for the overflow TVs: where do you play it so it reaches the program feed: FreeShow on
    the ATEM's Camera 3 input with the ATEM switched to it, or something else? Does that also put it on the
    front TVs and the stream at the same time?
48. The wedding headset: what system is it (brand/model, wired or wireless), and does it connect to the board
    (talkback) or stand alone?
49. For events without a stream, how do you record today: the ATEM's record button, the board over USB
    (Audacity/Ardour), or both?

## 13. Immediate next steps (no booth needed)

1. Operator listens to the first voice samples and records the calibration script; answers round 3.
2. Create `docs/INDEX.md` and the page template; start the shared glossary.
3. Add `.srt` captions to the intro video (from the narration lines).
4. Draft F0 (fix-it ladder) and the symptom index from STATUS history and the memory notes.
5. Print the section 10 worklist for the booth visit.
