# Cable: Booth PC to PreSonus StudioLive 32SX (ch 21 (regular; DI to buy))

> Generated from `docs/signal-chain.yaml` (link `pc_lineout_to_ch21`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [Booth PC](../pc.md#pc), Analog line-out |
| To | [PreSonus StudioLive 32SX](../mixer.md#presonus), Ch 21 — PC line-out |
| Carries | sound |
| Status | confirmed |
| Connector at the first end | 3.5 mm stereo jack (the PC's analog line-out) |
| Connector at the second end | board channel 21 line input (balanced) |
| Cable | stereo cable with a 1/4 in-to-1/8 in adapter |
| Verified | 2026-11-22, operator (speech clear on ch 21) |

## Why it is there

The regular path for the PC's sound (music, video audio) into the board. Channel 21 is balanced and hears left minus right, so a plain stereo cable cancels anything centred (speech); the PC puts a mono sum on the LEFT wire only until a summing DI is fitted.

## Planned change

Replace with a stereo DI that has a merge/mono-sum switch and a ground lift, XLR out to ch 21 (to buy); then remove the software loopback and its guards.

## What the board's own record says

- **from:** booth PC analog line-out (3.5 mm jack)
- **cable:** a 1/4 in to 1/8 in adapter between the PC cable and the board's ch 21 line input
- **status:** confirmed
- **note:** still needs a summing DI (planned purchase) because ch 21 is balanced and hears left minus right; the PC's mono sum rides the left wire (software loopback) so speech survives meanwhile

## Board channels involved

- Channel 21, label "Compy": booth PC analog line-out. Balanced input (hears left minus right): the PC's mono sum rides the LEFT wire only. A summing/merge DI is the planned permanent fix (to buy). Regular PC-audio path.

## Read more

- `SYSTEM-STATE.md (Audio policy)`
- `docs/mixer-channel-map.yaml#channels.21`
- `STATUS.md (ch 21 / summing DI items)`
