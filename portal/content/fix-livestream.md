# Fix the livestream

> **Who this is for:** the computer operator (and the sound operator, who is free to chase problems during the
> sermon and the worship set)
> **Before you start:** the Field Guide's "big picture" and the intro video; know where the **livestream widget**
> (right edge of the booth screen) and the **Ops** panel (Health | Services | Troubleshooting) are
> **Last verified:** 2026-11-18, from the docs only (SYSTEM-STATE.md, STATUS.md history). Not yet walked
> through at the booth.

The livestream is the problem you are most likely to meet. Most faults fix themselves within a minute; this
page tells you which ones, and what to press when they don't.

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

The automatic start **waits for the camera** (up to 20 minutes) so it never streams a black picture.
1. Is the **camera** on? Turn it on; the stream starts by itself once the camera answers (about a minute).
2. Camera on and still not live after 2 minutes: press **Start Livestream** in the widget and confirm.
3. Still nothing: **Ops → Health** and read the red line; then *Ask Claude* (below).

### The stream stopped by itself during the service

- **Camera turned off or lost** for a minute → the stream **ends on purpose** (that's how it ends after the
  service). It does **not** restart by itself: turn the camera back on, then press **Start Livestream**.
- **Internet blip** → the stream reconnects **by itself** in about 10 seconds. Viewers may hear a few seconds
  of doubled sound while their player catches up; it clears up. A phone alert says how long it was down.
- Still off after a minute and the camera is on: press **Start Livestream**.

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

Turn the camera off: the stream ends about a minute later. Or press **Stop Livestream**. Don't leave it:
Subsplash keeps an open event running for hours.

### Nothing works / the computer is frozen

Follow the fix-it ladder: restart the one part → restart the computer (board on first) → carry on without it.
Without the computer there is no stream, but the ATEM can still record: press its record button.

## Things not to do

- Don't press **Stop Livestream** to "reset" the stream: it ends the event for viewers. Use **Restart** on the
  broken part instead.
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
 - After Stop then Start Livestream, does Subsplash resume the same event or start a new one? Do viewers need to refresh?
 - Exact widget wording for "Off air" / "Starting…" and the banner text.
 - The ATEM audio settings for the mic input (should be on; level) and how to check them from the booth.
 - Most common real-world failures (operator: "most often a failure in the livestream") — collect examples. -->
