# The fix-it ladder

> **Who this is for:** everyone in the booth. Print it as a card and keep it at the booth.  
> **Before you start:** the booth-screen page (where Ops, Health and Services are)  
> **Last verified:** 2026-11-18, from the docs (not yet tried as a drill).

When something goes wrong, **start at step 1 and only climb if it didn't work.** Each step is bigger than the
one before. Most problems end at step 1.

**First, two rules for during the service:**

- **Keep the livestream open.** Never press **Stop Livestream** to fix something: Subsplash ends the event
  about 90 seconds later and it can't be restarted.
- **The sound in the room doesn't depend on the computer.** Mics, the band and the speakers keep working
  whatever the PC does. Only computer playback (music, video sound), slides and the stream need the PC.

## 1. Restart the one part that's broken (seconds)

1. **Ops → Health** names what's wrong in plain words.
2. **Ops → Services** → the **Restart** button next to that part. It's back in a few seconds.
3. Not sure which part? *Ask Claude* (below), or look the symptom up in the fix pages (for the livestream: the **Fix the livestream** page).

## 2. Restart the computer (about 3 minutes)

Several things are wrong, the widgets are gone, or step 1 didn't help.

1. The board must be on (it is, during a service).
2. **Restart** on the top bar. If the screen is frozen, hold the PC's power button until it goes off, then press
   it again.
3. Everything opens by itself. If the stream was live, press **Start Livestream** as soon as the widget is back.
   If the PC was down more than about 90 seconds, the Subsplash event has ended: carry on with the ATEM
   recording (step 3).

## 3. Carry on without the computer

The PC won't come back, or not before the service.

- **Sound:** the board runs the room by itself.
- **Recording:** press **record on the ATEM**. It doesn't need the PC or the internet.
- **Slides:** none from the PC. *(A laptop with FreeShow plugged into the ATEM is the plan; not set up yet.)*
- **Stream:** none without the PC. *(A laptop fallback is planned; not set up yet.)* Post the ATEM recording
  afterwards.

## 4. Record only

The internet or Subsplash is down: keep the service going, make sure the **ATEM is recording**, and post the
recording afterwards.

## Ask Claude

From your phone (the Claude app) or the booth (**Super+4**). Say what you see:

> "Ops → Health says Overflow TV Display has failed and the overflow TVs are black. What do I press?"

Claude reads the health check and the logs, tells you what to press, and asks before changing anything. It
can't see the board, the cables or the TVs, so it may ask you to look.

## After

Tell Claude or the steward what happened ("note in the booth log that …"), even if it fixed itself.
