#!/usr/bin/env python3
"""Speak lines in a cloned voice with Chatterbox (MIT licence), on the CPU. Called by build-video.py
(--engine clone); runs in its own venv (~/.local/share/soundbooth/clone-venv, Python 3.11 + CPU torch).

    clone-tts.py JOBS.json     JOBS = {"ref": "<reference wav>", "exaggeration": 0.5, "cfg": 0.5,
                                       "timbre_ref": "<optional second wav>",
                                       "jobs": [{"text": "...", "out": "/path/line.wav"}, ...]}

"ref" sets pacing/intonation (the T3 prompt: its first 6 s) and, unless "timbre_ref" is given, also the sound
of the voice (S3Gen: first 10 s). With "timbre_ref", the sound (and the room it was recorded in) comes from
that clip instead: e.g. lively pacing from one recording, clean acoustics from another.

Loads the model once and skips jobs whose output already exists (the caller caches by text + voice).
The reference clip (~10-20 s of clean speech by the person whose voice it is, with their consent) and the
outputs stay on this machine; nothing is sent to a voice service.
"""
import json, sys, time
from pathlib import Path

import torch
import torchaudio as ta
from chatterbox.tts import ChatterboxTTS


def main():
    spec = json.loads(Path(sys.argv[1]).read_text())
    todo = [j for j in spec["jobs"] if not Path(j["out"]).exists()]
    if not todo:
        print("clone-tts: nothing to do (all lines cached)")
        return 0
    torch.set_num_threads(max(1, (torch.get_num_threads() or 6)))
    t0 = time.time()
    model = ChatterboxTTS.from_pretrained(device="cpu")
    if spec.get("timbre_ref"):
        model.prepare_conditionals(spec["timbre_ref"], exaggeration=spec.get("exaggeration", 0.5))
        gen = model.conds.gen
        model.prepare_conditionals(spec["ref"], exaggeration=spec.get("exaggeration", 0.5))
        model.conds.gen = gen
    else:
        model.prepare_conditionals(spec["ref"], exaggeration=spec.get("exaggeration", 0.5))
    print(f"clone-tts: model ready in {time.time() - t0:.0f} s; {len(todo)} lines to speak", flush=True)
    for i, j in enumerate(todo, 1):
        t1 = time.time()
        wav = model.generate(j["text"], exaggeration=spec.get("exaggeration", 0.5), cfg_weight=spec.get("cfg", 0.5))
        out = Path(j["out"]); out.parent.mkdir(parents=True, exist_ok=True)
        tmp = out.with_suffix(".tmp.wav")
        ta.save(str(tmp), wav, model.sr, encoding="PCM_S", bits_per_sample=16)   # 16-bit: wave-module readable
        tmp.rename(out)
        secs = wav.shape[-1] / model.sr
        print(f"clone-tts: {i}/{len(todo)} {secs:.1f} s of speech in {time.time() - t1:.0f} s", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
