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

subprocess.run(["rm", "-rf", str(W)])
print()
print("all passed" if not FAILED else f"{FAILED} FAILED")
sys.exit(1 if FAILED else 0)
