#!/usr/bin/env python3
"""Build a phone-friendly listening pack: for each paragraph, the operator's own reading, then each AI version,
each introduced by a short label in the stock Piper voice ("Paragraph seven. You." / "Version B.").

    voice-pack.py OUT.mp3 --paras 2,7,9,11,12 --versions r2-A-oldref r2-B-ref-p02 ...

Reads ~/Videos/voice-compare/operator/NN.wav and ~/Videos/voice-compare/<version>/NN.wav.
"""
import argparse, subprocess, tempfile
from pathlib import Path

HOME = Path.home()
VC = HOME / "Videos/voice-compare"
PIPER = HOME / ".local/share/soundbooth/tts-venv/bin/piper"
VOICE = HOME / ".local/share/soundbooth/tts-voices/en_US-lessac-high.onnx"
NUM = "zero one two three four five six seven eight nine ten eleven twelve thirteen".split()


def label(text, tmp):
    out = Path(tmp) / f"lbl-{abs(hash(text))}.wav"
    if not out.exists():
        subprocess.run([str(PIPER), "-m", str(VOICE), "-f", str(out)], input=text.encode(), check=True,
                       stderr=subprocess.DEVNULL)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--paras", required=True)
    ap.add_argument("--versions", nargs="+", required=True)
    ap.add_argument("--labels", default="", help="letters to announce, e.g. ACFGH (default ABC...)")
    a = ap.parse_args()
    parts, gaps = [], []
    with tempfile.TemporaryDirectory() as tmp:
        for n in [int(x) for x in a.paras.split(",")]:
            parts += [label(f"Paragraph {NUM[n]}. You.", tmp), VC / "operator" / f"{n:02d}.wav"]
            gaps += [0.4, 1.2]
            for i, v in enumerate(a.versions):
                parts += [label(f"Version {(a.labels or 'ABCDEFGH')[i]}.", tmp), VC / v / f"{n:02d}.wav"]
                gaps += [0.4, 1.2]
            gaps[-1] = 2.0
        inputs, filt = [], []
        for i, (p, g) in enumerate(zip(parts, gaps)):
            inputs += ["-i", str(p)]
            filt.append(f"[{i}:a]aresample=24000,aformat=channel_layouts=mono,loudnorm=I=-18:TP=-2,apad=pad_dur={g}[a{i}]")
        filt.append("".join(f"[a{i}]" for i in range(len(parts))) + f"concat=n={len(parts)}:v=0:a=1[out]")
        subprocess.run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", ";".join(filt), "-map", "[out]",
                        "-c:a", "libmp3lame", "-q:a", "3", a.out], check=True)
    print("wrote", a.out)


if __name__ == "__main__":
    main()
