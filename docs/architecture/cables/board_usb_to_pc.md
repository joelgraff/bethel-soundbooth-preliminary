# Cable: PreSonus StudioLive 32SX to Booth PC (USB return 1–2)

> Generated from `docs/signal-chain.yaml` (link `board_usb_to_pc`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [PreSonus StudioLive 32SX](../mixer.md#presonus), USB (64ch) |
| To | [Booth PC](../pc.md#pc), USB → PreSonus |
| Carries | sound (two-way) |
| Status | confirmed |
| Connector at the first end | board USB port |
| Connector at the second end | booth PC USB |
| Cable | USB cable (type not recorded) |
| Verified | 2026-11-22 (capture test, no errors) |

## Why it is there

Carries the board's 64-channel capture to the PC (the stream mix is recorded from channels 33/34) and a 2-channel return from the PC; the return lands on board channels 25/26 and is the spare path for PC audio.

## What the board's own record says

- **to:** booth PC (the PreSonus USB audio device: 64-channel capture, 2-channel playback return)
- **status:** confirmed

## Board channels involved

- Channel 25, label "USBsub": booth PC audio over the USB return, routed to the subwoofer aux

## Read more

- `SYSTEM-STATE.md (Audio policy, USB return)`
- `docs/mixer-channel-map.yaml#channels.25`
