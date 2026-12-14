"""Sermon podcast wizard: the backend of widget-podcast.html.

Reads what podcast-prep.py left in ~/Recordings/podcast/prep/<id>/ (prep.json, waveform.json,
transcript.json, proxy.mp3) and starts podcast-render.py for the operator's choices. The episode is
written to ~/Recordings/podcast/<date>/<date> sermon.mp3 (+ .json decisions, + .txt title/description
to paste into Spotify for Creators). Nothing here touches the capture/livestream services; the render
script itself refuses while the livestream is live.

One render at a time (CPU); the state is in memory and in <prep>/render.json, so a dashboard restart
mid-render just shows the last known state, and the render process carries on by itself.
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import threading
import time
from pathlib import Path
from typing import Optional

HOME = Path.home()
PODCAST = Path(os.environ.get("PODCAST_OUT_DIR", HOME / "Recordings/podcast"))
PREP_ROOT = PODCAST / "prep"
INTRO_DIR = Path(os.environ.get("PODCAST_INTRO_DIR", HOME / "Recordings/podcast/intros"))
RENDER_CMD = os.environ.get("PODCAST_RENDER_CMD", str(HOME / "bin/podcast-render.py"))
_ID_RE = re.compile(r"^[A-Za-z0-9_.-]{1,120}$")
_INTRO_EXT = (".mp3", ".wav", ".flac", ".m4a")


class PodcastError(RuntimeError):
    pass


class NotFound(PodcastError):
    pass


def _read(path: Path):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return None


def _dir(prep_id: str) -> Path:
    if not _ID_RE.match(prep_id or "") or prep_id.startswith("."):
        raise NotFound("no such recording")
    d = PREP_ROOT / prep_id
    if not (d / "prep.json").is_file():
        raise NotFound("no such recording")
    return d


def episode_path(date: str) -> Path:
    return PODCAST / date / f"{date} sermon.mp3"


def _episode(date: Optional[str]):
    if not date:
        return None
    mp3 = episode_path(date)
    if not mp3.is_file():
        return None
    side = _read(mp3.with_suffix(".json")) or {}
    return {"path": str(mp3), "bytes": mp3.stat().st_size, "mtime": mp3.stat().st_mtime,
            "title": side.get("title"), "in": side.get("in"), "out": side.get("out"),
            "duration": (side.get("result") or {}).get("duration"),
            "lufs": (side.get("result") or {}).get("integrated_lufs"),
            "source": side.get("source")}


def list_recordings():
    items = []
    if PREP_ROOT.is_dir():
        for pj in PREP_ROOT.glob("*/prep.json"):
            d = _read(pj)
            if not d:
                continue
            items.append({
                "id": pj.parent.name, "date": d.get("date"), "status": d.get("status"),
                "title": d.get("title"), "duration": d.get("duration"),
                "source_kind": ("atem" if pj.parent.name.startswith("atem-") else
                                "import" if pj.parent.name.startswith("import-") else "board"),
                "flags": d.get("flags") or [], "episode": _episode(d.get("date")),
            })
    items.sort(key=lambda x: (x["date"] or "", x["id"]), reverse=True)
    return items


def intros():
    if not INTRO_DIR.is_dir():
        return []
    return sorted(p.stem for p in INTRO_DIR.iterdir() if p.suffix.lower() in _INTRO_EXT and p.is_file())


def intro_file(name: str) -> Path:
    for p in INTRO_DIR.iterdir() if INTRO_DIR.is_dir() else []:
        if p.stem == name and p.suffix.lower() in _INTRO_EXT:
            return p
    raise NotFound("no such intro")


def get(prep_id: str):
    d = _dir(prep_id)
    data = _read(d / "prep.json") or {}
    wf = _read(d / "waveform.json") or {}
    return {"id": prep_id, "prep": data, "waveform": wf, "intros": intros(),
            "episode": _episode(data.get("date")), "render": render_state(prep_id),
            "proxy_ready": (d / "proxy.mp3").is_file()}


def transcript(prep_id: str):
    d = _dir(prep_id)
    tr = _read(d / "transcript.json")
    if not tr:
        return {"window": None, "words": []}
    return {"window": tr.get("window"), "words": tr.get("words", [])}


# ---- listening copy ---------------------------------------------------------------------------------

_proxy_lock = threading.Lock()
_proxy_jobs: dict[str, threading.Thread] = {}


def _make_proxy(src: str, dest: Path):
    tmp = dest.with_name(".proxy.part.mp3")
    r = subprocess.run(["nice", "-n", "15", "ffmpeg", "-v", "error", "-y", "-i", src, "-map", "0:a:0", "-ac", "1",
                        "-ar", "22050", "-c:a", "libmp3lame", "-b:a", "48k", str(tmp)],
                       capture_output=True, text=True)
    if r.returncode == 0:
        os.replace(tmp, dest)
    else:
        tmp.unlink(missing_ok=True)


def proxy(prep_id: str) -> Optional[Path]:
    """The listening copy, or None while it is being made (started here if missing: ~20 s)."""
    d = _dir(prep_id)
    dest = d / "proxy.mp3"
    if dest.is_file():
        return dest
    src = (_read(d / "prep.json") or {}).get("source")
    if not src or not Path(src).is_file():
        raise NotFound("the source recording is gone")
    with _proxy_lock:
        job = _proxy_jobs.get(prep_id)
        if not job or not job.is_alive():
            job = threading.Thread(target=_make_proxy, args=(src, dest), daemon=True)
            _proxy_jobs[prep_id] = job
            job.start()
    return None


# ---- render -----------------------------------------------------------------------------------------

_render_lock = threading.Lock()
_render: dict = {}   # {"id", "proc", "started"}


def _state_file(prep_id: str) -> Path:
    return PREP_ROOT / prep_id / "render.json"


def render_state(prep_id: str):
    with _render_lock:
        if _render.get("id") == prep_id and _render["proc"].poll() is None:
            log = _tail(PREP_ROOT / prep_id / "render.log")
            return {"state": "running", "started": _render["started"], "log": log}
    st = _read(_state_file(prep_id))
    if st and st.get("state") == "running":
        # Started by an earlier dashboard process: still going?
        pid = st.get("pid")
        alive = bool(pid) and Path(f"/proc/{pid}").exists()
        if not alive:
            st["state"] = "unknown"
    if st:
        st["log"] = _tail(PREP_ROOT / prep_id / "render.log")
    return st or {"state": "none"}


def _tail(path: Path, n: int = 12):
    try:
        return path.read_text(errors="replace").splitlines()[-n:]
    except OSError:
        return []


def _num(v, name, lo=0.0, hi=6 * 3600.0):
    try:
        f = float(v)
    except (TypeError, ValueError):
        raise PodcastError(f"{name}: not a number")
    if not lo <= f <= hi:
        raise PodcastError(f"{name}: out of range")
    return f


def start_render(prep_id: str, body: dict):
    d = _dir(prep_id)
    data = _read(d / "prep.json") or {}
    src = data.get("source")
    if not src or not Path(src).is_file():
        raise PodcastError("the source recording is gone")
    duration = float(data.get("duration") or 0)
    t_in = _num(body.get("in"), "start", 0, duration)
    t_out = _num(body.get("out"), "end", 0, duration)
    if t_out - t_in < 60:
        raise PodcastError("the end must be at least a minute after the start")
    intro = body.get("intro") or ""
    if intro not in intros():
        raise PodcastError("pick an intro")
    fade_in = _num(body.get("fade_in", 1.5), "fade-in", 0, 10)
    fade_out = _num(body.get("fade_out", 3), "fade-out", 0, 20)
    title = str(body.get("title") or "").strip()[:200]
    desc = str(body.get("description") or "").strip()[:4000]
    cmd = [RENDER_CMD, src, "--in", f"{t_in:.2f}", "--out", f"{t_out:.2f}", "--intro", str(intro_file(intro)),
           "--fade-in", f"{fade_in:g}", "--fade-out", f"{fade_out:g}", "--title", title, "--description", desc]
    if data.get("source_start_epoch"):
        cmd += ["--start-epoch", str(data["source_start_epoch"])]
    if data.get("date"):
        cmd += ["-o", str(episode_path(data["date"]))]
    with _render_lock:
        if _render and _render["proc"].poll() is None:
            raise PodcastError("another episode is rendering; wait for it to finish")
        log = open(d / "render.log", "w")
        proc = subprocess.Popen(["nice", "-n", "10", *cmd], stdout=log, stderr=subprocess.STDOUT,
                                stdin=subprocess.DEVNULL, start_new_session=True)
        log.close()
        started = time.time()
        _render.clear()
        _render.update({"id": prep_id, "proc": proc, "started": started})
        st = {"state": "running", "pid": proc.pid, "started": started, "choices": {
            "in": t_in, "out": t_out, "intro": intro, "fade_in": fade_in, "fade_out": fade_out,
            "title": title, "description": desc}}
        _state_file(prep_id).write_text(json.dumps(st, indent=2) + "\n")
    threading.Thread(target=_watch, args=(prep_id, proc, st), daemon=True).start()
    return {"state": "running", "started": started}


def _watch(prep_id, proc, st):
    rc = proc.wait()
    st = dict(st)
    st.update({"state": "done" if rc == 0 else ("live" if rc == 3 else "failed"), "exit": rc,
               "finished": time.time()})
    _state_file(prep_id).write_text(json.dumps(st, indent=2) + "\n")


def episode_file(prep_id: str) -> Path:
    data = _read(_dir(prep_id) / "prep.json") or {}
    ep = _episode(data.get("date"))
    if not ep:
        raise NotFound("no episode rendered yet")
    return Path(ep["path"])
