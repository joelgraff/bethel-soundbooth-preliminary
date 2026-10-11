# Power backup for the whole church building (options + cost estimate)

Status: **proposal** (2026-10-11). Written after a short power outage during the Sunday service
(10:34) cut the ATEM's recording and forced a filesystem recovery on the soundbooth PC. The question
asked was what an ideal *power backup* for the church as a whole would look like, and its cost.

Companion: `docs/ups-plan.md` is the small, near-term piece (battery backup for the booth
equipment). `docs/church-backup-plan.md` is *data* backup only (the church already has a NAS).

**Read this first:** the building's electrical service, loads and fuel supply are unknown, and the
price sources found (October 2026) were almost all *residential* guides, several of low quality.
Every figure here is a planning range, not a quote. Commercial/church installs are usually more
expensive than the residential ranges below. Get written quotes from licensed commercial
electrical contractors before any decision.

## 1. What problem is being solved

Two different goals, with very different costs:

| Goal | Meaning | Typical answer |
|---|---|---|
| **A. Don't lose or corrupt anything** | A cut must not damage recordings, files or equipment; the system shuts down cleanly. | UPS on the booth, office and network gear (minutes of runtime). |
| **B. Keep the service running** | Lights, sound, video, stream, HVAC and egress keep working through an outage of minutes to days. | Generator and/or large battery bank with an automatic transfer switch. |

Goal A is cheap and should be done regardless (see `docs/ups-plan.md`). Goal B is a building
project: decide *which loads* must survive, because that is what sets the size and the price.

## 2. Decide the critical loads first

Typical tiers for a church building (to be confirmed with an electrician and the building
committee):

1. **Life-safety** — emergency lighting, exit signs, fire alarm. Usually already on batteries or a
   dedicated emergency circuit; confirm it meets the local fire code for assembly occupancy.
2. **Information/AV** — soundbooth PC, ATEM, camera, PreSonus board, network (switch, router,
   modem), overflow/stage displays. Small: roughly a few hundred watts to ~1.5 kW.
3. **Sanctuary lighting and amplifiers** — larger, intermittent; the amplifiers dominate.
4. **HVAC** — the biggest load by far; often the deciding factor between a "small" and a "large"
   generator. Heating in winter outages may be the real reason to want this.
5. **Kitchen, fellowship hall, office, everything else** — usually *not* worth backing up.

A **critical-loads subpanel** (an electrician moves chosen circuits onto a separate panel) is what
lets a modest generator or battery carry tiers 1–3 instead of the whole building.

## 3. Options

| Option | What it does | Runtime | Notes |
|---|---|---|---|
| **UPS per rack** | Rides through short cuts, clean shutdown. | minutes | Goal A. Cheap. Needed even with a generator (a generator takes ~10 s to start and transfer). |
| **Portable generator + inlet and interlock/manual transfer switch** | A person rolls it out, starts it, flips the switch; powers a chosen subpanel. | hours (fuel) | Cheapest way to get through a long outage; someone must be there. Never backfeed without a proper interlock. |
| **Standby generator + automatic transfer switch (ATS)** | Starts itself within seconds and takes over the building, or just the critical subpanel. | days (natural gas / propane) | Needs a gas supply or propane tank, a concrete pad, permits, an annual service plan and a weekly self-test. |
| **Battery storage (Powerwall class) + critical subpanel** | Silent, instant switch, no fuel. | hours (depends on load) | Short runtime for large loads; best for AV/network/lights, not HVAC. Can be paired with solar. |
| **Hybrid: battery for AV + generator for HVAC/lights** | Combines instant ride-through with long runtime. | days | The "ideal" for a building that streams every week; highest cost. |

## 4. Cost estimates (rough ranges, from third-party guides)

All US dollars, installed unless stated. **Mostly residential figures; commercial installs, three
phase service, longer conduit runs, engineering and permits push costs higher.** Sources are
listed in section 7 and are of mixed quality.

| Item | Rough range | Notes |
|---|---|---|
| UPS for the booth / office rack | $150–$600 each | see `docs/ups-plan.md` |
| Interlock kit (portable generator, existing panel) | $400–$900 | needs a compatible main panel |
| Manual transfer switch, 6–10 circuits | $1,000–$2,200 | critical circuits on a mini-panel |
| Portable generator, 7.5–12.5 kW (equipment) | roughly $1,000–$3,000 | not looked up; add fuel storage |
| Critical-loads subpanel (electrician) | no reliable figure found | quote; roughly a day or two of labour plus parts |
| Standby generator + ATS, ~20–22 kW | **$10,000–$18,000** | residential guides; gas-line work extra |
| Standby generator, ~30 kW+ | **$18,000–$30,000+** | 38 kW quoted at $24,500–$38,000 by one installer |
| Propane instead of natural gas | +$3,000–$6,000 | tank requirements |
| Battery, one Powerwall-class unit (13.5 kWh) | **$13,000–$16,500** (up to ~$20,000 with extras) | each added unit ~ $6,000 |
| Panel upgrade where needed | +$1,500–$3,500 | older 100 A panels often need it |
| Permits and inspection | $150–$300 residential; more for commercial | varies by jurisdiction |
| Annual generator service plan | roughly $300–$700 / yr | not looked up |
| Fuel (propane, for a long outage) | depends on load | size the tank to the run time wanted |

### Three levels for this building

| Level | What you get | One-time (approx.) | Yearly (approx.) |
|---|---|---|---|
| **1. Clean ride-through** | UPS on booth PC/ATEM/network; BIOS "restore on AC power loss". | $300–$900 | ~$0 (battery swap every 3–5 yr) |
| **2. Get-through-an-outage** | Level 1 + critical-loads subpanel + interlock/manual switch + portable generator. | $3,500–$8,000 | $100–$300 (fuel, test run, maintenance) |
| **3. Automatic, whole building or critical loads** | Level 1 + standby generator with ATS (~20–30 kW) on natural gas, annual service. | $12,000–$35,000+ | $400–$900 |
| **3b. Add silent battery for AV** | Level 3 + a battery on the AV/network subpanel. | +$13,000–$20,000 | little |

A common, sensible path: **Level 1 now**, a **load study** from an electrician, then Level 2 or 3
once the real loads and the building's gas service are known.

## 5. Things specific to a church

- **Occupancy rules:** assembly buildings have emergency-power and egress-lighting requirements; a
  generator or battery that serves them may need to be installed and tested to code. Ask the
  building department and the fire marshal.
- **Insurance:** ask the church's insurer; some give credits for standby power, and a hard-wired
  generator may need to be declared.
- **Grants and incentives:** utility rebates for batteries vary widely by utility; nonprofit or
  community-resilience programmes sometimes fund generators for places that shelter people. Worth
  asking the denomination, the county emergency manager and the utility.
- **Who runs it:** an automatic system needs a weekly self-test and a yearly service visit with a
  named person responsible. A manual system needs people who know the procedure.
- **Neighbourhood role:** if the building could serve as a warming/cooling or shelter site,
  that changes the loads (HVAC, kitchen) and the funding options.

## 6. Next steps

1. **Booth first:** buy and fit the UPS (`docs/ups-plan.md`) and set BIOS "restore on AC power loss".
2. Measure the actual loads (main panel, AV rack, HVAC) — an electrician with a clamp meter, or a
   monitor on the main feed for a few weeks.
3. Decide the goal: "clean shutdown" (Level 1) or "keep services running" (Level 2/3), and which
   loads count as critical.
4. Collect two or three written quotes: critical-loads subpanel + interlock, and a standby unit with
   ATS, for natural gas if the building has it (propane if not).
5. Check code, insurance and incentives before ordering.

## 7. What is needed to refine this

- Main service: size (amps), single or three phase, panel age and spare capacity.
- Gas service (natural gas or propane) and where a generator could sit.
- Heating/cooling type and size; what must stay on in winter or summer.
- Lighting/amplifier load, and whether the whole sanctuary or only the stage/AV must stay up.
- How often outages happen and how long they last (utility records; church memory).
- Whether the building will be used as a shelter, and the committee's budget.

## Sources (indicative; verify with quotes)

- Standby generator installed ranges: [ThePricer — standby generator cost](https://www.thepricer.org/how-much-does-a-standby-generator-cost/),
  [Whole-house generator cost 2026](https://usecalcpro.com/blog/whole-house-generator-cost-2026),
  [Northern Virginia installer estimate](https://ajlongelectric.com/blog/generator-cost-northern-virginia-2026).
- Battery storage: [Tesla Powerwall cost analysis](https://poweroutage.us/home-battery-backup/tesla-powerwall-cost-analysis),
  [Powerwall cost 2026](https://jouleio.com/blog/tesla-powerwall-cost/).
- Transfer switches and interlocks: [ThePricer — manual transfer switch](https://www.thepricer.org/how-much-does-it-cost-to-install-a-manual-transfer-switch/),
  [Transfer switch installation cost 2026](https://usecalcpro.com/blog/transfer-switch-installation-cost-calculator-2026).

These are residential-focused guides, several from content sites of uncertain quality; the
searches found nothing specific to commercial or church installs.
