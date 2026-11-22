# "Head to toe" architecture documentation: design note

Status: **proposal, 2026-11-22** (nothing built yet). Written after the board was mapped
(`docs/mixer-channel-map.yaml`). Decisions needed from the operator are at the end.

## Goal

Describe the whole booth from the microphone to the viewer's screen in one model, so the docs can show a
**high-level overview**, then **zoom in** one level at a time down to a single cable, with the reason it is
there. Two examples the operator gave, which the design must handle:

- **PC to board channel 21:** overview "the PC's sound goes to the board" -> the mixer sheet -> the cable card
  "PC 3.5 mm jack to ch 21": why a plain cable is not enough (ch 21 is balanced and hears left minus right),
  what the software loopback does about it, why a summing DI is the permanent fix.
- **Camera to ATEM:** overview "the camera feeds the ATEM" -> the ATEM sheet -> the cable card "camera SDI to
  the SDI-to-HDMI converter to ATEM Camera 2": why the converter exists (the ATEM Mini Extreme has no SDI input),
  its make and model, where it sits.

## What exists today (and what is wrong with it)

| Source | Holds | State |
|--------|-------|-------|
| `docs/signal-chain.yaml` | topology: components, ports, cables, status; rendered to one Graphviz sheet per component on the dashboard | good structure; **stale in places** (see below) |
| `docs/mixer-channel-map.yaml` (new) | the board: channels, mixes, DCAs, AVB sends, input patch, ear mixes, stage-box walk-through | new, operator read-out 2026-11-22 |
| `docs/equipment-and-connections.md` | inventory and cables in prose | partly overtaken by the two YAMLs |
| `SYSTEM-STATE.md` | software, services, policies | canonical, separate concern |
| `portal/field-guide.html` | newcomer overview | hand-drawn, must be kept in step by hand |

Known mismatches in `signal-chain.yaml` against what was confirmed today: the TD-27 is drawn into the stage-**left**
box (it goes through the DI800 into the stage-**right** box); the DI is drawn as "Behringer DI (8ch)" with no model or
channel detail; the in-ear unit is still "Vocal 1" (the board calls it Angie); the stage-box input numbers and the
board's input patch are not represented; the board's back-panel cables (FlexMix 1-2 to the ATEM as two XLR to one TRS,
FlexMix 3 as one XLR split to the Crown, Mix 11/12 as two XLR to the Peavey, ch 21 adapter) are not links yet.

## Proposed model: one fact, one place, five layers

| Layer | Question it answers | Source | Output |
|-------|---------------------|--------|--------|
| L0 Overview | "How does it fit together?" | `signal-chain.yaml` (top level) | one page: the Field Guide big picture, generated |
| L1 Component | "What is plugged into this box?" | `signal-chain.yaml` (one group = one sheet) | the existing dashboard sheets |
| L2 Cable | "What exactly is this connection, and why?" | `signal-chain.yaml` links, extended | one **cable card** per link |
| L3 Board logic | "What is on channel N, which mix, which ear mix?" | `mixer-channel-map.yaml` | `mixer-channel-map.md` (done) |
| L4 Software | "What does the PC do with it?" | `SYSTEM-STATE.md` | unchanged |

Rule: a fact lives in **one** source and is shown elsewhere by reference or generation, never retyped. The cable card
for ch 21 does not copy the loopback explanation: it links to the SYSTEM-STATE section and the channel-map row.

### Extensions to `signal-chain.yaml`

- **Stable `id` on every link** (today links are anonymous), so a card, a sheet and the channel map can point at one.
- **Link fields:** `connector_a`, `connector_b` (e.g. "XLR", "1/8 in TRS", "SDI/BNC", "HDMI"), `cable` (type, length if
  known, label if any), `why` (one sentence: what problem this cable solves), `refs` (list of anchors:
  `channel-map#ch-21`, `SYSTEM-STATE#audio-policy`), `verified` (date + who) next to the existing `status`.
- **Node fields:** `make`, `model`, `location` (booth rack / stage right / front of house), `power` (which strip, PoE),
  `serial` optional. The converter and the DI boxes get real entries (the converter's model is still unknown).
- **New nodes** for what today's file leaves implicit: DI800, the SDI-to-HDMI converter, the two SW5E switches with
  numbered ports, the Crown XLS202 and Peavey GPS 2600 with their two inputs each, the Klipsch soundbar.
- **Channel map cross-links:** `stage_boxes` in the channel map names `nsb_right` / `nsb_left` and their inputs; a
  checker confirms every node id used there exists in `signal-chain.yaml`.

### Generator and checks

- `docs/tools/gen-architecture.py` (new; modelled on `gen-mixer-channel-map.py`) writes `docs/architecture/`:
  `overview.md`, one `<component>.md` per group, one `cables/<link-id>.md` per link. Diagrams reuse the dashboard's
  Graphviz renderer (`dashboard/backend/app/signal_chain.py`) so there is still one drawing engine.
- `--check` fails if a generated page is stale; wired into `tests/run-all.sh --quick` like the layout check.
- Consistency checks (fail the build): every link has `connector_a/b`, `why` and either `verified` or
  `status: needs-verification`; every cable in `mixer-channel-map.yaml: board_connections` has a matching link;
  no dangling ids.
- Volunteer pages (`portal/content/`) stay hand-written but **link to** cards; the Field Guide big picture is
  generated from L0 so the next wiring change updates it automatically.

## Worked example: where each fact lands

| Fact | Lives in | Shown at |
|------|----------|----------|
| ch 21 is balanced; hears L minus R | `signal-chain.yaml` link `pc_lineout_to_ch21` (`why`) + `SYSTEM-STATE` | cable card, mixer sheet note |
| ch 21 trim, label "Compy", DCA 1 | `mixer-channel-map.yaml` | channel map row, linked from the card |
| the summing DI (planned) | the same link, `planned: {node: summing_di}` | card shows "as built" and "planned" |
| the converter exists because the ATEM has no SDI input | link `camera_sdi_to_converter` (`why`) | cable card, ATEM sheet |
| drum cables 1-4 and the TD-27 output assignment | link ids `td27_cable_1..4` | DI800 / stage-right sheet |

## Phases

1. **Reconcile** `signal-chain.yaml` with today's confirmed facts (the mismatches above), add ids. Small, no generator.
2. **Booth visit: inventory** the unknowns: converter make/model, the amps' two inputs and what each drives, the
   SW5E port assignments, NSB serials, cable labels, the control Ethernet's far end, stage-box inputs (the operator
   already flagged a full verification). Photos of nameplates are enough.
3. **Extend the schema** and write `gen-architecture.py`, with the checks.
4. **Publish:** dashboard Reference Docs page (existing), the portal, and a regenerated Field Guide big picture.
5. **Keep it true:** a short "I rewired something" checklist: edit the link, run the generator, done.

## Decisions needed (operator)

1. **Audience.** Is the architecture set for stewards only, or do volunteers read the L0/L1 pages? (Decides how much
   jargon the overview may use and whether pages go in the portal.)
2. **Names.** The channel map names people (Tom, Jordan, Angie, Leah). Fine in the private repo and on the dashboard;
   the **Field Guide is link-shared**, so I would keep it name-free (roles: "drummer", "keys") as it is today. OK?
3. **Where the main entry lives:** the dashboard's Reference Docs page, the portal, or both?
4. **Scope of "head to toe".** Include the whole path to the viewer (Subsplash, internet, router) and the church
   building side (power, network), or stop at the booth's own gear?
5. **Verification marking.** Keep "needs-verification" (dashed on the diagrams) as the visible convention?

## Not decided / risks

- Cable cards for ~60 links is a lot of pages; group the trivial ones (AVB links) into one card per type.
- The dashboard renderer's layout baseline (`signal-chain-layout-check.py`) must be re-baselined after node additions.
- Photos and measurements go stale: `verified` dates make staleness visible instead of hiding it.
