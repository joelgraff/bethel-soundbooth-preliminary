# ATEM Mini Extreme

> Generated from `docs/signal-chain.yaml`. Do not edit; edit the source and regenerate.

![ATEM Mini Extreme: diagram](img/atem.svg)

*(If the diagram is missing, run the generator on a machine with Graphviz, or open the dashboard's Reference Docs page.)*

## Equipment

| Item | Make | Model | Where | Power | Notes |
|------|------|-------|-------|-------|-------|
| [PTZOptics PT12X-SDI](#camera) | PTZOptics | PT12X-SDI-xx-G2 | in the sanctuary (position not recorded) |  |  |
| [ATEM Mini Extreme](#atem) | Blackmagic Design | ATEM Mini Extreme | booth | shared strip with the board | all inputs are HDMI (no SDI) |
| [Blackmagic SDI → HDMI](#sdi_hdmi_conv) | Blackmagic | not recorded | booth, next to the ATEM |  |  |

## Connections, item by item

<a id="camera"></a>
### PTZOptics PT12X-SDI

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| SDI Out | [PTZOptics PT12X-SDI to Blackmagic SDI → HDMI (SDI coax)](cables/camera_sdi_to_converter.md) | Blackmagic SDI → HDMI (SDI in) | confirmed |
| LAN (VISCA/RTSP) | [PTZOptics PT12X-SDI to Router (VISCA / RTSP)](cables/camera_net_router_lan.md) | Router (LAN (Ethernet)) (on the Network / Router sheet) | confirmed |

<a id="atem"></a>
### ATEM Mini Extreme

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| Mic in (rear-left, stereo 1/8 in) | [PreSonus StudioLive 32SX to ATEM Mini Extreme (2 XLR -> 1/8 in TRS)](cables/stream_mix_to_atem.md) | PreSonus StudioLive 32SX (Mix 1+2 out (stream)) (on the PreSonus StudioLive 32SX sheet) | confirmed |
| HDMI in — Camera 2 | [Blackmagic SDI → HDMI to ATEM Mini Extreme (HDMI)](cables/converter_hdmi_to_atem_cam2.md) | Blackmagic SDI → HDMI (HDMI out) | confirmed |
| UVC / USB | [ATEM Mini Extreme to Booth PC (UVC)](cables/atem_usb_to_pc.md) | Booth PC (/dev/video0) (on the Booth PC sheet) | confirmed |
| Ethernet (control) | [ATEM Mini Extreme to Router (Ethernet (atem.conf))](cables/atem_eth_router_lan.md) | Router (LAN (Ethernet)) (on the Network / Router sheet) | confirmed |
| HDMI in — Camera 3 | [HDMI splitter (DP-2) to ATEM Mini Extreme (FreeShow Primary)](cables/splitter_to_atem_cam3.md) | HDMI splitter (DP-2) (Out 1) (on the Booth PC sheet) | confirmed |

<a id="sdi_hdmi_conv"></a>
### Blackmagic SDI → HDMI

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| SDI in | [PTZOptics PT12X-SDI to Blackmagic SDI → HDMI (SDI coax)](cables/camera_sdi_to_converter.md) | PTZOptics PT12X-SDI (SDI Out) | confirmed |
| HDMI out | [Blackmagic SDI → HDMI to ATEM Mini Extreme (HDMI)](cables/converter_hdmi_to_atem_cam2.md) | ATEM Mini Extreme (HDMI in — Camera 2) | confirmed |
