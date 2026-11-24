# PreSonus StudioLive 32SX

> Generated from `docs/signal-chain.yaml`. Do not edit; edit the source and regenerate.

![PreSonus StudioLive 32SX: diagram](img/mixer.svg)

*(If the diagram is missing, run the generator on a machine with Graphviz, or open the dashboard's Reference Docs page.)*

## Equipment

| Item | Make | Model | Where | Power | Notes |
|------|------|-------|-------|-------|-------|
| [PreSonus StudioLive 32SX](#presonus) | PreSonus | StudioLive 32SX | booth | shared strip with the ATEM; the board must be on before or with the PC |  |
| [Crown XLS202](#crown) | Crown | XLS202 | *not recorded* |  | house amplifier, fed by FlexMix 3 |
| [Peavey GPS 2600](#peavey) | Peavey | GPS 2600 | *not recorded* |  | subwoofer amplifier, fed by Mix 11/12 |
| [Bose 251 (x8)](#bose) | Bose | 251 Environmental Speaker x8 | sanctuary |  |  |
| [Subwoofer](#sub) | *not recorded* | *not recorded* | *not recorded* |  |  |

## Connections, item by item

<a id="presonus"></a>
### PreSonus StudioLive 32SX

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB network | [PreSonus StudioLive 32SX to PreSonus SW5E — stage right (AVB)](cables/board_avb_to_switch_right.md) | PreSonus SW5E — stage right (From console) (on the Stage sheet) | confirmed |
| Mix 3 out (house) | [PreSonus StudioLive 32SX to Crown XLS202 (1 XLR, split)](cables/house_mix_to_crown.md) | Crown XLS202 (In) | confirmed |
| Mix 11+12 out (sub) | [PreSonus StudioLive 32SX to Peavey GPS 2600 (2 x XLR)](cables/sub_mix_to_peavey.md) | Peavey GPS 2600 (In) | confirmed |
| Mix 1+2 out (stream) | [PreSonus StudioLive 32SX to ATEM Mini Extreme (2 XLR -> 1/8 in TRS)](cables/stream_mix_to_atem.md) | ATEM Mini Extreme (Mic in (rear-left, stereo 1/8 in)) (on the ATEM Mini Extreme sheet) | confirmed |
| USB (64ch) | [PreSonus StudioLive 32SX to Booth PC (USB return 1–2)](cables/board_usb_to_pc.md) | Booth PC (USB → PreSonus) (on the Booth PC sheet) | confirmed |
| Ch 21 — PC line-out | [Booth PC to PreSonus StudioLive 32SX (ch 21 (regular; DI to buy))](cables/pc_lineout_to_ch21.md) | Booth PC (Analog line-out) (on the Booth PC sheet) | confirmed |
| Ethernet | [PreSonus StudioLive 32SX to Router (Ethernet)](cables/board_control_ethernet.md) | Router (LAN (Ethernet)) (on the Network / Router sheet) | **needs verification** |

<a id="crown"></a>
### Crown XLS202

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| In | [PreSonus StudioLive 32SX to Crown XLS202 (1 XLR, split)](cables/house_mix_to_crown.md) | PreSonus StudioLive 32SX (Mix 3 out (house)) | confirmed |
| Speaker out | [Crown XLS202 to Bose 251 (x8) (8 spk / 2 ch)](cables/crown_out_bose_in.md) | Bose 251 (x8) (In (2 ch, mono each)) | **needs verification** |

<a id="peavey"></a>
### Peavey GPS 2600

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| In | [PreSonus StudioLive 32SX to Peavey GPS 2600 (2 x XLR)](cables/sub_mix_to_peavey.md) | PreSonus StudioLive 32SX (Mix 11+12 out (sub)) | confirmed |
| Speaker out | [Peavey GPS 2600 to Subwoofer](cables/peavey_out_sub_in.md) | Subwoofer (In) | **needs verification** |

<a id="bose"></a>
### Bose 251 (x8)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| In (2 ch, mono each) | [Crown XLS202 to Bose 251 (x8) (8 spk / 2 ch)](cables/crown_out_bose_in.md) | Crown XLS202 (Speaker out) | **needs verification** |

<a id="sub"></a>
### Subwoofer

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| In | [Peavey GPS 2600 to Subwoofer](cables/peavey_out_sub_in.md) | Peavey GPS 2600 (Speaker out) | **needs verification** |
