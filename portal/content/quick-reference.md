# Soundbooth Quick Reference

Updated 2026-11-15. The booth runs the **Sway** desktop (the login-screen choice; "Ubuntu"/GNOME is only
the emergency fallback). If this page and `SYSTEM-STATE.md` disagree, `SYSTEM-STATE.md` wins.

## A normal Sunday

1. Power on the **PreSonus 32SX board first**, then the PC. The PC logs in and starts everything itself.
2. The **livestream widget** (right edge of the booth screen) counts down to **09:23** and starts the
   stream, camera on or not. The camera wakes by itself about 20 minutes earlier; if not, press
   **Wake camera** in the camera widget. The ATEM records to its disk while the stream is live.
3. At the end of the service, press **Stop Livestream** on the widget and confirm; the ATEM recording stops
   2 minutes later. Then press **Standby** in the camera widget. (Turning the camera off does **not** end the stream: within the
   first 2 hours it keeps running and your phone says "Camera lost". Always press Stop.) **Never stop the
   stream during the service:** Subsplash ends the event ~90 s later and it can't be restarted.

## Where things are on the booth screen

- **Top bar:** numbered app buttons (also **Super+1 … Super+7**): 1 FreeShow, 2 Spotify, 3 Panels
  (uncovers the widgets), 4 Claude, 5 Web, 6 Terminal, 7 Files. Then Apps, Help, Hide, Windows, Close;
  on the right the clock, **Logout, Restart, Shutdown**.
- **Right-hand widgets:** **Camera** (pad, zoom, presets 1–9), **Livestream** (countdown, Start/Stop
  Livestream and Recording, the four output previews), **Ops** (Health | Services | Troubleshooting tabs).
- **Super+8** opens the full Control Dashboard, **Super+9** the Recording/Schedule panels,
  **Super+0** returns to the booth. **Super+H** lists every key (`docs/sway-keys.md`).
- From a phone or laptop on the soundbooth Wi-Fi: `http://<booth PC's address>:8420/`, then the PIN.

## When something is wrong

| Level | When | What to do |
|-------|------|------------|
| 1. Restart a part | A preview tile, the stream, sound to the board or a TV is wrong | **Ops → Health** says which part; **Ops → Services → Restart** it. Or ask Claude (**Super+4** on the booth, or the Claude app on a phone) |
| 2. Reboot | Several things wrong, or the widgets are gone | **Restart** on the top bar. If frozen, hold the power button. Board must be on first |
| 3. No PC | The PC won't come back by 09:15 | Record with the ATEM's record button; house sound runs from the board alone (only computer playback is lost) |

## Golden rule (audio)

**Every app that makes sound goes to the PreSonus 32SX board** (through the **Mixer** virtual sink →
board USB return AUX 0/1). Use the board's channel **fader** for that return; preamp gain does nothing
(it's a USB return, not an analog input).

**Exception: program audio** (the program picture on DP-4, shown on the **overflow TVs** in the chapel / fellowship area) plays
through those **TVs' HDMI audio**,
not the board.

Levels set automatically: **Spotify** is held at or below **50%** (it resets its own slider; a guard
service pulls it back), **FreeShow 50%**, other apps **33%**. FreeShow's own in-app volume stays at 100%.
To retune, use `pavucontrol`, then change `FREESHOW_VOLUME_PCT` / `SOFTWARE_VOLUME_PCT` /
`SPOTIFY_VOLUME_PCT` in `ensure-audio-routes.sh` to match.

## Displays

| Connector | Role |
|-----------|------|
| DP-1 | Booth ultrawide (this screen) |
| DP-2 | FreeShow **Primary** → ATEM HDMI input |
| DP-3 | FreeShow **Stage** → the stage TV at the back of the sanctuary, facing the stage |
| DP-4 | Program picture (**ffplay**, window "Soundbooth Program") → the 2 **overflow TVs** (chapel / fellowship area), with audio |

After an HDMI extender glitch or the ATEM being power-cycled, Sway puts the windows back within a few
seconds. If the TV stays black: `systemctl --user restart ffmpeg-display.service`, then check FreeShow's
outputs.

## Command-line fallback

For when the dashboard and widgets are down. Open a terminal with **Super+6**.

```bash
# Full booth health (USB, ATEM, DP-4, SRT, FOH Mixer→PreSonus, services)
~/bin/soundbooth-health.sh

# No sound from apps on the board: re-make the Mixer → PreSonus links
~/bin/ensure-audio-routes.sh

# Livestream only (capture + TV keep running)
~/bin/stop-live-stream.sh
~/bin/start-live-stream.sh

# Capture + TV (does not touch the livestream)
systemctl --user restart ffmpeg-capture.service ffmpeg-display.service

# Core services
systemctl --user status soundbooth.target ffmpeg-capture ffmpeg-srt-relay ffmpeg-display ensure-audio-routes

# See the audio graph
pw-link -l | grep -iE 'mixer|presonus|spotify|vivaldi|ffplay'
```

- **Livestream pieces:** `ffmpeg-capture` (ATEM → local copies for the TV, previews and stream; always on),
  `ffmpeg-srt-relay` (the only part that talks to Subsplash), `ffmpeg-display` (ffplay on DP-4).
  Config: `~/.config/soundbooth/ffmpeg-srt.conf`.
- **Check the stream:** https://dashboard.subsplash.com/-d/#/media/live . "Connected but no video":
  re-arm the live event, then restart `ffmpeg-srt-relay` once.
- **No sound on the board, health all PASS:** it's usually the PC's USB link to the board. Power-cycle
  the board, then run `ensure-audio-routes.sh` (details in `SYSTEM-STATE.md`).
- **Manual-only tools** (not started at boot): `qpwgraph` (visual patchbay), Ardour multitrack:
  `systemctl --user start qpwgraph | ardour`. Camera control is the camera widget (CMP was removed 2026-11-17).

## FreeShow media (webm vs mp4)

- **MP4 (H.264)** plays smoothly (hardware decode). **WebM (VP9)** often stutters: this GPU has no VP9
  hardware decode.
- Convert one file: `~/bin/convert-for-freeshow.sh "/path/to/clip.webm"` (writes a sibling `.mp4`).
- Convert a folder (skips ones already done): `~/bin/convert-for-freeshow-batch.sh [folder]` (default `~/Downloads`).
- Download for FreeShow (prefers MP4): `~/bin/yt-dlp-freeshow.sh "https://..."`.

## Config backup / restore

```bash
~/bin/soundbooth-backup-configs.sh
~/bin/soundbooth-restore-configs.sh ~/soundbooth-project/replicability/backups/soundbooth-config-….tar.gz
```
