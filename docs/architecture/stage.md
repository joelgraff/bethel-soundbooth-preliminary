# Stage

> Generated from `docs/signal-chain.yaml`. Do not edit; edit the source and regenerate.

![Stage: diagram](img/stage.svg)

*(If the diagram is missing, run the generator on a machine with Graphviz, or open the dashboard's Reference Docs page.)*

## Equipment

| Item | Make | Model | Where | Power | Notes |
|------|------|-------|-------|-------|-------|
| [Stage mics / vocals](#stage_sources) | *not recorded* | *not recorded* | *not recorded* |  |  |
| [Behringer DI800 (8ch)](#di_box) | Behringer | Ultra-DI Pro DI800 (8 ch) | stage-right rack |  | use the bottom-left socket of each channel; ground lift set once; avoid the pad |
| [Roland TD-27 (V-Drums)](#td27) | Roland | TD-27 (V-Drums module) | stage |  |  |
| [PreSonus SW5E — stage right](#avb_switch_sr) | PreSonus | SW5E | stage-right rack |  | port 1 = the board; all 4 ports used |
| [PreSonus SW5E — stage left](#avb_switch_sl) | PreSonus | SW5E | stage left |  | all 4 ports used; port 1 probably the link to stage right (unconfirmed) |
| [NSB 16.8 — stage right](#nsb_right) | PreSonus | NSB 16.8 | stage right (rack with the DI800 and SW5E) |  |  |
| [NSB 16.8 — stage left](#nsb_left) | PreSonus | NSB 16.8 | stage left |  |  |
| [EarMix — Jordan (PoE)](#em_jordan) | PreSonus | EarMix 16M | *not recorded* |  | PoE from the stage-right switch |
| [EarMix — Bass (PoE)](#em_bassist) | PreSonus | EarMix 16M | *not recorded* |  | PoE from the stage-right switch |
| [EarMix — Keys (own power)](#em_keyboard) | PreSonus | EarMix 16M | *not recorded* |  | chained from Jordan's unit; own power, switched off by hand each Sunday |
| [EarMix — Drums (own power)](#em_drums) | PreSonus | EarMix 16M | *not recorded* |  | chained from the bass unit; own power, switched off by hand each Sunday |
| [EarMix — Tom](#em_tom) | PreSonus | EarMix 16M | *not recorded* |  | PoE from the stage-left switch |
| [EarMix — Angie](#em_angie) | PreSonus | EarMix 16M | *not recorded* |  | PoE from the stage-left switch |
| [EarMix — Vocal 2](#em_vocal2) | PreSonus | EarMix 16M | *not recorded* |  | PoE from the stage-left switch |

## Connections, item by item

<a id="stage_sources"></a>
### Stage mics / vocals

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| XLR | [Stage mics / vocals to NSB 16.8 — stage right (mic lines)](cables/stage_sources_out_nsb_right_in.md) | NSB 16.8 — stage right (Mic/line in) | confirmed |
| XLR | [Stage mics / vocals to NSB 16.8 — stage left (mic lines)](cables/stage_sources_out_nsb_left_in.md) | NSB 16.8 — stage left (Mic/line in) | confirmed |

<a id="di_box"></a>
### Behringer DI800 (8ch)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| Instrument in | [Roland TD-27 (V-Drums) to Behringer DI800 (8ch) (4 x 1/4 in TRS)](cables/td27_to_di800.md) | Roland TD-27 (V-Drums) (Out) | confirmed |
| XLR out | [Behringer DI800 (8ch) to NSB 16.8 — stage right (DI out 1-8 -> in 1-8)](cables/di800_to_stagebox_right.md) | NSB 16.8 — stage right (Mic/line in) | confirmed |

<a id="td27"></a>
### Roland TD-27 (V-Drums)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| Out | [Roland TD-27 (V-Drums) to Behringer DI800 (8ch) (4 x 1/4 in TRS)](cables/td27_to_di800.md) | Behringer DI800 (8ch) (Instrument in) | confirmed |

<a id="avb_switch_sr"></a>
### PreSonus SW5E — stage right

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| From console | [PreSonus StudioLive 32SX to PreSonus SW5E — stage right (AVB)](cables/board_avb_to_switch_right.md) | PreSonus StudioLive 32SX (AVB network) (on the PreSonus StudioLive 32SX sheet) | confirmed |
| Stagebox | [PreSonus SW5E — stage right to NSB 16.8 — stage right (AVB)](cables/avb_switch_sr_box_nsb_right_avb.md) | NSB 16.8 — stage right (AVB) | confirmed |
| To stage-left switch | [PreSonus SW5E — stage right to PreSonus SW5E — stage left (AVB)](cables/avb_switch_sr_sl_avb_switch_sl_uplink.md) | PreSonus SW5E — stage left (From stage-right) | confirmed |
| EarMix | [PreSonus SW5E — stage right to EarMix — Jordan (PoE) (AVB + PoE)](cables/avb_switch_sr_monitors_em_jordan_avb_in.md) | EarMix — Jordan (PoE) (AVB in) | confirmed |
| EarMix | [PreSonus SW5E — stage right to EarMix — Bass (PoE) (AVB + PoE)](cables/avb_switch_sr_monitors_em_bassist_avb_in.md) | EarMix — Bass (PoE) (AVB in) | confirmed |

<a id="avb_switch_sl"></a>
### PreSonus SW5E — stage left

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| From stage-right | [PreSonus SW5E — stage right to PreSonus SW5E — stage left (AVB)](cables/avb_switch_sr_sl_avb_switch_sl_uplink.md) | PreSonus SW5E — stage right (To stage-left switch) | confirmed |
| Stagebox | [PreSonus SW5E — stage left to NSB 16.8 — stage left (AVB)](cables/avb_switch_sl_box_nsb_left_avb.md) | NSB 16.8 — stage left (AVB) | confirmed |
| EarMix | [PreSonus SW5E — stage left to EarMix — Tom (AVB + PoE)](cables/avb_switch_sl_monitors_em_tom_avb_in.md) | EarMix — Tom (AVB in) | confirmed |
| EarMix | [PreSonus SW5E — stage left to EarMix — Angie (AVB + PoE)](cables/avb_switch_sl_monitors_em_angie_avb_in.md) | EarMix — Angie (AVB in) | confirmed |
| EarMix | [PreSonus SW5E — stage left to EarMix — Vocal 2 (AVB + PoE)](cables/avb_switch_sl_monitors_em_vocal2_avb_in.md) | EarMix — Vocal 2 (AVB in) | confirmed |

<a id="nsb_right"></a>
### NSB 16.8 — stage right

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| Mic/line in | [Stage mics / vocals to NSB 16.8 — stage right (mic lines)](cables/stage_sources_out_nsb_right_in.md) | Stage mics / vocals (XLR) | confirmed |
| Mic/line in | [Behringer DI800 (8ch) to NSB 16.8 — stage right (DI out 1-8 -> in 1-8)](cables/di800_to_stagebox_right.md) | Behringer DI800 (8ch) (XLR out) | confirmed |
| AVB | [PreSonus SW5E — stage right to NSB 16.8 — stage right (AVB)](cables/avb_switch_sr_box_nsb_right_avb.md) | PreSonus SW5E — stage right (Stagebox) | confirmed |

<a id="nsb_left"></a>
### NSB 16.8 — stage left

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| Mic/line in | [Stage mics / vocals to NSB 16.8 — stage left (mic lines)](cables/stage_sources_out_nsb_left_in.md) | Stage mics / vocals (XLR) | confirmed |
| AVB | [PreSonus SW5E — stage left to NSB 16.8 — stage left (AVB)](cables/avb_switch_sl_box_nsb_left_avb.md) | PreSonus SW5E — stage left (Stagebox) | confirmed |

<a id="em_jordan"></a>
### EarMix — Jordan (PoE)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [PreSonus SW5E — stage right to EarMix — Jordan (PoE) (AVB + PoE)](cables/avb_switch_sr_monitors_em_jordan_avb_in.md) | PreSonus SW5E — stage right (EarMix) | confirmed |
| AVB thru | [EarMix — Jordan (PoE) to EarMix — Keys (own power) (AVB thru)](cables/em_jordan_thru_em_keyboard_avb_in.md) | EarMix — Keys (own power) (AVB in) | confirmed |

<a id="em_bassist"></a>
### EarMix — Bass (PoE)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [PreSonus SW5E — stage right to EarMix — Bass (PoE) (AVB + PoE)](cables/avb_switch_sr_monitors_em_bassist_avb_in.md) | PreSonus SW5E — stage right (EarMix) | confirmed |
| AVB thru | [EarMix — Bass (PoE) to EarMix — Drums (own power) (AVB thru)](cables/em_bassist_thru_em_drums_avb_in.md) | EarMix — Drums (own power) (AVB in) | confirmed |

<a id="em_keyboard"></a>
### EarMix — Keys (own power)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [EarMix — Jordan (PoE) to EarMix — Keys (own power) (AVB thru)](cables/em_jordan_thru_em_keyboard_avb_in.md) | EarMix — Jordan (PoE) (AVB thru) | confirmed |

<a id="em_drums"></a>
### EarMix — Drums (own power)

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [EarMix — Bass (PoE) to EarMix — Drums (own power) (AVB thru)](cables/em_bassist_thru_em_drums_avb_in.md) | EarMix — Bass (PoE) (AVB thru) | confirmed |

<a id="em_tom"></a>
### EarMix — Tom

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [PreSonus SW5E — stage left to EarMix — Tom (AVB + PoE)](cables/avb_switch_sl_monitors_em_tom_avb_in.md) | PreSonus SW5E — stage left (EarMix) | confirmed |

<a id="em_angie"></a>
### EarMix — Angie

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [PreSonus SW5E — stage left to EarMix — Angie (AVB + PoE)](cables/avb_switch_sl_monitors_em_angie_avb_in.md) | PreSonus SW5E — stage left (EarMix) | confirmed |

<a id="em_vocal2"></a>
### EarMix — Vocal 2

| This end | Cable | Other end | Status |
|----------|-------|-----------|--------|
| AVB in | [PreSonus SW5E — stage left to EarMix — Vocal 2 (AVB + PoE)](cables/avb_switch_sl_monitors_em_vocal2_avb_in.md) | PreSonus SW5E — stage left (EarMix) | confirmed |
