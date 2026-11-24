# Cable: ATEM Mini Extreme to Booth PC (UVC)

> Generated from `docs/signal-chain.yaml` (link `atem_usb_to_pc`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [ATEM Mini Extreme](../atem.md#atem), UVC / USB |
| To | [Booth PC](../pc.md#pc), /dev/video0 |
| Carries | picture |
| Status | confirmed |
| Connector at the first end | ATEM USB out |
| Connector at the second end | booth PC USB (video0) |
| Cable | *not recorded* |
| Verified | *not recorded* |

## Why it is there

The ATEM's program picture and sound reach the PC as a USB capture device; one process at a time may open it (ffmpeg-capture).

## Read more

- `SYSTEM-STATE.md (capture, ffmpeg-capture)`
