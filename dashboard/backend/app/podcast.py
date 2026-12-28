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

import glob
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading
import time
from pathlib import Path
from typing import Optional

HOME = Path.home()
PODCAST = Path(os.environ.get("PODCAST_OUT_DIR", HOME / "Recordings/podcast"))
PREP_ROOT = PODCAST / "prep"
INTRO_DIR = Path(os.environ.get("PODCAST_INTRO_DIR", HOME / "Recordings/podcast/intros"))
RENDER_CMD = os.environ.get("PODCAST_RENDER_CMD", str(HOME / "bin/podcast-render.py"))
# Where finished episodes go. Set from the editor ("Save to"); kept in this file so it survives restarts. Prep files,
# listening copies and the edits log always stay under PODCAST: only the episode (mp3 + .json + .txt) moves.
SETTINGS_FILE = Path(os.environ.get("PODCAST_SETTINGS", HOME / ".config/soundbooth/podcast.json"))
EDITS_LOG = PODCAST / "edits.jsonl"   # one line per render: what prep suggested vs what the operator chose (see _log_edit)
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


def out_root() -> Path:
    """The folder episodes are saved under: the "Save to" setting, else the default (PODCAST)."""
    d = ((_read(SETTINGS_FILE) or {}).get("out_dir") or "").strip()
    return Path(d) if d else PODCAST


def episode_path(date: str) -> Path:
    return out_root() / date / f"{date} sermon.mp3"


def _episode(date: Optional[str]):
    if not date:
        return None
    mp3 = episode_path(date)
    if not mp3.is_file():   # made before the folder was changed: still listed, from the default folder
        mp3 = PODCAST / date / f"{date} sermon.mp3"
    if not mp3.is_file():
        return None
    side = _read(mp3.with_suffix(".json")) or {}
    return {"path": str(mp3), "bytes": mp3.stat().st_size, "mtime": mp3.stat().st_mtime,
            "title": side.get("title"), "in": side.get("in"), "out": side.get("out"),
            "duration": (side.get("result") or {}).get("duration"),
            "lufs": (side.get("result") or {}).get("integrated_lufs"),
            "source": side.get("source")}


def _free_bytes(p: Path) -> Optional[int]:
    q = p
    while not q.exists() and q != q.parent:
        q = q.parent
    try:
        return shutil.disk_usage(q).free
    except OSError:
        return None


def _can_write(p: Path) -> bool:
    try:
        with tempfile.NamedTemporaryFile(dir=p):
            return True
    except OSError:
        return False


def get_settings() -> dict:
    cur = out_root()
    user = os.environ.get("USER") or HOME.name
    spots = [str(PODCAST)]
    for pat in (f"/run/media/{user}/*", f"/media/{user}/*", "/mnt/*"):   # USB sticks and mounted shares
        spots += [d for d in sorted(glob.glob(pat)) if os.path.isdir(d) and os.access(d, os.W_OK)]
    return {"out_dir": str(cur), "is_default": cur == PODCAST, "default_dir": str(PODCAST),
            "exists": cur.is_dir(), "writable": cur.is_dir() and _can_write(cur), "free_bytes": _free_bytes(cur),
            "suggestions": spots}


def set_settings(body: dict) -> dict:
    """Change the folder episodes are saved under. Empty (or the default) = back to the default."""
    raw = str((body or {}).get("out_dir") or "").strip()
    with _render_lock:
        if _render and _render["proc"].poll() is None:
            raise PodcastError("an episode is rendering; change the folder after it finishes")
    if not raw or Path(raw).expanduser() == PODCAST:
        new = ""
    else:
        p = Path(raw).expanduser()
        if not p.is_absolute():
            raise PodcastError("use the full path of the folder, starting with /")
        if p.exists() and not p.is_dir():
            raise PodcastError("that path is a file, not a folder")
        if not p.exists():
            if not p.parent.is_dir():
                raise PodcastError("the folder's parent does not exist (only the last folder is created for you)")
            try:
                p.mkdir()
            except OSError as e:
                raise PodcastError(f"could not create the folder: {e.strerror}") from e
        if not _can_write(p):
            raise PodcastError("this computer cannot write to that folder")
        new = str(p)
    SETTINGS_FILE.parent.mkdir(parents=True, exist_ok=True)
    cfg = _read(SETTINGS_FILE) or {}
    if new:
        cfg["out_dir"] = new
    else:
        cfg.pop("out_dir", None)
    tmp = SETTINGS_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(cfg, indent=2) + "\n")
    tmp.replace(SETTINGS_FILE)
    return get_settings()


OPEN_CREATORS_CMD = os.environ.get("PODCAST_OPEN_CREATORS_CMD", str(HOME / "bin/start-spotify-creators.sh"))


def open_creators() -> dict:
    """Open (or raise) the Spotify for Creators window beside the editor. Returns when it is on screen."""
    if not Path(OPEN_CREATORS_CMD).is_file():
        raise PodcastError("start-spotify-creators.sh is not installed in ~/bin")
    try:
        r = subprocess.run([OPEN_CREATORS_CMD], capture_output=True, text=True, timeout=30,
                           stdin=subprocess.DEVNULL, start_new_session=True)
    except subprocess.TimeoutExpired as e:
        raise PodcastError("the window did not open in time") from e
    if r.returncode != 0:
        raise PodcastError((r.stderr or r.stdout or "could not open the window").strip()[-200:])
    return {"ok": True, "result": (r.stdout or "").strip()}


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


def _progress(prep_id: str, started: float):
    """{"fraction", "label", "elapsed"} from the render script's progress file (None until it writes the first one)."""
    p = _read(PREP_ROOT / prep_id / "render-progress.json")
    if not isinstance(p, dict) or "fraction" not in p:
        return None
    return {"fraction": p["fraction"], "label": p.get("label", ""), "elapsed": round(time.time() - started, 1)}


def render_state(prep_id: str):
    with _render_lock:
        if _render.get("id") == prep_id and _render["proc"].poll() is None:
            log = _tail(PREP_ROOT / prep_id / "render.log")
            return {"state": "running", "started": _render["started"], "log": log,
                    "progress": _progress(prep_id, _render["started"])}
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


def _log_edit(prep_id: str, data: dict, t_in: float, t_out: float, fade_in: float, fade_out: float,
              intro: str, rerender: bool) -> None:
    """Append what prep suggested next to what the operator chose, so the suggestions can be tuned from evidence.

    One JSON line per render (a re-render of the same recording adds a line, so earlier choices are not lost).
    Numbers and reasons only: no title, description or transcript text. Never raises: a logging problem must not
    stop an episode from being made."""
    try:
        sug_in, sug_out = data.get("suggested_in"), data.get("suggested_out")
        rec = {
            "at": time.strftime("%Y-%m-%dT%H:%M:%S%z"), "id": prep_id, "date": data.get("date"),
            "rerender": rerender, "prep_status": data.get("status"), "duration": data.get("duration"),
            "suggested_in": sug_in, "in": t_in,
            "moved_in": round(t_in - sug_in, 2) if isinstance(sug_in, (int, float)) else None,
            "suggested_out": sug_out, "out": t_out,
            "moved_out": round(t_out - sug_out, 2) if isinstance(sug_out, (int, float)) else None,
            "in_reason": data.get("in_reason"), "out_reason": data.get("out_reason"),
            "evidence": data.get("evidence"), "flags": data.get("flags"),
            "suggested_fade_out": data.get("suggested_fade_out"), "fade_in": fade_in, "fade_out": fade_out,
            "suggested_intro": data.get("intro"), "intro": intro,
        }
        EDITS_LOG.parent.mkdir(parents=True, exist_ok=True)
        with open(EDITS_LOG, "a") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    except Exception:  # noqa: BLE001
        pass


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
           "--progress", str(d / "render-progress.json"), "--fade-in", f"{fade_in:g}", "--fade-out", f"{fade_out:g}", "--title", title, "--description", desc]
    if data.get("source_start_epoch"):
        cmd += ["--start-epoch", str(data["source_start_epoch"])]
    if data.get("date"):
        cmd += ["-o", str(episode_path(data["date"]))]
    with _render_lock:
        if _render and _render["proc"].poll() is None:
            raise PodcastError("another episode is rendering; wait for it to finish")
        rerender = _state_file(prep_id).exists()
        (d / "render-progress.json").unlink(missing_ok=True)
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
    _log_edit(prep_id, data, t_in, t_out, fade_in, fade_out, intro, rerender)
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
