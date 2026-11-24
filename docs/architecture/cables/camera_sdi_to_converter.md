# Cable: PTZOptics PT12X-SDI to Blackmagic SDI → HDMI (SDI coax)

> Generated from `docs/signal-chain.yaml` (link `camera_sdi_to_converter`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [PTZOptics PT12X-SDI](../atem.md#camera), SDI Out |
| To | [Blackmagic SDI → HDMI](../atem.md#sdi_hdmi_conv), SDI in |
| Carries | picture |
| Status | confirmed |
| Connector at the first end | camera SDI out (BNC) |
| Connector at the second end | converter SDI in |
| Cable | SDI coax, the long run from the camera |
| Verified | 2026-09-15, operator |

## Why it is there

The ATEM Mini Extreme has no SDI input, so the camera's SDI run is converted to HDMI at the switcher end.

## Read more

- `docs/equipment-and-connections.md (Video path)`
