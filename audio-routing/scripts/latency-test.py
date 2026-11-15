#!/usr/bin/env python3
"""Measure picture latency through the booth: DP-2 (FreeShow Primary) -> ATEM -> capture -> DP-4 (overflow TVs).

  latency-test.py make-video [--out FILE] [--seconds 120]
      Write the test clip (default ~/Videos/latency-test-1080p30.mp4): a frame counter as two rows of
      big black/white blocks (machine-readable; the second row is the bitwise complement, as a check),
      plus big digits for people and a white flash square once a second.

  latency-test.py measure [--samples 20] [--interval 0.7]
      With the clip playing full screen in FreeShow on DP-2 and the ATEM on the input DP-2 feeds
      (Camera 3), take single all-output screenshots (grim, one compositor frame, so both screens are
      the same instant), read the counter on DP-2 and DP-4, and report the median latency.
      Read-only: nothing is started, stopped or moved.

  latency-test.py decode IMAGE [--x X --y Y --w W --h H]
      Read the counter from one image (or a region of it). Used by the tests.

What it does NOT include: the HDMI extender and the TV's own processing after DP-4. For those, film
the overflow TV and the booth's DP-4 preview together with a phone once (each frame of the clip shows
its number), or accept the usual ~1-3 frames for TV processing in its non-game picture mode.
"""
from __future__ import annotations

import argparse
import json
import os
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

FPS = 30
BITS = 14                       # counter wraps after 16384 frames (~9 min at 30 fps)
W, H = 1920, 1080
BAND_Y0, BAND_H = 40, 110       # row 1 (counter) at y 40..150, row 2 (complement) at 160..270
BAND_GAP = 10
MARGIN_X = 60
BLOCK_W = (W - 2 * MARGIN_X) // BITS
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def make_video(out: Path, seconds: int) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    # Each bit block: white if bit set. drawbox with enable= expressions on the frame number n.
    boxes = []
    for i in range(BITS):
        bit = BITS - 1 - i                  # most significant bit on the left
        x = MARGIN_X + i * BLOCK_W + 6
        bw = BLOCK_W - 12
        on = f"mod(floor(n/{1 << bit}),2)"
        boxes.append(f"drawbox=x={x}:y={BAND_Y0}:w={bw}:h={BAND_H}:color=white:t=fill:enable='eq({on},1)'")
        boxes.append(f"drawbox=x={x}:y={BAND_Y0 + BAND_H + BAND_GAP}:w={bw}:h={BAND_H}:color=white:t=fill:enable='eq({on},0)'")
    vf = ",".join([
        *boxes,
        f"drawtext=fontfile={FONT}:text='%{{n}}':fontsize=260:fontcolor=white:x=(w-tw)/2:y=360",
        f"drawtext=fontfile={FONT}:text='%{{pts\\:hms}}':fontsize=90:fontcolor=gray:x=(w-tw)/2:y=700",
        f"drawbox=x=1600:y=820:w=220:h=220:color=white:t=fill:enable='lt(mod(n,{FPS}),3)'",
        "format=yuv420p",
    ])
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
           "-f", "lavfi", "-i", f"color=c=black:s={W}x{H}:r={FPS}:d={seconds}",
           "-f", "lavfi", "-i", f"sine=f=1000:sample_rate=48000:d={seconds},volume=0.0",
           "-vf", vf, "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-g", str(FPS),
           "-c:a", "aac", "-shortest", str(out)]
    subprocess.run(cmd, check=True)
    print(f"wrote {out} ({seconds} s, {W}x{H} @ {FPS} fps)")


def decode(img, box=None):
    """Return the frame counter shown in img (PIL image), or None if unreadable / check fails.
    box = (x, y, w, h) of a 1920x1080 picture inside img (scaled if the region is another size)."""
    x0, y0, bw, bh = box or (0, 0, img.width, img.height)
    sx, sy = bw / W, bh / H
    gray = img.convert("L")

    def lum(cx, cy):
        # mean of a small patch around the block centre
        px = [gray.getpixel((int(x0 + (cx + dx) * sx), int(y0 + (cy + dy) * sy)))
              for dx in (-15, 0, 15) for dy in (-15, 0, 15)]
        return sum(px) / len(px)

    val = 0
    for i in range(BITS):
        cx = MARGIN_X + i * BLOCK_W + BLOCK_W // 2
        a = lum(cx, BAND_Y0 + BAND_H // 2)
        b = lum(cx, BAND_Y0 + BAND_H + BAND_GAP + BAND_H // 2)
        if abs(a - b) < 60:          # a block and its complement must differ clearly
            return None
        val = (val << 1) | (1 if a > b else 0)
    return val


def outputs():
    sock = os.environ.get("SWAYSOCK") or next(iter(sorted(Path(f"/run/user/{os.getuid()}").glob("sway-ipc.*.sock"))), None)
    env = dict(os.environ, SWAYSOCK=str(sock))
    data = json.loads(subprocess.run(["swaymsg", "-t", "get_outputs", "-r"], env=env,
                                     capture_output=True, text=True, check=True).stdout)
    return {o["name"]: o["rect"] for o in data if o.get("active")}, env


def measure(samples: int, interval: float) -> int:
    from PIL import Image
    outs, env = outputs()
    for need in ("DP-2", "DP-4"):
        if need not in outs:
            print(f"{need} is not active; is the ATEM on (DP-2) / the overflow TVs connected (DP-4)?")
            return 2
    # grim takes logical (layout) coordinates; the full grab covers the whole layout from (min x, min y).
    minx = min(r["x"] for r in outs.values())
    miny = min(r["y"] for r in outs.values())
    lat, bad = [], 0
    with tempfile.TemporaryDirectory() as td:
        shot = Path(td) / "all.png"
        for _ in range(samples):
            subprocess.run(["grim", "-t", "png", "-l", "0", str(shot)], env=env, check=True)
            img = Image.open(shot)
            got = {}
            for name in ("DP-2", "DP-4"):
                r = outs[name]
                got[name] = decode(img, (r["x"] - minx, r["y"] - miny, r["width"], r["height"]))
            if got["DP-2"] is None or got["DP-4"] is None:
                bad += 1
            else:
                frames = (got["DP-2"] - got["DP-4"]) % (1 << BITS)
                lat.append(frames)
                print(f"  DP-2 frame {got['DP-2']:5d}   DP-4 frame {got['DP-4']:5d}   -> {frames} frames = {frames * 1000 / FPS:.0f} ms")
            time.sleep(interval)
    if not lat:
        print(f"no readable pairs ({bad} unreadable). Is the clip playing full screen on DP-2 and on ATEM program?")
        return 1
    med = statistics.median(lat)
    print(f"\nDP-2 -> DP-4 latency: median {med:.0f} frames = {med * 1000 / FPS:.0f} ms "
          f"(min {min(lat) * 1000 / FPS:.0f}, max {max(lat) * 1000 / FPS:.0f} ms; {len(lat)} samples, {bad} unreadable)")
    print("Add the extender + TV (not measured here) for the full glass-to-glass figure.")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    mv = sub.add_parser("make-video")
    mv.add_argument("--out", type=Path, default=Path.home() / "Videos" / "latency-test-1080p30.mp4")
    mv.add_argument("--seconds", type=int, default=120)
    ms = sub.add_parser("measure")
    ms.add_argument("--samples", type=int, default=20)
    ms.add_argument("--interval", type=float, default=0.7)
    dc = sub.add_parser("decode")
    dc.add_argument("image", type=Path)
    for k in ("x", "y", "w", "h"):
        dc.add_argument(f"--{k}", type=int)
    a = ap.parse_args()
    if a.cmd == "make-video":
        make_video(a.out, a.seconds)
        return 0
    if a.cmd == "measure":
        return measure(a.samples, a.interval)
    from PIL import Image
    img = Image.open(a.image)
    box = (a.x, a.y, a.w, a.h) if a.w else None
    v = decode(img, box)
    print(v if v is not None else "unreadable")
    return 0 if v is not None else 1


if __name__ == "__main__":
    sys.exit(main())
