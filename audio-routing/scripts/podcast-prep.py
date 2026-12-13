#!/usr/bin/env python3
"""podcast-prep.py — prepare a finished service recording for the sermon podcast wizard (Phase 2).

    podcast-prep.py --auto                  # timer: prepare every finished recording of the last 7 days
    podcast-prep.py SOURCE [--force] [--no-transcript] [--start-epoch EPOCH]
    podcast-prep.py --atem YYYY-MM-DD       # no board recording that day: pull the ATEM file's audio, prepare it

Writes ~/Recordings/podcast/prep/<source name>/:
  prep.json        suggestions for the wizard: in/out points (+ why), title, scripture, intro, description draft,
                   flags for the operator. Written twice: "transcribing" (usable at once), then "ready".
  waveform.json    20 peaks/s (0..1) for the editor
  transcript.json  words with source times (whisper.cpp), from a little before the sermon to the end

Suggested start, best evidence first (each then snapped to the sentence break and a quiet 100 ms):
  1. slide log: when the sermon show first went on FreeShow's output (podcast-slide-listener)
  2. podium mic (board ch 24, per-channel recording): the last long stretch of talking
  3. stream mix: the last long speech-like stretch (frequent short pauses; songs have none)
  then, with the transcript: the hand-over to the preacher ("... amen", a pause of 5 s or more, then
  "thank you" / "turn with me to" / "today we're going to") near that point.
  On 2026-12-06 that hand-over was "amen" 38:25, the pastor walking up, "Thank you Pastor ..." 38:39.
The sermon show = the last FreeShow show of category "converted" (an imported PDF) in the project named for
that day (MM/DD/YY). Its title is page 1 of the PDF (copied by podcast-pdf-grab.sh), minus the scripture
line and "Pg N in pew Bible". Intro: suggested from transcript cues ("pray for Pastor X and the message",
"thank you Pastor Y" right after the hand-over); the operator still taps it.

Never runs while the livestream relay is active; stops the transcript if the relay starts. The transcript
holds the whole end of the service (prayer requests included): it stays on this PC, never in git.
"""
import argparse
import importlib.util
import json
import math
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.parse
from datetime import datetime, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("podcast_render", HERE / "podcast-render.py")
R = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(R)

HOME = Path.home()
REC_DIR = Path(os.environ.get("PODCAST_RECORDINGS_DIR", HOME / "Recordings/stream-audio"))
PODCAST = Path(os.environ.get("PODCAST_OUT_DIR", HOME / "Recordings/podcast"))
PREP_ROOT = PODCAST / "prep"
PDF_DIR = Path(os.environ.get("PODCAST_PDF_DIR", PODCAST / "pdfs"))
STATE = Path(os.environ.get("PODCAST_STATE_DIR", HOME / ".local/state/soundbooth/podcast"))
FS_DOCS = Path(os.environ.get("PODCAST_FREESHOW_DOCS", HOME / "Documents/FreeShow"))
FS_CONFIG = Path(os.environ.get("PODCAST_FREESHOW_CONFIG", HOME / ".config/freeshow"))
STREAM_STATE = Path(os.environ.get("STREAM_AUDIO_STATE_DIR", HOME / ".local/state/soundbooth")) / "stream-audio.json"
WHISPER_DIR = Path(os.environ.get("PODCAST_WHISPER_DIR", HOME / ".local/share/soundbooth/whisper"))
WHISPER_MODEL = os.environ.get("PODCAST_WHISPER_MODEL", "small.en")
WHISPER_CMD = os.environ.get("PODCAST_WHISPER_CMD", str(WHISPER_DIR / "bin/whisper-cli"))
PODIUM_CH = int(os.environ.get("PODCAST_PODIUM_CHANNEL", "24"))
MIN_SOURCE_SEC = 600          # shorter recordings are tests / false starts
AUTO_DAYS = 7
PEAKS_PER_SEC = 20


def log(msg):
    print(f"podcast-prep: {msg}", flush=True)


def nice():
    try:
        os.nice(5)
    except OSError:
        pass


def relay_live():
    r = subprocess.run(["systemctl", "--user", "is-active", R.RELAY_UNIT], capture_output=True, text=True)
    return r.stdout.strip() in ("active", "activating", "reloading")


def write_json(path, data):
    tmp = path.with_name(f".{path.name}.tmp")
    tmp.write_text(json.dumps(data, indent=1) + "\n")
    os.replace(tmp, path)


def clock(epoch):
    return datetime.fromtimestamp(epoch).strftime("%H:%M:%S") if epoch else None


# ---- audio analysis ---------------------------------------------------------------------------------

def frame_levels(src, frame_sec=0.05):
    """(peak_db, rms_db) per frame over the whole source (mono sum), one ffmpeg pass."""
    n = int(8000 * frame_sec)
    af = (f"aresample=8000,pan=mono|c0=0.5*c0+0.5*c1,asetnsamples=n={n}:p=0,"
          "astats=metadata=1:reset=1:measure_perchannel=none:measure_overall=Peak_level+RMS_level,"
          "ametadata=print:file=-")
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-map", "0:a:0", "-af", af, "-f", "null", "-"],
                       capture_output=True, text=True, preexec_fn=nice)
    peaks, rms = [], []
    for line in p.stdout.splitlines():
        if "Peak_level=" in line:
            peaks.append(_db(line))
        elif "RMS_level=" in line:
            rms.append(_db(line))
    return peaks, rms


def _db(line):
    v = line.split("=", 1)[1].strip()
    try:
        x = float(v)
    except ValueError:
        return -120.0
    return -120.0 if math.isinf(x) or math.isnan(x) else max(x, -120.0)


def waveform(peaks_db, duration):
    peaks = [round(10 ** (d / 20), 3) for d in peaks_db]
    return {"peaks_per_sec": PEAKS_PER_SEC, "duration": round(duration, 3), "peaks": peaks}


def per_n(values, n, how):
    return [how(values[i:i + n]) for i in range(0, len(values) - n + 1, n)]


def energy_db(chunk):
    return 10 * math.log10(sum(10 ** (d / 10) for d in chunk) / len(chunk) + 1e-12)


def speech_region(rms100, end):
    """Start of the last long speech-like stretch before `end` (stream mix): 30 s windows with frequent
    short pauses (frames 15 dB under the window median); songs have none. Gaps of one window are bridged."""
    win = 300  # 30 s of 100 ms frames
    marks = []
    for i in range(0, min(len(rms100), int(end * 10)) - win + 1, win):
        w = rms100[i:i + win]
        med = sorted(w)[len(w) // 2]
        pauses = sum(1 for d in w if d < med - 15) / len(w)
        marks.append(pauses >= 0.08 and med > -75)
    best = None
    i = len(marks) - 1
    while i >= 0:
        if not marks[i]:
            i -= 1
            continue
        j = i
        while j - 1 >= 0 and (marks[j - 1] or (j - 2 >= 0 and marks[j - 2])):
            j -= 1
        if (i - j + 1) * 30 >= 480:  # 8 min or more
            best = j * 30
            break
        i = j - 1
    return best


def podium_region(src_stem, start_epoch, end):
    """Start of the last long active stretch on the podium mic channel, if that channel was recorded."""
    ch = REC_DIR / "channels" / src_stem / f"ch{PODIUM_CH:02d}.flac"
    if not ch.is_file():
        return None
    _, rms = frame_levels(str(ch), 1.0)
    rms = rms[: int(end)]
    if len(rms) < 600:
        return None
    floor = sorted(rms)[len(rms) // 10]
    active = [d > floor + 15 for d in rms]
    blocks, i = [], 0
    while i < len(active):
        if not active[i]:
            i += 1
            continue
        j, quiet = i, 0
        k = i
        while k < len(active) and quiet <= 20:
            quiet = 0 if active[k] else quiet + 1
            if active[k]:
                j = k
            k += 1
        blocks.append((i, j))
        i = j + 1
    long_blocks = [b for b in blocks if b[1] - b[0] >= 300]
    return float(long_blocks[-1][0]) if long_blocks else None


def quiet_point(rms100, onset, before=1.5):
    """The quietest 100 ms frame in the 1.5 s before a word onset (the cut lands in the breath, not a word)."""
    lo, hi = max(int((onset - before) * 10), 0), max(int((onset - 0.15) * 10), 0)
    if hi <= lo or hi > len(rms100):
        return max(onset - 0.5, 0.0)
    k = min(range(lo, hi), key=lambda i: rms100[i])
    return k / 10.0


# ---- FreeShow: sermon show, PDF, title, slide log ------------------------------------------------------

def sermon_show(day):
    """(show id, name) of the last imported-PDF show in the day's FreeShow project, or (None, None)."""
    try:
        projects = json.loads((FS_DOCS / "Config/projects.json").read_text())["projects"]
        shows = json.loads((FS_CONFIG / "shows.json").read_text())
    except (OSError, ValueError, KeyError):
        return None, None
    name = day.strftime("%m/%d/%y")
    cands = [p for p in projects.values() if p.get("name") == name]
    if not cands:  # not named for the day: the project used that day
        t0 = day.replace(hour=0, minute=0, second=0).timestamp() * 1000
        cands = [p for p in projects.values() if t0 <= (p.get("used") or p.get("modified") or 0) < t0 + 86400e3]
    if not cands:
        return None, None
    proj = max(cands, key=lambda p: p.get("used") or p.get("modified") or 0)
    hit = (None, None)
    for item in proj.get("shows", []):
        s = shows.get(item.get("id")) or {}
        if s.get("category") == "converted":
            hit = (item["id"], s.get("name"))
    return hit


SCRIPTURE_RE = re.compile(r"^([1-3]\s*)?[A-Z][a-z]+(\s(of\s)?[A-Z][a-z]+)*\s+\d+(:\d+([-–]\d+)?)?(,\s*\d+(:\d+)?([-–]\d+)?)*$")


def pdf_title(show_name):
    """(title, scripture, pdf path) from page 1 of the copied sermon PDF."""
    if not show_name:
        return None, None, None
    grab = HERE / "podcast-pdf-grab.sh"
    if grab.is_file():
        subprocess.run(["bash", str(grab)], capture_output=True, timeout=120,
                       env={**os.environ, "PODCAST_PDF_DIR": str(PDF_DIR)})
    pdf = PDF_DIR / f"{show_name}.pdf"
    if not pdf.is_file() or not shutil.which("pdftotext"):
        return None, None, None
    text = subprocess.run(["pdftotext", "-f", "1", "-l", "1", str(pdf), "-"],
                          capture_output=True, text=True).stdout
    lines = [re.sub(r"\s+", " ", l).strip() for l in text.splitlines()]
    lines = [l for l in lines if l and not re.search(r"pew bible|^pg\.?\s*\d+", l, re.I)]
    title, scripture = [], None
    for l in lines:
        if SCRIPTURE_RE.match(l):
            scripture = l
            break
        title.append(l)
    t = " ".join(title).strip()
    return (t or None), scripture, str(pdf)


def first_slide(show_id, start_epoch, duration):
    """Source offset when the sermon show first went on the output, from the listener's log."""
    if not show_id or not start_epoch:
        return None
    day = datetime.fromtimestamp(start_epoch).strftime("%Y-%m-%d")
    path = STATE / "slides" / f"{day}.jsonl"
    try:
        lines = path.read_text().splitlines()
    except OSError:
        return None
    for line in lines:
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if e.get("show") == show_id and start_epoch <= e.get("t", 0) <= start_epoch + duration:
            return e["t"] - start_epoch
    return None


# ---- transcript ---------------------------------------------------------------------------------------

def transcribe(src, w0, w1, workdir):
    """Words [[t0, t1, text], ...] in source seconds for [w0, w1], or None. Stops if the relay goes live."""
    model = WHISPER_DIR / "models" / f"ggml-{WHISPER_MODEL}.bin"
    fake = "PODCAST_WHISPER_CMD" in os.environ
    if not fake and not (Path(WHISPER_CMD).is_file() and model.is_file()):
        log("whisper.cpp not installed (replicability/provision/install-whisper-cpp.sh): no transcript")
        return None
    wav = workdir / ".transcript.wav"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{w0:.2f}", "-t", f"{w1 - w0:.2f}", "-i", src,
                    "-map", "0:a:0", "-ac", "1", "-ar", "16000", "-c:a", "pcm_s16le", str(wav)],
                   check=True, preexec_fn=nice)
    out = workdir / ".transcript"
    cmd = [WHISPER_CMD, "-m", str(model), "-f", str(wav), "-t", str(min(os.cpu_count() or 4, 6)),
           "-ml", "1", "-sow", "-oj", "-of", str(out), "-np"]
    log(f"transcribing {R.fmt(w0)} -> {R.fmt(w1)} ({(w1 - w0) / 60:.0f} min of audio)...")
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, preexec_fn=nice)
    try:
        while p.poll() is None:
            time.sleep(5)
            if relay_live():
                p.kill()
                log("the livestream started: transcript stopped (will retry after the service)")
                return "interrupted"
    finally:
        wav.unlink(missing_ok=True)
    js = out.with_suffix(".json")
    if p.returncode or not js.is_file():
        log(f"whisper failed (exit {p.returncode})")
        return None
    data = json.loads(js.read_text(errors="replace"))
    js.unlink(missing_ok=True)
    words = []
    for seg in data.get("transcription", []):
        w = seg.get("text", "").strip().lstrip("-").strip()   # "- " = whisper's speaker-turn mark
        if not w or w.startswith(("[", "(", "♪")):
            continue
        o = seg["offsets"]
        words.append([round(w0 + o["from"] / 1000, 2), round(w0 + o["to"] / 1000, 2), w])
    return words


CUE_BEFORE = re.compile(r"\bamen\b", re.I)
CUE_AFTER = re.compile(r"\b(thank you|thanks|turn with me|turn to|open (up )?your bibles?|bibles?|"
                       r"today we('re| are| will be) (going|gonna)|good morning)\b", re.I)


def handovers(words):
    """Candidate sermon starts: index of the first word after a pause of 5 s or more, with a score."""
    out = []
    for i in range(1, len(words)):
        gap = words[i][0] - words[i - 1][1]
        if gap < 5:
            continue
        before = " ".join(w[2] for w in words[max(0, i - 6):i])
        after = " ".join(w[2] for w in words[i:i + 40])
        score = 1 + 3 * bool(CUE_BEFORE.search(before)) + 3 * bool(CUE_AFTER.search(after))
        score += 2 * ((words[-1][1] - words[i][0]) >= 900)  # 15 min or more of talking follows
        out.append((i, score, gap))
    return out


def choose_start(words, anchor, region):
    """(word index, why) of the sermon's first word."""
    hs = handovers(words)
    if anchor is not None:
        near = [h for h in hs if anchor - 150 <= words[h[0]][0] <= anchor + 60 and h[1] >= 4]
        if near:
            i = max(near, key=lambda h: (h[1], -abs(words[h[0]][0] - anchor)))[0]
            return i, "hand-over pause next to the first sermon slide"
        # no clear hand-over: the sentence start nearest the slide
        starts = [i for i in range(1, len(words)) if words[i][0] - words[i - 1][1] >= 0.8] or [0]
        i = min(starts, key=lambda i: abs(words[i][0] - anchor))
        return i, "sentence start nearest the first sermon slide"
    good = [h for h in hs if h[1] >= 6 and (region is None or words[h[0]][0] >= region - 60)]
    if good:
        i = max(good, key=lambda h: (h[1], h[2]))[0]
        return i, "hand-over pause (\"amen\" / \"thank you\" / \"turn with me\") before the last long talk"
    if region is not None:
        i = next((k for k, w in enumerate(words) if w[0] >= region), 0)
        return i, "start of the last long stretch of talking (no clear hand-over found)"
    return 0, "start of the transcript (nothing better found)"


def suggest_intro(words, t_in):
    """(intro name, why) from cues like "pray for Pastor X and the message" / "thank you Pastor Y"."""
    intros = R.list_intros()
    if not words or not intros:
        return None, None
    first = {i.stem.split()[0].lower(): i.stem for i in intros}
    pre = " ".join(w[2] for w in words if t_in - 300 <= w[0] < t_in).lower()
    post = " ".join(w[2] for w in words if t_in <= w[0] < t_in + 60).lower()
    preacher = {n for n in first if re.search(rf"pray(ing)? for pastor {n}\b|pastor {n}\b[^.]{{0,40}}\bmessage", pre)}
    thanked = {n for n in first if re.search(rf"thank(s| you),? pastor {n}\b", post)}
    if len(preacher) == 1:
        n = preacher.pop()
        return first[n], f"the prayer before the sermon mentions Pastor {first[n].split()[0]} and the message"
    others = [n for n in first if n not in thanked]
    if thanked and len(others) == 1:
        return first[others[0]], f"the preacher thanks Pastor {first[thanked.pop()].split()[0]} at the start"
    return None, None


# ---- one source -----------------------------------------------------------------------------------------

def prep(src, force=False, with_transcript=True, start_epoch=None, label=None):
    stem = label or Path(src).stem
    out = PREP_ROOT / stem
    pj = out / "prep.json"
    if pj.is_file() and not force:
        st = json.loads(pj.read_text()).get("status")
        if st in ("ready", "failed"):
            return st
    if relay_live():
        log("the livestream is live: not now")
        return "live"
    out.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    duration = R.probe_duration(src)
    start = start_epoch if start_epoch is not None else R.source_start_epoch(src, duration)
    day = datetime.fromtimestamp(start) if start else datetime.now()
    log(f"{stem}: {R.fmt(duration)}, started {clock(start)}")

    stop = R.relay_stop_offset(start, duration)
    stop_from = "journal" if stop is not None else f"file end - {R.RECORDER_TAIL:.0f} s"
    if stop is None or not 0 < stop <= duration:
        stop = max(duration - R.RECORDER_TAIL, 0)
    t_out, room = R.snap_to_sound_end(src, stop, duration)

    peaks, rms = frame_levels(src)
    write_json(out / "waveform.json", waveform(peaks, duration))
    rms100 = per_n(rms, 2, energy_db)

    show_id, show_name = sermon_show(day)
    title, scripture, pdf = pdf_title(show_name)
    slide = first_slide(show_id, start, duration)
    podium = podium_region(stem, start, t_out)
    region = speech_region(rms100, t_out)
    anchor = slide
    rough = slide if slide is not None else (podium if podium is not None else region)
    flags = []
    if slide is None:
        flags.append("no slide log for the sermon show: start guessed from the audio")
    if not title:
        flags.append("no sermon PDF found: type the title")
    if rough is None:
        flags.append("could not find the sermon in the audio: find the start by ear")
        rough = max(t_out - 2400, 0)

    data = {
        "status": "transcribing" if with_transcript else "ready", "source": src, "source_name": stem,
        "date": day.strftime("%Y-%m-%d"), "source_start_epoch": start, "duration": round(duration, 3),
        "suggested_in": round(quiet_point(rms100, rough), 2),
        "in_reason": ("first sermon slide" if slide is not None else
                      "podium mic: last long talk" if podium is not None else "stream mix: last long speech"),
        "suggested_out": round(t_out, 2),
        "out_reason": f"stream stopped {R.fmt(stop)} ({stop_from}); sound ends {R.fmt(t_out)}",
        "evidence": {"slide": slide, "slide_clock": clock(start + slide) if slide is not None and start else None,
                     "podium": podium, "speech_region": region, "stream_stop": round(stop, 2),
                     "room_level_dbfs": round(room, 1)},
        "sermon_show": {"id": show_id, "name": show_name}, "pdf": pdf,
        "title": title, "scripture": scripture,
        "description": ". ".join(x for x in (title, scripture) if x) + ("." if title or scripture else ""),
        "intro": None, "intro_reason": None, "flags": flags,
        "waveform": str(out / "waveform.json"), "transcript": None,
        "prepared_at": datetime.now().isoformat(timespec="seconds"),
    }
    write_json(pj, data)
    log(f"  first pass: in {R.fmt(data['suggested_in'])} ({data['in_reason']}), out {R.fmt(t_out)}, "
        f"title {title!r}  [{time.time() - t0:.0f} s]")
    if not with_transcript:
        return "ready"

    w0 = max(min(x for x in (slide, podium, region, rough) if x is not None) - 90, 0)
    words = transcribe(src, w0, t_out, out)
    if words == "interrupted":
        return "live"
    if not words:
        data["status"] = "ready"
        data["flags"].append("no transcript: start not checked against the words")
        write_json(pj, data)
        return "ready"
    write_json(out / "transcript.json", {"window": [round(w0, 2), round(t_out, 2)], "model": WHISPER_MODEL,
                                         "words": words})
    i, why = choose_start(words, anchor, podium if podium is not None else region)
    onset = words[i][0]
    t_in = quiet_point(rms100, onset)
    if i > 0:
        t_in = max(t_in, words[i - 1][1] + 0.1)
    intro, intro_why = suggest_intro(words, onset)
    data.update({
        "status": "ready", "suggested_in": round(t_in, 2), "in_reason": why,
        "first_words": " ".join(w[2] for w in words[i:i + 12]),
        "intro": intro, "intro_reason": intro_why, "transcript": str(out / "transcript.json"),
        "prepared_at": datetime.now().isoformat(timespec="seconds"),
    })
    if anchor is None:
        data["flags"].append("check the start by ear (no slide log)")
    write_json(pj, data)
    log(f"  ready: in {R.fmt(t_in)} ({why}): \"{data['first_words']}\"; intro {intro or '-'}  "
        f"[{time.time() - t0:.0f} s]")
    return "ready"


# ---- ATEM fallback ------------------------------------------------------------------------------------

def atem_ip():
    try:
        for line in (HOME / ".config/soundbooth/atem.conf").read_text().splitlines():
            if line.startswith("ATEM_NETWORK_IP="):
                return line.split("=", 1)[1].strip().strip('"\'')
    except OSError:
        pass
    return None


def atem_pick(listing, date):
    """(size, name) of the largest 'Service <date> NN.mp4' in an FTP LIST (macOS '._' files skipped)."""
    best = None
    for line in listing.splitlines():
        parts = line.split(None, 8)
        if len(parts) == 9 and parts[8].startswith(f"Service {date}") and parts[8].endswith(".mp4"):
            if not parts[4].isdigit():
                continue
            if not best or int(parts[4]) > best[0]:
                best = (int(parts[4]), parts[8].strip())
    return best


def atem_prep(date, force=False, with_transcript=True):
    """Pull the audio of the ATEM's 'Service <date>' recording (read-only FTP GET) and prepare it."""
    ip = atem_ip()
    if not ip:
        log("no ATEM_NETWORK_IP in ~/.config/soundbooth/atem.conf")
        return "failed"
    st = HOME / ".local/state/soundbooth/atem-record.json"
    try:
        if json.loads(st.read_text()).get("recording"):
            log("the ATEM is recording: not now")
            return "live"
    except (OSError, ValueError):
        pass
    base = f"ftp://{ip}/"
    listing = subprocess.run(["curl", "-s", "--max-time", "30", f"{base}"], capture_output=True, text=True).stdout
    if not listing.strip():
        log(f"the ATEM does not answer on {ip} (switched off?)")
        return "failed"
    disks = [l.split()[-1] for l in listing.splitlines() if l.startswith("d")] or ["T9"]
    best = None
    for disk in disks:
        ls = subprocess.run(["curl", "-s", "--max-time", "30", f"{base}{disk}/"], capture_output=True, text=True).stdout
        hit = atem_pick(ls, date)
        if hit and (not best or hit[0] > best[0]):
            best = (hit[0], disk, hit[1])
    if not best:
        log(f"no 'Service {date}' recording on the ATEM")
        return "failed"
    size, disk, name = best
    url = f"{base}{urllib.parse.quote(disk)}/{urllib.parse.quote(name)}"
    hdr = subprocess.run(["curl", "-sI", "--max-time", "30", url], capture_output=True, text=True).stdout
    m = re.search(r"Last-Modified:\s*(.+)", hdr)
    end_epoch = datetime.strptime(m.group(1).strip(), "%a, %d %b %Y %H:%M:%S GMT").replace(
        tzinfo=timezone.utc).timestamp() if m else None
    dest_dir = PODCAST / "atem"
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest = dest_dir / f"{Path(name).stem}.m4a"
    if not dest.is_file() or force:
        log(f"copying the audio of {disk}/{name} ({size / 1e9:.1f} GB on the ATEM; reads the whole file)...")
        tmp = dest.with_name(f".{dest.name}.part.m4a")
        r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", url, "-vn", "-map", "0:a:0", "-c:a", "copy",
                            str(tmp)], capture_output=True, text=True, preexec_fn=nice)
        if r.returncode:
            tmp.unlink(missing_ok=True)
            log(f"copy failed: {r.stderr.strip()[-300:]}")
            return "failed"
        os.replace(tmp, dest)
    dur = R.probe_duration(str(dest))
    start = end_epoch - dur if end_epoch else None
    return prep(str(dest), force=force, with_transcript=with_transcript, start_epoch=start,
                label=f"atem-{Path(name).stem.replace(' ', '_')}")


# ---- auto (timer) ---------------------------------------------------------------------------------------

def recording_now():
    try:
        s = json.loads(STREAM_STATE.read_text())
        return s.get("file") if s.get("recording") else None
    except (OSError, ValueError):
        return None


def auto():
    if relay_live():
        return 0
    busy = recording_now()
    cutoff = time.time() - AUTO_DAYS * 86400
    for f in sorted(REC_DIR.glob("stream-audio-*.flac")):
        st = f.stat()
        if st.st_mtime < cutoff or f.name == busy or time.time() - st.st_mtime < 30:
            continue
        pj = PREP_ROOT / f.stem / "prep.json"
        if pj.is_file() and json.loads(pj.read_text()).get("status") in ("ready", "failed"):
            continue
        if R.probe_duration(str(f)) < MIN_SOURCE_SEC:
            continue
        try:
            if prep(str(f)) == "live":
                return 0
        except (Exception, SystemExit) as e:  # keep the timer quiet and the next file going; mark this one failed
            log(f"{f.name}: failed: {e}")
            (PREP_ROOT / f.stem).mkdir(parents=True, exist_ok=True)
            write_json(pj, {"status": "failed", "source": str(f), "error": str(e)[:500]})
    return 0


def main():
    ap = argparse.ArgumentParser(description="Prepare a service recording for the sermon podcast wizard.")
    ap.add_argument("source", nargs="?")
    ap.add_argument("--auto", action="store_true", help="prepare every finished recording of the last 7 days")
    ap.add_argument("--atem", metavar="YYYY-MM-DD", help="use the ATEM's recording of that day")
    ap.add_argument("--force", action="store_true", help="redo even if already prepared")
    ap.add_argument("--no-transcript", action="store_true")
    ap.add_argument("--start-epoch", type=float)
    a = ap.parse_args()
    if a.auto:
        return auto()
    if a.atem:
        return 0 if atem_prep(a.atem, a.force, not a.no_transcript) == "ready" else 1
    if not a.source:
        ap.error("give a SOURCE, --auto or --atem DATE")
    st = prep(a.source, force=a.force, with_transcript=not a.no_transcript, start_epoch=a.start_epoch)
    return 0 if st == "ready" else 3 if st == "live" else 1


if __name__ == "__main__":
    sys.exit(main())
