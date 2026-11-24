#!/usr/bin/env python3
"""Generate docs/architecture/ from docs/signal-chain.yaml (topology + link_details + node_details)
and docs/mixer-channel-map.yaml (the board).

    docs/architecture/README.md          the overview: components, status, what still needs verifying
    docs/architecture/<sheet>.md         one page per component sheet (booth PC, ATEM, mixer, router, stage)
    docs/architecture/cables/<id>.md     one "cable card" per link
    docs/architecture/img/<sheet>.svg    diagrams (needs Graphviz `dot`; skipped quietly without it)

Usage:
    python3 docs/tools/gen-architecture.py            # write everything
    python3 docs/tools/gen-architecture.py --check    # exit 1 if a text page is stale, 2 if the sources are inconsistent

The sources are the truth; never edit the generated pages. The .svg files are written on a normal run but
are NOT part of --check (Graphviz output can differ between versions).
"""
import shutil
import sys
from pathlib import Path

import yaml

DOCS = Path(__file__).resolve().parent.parent
ROOT = DOCS.parent
OUT = DOCS / "architecture"
SC = DOCS / "signal-chain.yaml"
CM = DOCS / "mixer-channel-map.yaml"

KIND_NAME = {"audio": "sound", "video": "picture", "control": "control", "network": "network", "power": "power"}
NOT_REC = "*not recorded*"


def esc(x):
    return str(x if x is not None else "").replace("|", "\\|").replace("\n", " ")


def load():
    sc = yaml.safe_load(SC.read_text())
    cm = yaml.safe_load(CM.read_text())
    return sc, cm


def check_sources(sc, cm):
    """Return a list of problems that make the generated pages untrustworthy."""
    problems = []
    node_ids = {n["id"] for n in sc["nodes"]}
    link_ids = [l.get("id") for l in sc["links"]]
    if None in link_ids:
        problems.append("a link has no id")
    dup = {i for i in link_ids if link_ids.count(i) > 1}
    if dup:
        problems.append(f"duplicate link ids: {sorted(dup)}")
    for k in sc.get("link_details", {}):
        if k not in link_ids:
            problems.append(f"link_details for unknown link id {k!r}")
    for k in sc.get("node_details", {}):
        if k not in node_ids:
            problems.append(f"node_details for unknown node id {k!r}")
    # every cable on the back of the board must be a link (and vice versa for the ones we model)
    covered = {d.get("board_connection") for d in sc.get("link_details", {}).values() if d.get("board_connection")}
    for key in cm["board_connections"]:
        if key == "no_other_audio":
            continue
        if key not in covered:
            problems.append(f"mixer-channel-map board_connections.{key} has no link with board_connection: {key}")
    for b in covered:
        if b not in cm["board_connections"]:
            problems.append(f"link_details board_connection {b!r} is not in mixer-channel-map board_connections")
    # the dashboard's own structural validator, when importable
    try:
        sys.path.insert(0, str(ROOT / "dashboard" / "backend"))
        from app import signal_chain as sch
        for p in sch.validate(sc):
            problems.append("signal-chain: " + p)
    except Exception:
        pass
    return problems


def build(sc, cm):
    nodes = {n["id"]: n for n in sc["nodes"]}
    groups = {g["id"]: g for g in sc["groups"]}
    sheets = {d["id"]: d for d in sc["diagrams"]}
    ld = sc.get("link_details", {})
    nd = sc.get("node_details", {})
    links = sc["links"]

    def port_label(ref):
        n, _, p = ref.partition(".")
        for pt in nodes[n].get("ports") or []:
            if pt["id"] == p:
                return pt["label"]
        return ""

    def end_text(ref):
        n = ref.partition(".")[0]
        pl = port_label(ref)
        return nodes[n]["label"] + (f" ({pl})" if pl else "")

    def sheet_of(ref):
        return nodes[ref.partition(".")[0]]["group"]

    def card_title(l):
        a, b = l["from"].partition(".")[0], l["to"].partition(".")[0]
        base = f"{nodes[a]['label']} to {nodes[b]['label']}"
        return base + (f" ({l['label']})" if l.get("label") else "")

    pages = {}

    # ---------------- cable cards ----------------
    chan = cm["channels"]
    for l in links:
        lid = l["id"]
        d = ld.get(lid, {})
        a, b = l["from"], l["to"]
        sa, sb = sheet_of(a), sheet_of(b)
        t = []
        w = t.append
        w(f"# Cable: {card_title(l)}\n")
        w("> Generated from `docs/signal-chain.yaml` (link `" + lid + "`). Do not edit; edit the source and regenerate.\n")
        w("| | |")
        w("|---|---|")
        w(f"| From | [{esc(nodes[a.partition('.')[0]]['label'])}](../{sa}.md#{a.partition('.')[0]}), {esc(port_label(a))} |")
        w(f"| To | [{esc(nodes[b.partition('.')[0]]['label'])}](../{sb}.md#{b.partition('.')[0]}), {esc(port_label(b))} |")
        w(f"| Carries | {KIND_NAME.get(l.get('kind'), l.get('kind'))}{' (two-way)' if l.get('direction') == 'two-way' else ''} |")
        w(f"| Status | {'confirmed' if l.get('status', 'confirmed') == 'confirmed' else '**needs verification**'} |")
        w(f"| Connector at the first end | {esc(d.get('connector_a')) or NOT_REC} |")
        w(f"| Connector at the second end | {esc(d.get('connector_b')) or NOT_REC} |")
        w(f"| Cable | {esc(d.get('cable')) or NOT_REC} |")
        w(f"| Verified | {esc(d.get('verified')) or NOT_REC} |")
        w("")
        w("## Why it is there\n")
        w(d.get("why") or "*Not yet written. This cable is shown on the diagram but nobody has recorded what problem it solves.*")
        w("")
        if d.get("planned"):
            w("## Planned change\n")
            w(d["planned"] + "\n")
        bc = d.get("board_connection")
        if bc:
            bcv = cm["board_connections"][bc]
            w("## What the board's own record says\n")
            if isinstance(bcv, list):
                for e in bcv:
                    w(f"- {e}")
            else:
                for k, v in bcv.items():
                    w(f"- **{k.replace('_', ' ')}:** {v}")
            w("")
        # channel rows referenced
        rows = []
        for r in d.get("refs", []):
            if "mixer-channel-map.yaml#channels." in r:
                try:
                    n = int(r.rsplit(".", 1)[1])
                    c = chan[n]
                    rows.append(f"- Channel {n}, label \"{c['label']}\": {c['what']}")
                except (ValueError, KeyError):
                    pass
        if rows:
            w("## Board channels involved\n")
            t.extend(rows)
            w("")
        if d.get("refs"):
            w("## Read more\n")
            for r in d["refs"]:
                w(f"- `{r}`")
            w("")
        pages[f"cables/{lid}.md"] = "\n".join(t)

    # ---------------- component pages ----------------
    def node_cell(n):
        n_d = nd.get(n["id"], {})
        return n_d

    for gid, g in groups.items():
        title = sheets.get(gid, {}).get("title", g["label"])
        t = []
        w = t.append
        w(f"# {title}\n")
        w("> Generated from `docs/signal-chain.yaml`. Do not edit; edit the source and regenerate.\n")
        w(f"![{title}: diagram](img/{gid}.svg)\n")
        w("*(If the diagram is missing, run the generator on a machine with Graphviz, or open the dashboard's Reference Docs page.)*\n")
        w("## Equipment\n")
        w("| Item | Make | Model | Where | Power | Notes |")
        w("|------|------|-------|-------|-------|-------|")
        mine = [n for n in sc["nodes"] if n["group"] == gid]
        for n in mine:
            d = nd.get(n["id"], {})
            w(f"| [{esc(n['label'])}](#{n['id']}) | {esc(d.get('make')) or NOT_REC} | {esc(d.get('model')) or NOT_REC} | "
              f"{esc(d.get('location')) or NOT_REC} | {esc(d.get('power')) or ''} | {esc(d.get('notes') or n.get('note'))} |")
        w("")
        w("## Connections, item by item\n")
        for n in mine:
            w(f'<a id="{n["id"]}"></a>')
            w(f"### {n['label']}\n")
            touching = [l for l in links if n["id"] in (l["from"].partition(".")[0], l["to"].partition(".")[0])]
            if not touching:
                w("No cables recorded.\n")
                continue
            w("| This end | Cable | Other end | Status |")
            w("|----------|-------|-----------|--------|")
            for l in touching:
                mine_end, other = (l["from"], l["to"]) if l["from"].partition(".")[0] == n["id"] else (l["to"], l["from"])
                osheet = sheet_of(other)
                oname = end_text(other)
                loc = "" if osheet == gid else f" (on the {sheets.get(osheet, {}).get('title', osheet)} sheet)"
                w(f"| {esc(port_label(mine_end))} | [{esc(card_title(l))}](cables/{l['id']}.md) | {esc(oname)}{loc} | "
                  f"{'confirmed' if l.get('status', 'confirmed') == 'confirmed' else '**needs verification**'} |")
            w("")
        pages[f"{gid}.md"] = "\n".join(t)

    # ---------------- overview ----------------
    t = []
    w = t.append
    w("# Booth architecture: head to toe\n")
    w("> Generated by `docs/tools/gen-architecture.py` from `docs/signal-chain.yaml` and `docs/mixer-channel-map.yaml`. "
      "Do not edit these pages; edit the sources and regenerate (`--check` tells you if a page is stale).\n")
    w("Scope: the soundbooth itself (decision 2026-11-22). Design: `docs/planning/architecture-docs-design.md`.\n")
    w("## How to read it, from far to near\n")
    w("1. **This page**: the components and what is still unverified.")
    w("2. **A component page** (below): one piece of equipment and the accessories that hang off it, with every cable that leaves it.")
    w("3. **A cable card**: one connection, with its connectors, cable and the reason it exists.")
    w("4. **The board's own map**: `docs/mixer-channel-map.md` (channels, mixes, ear mixes, stage boxes).")
    w("5. **The software side**: `SYSTEM-STATE.md`.\n")
    w("## Components\n")
    w("| Component | Items | Cables | Needs verification |")
    w("|-----------|------:|-------:|-------------------:|")
    for gid, g in groups.items():
        title = sheets.get(gid, {}).get("title", g["label"])
        nn = sum(1 for n in sc["nodes"] if n["group"] == gid)
        ll = [l for l in links if gid in (sheet_of(l["from"]), sheet_of(l["to"]))]
        nv = sum(1 for l in ll if l.get("status") == "needs-verification")
        w(f"| [{title}]({gid}.md) | {nn} | {len(ll)} | {nv} |")
    w("")
    nvl = [l for l in links if l.get("status") == "needs-verification"]
    w("## Cables still to verify\n")
    for l in nvl:
        w(f"- [{card_title(l)}](cables/{l['id']}.md): {end_text(l['from'])} to {end_text(l['to'])}")
    if not nvl:
        w("None.")
    w("")
    planned = [(l, ld[l["id"]]["planned"]) for l in links if ld.get(l["id"], {}).get("planned")]
    w("## Planned changes\n")
    for l, p in planned:
        w(f"- [{card_title(l)}](cables/{l['id']}.md): {p}")
    if not planned:
        w("None recorded.")
    w("")
    nomodel = [n for n in sc["nodes"] if not nd.get(n["id"], {}).get("model") and n.get("group")]
    w("## Equipment with no make or model recorded\n")
    w(", ".join(f"{n['label']}" for n in nomodel) or "None.")
    w("")
    nowhy = [l for l in links if not ld.get(l["id"], {}).get("why") and l.get("kind") != "network"]
    w("## Cables with no \"why\" written yet\n")
    w(f"{len(nowhy)} of {len(links)} (network links are left out). Write them in `link_details` in `docs/signal-chain.yaml`.\n")
    for l in nowhy:
        w(f"- [{card_title(l)}](cables/{l['id']}.md)")
    w("")
    pages["README.md"] = "\n".join(t)
    return pages


def write_svgs(sc):
    if shutil.which("dot") is None:
        return 0
    try:
        sys.path.insert(0, str(ROOT / "dashboard" / "backend"))
        from app import signal_chain as sch
    except Exception:
        return 0
    n = 0
    (OUT / "img").mkdir(parents=True, exist_ok=True)
    for d in sc["diagrams"]:
        try:
            svg = sch.render_svg(project_dir=ROOT, sheet_id=d["id"])
        except Exception:
            continue
        (OUT / "img" / f"{d['id']}.svg").write_text(svg if isinstance(svg, str) else svg.decode())
        n += 1
    return n


def main():
    sc, cm = load()
    problems = check_sources(sc, cm)
    if problems:
        print("SOURCES INCONSISTENT:")
        for p in problems:
            print("  -", p)
        sys.exit(2)
    pages = build(sc, cm)
    if "--check" in sys.argv:
        stale = []
        for rel, text in pages.items():
            f = OUT / rel
            if not f.exists() or f.read_text() != text:
                stale.append(rel)
        existing = {str(p.relative_to(OUT)) for p in OUT.rglob("*.md")} if OUT.exists() else set()
        extra = existing - set(pages)
        if stale or extra:
            print("stale:", sorted(stale), "extra:", sorted(extra))
            sys.exit(1)
        sys.exit(0)
    (OUT / "cables").mkdir(parents=True, exist_ok=True)
    existing = {p for p in OUT.rglob("*.md")}
    for rel, text in pages.items():
        (OUT / rel).write_text(text)
    for p in existing:
        if str(p.relative_to(OUT)) not in pages:
            p.unlink()
    n = write_svgs(sc)
    print(f"wrote {len(pages)} pages and {n} diagrams to {OUT}")


if __name__ == "__main__":
    main()
