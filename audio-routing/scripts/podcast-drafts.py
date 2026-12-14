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
import time
from datetime import datetime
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
    ap.add_argument("--redo-before", metavar="'YYYY-MM-DD HH:MM'",
                    help="also re-make drafts whose MP3 is older than this (not ones made in the wizard since)")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    preps = []
    for pj in (PODCAST / "prep").glob("*/prep.json"):
        try:
            preps.append((pj.parent.name, json.loads(pj.read_text())))
        except ValueError:
            continue
    redo_before = datetime.strptime(a.redo_before, "%Y-%m-%d %H:%M").timestamp() if a.redo_before else None
    rc = 0
    for pid, p in sorted(preps, key=lambda x: x[1].get("date") or ""):
        date = p.get("date") or ""
        mp3 = PODCAST / date / f"{date} sermon.mp3"
        try:
            by_drafts = json.loads((PODCAST / "prep" / pid / "render.json").read_text()).get("by") == "podcast-drafts.py"
        except (OSError, ValueError):
            by_drafts = False
        # re-make: older than the cutoff, or made by this tool (never a newer one someone made in the wizard)
        stale = redo_before is not None and mp3.exists() and (mp3.stat().st_mtime < redo_before or by_drafts)
        if date < a.since or pid in a.skip or date in a.skip or p.get("status") != "ready" or (mp3.exists() and not stale):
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
        started = time.time()
        r = subprocess.run(["nice", "-n", "10", *cmd])
        if r.returncode == 0:
            # what the wizard opens with (it prefers the last render's choices over the suggestions)
            (PODCAST / "prep" / pid / "render.json").write_text(json.dumps({
                "state": "done", "exit": 0, "started": started, "finished": time.time(), "by": "podcast-drafts.py",
                "choices": {"in": p["suggested_in"], "out": p["suggested_out"], "intro": p["intro"], "fade_in": 1.5,
                            "fade_out": p.get("suggested_fade_out") or 3, "title": title,
                            "description": f"Pastor {p['intro']}\n{CHURCH_LINE}"}}, indent=2) + "\n")
        if r.returncode == 3:
            log("the livestream is live: stopping")
            return 0
        if r.returncode:
            rc = 1
    return rc


if __name__ == "__main__":
    sys.exit(main())
