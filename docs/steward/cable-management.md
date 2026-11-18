# Cable management and stage maintenance

> **Who this is for:** the steward and the sound operator  
> **Last verified:** 2026-11-18, from an interview with the operator. Proposals are marked as proposals.

## What the job is

Yearly, or when it gets bad: unwinding rats' nests, replacing cables with ones of the right length, shortening
cable runs, and keeping the spares usable. It's a lot of effort for a low visible payoff, so it slips; this
page keeps it small and routine.

## The stage as it is

- **Layout:** the same week to week. **Events** change it: sometimes everything, sometimes one or two mics.
- **What gets moved by others:** mostly **vocal mics**. A couple of times a year the **pulpit and most of the
  other stage equipment** are disconnected or moved.
- **What fails:** intermittent cable faults on stage (hard to pin down); the **drum kit's connections** a few
  times a year; **line-level connections at the DI rack** (bass, acoustic guitar, slaptop drums). The video
  extenders and the USB cables have not been a problem.
- **Labels:** most cables carry a **length** label only, not a purpose.
- **Spares:** kept in the back room; the operator is responsible. **Batteries are often forgotten.**

## Practice

1. **One cable, one job, the right length.** Coil the spare length at the device end, never in a pile.
2. **Every cable labelled at both ends** with what it is, not only its length (proposal below).
3. **The Sunday stage plot is the reference** (to be made on the capture day). After any event, the stage goes
   back to it (`portal/content/events.md`, reset checklist).
4. **Fix intermittent faults by replacing, not re-seating:** if a cable has been "fixed by wiggling" twice,
   it goes in the bin (cut the connector off so it isn't reused).
5. **Spares:** a short list of what should always be in stock (below), checked monthly with the batteries.

## Proposal: labelling scheme

Wrap-around labels (label maker, or coloured tape and a marker), the **same text at both ends**:

| Kind | Label text example | Notes |
|------|--------------------|-------|
| Mic / XLR on stage | `SB-L 07 · VOX 2` | stagebox (L/R) + socket + what it's normally for |
| DI / instrument | `DI 3 · BASS` | DI800 channel + instrument |
| Drum kit | `TD27 OUT 1–4` | one per output |
| Booth / rack | `PC LINE OUT → CH21`, `FLEX 1-2 → ATEM MIC` | from → to |
| Network / AVB | `AVB SW-R → SB-R` | switch → device |
| Spares | `XLR 25 ft` | length only (no fixed job) |

**Labels that stay on** (the problem today: printed labels peel off cables). Options, cheapest first:
coloured **Velcro cable ties** with a written tag (move with the cable, reusable); a label maker's
**flexible / self-laminating cable tape**, wrapped all the way round so it sticks to itself (check what tapes
the label maker takes); **heat-shrink sleeves** with a printed label inside (most durable; needs a heat gun).
Try one of each on a few stage cables for a month and keep what survives.

A spreadsheet or a section of `docs/equipment-and-connections.md` lists every label, so Claude and a newcomer
can look one up. Decide the scheme once, then label during the capture day.

## Proposal: spares kit (to check against what's in the back)

- XLR: 3 × short, 3 × 25 ft · 1/4" TRS: 4 · 1/4" instrument (TS): 2 · a 1/4" TRS splitter + headphones (for
  EarMix checks) · an HDMI cable · a USB-B cable (board) · a network patch cable · 9-volt and AA/AAA batteries
  (wireless mics, headsets, pickups) · gaffer tape · cable ties / Velcro straps.

## Idea: a rack-mount 32SX at the stage (operator, 2026-11-18; not decided)

Put a rack-mount StudioLive 32SX-class mixer on stage right as the stage I/O, and run every stage cable to
stage right. It would replace the **two NSB 16.8 stageboxes** and maybe the **two SW5E AVB switches**, cutting
the hardware (and the failure points) on stage. About **$1,200**, more mixer than needed at that position.
The replaced stageboxes could be sold, kept as backup, or reused elsewhere (e.g. a camp chapel the church
uses a few times a year). Also in `docs/av-upgrades-roadmap.md` (A9).

## Unknown: hidden critical points

There are probably connections where one wrong move kills something important (a cable that must stay in a
certain socket, a switch that powers more than it looks). The **capture day** (`docs/booth-capture-day.md`)
maps the system end to end; mark each such point in the equipment doc with ⚠ and on the cable itself.
