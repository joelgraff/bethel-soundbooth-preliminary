# Booth PC

> Generated from `docs/signal-chain.yaml`. Do not edit; edit the source and regenerate.

![Booth PC: diagram](img/pc.svg)

*(If the diagram is missing, run the generator on a machine with Graphviz, or open the dashboard's Reference Docs page.)*

## Equipment

| Item | Make | Model | Where | Power | Notes |
|------|------|-------|-------|-------|-------|
| [Booth PC](#pc) | *not recorded* | *not recorded* | booth |  | ASRock B450M Pro4, Ryzen 5 3600X; see SYSTEM-STATE.md |
| [SAM S34CG50 (booth)](#booth_monitor) | Samsung | S34CG50 ultrawide 3440x1440 | booth |  |  |
| [HDMI splitter (DP-2)](#hdmi_splitter) | *not recorded* | *not recorded* | *not recorded* |  |  |
| [HDMI extender — 4-port (DP-2, FOH)](#ext_foh) | GoFanco | HDMI-over-Cat extender, 4-port (2 used) | *not recorded* |  | 1080p; reliability weak point |
| [HDMI extender — 4-port (DP-4, back)](#ext_back) | GoFanco | HDMI-over-Cat extender, 4-port (2 used) | *not recorded* |  | longest run, about 200 ft |
| [HDMI extender — single (DP-3, pulpit)](#ext_pulpit) | GoFanco | HDMI-over-Cat extender, single | *not recorded* |  |  |
| [FOH TVs — 2x 85in Sony Bravia](#foh_tvs) | Sony | Bravia 85 in x2 | sanctuary, facing the congregation |  |  |
| [Pulpit TV / stage confidence monitor](#boh_tv) | *not recorded* | *not recorded* | back of the sanctuary, facing the pulpit/stage |  |  |
| [Outside TVs (x2) — livestream](#outside_tvs) | Sony | KD-70X690E x2 | chapel / fellowship area |  | sound plays through a Klipsch soundbar; if very quiet set the TV volume to 0 and back up |

## Connections, item by item

<a id="pc"></a>
### Booth PC

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| USB → PreSonus | [PreSonus StudioLive 32SX to Booth PC (USB return 1–2)](cables/board_usb_to_pc.md) | PreSonus StudioLive 32SX (USB (64ch)) (on the PreSonus StudioLive 32SX sheet) | confirmed |
| Analog line-out | [Booth PC to PreSonus StudioLive 32SX (ch 21 (regular; DI to buy))](cables/pc_lineout_to_ch21.md) | PreSonus StudioLive 32SX (Ch 21 — PC line-out) (on the PreSonus StudioLive 32SX sheet) | confirmed |
| /dev/video0 | [ATEM Mini Extreme to Booth PC (UVC)](cables/atem_usb_to_pc.md) | ATEM Mini Extreme (UVC / USB) (on the ATEM Mini Extreme sheet) | confirmed |
| LAN | [Booth PC to Router (Ethernet)](cables/pc_lan_router_lan.md) | Router (LAN (Ethernet)) (on the Network / Router sheet) | confirmed |
| DP-1 | [Booth PC to SAM S34CG50 (booth) (direct)](cables/pc_dp1_booth_monitor_dp_in.md) | SAM S34CG50 (booth) (DP in) | confirmed |
| DP-2 | [Booth PC to HDMI splitter (DP-2) (FreeShow Primary)](cables/pc_dp2_hdmi_splitter_in.md) | HDMI splitter (DP-2) (HDMI in) | confirmed |
| DP-3 | [Booth PC to HDMI extender — single (DP-3, pulpit) (FreeShow Stage)](cables/pc_dp3_ext_pulpit_hdmi_in.md) | HDMI extender — single (DP-3, pulpit) (HDMI in) | confirmed |
| DP-4 | [Booth PC to HDMI extender — 4-port (DP-4, back) (program)](cables/pc_dp4_ext_back_hdmi_in.md) | HDMI extender — 4-port (DP-4, back) (HDMI in) | confirmed |

<a id="booth_monitor"></a>
### SAM S34CG50 (booth)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| DP in | [Booth PC to SAM S34CG50 (booth) (direct)](cables/pc_dp1_booth_monitor_dp_in.md) | Booth PC (DP-1) | confirmed |

<a id="hdmi_splitter"></a>
### HDMI splitter (DP-2)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| HDMI in | [Booth PC to HDMI splitter (DP-2) (FreeShow Primary)](cables/pc_dp2_hdmi_splitter_in.md) | Booth PC (DP-2) | confirmed |
| Out 2 | [HDMI splitter (DP-2) to HDMI extender — 4-port (DP-2, FOH) (FreeShow Primary)](cables/hdmi_splitter_to_ext_ext_foh_hdmi_in.md) | HDMI extender — 4-port (DP-2, FOH) (HDMI in) | confirmed |
| Out 1 | [HDMI splitter (DP-2) to ATEM Mini Extreme (FreeShow Primary)](cables/splitter_to_atem_cam3.md) | ATEM Mini Extreme (HDMI in — Camera 3) (on the ATEM Mini Extreme sheet) | confirmed |

<a id="ext_foh"></a>
### HDMI extender — 4-port (DP-2, FOH)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| HDMI in | [HDMI splitter (DP-2) to HDMI extender — 4-port (DP-2, FOH) (FreeShow Primary)](cables/hdmi_splitter_to_ext_ext_foh_hdmi_in.md) | HDMI splitter (DP-2) (Out 2) | confirmed |
| Cat out | [HDMI extender — 4-port (DP-2, FOH) to FOH TVs — 2x 85in Sony Bravia (Cat)](cables/ext_foh_cat_out_foh_tvs_hdmi_in.md) | FOH TVs — 2x 85in Sony Bravia (HDMI in) | confirmed |

<a id="ext_back"></a>
### HDMI extender — 4-port (DP-4, back)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| HDMI in | [Booth PC to HDMI extender — 4-port (DP-4, back) (program)](cables/pc_dp4_ext_back_hdmi_in.md) | Booth PC (DP-4) | confirmed |
| Cat out | [HDMI extender — 4-port (DP-4, back) to Outside TVs (x2) — livestream (Cat ~200 ft)](cables/ext_back_cat_out_outside_tvs_feed_in.md) | Outside TVs (x2) — livestream (Feed in) | confirmed |

<a id="ext_pulpit"></a>
### HDMI extender — single (DP-3, pulpit)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| HDMI in | [Booth PC to HDMI extender — single (DP-3, pulpit) (FreeShow Stage)](cables/pc_dp3_ext_pulpit_hdmi_in.md) | Booth PC (DP-3) | confirmed |
| Cat out | [HDMI extender — single (DP-3, pulpit) to Pulpit TV / stage confidence monitor (Cat)](cables/ext_pulpit_cat_out_boh_tv_hdmi_in.md) | Pulpit TV / stage confidence monitor (HDMI in) | confirmed |

<a id="foh_tvs"></a>
### FOH TVs — 2x 85in Sony Bravia

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| HDMI in | [HDMI extender — 4-port (DP-2, FOH) to FOH TVs — 2x 85in Sony Bravia (Cat)](cables/ext_foh_cat_out_foh_tvs_hdmi_in.md) | HDMI extender — 4-port (DP-2, FOH) (Cat out) | confirmed |

<a id="boh_tv"></a>
### Pulpit TV / stage confidence monitor

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| HDMI in | [HDMI extender — single (DP-3, pulpit) to Pulpit TV / stage confidence monitor (Cat)](cables/ext_pulpit_cat_out_boh_tv_hdmi_in.md) | HDMI extender — single (DP-3, pulpit) (Cat out) | confirmed |

<a id="outside_tvs"></a>
### Outside TVs (x2) — livestream

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| Feed in | [HDMI extender — 4-port (DP-4, back) to Outside TVs (x2) — livestream (Cat ~200 ft)](cables/ext_back_cat_out_outside_tvs_feed_in.md) | HDMI extender — 4-port (DP-4, back) (Cat out) | confirmed |
