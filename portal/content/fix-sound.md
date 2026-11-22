# Fix a sound problem on stage ("it doesn't work")

> **Who this is for:** the sound operator  
> **Before you start:** the glossary (channel, gain, phantom power, DI box, stagebox, AVB, aux); the board basics (MIX track, to come)  
> **Last verified:** 2026-11-18, from the operator's own troubleshooting steps (interview). Not yet photographed or walked through.

**First ask: what exactly doesn't work?** A guitar, a wireless instrument, a mic, the bass, the drums? Each
has its usual suspects, listed below with **the cheapest check first**. Most problems are a battery, a mute
or a cable in the wrong socket.

**During the service, work around it; fix it properly afterwards.** If a check doesn't find it in a minute,
use a workaround (another DI input, another mic) and come back to it after the service.

## An instrument that needs power (e.g. an acoustic guitar's pickup, pedals)

1. **The battery** (often a 9-volt). Check it first; swap it if in doubt.
2. Then follow "Line instruments through the DI rack" below.

## A wireless instrument (transmitter on the instrument → receiver → DI box)

The most frequent offender.

1. **Charge:** both the transmitter and the receiver have charge / power.
2. **Same channel:** transmitter and receiver are set to the same channel.
3. **Not reversed:** transmitter on the instrument, receiver at the DI box, not swapped.
4. Then "Line instruments through the DI rack".

## A microphone

1. Which **stagebox** socket is it plugged into?
2. At the board: is that **AVB** input mapped to the right **channel**? (Stagebox socket → AVB → board channel.)
3. Does the mic need **phantom power** (+48 V)? Is it on for that channel?
4. Channel **unmuted**, fader up, routed to the **main** mix.

## The bass

1. Board: the channel is **unmuted**.
2. The **subwoofer aux (Mix 11/12)** is unmuted and up, and the bass channel is sent to it. (Corrected 2026-11-22: Mix 11/12 feeds the subwoofer, not the bass player's ear mix; confirm at the board that the bass guitar is sent to it.)
3. Then "Line instruments through the DI rack".

## The drums (Roland TD-27 kit, four channels)

The kit sends four channels (its maximum, used in a slightly unusual way to get four), on **1/4" TRS** cables
to the DI box.

1. Every **1/4" TRS** connection between the kit and the box is pushed in fully and solid.
2. Then "Line instruments through the DI rack".

## Line instruments through the DI rack (bass, acoustic guitar, keyboard, drums, "slaptop")

The DI box is a **Behringer DI800** (rack mount, eight channels).

1. The **1/4" cable is in the right socket**: each channel has three; use the one in the **bottom-left corner**
   of the channel's front.
2. The two lit buttons are **pad** and **ground lift**. **Ground lift** is set once and left alone. **Pad** is a
   bandage: use it only when an untested instrument is overloading the channel, and treat it as a clue that
   something else is wrong (the instrument's own output, a wrong socket). Don't leave channels padded.
3. The **XLR** from the DI box to the stagebox is in the right stagebox socket.
4. Then "Everything at the board".

## Everything at the board

1. **Unmuted** (channel, and any mute group).
2. **Phantom power** on for mics that need it.
3. Channel assigned to the **main** mix (and the stream mix if it should be online).
4. **AVB / board input mapping** correct for that channel.
5. The channel's **gain is set to analog**, not digital. **If it shows digital, something's wrong**: it should
   always be analog.

## Workarounds (during the service)

- A line-level instrument won't come through: plug it into **another DI input** and **remap** that input to its
  channel at the board.
- A mic is dead: swap the mic or the cable with a spare; or move it to another stagebox socket and remap.
- Then note it, and fix it properly after the service.

## In-ear (EarMix 16M) problems

Listen to what the musician hears: **headphones with a splitter cable** on their EarMix unit, then compare
with what the board sends.

## Not on this page

- PC sound (Spotify, FreeShow videos) silent in the room: **channel 21** fader and mute; then *Ask Claude*.
- Stream sound: the **Fix the livestream** page.

## Ask Claude

Claude can't see the stage or the board, so it's most useful for anything involving the PC. For stage problems,
it can still walk you through these steps:

> "The bass has no sound in the room. Walk me through the checks one at a time."

<!-- To verify / photograph at the booth: the DI800's other two sockets per channel; pad and ground-lift buttons; how the board shows analog vs digital gain; the AVB mapping screen; the bass aux = Mix 11/12;
the TD-27's four outputs and their channels; where the wireless receivers sit. -->
