# Media room (kiosk and production wizard)

Rules and context for work in this folder. It sits in the soundbooth repo, but it is a different system on a different
computer, in a different room.

**What it is:** software for a self-serve media room in the church basement. A volunteer picks a tile on a kiosk, is
walked through recording or building something, and leaves with a finished, approved file. Joel builds and maintains it;
other volunteers must be able to run and rebuild it.

## Read first

| Order | File | Why |
| --- | --- | --- |
| 1 | `docs/decisions-log.md` | Every decision, newest first, with what each one replaced. The master record |
| 2 | `docs/kiosk-plan.md` | Build status, hardware gates, deployment, the room TV, reuse from the booth |
| 3 | `docs/development-plan.md` | Milestones, failure table, stack, testing, definition of done |
| 4 | `docs/wizard-design.md` | Screens, routes, storyboard, pipeline, AI limits, architecture |
| 5 | `SYSTEM-STATE.md` | The media PC as it is: hardware, disk, accounts, access, NAS |

Background, as needed, in `docs/context/` (snapshots from the claude.ai project, 2026-12-15, not kept current):
`README.md` (church context, the room, gear on hand), `demo-plan.md` (the demo and the mixer test), `room-render-brief.md`
(room layout, cameras, seats), `mockups/` (home, storyboard and diagnostics screens; HTML source to read, they don't run
on their own; **the screens follow them**; a full screen map, a new look and a UI roadmap are proposed in
`docs/ui-roadmap.md`, approved 2026-12-16, look: C's layout), `older/` (plans for a room that was dropped). Where they disagree with the
four files above, the four files win.

**When files disagree:** the newest decisions-log entry wins, then the kiosk plan, then the development plan, then the
wizard design, then everything else.

## Working rules

This repo is the master for the media room's hardware and software (Joel, 2026-12-15).

- **Log each decision Joel makes, in the same session,** as a dated entry at the top of `docs/decisions-log.md`: what was
  decided, by whom, what it replaces, and what is now out of date.
- **Update every plan the decision changes** in the same session: `kiosk-plan.md`, `development-plan.md`,
  `wizard-design.md`, this file.
- **Keep build status in `docs/kiosk-plan.md`** ("Build status"): each gate and milestone, with what's done and what's next.
- **Commit and push when a chunk of work is done.** Before pushing, check `git status` and `git log origin/main..HEAD`
  and say if anything outside `media-room/` would go with it (the repo holds the live booth's scripts).
- If something here changes a fact in `docs/context/`, note it in the log's "Out of date now"; don't rewrite the snapshot.

## Which repo-root rules apply

- The root `AGENTS.md`, `SYSTEM-STATE.md` and `STATUS.md` describe the **booth PC**. Its audio routing (PreSonus 32SX),
  displays and services are not the media room's. The media room has its own audio interface (Focusrite 2i2 at
  minimum; a PreSonus portable mixer or P4next for more mics).
- Never change booth services, configs or scripts as part of media room work. The booth runs live services.
- Work here must install and run without the booth's files. Copy or share code on purpose, not by reaching into
  `audio-routing/` or `dashboard/` at run time.

## Requirements that don't bend

- Never lose a recording. Raw files go to disk as they're captured and to the NAS before anything else. Software never
  deletes raw files.
- Every job resumes after a crash, power cut or reboot.
- Volunteers see plain messages with a fix, never a stack trace. One decision per screen; "Next" is always safe.
- Nothing publishes by itself. The creator approves; designated admins decide on Subsplash and upload by hand.
- The running wizard uses a church API key (a local model only if Joel asks), never Joel's personal Claude login.
- AI returns write-ups and edits from a fixed list only. It can't touch files or publish.
- Everything runs on Ubuntu and rebuilds from the repo with one setup command. Secrets stay out of git.
- Volunteers edit a storyboard, never a timeline.

## Decided and still open (ask Joel, don't assume beyond this)

Details and dates in `docs/decisions-log.md`.

1. **Sermon podcast:** decided. The booth wizard stands; sermons go to Spotify for Creators from the booth. No M1.
   Media room output, podcasts included, goes to Subsplash.
2. **Build order:** decided. M0, M2, M3 (audio, 1–3 mics), M5, M4, M6.
3. **Media PC:** decided. The old Windows PC running Ubuntu, for now. An Intel NUC later only if justified. No N150.
   Dual-boot until the demo (Windows records Test A and the demo), then Windows comes off. Being set up at the booth
   from 2026-12-15; reached from the booth by `ssh mediaroom` (Tailscale SSH), where Claude Code has administrator control
   (passwordless sudo, Joel 2026-12-15); the kiosk screen runs as a separate `kiosk` account without admin. A NAS on the booth's subnet may take its
   backups and raw copies (G3).
4. **Audio interface:** not decided. The floor is the Focusrite Scarlett 2i2 (two channels): everything must work with
   it, and M3 is built on it. A PreSonus portable mixer or P4next for three or more mics, after G1.
5. **Render engine:** Joel has no preference. Choose MLT or editly in M0 by the trial in `docs/kiosk-plan.md` and log why.
6. **AI route:** a church API key. Don't build a local-model path unless asked.
7. **TV casting:** decided. None to the church's TVs; the media PC drives only the room TV, directly over HDMI, and
   the TV is the room's monitor (TV page `/tv` that follows the kiosk, display API, busy hold). Don't build casting. A laptop at the table on the
   TV goes through the media PC (second capture dongle, display-API `laptop` source, M5). Two screens: the kiosk desk
   keeps its own monitor for the controls.
8. **Power cut and recorder chunks:** decided. Losing up to the last minute of a take is fine: 1-minute chunks, shorter
   only if CPU measurements show it costs little.
9. **Hardware:** card reader accepted (Phase 1). UPS on the back burner: the recorder must not depend on one.
10. **Plain-words change requests:** decided. Text operations (title, write-up, caption fix, cut or restore a range)
    in M3; switch camera in M5.

The next step for the project is a live demo with a printed run card in place of the kiosk. It needs no software.

## Already built in this repo, worth a look

- `dashboard/`: a **back-end prototype** (FastAPI structure, PIN login, service status and restart, logs, health cache).
  Not a layout model: it was built for diagnostics; the media room's screens follow `docs/context/mockups/`.
- `audio-routing/scripts/soundbooth-health.sh` (has `--json`): a pattern for the health checks. **Health checks are
  critical** (Joel): every device and dependency gets a check with a plain fix and a fault-injection test.
- `audio-routing/sway/`: the booth's working Sway setup, the base for the kiosk session.

## Layout

The tree is in `docs/kiosk-plan.md` ("Code layout and repo rules"). The architecture, in words, is in
`docs/wizard-design.md` ("How it's built").
