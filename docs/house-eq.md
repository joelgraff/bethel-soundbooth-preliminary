# House (matrix) EQ notes

The house speakers are fed by a matrix mix ("House", FlexMix 3) from the main bus, so its EQ is the
place for whole-room tone. Per-voice/per-mic fixes (feedback notches) stay on the channels; see
`docs/podium-feedback.md`.

## 2026-12-13 (operator, by ear)
- High-pass ~93 Hz.
- Band 2: cut of ~3 dB around 200 Hz (mud).
- Band 6 high shelf: **+2.7 dB from 2.76 kHz, Q 0.72**. Sounded clearly better even after the vocal
  channels were raised 3 dB; operator felt +6 dB would also have been fine.
- Bands 1, 3, 4, 5 off.

## Why the room might want that much top end (unverified)
A house that needs +3 to +6 dB of top on its own mix usually means the speakers are losing highs:
aimed over or past the seats, a grille or cloth in front of the horn, or a weak/failed high-frequency driver.
Check: play pink noise or a familiar track through the house and stand in front of each speaker in turn.
If one sounds duller than the other, the fix is that speaker, not more EQ.

## Things to watch when raising the shelf
- Podium feedback rang at 0.8-1.2 kHz, below this shelf, so the shelf shouldn't bring it back.
  A ring that appears at 3-5 kHz after a bigger boost would be new.
- Harsh "s" sounds and cymbals: if they get edgy, stop there or lower the shelf by a dB.
- The stream mix is separate (FlexMix 1-2), so this EQ doesn't change the stream.

## The speakers themselves (2026-12-13)
House = **8 x Bose 251 Environmental** speakers (equipment-and-connections.md), on a Crown XLS202,
**at least 20 years old** (operator). Likely contributors to a dull, echoey house:
- Age: tweeters lose output over decades; outdoor units also suffer sun/heat/moisture; passive crossover parts drift.
  Loss is usually uneven, so one speaker can be much duller than another — check them one by one.
- Type: the 251 is a small patio/background-music speaker built to spread sound wide. In a sanctuary that wide
  spread puts more sound onto walls and ceiling (echo), less straight to the seats, and less gain before feedback
  for the podium. A speaker that aims at the seats would help with all three (unverified for this room).
- Load: 4 speakers per amp channel. Whether they are wired for 2 ohms (parallel) or 8 ohms (series-parallel)
  is not recorded; worth checking before adding or swapping speakers.
- Mounting (operator 2026-12-13): **against the ceiling, aimed straight down** at the floor. So it is a distributed
  overhead system: most seats are off to the side of the nearest speaker (off-axis = duller), and each seat hears
  several speakers at slightly different times (smear/echo). Open question: is any speaker above or near the
  lectern? A speaker close to the podium mic is a direct feedback path.
