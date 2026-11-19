#!/usr/bin/env python3
"""Speak voice-calibration-script.md in the cloned voice, for comparison with the operator's own reading.

    voice-compare.py --name baseline                      # as written
    voice-compare.py --name lexicon --lexicon             # with the pronunciation list below
    voice-compare.py --name lex-ex03 --lexicon --exaggeration 0.3 --cfg 0.3
    voice-compare.py --spell-test                         # one sentence, several spellings of "ATEM"
    voice-compare.py --name r2-p7 --ref ~/.local/share/soundbooth/voice-ref/cand-p07.wav --cfg 0.3 \
                     --paras 2,7,9,11,12 --sentences      # one sentence at a time, operator-like pauses

The model takes pacing/intonation only from the first 6 s of the reference (voice timbre from the first 10 s),
so a reference clip should start with natural, expressive speech.

Writes ~/Videos/voice-compare/<name>/NN.wav (one per paragraph) and <name>.mp3 (all paragraphs, 1.5 s apart).
Cached by text + settings + reference, like build-video.py. CPU only, ~30 s per paragraph: weekdays only,
never during a service. The AI watermark (Perth) stays on.
"""
import argparse, hashlib, json, re, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPT = HERE / "voice-calibration-script.md"
CLONE_PY = Path.home() / ".local/share/soundbooth/clone-venv/bin/python"
REF = Path.home() / ".local/share/soundbooth/voice-ref/operator-ref.wav"
OUT = Path.home() / "Videos/voice-compare"
CACHE = Path.home() / ".cache/soundbooth-video/tts-compare"

# Spoken spelling for words the voice gets wrong. Captions/scripts keep the real spelling; only the
# text sent to the voice changes. "ATEM" is always "AY-tem" (long A, stress on the first syllable).
LEXICON = {
    r"\bATEM's\b": "Aytem's",
    r"\bATEM\b": "Aytem",
    r"\bFlexMixes\b": "Flex Mixes",
    r"\bFlexMix\b": "Flex Mix",
    r"\bEarMix\b": "Ear Mix",
    r"\bStudioLive\b": "Studio Live",
}
ATEM_SPELLINGS = ["ATEM", "Aytem", "Ay-tem", "Ate-em", "Eight-em"]


def paragraphs():
    text = SCRIPT.read_text().split("## Script", 1)[1]
    return [m.group(1).strip() for m in re.finditer(r"^\d+\.\s+(.+?)(?=\n\s*\n|\Z)", text, re.M | re.S)]


def apply_lexicon(s):
    for pat, rep in LEXICON.items():
        s = re.sub(pat, rep, s)
    return s


def sentences(par):
    """Split a paragraph into sentences; each keeps its end mark (. ? !)."""
    return [x.strip() for x in re.split(r"(?<=[.?!])\s+", par) if x.strip()]


def pause_after(sentence, comma_style=False):
    return 0.85 if sentence.endswith("?") else 0.7


def speak(texts, outdir, ref, ex, cfg, timbre="", tags=None):
    """tags: optional per-text label (e.g. "take2") so the same text can be spoken several times."""
    tags = tags or [""] * len(texts)
    refkey = hashlib.sha1(Path(ref).read_bytes()).hexdigest()[:10]
    if timbre:
        refkey += "+" + hashlib.sha1(Path(timbre).read_bytes()).hexdigest()[:10]
    cached = []
    for t, tag in zip(texts, tags):
        key = hashlib.sha1(f"{refkey}|{ex}|{cfg}|{t}{'|' + tag if tag else ''}".encode()).hexdigest()[:16]
        cached.append(CACHE / f"{key}.wav")
    jobs = [{"text": t, "out": str(c)} for t, c in zip(texts, cached) if not c.exists()]
    if jobs:
        CACHE.mkdir(parents=True, exist_ok=True)
        spec = CACHE / "jobs.json"
        spec.write_text(json.dumps({"ref": str(ref), "timbre_ref": str(timbre) if timbre else "",
                                    "exaggeration": ex, "cfg": cfg, "jobs": jobs}))
        subprocess.run([str(CLONE_PY), str(HERE / "clone-tts.py"), str(spec)], check=True)
    outdir.mkdir(parents=True, exist_ok=True)
    outs = []
    for i, c in enumerate(cached, 1):
        o = outdir / f"{i:02d}.wav"
        o.write_bytes(c.read_bytes())
        outs.append(o)
    return outs


# The operator's own "ATEM" (calibration reading, mid-sentence) for atem-pick.py.
OPERATOR_WAV = Path.home() / ".local/share/soundbooth/voice-ref/operator-calibration-reading.wav"
OPERATOR_ATEM_CLIPS = [[10.66, 11.16], [55.78, 56.14], [147.74, 148.16]]
# ...and at the end of a sentence (falling intonation sounds different; mid-sentence clips mis-picked, 2026-11-19)
OPERATOR_ATEM_CLIPS_FINAL = [[133.66, 134.25]]


def best_takes(groups):
    """groups: [(list of take wavs, word count, sentence-final?)] -> index of the best take per group."""
    spec = CACHE / "pick.json"
    spec.write_text(json.dumps({"operator_wav": str(OPERATOR_WAV), "clips": OPERATOR_ATEM_CLIPS,
                                "groups": [{"takes": [str(t) for t in g], "count": n,
                                            "clips": OPERATOR_ATEM_CLIPS_FINAL if fin and n == 1 else []}
                                           for g, n, fin in groups]}))
    out = subprocess.run([str(CLONE_PY), "-I", str(HERE / "atem-pick.py"), str(spec)], check=True,
                         capture_output=True, text=True).stdout
    res = json.loads(out.strip().splitlines()[-1])
    for (g, _, _), r in zip(groups, res):
        print(f"atem-pick: take {r['best'] + 1} of {len(g)}  scores {r['scores']}")
    return [r["best"] for r in res]


def join(wavs, out, gap=1.5):
    """Concatenate with silence after each part (gap = seconds, or a list per part). .mp3 or .wav by suffix.
    Leading/trailing silence of each part is trimmed first, so the gaps are the real pauses."""
    gaps = gap if isinstance(gap, list) else [gap] * len(wavs)
    inputs, filt = [], []
    trim = "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse"
    for i, w in enumerate(wavs):
        inputs += ["-i", str(w)]
        filt.append(f"[{i}:a]aresample=24000,{trim},apad=pad_dur={gaps[i]}[a{i}]")
    filt.append("".join(f"[a{i}]" for i in range(len(wavs))) + f"concat=n={len(wavs)}:v=0:a=1[out]")
    codec = ["-c:a", "libmp3lame", "-q:a", "3"] if str(out).endswith(".mp3") else []
    subprocess.run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", ";".join(filt),
                    "-map", "[out]", *codec, str(out)], check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", default="baseline")
    ap.add_argument("--lexicon", action="store_true")
    ap.add_argument("--exaggeration", type=float, default=0.5)
    ap.add_argument("--cfg", type=float, default=0.5)
    ap.add_argument("--ref", default=str(REF))
    ap.add_argument("--spell-test", action="store_true")
    ap.add_argument("--paras", default="", help="comma list of paragraph numbers (default: all)")
    ap.add_argument("--sentences", action="store_true", help="speak sentence by sentence with set pauses")
    ap.add_argument("--atem", default="", help="spelling of ATEM sent to the voice (overrides the lexicon's)")
    ap.add_argument("--timbre-ref", default="", help="clip for the sound of the voice (default: --ref)")
    ap.add_argument("--atem-takes", type=int, default=1,
                    help="speak sentences containing ATEM this many times and keep the closest to the operator's")
    a = ap.parse_args()
    if a.spell_test:
        texts = [f"Number {n}. The {s} is the video switcher." for n, s in
                 zip(["one", "two", "three", "four", "five"], ATEM_SPELLINGS)]
        name = "atem-spellings"
    else:
        nums = [int(x) for x in a.paras.split(",")] if a.paras else list(range(1, len(paragraphs()) + 1))
        texts = [paragraphs()[n - 1] for n in nums]
        if a.lexicon:
            texts = [apply_lexicon(t) for t in texts]
        if a.atem:
            texts = [re.sub(r"\bATEM\b", a.atem, t) for t in texts]
        name = a.name
    if a.sentences and not a.spell_test:
        groups = [sentences(t) for t in texts]
        flat = [x for g in groups for x in g]
        word = a.atem or ("Aytem" if a.lexicon else "ATEM")
        counts = [len(re.findall(rf"\b{re.escape(word)}\b", x)) for x in flat]
        texts_x, tags_x, owner = [], [], []
        for i, (x, n) in enumerate(zip(flat, counts)):
            for t in range(a.atem_takes if n else 1):
                texts_x.append(x); tags_x.append(f"take{t + 1}" if t else ""); owner.append(i)
        allp = speak(texts_x, OUT / name / "takes", a.ref, a.exaggeration, a.cfg, a.timbre_ref, tags_x)
        takes = [[p for p, o in zip(allp, owner) if o == i] for i in range(len(flat))]
        multi = [i for i in range(len(flat)) if len(takes[i]) > 1]
        chosen = {i: 0 for i in range(len(flat))}
        if multi:
            final = [bool(re.search(rf"\b{re.escape(word)}[.?!]$", flat[i].strip())) for i in multi]
            for i, b in zip(multi, best_takes([(takes[i], counts[i], f) for i, f in zip(multi, final)])):
                chosen[i] = b
        (OUT / name / "sentences").mkdir(parents=True, exist_ok=True)
        parts = []
        for i in range(len(flat)):
            dst = OUT / name / "sentences" / f"{i + 1:02d}.wav"
            dst.write_bytes(takes[i][chosen[i]].read_bytes()); parts.append(dst)
        wavs, k = [], 0
        for i, g in enumerate(groups):
            seg = parts[k:k + len(g)]; k += len(g)
            w = OUT / name / f"{nums[i]:02d}.wav"
            join(seg, w, [pause_after(x) for x in g[:-1]] + [0.0])
            wavs.append(w)
    else:
        wavs = speak(texts, OUT / name, a.ref, a.exaggeration, a.cfg, a.timbre_ref)
    mp3 = OUT / f"{name}.mp3"
    join(wavs, mp3)
    print(f"wrote {mp3} ({len(wavs)} parts)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
