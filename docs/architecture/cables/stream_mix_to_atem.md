# Cable: PreSonus StudioLive 32SX to ATEM Mini Extreme (2 XLR -> 1/8 in TRS)

> Generated from `docs/signal-chain.yaml` (link `stream_mix_to_atem`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [PreSonus StudioLive 32SX](../mixer.md#presonus), Mix 1+2 out (stream) |
| To | [ATEM Mini Extreme](../atem.md#atem), Mic in (rear-left, stereo 1/8 in) |
| Carries | sound |
| Status | confirmed |
| Connector at the first end | board Mix 1 and Mix 2 outputs (2 x XLR) |
| Connector at the second end | ATEM rear panel, left-side stereo mic input (1/8 in TRS) |
| Cable | two XLR joined to one 1/8 in TRS plug (left/right order not recorded) |
| Verified | 2026-11-22, operator |

## Why it is there

The ATEM has no balanced inputs, so the board's stereo stream mix reaches it through the mic input; this is what viewers hear and what the overflow TVs play.

## What the board's own record says

- **to:** ATEM Mini Extreme, rear panel, left-side stereo mic input
- **cable:** 2 x XLR (board Mix 1 and Mix 2 outputs) -> a single 1/8 in (3.5 mm) TRS plug into the ATEM
- **status:** confirmed
- **note:** left/right assignment of the two XLRs to the TRS tip/ring not recorded

## Read more

- `docs/mixer-channel-map.yaml#mixes`
- `SYSTEM-STATE.md (Stream audio source)`
