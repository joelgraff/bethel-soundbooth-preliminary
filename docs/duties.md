# Duty register

Every recurring task that keeps the booth running, with how often, who does it and where the how-to lives.
Filled from interviews with the operator (first sweep 2026-11-18). Roles, not names. Add a row whenever a task
turns up that isn't here; link a how-to page as soon as one exists.

## Weekly

| Duty | When | Who | How-to / notes |
|------|------|-----|----------------|
| **Thursday prep: the FreeShow project** for the coming Sunday (named by that Sunday's date): songs, sermon, other media, **the announcements slideshow** | Thursday evening | Computer operator (whoever can make Thursday) | `portal/content/thursday-prep.md`. Songs come by text from the worship leader. The announcements slideshow is on a network drive and is **the item most often forgotten**. |
| **Dial in the mics** (rehearsal soundcheck) | Thursday rehearsal | Sound operator | MIX track (X3–X5), to write |
| **Fix what went wrong last Sunday** | Thursday, or during the week | Operator / steward | Fix pages; working with Claude on bug fixes and improvements |
| **Prepare the stage for an event between Thursday and Sunday**: decide which mics and stage equipment are moved, used or removed, so the Sunday setup can be restored | When an event is booked | Operator | `portal/content/events.md` (reset checklist); the Sunday baseline scene and stage plot (to make) |
| **Sunday service** | Sunday | Sound + computer operator | `portal/content/sunday-checklist.md` |

## Monthly / occasional (currently done "when something breaks or it occurs to me")

These need a fixed calendar; today they happen only when remembered. Proposed schedule in
`docs/planning/continuity-plan.md` ("Maintenance and updates").

| Duty | Proposed | Who | How-to / notes |
|------|----------|-----|----------------|
| Health check + disk space | Weekly (Mon–Wed) | Steward | `soundbooth-health.sh` via Claude |
| Copy recordings off the ATEM and the PC; clear space | Weekly | Steward | How-to to write (over the network from the ATEM) |
| Software updates (Ubuntu, then reboot + checks) | Monthly, a weekday | Steward with Claude | Continuity plan; M3 |
| Firmware (board, ATEM, camera) | Occasionally, never in a service week | Steward | M6 |
| Batteries (wireless mics, headsets): stock and charge | Monthly check | Sound operator | To write |
| Spares check (cables, extenders) | Quarterly | Steward | Booth capture day list |

## Yearly / case by case

| Duty | When | Who | How-to / notes |
|------|------|-----|----------------|
| **Stage maintenance**, mostly cable management | Yearly, or when needed | Operator | S2 (to write; interview) |
| **Planning equipment or layout changes** | Case by case | Operator / steward, with Claude | S4 (to write) |
| **Budget**: spend the booth's equipment allocation; talk to the coordinator / finance about overspend | Yearly | Operator | Below |
| **Training new members** hands-on | When someone joins | Operator / steward | Learning paths in the documentation plan; drills T1/T2 |
| Cancel unused subscriptions | When noticed | Operator | **Restream: to cancel** (no longer used) |

## Money

- The booth has an **equipment budget line (about $2,500 a year)** inside the **Worship Commission** budget.
  The **office coordinator** tracks it and makes purchases. Going over is possible (it usually is); the
  operator then talks to the **finance lead** directly. The operator doesn't receive spending records.
- **Subscriptions are separate line items**, not part of the equipment budget. Known (approximate, operator's
  recollection 2026-11-18): **Subsplash** about $200/month; **Claude** about $20 (per month? to confirm);
  **Spotify** about $15/month; **OnSong** (paid; purpose to confirm); **Restream** (unused; cancel).

## Accounts the booth depends on (names only; credentials live in LastPass)

Subsplash · Spotify · Claude · GitHub (this repo) · LastPass · Gmail (soundbooth account) · Google Drive
(probably) · OnSong · Restream (to cancel). Who owns each and how to hand them over: continuity plan, Phase 1.

## People the booth works with (roles)

| Role | What passes between them and the booth |
|------|----------------------------------------|
| **Worship leader** | Songs for Sunday (by text), mixing issues, stage changes, worship-team questions |
| **Pastor** | Slides and presentations, special guests |
| **Office coordinator** | Purchases and the budget; event bookings with third parties (fees) |
| **Finance lead** | Spending over the budget |
| **Church IT** | Livestream failures, network changes for new equipment, network problems |

## Open questions (round 2 of this interview)

- Claude at "$20 / year": per month or per year? Which account pays?
- OnSong: what it's used for (worship team chord charts?), and does the booth depend on it?
- The announcements slideshow: who makes it, where on the network drive, and how it gets into FreeShow?
- The church speakers' wiring: what test is planned (continuity / impedance at the amp outputs?), and should it go
  on the booth capture-day list?
- Bringing the newest member on: which role first (computer or sound operator), and when could they shadow a
  Thursday and a Sunday?
