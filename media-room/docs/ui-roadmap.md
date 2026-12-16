# Media Room kiosk UI: screen map, look and roadmap

> **Approved 2026-12-16** (Joel: the roadmap and its consolidations; the TV page that follows the kiosk; mouse and
> keyboard; Joel owns the look and layouts). **Look:** C's layout (2026-12-16); colours open. Proposed 2026-12-15 by Claude Code. Joel asked for a start-to-finish plan
> for the kiosk UI: are the wizard screens mapped, how it will look, cover every use case without redundant
> screens, and make it friendly. The screens and the look are drawn on a design canvas Joel can edit and comment
> on: **https://claude.ai/artifact/BvEX866FLTUyguS3isNtJ5** (private to Joel until he shares it). Decisions behind
> it go in `decisions-log.md` as Joel makes them; where this disagrees with `wizard-design.md`, the wizard design
> stands until Joel approves this.

## Where it stands

- **Mapped so far:** the wizard's eight steps and five home tiles (`wizard-design.md`), and three mockups: home,
  storyboard, admin diagnostics (`context/mockups/`). Not mapped: the recording screens, the phone pages, the
  TV, and how the five tiles share screens.
- **Built:** the kiosk session and the panel framework that will show the screens (`deploy/kiosk/README.md`).
- **The gap:** eight steps × five tiles reads like forty screens. Most of them are the same screen.

## The idea: one path, tiles are presets

Every project goes through the same kiosk screens. A tile only decides which steps show and what's switched on.

| Kiosk screen | Conversation | My voice | Photo video | Performance (M6) |
|---|---|---|---|---|
| 1 Home | pick | pick | pick | pick |
| 2 Who's here (names per mic, consent, email) | 1–3 seats | 1 seat | the narrator | 1–3 seats |
| 3 Bring content (optional) | slides or questions, if any | script | photos and clips (then the storyboard) | lyrics or script, if any |
| 4 Room check (runs by itself) | mics; camera if video | mic | mic | mics, cameras |
| 5 Record | the whole talk | script, line by line | narration, card by card | the piece |
| 6 All set | ✓ | ✓ | ✓ | ✓ |
| Phone: review and approve | ✓ | ✓ | ✓ | ✓ |

**Consolidations (each a change to `wizard-design.md` once approved):**

1. **Five tiles become four.** "Add media to a recording" records nothing: it's the storyboard applied to a
   finished project. It becomes a button on that project in **My projects**.
2. **Start, consent and names per seat become one screen, "Who's here".** One card per mic: the name typed once
   feeds the consent form, the mic labels, the TV's seat map, the name captions and the write-up. The first card's
   email is where the preview goes. (Was steps 1, 3 and part of 4.)
3. **Room setup and the level check become one "Room check" that runs by itself.** Each person saying their name
   checks their mic *and* confirms who is on which mic. One plain instruction at a time, only when something is
   off. (Was the rest of step 4.)
4. **"Produce" has no screen.** "All set" says the person can leave; progress shows in My projects and arrives by
   email. (Was step 6.)
5. **Review and approve happen on the phone** (step 7 and 8 in one page). My projects can also play the preview on
   the room TV, so a group can watch it together.
6. **Progress shows as four stages, not eight steps:** Get ready · Record · We finish it · You approve.
7. **Record my voice is a conversation with one seat and the script on.** No screens of its own.
8. **A photo video's narration reuses the Record screen**, one card at a time.

**Result:** six kiosk screens plus My projects and the storyboard; three phone pages (upload, consent, review); one
TV page with a few states; the status light, Help and Admin overlays on every screen.

## Screen inventory

| Screen | Where | Milestone | Notes |
|---|---|---|---|
| Home | kiosk | M2 | Shows only tiles that work: two in M3, the photo tile from M4 |
| Status details, Help | kiosk, overlay | M2 | Status light on every screen; tap for the plain fix |
| Admin (PIN) | kiosk | M2 | The diagnostics mockup, restyled |
| TV page: welcome, busy | TV | M2 | Follows the kiosk (below) |
| Who's here | kiosk | M3 | Seats, names, consent, creator's email |
| Consent | phone | M3 | Read, tap I agree; minors: a parent by email |
| Bring content: script | kiosk | M3 | Paste or upload a script or questions; skipped if none |
| Room check (audio) | kiosk + TV seat map | M3 | Camera checks join in M5 |
| Record | kiosk + TV prompter | M3 | Big button, timer, meters, mark, start a part over; clicker |
| All set | kiosk | M3 | Returns to Home by itself after a minute |
| My projects | kiosk | M3 | Continue, watch on the TV, approve link again; "Add photos" in M5 |
| Review and approve | phone | M3 | Preview, the automatic report, flags, plain-words changes, approve |
| Upload | phone | M4 (QR on Home earlier) | Photos, clips, slides from any phone |
| Storyboard | kiosk | M5 (added media), M4 (photo videos) | The existing mockup, restyled |
| Narrate a card | kiosk | M4 | The Record screen, one card at a time |
| Laptop on the TV | kiosk + TV | M5 | A source on the TV page |

## The room TV

Decided (Joel, 2026-12-16): the TV gets its own page, `/tv`, that *follows* the kiosk (refining 2026-12-15's
"same screen on both", which the panels default `"tv": {"same_as": "kiosk"}` does until `/tv` exists): the same content, drawn room-sized (readable at 12–13 ft), and different only where the room needs it:
the seat map during the room check, the prompter with a big REC light while recording, the preview when someone
presses "Watch on the TV". The kiosk's buttons and forms never show on the TV. In `panels.json` that is
`"tv": {"panels": [{"name": "main", "url": "http://127.0.0.1:8000/tv"}]}`.

## Plain directions, not dashboards (Joel, 2026-12-16)

The rule every screen is checked against. Each screen has:

- **one headline that says what to do now** ("Sam, say your name"), in words a first-timer understands;
- **at most one line under it**, and only the thing to act on (a name, a field, a button);
- **one main button**; a way back; nothing else competing;
- **no meters, checklists or numbers unless the person must act on them.** Checks run quietly; a problem
  appears as one plain instruction, then disappears when fixed. Details live behind the status light and in Admin.

**Input:** mouse and keyboard at the kiosk table (Joel, 2026-12-16), no touch monitor. Targets stay large; Enter
is the main button, Esc goes back; the clicker drives recording.

## The look: C's layout (Joel, 2026-12-16)

Joel's concern is **information load and layout**, not colour. Of the three looks drawn for the room check he picked
**C's layout** (the "purple button" one) over A's (teal button) and B's (plain, left-aligned). Colours stay open: he
is happy to vary them, and A's cream and C's pale green were too alike to tell apart. The whole flow on the canvas
(Home, Who's here, Room check, Record, room TV, phone) is now drawn this way. C's layout:

- **One white panel** with rounded corners on a coloured ground; everything centred in one column.
- **Top line only:** back link, "Step N of 4 · Stage", the status pill. Nothing else in the header.
- **Faces, not forms:** each person is a round initial; a check means done, a ring means "you're next", a dashed
  circle adds someone. Typing (name, email) happens after clicking a face, not on the main screen.
- **Headline, one line, one big pill button**, centred under them. Secondary actions are outline pills.
- **Home:** four round tiles with their name only (no descriptions); "My projects" is one pill below them.
- **TV:** dark, the question large and centred, the seats as faces with a ring on whoever is speaking.
- **Phone:** headline, video, the one thing to decide, "anything to change?", approve. No "we checked it" list.
- Taken out of the main screens (they appear only when they apply, or one click away): tile descriptions, the
  My projects list, the photo-upload QR (moves to My projects and Add photos), the email field, the under-18 note.

Working colours (C's, open to change): ground `#EEF3EC`, panel `#FFFFFF`, ink `#23302A`, muted `#5C6B63`, accent
purple `#6B3FA0` (light `#EFE6F8`), done green `#2F7D4F`, coral `#D9472B` only for recording; TV `#1B211E`.
**Type:** Nunito, stored on the media PC (the kiosk must look right with the internet down); body text at least
20 px on the kiosk and 26 px on the TV, headlines 52–60 px.

Kept from before: **status** in words plus a shape, never colour alone; **voice** second person, warm, short, saying
what happened and then what to do, no error codes; nothing blinks except the REC light. A's full colour sheet stays
on the canvas ("Look A's colours and type") in case Joel wants its colours with C's layout.

## Roadmap

Each phase ends with people who haven't seen it trying it while nobody helps; every stall becomes an issue.
UI-0 is done: the look is C's layout; colours can change any time. **UI-1 is built and on the kiosk (2026-12-16,
`../prototype/README.md`); its test with three people is next.**

| Phase | When | What | Done when |
|---|---|---|---|
| **UI-0 Agree** | now | Joel reviews the canvas: the consolidations, the TV page, the look, the input question below. Joel designs or edits screens on the canvas | Decisions logged; `wizard-design.md` updated |
| **UI-1 Clickable prototype on the kiosk** | before M0 code (needs only the media PC) | The M3 flow as static pages with sample data, shown through `panels.json` on the real monitor and TV; fonts and colours as tokens in one CSS file | Three people (one not technical, one older) walk the flow; stalls fixed |
| **UI-2 Shell and kit** | with M0/M2 | The app's page templates (FastAPI, htmx), the CSS tokens, header, stage bar, status light, message, buttons; Home, status details, Help, Admin; TV welcome and busy | M2's test: unplugging a device shows the right plain message on screen in 10 s |
| **UI-3 Recording** | M3 | Who's here, phone consent, script, room check (audio), Record, All set, My projects, phone review and approve with text changes, TV seat map and prompter | M3's test: three volunteers finish a conversation and a voiceover without help |
| **UI-4 Video and added photos** | M5 | Camera in the room check and preview, video switch on the tiles, "switch camera" changes, Add photos (storyboard, first use), laptop on the TV | M5's test |
| **UI-5 Photo videos** | M4 | Upload page, full storyboard, narrate per card, Canva bundle | M4's test |
| **UI-6 Performance** | M6 | The fourth tile turns on: performance seats, multi-camera checks | M6's test |

## Open questions for Joel

1. **Colours** (optional): C's colours are the working set; Joel can change them on the canvas any time.

Decided 2026-12-16: the consolidations (approved with the roadmap), the TV page that follows the kiosk, mouse and
keyboard, and the split (Joel owns the look and layouts; Claude Code builds and keeps the docs in step).
