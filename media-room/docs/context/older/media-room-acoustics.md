# Media Room — Acoustics (snapshot)

> **Snapshot taken 2026-11-22.** The live doc is the source of truth:
> https://claude.ai/artifact/6qjjBfkRZmZAFGFjdAg7NP (doc id `2f4bb9d4-91bc-4043-bf40-0be03b1bc858`).
> Companion to the Church Media Room — Planning Doc (https://claude.ai/artifact/HQTgSCcBkTUF2mTMZgHoaN; see `claude/media-room-planning-doc.md`).

## Room
- 26 x 13 x 10 ft basement classroom (purple TV wall). Painted CMU walls, painted metal ceiling, thin rug on concrete. Poured concrete floor above, little foot traffic.
- Four doors: two to the main basement (door wall), storage (coat-rack wall), exterior exit (window wall). One basement window. No HVAC vents found; a utility closet in a nearby room may hold equipment.
- Dedicated vs. shared use not decided.

## Measured (phone clap test, 2026-11-22)
- RT60 by octave band (median of 4 claps, -5 to -25 dB fit): 250 Hz 1.98 s, 500 Hz 1.90 s, 1 kHz 1.57 s, 2 kHz 1.24 s, 4 kHz 0.76 s. 125 Hz not reliable from claps. Sabine estimate from surfaces ~1.7 s agrees.
- Axial modes: length 22/43/65/87/109 Hz, width 43/87/130 Hz, height 57/113 Hz. Length = 2x width stacks modes at 43 and 87 Hz.
- Steady hum peaks near 59 Hz and 82 Hz in the quiet tail, ~30 dB below speech level. Source not yet found.

## Target
RT60 0.3–0.4 s, roughly even from 250 Hz to 4 kHz; under 0.6 s at 125 Hz.

## Plan
- **Stage 1 (movable zone kit, $500–800):** 6 rolling gobos (2x6 ft, 3 in mineral wool in a 2x4 frame, fabric both sides, casters) + 4x8 ft cloud over the podcast table, freestanding on four uprights until the metal ceiling's anchoring is known. ~0.6 s room-wide, lower inside the gobo ring. Enough for close-miked dynamic mics. Replaces the planning doc's old $200–300 gobo line (Phase 1 is now ~$1,560–2,160).
- **Stage 2 (dedicated room, $750–1,050):** 4 floor-to-ceiling corner bass traps (6 in), 12 wall panels (2x4 ft, 3 in, 2 in air gap, bottom edge 30 in up), door sweeps/seals on the two basement doors and exterior exit, window plug. ~0.3 s. Needed for worship-team tracks with condensers.
- Material: Rockwool Safe'n'Sound 3 in (~$70–84 per 59.7 sq ft bag). Class A flame-rated breathable fabric, dark gray/charcoal. Check insurer/fire marshal and humidity before building.
- Layout: podcast/studio zone in the coat-rack half, table ~10 ft from the coat-rack wall, off the room's centerlines, gobo ring with solid side toward the doors; video at the purple wall or with gobos as backdrop; gobos park along the coat-rack wall.

## Measurement method
- Preferred: Room EQ Wizard on a laptop with Joel's flat-response measurement mic (calibration file loaded, mic aimed at ceiling at head height), sweep 20 Hz–20 kHz at the podcast spot and the video spot; export impulse responses as WAV for analysis. REW's RTA view for the hum hunt.
- Fallback: phone recording of `room-sweep-test.wav` (three 8 s log sweeps 20 Hz–20 kHz, 48 kHz, -3 dBFS, 3 s lead-in, 6 s gaps) played from a full-range PA speaker in a corner; analyzed by deconvolution.
- Clap check: 5 s silence, single sharp claps 4 s apart, 5 claps.
