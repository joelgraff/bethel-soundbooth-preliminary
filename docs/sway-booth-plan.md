# Plan: move the booth desktop from GNOME to Sway

Status: **proposal + headless prototype done (2026-10-08)**. GNOME stays the default until
the live trial (phase 3) passes. Nothing here has touched the running session.

## Why

Mutter (GNOME) owns window placement and offers no supported way to say "this window lives on
DP-2". Everything we have built fights that from outside, and breaks on GNOME upgrades:

- X11 tricks (`--ozone-platform=x11` + `xdotool`) just so windows can be moved at all;
- `display-layout-guard` repairing *after* Mutter displaces windows on every layout change
  (ffplay landed fullscreen on DP-1; FreeShow's main window went fullscreen on DP-2 = UI on
  the FOH TVs; Primary hidden and never re-shown);
- Mutter re-packs the remaining outputs when one vanishes (ATEM off -> DP-3/DP-4 shift left);
- GNOME-only capture (`org.gnome.Mutter.ScreenCast`) for the dashboard tiles, which went
  black for DP-2/DP-3 after a display change; `org.gnome.Shell.Screenshot` refused;
- a Shell extension + Auto Move Windows just to put the dashboard on workspace 2.

Sway (wlroots, i3-compatible) makes placement **declarative**: outputs are configured by name
with fixed positions, windows are assigned by rules, and every change is visible on a JSON IPC
event stream. Volunteers only use the apps, so the desktop chrome doesn't matter.

## Headless prototype results (2026-10-08)

Sway 1.11 (Ubuntu 26.04 package) unpacked into a scratch dir, run with
`WLR_BACKENDS=headless` and 4 virtual outputs laid out like DP-1..DP-4. No root, no access to
the real displays or input.

| Check | Result |
|---|---|
| `for_window [title="^Primary$"] move to workspace primary, fullscreen` (same for Stage, Soundbooth Program) | each window fullscreen on its own output, nowhere else |
| Unplug the DP-2 stand-in (= ATEM off) | **other outputs did not move** (positions are config, gaps allowed); the `primary` workspace migrated as a *hidden* workspace; booth output untouched |
| Output returns | `primary` workspace went back to it **automatically**, window still fullscreen |
| `grim -o <output> -s 0.33` | ~0.24 s for the 3440x1440 output in software rendering; PNG only in this build (convert to JPEG) |

Not yet tested (needs the real session): XWayland apps (FreeShow, ffplay, CMP), FreeShow's
own hide-on-disconnect behaviour, real hotplug (a real DP-2 keeps its name, so the fallback
output names used in the prototype aren't needed).

## Target design

### Session

- GDM "Sway" session (from the `sway` package); autologin into it once proven
  (`/var/lib/AccountsService/users/soundbooth` `Session=sway`, root).
- `~/.config/sway/config` installed from `audio-routing/sway/` by `install-soundbooth-system.sh`.
- Session plumbing: sway `exec`s `systemctl --user import-environment WAYLAND_DISPLAY DISPLAY
  SWAYSOCK XDG_CURRENT_DESKTOP` then starts **`sway-session.target`**, which `BindsTo=`
  `graphical-session.target` (this is the *session's own* target — the same role GNOME's
  session units play; our app/service units still must never `Wants=` it, per SYSTEM-STATE).
  Existing `WantedBy=graphical-session.target` units (dashboard, hdmi-preview, guard) keep working.
- Booth apps launched from the sway config (`exec`), not XDG autostart (our `.desktop` files
  say `OnlyShowIn=GNOME`, and config is more explicit anyway).
- **No idle/lock/blanking**: no `swayidle`, no `swaylock`; sway doesn't blank by itself.

### Outputs and workspaces

| Output | Position | Workspace | What goes there (rule) |
|---|---|---|---|
| DP-1 | 0,0 3440x1440 | `booth` (+ spare workspaces) | FreeShow main, browser, Spotify, CMP when started, dashboard on `dash` |
| DP-2 | 3440,0 | `primary` | FreeShow `Primary` -> fullscreen |
| DP-3 | 5360,0 | `stage` | FreeShow `Stage` -> fullscreen |
| DP-4 | 7280,0 | `program` | ffplay `Soundbooth Program` -> fullscreen |

Positions stay fixed when an output disappears, so nothing shifts. `monitors.xml`,
`generate-monitors-xml.py` and most of `display-layout-guard` become unnecessary.

### DP-1 as panels

- Phase A (simple): `booth` workspace split horizontally — a main area (FreeShow / browser /
  CMP, tabbed) and a fixed-width right column holding the camera + livestream widgets stacked,
  by rules on the widgets' `app_id` / class. No titlebars (`default_border none` for widgets).
- Phase B (real panels): a small panel host using **gtk4-layer-shell** (in apt:
  `gir1.2-gtk4layershell-1.0`) that docks the widget pages as layer-shell surfaces with an
  exclusive zone — they reserve screen space like a taskbar, can't be covered or moved, and
  sit outside the tiling tree entirely. Needs a web view inside the panel (WebKitGTK) —
  availability/footprint to check.
- Optional top bar: `swaybar` (built in) or waybar showing clock + service health.

### What gets ported or retired

| Today (GNOME) | On Sway |
|---|---|
| `hdmi-preview-capture.py` (Mutter ScreenCast) | `grim -o DP-2/DP-3` every 2 s -> JPEG into `/dev/shm/soundbooth-dashboard` (same files, dashboard unchanged). Keep the Mutter path selectable while GNOME remains. |
| `capture-screen.py` | `grim -o <output>` |
| `display-layout-guard` | Mostly config. Keep a small **IPC daemon** (`python3-i3ipc`): logs output/window events, re-asserts rules if needed, maybe nudges FreeShow to re-show outputs. |
| `widget-window-ctl.sh` / X11 launch flags | not needed; widgets run native Wayland, placed by rules |
| `start-freeshow.sh` placement loop | rule: `[title="^FreeShow$"] -> booth` |
| dashboard workspace extension + Auto Move Windows | `assign [app_id="SoundboothDashboard"] dash` |
| `ffmpeg-display` DP-4 geometry lookup | rule puts it on `program`; geometry no longer matters |
| GNOME Remote Desktop (unused) | `wayvnc` (see below) |

### Remote development

1. **Now (needs root once):** finish Tailscale login, then SSH over the tailnet (password
   login works; no keys yet). `tailscale up --ssh` would also allow Tailscale SSH (tailnet
   identity, no passwords/keys).
2. **Claude/agent sessions must not live inside the GUI session.** This session runs in
   gnome-terminal, so logging out of GNOME to try Sway would kill it. Run agents in `tmux`
   (started over SSH or from a lingering user service) so a session switch doesn't end them.
3. **Visual remote access on Sway:** `wayvnc` over the tailnet only. Sway can create a
   **virtual (headless) output** just for remote work, so a remote desktop never disturbs the
   physical screens; or attach wayvnc to DP-1 to see exactly what the booth sees.

## Phases

| # | Phase | Who | Exit criteria |
|---|---|---|---|
| 0 | Root prerequisites (below) | operator | packages installed; Tailscale logged in; SSH works over the tailnet |
| 1 | Headless prototype | done | rules + unplug/replug behaviour proven (table above) |
| 2 | Build in repo: sway config, session target, grim preview backend, IPC daemon, widget column; test headless + nested (sway in a window inside GNOME) | Claude | config + ports pass tests; GNOME path unchanged |
| 3 | Live trial on a weekday: pick "Sway" at GDM | operator at booth (+ Claude over SSH/tmux) | checklist below passes; GNOME one logout away |
| 4 | Make Sway the autologin default | operator (root) | a normal Sunday on Sway; rollback = choose GNOME at GDM |

Phase-3 checklist: FreeShow Primary/Stage on DP-2/DP-3 and live slides; ffplay on DP-4 with
audio on HDMI (not Mixer); ATEM off/on and extender reset leave DP-1 unchanged and restore
outputs; Spotify + FreeShow audio to FOH; dashboard + tiles; widgets (camera presets,
livestream start/stop confirm); CMP starts manually; nothing blanks or locks; reboot ->
autologin -> everything up with no hands.

## Risks / unknowns

- **FreeShow under Sway**: Electron via XWayland; FreeShow positions outputs by stored bounds,
  which Wayland compositors ignore — rules should override, but its hide-on-disconnect /
  re-show logic needs a real test.
- ffplay (SDL) fullscreen on the right output — rule-based, needs a real test.
- CMP AppImage (Electron) — manual now, low stakes.
- Desktop icons go away (GNOME `ding`); e.g. `Announcement Slides.mp4` on the desktop —
  use a file manager or a FreeShow media folder instead.
- Different keyboard shortcuts / no GNOME overview — volunteers don't use them.

## Phase 0 commands (operator, needs sudo)

```bash
# Sway + tools (adds a "Sway" choice at the login screen; GNOME stays the default)
sudo apt install sway swaybg grim wayvnc xdg-desktop-portal-wlr python3-i3ipc wl-clipboard gir1.2-gtk4layershell-1.0

# Tailscale: let the soundbooth user manage it, then log in (prints a URL to open)
sudo tailscale set --operator=soundbooth
tailscale up            # add --ssh to also enable Tailscale SSH
```
