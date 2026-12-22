# The booth screen

> **Who this is for:** the computer operator (and anyone sitting at the booth PC)  
> **Before you start:** the intro video; the glossary (widget, Sway, Super key)  
> **Last verified:** 2026-11-18, layout checked against a screenshot of the live booth screen.

The wide monitor in the booth is the booth PC's own screen (**DP-1**). Every window has a fixed place, so it
looks the same every Sunday. If something is missing or in the wrong place, see "If it looks wrong" below.

![The booth screen: top bar, FreeShow, Spotify, and the Camera, Ops and Livestream widgets](img/booth-screen-layout.svg)

| # | Part | What it's for |
|---|------|---------------|
| 1 | **Top bar** | Left: numbered buttons to bring up each app (same as **Super+1 … Super+7**), **Podcast** (Super+P) and **Apps** for anything else. Middle: **Help** (key list), **Hide**, **Windows**, **Close**. Right: the clock, **Logout**, **Restart**, **Shutdown**. |
| 2 | **FreeShow** | Slides, lyrics and videos. Shows list on the left, the **Primary** (front TVs) and **Stage** (pulpit) previews top right. |
| 3 | **Spotify** | Music before and after the service. Its sound goes to the board on **channel 21**. |
| 4 | **Camera** widget | Move the camera (arrows), zoom (slider), **Home**, and **presets** (Pulpit, Pulpit Mid, Pulpit Near, Worship, Baptistry, …). **Wake camera** turns it on from standby (about 20 seconds); **Standby** turns it off (not while the stream is live). |
| 5 | **Ops** widget | Three tabs: **Health** (anything wrong, in plain words), **Services** (each part with a **Restart** button), **Troubleshooting** (logs). |
| 6 | **Livestream** widget | Countdown to the next start (**Edit schedule** to change it, or to set a one-time start for an event), the stream status (**Off air** / live) with **Start / Stop Livestream**, the ATEM recording line with **Start / Stop Recording**, and small previews of what each output is showing. |

## Keys worth knowing

| Keys | Does |
|------|------|
| **Super+1** / **Super+2** | FreeShow / Spotify |
| **Super+3** | Uncover the widgets (if something covers them) |
| **Super+4** | Claude, the booth's AI assistant |
| **Super+5** / **Super+6** / **Super+7** | Web browser / Terminal / Files. Web and Terminal open over FreeShow, Files over the widgets, and Claude (Super+4) over Spotify; **Super+1**, **Super+2** or **Super+3** brings the normal app back |
| **Super+P** | The sermon podcast wizard (over FreeShow; **Super+1** brings FreeShow back). See [Make the sermon podcast](podcast.md) |
| **Super+8** | The full control dashboard |
| **Super+9** | The Recording and Schedule panels |
| **Super+0** | Back to the normal booth screen |
| **Super+H** | The full key list |

**Super** is the key with the Windows logo.

## The other screens

The booth PC also drives three more screens. You don't work on them; you check them:

- **Front TVs** (FreeShow **Primary**, also the ATEM's Camera 3)
- **Pulpit monitor** (FreeShow **Stage**)
- **Overflow TVs** (what the ATEM has on air, with sound)

The Livestream widget's previews show what each one is getting.

## If it looks wrong

- Something covers FreeShow, Spotify or the widgets: **Super+1**, **Super+2** or **Super+3** brings that part back. On another workspace (dashboard, panels): **Super+0**.
- Everything is jumbled: **Super+Shift+L** rebuilds the layout. **Not during the service:** it moves windows,
  including FreeShow.
- A widget is blank or stuck: *Ask Claude* (it can reload one widget); before the service, restarting the PC also fixes it.
- The whole screen is frozen: **Restart** on the top bar (board on first); if that doesn't respond, hold the
  PC's power button.

## Ask Claude

> "The Camera widget is missing from the booth screen. How do I get it back without disturbing FreeShow?"
