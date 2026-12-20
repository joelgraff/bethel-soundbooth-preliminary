# Soundbooth project rules

You are working on the **church soundbooth** machine and its setup system.

## Shared knowledge (required)

At the start of any non-trivial task in this tree:

1. Read **`SYSTEM-STATE.md`** (canonical architecture, routing policy, displays, services).
2. Read **`STATUS.md`** (what is done / next).
3. For volunteer-facing text, align with **`portal/content/`** and do not contradict SYSTEM-STATE.
4. To find any other document, use **`docs/INDEX.md`** (one line per doc). Volunteer pages follow
   `portal/content/_template.md`; the documentation plan is `docs/planning/documentation-plan.md`.

Do **not** invent alternate audio policies or display assignments. If reality differs from SYSTEM-STATE, **update SYSTEM-STATE.md** (and STATUS) after verifying.

## Where work goes

| Kind of work | Location |
|--------------|----------|
| Scripts, WirePlumber, tests | `audio-routing/` (+ install copies under `~/bin` when live) |
| Web dashboard (backend, agent bridge, units manifest) | `dashboard/` |
| Provision / rebuild / backup | `replicability/` |
| Volunteer docs | `portal/` |
| Investigation notes | `docs/` |
| Cross-session progress | `STATUS.md` |
| Architecture truth | `SYSTEM-STATE.md` |
| Media room kiosk (separate system, other computer) | `media-room/` — read its own `AGENTS.md` first |

## Audio / video policies (summary)

- Software audio → **Mixer** virtual sink → **board channel 21 over the PC's analog line-out**
  (`lineout-fallback.service`, mono sum on the left wire: ch 21 is balanced). This is the regular path.
  The same Mixer also feeds the **PreSonus USB return 1–2** (`presonus-foh-bridge`), which is **secondary**.
- **Program exception** → `ffmpeg-capture` (ATEM) → local UDP → **ffplay on DP-4** (overflow TVs, HDMI audio, not Mixer).
  The **livestream** is a separate leg: `ffmpeg-srt-relay` → SRT → Subsplash. Don't conflate the two.
- FreeShow Stage vs Primary vs program TV (DP-4) are **different outputs** — do not conflate them.
- Prefer `systemctl --user` for FFmpeg stack / qpwgraph / `ensure-audio-routes`; no VLC services.
- House silent with apps on Mixer → board **channel 21** fader/mute first; then `soundbooth-health.sh` section
  `lineout` (`~/bin/lineout-topology.sh` checks the wiring, `--fix` repairs it; `lineout-fallback.service`).
  `~/bin/ensure-audio-routes.sh` repairs app→Mixer and the secondary USB return (Mixer→PreSonus AUX0/1).

## Session modes

User may open separate sessions for diagnostics, troubleshooting, or features. Regardless of mode:

- Load shared state from SYSTEM-STATE + STATUS.
- Prefer additive, reversible changes; back up configs before PipeWire/WirePlumber edits.
- When finishing a chunk of work: update STATUS.md; update SYSTEM-STATE.md if the live system changed.

## Safety

- This machine may be used for live services — avoid destructive disk/audio experiments without confirmation when risk is high.
- Large media stays outside this git tree.
