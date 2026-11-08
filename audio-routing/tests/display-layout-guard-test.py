#!/usr/bin/env python3
"""Offline tests for scripts/display-layout-guard.py's decision logic (no D-Bus, no Mutter).
exit 0 = pass. Run: python3 -I audio-routing/tests/display-layout-guard-test.py"""
import importlib.util
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    "guard", Path(__file__).resolve().parent.parent / "scripts" / "display-layout-guard.py")
g = importlib.util.module_from_spec(spec)
spec.loader.exec_module(g)

FAILED = 0


def check(label, cond):
    global FAILED
    print(("  ok   - " if cond else "  FAIL - ") + label)
    FAILED += not cond


def mode(w, h, rate, current=False, preferred=False):
    return (f"{w}x{h}@{rate:.3f}", w, h, rate, 1.0, [1.0], {"is-current": current, "is-preferred": preferred})


SPEC = {c: (c, "V", "P", "S") for c in ("DP-1", "DP-2", "DP-3", "DP-4")}


def mon(conn, *modes):
    return (SPEC[conn], list(modes), {})


def booth(current=(3440, 1440)):
    return mon("DP-1", mode(3440, 1440, 59.973, current == (3440, 1440), True),
               mode(1920, 1080, 60.0, current == (1920, 1080)))


def tv(conn, current=True):
    return mon(conn, mode(1920, 1080, 60.0, current, True), mode(1280, 720, 60.0))


def lm(x, conns, primary=False, scale=1.0):
    return (x, 0, scale, 0, primary, [SPEC[c] for c in conns], {})


def state(monitors, logical):
    return (7, monitors, logical, {"layout-mode": 1})


good = state([booth(), tv("DP-3"), tv("DP-4")],
             [lm(0, ["DP-1"], True), lm(3440, ["DP-3"]), lm(5360, ["DP-4"])])
check("correct layout -> no problem", g.booth_problem(good) is None)

# The real failure: ATEM off -> 3-screen 1080p mirror with DP-4 primary.
mirror = state([booth((1920, 1080)), tv("DP-3"), tv("DP-4")],
               [lm(0, ["DP-4", "DP-1", "DP-3"], True)])
check("1080p mirror is caught", g.booth_problem(mirror) is not None)
mirror_native = state([booth(), tv("DP-3"), tv("DP-4")],
                      [lm(0, ["DP-1", "DP-3"], True), lm(3440, ["DP-4"])])
check("mirror at native res is caught", "mirrored" in (g.booth_problem(mirror_native) or ""))
check("DP-1 moved off 0,0 is caught",
      g.booth_problem(state([booth(), tv("DP-4")], [lm(1920, ["DP-1"], True), lm(0, ["DP-4"])])) is not None)
check("DP-1 not primary is caught",
      g.booth_problem(state([booth(), tv("DP-4")], [lm(0, ["DP-1"]), lm(3440, ["DP-4"], True)])) is not None)
check("DP-1 scaled is caught",
      g.booth_problem(state([booth()], [lm(0, ["DP-1"], True, scale=2.0)])) is not None)
check("DP-1 disconnected -> nothing to do",
      g.booth_problem(state([tv("DP-4")], [lm(0, ["DP-4"], True)])) is None)

layout = g.build_layout(mirror)
check("layout: DP-1 first, 0,0, primary, native mode",
      layout[0][:5] == (0, 0, 1.0, 0, True) and layout[0][5][0][:2] == ("DP-1", "3440x1440@59.973"))
check("layout: others packed right in connector order, 1080p, own logical monitors",
      [(l[0], l[5][0][0], l[5][0][1], l[4]) for l in layout[1:]]
      == [(3440, "DP-3", "1920x1080@60.000", False), (5360, "DP-4", "1920x1080@60.000", False)])
odd = state([booth(), mon("DP-2", mode(1024, 768, 60.0, True, True))], [lm(0, ["DP-1", "DP-2"], True)])
lay = g.build_layout(odd)
check("output without 1080p uses its preferred mode, packed by its width",
      lay[1][5][0][1] == "1024x768@60.000" and lay[1][0] == 3440)
wrong_booth = state([mon("DP-1", mode(1920, 1080, 60.0, True, True))], [lm(0, ["DP-1"], True)])
check("no 3440x1440 mode on DP-1 -> refuses to guess", g.build_layout(wrong_booth) is None)

# --- window rules
DP4 = (7280, 0, 1920, 1080)
wp = g.window_problem
check("program on DP-4 -> ok", wp(DP4, ("w", 7280, 0, 1920, 1080, True), "restart") is None)
check("program fullscreen on DP-1 (the 2026-10-08 case) -> restart",
      wp(DP4, ("w", 0, 0, 3440, 1440, True), "restart") == "restart")
check("program minimised while DP-4 present -> restart", wp(DP4, ("w", 7280, 0, 1920, 1080, False), "restart") == "restart")
check("program shown with DP-4 gone -> minimise", wp(None, ("w", 0, 0, 3440, 1440, True), "restart") == "minimise")
check("program already minimised with DP-4 gone -> nothing", wp(None, ("w", 0, 0, 3440, 1440, False), "restart") is None)
check("window not found -> nothing (never restart blind)", wp(DP4, None, "restart") is None)
DP2 = (3440, 0, 1920, 1080)
check("FreeShow Primary in place -> ok", wp(DP2, ("w", 3440, 0, 1920, 1080, True), "place") is None)
check("FreeShow Primary hidden after DP-2 returned -> place", wp(DP2, ("w", 760, 180, 1920, 1080, False), "place") == "place")
check("FreeShow Primary pushed under the top bar -> place", wp(DP2, ("w", 3440, 32, 1920, 1080, True), "place") == "place")
check("FreeShow output with its screen gone -> nothing (FreeShow hides it)",
      wp(None, ("w", 760, 180, 1920, 1080, True), "place") is None)

DP1 = (0, 0, 3440, 1440)
check("FreeShow main on DP-1 -> ok", wp(DP1, ("w", 120, 100, 1200, 900, True), "home") is None)
check("FreeShow main fullscreen on DP-2 (2026-10-08) -> home", wp(DP1, ("w", 3440, 0, 1920, 1080, True), "home") == "home")
check("FreeShow main minimised -> nothing", wp(DP1, ("w", 3440, 0, 1920, 1080, False), "home") is None)
# "home" must wait until FreeShow's output windows have their real titles (startup race, 2026-10-11)
_real_active, _real_find = g.freeshow_active_outputs, g.find_window
g.freeshow_active_outputs = lambda: {"Primary", "Stage"}
g.find_window = lambda match: None
check("FreeShow main rule OFF while output windows are still untitled (startup)", not g.rule_applies("FreeShow main", "home"))
g.find_window = lambda match: ("w", 0, 0, 1920, 1080, True)
check("FreeShow main rule ON once Primary and Stage exist", g.rule_applies("FreeShow main", "home"))
g.freeshow_active_outputs = lambda: None
check("FreeShow main rule OFF when settings are unreadable", not g.rule_applies("FreeShow main", "home"))
g.freeshow_active_outputs, g.find_window = _real_active, _real_find

import json, tempfile
with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as fh:
    json.dump({"outputs": {"a": {"name": "Primary", "enabled": True, "active": True},
                           "b": {"name": "Stage", "enabled": True, "active": False}}}, fh)
g.FREESHOW_SETTINGS = Path(fh.name)
check("FreeShow output active in settings -> rule on", g.rule_applies("FreeShow Primary", "place"))
check("FreeShow output turned off by the operator -> rule off", not g.rule_applies("FreeShow Stage", "place"))
g.FREESHOW_SETTINGS = Path(fh.name + ".missing")
check("unreadable FreeShow settings -> rule off", not g.rule_applies("FreeShow Primary", "place"))

print(f"\n=== {FAILED} failed ===" if FAILED else "\n=== all passed ===")
sys.exit(1 if FAILED else 0)
