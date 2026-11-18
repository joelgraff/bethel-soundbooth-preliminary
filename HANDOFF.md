# Handoff — 2026-11-18: tutorial development (Field Guide + intro video)

## Why
The operator is moving **tutorial development** to a new session (on the booth PC — the voices, caches and
`~/Videos` live here, so not a cloud session). Another session continues in parallel on **Telegram volunteer
alerts**: it owns the uncommitted changes in `audio-routing/scripts/booth-notify.sh` and
`audio-routing/notify.conf.example` — **do not commit, revert or edit those two files.**

Operator is remote. Booth idle (board + ATEM off; health "Booth hardware off" is normal). Not live until Sunday 11-22.

## Read first
`docs/video/README.md` — how both tutorials are built, published and rebuilt (paths, commands, caches, rules).

## State right now
- **Field Guide** published (private, operator's account): https://claude.ai/artifact/QBqCgCXdSXsFWmjT56ZKXf
  (version 6). Source = `portal/field-guide.html` (in sync). Embeds the intro video from its asset store.
- **Intro video** done in the operator's **cloned voice** (operator approved the samples): 5.0 min, 1080p,
  `~/Videos/soundbooth-intro.mp4`; stock-voice copy `~/Videos/soundbooth-intro-stock.mp4`.
- Voice test page: https://claude.ai/artifact/RemU5LwRsEFeXEt87veiET.
- Everything else is committed and pushed.

## Open items (tutorials)
1. **Video doesn't play for people the guide was shared with** (likely the artifact asset store not streaming
   video to some players, esp. iPhone). The operator has the MP4 (Gmail draft to self) and will upload it to
   **Subsplash** (private/unlisted media) or YouTube/Drive. **When the operator sends that link:** replace the
   guide's `<video>` with a "Watch the intro video" link/button to it (keep the AI-voice disclosure), republish,
   copy back to `portal/field-guide.html`, and delete the then-unused video asset (`457c3d6d…`) only after the
   link works.
2. **Unconfirmed fact in both tutorials:** "the board sends a separate stream mix to the ATEM" (dashed line in
   the guide; narration line in chapter "The livestream"). Ask the operator which cable carries the stream's
   sound into the ATEM; fix the guide and that one `LINES` entry, rebuild with `--engine clone` (one line, ~1 min).
3. Ideas the operator may want (ask before doing): real photos of the board/ATEM/cabling (gap 10 of the continuity
   plan) in the guide and video; short per-chapter clips; an `.srt` caption file next to the MP4.
4. Keep tutorials in step with `SYSTEM-STATE.md` (e.g. the dashboard label is now "Overflow TV Display").

## Cautions
- No builds or UI changes while a service/stream is live (Sundays ~09:00–11:00).
- Artifact updates from a new session: read the artifact first, publish with `url`; asset uploads need the page
  to declare `assets` (it does). Allowed asset types are limited (mp4 ok, m4a not).
- Keep the AI watermark on and the AI-voice disclosure on the page; no secrets/addresses/names; neutral pronouns
  for the operator.
- `pkill -f <pattern>` can kill your own shell; kill by PID. No `cmd | grep -q` under pipefail.
- Another session works in this repo (Telegram alerts): check `git status`, commit only your own files.

## Pointers
- `docs/video/README.md`, `docs/video/build-video.py` (narration `LINES`), `docs/video/scenes.html`,
  `portal/field-guide.html`, `STATUS.md` 2026-11-18 entries, `SYSTEM-STATE.md`.
- Recent commits:
  ```
  8cf8ebe Plan: Subsplash push notifications (Topics API) as a free volunteer alert channel; STATUS open item
  61589dd Intro video narrated in the operator's cloned voice; guide plays it (labelled AI-generated); STATUS
  95ce84f Intro video: --engine clone (Chatterbox, CPU) for narration in the operator's own voice
  a5527d8 Newcomer intro video: script + scenes + build pipeline (Piper TTS, Chromium frames, ffmpeg); guide embeds it
  ```
