#!/usr/bin/env python3
"""Pick, among several takes of the same sentence, the one whose hard word (default "ATEM") sounds most like the
operator's own. Runs in the clone venv (librosa):

    ~/.local/share/soundbooth/clone-venv/bin/python -I atem-pick.py SPEC.json

SPEC = {"operator_wav": "...", "clips": [[start, end], ...],      # the operator saying the word, in seconds
        "groups": [{"takes": ["a.wav", "b.wav", ...], "count": 1, "clips": [...]}, ...]}
        # count = times the word occurs; optional per-group "clips" override (e.g. sentence-final word:
        # compare with the operator's sentence-final one; intonation differs)
Prints JSON: [{"best": index, "scores": [...]}, ...] (lower score = closer).

Method: MFCC (13, per-take normalised) + subsequence DTW of each operator clip against the whole take; the best
`count` non-overlapping matches are averaged. No speech recognition, so a garbled word can't hide behind a
transcript. A guide, not a verdict: the operator's ear decides.
"""
import json, sys
from pathlib import Path

import librosa
import numpy as np

SR = 16000


def feats(y):
    m = librosa.feature.mfcc(y=y, sr=SR, n_mfcc=13, n_fft=400, hop_length=160)
    return (m - m.mean(axis=1, keepdims=True)) / (m.std(axis=1, keepdims=True) + 1e-6)


def score(take, queries, count):
    y, _ = librosa.load(take, sr=SR)
    Y = feats(y)
    per_query = []
    for q in queries:
        D, _ = librosa.sequence.dtw(X=q, Y=Y, subseq=True, metric="euclidean")
        cost = D[-1, :] / q.shape[1]
        found = []
        c = cost.copy()
        for _ in range(count):
            j = int(np.argmin(c))
            if not np.isfinite(c[j]):
                break
            found.append(float(c[j]))
            lo, hi = max(0, j - int(1.5 * q.shape[1])), min(len(c), j + int(1.5 * q.shape[1]))
            c[lo:hi] = np.inf
        per_query.append(np.mean(found) if found else 99.0)
    return float(np.mean(per_query))


def main():
    spec = json.loads(Path(sys.argv[1]).read_text())
    y, _ = librosa.load(spec["operator_wav"], sr=SR)
    q_of = lambda clips: [feats(y[int(s * SR):int(e * SR)]) for s, e in clips]
    default = q_of(spec["clips"])
    out = []
    for g in spec["groups"]:
        queries = q_of(g["clips"]) if g.get("clips") else default
        sc = [score(t, queries, g.get("count", 1)) for t in g["takes"]]
        out.append({"best": int(np.argmin(sc)), "scores": [round(x, 3) for x in sc]})
    print(json.dumps(out))


if __name__ == "__main__":
    sys.exit(main())
