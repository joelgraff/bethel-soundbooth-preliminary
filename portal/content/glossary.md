# Glossary

> **Who this is for:** everyone. Every booth page and video uses these words the way they're defined here.  
> **Last verified:** 2026-11-18, against SYSTEM-STATE.md and the equipment doc (not yet at the booth). Entries marked *(to verify)* need a check at the board or the booth.

When a page uses a word that isn't here yet, add it here first. Plain meaning first, then where you'll meet it.

## The big pieces

| Word | Meaning |
|------|---------|
| **Board** (mixing board, mixer, desk) | The **PreSonus StudioLive 32SX**. Every microphone and instrument comes into it; it makes the mixes for the room, the stream and the musicians' ears. |
| **ATEM** (say "AY-tem") | The **Blackmagic ATEM Mini Extreme** video switcher. Chooses what's "on air" (camera or slides), records to its own disk, and passes picture and sound to the booth PC over USB. |
| **Booth PC** | The computer in the booth. Runs the slides (FreeShow), sends the stream to Subsplash, feeds the overflow TVs, plays music, and hosts Claude. |
| **PTZ camera** | The pan-tilt-zoom camera, steered from the **Camera** widget. Its picture goes to the ATEM as **Camera 2**. |
| **Stagebox** | A box on the stage that the microphones plug into. Two **NSB 16.8** stageboxes send all their inputs to the board over one network cable (see **AVB**). |
| **EarMix** | The **EarMix 16M** units musicians use to set their own in-ear mix. |
| **Subsplash** | The service that hosts the church's livestream, app and media. Each livestream is a scheduled **event** there. |
| **Claude** | The AI assistant on the booth PC. **Super+4** at the booth, or the Claude app on a phone. It can read the booth's health and logs and help fix or plan things; it can't see cables or screens, so it asks you to look. |

## Sound

| Word | Meaning |
|------|---------|
| **Channel** | One input on the board (one mic, one instrument, or the PC), with its own fader and settings. |
| **Fader** | The slider that sets how loud a channel (or a mix) is. |
| **Gain** (trim, preamp) | How much a microphone's signal is boosted when it first comes in. Set once per input so it's strong but never clips. |
| **Clipping** | Sound too loud for the equipment: it distorts. Red lights on the meters. |
| **Phantom power** (+48 V) | Power the board sends down the mic cable to condenser mics and DI boxes. |
| **DI box** | Turns an instrument's signal (keyboard, bass, acoustic guitar) into a mic-level signal for the board. The booth has an 8-channel Behringer DI. |
| **EQ** (equaliser) | Turns frequency ranges up or down to make a voice or instrument clearer. **High-pass filter**: cuts the low rumble below a set pitch. |
| **Compressor** | Evens out loud and quiet moments automatically, so a singer doesn't jump out or disappear. |
| **Gate** | Silences a channel when it's quiet (keeps drum mics from picking up everything else). |
| **Reverb** | An effect that adds a sense of room. The booth's vocal reverb is on **FX bus A**, sent to the room but not the stream. |
| **FX bus** | A path inside the board for an effect (reverb, delay). Channels send some signal to it; it comes back mixed in. |
| **Mix** | A blend of channels at chosen levels. The booth makes several at once (below). |
| **Main bus** (mains) | The board's main mix. Both the house mix and the stream mix start from it. |
| **House mix** | What the room hears through the speakers. Sent out on **FlexMix 3** as a matrix mix. |
| **Stream mix** | What online viewers and the overflow TVs hear. Sent on **FlexMix 1–2** (stereo) to the ATEM. Adds the audience/choir mics; leaves out the reverb. |
| **FlexMix** | One of the board's assignable mixes; each can be set up as an aux (monitor) mix, a subgroup or a matrix. |
| **Matrix mix** | A mix made from other mixes (here: the main bus) rather than from individual channels. |
| **Aux / monitor mix** | A separate mix for performers to hear themselves. |
| **AVB** | The network connection that carries all the stage audio between the stageboxes, the board and the EarMix units over ordinary network cable. |
| **Channel 21** | The board channel that carries the PC's sound (Spotify, FreeShow videos) over a plain cable from the PC. Its fader is how you turn PC playback up or down in the room. |
| **USB return** | Sound from the PC that reaches the board over the USB cable instead (returns 1–2). A spare path for PC sound; use channel 21 or this, never both. |
| **Mixer** (on the PC) | A virtual "sound bus" on the booth PC that collects all app sound and sends it to the board. Not the board itself. |
| **Scene** | A saved snapshot of the board's settings that can be recalled. The **Sunday baseline** scene puts the board back to its normal Sunday state (planned). |
| **Line check** | Before the service: one person speaks or plays into each mic or instrument to confirm it reaches the board. |
| **Talkback** | A mic on the board that lets the sound operator speak into the musicians' monitors. *(to verify)* |
| **FOH** (front of house) | The main speakers for the congregation, and the position that mixes them. |

## Picture

| Word | Meaning |
|------|---------|
| **Program** | Whatever the ATEM currently has "on air": the picture that goes to the stream and the overflow TVs. |
| **Camera 2 / Camera 3** | ATEM inputs: **Camera 2** is the PTZ camera; **Camera 3** is FreeShow's main output from the PC. |
| **Multiview** | The booth monitor that shows every ATEM input at once. |
| **FreeShow** | The program that shows slides, lyrics and videos. **Primary** output = the big front TVs (and the ATEM's Camera 3); **Stage** output = the pulpit monitor. |
| **RemoteShow** | FreeShow's phone page for advancing slides (needs a PIN). |
| **House TVs** | The TVs in the room, switched off after the service. *(to verify: the front TVs and the pulpit monitor?)* |
| **Front TVs** | The two big TVs facing the congregation. |
| **Pulpit monitor** (stage monitor) | The TV the speaker sees, showing FreeShow's Stage output. |
| **Overflow TVs** | The two TVs in the chapel / fellowship area that show the service (picture and sound), through a soundbar. |
| **DP-1 … DP-4** | The booth PC's four video outputs: DP-1 booth monitor, DP-2 FreeShow Primary, DP-3 FreeShow Stage, DP-4 overflow TVs. |
| **HDMI** | The usual video cable between devices. |
| **SDI** | A sturdier video cable for long runs. The camera uses SDI; a converter turns it into HDMI for the ATEM. |
| **Extender** (GoFanco) | A pair of boxes that carries HDMI over network cable to a far-away TV. The booth's older units are a known weak point. |
| **Placard** | A ready-made slide to show when the camera fails ("camera problem — audio continues"). *(planned)* |

## Livestream and recording

| Word | Meaning |
|------|---------|
| **Livestream** | The service sent live over the internet to Subsplash. Starts by itself at **9:23** on Sundays, whether or not the camera is on. |
| **Event** (Subsplash) | One scheduled livestream on Subsplash. If our stream stops for ~90 seconds, Subsplash ends the event, and it **can't be restarted**. |
| **Unlisted** | A Subsplash page or video that works by link only, not shown in the app or website lists. Used for events. |
| **Camera Capture** | The part of the booth PC that takes the ATEM's picture and sound over USB and feeds both the stream and the overflow TVs. |
| **Livestream Relay** | The part of the booth PC that sends the stream to Subsplash. **Start/Stop Livestream** starts and stops it. |
| **SRT** | The connection method the relay uses to send the stream; it reconnects by itself after an internet blip. |
| **Watchdog** | A helper that watches a part and restarts it if it gets stuck (e.g. the capture watchdog). |
| **Recording** (ATEM) | The ATEM records the program to its own disk (**T9**) whenever the stream is live, or when you press record. |
| **Stream-audio recording** | A separate high-quality audio file of the stream mix, made by the PC during each livestream. |

## The booth screen

| Word | Meaning |
|------|---------|
| **Sway** | The booth PC's desktop: every window has a fixed place. ("Ubuntu" at the login screen is the emergency backup desktop.) |
| **Super key** | The Windows-logo key. **Super+number** opens the booth apps; **Super+H** shows all keys. |
| **Widget** | A small always-visible panel on the right of the booth screen: **Camera**, **Livestream**, **Ops**. |
| **Ops panel** | The widget with three tabs: **Health** (what's wrong), **Services** (restart buttons), **Troubleshooting** (logs). |
| **Dashboard** | The full control page (**Super+8**), also reachable from a phone on the booth Wi-Fi. |
| **Health check** | The automatic check of every part of the booth; its results are on the Ops panel's Health tab. |
| **Restart (a part)** | Stopping and starting one piece of the booth software from **Ops → Services**. Usually takes seconds. |

## People and roles

| Word | Meaning |
|------|---------|
| **Sound operator** | Runs the board on Sunday. Free during the sermon and worship set to chase problems. |
| **Computer operator** | Runs the PC: slides, ATEM switching, camera, stream, recording. |
| **Steward** | Looks after the booth week to week: maintenance, updates, keeping the docs true, with Claude's help. |
