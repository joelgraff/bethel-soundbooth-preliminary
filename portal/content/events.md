# Running an event (weddings, funerals and other public events)

> **Who this is for:** any booth staff member running an event; whoever takes the request  
> **Before you start:** the Operate pages for a normal Sunday (power on, slides, sound, livestream)  
> **Last verified:** 2026-11-18, from the operator's description of current practice. Draft: not yet used for a real event.

Events happen about **a dozen times a year**: typically 5 funerals, 2 weddings, 2 recitals, 2 graduations,
a week of AWANA evenings and the annual congregational meeting. Any booth staff member should be able to run
one. Most problems at events come from too little notice, media that arrives late, and a booth left
re-wired for Sunday.

## 1. Take the request

Typical notice: **funerals about a week, weddings about a month**, others a week to two months. Talk to the
organizer (or have them fill in the event request form, when it exists) and get answers to everything in
**section 6**. Two things need a clear yes or no in writing:

- **Streaming:** only on request, and only with consent from the **designated event organizer**.
- **The fee:** funerals, weddings and other third-party uses are charged. The **office coordinator or the
  pastor**, whoever meets the third party, sets out the facility fees; the booth doesn't handle money.

## 2. Plan

- **Who runs it:** one operator is usually enough. **AWANA week** needs one dedicated operator for every night
  (new presentations and music each night).
- **Stage plot and input list:** which mics, where (officiant, readers, musicians, lapel or handheld), and any
  instruments. Note what moves from the Sunday layout; you'll put it back afterwards (section 5).
- **Media:** set a deadline (at least 2 days before) for slideshows, videos and music. Test every file on the
  booth PC (FreeShow), including its sound level. Convert videos FreeShow can't play with
  `convert-for-freeshow.sh` (ask Claude if unsure).
- **Streaming (if requested):** make an **unlisted Subsplash landing page** for the event (information,
  media, an unlisted live stream), and set a **one-time start** in the livestream widget (**Edit schedule** → one-time
  start). The weekly Sunday schedule is not affected. It is saved, so shutting the booth PC down before the event
  is fine, but the PC must be on at the start time: if it's off then, the start is skipped. **Schedule the Subsplash event long enough:** the expected
  length plus 30–60 minutes. Subsplash ends an event at its scheduled end even while the stream is still
  running, and it can't be restarted (Thanksgiving Eve 2026-11-25 was scheduled for 1 hour and ended mid-service).
- **Weddings:** charge the **wireless headsets** you use to talk with the coordinators, and agree the cue words
  for each part of the ceremony.
- **Photographers or videographers who want audio:** offer them the board's stereo recording afterwards
  rather than a cable off the board.

## 3. Set up (arrive at least an hour early)

1. Power on as on a Sunday: **board first**, then the computer, the ATEM, the camera.
2. Set the stage to the event's plot; line-check every mic you'll use.
3. Load the event's show in FreeShow and play each media item once, with sound.
4. Check the screens: front TVs, pulpit, overflow TVs (if used). A slideshow for the overflow TVs plays in
   **FreeShow full screen on Camera 3**, with the ATEM switched to it.
5. If streaming: check the one-time start in the widget and that the Subsplash page is ready.

## 4. During

- **Record everything** on the **ATEM** (its record button, or **Start Recording** in the widget). Events are
  recorded by default, streamed or not.
- If streaming: watch the livestream widget; problems → the **Fix the livestream** page.
- Weddings: follow the coordinator's cues on the headset.

## 5. After: hand over, then reset the booth for Sunday

**Hand over the recording.** Copy the event's recording off the ATEM over the booth network (the ATEM is
reachable from the booth subnet; step-by-step how-to still to be written), and give the organizer an MP4 the
way they prefer: a USB stick, a file-sharing link, or (proposed standard) an unlisted upload on the event's
Subsplash page with its link.

**Reset for Sunday** (do this the same day; events between Thursday rehearsal and Sunday are what most
often break a Sunday):

- [ ] Mics, stands, DI boxes and cables back to the **Sunday stage plot**
- [ ] Board back to the **Sunday baseline** scene (once it exists; until then, undo every change you made and note it)
- [ ] Wireless mic and headset batteries: out, on the charger
- [ ] FreeShow: the event show closed; Sunday's show ready (if known)
- [ ] Stream ended (**Stop Livestream**). The one-time start clears itself once it has run (if the event was cancelled, **Clear** it)
- [ ] ATEM recording stopped; the event's file copied off
- [ ] Screens and overflow TVs back to normal; TV volume sensible
- [ ] Power off: camera (**Standby** in the camera widget), then the rest as on a Sunday
- [ ] Note anything that broke or that you changed in the booth log (STATUS.md, or tell Claude to note it)

## 6. Questions to ask the organizer (the request form)

**Basics:** event type; date; start and end times; rehearsal date and time; organizer's name and phone (kept
off the booth docs); who gives cues on the day.
**People and sound:** who speaks (officiant, readers, family); live music (who, instruments, singers); mics
needed (lapel, handheld, stand); recorded music (titles, files or links, when each plays).
**Screens:** slideshow or videos (files or links; deadline); lyrics or order of service on screens; overflow TVs needed?
**Streaming and recording:** stream? (yes/no, with the organizer's consent) unlisted page wanted? recording
wanted and how to receive it (USB stick, link, Subsplash page)?
**Other:** photographer or videographer (do they need audio?); anything unusual (candles, procession,
communion, a choir); fee acknowledged.

<!-- Open (2026-11-18): where the online form lives (Subsplash forms, to verify; else Google Forms or a form
service; never on the booth PC); the step-by-step for copying a recording off the ATEM over the network (operator demo needed);
the Sunday baseline scene doesn't exist yet (approved 2026-11-18, needs a weekday at the board). -->
