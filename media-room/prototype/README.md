# UI-1: clickable prototype of the recording flow

Phase UI-1 of `../docs/ui-roadmap.md`. The recording flow (M3) runs on the real kiosk monitor and room TV with
sample data and C's layout (Joel, 2026-12-16). Nothing records: the point is to watch people who haven't seen it
walk the screens without help, and fix every place they stall. The app (UI-2, FastAPI) replaces it; the CSS
tokens (`static/tokens.css`) and the words carry over.

## What runs where

| Piece | Where |
|---|---|
| `serve.py` | Python standard library only; port 8000. On the media PC: `mediaroom-prototype.service`, installed by `deploy/setup.sh` into `/usr/local/share/mediaroom/prototype/` |
| `/kiosk` | The desk monitor (`panels.json`: kiosk `main`). Owns the flow |
| `/tv` | The room TV (`panels.json`: tv `main`). Follows the kiosk: same moment, room size, no buttons |
| `/agree?seat=N` | A phone agreeing to be recorded (the QR code on the kiosk and TV) |
| `/phone` | The creator's review and approve page (in the real flow it comes by email) |

The kiosk posts the shared state to the server; the TV and phones wait for changes (long poll), so the TV moves
the moment the kiosk does. State is in memory: restarting the service starts the room fresh. Phones can only
agree or approve; only the kiosk, on the media PC itself, can change the flow.

**Phones:** the QR codes point at the media PC's mDNS name on the room network (`http://mediaroom.local:8000/...`,
made with `qrencode`; the PC's hostname + `.local`, or `MEDIAROOM_QR_HOST` if set). They work only for a phone on that
network, and only where mDNS gets through (guest Wi-Fi with client isolation often blocks it; then set `MEDIAROOM_QR_HOST`
to the address). Without `qrencode` a placeholder pattern
shows instead.

## The flow

Home → (Have a conversation | Record my voice) → Who's here → (voice: your script) → Room check → 3-2-1 →
Recording → All set → Finish (back to Home). Also: My projects → watch one "on the TV"; Help; the status pill.

| Key | Does |
|---|---|
| Enter | The screen's main (purple) button |
| Esc | Back a step, or close a box |
| Page Down / → / ↓ | While recording: the next question (or the next part of the script), on the TV |
| Page Up / ← / ↑ | While recording: the previous one |
| Q | **Prototype only.** In the room check: pretend the current mic is quiet (shows the nudge) |
| Ctrl+Shift+R | **Prototype only.** Start the room fresh (Home, nobody added) |

**What is pretend:** the room check "hears" each name after 4 seconds; "Room ready" is always ready; the
questions, the projects and the review page are samples; Make a video from photos and Record a performance
are not in this phase. The consent wording is a placeholder for the church to write.

## Trying it

- **On the media PC:** it is what both screens show. After a change: copy `deploy/` and `prototype/` to
  `~/media-room/` on the media PC and run `sudo deploy/setup.sh` (it restarts the service when files changed).
- **Anywhere else:** `python3 serve.py --host 127.0.0.1 --port 8765`, then open `/kiosk` and `/tv` in two
  windows.

## The UI-1 test (from the roadmap)

Three people who haven't seen it (one not technical, one older) each do a conversation and a voiceover, with
nobody helping. Watch, don't explain. Write down every stall: where they paused, what they clicked instead, what
they said. Each stall becomes a fix here before UI-2.
