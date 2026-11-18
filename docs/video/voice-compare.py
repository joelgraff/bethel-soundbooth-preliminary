#!/usr/bin/env python3
"""Speak voice-calibration-script.md in the cloned voice, for comparison with the operator's own reading.

    voice-compare.py --name baseline                      # as written
    voice-compare.py --name lexicon --lexicon             # with the pronunciation list below
    voice-compare.py --name lex-ex03 --lexicon --exaggeration 0.3 --cfg 0.3
    voice-compare.py --spell-test                         # one sentence, several spellings of "ATEM"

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


def speak(texts, outdir, ref, ex, cfg):
    refkey = hashlib.sha1(Path(ref).read_bytes()).hexdigest()[:10]
    cached = []
    for t in texts:
        key = hashlib.sha1(f"{refkey}|{ex}|{cfg}|{t}".encode()).hexdigest()[:16]
        cached.append(CACHE / f"{key}.wav")
    jobs = [{"text": t, "out": str(c)} for t, c in zip(texts, cached) if not c.exists()]
    if jobs:
        CACHE.mkdir(parents=True, exist_ok=True)
        spec = CACHE / "jobs.json"
        spec.write_text(json.dumps({"ref": str(ref), "exaggeration": ex, "cfg": cfg, "jobs": jobs}))
        subprocess.run([str(CLONE_PY), str(HERE / "clone-tts.py"), str(spec)], check=True)
    outdir.mkdir(parents=True, exist_ok=True)
    outs = []
    for i, c in enumerate(cached, 1):
        o = outdir / f"{i:02d}.wav"
        o.write_bytes(c.read_bytes())
        outs.append(o)
    return outs


def join(wavs, mp3, gap=1.5):
    """Concatenate with silence between, to one mp3 (easy to play on a phone)."""
    inputs, filt = [], []
    for i, w in enumerate(wavs):
        inputs += ["-i", str(w)]
        filt.append(f"[{i}:a]aresample=24000,apad=pad_dur={gap}[a{i}]")
    filt.append("".join(f"[a{i}]" for i in range(len(wavs))) + f"concat=n={len(wavs)}:v=0:a=1[out]")
    subprocess.run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", ";".join(filt),
                    "-map", "[out]", "-c:a", "libmp3lame", "-q:a", "3", str(mp3)], check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", default="baseline")
    ap.add_argument("--lexicon", action="store_true")
    ap.add_argument("--exaggeration", type=float, default=0.5)
    ap.add_argument("--cfg", type=float, default=0.5)
    ap.add_argument("--ref", default=str(REF))
    ap.add_argument("--spell-test", action="store_true")
    a = ap.parse_args()
    if a.spell_test:
        texts = [f"Number {n}. The {s} is the video switcher." for n, s in
                 zip(["one", "two", "three", "four", "five"], ATEM_SPELLINGS)]
        name = "atem-spellings"
    else:
        texts = paragraphs()
        if a.lexicon:
            texts = [apply_lexicon(t) for t in texts]
        name = a.name
    wavs = speak(texts, OUT / name, a.ref, a.exaggeration, a.cfg)
    mp3 = OUT / f"{name}.mp3"
    join(wavs, mp3)
    print(f"wrote {mp3} ({len(wavs)} parts)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
