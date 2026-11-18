# How to troubleshoot (the method)

> **Who this is for:** the steward, and any operator who wants to fix things rather than wait  
> **Last verified:** 2026-11-18, from an interview with the operator.

Today the operator handles nearly every problem; everyone else waits. This page writes down how the operator
thinks, so the next person (with Claude's help) can do the same. The step-by-step checks for sound are in
`portal/content/fix-sound.md`; for the stream in `portal/content/fix-livestream.md`; the order of escalation
in `portal/content/fix-it-ladder.md`.

## 1. Name the thing that doesn't work

"No sound" is not a fault; "the bass has no sound in the room, but it's in the in-ears" is. Pin down:
**what** (which instrument, mic, screen, output), **where it's missing** (room, stream, in-ears, a TV), and
**since when** (always, since a change, since an event).

## 2. Follow the signal from its source

Every fault is somewhere on one chain. Start at the source and walk towards the output:

- Instrument → (battery / transmitter → receiver) → DI box → stagebox → AVB → board channel → mix → output
- Mic → stagebox socket → AVB mapping → board channel (phantom, gain, mute) → mix → output
- PC sound → "Mixer" → line-out → channel 21 → mix
- Picture/stream → camera or FreeShow → ATEM → USB → PC capture → overflow TVs / relay → Subsplash

The livestream has a shortcut: the overflow TVs share the stream's capture, so "TVs wrong too?" tells you which
half of the chain to look at.

## 3. Cheapest check first

Batteries, mutes and "is it plugged into the right socket" fix most problems in seconds. Only after those, look
at mappings and settings, and only after that, suspect hardware.

## 4. During the service: work around, don't repair

Unless it's a one-second fix (an unmuted channel, a battery), **use a workaround** and repair afterwards:
another DI input remapped at the board, a spare mic or cable, slides instead of the camera. Never change several
things at once while it's live, and never stop the livestream to "reset" it (Subsplash can't restart an ended
event).

## 5. Change one thing at a time, and write it down

After each change, check whether the symptom changed. Note what you did (tell Claude "note in the booth log
that …"); a fault that comes back is easier to catch the second time if the first time was written down.

## 6. Tools

- **Headphones and a splitter cable:** hear exactly what a musician's EarMix gets, or what a cable carries.
- **Spare cables:** swapping is the fastest test for an intermittent cable.
- **The board's meters:** is the signal arriving at all?
- **The multiview and the livestream widget's previews:** what each video output is actually showing.
- **Claude:** best for anything involving the PC, the stream, the screens or the logs; it can't see the stage,
  but can walk someone through these checks one at a time.

## 7. Whose problem is it?

Handle it yourself unless it's **clearly someone else's domain**: the church network and internet → **church
IT**; songs, arrangements, the worship team → **worship leader**; slides content → **pastor / office
coordinator**.

## 8. Afterwards

- Fix properly what you worked around.
- If it was an intermittent cable: replace it (see `docs/steward/cable-management.md`).
- If a step was missing from a fix page, add it (or ask Claude to). That's how the next person gets your
  knowledge.

## Known weak spots (from experience)

- **Wireless instrument links:** the most frequent offender (charge, channel, swapped units).
- **The drum kit:** four channels from the TD-27 (its maximum, used in an unusual way); the 1/4" TRS connections
  need checking a few times a year; a more reliable setup would cost real money.
- **The DI rack:** three sockets per channel and pad switches make wrong connections easy.
- **Board channel gain set to digital** instead of analog: always wrong here.
- **The livestream:** drops mid-service, mostly from internet failures.
