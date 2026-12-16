> **Master copy** since 2026-12-15 (moved into the repo from the claude.ai doc, which is no longer updated). Decisions behind it: `decisions-log.md`. Build milestones: `development-plan.md`; hardware and build status: `kiosk-plan.md`.

# Media Room Production Wizard — Design

Dec 2, 2026 · @Joel Graff

## Goal

The wizard takes one volunteer from an idea to a finished, approved file. People do only what software physically can't: bring the content, sit at the mic, talk, and say yes. Everything in between runs on its own: cleanup, cuts, camera switching, captions, titles, write-ups, renders and quality checks.

**People still needed (the floor):**

- **The creator** brings content, sits at the mic, presses record, and approves the finished project from a phone preview.
- **Designated admins** decide what gets published to Subsplash and upload it by hand. Subsplash's upload API is enterprise-level (about $800/month), so this step stays manual.
- **Joel** maintains the system and handles anything the wizard flags but can't fix.

**Design rules:**

- One decision per screen. Defaults are set so "Next" is always a safe choice.
- Plain directions, not dashboards (Joel, 2026-12-16): one headline saying what to do now, one main button, no
  meters or checklists unless the person must act on them. Details sit behind the status light and in Admin.
- The wizard never asks a question the system can answer itself (levels, which mic is whose, which camera to use).
- Every automatic step leaves an editable trail (cut list, timeline project), so a human fix is possible but never required.
- Raw recordings are copied to the NAS before anything is processed or deleted.

## Use cases and the storyboard

Volunteers pick from four home-screen tiles (five until 2026-12-16: "Add media to a recording" is now an "Add
photos" button on a finished project in My projects) that run on three underlying routes. All three routes share one project file and one renderer. Volunteers edit a storyboard (an ordered list of cards), never a timeline.

**Home screen (what the volunteer picks):**

| Tile | Covers | Route underneath |
| --- | --- | --- |
| Have a conversation | Podcast, Bible study companion, pastor Q&A | Podcast |
| Record my voice | Voiceover, devotional, reading | Audio |
| Record a performance | Singing, skit; audio, video optional | Audio plus cameras |
| Make a video from photos and clips | Narrated slideshow, memorial, trip video | Media video |

The home screen also has **My projects** (continue, preview on the room TV, approve, **Add photos**: photos or clips
over a finished recording, the storyboard on an existing project), **Help**, and the status light.

**The routes underneath:**

| Use case | Audio track | Visual track | Hardest part |
| --- | --- | --- | --- |
| 1. Media video | The creator's narration, recorded in the room | Photos, clips and title cards (start, end or anywhere between) | Sorting the media, placing title cards, timing visuals to the narration |
| 2. Audio recording | One recording with post-production | None | Cleanup and trims (fully automatic) |
| 3. Podcast | Per-mic tracks | Camera video, plus optional media at points in the transcript | Camera switching; placing inserted media |

Use case 3 inserts media with the same storyboard as use case 1, so adding media to a podcast after the fact needs no extra tool.

**The project file** is the hub. It lists, in order, each visual item (media file or title card), how long it stays up, its transition, and what audio plays under it. AI drafts it, the volunteer adjusts it in the storyboard, and the renderer turns it into video.

**What AI drafts for a media video:**

- **Sorting:** by date and location from photo metadata, then grouped by what's in the pictures. Duplicates and blurry shots are flagged.
- **Title cards:** suggested where the date or place changes, plus the opening and closing cards.
- **Timing:** narration recorded one item at a time sets each item's length. For one long narration, the transcript matches phrases ("here's the youth group") to the right media.
- **Transitions:** crossfade by default; other effects come from a short template list.

**The storyboard screen:** cards in a row, each showing a thumbnail, its length and its transition. Drag to reorder, tap to edit a title card's text, tap to re-record one item's narration. Preview plays from any card.

**Rendering:** the project file is written out as MLT XML and rendered with melt, the engine under Shotcut and Kdenlive. The same file opens in Shotcut for the "send to Joel" escape hatch. Generated files must copy the structure of a project Shotcut saved itself, or Shotcut opens them only as a clip. editly is a quicker fallback for the prototype if MLT is slow to get right.

**Two doors for a media video:** "Build it for me" uses the storyboard above. "I'll design it myself in Canva" still sorts the media, cleans the narration and writes the title-card text, then hands everything over as a download bundle. The finished Canva export is uploaded back so it's archived and sent to the admins. editly and MLT are never shown to volunteers; they're the engine behind the storyboard. Apply for Canva for Nonprofits (free Canva Pro, up to 50 users).

## The wizard, screen by screen

Eight steps. Steps 1–5 happen in the room. Step 6 runs unattended. Steps 7–8 happen on anyone's phone.

**How the steps become screens (approved 2026-12-16; full map in `ui-roadmap.md`):** every tile runs the same six
kiosk screens: Home, **Who's here** (steps 1, 3 and the names of 4), Bring content (only if needed), **Room check**
(the rest of 4, running by itself), Record, All set. Step 6 has no screen. Steps 7 and 8 are one phone page.
Volunteers see four stages: Get ready, Record, We finish it, You approve. The kiosk is used with a mouse and
keyboard at the table (no touch); the room TV has its own page that follows the kiosk.

1. **Start.** Pick a tile on the home screen (see Use cases and the storyboard). Enter a name and email (no accounts). A template loads the intro and outro, title-card style, loudness target, output formats and destination.
2. **Bring content.** Upload by scanning a QR code with a phone, from USB, or from a laptop. Slides come in as PDF. Paste or upload a script or outline.
   - AI help: drafts a script or outline from rough notes if asked, and suggests slide order and a script line per slide.
   - It also flags problems: sideways or low-resolution photos, clips that run too long, missing pieces.
3. **Consent.** Each person on mic or camera taps a release on the kiosk or their phone. For minors, the request goes to a parent's email.
4. **Room setup.** The screen shows the mode (table, performance or VO booth) with a diagram. Names are entered per seat (mic 1, 2, 3).
   - Automatic checks: each person says their name, and the wizard confirms every mic is live and in range, every camera has a signal, and the framing is right.
   - If a level is off, the wizard gives one plain instruction ("Turn knob 2 a quarter turn right") and rechecks.
5. **Record.** One big button. Narration records one slide at a time, with the clicker for next and retake. Live warnings cover clipping and a silent mic. The script shows on the tablet or TV.
6. **Produce (unattended).** The pipeline runs. The creator can leave and gets an email or text when the preview is ready.
7. **Review.** The creator opens a preview link on their phone along with the automated quality report. Changes are asked for in plain words, and the project goes back to step 6.
8. **Approve and deliver.** The creator taps approve. The package goes to the publishing admins, the creator gets a download link, and everything is archived on the NAS.

## What runs automatically

Auphonic does the heavy audio work through its API. Open-source tools on the media PC do everything else, and each cloud step has a local fallback.

| Stage | What happens | Tool (fallback) |
| --- | --- | --- |
| Ingest | Copy raw tracks and video to the NAS under a job ID; verify checksums | Python worker, rsync |
| Sync | Line up camera audio with the mic tracks | Auphonic Sync Tracks (ffmpeg cross-correlation) |
| Audio cleanup | Per-track denoise, leveling, mic-bleed removal, hum reduction (fridge at 58/116 Hz), loudness | [Auphonic multitrack](https://auphonic.com/help/web/multitrack.html) (ffmpeg filters) |
| Trims | Cut silence, filler words and coughs, on audio and video | [Auphonic automatic cutting](https://auphonic.com/blog/2026/04/15/automatic-video-cutting/) ([auto-editor](https://github.com/wyattblue/auto-editor)) |
| Transcript and captions | Word-timed transcript per mic; SRT captions | whisper.cpp (Auphonic speech recognition) |
| Camera switching | Loudest mic picks the camera; wide shot on crosstalk or long holds; minimum shot length | Own script on the per-mic tracks |
| Titles | Title card, name lower-thirds from step 1, intro and outro | ffmpeg and templates |
| Slideshow assembly | Each slide held for its narration; crossfades; slow pan on photos | ffmpeg |
| Write-up | Title, description, chapters, show notes, thumbnail text | AI (church API key), from the transcript |
| Render | Video MP4, podcast MP3, captions, optional 60-second clip | ffmpeg |
| Editable trail | Timeline of the final edit that Joel can open if needed | Kdenlive project (auto-editor export) |

## Review, change requests and approval

Software checks everything before a person sees it. Approving then comes down to reading one summary and tapping once.

**Automated quality checks (before the preview goes out):**

- **Audio:** loudness on target, no clipping, no dead air over a set length, every mic present.
- **Video:** no black or frozen frames (ffmpeg's blackdetect and freezedetect); every camera present for the full length.
- **Captions:** when a script exists, compare captions against it and flag mismatched names and words.
- **Content screen (LLM on the transcript):** flags children's full names, private prayer requests or health details about other people, phone numbers and addresses, and background music that may be copyrighted. Each flag comes with a timestamp.
- **Length** against the template's target.

**Change requests in plain words:**

- The creator types or says something like "cut from 'let me start over' to 'OK'", "Brenda's name is spelled Brenda" or "use the wide shot during the prayer".
- The LLM turns it into operations from a fixed list: cut a range, restore a range, switch camera, fix a caption, change a title, re-run the write-up.
- Only the affected parts re-render. The new preview shows what changed.
- The LLM can only produce operations from that list. It can't delete raw files and can't publish.

**Approval (the one required gate):**

- The creator approves their own project from the preview link, with the quality report and any flags in view, or sends it back with a note.
- On approval, the wizard builds the Subsplash package (media file, title, description, thumbnail, transcript) and sends it to the designated admins. They decide whether and when it's published.
- Projects not meant for Subsplash (a family slideshow, say) end at the creator's approval and a download link.

## How it's built

The wizard is a small local web app on the media PC (the old Windows PC running Ubuntu), with a job queue behind it. The kiosk, tablets and phones are all just browsers pointed at it.

The architecture, top to bottom (the original diagram didn't survive the move):

- **People touch:** the kiosk screen and the room TV (Sway and a browser, clicker, pedal); phones and tablets (QR upload, script view, review); the audio interface and cameras (Focusrite 2i2 at minimum, PreSonus or P4next for more mics; C1; ATEM ISO in Phase 2).
- **Wizard web app on the media PC:** one decision per screen; holds project state.
- **Job workers on the media PC:** ingest, sync, clean, cut, transcribe, switch cameras, titles, render, check.
- **Workers reach:** the church NAS (raw and finished files); the Auphonic API (cleanup, cuts, sync); the AI API (write-ups, edit lists); admins by email (publish to Subsplash).

Read top to bottom: people work only in the top row. The app turns their choices into jobs, and the workers call the NAS and the two cloud services.

- **App:** Python web service (FastAPI or similar) with plain HTML screens. Each project is a state machine: every step is saved, so a crash or power loss resumes where it stopped.
- **Queue and workers:** SQLite job table plus systemd services. Every job can be re-run safely; production jobs pause while a take is recording. There is no casting to the church's TVs (2026-12-15). The media PC drives the room TV directly; it's the room's monitor, and a laptop at the table reaches it through the media PC (a second capture dongle, M5). The kiosk desk keeps its own monitor for the controls.
- **Cloud services:** the Auphonic API for audio and the LLM API for text tasks only. If the internet is down, jobs fall back to local ffmpeg, auto-editor and whisper.cpp, and the write-up waits.
- **LLM guardrails:** it sees transcripts and notes, returns structured output (write-up fields, edit operations), and has no access to files or publishing.
- **Notifications:** email for preview-ready, approval requests and failures.

**AI engine (2026-12-02):** most editing needs no AI while it runs. Transitions, title cards and channel balancing are ffmpeg recipes. AI helps write them once, and the wizard reuses them. At run time AI only writes the write-ups and turns plain-words change requests into edit operations.

The church prefers a subscription, but Anthropic says services built for other people should use an API key, not a personal Pro or Max login. So the wizard uses a church API key with a low spending limit (decided 2026-12-15; no local model unless there's a reason). Joel's own subscription stays for building the app and for his manual fixes.

**Diagnostics:** one set of health checks feeds a status light on every screen (green, yellow or red, with plain fixes), an admin screen behind a PIN (service restarts, job queue, logs, full self-test, send diagnostics to Joel) and a daily email digest. Health checks are critical (Joel, 2026-12-15). Failure handling, testing and the build milestones are in `development-plan.md`.

## Human touchpoints and how to shrink them

Six touchpoints remain. Each can be made smaller. The creator's approval and the admins' publish decision are fixed by rule.

| Touchpoint | Why a person | How to shrink it |
| --- | --- | --- |
| Mic gain on the audio interface (2i2, PreSonus or P4next) | Analog knobs | Tape marks for each mode. The wizard asks only when a level is out of range. A recorder or interface with saved settings removes this step (cost). |
| Room mode (table, gobos) | Physical setup | Table mode stays set up by default. Floor tape marks, plus a diagram on screen. |
| Pressing record and pacing | The talker's call | One button and the clicker; recording stops on its own after a long silence. |
| Creator approval | Project rule; they know what they meant | One tap from a phone, with the automated report and flags. |
| Publishing to Subsplash | Admins decide; the upload API is enterprise-level (about $800/month) | The wizard hands admins a ready-to-upload package: file, title, description, thumbnail, transcript. |
| Failed job | Software breaks | Automatic retry, then the local fallback, then an email to Joel with the log. |

## Scope guardrails

Automate the repeatable path, not judgment. The main risk is the amount of custom software one volunteer has to maintain, not the tools.

| Category | Steps | Approach |
| --- | --- | --- |
| Automates well | Audio cleanup and leveling, transcripts and captions, template slideshows and titles, renders, packaging, archiving, quality checks | Fully automatic |
| Automates "okay, not great" | Camera switching, cutting for content, plain-words change requests | Automatic default the creator can fix; aim for watchable, not polished |
| Keep manual | One-off creative projects outside the templates | Send to Joel, or do by hand |

**Rules:**

1. **Few project types, fixed templates.** Four home-screen tiles on three routes (media video, audio, podcast), each with set recipes. Edits happen in the storyboard, not a timeline.
2. **Do it by hand first.** Automate a step only after doing it manually a few times, so "right" is known.
3. **Build in order of payoff.** Audio conversations such as the weekly Bible study companion, then conversation video, then everything else.
4. **Always an escape hatch.** "Send to Joel" hands over the raw files and an editable timeline.
5. **Count interventions.** Log every time Joel steps in. If one step keeps needing him, simplify it or make it manual on purpose.

## Build order

Podcasting comes first, following the development plan's milestones. The soundbooth makes the Sunday sermon podcast itself, so the wizard doesn't.

1. **Foundations (M0):** project file, job runner that resumes after a crash, health checks, setup script. Runs on the old Linux laptop.
2. **Kiosk shell and diagnostics (M2):** home screen, status light, room check, admin screen, TV page.
3. **Audio, 1–3 mics (M3):** conversation audio and Record my voice, with the script view, consent, AI write-ups, quality report, phone preview, approval and the Subsplash package. Built on the Focusrite 2i2 (2 mics); test a bigger interface's multitrack USB on Ubuntu (G1) for 3.
4. **Conversation video and Add photos (M5):** single-camera video from C1, and photos or clips added on the storyboard (from My projects).
5. **Video from photos and clips (M4):** upload, sorting, title cards, storyboard, render.
6. **Performance and multi-camera (M6):** ATEM ISO ingest, automatic camera switching and Kdenlive project export. Needs Phase 2 hardware.

Plain-words change requests: the text operations (change a title, re-run the write-up, fix a caption, cut or restore a range) come with M3, switch camera with M5. A laptop shown on the room TV comes with M5.

All code and configuration live in the media-room folder of the soundbooth git repository with a setup script, so the system can be rebuilt on new hardware.

## Open questions

- [ ] Who approves, and may some roles approve their own recordings? A: the users approve. Designated admins decide publishing to Subsplash
- [ ] Does Subsplash have an API or other automated way to upload media items? (Ask Subsplash support.) A: Yes, but it’s enterprise level at $800/month. Not an option.
- [ ] Is the church comfortable sending transcripts to a cloud AI service? Which provider, and what monthly cost cap? A: Yes, if needed.  Would prefer to utilize AI subscription if feasible.
- [ ] Release form wording, especially for minors. A: Can be a digital form
- [ ] Is the PreSonus mixer an ARc model (USB multitrack)? Test it on Ubuntu. A: It’s an older portable model that supports USB.
- [ ] Can phones reach the wizard over church Wi-Fi, or only the kiosk? (IT manager.) A: We can set up Wi-Fi
- [ ] Transcripts: local whisper.cpp or Auphonic's speech recognition? Test speed on the media PC (G2). A: either.
- [ ] Also, I have successfully used Cll l side to build a video from iPhone selfie videos, transitioning between, adding intro / exit cards, and fixing channel balancing when the voice was recorded off center.  Seems like much could be handled locally with the AI?

## Sources

- [Auphonic multitrack help](https://auphonic.com/help/web/multitrack.html)
- [Auphonic automatic video cutting (April 2026)](https://auphonic.com/blog/2026/04/15/automatic-video-cutting/)
- [Auphonic pricing](https://auphonic.com/pricing)
- [auto-editor](https://github.com/wyattblue/auto-editor)
- [Subsplash: How do I upload media](https://support.subsplash.com/s/article/How-do-I-upload-media)
