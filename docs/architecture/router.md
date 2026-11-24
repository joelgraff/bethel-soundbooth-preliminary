# Network / Router

> Generated from `docs/signal-chain.yaml`. Do not edit; edit the source and regenerate.

![Network / Router: diagram](img/router.svg)

*(If the diagram is missing, run the generator on a machine with Graphviz, or open the dashboard's Reference Docs page.)*

## Equipment

| Item | Make | Model | Where | Power | Notes |
|------|------|-------|-------|-------|-------|
| [Router](#router) | *not recorded* | *not recorded* | *not recorded* |  | Also serves Wi-Fi |
| [MacBook](#macbook) | *not recorded* | *not recorded* | *not recorded* |  | Maintenance only — Wi-Fi, no cabled connections |

## Connections, item by item

<a id="router"></a>
### Router

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| LAN (Ethernet) | [Booth PC to Router (Ethernet)](cables/pc_lan_router_lan.md) | Booth PC (LAN) (on the Booth PC sheet) | confirmed |
| LAN (Ethernet) | [ATEM Mini Extreme to Router (Ethernet (atem.conf))](cables/atem_eth_router_lan.md) | ATEM Mini Extreme (Ethernet (control)) (on the ATEM Mini Extreme sheet) | confirmed |
| LAN (Ethernet) | [PreSonus StudioLive 32SX to Router (Ethernet)](cables/board_control_ethernet.md) | PreSonus StudioLive 32SX (Ethernet) (on the PreSonus StudioLive 32SX sheet) | **needs verification** |
| LAN (Ethernet) | [PTZOptics PT12X-SDI to Router (VISCA / RTSP)](cables/camera_net_router_lan.md) | PTZOptics PT12X-SDI (LAN (VISCA/RTSP)) (on the ATEM Mini Extreme sheet) | confirmed |

<a id="macbook"></a>
### MacBook

No cables recorded.
