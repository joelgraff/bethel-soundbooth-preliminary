# Media room screens: panels and admin mode

How the media PC's two screens are laid out, how to design a screen, and how to get from the kiosk to a normal
desktop and back. Installed by `deploy/setup.sh`; the live state is in `../../SYSTEM-STATE.md` (Kiosk session).

## The idea

Like the booth's widget panels: each screen is cut into **panels**, and each panel is its own borderless window
(a web page in a Vivaldi app window, or any program). They sit edge to edge, so the screen looks like one
designed surface with no window frames. You design the screens; the framework only places and keeps the panels.

- **Screens:** `kiosk` (the monitor at the desk, has the keyboard) and `tv` (the room TV, never has the
  keyboard). Which output is which is set in `/etc/mediaroom/kiosk.conf`.
- **Layout file:** `/etc/mediaroom/panels.json` on the media PC. Created once from `deploy/kiosk/panels.json`;
  after that it is yours, and `setup.sh` never overwrites it.
- **Keeper:** `kiosk-panels.py` starts every panel, places it, restarts it if it closes or crashes, moves the
  TV's panels when the TV is plugged in or out, and puts back any panel whose size drifts.

## Designing a screen

1. Edit `/etc/mediaroom/panels.json` (over SSH, or in the admin desktop below) and save. The kiosk applies it
   within about a second: moved or resized panels move, panels with a new address restart, removed ones close.
2. Check it before or after saving. It prints each panel's pixel rectangle on the screens connected now:

       sudo -u kiosk SWAYSOCK=$(ls -t /run/user/$(id -u kiosk)/sway-ipc.*.sock | head -1) \
           /usr/local/lib/mediaroom/kiosk-panels.py --check

   A broken file is not applied: the screens keep the last good layout, and the reason is in
   `~kiosk/.local/state/mediaroom/panels.log`.
3. Keep the design in git: copy the file you like into `deploy/kiosk/panels.json` in the repo.

### The format

```json
{
  "screens": {
    "kiosk": {"panels": [
      {"name": "main",  "url": "http://127.0.0.1:8000/",        "w": 65, "focus": true},
      {"name": "side",  "url": "http://127.0.0.1:8000/status",  "x": 65, "w": 35, "h": 60},
      {"name": "lower", "url": "http://127.0.0.1:8000/preview", "x": 65, "y": 60, "w": 35, "h": 40}
    ]},
    "tv": {"same_as": "kiosk"}
  }
}
```

| Field | Meaning |
|---|---|
| `name` | Letters, digits, `-` or `_`; unique on its screen. Each panel keeps its own browser profile by name. |
| `url` | A page, shown in its own Vivaldi app window (no tabs, no address bar). |
| `cmd` | Instead of `url`: any program (a camera preview, a clock). It must open its own window and stay running. |
| `x`, `y`, `w`, `h` | Position and size. A number is a percentage of the screen; `"640px"` is pixels. Leave one out for "to the edge" (`x`/`y` default 0, `w`/`h` to the right or bottom edge). |
| `focus` | The panel that gets the keyboard and the clicker (default: the first kiosk panel). |
| `same_as` | Instead of `panels`: this screen shows the same panels as the named screen. |

**The TV follows the kiosk (Joel, 2026-12-16):** the TV gets its own page, `/tv`, which shows the same moment as the
kiosk at room size. The UI-1 prototype has it now (`prototype/`); the shipped `panels.json` uses it.
**Same screen on both** is still possible with `"tv": {"same_as": "kiosk"}`. The TV gets its own copy
of each panel, drawn at the TV's own resolution. They are separate copies of the page: what someone types on the
kiosk appears on the TV only when the page keeps the two in step (the app will, through its server). Real screen
mirroring (`wl-mirror`) hung on this PC's graphics, 2026-12-15.

**Panels that overlap:** allowed; the later panel in the list is on top. Gaps show the dark background.

## Admin mode: a normal desktop at the kiosk

| To | Do |
|---|---|
| Leave the kiosk | Press **Ctrl+Alt+Shift+A** on the kiosk keyboard. The kiosk closes and a text login screen appears. |
| Get the desktop | Log in as `mediaroom` (Joel's console password). The Ubuntu (GNOME) desktop starts, with admin rights. |
| Go back to the kiosk | In GNOME, open **Return to kiosk** from the app grid. Or log out and wait. |
| Changed your mind at the login screen | Wait: after 3 minutes with nobody logged in, the kiosk comes back by itself. |
| Over SSH | `sudo return-to-kiosk` brings the kiosk back from anything. `sudo systemctl stop greetd` blanks the screens for maintenance (`sudo return-to-kiosk` resumes). |

Why `return-to-kiosk` and not `systemctl restart greetd`: greetd starts the kiosk only once per boot. It leaves
`/run/greetd.run` behind, and while that file exists a restart shows the login screen instead.
`return-to-kiosk` removes the file, then restarts greetd.

With the two GT 720s, GNOME only drives the first card (`HDMI-A-1` and its neighbours): a TV on the second
card stays dark in admin mode (2026-12-15). One graphics source for both screens fixes that.

The admin login is protected by the `mediaroom` password; the `kiosk` account itself has no password and no
admin rights. This is the computer's admin mode. The app's own admin screen (PIN, M2) is separate and stays
inside the kiosk.

## Files

| In the repo (`deploy/kiosk/`) | On the media PC |
|---|---|
| `kiosk-panels.py` | `/usr/local/lib/mediaroom/kiosk-panels.py` |
| `panels.json` | `/etc/mediaroom/panels.json` (first install only) |
| `sway.config` | `/home/kiosk/.config/sway/config` (root-owned; the admin key binding lives here) |
| `kiosk-session.sh` | `/usr/local/lib/mediaroom/kiosk-session.sh` (runs Sway; clears leftovers of earlier sessions) |
| `kiosk-admin.sh` | `/usr/local/lib/mediaroom/kiosk-admin.sh` (the admin key) |
| `greetd.toml` | `/etc/greetd/config.toml` |
| `admin-greeter.sh` | `/usr/local/lib/mediaroom/admin-greeter.sh` (the login screen, tuigreet) |
| `return-to-kiosk`, `return-to-kiosk.desktop` | `/usr/local/sbin/return-to-kiosk`, its GNOME launcher |
| `sudoers-greeter` | `/etc/sudoers.d/91-mediaroom-greeter` (the login screen may run `return-to-kiosk`, nothing else) |
| `placeholder/` | `/usr/local/share/mediaroom/placeholder/` |
