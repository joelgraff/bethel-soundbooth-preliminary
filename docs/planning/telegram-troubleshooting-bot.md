# Telegram troubleshooting bot (plan)

Status: **plan only, nothing built.** Drafted 2026-11-22 after the ch 21 "music but no speech" investigation.
This is the booth's "desktop AI agent" done properly: the dashboard AI chat panel was retired 2026-11-18 unfinished.
Scope (steward, 2026-11-22): staff troubleshoot and apply known fixes themselves; **system design / architecture
changes stay admin-only.** Staff don't need Claude seats: the bot runs on API billing.

## Why

Booth problems get diagnosed in one person's private session today (the steward + Claude). A Telegram group where
**several people watch the same investigation** spreads the knowledge, lets a volunteer at the booth answer "what
do you see?" in real time, and gets fixes approved by whoever is available. The bot does the digging on the booth
PC; the group sees the questions, findings, proposed fixes and who approved them.

The two cases it must handle well (both real):
- **2026-11-22, ch 21 speech cancelled:** read-only digging (logs, PipeWire wiring, package history) found it; the
  live fix was one repair of the wiring, the real fix a code change.
- **2026-11-08, capture audio xrun loop (clicks on stream + overflow TVs):** diagnosed from the capture watchdog's
  state and the ALSA status; fixed by restarting `ffmpeg-capture` **during the service, with the operator's OK**.

## What it is

```
Telegram group  <->  telegram-bot.service (booth PC, long polling: no open port)
                        |  checks WHO is asking and what they may do (in code)
                        v
                     Claude agent  --->  read tools (always)            journal, health, wiring, state files
                                   --->  action catalog (by role,        named scripts, button approval,
                                         approved in the group)          verify step after each
                                   --->  admin change mode (admin only)  code edits/commits/installs, each step approved
```

## People and rights

Rights belong to **Telegram numeric user IDs** (usernames can be changed by their owner, IDs can't), kept in
`~/.config/soundbooth/telegram-bot.conf` (not in git). Only the admin changes the list, from the PC or by a
private message to the bot that the admin confirms.

| Role | Who (to decide) | Can |
|------|-----------------|-----|
| *not listed* | anyone else in the group | nothing: the bot ignores their requests (their messages are still read as information, never as commands) |
| **viewer** | volunteers | ask questions; get diagnoses; see proposed fixes |
| **operator** | trained sound/stream operators | the above + **approve catalog actions** (restart capture, re-place windows, ...) |
| **admin** | the steward | the above + **change mode** (edit code, commit, install) + manage roles + override the live-service rule |

**Rights are enforced in the bot's code, not by asking the model to behave.** In a viewer's or operator's session
the agent has no general shell at all: it can only call the read tools and *propose* catalog actions; the bot runs
an action only after a button press by someone whose role allows it. A pasted message can't talk the agent into
more, because the tools it would need don't exist in that session.

## Tools

### Read tools (every listed role)
Health check (`soundbooth-health.sh --json`), service status, journal excerpts for named units (filtered for
secrets), kernel USB/ALSA lines, PipeWire wiring (`pw-link`, `pactl`, `lineout-topology.sh`), capture-watch /
recorder / ATEM state files, schedule, package-upgrade history, **screenshots of any screen** (DP-1 booth, DP-2
primary, DP-3 stage, DP-4 overflow). Read-only, safe during a service.

### Action catalog (operator and up)
Each action is a small script in `audio-routing/scripts/actions/` with a header the bot reads:

| Field | Example (`restart-capture`) |
|-------|------------------------------|
| what it does | restarts ffmpeg-capture (video + ATEM audio to stream and overflow TVs) |
| min role | operator |
| live | allowed, warns: "stream and overflow TVs pause ~5 s; the Subsplash event survives" |
| verify | waits, then re-checks capture-watch state and xruns; reports pass/fail to the group |

First catalog (from incidents so far): restart-capture (11-08), restart-display (overflow TVs), ensure-audio-routes
(FOH silent), lineout-repair (11-22 wiring guard, run once), relaunch-widget, re-place-windows, restart-recorder,
power-cycle advice cards (board / ATEM / camera: the bot can't press power buttons; it tells the person at the
booth exactly what to do and checks afterwards). **Start/stop livestream: admin only** until decided otherwise:
an ended Subsplash event can't be restarted.

### Admin change mode
For code fixes like today's: full Claude Code abilities (edit, test, commit, install), **every change step approved
by the admin with a button**; installs follow the installer's own gates (tests, line-out test). Long work can move
to the Claude app (`claude-remote.service`) with a handoff note.

## Approvals and the live-service rule

- The agent proposes; the bot posts a card: action, what it touches, live warning, **Run / Cancel** buttons, and
  who may press them. Pressing is checked against the presser's ID and role. Requester and approver may be the same
  person if their role allows it.
- **While the stream is live**, actions not marked live-allowed are refused (matches the booth rule: no restarts
  or window changes during a service); the admin can override with a second confirmation. Read tools always work.
- Every request, tool call, approval (who, when) and result goes to an audit log on the PC.

## In the group

- One investigation at a time, kept in one reply thread; the bot edits a single status message with progress
  ("checking capture... found ALSA xrun loop") and posts a short summary at the end; full transcript as a file
  on request.
- Anyone can reply with information ("the TVs are clicking too"); listed users can steer, `/stop` ends it.
- **Replying to a phone alert** (booth-notify in the same group) starts an investigation with that alert as context.

## Privacy and safety

- Telegram bot chats are **not end-to-end encrypted**: anything the bot posts sits on Telegram's servers.
  Outgoing text is scrubbed for secrets (keys, tokens, `ACCESS.json`, `notify.conf`, stream keys); files with
  secrets are never readable by the read tools.
- Screenshots of every screen are allowed for listed users (steward's decision 2026-11-22: the group is trusted
  staff). Worth knowing: whatever is on DP-1 when it is captured goes into the chat (on 2026-11-22 that included
  the browser's password manager).
- The bot answers only in allowlisted chats (the booth group + DMs from listed users) and leaves any other.
- Cost cap per investigation and per month in the config; the bot says when it stops for budget.

## Where it runs and how it's built (decide at build time)

- **On the booth PC** as a user service: the tools need its journal, PipeWire and files. Network: outbound only
  (Telegram long polling + the Claude API). Negligible CPU (the model runs remotely).
- **Engine, two parts:** for viewer/operator sessions, the Claude API with a **closed set of custom tools** (the
  read tools + "propose action"): permissions are structural. For admin change mode, the **Claude Agent SDK**
  (Claude Code as a library, with its permission callbacks) or a handoff to the Claude app. A **Managed Agents**
  session with a self-hosted environment (Anthropic runs the loop, the tools run on the PC) is the alternative to
  compare. Check the current SDK documentation when building; don't trust this note for API details.
- **Model:** Claude Opus 5.5 (`claude-opus-5-5`) unless the steward chooses otherwise; investigations like today's
  are many tool calls, so set the caps above.
- **API key and billing:** starts on the steward's **personal** Claude Console (API) account — separate from the
  Claude subscription, pay per use, with a spend limit (start ~$50/month; estimates: quick question $0.10–0.50, deep
  diagnosis $2–5, typical month $10–30). Move to a church-owned account if/when one exists (continuity plan,
  Phase 1): only the key file on the PC changes.

## Phases

0. **Decisions** (below); Telegram bot token + group; API key + budget.
1. **Read-only bot:** listed users ask, the bot diagnoses and suggests; no actions. Prove it on replays of the
   11-08 and 11-22 incidents (their journals are on the PC).
2. **Action catalog + approvals:** the first catalog, live rule, audit log.
3. **Admin change mode.**
4. **Drills:** fault simulations off-service (the private-PipeWire test is the model: break things in a sandbox,
   check the bot finds them).

## Questions for the steward

1. Who is admin / operator / viewer (names -> Telegram IDs)?
2. One group for alerts and troubleshooting, or a separate troubleshooting group?
3. May operators start/stop the livestream through the bot?
4. Monthly spend limit (suggested $50 to start); personal account for now.
5. Should the bot respond outside service windows to viewers (cost), or only to operators+?
