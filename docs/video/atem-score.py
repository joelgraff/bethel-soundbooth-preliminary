#!/usr/bin/env python3
"""Rank spellings of a hard word (default "ATEM") by how close the cloned voice's pronunciation comes to the
operator's own. Runs in the clone venv:

    ~/.local/share/soundbooth/clone-venv/bin/python -I atem-score.py OPERATOR_WAV CLIPS_JSON REF_WAV OUT_DIR

CLIPS_JSON: [[start, end], ...] seconds of the operator saying the word mid-sentence in OPERATOR_WAV.
Each candidate spelling is spoken TAKES times in a carrier sentence; Whisper finds the word's timing in each
take; the word is compared with every operator clip by MFCC + dynamic time warping (lower = closer).
Prints a ranking and writes OUT_DIR/<rank>-<spelling>-take<N>.wav for listening. A rough guide for the ear,
not a verdict. Local only; the AI watermark stays on.
"""
import json, re, sys
from pathlib import Path

import librosa
import numpy as np
import torch
import torchaudio as ta
from chatterbox.tts import ChatterboxTTS
from transformers import pipeline

CANDIDATES = ["ATEM", "Eight-em", "Eight-tem", "Eighttem", "Ate-tem", "A-tem", "A tem", "Ay-TEM", "Eh-tem"]
CARRIER = "The {} is the video switcher."
TAKES = 3
SR = 16000


def feats(y):
    m = librosa.feature.mfcc(y=y, sr=SR, n_mfcc=13, n_fft=400, hop_length=160)
    return (m - m.mean(axis=1, keepdims=True)) / (m.std(axis=1, keepdims=True) + 1e-6)


def dist(a, b):
    D, wp = librosa.sequence.dtw(X=a, Y=b, metric="euclidean")
    return float(D[-1, -1] / len(wp))


def main():
    op_wav, clips_json, ref, out = sys.argv[1:5]
    out = Path(out); out.mkdir(parents=True, exist_ok=True)
    y, _ = librosa.load(op_wav, sr=SR)
    op = [feats(y[int(s * SR):int(e * SR)]) for s, e in json.loads(Path(clips_json).read_text())]

    asr = pipeline("automatic-speech-recognition", model="openai/whisper-small.en", device="cpu")
    torch.manual_seed(0)
    model = ChatterboxTTS.from_pretrained(device="cpu")
    model.prepare_conditionals(ref, exaggeration=0.5)
    results = []
    for spell in CANDIDATES:
        for t in range(1, TAKES + 1):
            wav = model.generate(CARRIER.format(spell), exaggeration=0.5, cfg_weight=0.3)
            w16 = librosa.resample(wav.squeeze(0).numpy(), orig_sr=model.sr, target_sr=SR)
            words = asr({"raw": w16, "sampling_rate": SR}, return_timestamps="word")["chunks"]
            # the word sits between "The" and "is"
            try:
                i_is = next(i for i, c in enumerate(words) if re.sub(r"\W", "", c["text"]).lower() == "is")
                s0 = words[0]["timestamp"][1] if i_is > 1 else words[0]["timestamp"][0]
                s1 = words[i_is]["timestamp"][0]
                seg = w16[int(s0 * SR):int(s1 * SR)]
                d = float(np.mean([dist(feats(seg), o) for o in op])) if len(seg) > 1600 else 99.0
            except StopIteration:
                d = 99.0
            heard = " ".join(c["text"].strip() for c in words)
            name = re.sub(r"\W+", "_", spell)
            p = out / f"{name}-take{t}.wav"
            ta.save(str(p), wav, model.sr, encoding="PCM_S", bits_per_sample=16)
            results.append((d, spell, t, heard, p))
            print(f"{d:6.2f}  {spell:12s} take {t}  heard: {heard}", flush=True)
    results.sort(key=lambda r: r[0])
    print("\nRANKING (lower = closer to the operator)")
    by_spell = {}
    for d, spell, t, heard, p in results:
        by_spell.setdefault(spell, []).append(d)
    for spell, ds in sorted(by_spell.items(), key=lambda kv: np.median(kv[1])):
        print(f"  {spell:12s} median {np.median(ds):5.2f}  best {min(ds):5.2f}")
    for rank, (d, spell, t, heard, p) in enumerate(results[:6], 1):
        p.rename(out / f"best{rank}-{p.name}")
    (out / "ranking.json").write_text(json.dumps([[d, s, t, h] for d, s, t, h, _ in results], indent=1))


if __name__ == "__main__":
    sys.exit(main())
