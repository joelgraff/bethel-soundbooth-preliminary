# Cable: PreSonus StudioLive 32SX to Router (Ethernet)

> Generated from `docs/signal-chain.yaml` (link `board_control_ethernet`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [PreSonus StudioLive 32SX](../mixer.md#presonus), Ethernet |
| To | [Router](../router.md#router), LAN (Ethernet) |
| Carries | control (two-way) |
| Status | **needs verification** |
| Connector at the first end | board Ethernet port labelled 'control' |
| Connector at the second end | house router (assumed) |
| Cable | *not recorded* |
| Verified | *not recorded* |

## Why it is there

Board control network (UC Surface and remote control); separate from the 'audio network' port, which is AVB.

## What the board's own record says

- {'label': 'audio network', 'role': 'AVB: stage boxes (NSB 16.8), EarMix units, via the SW5E switches', 'status': 'confirmed'}
- {'label': 'control', 'role': 'board control network (UC Surface / remote control). What it plugs into: NOT YET RECORDED', 'status': 'needs-verification'}

## Read more

- `docs/mixer-channel-map.yaml#board_connections.ethernet`
