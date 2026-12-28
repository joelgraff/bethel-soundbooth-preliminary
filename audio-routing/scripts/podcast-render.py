#!/usr/bin/env python3
"""podcast-render.py — render one sermon podcast episode (Phase 1 of the sermon podcast wizard).

    podcast-render.py SOURCE --in 34:03.3 --intro "<intro name>" [--out auto] [-o episode.mp3]

SOURCE is the board recording (~/Recordings/stream-audio/*.flac) or the ATEM's MP4 (its audio track is
used). The episode is: intro voiceover, a short gap, then the sermon from --in to --out with a fade-in
and a fade-out. The intro and the sermon are levelled SEPARATELY to the same loudness (the intros differ
by 3.6 LU), then joined and encoded as MP3 (128 kbps CBR, 44.1 kHz stereo).

Times (--in/--out) are positions in the SOURCE: 2043.3, 34:03.3, 1:02:13; or a clock time on the
source's day with a leading @ (@10:02:15), using the source's start time (file birth time, else
mtime - duration; override with --start-epoch). This is how slide-log times (PC clock) map in.

--out auto (default): the moment the livestream stopped (last "Stopped ffmpeg-srt-relay.service" in the
journal within 5 min before the recording ended; else the end of the file minus 122 s, the recorders'
stop delay), then moved back to where the program sound ends: the last second clearly louder than the
room sound that follows (operator decision 2026-12-13: fade to silence where the sound ends, trim the
rest). The recording never goes truly silent; after the stream it holds steady room sound.

Levelling (chosen on the 2026-12-06 recording, see docs/planning/sermon-podcast-wizard.md):
  sermon: highpass 70 Hz -> dynaudnorm (slow leveller: speech sits ~20 dB under the songs, raw LRA 15.5
          -> 7.4 LU) -> limiter -6 dBFS -> loudnorm two-pass to -16 LUFS / -1.5 dBTP -> fades
  intro:  loudnorm two-pass to the same target
Output: the MP3 (written to a temp name, then renamed) and <name>.json next to it with every decision
and the measured loudness of the result.

It refuses to run while the livestream relay is active (CPU belongs to the encoder; never test during
a service) unless PODCAST_ALLOW_LIVE=1. ffmpeg runs at nice 10.

Intros: --intro takes a file path, or a name matched (case-insensitive, prefix ok) against the files in
PODCAST_INTRO_DIR (default ~/Recordings/podcast/intros). --list-intros shows them.
"""
import argparse
import array
import json
import math
import os
import re
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

HOME = Path.home()
INTRO_DIR = Path(os.environ.get("PODCAST_INTRO_DIR", HOME / "Recordings/podcast/intros"))
OUT_ROOT = Path(os.environ.get("PODCAST_OUT_DIR", HOME / "Recordings/podcast"))
RELAY_UNIT = os.environ.get("PODCAST_RELAY_UNIT", "ffmpeg-srt-relay.service")
TARGET_I, TARGET_TP, TARGET_LRA = -16.0, -1.5, 11.0
RECORDER_TAIL = 122.0          # stream-audio-follow / atem-record-follow stop ~120 s after the relay
SNAP_WINDOW = 45.0             # look this far back from the stream stop for the end of the sound
SNAP_MARGIN_DB = 6.0           # "clearly louder than the room" = room level + this
DIGITAL_SILENCE = -90.0        # seconds at or below this are muted/zeros, not room sound
ANTIPHASE_DB = 10.0            # L-R louder than L+R by this much = one channel is polarity-inverted
FLIP_R = "pan=stereo|c0=c0|c1=-1*c1"
AUDIO_EXT = (".mp3", ".wav", ".flac", ".m4a", ".aac", ".ogg", ".opus")
# alimiter at -6 dBFS (level=0: no auto gain) keeps the peaks low enough that the second loudnorm pass
# can be a plain gain change (linear); without it the 12-06 test came out at -0.2 dBTP.
LEVELLER = "highpass=f=70,dynaudnorm=f=300:g=15:p=0.7:m=20:r=0.15,alimiter=limit=0.5:level=0:attack=5:release=80"


def die(msg, code=2):
    print(f"podcast-render: {msg}", file=sys.stderr)
    sys.exit(code)


def log(msg):
    print(f"podcast-render: {msg}", flush=True)


def nice():
    try:
        os.nice(10)
    except OSError:
        pass


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, preexec_fn=nice, **kw)


# ---- progress (for the podcast editor's bar) --------------------------------------------------------
# --progress FILE: the stage and an overall 0..1 fraction are written to FILE (atomically) as the ffmpeg passes
# run. Each pass reports its real position through ffmpeg's -progress output; the stage weights below are rough
# shares of the total time (calibrated 2026-12-27), so the bar is smooth but approximate.
PROGRESS_FILE = None
STAGES = {  # name: (start, end, label); measured on a 5 min cut: 2 % / 62 % / 5 % / 22 % / 9 % of the time
    "check":   (0.00, 0.03, "Checking the audio"),
    "measure": (0.03, 0.65, "Measuring the sermon's loudness"),
    "intro":   (0.65, 0.70, "Measuring the intro"),
    "render":  (0.70, 0.92, "Rendering the MP3"),
    "verify":  (0.92, 0.99, "Checking the finished file"),
}


def progress(stage, frac=0.0):
    if not PROGRESS_FILE:
        return
    lo, hi, label = STAGES[stage]
    f = lo + (hi - lo) * max(0.0, min(1.0, frac))
    try:
        tmp = PROGRESS_FILE + ".tmp"
        with open(tmp, "w") as fh:
            json.dump({"stage": stage, "label": label, "fraction": round(f, 4), "at": time.time()}, fh)
        os.replace(tmp, PROGRESS_FILE)
    except OSError:
        pass


def run_progress(cmd, stage, seconds):
    """Like run(), but reports how far ffmpeg is through `seconds` of output audio as it goes."""
    if not PROGRESS_FILE or not seconds or cmd[0] != "ffmpeg":
        return run(cmd)
    import tempfile
    with tempfile.TemporaryFile("w+") as err:
        p = subprocess.Popen([cmd[0], "-progress", "pipe:1", *cmd[1:]], stdout=subprocess.PIPE, stderr=err,
                             text=True, preexec_fn=nice)
        last = 0.0
        for line in p.stdout:
            if line.startswith("out_time_us=") or line.startswith("out_time_ms="):   # both are microseconds in ffmpeg
                try:
                    t = int(line.split("=", 1)[1]) / 1e6
                except ValueError:
                    continue
                if t - last >= 1.0:
                    last = t
                    progress(stage, t / seconds)
        p.wait()
        err.seek(0)
        return subprocess.CompletedProcess(cmd, p.returncode, "", err.read())


# ---- source facts ---------------------------------------------------------------------------------

def probe_duration(src):
    r = run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "format=duration",
             "-of", "csv=p=0", src])
    try:
        return float(r.stdout.strip())
    except ValueError:
        die(f"cannot read the audio of {src}: {r.stderr.strip()[:300]}")


def source_start_epoch(src, duration):
    """Wall-clock start of the recording. Birth time is exact to <0.5 s on the board FLACs (2026-12-13)."""
    if "://" in src:
        return None
    r = subprocess.run(["stat", "-c", "%W %Y", src], capture_output=True, text=True)
    try:
        birth, mtime = (float(x) for x in r.stdout.split())
    except ValueError:
        return None
    if birth > 0 and abs((mtime - birth) - duration) < 30:
        return birth
    return mtime - duration


def parse_time(text, start_epoch):
    text = text.strip()
    if text.startswith("@"):
        if start_epoch is None:
            die(f"{text}: clock times need the source's start time (use --start-epoch)")
        parts = [float(p) for p in text[1:].split(":")]
        if not 2 <= len(parts) <= 3:
            die(f"bad clock time {text} (use @HH:MM or @HH:MM:SS)")
        h, m, s = (parts + [0.0])[:3]
        day = datetime.fromtimestamp(start_epoch).replace(hour=0, minute=0, second=0, microsecond=0)
        return day.timestamp() + h * 3600 + m * 60 + s - start_epoch
    if not re.fullmatch(r"\d+(:\d+){0,2}(\.\d+)?", text):
        die(f"bad time {text!r} (use seconds, MM:SS, HH:MM:SS, or @HH:MM:SS)")
    secs = 0.0
    for p in text.split(":"):
        secs = secs * 60 + float(p)
    return secs


def fmt(t):
    t = round(max(t, 0.0), 1)  # round first: 2159.97 is 0:36:00.0, not 0:35:60.0
    return f"{int(t // 3600)}:{int(t % 3600 // 60):02d}:{t % 60:04.1f}"


def relay_stop_offset(start_epoch, duration):
    """Source offset where the livestream relay last stopped before the recording ended, or None."""
    if start_epoch is None:
        return None
    end = start_epoch + duration
    r = subprocess.run(["journalctl", "--user", "-u", RELAY_UNIT, "-o", "short-unix", "--no-pager",
                        "--since", f"@{int(end - 300)}", "--until", f"@{int(end + 5)}"],
                       capture_output=True, text=True)
    stops = [float(line.split()[0]) for line in r.stdout.splitlines()
             if "Stopped " in line and line[:1].isdigit()]
    return (stops[-1] - start_epoch) if stops else None


def second_levels(src, start, length):
    """dBFS RMS level of each whole second in [start, start+length)."""
    r = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{max(start, 0):.3f}", "-t", f"{length:.3f}",
                        "-i", src, "-map", "a:0", "-ac", "1", "-ar", "8000", "-f", "s16le", "-"],
                       capture_output=True, preexec_fn=nice)
    a = array.array("h")
    a.frombytes(r.stdout[: len(r.stdout) // 2 * 2])
    out = []
    for i in range(len(a) // 8000):
        chunk = a[i * 8000:(i + 1) * 8000]
        ms = sum(x * x for x in chunk) / 8000.0
        out.append(10 * math.log10(ms / (32768.0 ** 2) + 1e-12))
    return out


def snap_to_sound_end(src, stop, duration):
    """Move the end back from the stream stop to the last second clearly above the room sound after it."""
    after = min(60.0, duration - stop)
    look = min(SNAP_WINDOW, stop)
    levels = second_levels(src, stop - look, look)
    # Digital silence is not "room sound": 2026-12-13 the stream mix went to exact zeros 25 s after the
    # stream stopped, and counting those made every second before the stop look loud.
    room = sorted(db for db in (second_levels(src, stop, after) if after >= 3 else []) if db > DIGITAL_SILENCE)
    if len(room) >= 3:
        floor = room[len(room) // 2]
    else:  # no room sound after the stop (file cut short / zeros): quietest quarter of the window
        lv = sorted(db for db in levels if db > DIGITAL_SILENCE)
        floor = lv[len(lv) // 4] if lv else DIGITAL_SILENCE
    loud = [i for i, db in enumerate(levels) if db > floor + SNAP_MARGIN_DB]
    if not loud:
        return stop, floor
    return stop - look + loud[-1] + 1, floor


def mean_db(inputs, mix):
    r = run(["ffmpeg", "-hide_banner", "-nostats", *inputs, "-map", "0:a:0",
             "-af", f"pan=mono|c0={mix},volumedetect", "-f", "null", "-"])
    m = re.search(r"mean_volume:\s+(-?[\d.]+|-inf)", r.stderr)
    return -200.0 if not m or m.group(1) == "-inf" else float(m.group(1))


def is_antiphase(path, start=None, length=None):
    """True when one channel is a polarity-inverted copy of the other (L = -R): it sounds normal in
    stereo but cancels to silence on any mono speaker. One of the intro files is like that (2026-12-13)."""
    r = run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels",
             "-of", "csv=p=0", path])
    if r.stdout.strip() != "2":
        return False
    window = ["-ss", f"{start:.3f}", "-t", f"{length:.3f}"] if start is not None else []
    inputs = [*window, "-i", path]
    return mean_db(inputs, "0.5*c0-0.5*c1") > mean_db(inputs, "0.5*c0+0.5*c1") + ANTIPHASE_DB


# ---- intros ---------------------------------------------------------------------------------------

def list_intros():
    if not INTRO_DIR.is_dir():
        return []
    return sorted(p for p in INTRO_DIR.iterdir() if p.suffix.lower() in AUDIO_EXT)


def resolve_intro(name):
    p = Path(name).expanduser()
    if p.is_file():
        return p
    intros = list_intros()
    exact = [i for i in intros if i.stem.lower() == name.lower()]
    pref = [i for i in intros if i.stem.lower().startswith(name.lower())]
    hits = exact or pref
    if len(hits) == 1:
        return hits[0]
    known = ", ".join(i.stem for i in intros) or f"(none in {INTRO_DIR})"
    die(f"intro {name!r} {'is ambiguous' if hits else 'not found'}; intros: {known}")


# ---- loudness ---------------------------------------------------------------------------------------

def loudnorm_measure(inputs, chain, stage="measure", seconds=0):
    """First loudnorm pass; returns the measured values for the second (linear) pass."""
    cmd = ["ffmpeg", "-hide_banner", "-nostats", *inputs,
           "-af", f"{chain + ',' if chain else ''}loudnorm=I={TARGET_I}:TP={TARGET_TP}:LRA={TARGET_LRA}:print_format=json",
           "-f", "null", "-"]
    r = run_progress(cmd, stage, seconds)
    m = re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", r.stderr)
    if r.returncode or not m:
        die(f"loudness measurement failed: {r.stderr.strip()[-400:]}")
    return json.loads(m.group(0))


def loudnorm_apply(meas):
    return (f"loudnorm=I={TARGET_I}:TP={TARGET_TP}:LRA={TARGET_LRA}"
            f":measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
            f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}"
            f":offset={meas['target_offset']}:linear=true")


def measure_result(path, seconds=0):
    r = run_progress(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path),
                      "-af", "ebur128=peak=true:framelog=quiet", "-f", "null", "-"], "verify", seconds)
    tail = r.stderr[r.stderr.rfind("Summary:"):]
    get = lambda k: (re.search(rf"{k}:\s+(-?[\d.]+)", tail) or [None, "nan"])[1]
    return {"integrated_lufs": float(get("I")), "lra_lu": float(get("LRA")), "true_peak_dbtp": float(get("Peak"))}


# ---- main -------------------------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description="Render a sermon podcast episode (intro + sermon -> MP3).")
    ap.add_argument("source", nargs="?", help="board FLAC or ATEM MP4")
    ap.add_argument("--in", dest="t_in", help="sermon start (source time, or @HH:MM:SS clock time)")
    ap.add_argument("--out", dest="t_out", default="auto", help="sermon end, or 'auto' (default)")
    ap.add_argument("--intro", help="intro name (see --list-intros) or a file path")
    ap.add_argument("--fade-in", type=float, default=1.5, help="seconds (default 1.5)")
    ap.add_argument("--fade-out", type=float, default=3.0, help="seconds (default 3)")
    ap.add_argument("--gap", type=float, default=0.5, help="silence between intro and sermon (default 0.5 s)")
    ap.add_argument("--title", default="", help="episode title (ID3 tag + sidecar)")
    ap.add_argument("--description", default="", help="episode description (ID3 comment, sidecar and a .txt "
                                                         "next to the MP3 to paste into Spotify for Creators)")
    ap.add_argument("--start-epoch", type=float, help="wall-clock start of the source (for @ times)")
    ap.add_argument("-o", "--output", help="MP3 path (default ~/Recordings/podcast/<date>/<date> sermon.mp3)")
    ap.add_argument("--progress", metavar="FILE", help="write the stage and an overall 0..1 fraction to FILE as it runs")
    ap.add_argument("--list-intros", action="store_true")
    ap.add_argument("--dry-run", action="store_true", help="resolve times and print the plan, render nothing")
    a = ap.parse_args()

    if a.list_intros:
        for i in list_intros():
            print(f"{i.stem}\t{i}")
        return 0
    if not (a.source and a.t_in and a.intro):
        ap.error("SOURCE, --in and --intro are required")
    if "://" not in a.source and not Path(a.source).is_file():
        die(f"no such file: {a.source}")
    if os.environ.get("PODCAST_ALLOW_LIVE") != "1":
        live = subprocess.run(["systemctl", "--user", "is-active", RELAY_UNIT], capture_output=True, text=True)
        if live.stdout.strip() in ("active", "activating", "reloading"):
            die("the livestream is live; render after the service (PODCAST_ALLOW_LIVE=1 overrides)", 3)
    if shutil.which("ffmpeg") is None:
        die("ffmpeg not found")

    global PROGRESS_FILE
    PROGRESS_FILE = a.progress
    progress("check", 0)
    t0 = time.time()
    intro = resolve_intro(a.intro)
    duration = probe_duration(a.source)
    start_epoch = a.start_epoch if a.start_epoch is not None else source_start_epoch(a.source, duration)
    t_in = parse_time(a.t_in, start_epoch)

    end_info = {}
    if a.t_out == "auto":
        stop = relay_stop_offset(start_epoch, duration)
        end_info["stream_stop_from"] = "journal" if stop is not None else f"file end - {RECORDER_TAIL:.0f} s"
        if stop is None or not 0 < stop <= duration:
            stop = max(duration - RECORDER_TAIL, 0)
        end_info["stream_stop"] = round(stop, 2)
        t_out, floor = snap_to_sound_end(a.source, stop, duration)
        end_info["room_level_dbfs"] = round(floor, 1)
        end_info["sound_end"] = round(t_out, 2)
    else:
        t_out = parse_time(a.t_out, start_epoch)
    t_out = min(t_out, duration)
    if not 0 <= t_in < t_out:
        die(f"in-point {fmt(t_in)} must be before the out-point {fmt(t_out)} (source is {fmt(duration)})")
    length = t_out - t_in
    if a.fade_in + a.fade_out > length:
        die("the fades are longer than the sermon")

    date = datetime.fromtimestamp(start_epoch or os.stat(a.source).st_mtime).strftime("%Y-%m-%d") \
        if "://" not in a.source else datetime.now().strftime("%Y-%m-%d")
    out = Path(a.output).expanduser() if a.output else OUT_ROOT / date / f"{date} sermon.mp3"

    log(f"source {a.source} ({fmt(duration)})")
    log(f"sermon {fmt(t_in)} -> {fmt(t_out)} = {fmt(length)}"
        + (f"  [end: stream stop {fmt(end_info['stream_stop'])} ({end_info['stream_stop_from']}),"
           f" sound ends {fmt(t_out)}, room {end_info['room_level_dbfs']} dBFS]" if end_info else ""))
    log(f"intro  {intro.name}; fades in {a.fade_in}s / out {a.fade_out}s; gap {a.gap}s -> {out}")
    if a.dry_run:
        return 0

    sermon_in = ["-ss", f"{t_in:.3f}", "-t", f"{length:.3f}", "-i", a.source]
    # Polarity check: the intro whole, the sermon on 2 min from its middle (cheap, and representative).
    intro_flip = is_antiphase(str(intro))
    sermon_flip = is_antiphase(a.source, t_in + max(length / 2 - 60, 0), min(120.0, length))
    for name, flip in (("intro", intro_flip), ("sermon", sermon_flip)):
        if flip:
            log(f"  {name}: one channel is polarity-inverted (silent in mono) -> flipping it back")
    s_chain = (FLIP_R + "," if sermon_flip else "") + LEVELLER
    i_chain = FLIP_R if intro_flip else ""
    progress("measure", 0)
    log("measuring sermon loudness (pass 1)...")
    sm = loudnorm_measure([*sermon_in, "-map", "0:a:0"], s_chain, "measure", length)
    log(f"  after levelling: {sm['input_i']} LUFS, LRA {sm['input_lra']}, peak {sm['input_tp']} dBTP")
    log("measuring intro loudness...")
    progress("intro", 0)
    im = loudnorm_measure(["-i", str(intro), "-map", "0:a:0"], i_chain, "intro", probe_duration(str(intro)))
    log(f"  intro: {im['input_i']} LUFS, peak {im['input_tp']} dBTP")

    fmt_ = "aresample=44100,aformat=sample_fmts=fltp:channel_layouts=stereo"
    graph = (f"[0:a:0]{i_chain + ',' if i_chain else ''}{loudnorm_apply(im)},{fmt_},apad=pad_dur={a.gap}[i];"
             f"[1:a:0]{s_chain},{loudnorm_apply(sm)},{fmt_},"
             f"afade=t=in:d={a.fade_in},afade=t=out:st={length - a.fade_out:.3f}:d={a.fade_out}[s];"
             f"[i][s]concat=n=2:v=0:a=1[out]")
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_name(f".{out.stem}.partial.mp3")
    meta = (["-metadata", f"title={a.title}"] if a.title else []) + \
        (["-metadata", f"comment={a.description}"] if a.description else [])
    log("rendering (pass 2)...")
    progress("render", 0)
    r = run_progress(["ffmpeg", "-hide_banner", "-nostats", "-y", "-i", str(intro), *sermon_in,
             "-filter_complex", graph, "-map", "[out]", "-c:a", "libmp3lame", "-b:a", "128k",
             "-ar", "44100", "-ac", "2", "-id3v2_version", "3", *meta,
             "-metadata", f"date={date}", str(tmp)], "render", probe_duration(str(intro)) + a.gap + length)
    if r.returncode:
        tmp.unlink(missing_ok=True)
        die(f"render failed: {r.stderr.strip()[-600:]}", 1)
    os.replace(tmp, out)

    total = probe_duration(str(out))
    progress("verify", 0)
    result = measure_result(out, total)
    log(f"done: {fmt(total)}, {result['integrated_lufs']} LUFS, LRA {result['lra_lu']}, "
        f"peak {result['true_peak_dbtp']} dBTP, {out.stat().st_size / 1e6:.1f} MB, {time.time() - t0:.0f} s")
    sidecar = {
        "title": a.title, "description": a.description, "date": date, "mp3": str(out), "source": a.source,
        "source_start_epoch": start_epoch, "source_duration": round(duration, 3),
        "in": round(t_in, 3), "out": round(t_out, 3), "out_mode": a.t_out, **({"end": end_info} if end_info else {}),
        "intro": str(intro), "intro_seconds": round(probe_duration(str(intro)), 3),
        "fade_in": a.fade_in, "fade_out": a.fade_out, "gap": a.gap,
        "polarity_fixed": {"intro": intro_flip, "sermon": sermon_flip},
        "target": {"integrated_lufs": TARGET_I, "true_peak_dbtp": TARGET_TP},
        "measured_sermon_after_leveller": {k: sm[k] for k in ("input_i", "input_lra", "input_tp")},
        "measured_intro": {k: im[k] for k in ("input_i", "input_lra", "input_tp")},
        "result": {**result, "duration": round(total, 3), "bytes": out.stat().st_size},
        "rendered_at": datetime.now().isoformat(timespec="seconds"),
    }
    progress("verify", 1)
    out.with_suffix(".json").write_text(json.dumps(sidecar, indent=2) + "\n")
    if a.title or a.description:
        out.with_suffix(".txt").write_text("\n\n".join(x for x in (a.title, a.description) if x) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
