#!/usr/bin/env python3
# GNOME FALLBACK ONLY — sway is the primary session; this file only matters if someone logs in to the Ubuntu/GNOME session (rollback path). See SYSTEM-STATE "GNOME fallback session".
"""Keep the booth's screens and output windows where they belong as outputs come and go.

Powering the ATEM off removes DP-2 (its HDMI input); Mutter re-lays-out, and
every reconfiguration -- even re-applying an identical layout -- displaces
windows (seen 2026-10-08):
  * the fullscreen ffplay program window jumps to DP-1, covering the booth;
  * FreeShow hides its Primary output when DP-2 vanishes and does not re-show
    it when DP-2 returns; a reconfig also moves Primary onto DP-1 (760,180);
  * a stored/improvised layout can leave DP-1 low-res or mirrored.

Rules, re-checked after every settled MonitorsChanged (plus every 60 s):

1. DP-1 layout. Must be its own logical monitor (never mirrored), 3440x1440,
   scale 1, primary, at 0,0. ~/.config/monitors.xml covers every known set of
   screens (replicability/provision/generate-monitors-xml.py); this catches the
   rest (unknown EDIDs). Fix = apply DP-1 as above + every other output packed
   right, TEMPORARY (never rewrites monitors.xml). Does nothing when DP-1 is
   right, so stored layouts for the others are left alone.
2. Program window (ffplay "Soundbooth Program" -> DP-4), only while
   ffmpeg-display.service is active. DP-4 present but window not on it ->
   restart ffmpeg-display (its start script reads DP-4's geometry). DP-4 gone ->
   minimise the window so Mutter doesn't park it fullscreen on DP-1; rule 2
   restarts it onto DP-4 when DP-4 returns.
3. FreeShow outputs ("Primary" -> DP-2, "Stage" -> DP-3), only for outputs
   FreeShow's settings mark active (so an output the operator turned off stays
   off) and only while that output's screen is present: hidden or misplaced ->
   show it and move it to the screen's top-left.
4. FreeShow main (control) window: shown anywhere but DP-1 -> un-fullscreen,
   un-maximise and put back at start-freeshow.sh's spot on DP-1.

Window rules act only after the same problem is seen twice CONFIRM_MS apart,
skip windows X11 tools can't see, and are rate-limited, so they can't fight
another client or loop.

  display-layout-guard.py            run the guard (systemd user service)
  display-layout-guard.py --check    print every verdict + the layout it would apply; change nothing
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import Gio, GLib

BOOTH = "DP-1"
BOOTH_W, BOOTH_H = 3440, 1440
OTHER_W, OTHER_H = 1920, 1080   # preferred size for the TV/extender outputs
SETTLE_MS = 1500                # hotplug comes as a burst of changes; wait for it to settle
CONFIRM_MS = 3000               # a misplaced window must still be misplaced this much later
PERIODIC_S = 60
MAX_APPLIES = 5                 # layout fixes per WINDOW_S; beyond that, log and back off
MAX_FIXES = 3                   # per window rule per WINDOW_S
WINDOW_S = 300
METHOD_VERIFY, METHOD_TEMPORARY = 0, 1

PROGRAM_UNIT = "ffmpeg-display.service"
FREESHOW_SETTINGS = Path(os.environ.get(
    "FREESHOW_SETTINGS", Path.home() / ".config" / "freeshow" / "settings.json"))

# name, connector, (exact window title, WM_CLASS or None), fix
WINDOW_RULES = [
    ("program", os.environ.get("PROGRAM_CONNECTOR", "DP-4"), ("Soundbooth Program", None), "restart"),
    ("FreeShow Primary", "DP-2", ("Primary", "freeshow"), "place"),
    ("FreeShow Stage", "DP-3", ("Stage", "freeshow"), "place"),
    # FreeShow's control window: belongs on the booth monitor. Seen 2026-10-08 after
    # the ATEM replug: fullscreen on DP-2, on top of Primary -> UI on the FOH TVs.
    ("FreeShow main", BOOTH, ("FreeShow", "freeshow"), "home"),
]
HOME_X, HOME_Y, HOME_W, HOME_H = 120, 100, 1200, 900  # start-freeshow.sh's placement

BUS_NAME = "org.gnome.Mutter.DisplayConfig"
OBJ_PATH = "/org/gnome/Mutter/DisplayConfig"


def log(msg: str) -> None:
    print(msg, flush=True)


# ------------------------------------------------------------- DP-1 layout

def get_state(bus):
    res = bus.call_sync(BUS_NAME, OBJ_PATH, BUS_NAME, "GetCurrentState",
                        None, None, Gio.DBusCallFlags.NONE, -1, None)
    return res.unpack()  # serial, monitors, logical_monitors, properties


def booth_problem(state):
    """None if DP-1 is right (or not connected); otherwise a short description."""
    _serial, monitors, logical, _props = state
    mon = next((m for m in monitors if m[0][0] == BOOTH), None)
    if mon is None:
        return None  # nothing to protect
    cur = next((md for md in mon[1] if md[6].get("is-current")), None)
    if cur is None:
        return "DP-1 is connected but disabled"
    if (cur[1], cur[2]) != (BOOTH_W, BOOTH_H):
        return f"DP-1 mode is {cur[1]}x{cur[2]}"
    lm = next((l for l in logical if any(s[0] == BOOTH for s in l[5])), None)
    if lm is None:
        return "DP-1 is not in any logical monitor"
    x, y, scale, transform, primary, specs, _ = lm
    if len(specs) > 1:
        return "DP-1 is mirrored with " + ", ".join(s[0] for s in specs if s[0] != BOOTH)
    if (x, y) != (0, 0):
        return f"DP-1 is at {x},{y}"
    if abs(scale - 1.0) > 1e-6:
        return f"DP-1 scale is {scale}"
    if transform != 0:
        return f"DP-1 is rotated (transform {transform})"
    # Only "DP-1 is primary", not "DP-1 is the ONLY primary": after a layout that
    # made another output primary, Mutter 50 kept reporting that one as primary
    # too through every later apply (shell behaved correctly). Requiring a single
    # primary would re-apply forever, and each apply displaces windows.
    if not primary:
        return "DP-1 is not primary"
    return None


def pick_mode(modes, w, h):
    """Best mode at w x h (highest rate); else the preferred mode; else the first."""
    sized = [m for m in modes if (m[1], m[2]) == (w, h)]
    if sized:
        return max(sized, key=lambda m: m[3])
    pref = [m for m in modes if m[6].get("is-preferred")]
    return pref[0] if pref else modes[0]


def build_layout(state):
    _serial, monitors, _logical, _props = state
    by_conn = {m[0][0]: m for m in monitors}
    if BOOTH not in by_conn:
        return None
    booth_mode = pick_mode(by_conn[BOOTH][1], BOOTH_W, BOOTH_H)
    if (booth_mode[1], booth_mode[2]) != (BOOTH_W, BOOTH_H):
        return None  # DP-1 can't do its native mode (wrong monitor?) -- don't guess
    layout = [(0, 0, 1.0, 0, True, [(BOOTH, booth_mode[0], {})])]
    x = BOOTH_W
    for conn in sorted(c for c in by_conn if c != BOOTH):
        mode = pick_mode(by_conn[conn][1], OTHER_W, OTHER_H)
        layout.append((x, 0, 1.0, 0, False, [(conn, mode[0], {})]))
        x += mode[1]
    return layout


def apply_layout(bus, state, layout, method):
    serial, _monitors, _logical, props = state
    params = {}
    if "layout-mode" in props:
        params["layout-mode"] = GLib.Variant("u", props["layout-mode"])
    args = GLib.Variant("(uua(iiduba(ssa{sv}))a{sv})", (serial, method, layout, params))
    bus.call_sync(BUS_NAME, OBJ_PATH, BUS_NAME, "ApplyMonitorsConfig",
                  args, None, Gio.DBusCallFlags.NONE, -1, None)


def describe(layout):
    return "  ".join(f"{lm[5][0][0]}@{lm[0]},{lm[1]} {lm[5][0][1]}" for lm in layout)


# ----------------------------------------------------------------- windows

def output_rect(state, connector):
    """(x, y, w, h) of `connector` in desktop coordinates, or None if it isn't active."""
    _serial, monitors, logical, props = state
    mon = next((m for m in monitors if m[0][0] == connector), None)
    cur = mon and next((md for md in mon[1] if md[6].get("is-current")), None)
    lm = next((l for l in logical if any(s[0] == connector for s in l[5])), None)
    if not cur or not lm:
        return None
    # layout-mode 1 = logical: sizes are mode / scale. (Everything here is scale 1.)
    div = lm[2] if props.get("layout-mode", 1) == 1 else 1.0
    return (lm[0], lm[1], round(cur[1] / div), round(cur[2] / div))


def _run(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def find_window(match):
    """(window id, x, y, w, h, viewable) of the largest window with this exact
    title (and WM_CLASS, if given), or None."""
    title, wm_class = match
    best = None
    # xdotool search takes one pattern for all of --name/--class, so filter class here
    for wid in _run("xdotool", "search", "--name", f"^{title}$").split():
        if wm_class and f'"{wm_class}"' not in _run("xprop", "-id", wid, "WM_CLASS"):
            continue
        f = {}
        for line in _run("xwininfo", "-id", wid).splitlines():
            k, _, v = line.strip().partition(":")
            f[k] = v.strip()
        try:
            w = (wid, int(f["Absolute upper-left X"]), int(f["Absolute upper-left Y"]),
                 int(f["Width"]), int(f["Height"]), f.get("Map State") == "IsViewable")
        except (KeyError, ValueError):
            continue
        if w[3] < 100 or w[4] < 100:
            continue  # Chromium/Electron helper windows share titles/classes
        if best is None or w[3] * w[4] > best[3] * best[4]:
            best = w
    return best


def window_problem(rect, win, fix):
    """The action needed ('restart' / 'place' / 'minimise') or None."""
    if win is None:
        return None
    _wid, x, y, w, h, viewable = win
    if rect is None:
        # Output gone. ffplay would be parked fullscreen on another screen;
        # FreeShow hides its own output windows, so leave those be.
        return "minimise" if fix == "restart" and viewable else None
    if fix == "place":
        return None if viewable and (x, y) == (rect[0], rect[1]) else "place"
    cx, cy = x + w // 2, y + h // 2
    on_output = rect[0] <= cx < rect[0] + rect[2] and rect[1] <= cy < rect[1] + rect[3]
    if fix == "home":
        return None if on_output or not viewable else "home"  # minimised is fine
    return None if viewable and on_output else "restart"


def freeshow_active_outputs():
    """Names of FreeShow outputs marked active in its settings (None if unreadable)."""
    try:
        outputs = json.loads(FREESHOW_SETTINGS.read_text()).get("outputs", {})
        return {o.get("name") for o in outputs.values() if o.get("enabled") and o.get("active")}
    except (OSError, ValueError, AttributeError):
        return None


def unit_active(unit):
    return subprocess.run(["systemctl", "--user", "is-active", "--quiet", unit]).returncode == 0


def rule_applies(name, fix):
    if fix == "home":
        # FreeShow titles its output windows "FreeShow" until their real titles ("Primary",
        # "Stage") are set, so during startup an output window looks exactly like the main
        # window. Homing it shrank the Primary output to 1200x900, FreeShow saved that, and it
        # then recreated Primary at 640x480 on every start (2026-10-11, FOH showed the desktop).
        # Only treat a "FreeShow" window as the main one once every active output has its own
        # titled window, i.e. startup has finished.
        active = freeshow_active_outputs()
        if active is None:
            return False
        return all(find_window((out, "freeshow")) is not None for out in active)
    if fix == "restart":
        return unit_active(PROGRAM_UNIT)
    active = freeshow_active_outputs()
    return active is not None and name.removeprefix("FreeShow ") in active


def apply_window_fix(fix, win, rect):
    wid = win[0]
    if fix == "minimise":
        _run("xdotool", "windowminimize", wid)
    elif fix == "restart":
        subprocess.run(["systemctl", "--user", "restart", PROGRAM_UNIT])
    elif fix == "home":
        _run("wmctrl", "-i", "-r", wid, "-b", "remove,fullscreen")
        _run("wmctrl", "-i", "-r", wid, "-b", "remove,maximized_vert,maximized_horz")
        _run("xdotool", "windowmove", "--sync", wid, str(rect[0] + HOME_X), str(rect[1] + HOME_Y))
        _run("xdotool", "windowsize", "--sync", wid, str(HOME_W), str(HOME_H))
    elif fix == "place":
        _run("xdotool", "windowmap", wid)
        _run("xdotool", "windowmove", "--sync", wid, str(rect[0]), str(rect[1]))
        # Mutter can push a window below the top bar if it thinks that screen is
        # primary; one more move after mapping settles it (seen 2026-10-08).
        _run("xdotool", "windowmove", "--sync", wid, str(rect[0]), str(rect[1]))


# ------------------------------------------------------------------ driver

class Guard:
    def __init__(self, bus):
        self.bus = bus
        self.pending = 0
        self.applied = []
        self.fixes = {}     # rule name -> [monotonic times]
        self.suspect = {}   # rule name -> action seen once, awaiting confirmation

    def schedule(self, *_args, delay=SETTLE_MS):
        if self.pending:
            GLib.source_remove(self.pending)
        self.pending = GLib.timeout_add(delay, self.check)

    def periodic(self):
        self.check()
        return True

    def check(self):
        self.pending = 0
        try:
            state = get_state(self.bus)
            if self.fix_layout(state):
                return False  # the resulting MonitorsChanged re-runs check()
            self.check_windows(state)
        except GLib.Error as exc:
            log(f"ERROR: {exc.message}")
        return False

    def fix_layout(self, state):
        problem = booth_problem(state)
        if problem is None:
            return False
        layout = build_layout(state)
        if layout is None:
            log(f"WARNING: {problem}; DP-1 has no {BOOTH_W}x{BOOTH_H} mode, leaving it alone")
            return False
        now = time.monotonic()
        self.applied = [t for t in self.applied if now - t < WINDOW_S]
        if len(self.applied) >= MAX_APPLIES:
            log(f"WARNING: {problem}; already corrected {MAX_APPLIES}x in {WINDOW_S}s, backing off "
                "(something else keeps changing the layout)")
            return False
        log(f"{problem} -> applying: {describe(layout)}")
        apply_layout(self.bus, state, layout, METHOD_TEMPORARY)
        self.applied.append(now)
        return True

    def check_windows(self, state):
        recheck = False
        for name, connector, match, fix in WINDOW_RULES:
            if not rule_applies(name, fix):
                self.suspect.pop(name, None)
                continue
            rect = output_rect(state, connector)
            win = find_window(match)
            action = window_problem(rect, win, fix)
            if action is None:
                self.suspect.pop(name, None)
                continue
            if self.suspect.get(name) != action:  # first sighting: look again once settled
                self.suspect[name] = action
                recheck = True
                continue
            self.suspect.pop(name, None)
            now = time.monotonic()
            times = self.fixes[name] = [t for t in self.fixes.get(name, []) if now - t < WINDOW_S]
            if len(times) >= MAX_FIXES:
                log(f"WARNING: {name} needs '{action}' but was fixed {MAX_FIXES}x in {WINDOW_S}s; backing off")
                continue
            log(f"{name}: window at {win[1]},{win[2]} {win[3]}x{win[4]} "
                f"({'shown' if win[5] else 'hidden'}), {connector} is {rect} -> {action}")
            apply_window_fix(action, win, rect)
            times.append(now)
        if recheck:
            self.schedule(delay=CONFIRM_MS)


def main() -> int:
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    if "--check" in sys.argv:
        state = get_state(bus)
        print(f"DP-1: {booth_problem(state) or 'ok'}")
        for name, connector, match, fix in WINDOW_RULES:
            rect = output_rect(state, connector)
            win = find_window(match)
            applies = rule_applies(name, fix)
            verdict = window_problem(rect, win, fix) if applies else "rule off (unit inactive / output not active)"
            print(f"{name}: {connector} {rect}, window {win[1:] if win else 'not found'} -> {verdict or 'ok'}")
        layout = build_layout(state)
        if layout:
            print(f"layout it would apply: {describe(layout)}")
            apply_layout(bus, state, layout, METHOD_VERIFY)  # Mutter validates, applies nothing
            print("Mutter accepts that layout (verify-only, nothing changed)")
        return 0
    guard = Guard(bus)
    bus.signal_subscribe(BUS_NAME, BUS_NAME, "MonitorsChanged", OBJ_PATH, None,
                         Gio.DBusSignalFlags.NONE, guard.schedule)
    GLib.timeout_add_seconds(PERIODIC_S, guard.periodic)
    guard.schedule()
    log("display-layout-guard: watching for display changes")
    GLib.MainLoop().run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
