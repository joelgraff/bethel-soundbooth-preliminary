> Exported 2026-12-15 from the live doc, which is the source of truth: https://claude.ai/artifact/AMAzppdoVNNT6QZ6EzmmLY

# Media room podcast demo: plan, gear, run card and mixer test

Prepared Dec 15, 2026, from the Church media room project (decisions log and README as of Dec 9) and Joel's earlier notes. Nothing newer turned up in Drive, mail or other chats.

## Where the demo stands

- **Dec 9:** leadership heard the media room idea, called it innovative, and showed most interest in podcasting.
- **Plan from that day (proposal, not yet done):** a demo before any kiosk software or remodel. Fake the software with a printed run card, do post-production by hand, and show three uses at one table so nothing moves between them.
  1. **Round-table conversation:** a real 10-minute episode, for example the pastor and a Bible study leader on this week's passage. Three mics, a wide camera and one angle.
  2. **Solo devotional or announcement:** one person to camera for 2 to 3 minutes.
  3. **Remote guest (stretch):** a missionary on the TV by video call. Needs a mix-minus on the mixer. Fallback: "one recording, four outputs" (full video, audio podcast, two short clips).
- **Spending:** within the Pilot's $0 to $200 estimate (cables, mic arms, maybe a capture dongle).
- **Still open since Dec 9:** the PreSonus mixer's model and whether it records each mic separately. Joel settled the cameras on Dec 15: his DJI Osmo Action and iPhone SE. No demo date or audience is written down anywhere.
- **Out of date, not changed yet:** the project instructions still use the old 1A/1B/2 phase names. The council brief and the development plan got a demo section on Dec 15.

## Gear for the demo

| Item | Status | Role in the demo |
| --- | --- | --- |
| Portable PreSonus mixer with USB, 8 or 12 channel | On hand, model not confirmed | Three mics, one track per mic |
| Focusrite 2-channel USB interface | On hand | Backup, but only two mics |
| Spare mics | On hand, types not listed | Need three dynamic mics |
| Old Windows PC, strong processor | On hand | Records the mixer with PreSonus's own software for the demo |
| Old Linux laptop | On hand | Spare, or OBS preview on the TV |
| TV from an unused room | On hand | Shows people the camera view; remote guest screen |
| Joel's 8 acoustic panels | On hand | Hung per the Option B layout around the set end |
| Cameras | **Joel's DJI Osmo Action and iPhone SE, settled Dec 15** | DJI as the wide shot, iPhone as the angle |
| Lights, 2 on stands, about 5,000 K | **Not listed as on hand** | Even light on faces |
| Headphones | **Not listed** | At least the host |
| Mic stands or arms, 3 XLR cables, table, 3 chairs | **Not confirmed** | Table set |

**Cameras.** Joel's DJI Osmo Action is the wide shot and his iPhone SE is the angle. Each records its own file, and one clap at the start lines both up with the mixer audio, so no capture gear is needed. The sanctuary PTZ cameras stay in the balcony.

- **DJI Osmo Action (wide):** on a tripod near the TV, facing the table. Narrowest field of view (Standard or Dewarp), 30 fps, stabilization off, plugged into USB-C power.
- **iPhone SE (angle):** on a tripod with a phone clamp at one side, about 45 degrees to the host. The free Blackmagic Camera app locks exposure, focus and white balance. 30 fps, plugged in, Airplane mode on so a call can't stop the take.
- **Both:** shutter at 1/60 so the ceiling lights don't flicker, white balance locked to match the lights (about 5,000 K), and room for at least 20 minutes of video.
- **Still needed:** two tripods and a phone clamp, if they aren't on hand.
- **TV:** this setup gives no live picture on the TV, so use the TV for the remote guest or leave it off.

## Run card (the stand-in for the kiosk)

Print and laminate this for the table.

1. **Turn on** the mixer, the computer, the TV and both cameras. Wait for the recording screen.
2. **Sit and check in.** Headphones on, mic about a fist away from your mouth. Each person says their name and counts to five while the operator checks that each mic's meter sits in the green.
3. **Start recording** on the computer, then on each camera. Everyone claps once, together.
4. **Talk.** Look at each other, not the TV. The host gets a hand signal at one minute left.
5. **Stop** the cameras, then the computer. The files are saved in a folder named with today's date. Done.

### Demo order (about 30 minutes)

- **2 min:** what the room is for.
- **12 min:** round-table episode, recorded live.
- **4 min:** solo devotional by one volunteer.
- **5 min:** remote guest, or the "one recording, four outputs" fallback.
- **2 min:** before and after: play 30 seconds of raw audio, then the same 30 seconds cleaned up. Processing takes time, so record and process a practice session the week before and play that.
- **5 min:** questions.

## Test: does the mixer record each mic separately?

Do this first, a week or more before the demo. What I found: a review describes the AR12 USB as a 14-in, 4-out USB interface, and PreSonus's support page says its Capture software makes one track per input on AR and ARc mixers. A Linux audio forum user reported an AR16 showing 18 inputs on Linux. Nothing I found says whether the per-channel USB signal is taken before or after the channel fader, so the test checks that.

**Step 0: write down the model** printed on the front panel (for example AR8, AR12, AR16, with or without a "c").

**Test A: Windows PC, PreSonus software (for the demo)**

1. Install PreSonus Universal Control and Capture on the Windows PC.
2. Plug three mics into channels 1 to 3 and set gain so speech peaks in the green.
3. Record 60 seconds: each person says their name alone in turn, then all three talk at once.
4. Pull channel 1's fader all the way down for 10 seconds while still talking, then turn its EQ hard one way.
5. Mute channel 2 for 10 seconds.
6. Stop and look at the tracks.

**Pass if:**

- There are three separate tracks, and each person is clearly loudest on their own track.
- You know whether the fader, EQ and mute change the recorded track. If they do, mark the faders and leave them alone during recordings.
- The files open at 48 kHz, 24-bit (write down what Capture uses).

**Test B: Ubuntu (later, for the real room)**

1. Plug the mixer into the Linux laptop and check that it shows up as an input with more than two channels (for example in Audacity's recording device list, or with `arecord -l`).
2. In Audacity, set recording channels to the number shown and repeat steps 2 to 6 above.
3. **Pass if** the same three separate tracks appear.

**If Test A fails:** use the Focusrite for a two-person demo, or record the three mics as one stereo mix and say so at the demo. The optional Zoom PodTrak P4next in the budget is the fix for the real room.

## Questions only Joel can answer

1. **Cameras:** settled Dec 15: Joel's DJI Osmo Action and iPhone SE.
2. **Mixer and date:** which PreSonus model is it, and is there a date or a group of people the demo is for?

The council brief now has a "Next step: a short demo" section, and the development plan has a Demo row ahead of M0.
