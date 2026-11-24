# Cable: Roland TD-27 (V-Drums) to Behringer DI800 (8ch) (4 x 1/4 in TRS)

> Generated from `docs/signal-chain.yaml` (link `td27_to_di800`). Do not edit; edit the source and regenerate.

| | |
|---|---|
| From | [Roland TD-27 (V-Drums)](../stage.md#td27), Out |
| To | [Behringer DI800 (8ch)](../stage.md#di_box), Instrument in |
| Carries | sound |
| Status | confirmed |
| Connector at the first end | TD-27 outputs: cable 1 = direct out 2, 2 = direct out 1, 3 = master out R, 4 = master out L |
| Connector at the second end | DI800 inputs 1-4 (bottom-left socket of each channel) |
| Cable | four 1/4 in TRS cables, numbered 1-4 at both ends |
| Verified | 2026-11-22, operator |

## Why it is there

The drum module's four outputs are balanced onto the stage boxes through the DI rack; the module's output assignment (not the cables) decides what each carries.

## Read more

- `docs/mixer-channel-map.yaml#stage_boxes.stage_right.drums`
- `docs/equipment-and-connections.md (Stage details)`
