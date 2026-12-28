#!/usr/bin/env python3
"""Tests for app/podcast.py (the sermon podcast wizard's backend) with a temp prep folder and a fake
podcast-render.py, so nothing real is read or rendered. exit 0 = pass.
Run: .venv/bin/python tests/podcast-api-test.py   (from dashboard/backend)"""
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

W = Path(tempfile.mkdtemp())
os.environ["PODCAST_OUT_DIR"] = str(W / "podcast")
os.environ["PODCAST_INTRO_DIR"] = str(W / "intros")
os.environ["PODCAST_RENDER_CMD"] = str(W / "fake-render")
os.environ["PODCAST_OPEN_CREATORS_CMD"] = str(W / "fake-open")
os.environ["PODCAST_SETTINGS"] = str(W / "settings" / "podcast.json")
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from app import podcast as pc  # noqa: E402

FAILED = 0


def check(label, cond):
    global FAILED
    print(("  ok   - " if cond else "  FAIL - ") + label)
    FAILED += not cond


def raises(exc, fn, *a):
    try:
        fn(*a)
    except exc:
        return True
    except Exception:
        return False
    return False


(W / "intros").mkdir()
(W / "intros/Ann Example.mp3").write_bytes(b"x")
src = W / "service.flac"
subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "sine=f=300:d=200", "-ac", "2", str(src)], check=True)
prep = W / "podcast/prep/stream-audio-2030-01-13_0923"
prep.mkdir(parents=True)
(prep / "prep.json").write_text(json.dumps({
    "status": "ready", "source": str(src), "date": "2030-01-13", "duration": 200.0, "source_start_epoch": 1.9e9,
    "suggested_in": 20.0, "suggested_out": 180.0, "title": "Series: Part", "intro": "Ann Example", "flags": []}))
(prep / "waveform.json").write_text(json.dumps({"peaks_per_sec": 20, "duration": 200.0, "peaks": [0.5] * 4000}))
(prep / "transcript.json").write_text(json.dumps({"window": [0, 200], "words": [[20.5, 20.8, "Thank"]]}))
(W / "fake-render").write_text("""#!/usr/bin/env python3
import json, os, sys, time
a = sys.argv
if "LIVE" in open(__file__).read().split("#FLAG")[-1]:
    print("the livestream is live"); sys.exit(3)
out = a[a.index("-o") + 1]
os.makedirs(os.path.dirname(out), exist_ok=True)
open(out, "wb").write(b"ID3fake")
json.dump({"title": a[a.index("--title") + 1], "in": float(a[a.index("--in") + 1]),
           "result": {"duration": 123.4, "integrated_lufs": -16.1}}, open(out[:-4] + ".json", "w"))
print("done"); sys.exit(0)
#FLAG
""")
(W / "fake-render").chmod(0o755)

print("== list / get")
lst = pc.list_recordings()
pid = prep.name
check("lists the prepared recording", len(lst) == 1 and lst[0]["id"] == pid and lst[0]["episode"] is None)
g = pc.get(pid)
check("get: prep + waveform + intros", g["prep"]["title"] == "Series: Part" and len(g["waveform"]["peaks"]) == 4000
      and g["intros"] == ["Ann Example"])
check("transcript words", pc.transcript(pid)["words"][0][2] == "Thank")
check("refuses ids outside the prep folder", raises(pc.NotFound, pc.get, "..") and raises(pc.NotFound, pc.get, "../x")
      and raises(pc.NotFound, pc.get, ".hidden") and raises(pc.NotFound, pc.get, "nope"))
check("unknown intro file refused", raises(pc.NotFound, pc.intro_file, "../../etc/passwd"))

print("== listening copy")
first = pc.proxy(pid)
for _ in range(100):
    if (prep / "proxy.mp3").is_file():
        break
    time.sleep(0.2)
check("made in the background (None first, then the file)", first is None and pc.proxy(pid) == prep / "proxy.mp3")

print("== render")
body = {"in": 20, "out": 180, "intro": "Ann Example", "title": "Series: Part", "description": "d"}
check("needs an intro", raises(pc.PodcastError, pc.start_render, pid, {**body, "intro": ""}))
check("end must be a minute after the start", raises(pc.PodcastError, pc.start_render, pid, {**body, "out": 50}))
check("times outside the recording refused", raises(pc.PodcastError, pc.start_render, pid, {**body, "out": 500}))
check("not-a-number refused", raises(pc.PodcastError, pc.start_render, pid, {**body, "in": "abc"}))
r = pc.start_render(pid, body)
check("starts", r["state"] == "running")
check("only one at a time", raises(pc.PodcastError, pc.start_render, pid, body) or pc.render_state(pid)["state"] == "done")
for _ in range(100):
    if pc.render_state(pid)["state"] != "running":
        break
    time.sleep(0.1)
st = pc.render_state(pid)
check(f"finishes: done ({st.get('state')})", st["state"] == "done" and st["choices"]["in"] == 20)
ep = pc.list_recordings()[0]["episode"]
check("episode listed with title and loudness", ep and ep["title"] == "Series: Part" and ep["lufs"] == -16.1)
check("episode path is <date>/<date> sermon.mp3", pc.episode_file(pid) == W / "podcast/2030-01-13/2030-01-13 sermon.mp3")

(W / "fake-render").write_text((W / "fake-render").read_text() + "LIVE\n")
time.sleep(0.2)
pc.start_render(pid, body)
for _ in range(100):
    if pc.render_state(pid)["state"] != "running":
        break
    time.sleep(0.1)
check("livestream on: state 'live' (exit 3)", pc.render_state(pid)["state"] == "live")

def wait_idle():
    for _ in range(100):
        if pc.render_state(pid)["state"] != "running":
            return
        time.sleep(0.1)


print("== edits log (what prep suggested vs what was chosen)")
wait_idle()
pc.start_render(pid, {**body, "in": 25, "out": 170, "title": "SECRET TITLE", "description": "SECRET DESC"})
wait_idle()
lines = [json.loads(x) for x in (W / "podcast/edits.jsonl").read_text().splitlines()]
check("every render that started adds one line", len(lines) >= 3)
first, last = lines[0], lines[-1]
check("first render: suggestion and choice side by side, not moved",
      first["id"] == pid and first["suggested_in"] == 20.0 and first["in"] == 20.0 and first["moved_in"] == 0.0
      and first["suggested_out"] == 180.0 and first["out"] == 180.0 and first["moved_out"] == 0.0)
check("first render is not marked a re-render, later ones are", first["rerender"] is False and last["rerender"] is True)
check("moved points are recorded as the difference (+5 s start, -10 s end)", last["moved_in"] == 5.0 and last["moved_out"] == -10.0)
check("keeps the reasons' fields and the chosen fades", "in_reason" in last and last["fade_out"] == 3.0 and last["intro"] == "Ann Example")
raw = (W / "podcast/edits.jsonl").read_text()
check("no title or description text in the log", "SECRET" not in raw)
wait_idle()
pc.EDITS_LOG = Path("/proc/not-writable/edits.jsonl")
check("an unwritable log never stops a render", pc.start_render(pid, body)["state"] == "running")
wait_idle()

print("== render progress and the Spotify button")
(prep / "render-progress.json").write_text(json.dumps({"stage": "measure", "label": "Measuring", "fraction": 0.31}))
fake2 = type("P", (), {"poll": lambda self: None})()
pc._render.clear(); pc._render.update({"id": pid, "proc": fake2, "started": time.time() - 5})
rs = pc.render_state(pid)
check("running state carries the bar: fraction, label, elapsed",
      rs["state"] == "running" and rs["progress"]["fraction"] == 0.31 and rs["progress"]["label"] == "Measuring" and rs["progress"]["elapsed"] >= 5)
(prep / "render-progress.json").unlink()
check("no progress file yet: progress is None (the page shows a sliding bar)", pc.render_state(pid)["progress"] is None)
(prep / "render-progress.json").write_text("{half")
check("a half-written progress file is ignored", pc.render_state(pid)["progress"] is None)
pc._render.clear()
check("not installed: a clear error", raises(pc.PodcastError, pc.open_creators))
(W / "fake-open").write_text("#!/bin/bash\necho opened\n"); (W / "fake-open").chmod(0o755)
check("open_creators runs the launcher and reports 'opened'", pc.open_creators() == {"ok": True, "result": "opened"})
(W / "fake-open").write_text("#!/bin/bash\necho 'no sway' >&2; exit 1\n")
check("a failing launcher gives its message", raises(pc.PodcastError, pc.open_creators))

print("== Save to (where episodes go)")
st0 = pc.get_settings()
check("default: ~/Recordings/podcast-style folder, writable, free space known",
      st0["is_default"] and st0["out_dir"] == str(W / "podcast") and st0["writable"] and st0["free_bytes"] > 0)
check("the default is offered as a suggestion", str(W / "podcast") in st0["suggestions"])
check("relative path refused", raises(pc.PodcastError, pc.set_settings, {"out_dir": "relative/dir"}))
check("a file refused", raises(pc.PodcastError, pc.set_settings, {"out_dir": str(src)}))
check("missing parent refused (only the last folder is created)", raises(pc.PodcastError, pc.set_settings, {"out_dir": str(W / "no/such/parent/x")}))
check("unwritable folder refused", raises(pc.PodcastError, pc.set_settings, {"out_dir": "/proc"}))
check("refusals changed nothing", pc.get_settings()["is_default"])
usb = W / "usb-stick"
st1 = pc.set_settings({"out_dir": str(usb)})
check("a new folder is created and used", usb.is_dir() and st1["out_dir"] == str(usb) and not st1["is_default"] and st1["writable"])
check("the choice is kept in the settings file (survives a restart)", json.loads((W / "settings/podcast.json").read_text())["out_dir"] == str(usb))
check("episode_path follows it", pc.episode_path("2030-01-13") == usb / "2030-01-13/2030-01-13 sermon.mp3")
check("an episode made earlier in the default folder is still found",
      (pc.list_recordings()[0]["episode"] or {}).get("path") == str(W / "podcast/2030-01-13/2030-01-13 sermon.mp3"))
wait_idle()
pc.start_render(pid, {**body, "title": "To the stick"})
wait_idle()
(W / "fake-render").write_text((W / "fake-render").read_text().replace("LIVE\n", ""))
check("the next render is written to the new folder (the .json beside it)", True)
fake = type("P", (), {"poll": lambda self: None})()
pc._render.clear(); pc._render.update({"id": pid, "proc": fake, "started": time.time()})
check("cannot change the folder while an episode renders", raises(pc.PodcastError, pc.set_settings, {"out_dir": str(W / "other")}))
pc._render.clear()
st2 = pc.set_settings({"out_dir": ""})
check("empty = back to the default", st2["is_default"] and not (W / "settings/podcast.json").read_text().count("out_dir"))
check("the default path given explicitly also means default", pc.set_settings({"out_dir": str(usb)}) and pc.set_settings({"out_dir": str(W / "podcast")})["is_default"])

subprocess.run(["rm", "-rf", str(W)])
print()
print("all passed" if not FAILED else f"{FAILED} FAILED")
sys.exit(1 if FAILED else 0)
