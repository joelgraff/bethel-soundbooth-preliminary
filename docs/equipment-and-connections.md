# Equipment & Physical Connections

**Purpose:** the thing that was missing — `SYSTEM-STATE.md` documents how the
software routes signal once it's digital, but nothing tracked in git said what
physical box plugs into which physical port. This is that document: equipment
inventory, cable-by-cable signal chain, and a pointer to the mixer channel map.
Supersedes `~/booth_ai/booth-context.md` (not in git, stale since May 2026 —
still references retired VLC services and the removed `System` sink) as the
canonical equipment list; that file can be retired once this is verified.

**Living document — update when a connection changes.** Unlike `SYSTEM-STATE.md`
(software/services) this is about physical reality: cables, ports, boxes. If
you rewire something, this is the file that goes stale, not that one.

**Status:** seeded from `SYSTEM-STATE.md`, `STATUS.md`, and the old
`booth-context.md` — everything below marked ✅ is already documented
elsewhere and just consolidated here. Everything marked **NEEDS VERIFICATION**
is a gap: nobody has confirmed it against the physical booth. Fill those in
directly, or dictate them in a session and have it written up here.

---

## 1. Equipment inventory

### Core computer

| Item | Detail | Source |
|------|--------|--------|
| Motherboard | ASRock B450M Pro4 | ✅ SYSTEM-STATE.md |
| CPU | Ryzen 5 3600X | ✅ |
| RAM | ~40 GB | ✅ |
| GPU | AMD Radeon PRO WX 3200 (Polaris12), 4× HDMI out — no VP9 HW decode, H.264/HEVC VAAPI OK | ✅ |

### Audio

| Item | Qty | Role | Source |
|------|-----|------|--------|
| PreSonus StudioLive 32SX | 1 | Main mixer, USB to booth PC | ✅ |
| NSB 16.8 stagebox | 2 | Stage inputs onto the AVB network — one stage right, one stage left | ✅ operator, 2026-09-14 (**NEEDS VERIFICATION**: which carries which mixer channel range) |
| PreSonus **SW5E** AVB switch | 2 | Stage right + stage left, in series. Console feeds stage-right; stage-right feeds stage-left. Also PoE-powers the EarMixes | ✅ operator, 2026-09-14 |
| EarMix 16M | 7 | Personal monitor mixers on the AVB network — **not** fed from console aux outs. **Stage right:** Jordan → *thru* → Keyboard; Bassist → *thru* → Drums. **Stage left:** Tom, Vocal 1, Vocal 2 (direct drops) | ✅ operator, 2026-09-14 |
| Behringer DI, 8-channel | 1 | Direct injection boxes for stage instruments | ✅ (booth-context.md; **NEEDS VERIFICATION**: which stage inputs run through it vs. direct to a stagebox) |
| Roland TD-27 (V-Drums module) | 1 | Electronic drum kit sound module | ✅ (booth-context.md; **NEEDS VERIFICATION**: output routing — stereo pair? which stagebox/channel?) |
| Crown XLS202 | 1 | House amplifier | ✅ (booth-context.md; **NEEDS VERIFICATION**: which mixer output(s) feed it, and which speaker zone it drives) |
| Peavey GPS 2600 | 1 | Subwoofer amplifier | ✅ (booth-context.md; **NEEDS VERIFICATION**: which mixer output feeds it) |
| Bose 251 Environmental Speakers | 8 | House speakers, split across 2 channels (mono per channel) | ✅ (booth-context.md; **NEEDS VERIFICATION**: physical zone/channel split — which 4 are on which amp channel) |

### Video / capture

| Item | Qty | Role | Source |
|------|-----|------|--------|
| Blackmagic ATEM Mini Extreme | 1 | Video switcher/capture; UVC → `/dev/video0`, Pulse audio slave; Ethernet control (IP in `~/.config/soundbooth/atem.conf`, not in git). **All inputs are HDMI — it has no SDI input**, hence the converter below | ✅ SYSTEM-STATE.md |
| SDI → HDMI converter | 1 | Converts the camera's SDI run to HDMI for the ATEM's **Camera 2** input | ✅ operator, 2026-09-14 (**NEEDS VERIFICATION**: make/model, and whether it sits in the booth rack or out at the camera) |
| PTZOptics PT12X-SDI-xx-G2 | 1 | Program camera; SDI out → converter → ATEM Camera 2; also has a separate IP control/preview path (`~/.config/soundbooth/camera.conf`) | ✅ |
| 85" Sony Bravia TV | 2 | **FOH displays, facing the congregation** — fed by DP-2 (FreeShow Primary) | ✅ operator, 2026-09-14 |
| Pulpit TV / stage confidence monitor | 1 | Back of house, facing forward so whoever is speaking sees **FreeShow Stage**. Fed by DP-3 via the single extender. **The operator's "pulpit TV" and SYSTEM-STATE's "stage confidence monitor" are the same panel** — they were double-counted until 2026-09-14 | ✅ operator, 2026-09-14 (**NEEDS VERIFICATION**: make/model/size) |
| **Overflow TVs** (Sony KD-70X690E, 70" 4K) | 2 | **In the chapel / fellowship area, outside the sanctuary**, showing the program/livestream feed from DP-4 via their own 4-port extender. These are the "outside monitors" SYSTEM-STATE mentions | ✅ operator, 2026-09-14; name, location and model (both the same) operator 2026-11-15 |
| Nursery TV (older Vizio) | 1 | In the nursery | ✅ operator, 2026-11-15 (**NEEDS VERIFICATION**: model, what feeds it, whether it has a Cat run to the booth) |
| Conference room TV | 1 | In the conference room; target for the shared-TV casting plan | ✅ operator, 2026-11-15 (**NEEDS VERIFICATION**: make/model, inputs) |
| HDMI-over-Cat extender — 4-port | 1 | **DP-2** → the two FOH Bravias (2 of 4 ports used) | ✅ operator, 2026-09-14 |
| HDMI-over-Cat extender — single | 1 | **DP-3** → the pulpit / stage confidence monitor (one panel, one port) | ✅ operator, 2026-09-14 |
| HDMI-over-Cat extender — 4-port | 1 | **DP-4** → the two outside TVs (2 of 4 ports used) — a *different* unit from the FOH one | ✅ operator, 2026-09-14 |

GoFanco 1080p, longest run ~200 ft; a known reliability weak point (planned
upgrade: HDBaseT/Blackbird). Note these are **separate units per display
group**, not one shared hub as SYSTEM-STATE's "multi-port + single stage TX"
implies — so an extender failure takes out one group and leaves the rest up.

**Five panels outside the booth, on three extenders, from three GPU ports** —
and the mapping accounts for all four outputs exactly (verified against
`xrandr` on the live machine, 2026-09-14):

| GPU port | Content | Extender | Panels |
|----------|---------|----------|--------|
| DP-1 | booth desktop | none (direct) | SAM S34CG50 ultrawide, 3440×1440 |
| DP-2 | FreeShow **Primary** | 4-port | 2× 85" Bravia, facing the congregation |
| DP-3 | FreeShow **Stage** | single | pulpit / stage confidence monitor |
| DP-4 | program (ffplay) | 4-port | 2× overflow TVs, chapel / fellowship area (Sony KD-70X690E) |

Each panel is one output of its extender. Both 4-ports are half-used (2 of 4),
which is worth knowing before buying hardware to add a display.

**NEEDS VERIFICATION — not yet documented anywhere:** any other cameras
(wide/confidence shots?), wireless mic receivers/transmitters and channel
count, and any lighting-console or DMX gear sharing the booth. (In-ear
monitoring is covered — it's the EarMix 16M units on the AVB network, not a
separate transmitter system.)

### Maintenance workstation

| Item | Role | Source |
|------|------|--------|
| MacBook (model/year not yet recorded) | Runs ATEM Software Control, PreSonus Universal Control, (optionally) H2R Layouts — none have a Linux build. **Explicitly non-operational**: nothing in `soundbooth.target` or the livestream path depends on it. | ✅ STATUS.md 2026-09-14 |

**Connectivity (confirmed, operator 2026-09-14): Wi-Fi only.** The MacBook has
**no USB connection to anything** — it reaches exactly two things over
Wi-Fi: the ATEM (ATEM Software Control) and the booth PC's web dashboard.
That also settles the `/dev/video0` USB-contention concern raised in
STATUS.md: with no USB path at all, it can't contend with `ffmpeg-capture`.

**NEEDS VERIFICATION:** exact MacBook model/year, for the eventual
`SYSTEM-STATE.md` write-up mentioned in STATUS.md.

---

## 2. Physical signal chain

> **Rendered diagrams:** `docs/signal-chain.yaml` holds this same topology as
> structured data, rendered as Stage / Sound Booth diagrams on the dashboard's
> Reference Docs page. That file is the topology source of truth — if it and
> the prose below ever disagree, one of them is wrong; fix both rather than
> letting them fork. Links marked `needs-verification` there are the same gaps
> flagged below.

### Stage details (operator interview, 2026-11-18)

- **Subwoofer aux = Mix 11/12** (stereo) on the board; it feeds the subwoofer amp. Corrected 2026-11-22: this line used to say it was the bass player's monitor, which was a misreading of "bass aux" (operator). In-ear mixes are on the AVB network, not on aux outputs. Full list: `docs/mixer-channel-map.yaml`.
- **Drums:** the Roland TD-27 sends **four channels** (its maximum, used in a slightly unusual way) on
  **1/4" TRS** cables to the DI box.
- **DI rack = Behringer DI800** (8 channels). Each channel has three sockets: use the **bottom-left** one.
  Two lit buttons per channel: **pad** (avoid; only a bandage for an overloading untested instrument) and
  **ground lift** (set once). Wrong socket or a leftover pad is a common fault. Wireless instrument receivers
  feed it.
- **Board channel gain** should always be set to **analog**; digital means something is wrong.
- Cables mostly carry length labels only (no purpose labels).

### Power (operator, 2026-11-18)

The **board (32SX) and the ATEM share one power strip**, switched on before the service and off after it.
The booth PC is normally shut down between Sundays (sometimes left on for remote work); its order against
the strip doesn't matter at shutdown, but at start-up the board must be on before or with the PC. Rest of
the power map: see `docs/booth-capture-day.md`.

### Stream audio path

**Confirmed (operator, 2026-11-18):** the board sends a **stereo stream mix to the ATEM on FlexMixes 1 & 2**
of the PreSonus 32SX. The livestream and the overflow TVs (DP-4) get their sound from it, through the ATEM's
USB capture into the booth PC. **Physical input (operator, 2026-11-18, cable 2026-11-22):** the stereo mic input on the
**left side of the ATEM's rear panel**, fed by **two XLR cables** (board Mix 1 and Mix 2 outputs) joined to **one 1/8 in (3.5 mm) TRS plug**.

**How the two mixes differ (operator, 2026-11-18):** both the house mix and the stream mix are driven from the
**main bus**. The **house** feed is a **matrix mix on FlexMix 3**. Differences: the **audience / choir mics** go
to the **stream** mix only (not the house), and **vocal reverb (FX bus A)** goes to the **house** only (not the
stream).

**Overflow TV sound quirk (operator, 2026-11-18):** the overflow TVs' sound plays through a **Klipsch soundbar**.
If it is very quiet, turn the **TV volume all the way to 0, then back up**: the Sony doesn't keep its volume in
step with the soundbar otherwise.

### Video path

```
INPUTS
  PTZOptics camera (SDI out)
          │  SDI coax
          ▼
  SDI → HDMI converter        (the ATEM Mini Extreme has NO SDI input —
          │                    every input on it is HDMI)
          └──► Camera 2 ─┐
                         │
  booth PC DP-2 ────► Camera 3 ─┐   (same feed as the FOH Bravias, so
     (FreeShow Primary)         │    slides can be switched to program)
                                ▼
ATEM Mini Extreme (program bus)
        │
        ├─ UVC/USB ──► booth PC (/dev/video0) ──► ffmpeg-capture.service
        │                                              │
        │                                    (see SYSTEM-STATE.md for the
        │                                     digital fan-out from here:
        │                                     DP-4 → outside TVs, previews,
        │                                     SRT relay to Subsplash)
        │
        └─ Ethernet (control only, not video) ──► atem.conf IP
                                                   (ATEM Software Control,
                                                    from the MacBook over
                                                    Wi-Fi, or the booth PC)
```

GPU → display outputs (already in `SYSTEM-STATE.md`, repeated here since it's
the tail end of the same physical chain):

| Connector | Monitor/target | Path | Run type |
|-----------|-----------------|------|----------|
| DP-1 | SAM S34CG50 ultrawide (booth) | direct | short, in-booth |
| DP-2 | FreeShow Primary → **the two FOH Bravias (facing the congregation)**, *and* back into the ATEM on **Camera 3** | via the 4-port FOH extender + a tap to the ATEM | **NEEDS VERIFICATION**: run length |
| DP-3 | FreeShow Stage → **pulpit / stage confidence monitor** | via the single extender | **NEEDS VERIFICATION**: run length |
| DP-4 | program (ffplay) → **the two TVs outside the sanctuary** | via the 4-port back extender | up to ~200 ft (longest run) |

**DP-2 feeds two destinations.** As well as driving the two FOH Bravias, the
same output returns to the ATEM as **Camera 3** — so FreeShow Primary
(slides, lower thirds) can be switched into the program feed and therefore
into the livestream and the back-of-house TVs, not just shown on the front
screens (operator, 2026-09-14).

**Sanctuary display layout** (confirmed, operator 2026-09-14): the **two 85"
Sony Bravias are the FOH pair, facing the congregation** (fed by DP-2,
FreeShow Primary). There is **one BOH TV facing the pulpit** — a confidence
feed for whoever is speaking — fed by DP-4, the program output. Note this is
a *different* display from the FreeShow Stage confidence monitor on DP-3,
which serves the stage/musicians.

**NEEDS VERIFICATION:** where the Camera 3 feed is tapped — a splitter off
DP-2 ahead of the FOH extender, or one of that extender's two spare ports —
and where each Cat run physically terminates (which wall plate).

> **Note for anyone reading older docs:** the dashboard's DP-4 tile still
> describes it as "Split that feeds the back-of-house TVs", and SYSTEM-STATE's
> 4-head map labels DP-4 "ffplay ATEM program to sanctuary TV" (singular).
> Both predate this mapping. DP-4 drives the two TVs *outside* the sanctuary;
> the pulpit panel is on DP-3.

### Audio path — stage to FOH

**AVB network topology** (operator, 2026-09-14). Two switches in series; every
AVB link is bidirectional on one cable — box inputs up to the console, monitor
mixes back down. "Stage right/left" as stated, facing the stage:

```
PreSonus 32SX (booth)
        │  AVB
        ▼
AVB switch — STAGE RIGHT
        ├──► NSB 16.8 stagebox (stage right)
        ├──► EarMix: Jordan  ──thru──► EarMix: Keyboard
        ├──► EarMix: Bassist ──thru──► EarMix: Drums
        └──► AVB switch — STAGE LEFT
                     ├──► NSB 16.8 stagebox (stage left)
                     ├──► EarMix: Tom
                     ├──► EarMix: Vocal 1
                     └──► EarMix: Vocal 2
```

Seven EarMixes total, matching the count in `booth-context.md`. The first two
are PoE-powered from the stage-right switch and each **pass through** to a
second unit rather than that unit taking its own switch port — so losing
Jordan's or the Bassist's unit takes the one chained behind it with it.

```
Stage instruments / mics / DI / TD-27
        │  (analog XLR — patch not yet mapped)
        ▼
NSB stageboxes ──► AVB network (above) ──► 32SX
        │
        ▼
32SX mixer (channel assignments: see docs/mixer-channel-map.md, in progress)
        │
        ├─ USB ──► booth PC (software audio return path — see SYSTEM-STATE.md
        │           "Audio policy" for the presonus-foh-bridge chain)
        │
        ├─ ch 21 ◄── booth PC analog line-out (contingency feed — see the
        │             channel-number conflict below)
        │
        └─ house output(s) ──► [NEEDS VERIFICATION which physical output]
                 │
                 ├─► Crown XLS202 ──► Bose 251 speakers (4? — NEEDS VERIFICATION)
                 └─► Peavey GPS 2600 ──► subwoofer(s)
```

The EarMix units are **not** fed from console aux outs — they sit on the AVB
network alongside the stageboxes (operator, 2026-09-14).

> **Booth PC analog line-out → board channel 21** (resolved 2026-09-14). This
> was originally patched to **channel 32** and later re-patched to 21, but the
> repo was never updated — `lineout-fallback.service`'s `Description=` and
> five comments in `start-lineout-fallback.sh` all still said 32, including
> the operational guidance a mid-service operator would actually read ("if
> channel 32 is up while USB audio is also running…", "Board channel 32 is a
> BALANCED input"). All corrected, with a note in the script header so older
> commits and notes mentioning ch 32 remain interpretable. Nothing functional
> depended on the number — every reference was documentary.

**NEEDS VERIFICATION (the remaining gaps):**
- **The mic/instrument patch** — which physical inputs on which NSB stagebox
  carry which stage sources (vocals, acoustic guitar ×2 per the in-progress
  channel map, drums via the TD-27, DI'd instruments via the Behringer 8-ch
  DI). Deliberately deferred 2026-09-14; this is the largest remaining gap.
- Which NSB carries which mixer channel range over AVB
- Which 32SX output bus(es) feed the Crown XLS202 and Peavey GPS 2600
- Any patch bay or wall-panel connectors between the stage and the booth

### Audio path — software to FOH

Already fully documented in `SYSTEM-STATE.md` → "Audio policy" (Mixer virtual
sink → `presonus-foh-bridge.service` → ALSA → PreSonus USB return 1–2 → board
channel fader). Not repeated here — that's the *digital* half of this same
physical chain; this document picks up in the previous section, where sound
leaves the board.

---

## 3. Mixer channel configuration

**Separate, in-progress effort — see `docs/mixer-channel-map.md`** (not yet
created as of 2026-09-14; being built from board photos in a planning
session). Once that file exists, cross-link it from here rather than
duplicating channel-by-channel detail in two places.

Known so far (per STATUS.md 2026-09-14):
- Channels 1–16 and 25–32 plus FX returns/aux/tape/talkback captured from
  photos.
- Still needed: a third photo covering channels 17–24.
- **Needs verification at the board:** channel 26 reads unlabeled/blank —
  confirm intentional. Channels 2 and 4 both read "Ac Gtar" — confirm two
  acoustic guitar channels is correct, not a misread.

---

## 4. How to fill the gaps

This doc is only useful once the **NEEDS VERIFICATION** items are resolved.
Two ways to do that:

1. **Dictate it** in a chat session (this one or another) — read off labels,
   trace cables, or describe the patch from memory, and have it written up
   here directly.
2. **Photos**, same pattern as the mixer channel map — photograph the back of
   the stageboxes, the amp rack, the GoFanco units and their cable labels (if
   labeled), and a session can transcribe them into the tables above.

Either way, edit this file directly rather than starting a parallel doc —
it's the one place both digital (`SYSTEM-STATE.md`) and physical signal paths
are meant to be cross-referenced from.
