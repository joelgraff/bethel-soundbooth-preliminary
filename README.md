# Soundbooth Project

Setup, scripts and documentation for the church soundbooth computer: how it routes audio and video,
runs the livestream, and is rebuilt from a fresh Ubuntu install, plus the pages volunteers use.

**Start with `SYSTEM-STATE.md`** (how the booth works now) and **`STATUS.md`** (open items, then a dated log).
Every other document is listed with one line each in **`docs/INDEX.md`**.

## Layout

| Directory | What's in it |
|-----------|--------------|
| `audio-routing/` | Live scripts (installed to `~/bin`), systemd user units, PipeWire/WirePlumber config, tests |
| `dashboard/` | Web control dashboard (FastAPI backend, cockpit widgets, livestream schedule, PTZ) |
| `replicability/` | Rebuild a booth from scratch (`REBUILD.md`), provisioning and backup scripts |
| `portal/` | Volunteer pages (`content/*.md`), the illustrated Field Guide (`field-guide.html`), front page (`index.html`) |
| `docs/` | Investigations, plans, equipment notes, handoffs; `docs/INDEX.md` lists them all |
| `tests/` | `run-all.sh` runs every automated test (hermetic by default; `--live` adds a smoke test on this machine) |
| `media-room/` | The separate media room kiosk (another computer); read its own `AGENTS.md` first |

## In short

- Software audio (Spotify, FreeShow, browsers) → **Mixer** → board **channel 21** over the PC's analog line-out.
- Program video: ATEM → `ffmpeg-capture` → **ffplay on DP-4** (overflow TVs) and, when started, the
  **livestream** relay to Subsplash (manual, dashboard button, weekly timer or a one-time start).
- Installed copies: `bash audio-routing/scripts/install-soundbooth-system.sh` (`--check` reports drift only).
- Run the tests before installing changes: `bash tests/run-all.sh`.

## Shared knowledge (multi-session)

| File | Purpose |
|------|---------|
| **`SYSTEM-STATE.md`** | Canonical “how the system works”; every session reads this |
| **`STATUS.md`** | Progress and next steps across sessions |
| **`AGENTS.md`** | Rules an AI agent session loads for this project |
| **`docs/MULTI-SESSION.md`** | How to run diagnostics vs troubleshooting vs feature sessions |

## Notes

Internal church soundbooth tooling. Keep sensitive show content and large media out of this tree.
