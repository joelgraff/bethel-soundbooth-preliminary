# Plan: move the booth desktop from GNOME to Sway

Status: **phase 2 built + tested headless (2026-10-09)**; phase 3 (live trial at the booth) is next.
GNOME stays the default until the trial passes. Nothing here has touched the running GNOME session.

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

## Phase 2 — what was built (2026-10-09)

Everything is in the repo and deployed to `~/bin`, `~/.config/systemd/user`, `~/.config/sway`
by `install-soundbooth-system.sh`; none of it changes the GNOME session.

| Piece | File | Notes |
|---|---|---|
| Sway config | `audio-routing/sway/config` | outputs by name at fixed positions, workspaces `booth`/`dash`/`primary`/`stage`/`program`, window rules for FreeShow Primary/Stage, the program window, dashboard, widgets (floating+sticky at the GNOME coordinates), a 24 px bar on DP-1, session plumbing + app launches (internet apps via `wait-for-network.sh`) |
| Session target | `audio-routing/systemd/sway-session.target` | started by the config; `BindsTo=graphical-session.target` so dashboard/preview units that are `WantedBy=graphical-session.target` come up |
| Previews | `audio-routing/scripts/hdmi-preview-grim.sh` + `hdmi-preview-grim.service` | `grim` every 2 s into the same `dp2.jpg`/`dp3.jpg` the dashboard reads; `ConditionEnvironment=XDG_CURRENT_DESKTOP=sway` |
| GNOME-only units | `hdmi-preview.service`, `display-layout-guard.service` | now `ConditionEnvironment=XDG_CURRENT_DESKTOP=ubuntu:GNOME`, so they stay out of the way under Sway |
| Program display | `start-ffmpeg-display.sh` | under Sway skips the xrandr DP-4 lookup (XWayland names outputs XWAYLAND0..); the config's rule fullscreens it on DP-4 |
| Test | `audio-routing/tests/sway-config-test.sh` | runs the **real config** headless with 4 virtual outputs + stand-in windows: placement, unplug/re-plug of the DP-2 stand-in (nothing shifts, window returns fullscreen), preview capture. 16/16 pass |

Verified headless only. Not yet exercised on real hardware: FreeShow's own hide-on-disconnect
behaviour, ffplay audio sink under Sway's session (PipeWire/WirePlumber are session-independent),
real monitors/EDIDs, Vivaldi/Spotify on Wayland vs XWayland, `grim` against the real GPU.

## Phase 3 — live trial checklist (operator at the booth)

Before: make sure no Claude session lives only in the GNOME terminal (it dies with the logout) —
enable `claude-remote.service` (docs/claude-remote-continuity.md) or run agents in `tmux`; write
`/handoff`. Pick a quiet day; the booth is silent/dark for a minute during the switch.

1. Log out of GNOME; at the login screen pick the gear -> **Sway**; log in (autologin stays on GNOME
   until phase 4).
2. Within a minute: DP-1 shows the bar + widgets top-right, FreeShow, Spotify, the browser; the
   dashboard is on workspace `dash` (Super+2; Super+1 returns).
3. Put a slide live in FreeShow: Primary on DP-2 TV, Stage on DP-3, **program video on DP-4 with
   audio on the HDMI TV (not Mixer/FOH)** — check `pactl list sink-inputs | grep -B2 ffplay`.
4. Spotify audio reaches FOH (Mixer -> bridge -> board).
5. Power the ATEM off, wait 10 s, on again: DP-1 unchanged; Primary returns fullscreen on DP-2
   without touching anything. (This is the whole point.)
6. Dashboard preview tiles for DP-2/DP-3 update; camera presets move the camera; livestream
   widget shows state (do not press Start).
7. `~/bin/soundbooth-health.sh` -> no new FAIL. Reboot -> back to GNOME at login = rollback done.

Rollback at any point: log out, choose Ubuntu/GNOME. Nothing about GNOME was changed.


## Using the Sway session (booth cheat sheet, 2026-10-09)

Mouse first. Windows on DP-1 are **tabs** across the top of the main area; click a tab to switch.
The camera + livestream widgets live in a reserved strip at the right (940 px). The workspace names
in the small bar at the top-left (`booth`, `dash`) are clickable. Primary, Stage and the program
video are fullscreen on DP-2/3/4 by rule and need no handling.

| Keys (Super = the Windows key) | Does |
|---|---|
| Super+1 / Super+2 / Super+3 | workspace `booth` / `dash` (full dashboard) / `panels` (schedule, recording, troubleshooting, AI chat) |
| Super+4 | **Files overlay**: Nautilus shown over the right-hand 928 px widget strip of DP-1 (any workspace); press again to hide. Parked in the scratchpad, started hidden at login |
| Super+5 | Claude terminal overlay (PREPARED 2026-10-18, not installed): the Claude Code terminal is parked in the scratchpad and shown over the right-hand tile column (where Spotify now fills the full height; x 1800-2500); press again to hide. Independent of Super+4 (Files covers the widget strip), so both can be open. |
| Super+Left / Right | focus the tile to the left / right |
| Super+Shift+L | re-arrange DP-1 into the standard tiles (FreeShow large; Claude terminal over Spotify) |
| Super+Enter | new terminal |
| Super+F | fullscreen on/off (same again to undo) |
| Super+Shift+Q | close the focused window |
| Super+W / Super+E | tabs / split side-by-side |
| Super+Shift+Left / Right | move the window within the row |
| Super+Shift+C | reload the config (apps are not restarted) |
| Super+Shift+E | exit Sway (asks first) |

Mouse: Super+left-drag moves a *floating* window, Super+right-drag resizes it.

Findings from the first live session: Vivaldi under Wayland ignores `--class`, so the dashboard
window's app_id is `vivaldi-127.0.0.1__-Default` (rule now matches the page title); Sway 1.11
ignores `workspace <n> gaps` and applies config `gaps` only to workspaces created later, hence
the `exec_always swaymsg 'gaps right all set 940'`.

### Tiled booth layout (2026-10-09, `audio-routing/scripts/sway-booth-layout.sh`)

```
 DP-1 3440 x 1440     |<------------- 2500 px tiled --------------->|<- 940 px strip, floating ->|
 +--------------------+----------------+--------------+--------------+
 |      FreeShow      | Claude terminal|  Camera ctl  |  Livestream  |
 |     1500 x full    |  1000 x 700    |  460 x 760   | 460 x 1408   |
 |                    +----------------+--------------+              |
 |                    |    Spotify     | Ops tabs     |  (tiles:     |
 |                    |                |  460 x 620   |   all 4 DP)  |
 |                    |                |              |              |
 +--------------------+----------------+--------------+--------------+
```
Browser -> workspace `web`, extra terminals -> `term`, dashboard -> `dash` (deferred for now).
Sway cannot express nested layouts in its config, so the script drives `swaymsg`; it runs at login
after the apps start (waits up to 2 min) and on Super+Shift+L. Tunables: BOOTH_FREESHOW_W,
BOOTH_TERM_H. Lessons: `workspace_layout tabbed` makes every new window arrive inside a tab
container (a workspace keeps the layout it was created under, so the script empties and recreates
`booth`); config files do not allow trailing `# comments`; `gnome-terminal --app-id` needs a D-Bus
service file (the script recognises the Claude terminal by title instead).

### Dashboard panels (2026-10-09)

`widget-health.html` (health banner, issues with Quick Fix, quick actions — not Start/Stop
Livestream, which is the livestream widget's, nor CMP which is manual) and `widget-services.html`
(service list with restart / start-stop) are cockpit panels on the same REST endpoints and
confirm-token flow as the main dashboard. Since 2026-10-18 Health, Services and Troubleshooting share one window, `widget-ops.html` (tabs; each tab is the
existing page in an iframe; the Health tab shows a warn/fail count badge), launched by `start-widget-panel.sh ops` under the
camera widget; the livestream widget takes the whole right column (460 x 1408). Standalone launch still works: `start-widget-panel.sh health|services|troubleshooting`
(Sway config `exec`), placed and pinned by Sway rules, re-placed by `sway-booth-guard.py`.
`js/service-state.js` (stateOf + SECTION_QUICK_FIX) is shared with `dashboard.js` so the views
cannot disagree. The other cards are panels too (2026-10-09), tiled side by side on DP-1's **`panels`** workspace
(Super+3 or click `panels` in the bar): Schedule, Recording, Troubleshooting (needs-attention
list + service log viewer), AI chat. Their logic moved verbatim out of `dashboard.js` into shared
`schedule.js`, `recording.js`, `service-log.js` (line-multiset checked identical; the schedule UI
test now reads `schedule.js`). The full dashboard stays on `dash`. Not added to GNOME autostart
(Sway is the target session).
