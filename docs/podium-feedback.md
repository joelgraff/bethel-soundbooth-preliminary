# Podium mic (ch 24) feedback / ringing

## Standard setup (use this) — as of 2026-12-13
**Board, ch 24 "Podium":**
- Preamp: speech peaks about **-24 dBFS** (the most it takes before ringing with the mic where it is; -24 is fine).
- Compressor make-up gain: **0 dB** (it was +11 and doing nothing but adding gain).
- Low cut on (~100-150 Hz). High shelf (band 4) **off**.
- Notches: **band 2 ~812-814 Hz, Q ~4, -5 dB** (the 2026-12-13 ring); **band 3 ~1.19 kHz, Q ~4, -6 to -7 dB**
  (the 2026-12-06 ring). If a ring comes back, find it (RTA, or ask the agent to read the stream recording) and
  move the nearer notch onto it rather than widening.

**During the service:**
- **Sermon: all stage vocal mics muted** (removes the residual ~820 Hz ring; measured 2026-12-13). The podium is in
  the same Vocal DCA, so mute the vocal channels, not the DCA (or save a "Sermon" scene).
- **Podium muted during the music and piano pieces.**
- **Stream mix:** raise the podium send about **+8 to +10 dB** for the sermon. The stream is not in the room, so this
  can't ring. That brought the sermon to ~-30 LUFS vs ~-23 for songs on 2026-12-13 (was 22 dB apart on 12-06).
  (Mix 1 also feeds the stage wedge output; the wedge is not connected. If it ever is, this boost would ring through it.)

**Mic placement:** gooseneck aimed at the pastor's chin, a hand's width or two away; he reads looking down.
Photo of the podium mic: not taken yet.

**Still to do:** save a "Sermon" scene; find out whether a ceiling speaker sits near the lectern (`docs/house-eq.md`).

Notes from the 2026-12-06 service. The podium mic has always rung early and sounded echoey.

## What worked (live, 2026-12-06)
Podium channel Fat Channel EQ, set by ear with the board's RTA:
- **Band 2 (low-mid): ~800 Hz, about -4.5 dB, Q 1.47**
- **Band 3 (hi-mid): 1.58 kHz, -5.8 dB, Q 1.51**
- Low cut on (~100-150 Hz). Band 4 high shelf: try it flat; a top-end boost adds ring risk.
- **Band vocal mics muted while the pastor speaks** — clearly helped. The band stands right behind the lectern.
- Narrower than Q ~1.5 and the ring came back: the ringing moves around in the ~750 Hz-1.8 kHz
  range rather than sitting on one exact frequency, which points at mic distance / room rather than one EQ peak.

## Final settings that day (10:14)
- Band 2: **834 Hz, ~-6 dB, Q 1.98**; band 3: **2.0 kHz, -6.6 dB, Q 1.91**; band 4 off; low cut on.
- Preamp gain lowered ~10 dB and made up on the fader: sounded better, but total gain mic->speaker (what sets
  feedback) is about the same. NOT a compressor effect: his level is ~-36 dB, below the threshold, so the compressor
  never acts; its 11 dB make-up gain is just a fixed boost. Signal that low = mic far from his mouth (the real limit).
  Cleaner staging to try: make-up 0, compressor off or set to his level, preamp up so speech peaks ~-18 dB.
- Remaining "ring" afterwards showed no steady tone in the recording: probably room reverb, not feedback.

## Settled settings (10:27) — narrow notches, clarity back
- Band 3: **~1.19 kHz, -6.8 dB, Q ~4.3** (the main ring; 1.13 kHz let 1195 Hz come back).
- Band 2: **~880 Hz, -4 dB, Q ~2.5** (widened to fill the ~1 kHz gap between two Q-4 notches; bands 1 and 4 cannot reach 1 kHz). Bands 1 and 4 off; low cut on.
- The wide 2 kHz cut used earlier cost clarity (consonants live at 2-4 kHz) and was not on any ring.
- Ring frequencies seen in the stream recording: 1195 (main), 1030-1066, 816; maybe ~994 after the last change.
- Method that worked: operator moves a band, then a 20-25 s average spectrum of the newest stream audio shows
  whether the peak is gone.

## Evidence
- Stream-mix recording (`~/Recordings/stream-audio/stream-audio-2026-12-06_0923.flac`), speech segments:
  narrow peak at **~1030 Hz** (+5 dB above neighbours) while the operator heard ringing; next ~1175 Hz.
  Gone from the top after the cuts. (The podium is in the stream mix; the house mix is the main bus.)
- Audience (17/18) and choir (19/20) mics are NOT on the main bus, so they are not in the house loop.
- Analysis: average spectrum over the speech stretch, each bin vs the ±30-bin mean (numpy; script was ad hoc).
  Music segments are useless for this: sustained notes look like rings.

## Still to do
- Save a "Sermon" scene: podium EQ above + band vocal mics muted (podium is in the same "Vocal" DCA, so
  the DCA mute can't be used as is).
- Mic placement: gooseneck aimed at the chin, a hand's width or two away; the pastor reads looking down.
  Each doubling of distance costs ~6 dB of gain before feedback.
- Check that no house speaker faces the lectern.
- The board recording can't run while the stream-audio recording holds the 32SX capture (exclusive).
