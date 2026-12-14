# Make the sermon podcast

> **Who this is for:** the computer operator, or whoever posts the sermon podcast  
> **Before you start:** [The booth screen](booth-screen.md)  
> **Last verified:** 2026-12-13, against the live system (Dec 13 recording); not yet used by a volunteer.

After each service the booth PC gets the recording ready by itself. It finds the sermon, writes down what
was said, and reads the title from the sermon PDF. The wizard shows you all of that. You check the start and
the end by ear, pick the intro, and press one button. You get an MP3 to upload to Spotify for Creators.

## Steps

1. Wait until the livestream is off. The recording is ready about **10 minutes** after the stream stops.
2. Press **Podcast** on the top bar (or **Super+P**). The wizard opens over FreeShow.
3. At the top, pick the service, for example **Sun, Dec 13, 2026 — …**. The newest is first.
   **✓ episode saved** means that Sunday is already done.
4. **Step 1, Start:** press **▶ Play from start**. You should hear the preacher's first words, usually
   "Thank you, … for that prayer". If it starts too early or too late:
   - drag the yellow line on the Start waveform (pull it past the edge to go further), or
   - click a word in the text under the waveform to start just before it, or
   - use **−1 s** / **+1 s** (or **−0.2** / **+0.2**) to move it a little.
   **Fade in** next to the buttons is how long the sound takes to come up (1.5 s is normal).
5. **Step 1, End:** press **▶ Play last 10 s**. You should hear the closing song end and the short cheering and
   applause after it fade away. Move it the same way if needed. Everything after the end is cut off. The sound
   fades out over the last few seconds (**Fade out**: when there is applause it is set to cover it, up to 8 s;
   otherwise 3 s).
6. **Step 2, Intro:** check the speaker's intro (the PC suggests one). **▶ Listen** plays it.
7. **Step 3:** check the **Title** and **Description**.
8. **Step 4:** press **Make episode MP3**. It takes about 2 minutes.
9. When it says **Saved**, listen to the beginning with the player, then press
   **Copy title + description**.
10. Upload the file shown next to **File:** at Spotify for Creators, and paste the title and description.
11. Press **Super+1** to bring FreeShow back.

## How you know it worked

- A green line says **Saved:** with the length, and the file is in **Recordings → podcast → (date)**.
- The episode starts with the intro and then the sermon, both at the same loudness.

## If it didn't work

- **"No service recordings are prepared yet"** or the Sunday is missing → wait 10 minutes, press **Refresh**.
  Still missing: the board recording may have failed that day. Ask Claude (below); the ATEM's recording can
  be used instead. Or download the service video (for example from the church's sermon page) and save it in
  the folder **Recordings → podcast → import**, with the date in the file name (`2026-07-19.mp4`). About
  15 minutes later it is in the list, marked **[download]**.
- **"The livestream is on"** → make the episode after the service.
- **No title** (the PDF wasn't found) → type the title yourself.
- **The start is in the wrong place** (the suggestion is a guess) → find the start by ear as in step 4.
  The yellow lines on the long waveform are the start and the end. Click anywhere on it to listen there.

## Ask Claude

> "The podcast wizard has no recording for Sunday <date>. Can you get it from the ATEM?"

<!-- Writing rules (docs/planning/documentation-plan.md, section 6): short sentences; a word is explained
before it's used (glossary); roles, not names; neutral pronouns; no passwords, PINs, stream keys, IP
addresses or street addresses. Facts come from SYSTEM-STATE.md / docs/equipment-and-connections.md. -->
