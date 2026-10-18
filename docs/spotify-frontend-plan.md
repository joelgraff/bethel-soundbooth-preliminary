# Spotify: a less cluttered front end (plan, 2026-10-18)

Status: **plan only**, nothing built. Question from the operator: the Spotify desktop app is cluttered
for booth use; could we build a custom front end? Answer: yes, and a useful version is small.

## What the booth actually needs (to confirm with the operator / volunteers)

- Pick the pre-service / post-service / special playlist with one tap (large buttons, no browsing).
- Play / pause, next / previous, a **fade-out** button (ramp down, then pause).
- See what is playing (title, artist, cover art) and how long is left.
- Volume trim for Spotify only (the Mixer gain staging stays as in SYSTEM-STATE: apps -> Mixer sink,
  ensure-audio-routes sets stream volume to 33%).
- Nothing else: no search, radio, podcasts, ads UI, friend activity.

## What exists on this machine (verified 2026-10-18)

- Spotify is the **.deb client 1.2.95** (not the snap), running in the booth tile. It exposes **MPRIS**
  on the user D-Bus (`org.mpris.MediaPlayer2.spotify`) with `PlayPause`, `Next`, `Previous`, `OpenUri`,
  `Metadata` (title, artist, art URL, length), `Position`, and a **writable `Volume`** property.
  (`playerctl` is not installed; the dashboard backend can use `busctl`/`gdbus` or python-dbus.)
- `OpenUri("spotify:playlist:<id>")` starts a playlist in the running app **with no Spotify web API,
  no OAuth app and no API keys**.

## Options

| | A. MPRIS dashboard widget (recommended) | B. Spotify Web API / Web Playback SDK | C. Headless player (librespot) + own UI |
|---|---|---|---|
| Player | existing desktop app, kept running but hidden | browser tab or desktop app | librespot/spotifyd daemon |
| Playlist list | hand-curated buttons (name + URI) | browse the account's playlists | via Web API |
| Needs | nothing new | Premium, OAuth app, token refresh; API terms/limits to re-check | Premium, extra service, audio routing work |
| Effort | small (~1 day) | medium | large |
| Risk | few; works offline of the Web API | tokens expire, rate limits | new audio path through PipeWire/Mixer |

Recommendation: **A**, with the Spotify window moved off the booth tile (own workspace or minimized) so
the clutter simply is not on screen. B only if the operator wants to browse playlists from the widget;
C only if the desktop app proves unreliable.

## Phased plan for A

1. **Now-playing + transport (small).** New cockpit widget `widget-music.html` (same pattern as the camera
   widget; goes in the Ops/left column or replaces the Spotify tile on `booth`): cover art, title/artist,
   progress, play/pause, previous/next. Backend `app/spotify.py` talks MPRIS over D-Bus; `GET /api/spotify`
   (state) and `POST /api/spotify/{playpause|next|previous}`. Poll ~1-2 s (or D-Bus signals).
2. **Playlist buttons.** `~/.config/soundbooth/spotify-playlists.json` (name -> `spotify:playlist:...`),
   an "Edit" mode like the camera preset names; tap = `OpenUri`. Spotify must be running (start it hidden
   at login; the widget shows "Spotify not running - Start" which launches it).
3. **Volume + fade-out.** Slider bound to MPRIS `Volume` (this is Spotify's own gain, independent of the
   Mixer stream volume `ensure-audio-routes.sh` sets - confirm it does not fight that script). Fade button
   ramps `Volume` to 0 over ~5-8 s, pauses, then restores the volume.
4. **Hide the app.** Sway rule: Spotify to a `music` workspace (or scratchpad) and drop it from the booth
   tile layout in `sway-booth-layout.sh`; keep it reachable with a key (like Super+4 for Files).
5. **Safety.** The widget must never be the only way to stop audio in an emergency: the Presonus
   mixer faders stay authoritative. Confirm-token flow is not needed for these (low risk, reversible).

## Open questions for the operator

- Premium account? (needed only for options B/C and some remote-control features.)
- Which 3-6 playlists are used (pre-service, post-service, special)? Are they stable?
- Is a fade-out wanted, and how long?
- Where should the widget live: left column (under camera), as a tab, or on the booth tile where Spotify is now?
- Any need to browse/search from the booth, or are fixed buttons enough?

## Not decided / to verify before building

- Whether MPRIS `Volume` changes are honoured by this Spotify build while PipeWire stream volume is
  managed by `ensure-audio-routes.sh` (test on the booth, not during a service).
- Spotify desktop updates can change MPRIS behavior; the widget should degrade to "unavailable".
