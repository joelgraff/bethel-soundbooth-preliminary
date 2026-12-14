#!/usr/bin/env python3
"""Make draft episodes for prepared services that have none yet (back catalog), with the prep job's suggestions.

    podcast-drafts.py [--since YYYY-MM-DD] [--skip DATE ...] [--dry-run]

Same choices the wizard would open with: start/end = suggested_in/suggested_out, intro = the suggestion, title
"Title (Scripture)", description "Pastor <intro name>" + CHURCH_LINE. Days without an intro or title suggestion
are skipped (the wizard needs a person for those). One render at a time via podcast-render.py; never while the
livestream is live (the renderer refuses). Output as the wizard: ~/Recordings/podcast/<date>/<date> sermon.mp3.
"""
import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
PODCAST = Path(os.environ.get("PODCAST_OUT_DIR", HOME / "Recordings/podcast"))
INTRO_DIR = Path(os.environ.get("PODCAST_INTRO_DIR", PODCAST / "intros"))
RENDER = os.environ.get("PODCAST_RENDER_CMD", str(Path(__file__).resolve().parent / "podcast-render.py"))
CHURCH_LINE = "Bethel Church, Dixon, IL"   # as in the published episodes' descriptions


def log(msg):
    print(f"podcast-drafts: {msg}", flush=True)


def intro_path(name):
    for p in INTRO_DIR.glob(f"{name}.*"):
        return p
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", default="2026-07-12")
    ap.add_argument("--skip", nargs="*", default=[], help="dates or prep folder names to leave alone")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    preps = []
    for pj in (PODCAST / "prep").glob("*/prep.json"):
        try:
            preps.append((pj.parent.name, json.loads(pj.read_text())))
        except ValueError:
            continue
    rc = 0
    for pid, p in sorted(preps, key=lambda x: x[1].get("date") or ""):
        date = p.get("date") or ""
        mp3 = PODCAST / date / f"{date} sermon.mp3"
        if date < a.since or pid in a.skip or date in a.skip or p.get("status") != "ready" or mp3.exists():
            continue
        intro = intro_path(p["intro"]) if p.get("intro") else None
        if not intro or not p.get("title"):
            log(f"{date} ({pid}): no intro/title suggestion; open it in the wizard")
            continue
        title = p["title"] + (f" ({p['scripture']})" if p.get("scripture") else "")
        cmd = [RENDER, p["source"], "--in", f"{p['suggested_in']:.2f}", "--out", f"{p['suggested_out']:.2f}",
               "--intro", str(intro), "--title", title, "--description", f"Pastor {p['intro']}\n{CHURCH_LINE}",
               "--fade-out", f"{p.get('suggested_fade_out') or 3:g}", "-o", str(mp3)]
        if p.get("source_start_epoch"):
            cmd += ["--start-epoch", str(p["source_start_epoch"])]
        log(f"{date}: {title} (in {p['suggested_in']:.1f}, out {p['suggested_out']:.1f}, intro {p['intro']})")
        if a.dry_run:
            continue
        r = subprocess.run(["nice", "-n", "10", *cmd])
        if r.returncode == 3:
            log("the livestream is live: stopping")
            return 0
        if r.returncode:
            rc = 1
    return rc


if __name__ == "__main__":
    sys.exit(main())
