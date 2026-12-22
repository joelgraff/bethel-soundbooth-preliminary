# Fix the livestream

> **Who this is for:** the computer operator (and the sound operator, who is free to chase problems during the sermon and the worship set)  
> **Before you start:** the Field Guide's "big picture" and the intro video; know where the **livestream widget** (right edge of the booth screen) and the **Ops** panel (Health | Services | Troubleshooting) are  
> **Last verified:** 2026-11-18, from the docs only (SYSTEM-STATE.md, STATUS.md history). Not yet walked through at the booth.

The livestream is the problem you are most likely to meet: usually it **drops mid-service** (most often an
internet failure). Most faults fix themselves within a minute; this page tells you which ones, and what to press
when they don't.

## The one rule: keep the stream open

Each Sunday's livestream is an event **scheduled on Subsplash**. If our stream stops, Subsplash keeps the event
open for about **90 seconds**, then ends it, and **an ended event can't be restarted** that day. So:

- **Never press Stop Livestream during the service.** Fix the broken part instead (it blinks the stream for a
  few seconds; that's fine).
- If the stream does stop, **start it again straight away**, within the 90 seconds.
- Leave the **camera on** until the service is over (losing the camera for a minute ends the stream, see below).

## How the stream gets out (one minute)

```
Board stream mix (FlexMix 1–2) ─► ATEM (rear stereo mic input) ◄─ camera / slides
                                   │ USB: picture + sound
                                   ▼
                  booth PC: "Camera Capture" ──► overflow TVs (DP-4)
                                   │
                                   ▼
                  "Livestream Relay" ──► internet ──► Subsplash ──► viewers
```

**The best clue: look at the overflow TVs** (or the DP-4 tile in the livestream widget). They come from the
same Camera Capture as the stream.

- **TVs wrong too** → the problem is at or before Camera Capture (board, ATEM, cables, capture).
- **TVs fine, stream wrong** → the problem is after it (Livestream Relay, internet, Subsplash).

## Where to look

- **Livestream widget:** countdown to the next start, **Start Livestream / Stop Livestream**, the recording line
  ("Recording to disk", or amber "NOT recording"), the four output previews, and a coloured banner when the
  capture watchdog has acted (amber = it restarted something in the last 15 minutes, red = a problem now).
- **Ops → Health:** names the broken part. **Ops → Services:** a restart button for each part.
- **Phone alerts:** "Ready / NOT ready" ~15 minutes before the start, "Stream not live yet" ~12 minutes after it,
  and alerts when the stream drops, reconnects or ends.

## Symptoms

### The stream didn't start at 9:23 (countdown says "Starting…", or still "Off air")

The stream starts at 9:23 **whether or not the camera is on**, so the camera is not the reason.

1. Not live after 2 minutes: press **Start Livestream** in the widget and confirm.
2. Still nothing: **Ops → Health** and read the red line; then *Ask Claude* (below).

### The stream is live but the picture is black

The camera is off or in standby. Press **Wake camera** in the camera widget (about 20 seconds), then pick a preset.
"Camera unreachable" instead: check the camera's power. Meanwhile switch the ATEM to slides or the placard (Camera 3).
**Don't press Stop.** About 2 minutes in, your phone also says **"Camera lost - stream still live"**.

### The stream stopped by itself during the service

- **Internet failure** (the most common case) → the stream reconnects **by itself** about 10 seconds after the
  internet comes back. Viewers may hear the sound **twice** for a few seconds while their player catches up
  (this happened when the internet provider failed during a service); it clears up. A phone alert says how
  long it was down. An outage longer than about 90 seconds ends the Subsplash event; then see "The event has
  ended" below.
- **Camera turned off or lost** for a minute → the stream **keeps running** (first 2 hours of a stream), so the
  Subsplash event survives. Your phone and the Telegram group get **"Camera lost - stream still live"** and the
  livestream widget shows a red banner. Switch the ATEM to slides or the placard (Camera 3), then check the
  camera's power and network. **Don't press Stop.** "Camera back" follows when its video returns. (After 2 hours,
  a lost camera does end a stream someone forgot to stop.)
- Stopped and the internet is up: press **Start Livestream** now.

### The event has ended on Subsplash

It can't be restarted. A common cause on special services: **the event was scheduled too short.** Subsplash
ends it at its scheduled end even while we're still streaming (Thanksgiving Eve 2026-11-25: scheduled for 1 hour,
ended mid-service). Schedule special services and events with at least 30–60 minutes to spare. Keep the ATEM **recording** (it doesn't need the internet), tell the steward, and the
recording can be posted afterwards.

### Facebook isn't showing the stream

The booth only sends to Subsplash; Facebook gets it from Subsplash's own Facebook link, which Facebook can drop
without warning. Nothing to press in the booth: tell the steward. They check and reconnect it in the Subsplash
dashboard (steps in `docs/facebook-link.md`). The stream itself is unaffected.

### Clicking or crackling on the stream (and on the overflow TVs)

That's the capture's audio input getting stuck. The watchdog notices and **restarts Camera Capture by
itself** within about a minute (amber banner).

- Still clicking after 2 minutes: **Ops → Services → Camera Capture → Restart**. The stream and the overflow
  TVs blink for about 5 seconds; the Subsplash event stays live.

### Picture frozen or black on the stream

- **Overflow TVs frozen too:** same as above, Camera Capture (watchdog first, then **Restart**).
- **Overflow TVs fine:** the relay or the internet. Wait one minute (it reconnects by itself), then
  **Ops → Health**.
- **Wrong picture** (slides instead of the camera, or the reverse): that's the **ATEM's** choice. Switch it on the
  ATEM; nothing is broken.

### No sound on the stream

- **Overflow TVs silent too:** the stream mix isn't reaching the ATEM. Sound operator: check the **FlexMix 1–2**
  master isn't down or muted, and the cable into the ATEM's rear stereo mic input.
- **Overflow TVs only very quiet:** that's the TV soundbar quirk, not the stream: turn the TV volume to 0, then
  back up.
- **Room has the choir/congregation but the stream doesn't:** those mics are added to the stream mix only;
  check their sends to the stream mix.

### "NOT recording" (amber) in the widget

The ATEM should record whenever the stream is live. Press **Start Recording** in the widget, or the ATEM's
record button.

### The service is over but the stream is still live

Press **Stop Livestream** and confirm: that's the way to end it. Turning the camera off does **not** end it
within the first 2 hours. Don't leave it running: Subsplash keeps an event open for hours while the stream
keeps coming.

### Nothing works / the computer is frozen

Follow the fix-it ladder: restart the one part → restart the computer (board on first) → carry on without it.
Without the computer there is no stream, but the ATEM can still record: press its record button.

## Things not to do

- Don't press **Stop Livestream** during the service, not even to "reset" it: Subsplash ends the event about 90
  seconds later and it can't be restarted. Use **Restart** on the broken part instead.
- Don't turn the camera off before the service ends.
- Don't restart parts that are working. Each Camera Capture restart blinks the stream and the overflow TVs.
- Don't unplug the ATEM's USB cable or power it off during the service: the stream and the overflow TVs come
  from it.

## Ask Claude

Send Claude a message (**Super+4** at the booth, or the Claude app on your phone). Say what you see, not what
you think is wrong:

> "It's 9:30 Sunday. The livestream widget says Off air, the camera is on and the overflow TVs look fine.
> Find out why the stream isn't live and tell me what to press. Don't change anything without asking."

> "People online hear clicking. The overflow TVs click too. What should I do?"

Claude can read the health check, the service logs and the alert history; it can't see the board, the
cables or the TVs, so it will ask you to look.

<!-- To verify at the booth / with the operator (2026-11-18):
 - Answered 2026-11-18 (operator): Subsplash keeps the event open ~90 s after our stream stops, then ends it; an
   ended event can't be restarted. Unknown: whether a clean SRT close makes Subsplash end it sooner.
 - Exact widget wording for "Off air" / "Starting…" and the banner text.
 - The ATEM audio settings for the mic input (should be on; level) and how to check them from the booth.
 - Most common real-world failures (operator: "most often a failure in the livestream") — collect examples. -->
