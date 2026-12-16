#!/usr/bin/python3 -I
"""kiosk-panels.py: lays out the kiosk's screens as seamless, borderless panels and keeps them running.

Sway starts it (exec in the kiosk's Sway config). It reads /etc/mediaroom/panels.json, starts one window per
panel (a Vivaldi --app window for a `url`, or any program for a `cmd`), and places each one by its process ID as
a borderless floating window at the panel's exact rectangle on its screen. Like the booth's widget panels, but
placed by rectangle instead of by tiling, because Sway's tiling resize did not converge on exact sizes at the
booth (sway-booth-layout.sh needed nested pairs and a size check to get there).

It also:
  - restarts a panel whose program exits (waiting longer each time it crashes quickly, up to a minute);
  - re-places every panel when a screen is plugged in, unplugged or changes resolution (the TV);
  - checks every panel's size and position every 2 s and puts back any that drifted: at a cold start Vivaldi
    commits the size it had while tiled after it was floated, and Sway keeps the size the window commits
    (three panels came up 640/960 px wide instead of 1248/672, 2026-12-15);
  - re-reads panels.json when it changes, so a screen can be designed by editing the file and saving:
    a moved or resized panel moves, a panel with a new url or cmd restarts, a removed one stops;
  - stops all its panels and exits when Sway goes away (kiosk-session.sh then starts a fresh Sway).

  kiosk-panels.py              run (Sway does this)
  kiosk-panels.py --check      check panels.json and print where each panel would go on the screens now
                               connected (or on 1920x1080 screens if Sway isn't reachable); exit 1 on an error

panels.json (the screens are `kiosk` and `tv`; which output is which comes from /etc/mediaroom/kiosk.conf):
  {
    "screens": {
      "kiosk": {"panels": [
        {"name": "main", "url": "http://127.0.0.1:8000/", "x": 0, "y": 0, "w": 70, "h": 100, "focus": true},
        {"name": "side", "url": "file:///usr/local/share/mediaroom/placeholder/tv.html",
         "x": 70, "y": 0, "w": 30, "h": 100}
      ]},
      "tv": {"same_as": "kiosk"}
    }
  }
  x, y, w, h: a number is a percentage of the screen, a string like "640px" is pixels. Missing: the whole screen.
  url: shown in its own Vivaldi app window with its own profile. cmd: any program (run through sh, with exec).
  focus: the panel that gets the keyboard (default: the first panel on the kiosk screen).
  same_as: this screen shows the same panels as the named screen, each in its own window here. They are
    separate copies of the page: what someone types on the kiosk shows on the TV only if the page itself
    keeps the two in step (the app does that through its server). True mirroring (wl-mirror) hung on this PC's
    graphics, 2026-12-15.
Logs: ~/.local/state/mediaroom/panels.log, plus one log per panel next to it.
"""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time

CONF = os.environ.get("MEDIAROOM_CONF", "/etc/mediaroom/kiosk.conf")
PANELS = os.environ.get("MEDIAROOM_PANELS", "/etc/mediaroom/panels.json")
HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".local/state/mediaroom")
PROFILES = os.path.join(HOME, ".local/share/mediaroom")
SCREENS = ("kiosk", "tv")
VIVALDI = "/usr/bin/vivaldi-stable"
VIVALDI_FLAGS = ["--password-store=basic", "--ozone-platform=wayland", "--no-first-run",
                 "--no-default-browser-check", "--noerrdialogs", "--disable-session-crashed-bubble",
                 "--disable-features=TranslateUI"]
LOG = None


def log(msg):
    line = time.strftime("%Y-%m-%d %H:%M:%S ") + msg
    print(line, file=LOG or sys.stderr, flush=True)


def read_conf():
    conf = {"KIOSK_OUTPUT": "HDMI-A-1", "TV_OUTPUT": "HDMI-A-2"}
    try:
        with open(CONF) as f:
            for line in f:
                m = re.match(r"\s*([A-Z_]+)=(.*)", line)
                if m:
                    conf[m.group(1)] = m.group(2).strip().strip("'\"")
    except OSError:
        pass
    return conf


# ---------- panels.json ----------

def parse_len(v, total, what):
    if v is None:
        return None
    if isinstance(v, (int, float)) and not isinstance(v, bool):
        if not 0 <= v <= 100:
            raise ValueError(f"{what}: {v} is not a percentage from 0 to 100")
        return round(total * v / 100)
    if isinstance(v, str) and re.fullmatch(r"\d+px", v.strip()):
        return int(v.strip()[:-2])
    raise ValueError(f"{what}: {v!r} is neither a percentage (number) nor pixels (\"640px\")")


def load_layout(path=PANELS):
    """Return {screen: [panel dict, ...]} with same_as resolved. Raises ValueError on a bad file."""
    try:
        with open(path) as f:
            doc = json.load(f)
    except json.JSONDecodeError as e:
        raise ValueError(f"{path}: not valid JSON: {e}")
    screens = doc.get("screens") if isinstance(doc, dict) else None
    if not isinstance(screens, dict):
        raise ValueError(f'{path}: needs a "screens" object')
    for s in screens:
        if s not in SCREENS:
            raise ValueError(f'unknown screen "{s}" (the screens are: {", ".join(SCREENS)})')
    out = {}
    for s, spec in screens.items():
        if not isinstance(spec, dict):
            raise ValueError(f"screen {s}: must be an object")
        if "same_as" in spec:
            src = spec["same_as"]
            if src not in screens or src == s or "same_as" in screens[src]:
                raise ValueError(f"screen {s}: same_as must name another screen that has its own panels")
            continue
        panels = spec.get("panels", [])
        if not isinstance(panels, list):
            raise ValueError(f"screen {s}: panels must be a list")
        names = set()
        for i, p in enumerate(panels):
            where = f"screen {s}, panel {i + 1}"
            if not isinstance(p, dict):
                raise ValueError(f"{where}: must be an object")
            name = p.get("name")
            if not isinstance(name, str) or not re.fullmatch(r"[A-Za-z0-9_-]+", name):
                raise ValueError(f"{where}: needs a name of letters, digits, - or _")
            if name in names:
                raise ValueError(f"{where}: the name {name} is used twice")
            names.add(name)
            if ("url" in p) == ("cmd" in p):
                raise ValueError(f"screen {s}, panel {name}: give either url or cmd")
            for k in ("x", "y", "w", "h"):
                parse_len(p.get(k), 1000, f"screen {s}, panel {name}, {k}")
        out[s] = [dict(p) for p in panels]
    for s, spec in screens.items():
        if "same_as" in spec:
            out[s] = [dict(p) for p in out[spec["same_as"]]]
    return out


def panel_rect(p, out_rect):
    """Absolute (x, y, w, h) of a panel on an output whose rect is a dict with x, y, width, height."""
    W, H = out_rect["width"], out_rect["height"]
    x = parse_len(p.get("x"), W, "x") or 0
    y = parse_len(p.get("y"), H, "y") or 0
    w = parse_len(p.get("w"), W, "w")
    h = parse_len(p.get("h"), H, "h")
    w = W - x if w is None else w
    h = H - y if h is None else h
    return out_rect["x"] + x, out_rect["y"] + y, max(1, w), max(1, h)


# ---------- Sway ----------

class SwayGone(Exception):
    pass


def swaymsg(*args):
    try:
        r = subprocess.run(["swaymsg", *args], capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.TimeoutExpired) as e:
        raise SwayGone(str(e))
    if r.returncode != 0 and ("Unable to" in r.stderr or "connect" in r.stderr.lower()):
        raise SwayGone(r.stderr.strip())
    return r


def sway_json(kind):
    r = swaymsg("-t", kind, "-r")
    try:
        return json.loads(r.stdout)
    except json.JSONDecodeError:
        raise SwayGone(f"bad reply to {kind}: {r.stderr.strip()}")


def sway_cmd(cmd):
    r = swaymsg(cmd)
    try:
        bad = [x.get("error", "?") for x in json.loads(r.stdout) if not x.get("success")]
    except json.JSONDecodeError:
        bad = [r.stderr.strip() or "no reply"]
    return bad


def active_outputs():
    return {o["name"]: o["rect"] for o in sway_json("get_outputs") if o.get("active")}


def pids_with_windows():
    """{pid: (con_id, rect)} for every window (the first window of each process)."""
    found = {}

    def walk(n):
        if n.get("pid") and n.get("type") in ("con", "floating_con"):
            found.setdefault(n["pid"], (n["id"], n["rect"]))
        for c in n.get("nodes", []) + n.get("floating_nodes", []):
            walk(c)
    walk(sway_json("get_tree"))
    return found


# ---------- panels ----------

class Panel:
    def __init__(self, screen, spec):
        self.screen, self.spec, self.name = screen, spec, spec["name"]
        self.proc = None
        self.started = 0.0
        self.placed_at = None      # (output name, rect) it was last placed for
        self.want = None           # (x, y, w, h) it should have, while its screen is connected
        self.fixes = 0             # times it drifted and was put back since it was placed
        self.fails = 0
        self.next_start = 0.0

    @property
    def key(self):
        return f"{self.screen}-{self.name}"

    def program(self):
        return {k: self.spec.get(k) for k in ("url", "cmd")}

    def start(self):
        os.makedirs(STATE, exist_ok=True)
        logf = open(os.path.join(STATE, f"panel-{self.key}.log"), "ab")
        if "url" in self.spec:
            profile = os.path.join(PROFILES, f"browser-{self.key}")
            os.makedirs(profile, exist_ok=True)
            clean_exit_flags(profile)
            argv = [VIVALDI, f"--app={self.spec['url']}", f"--user-data-dir={profile}", *VIVALDI_FLAGS]
        else:
            argv = ["/bin/sh", "-c", "exec " + self.spec["cmd"]]
        self.proc = subprocess.Popen(argv, stdin=subprocess.DEVNULL, stdout=logf, stderr=logf,
                                     start_new_session=True)
        logf.close()
        self.started = time.monotonic()
        self.placed_at, self.want = None, None
        log(f"started {self.key} (pid {self.proc.pid}): {self.spec.get('url') or self.spec.get('cmd')}")

    def stop(self):
        if self.proc and self.proc.poll() is None:
            try:
                os.killpg(self.proc.pid, signal.SIGTERM)
                self.proc.wait(5)
            except (ProcessLookupError, subprocess.TimeoutExpired):
                try:
                    os.killpg(self.proc.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
        self.proc = None

    def reap(self):
        """True if the panel's program had exited (and plan its restart)."""
        if not self.proc or self.proc.poll() is None:
            return False
        ran = time.monotonic() - self.started
        self.fails = self.fails + 1 if ran < 30 else 0
        delay = min(60, 2 ** self.fails) if self.fails else 2
        log(f"{self.key} exited (code {self.proc.returncode}) after {ran:.0f} s; restarting in {delay} s")
        self.proc = None
        self.next_start = time.monotonic() + delay
        return True


def clean_exit_flags(profile):
    """Mark the last run as a clean exit, so Vivaldi doesn't offer to restore a crashed session."""
    pref = os.path.join(profile, "Default", "Preferences")
    try:
        with open(pref) as f:
            d = json.load(f)
        prof = d.setdefault("profile", {})
        if prof.get("exit_type") != "Normal" or prof.get("exited_cleanly") is not True:
            prof["exit_type"], prof["exited_cleanly"] = "Normal", True
            with open(pref + ".tmp", "w") as f:
                json.dump(d, f)
            os.replace(pref + ".tmp", pref)
    except (OSError, ValueError):
        pass


class Supervisor:
    def __init__(self):
        self.conf = read_conf()
        self.outputs = {"kiosk": self.conf["KIOSK_OUTPUT"], "tv": self.conf["TV_OUTPUT"]}
        self.panels = {}          # key -> Panel
        self.layout_mtime = None
        self.focus_key = None

    def reload_layout(self):
        try:
            mtime = os.stat(PANELS).st_mtime
        except OSError:
            mtime = None
        if mtime == self.layout_mtime:
            return
        self.layout_mtime = mtime
        try:
            layout = load_layout() if mtime is not None else {}
        except (ValueError, OSError) as e:
            log(f"panels.json NOT applied, keeping the current panels: {e}")
            return
        if mtime is None:
            log(f"{PANELS} missing: showing the kiosk placeholder")
            layout = {"kiosk": [{"name": "main", "url": "file:///usr/local/share/mediaroom/placeholder/kiosk.html"}]}
        want = {}
        for screen, plist in layout.items():
            for spec in plist:
                want[f"{screen}-{spec['name']}"] = (screen, spec)
        for key in list(self.panels):
            if key not in want:
                log(f"removing {key}")
                self.panels.pop(key).stop()
        for key, (screen, spec) in want.items():
            old = self.panels.get(key)
            if old and old.program() == Panel(screen, spec).program():
                if old.spec != spec:
                    old.spec, old.placed_at, old.want = spec, None, None   # moved or resized: just re-place
                continue
            if old:
                log(f"{key}: new url/cmd, restarting it")
                old.stop()
            self.panels[key] = Panel(screen, spec)
        kiosk = [k for k, (s, sp) in want.items() if s == "kiosk"]
        focused = [k for k, (s, sp) in want.items() if sp.get("focus")]
        self.focus_key = (focused or kiosk or [None])[0]
        log(f"layout loaded: {', '.join(want) or 'no panels'}")

    def place(self, p, con_id, outs, quiet=False):
        out = self.outputs[p.screen]
        rect = outs.get(out)
        ws = p.screen
        cmd = f"[con_id={con_id}] move container to workspace {ws}, floating enable, border none"
        if rect:
            x, y, w, h = panel_rect(p.spec, rect)
            cmd += f", resize set width {w} px height {h} px, move absolute position {x} {y}"
        bad = sway_cmd(cmd)
        if bad:
            log(f"placing {p.key}: sway said {bad}")
        p.placed_at = (out, json.dumps(rect, sort_keys=True))
        p.want = (x, y, w, h) if rect else None
        if quiet:
            pass
        elif rect:
            log(f"placed {p.key} on {out} at {x},{y} {w}x{h}")
        else:
            log(f"placed {p.key} on hidden workspace {ws} ({out} not connected)")

    def refocus(self):
        sway_cmd("workspace kiosk")
        f = self.panels.get(self.focus_key or "")
        if f and f.proc:
            sway_cmd(f"[pid={f.proc.pid}] focus")

    def run(self):
        log(f"start: kiosk screen {self.outputs['kiosk']}, TV {self.outputs['tv']}, layout {PANELS}")
        last_outputs = None
        sway_errors = 0
        next_check = 0.0
        while True:
            try:
                self.reload_layout()
                now = time.monotonic()
                for p in self.panels.values():
                    p.reap()
                    if p.proc is None and now >= p.next_start:
                        p.start()
                outs = active_outputs()
                sig = json.dumps(outs, sort_keys=True)
                if sig != last_outputs:
                    if last_outputs is not None:
                        log(f"screens changed: {', '.join(f'{n} {r['width']}x{r['height']}' for n, r in outs.items())}")
                    last_outputs = sig
                todo = [p for p in self.panels.values() if p.proc and
                        p.placed_at != (self.outputs[p.screen], json.dumps(outs.get(self.outputs[p.screen]), sort_keys=True))]
                wins = None
                moved = False
                if todo:
                    wins = pids_with_windows()
                    for p in todo:
                        if p.proc.pid in wins:
                            self.place(p, wins[p.proc.pid][0], outs)
                            moved = True
                if now >= next_check:      # the size check
                    next_check = now + 2
                    wins = wins or pids_with_windows()
                    for p in self.panels.values():
                        if not (p.proc and p.want and p not in todo and p.proc.pid in wins):
                            continue
                        con, r = wins[p.proc.pid]
                        have = (r["x"], r["y"], r["width"], r["height"])
                        if any(abs(a - b) > 2 for a, b in zip(have, p.want)):
                            p.fixes += 1
                            if p.fixes <= 5 or p.fixes % 100 == 0:
                                log(f"{p.key} drifted to {have[0]},{have[1]} {have[2]}x{have[3]}; putting it back"
                                    f" (time {p.fixes})")
                            self.place(p, con, outs, quiet=p.fixes > 5)
                            moved = True
                if moved:
                    self.refocus()
                sway_errors = 0
            except SwayGone as e:
                sway_errors += 1
                if sway_errors >= 3:
                    log(f"Sway is gone ({e}); stopping the panels")
                    return
            time.sleep(0.5)

    def stop_all(self):
        for p in self.panels.values():
            p.stop()


def check():
    try:
        layout = load_layout()
    except (ValueError, OSError) as e:
        print(f"ERROR: {e}")
        return 1
    conf = read_conf()
    names = {"kiosk": conf["KIOSK_OUTPUT"], "tv": conf["TV_OUTPUT"]}
    try:
        outs = active_outputs() if os.environ.get("SWAYSOCK") else None
    except SwayGone:
        outs = None
    print(f"{PANELS} is valid.")
    if outs is None:
        print("(Sway not reachable: screens shown as 1920x1080. On the media PC run it as the kiosk:"
              " sudo -u kiosk SWAYSOCK=$(ls /run/user/$(id -u kiosk)/sway-ipc.*.sock) ...)")
        outs = {}
    for s in SCREENS:
        if s not in layout:
            print(f"\n{s} ({names[s]}): no panels")
            continue
        rect = outs.get(names[s])
        note = "" if rect or not outs else "  (not connected; shown as 1920x1080)"
        rect = rect or {"x": 0, "y": 0, "width": 1920, "height": 1080}
        print(f"\n{s} ({names[s]}, {rect['width']}x{rect['height']}){note}")
        for p in layout[s]:
            x, y, w, h = panel_rect(p, rect)
            what = p.get("url") or p.get("cmd")
            print(f"  {p['name']:<12} {x - rect['x']:>5},{y - rect['y']:<5} {w:>5}x{h:<5} {what}")
    return 0


def main():
    global LOG
    if sys.argv[1:] == ["--check"]:
        sys.exit(check())
    if sys.argv[1:]:
        print(__doc__)
        sys.exit(2)
    os.makedirs(STATE, exist_ok=True)
    LOG = open(os.path.join(STATE, "panels.log"), "a")
    if not shutil.which("swaymsg"):
        log("swaymsg not found")
        sys.exit(1)
    sup = Supervisor()
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        sup.run()
    finally:
        sup.stop_all()


if __name__ == "__main__":
    main()
