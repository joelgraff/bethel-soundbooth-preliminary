# Booth capture day: printable worklist

> **Purpose:** one weekday at the booth to photograph, label, export and film everything the documentation
> needs (plan: `docs/planning/documentation-plan.md`, section 10). Never on a Sunday or during an event.
> **Who:** the operator (needed for the board scene, exports and anything only they know). Photos and labels
> can be done by any helper, e.g. the retired volunteer, using the "anyone" items.
> **Time:** about a full day; it can be split into two half-days (A + B, then C + D).
> **Last updated:** 2026-11-18.

## Bring

- Phone (charged; landscape for video), a small tripod or phone clamp, a torch
- Label maker + spare tape (or masking tape and a marker)
- The MacBook (ATEM Software Control, PreSonus Universal Control)
- This list, printed

**Getting the photos and video to the booth PC:** attach them to a message to Claude in the Claude app
(Super+4 session), or copy them to the booth PC. Raw video stays out of git (`~/Videos/raw/`). Photos go to
`docs/photos/` (no faces of people without consent, no screens showing passwords or addresses).

**Photo rules:** one photo per thing, straight on, well lit, labels readable; then one wider shot showing
where it sits. Say what each photo is (a file name or a note), e.g. `pc-back-panel.jpg`.

## A. Photos and labels (anyone, ~2 h)

- [ ] The booth from the doorway; the booth from the congregation side
- [ ] **PC back panel** (close-up): label **PRESONUS USB** (motherboard port), **ATEM USB** (PCIe card), **DP-1…DP-4**, **LINE OUT → CH 21**
- [ ] **ATEM** front and back; label each HDMI input/output and the rear-left stereo mic input (**STREAM MIX IN**)
- [ ] **Board**: whole surface (in 3 overlapping photos so every channel label reads, incl. **channels 17–24**), then the back panel
- [ ] Board outputs: which cables leave which sockets (FlexMix 1–2 → ATEM; FlexMix 3 → house; others)
- [ ] **Amp rack**: Crown XLS202, Peavey GPS 2600, front and back, cables
- [ ] **Stageboxes** (both NSB 16.8): front with whatever is plugged in, and which side of the stage each is on
- [ ] **DI box** (Behringer 8-ch) and the **TD-27** drum module: what's plugged in
- [ ] **Wireless mics**: receivers, transmitters, chargers; how many
- [ ] **Wedding headsets**: the kit, its charger
- [ ] **Extenders** (GoFanco): every transmitter and receiver, which port goes to which TV, power supplies
- [ ] **SDI→HDMI converter**: make/model label, where it sits
- [ ] **Network switch(es)** in the booth: what's plugged into which port (no addresses needed)
- [ ] **Power**: power strips and what's on each; anything on a wall switch
- [ ] **Each TV**: front TVs, pulpit monitor, overflow TVs (+ the soundbar), nursery TV, conference room TV: a photo of the screen and of its input/model label
- [ ] **Spares** on hand: cables, extenders, batteries
- [ ] **Stage, Sunday layout** (the stage plot): from the booth and from the front of the stage, every mic/stand/DI in place
- [ ] Label every cable at both ends where it's missing, with the same names used in the photos

## B. Board and settings (operator, ~2 h)

- [ ] Read off and note: what every **FlexMix**, aux and main output feeds; FX bus A–D contents; channels 17–24 names; channel 26 (blank on purpose?); channels 2 and 4 (two acoustic guitars?)
- [ ] Stagebox input patch: which stage input → which board channel
- [ ] **Save the "Sunday baseline" scene** on the board (approved 2026-11-18); then recall it once to test it does what's expected
- [ ] **Export** with Universal Control on the MacBook: the board's scenes/project file
- [ ] **Export** the ATEM settings (ATEM Software Control: save the settings file)
- [ ] **Camera presets 1–9**: recall each, take a still of the camera widget, note what it's for
- [ ] **FreeShow**: make the **placard** slide ("camera problem — audio continues"; wording: operator) in a "Booth" show
- [ ] Show (or describe) **copying a recording off the ATEM over the network**; Claude writes the step-by-step
- [ ] Firmware versions: board, ATEM, camera (from their apps or menus)
- [ ] **Speaker wiring tests** at the amp outputs (the tests suggested in an earlier session; operator to look them up): which speakers are on which amp channel

## C. Film (operator + helper holding the phone, ~2 h)

Landscape, steady, quiet room; narrate in your own words or stay silent (the cloned voice can narrate later).

- [ ] **Booth tour** (3–4 min): board, rack, PC, ATEM, multiview, camera, then out to the stage and the TVs
- [ ] **Power on**, start to finish (board → PC → ATEM → camera), and **power off** at the end
- [ ] **Board for the computer operator**: channel 21, the stream-mix master, the mains
- [ ] **Board tour for sound operators** (X1): channel strip, selected-channel area, fader layers, mute groups, the screen
- [ ] **Line check** of a few inputs
- [ ] **ATEM front panel**: switching camera ↔ slides, the record button, what the lights mean
- [ ] **Camera**: moving it and recalling a preset from the widget
- [ ] **Each TV location**: what it should look like during a service
- [ ] **Wedding headset**: switching on, pairing, talking
- [ ] **Stage reset**: putting a moved mic back to the plot

## D. Before leaving

- [ ] Everything back to the Sunday layout; board on the **Sunday baseline** scene
- [ ] Batteries on charge
- [ ] Tell Claude "capture day done" so it can file the photos and update `docs/equipment-and-connections.md`,
      `SYSTEM-STATE.md` and STATUS
