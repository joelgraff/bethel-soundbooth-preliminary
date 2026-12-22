#!/usr/bin/env python3
"""podcast-prep-test.py — sermon podcast Phase 2: slide listener, PDF grab, prep job.

Hermetic: a fake FreeShow RemoteShow server (socket.io long-polling) on a free localhost port, a fake USB
stick + recently-used list, synthetic audio, a fake whisper that returns canned words, fake systemctl /
journalctl. Never touches FreeShow, real recordings or services.
"""
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPTS = HERE.parent / "scripts"
W = Path(tempfile.mkdtemp())
FAILED = 0


def check(name, ok):
    global FAILED
    print(f"  {'ok  ' if ok else 'FAIL'} - {name}")
    FAILED += 0 if ok else 1


def env(**kw):
    e = dict(os.environ)
    e.update({k: str(v) for k, v in kw.items()})
    e["PATH"] = f"{W / 'bin'}:{e['PATH']}"
    return e


(W / "bin").mkdir()
(W / "bin/systemctl").write_text('#!/bin/bash\necho "${FAKE_RELAY_STATE:-inactive}"\n')
(W / "bin/journalctl").write_text("#!/bin/bash\nexit 0\n")
for f in (W / "bin").iterdir():
    f.chmod(0o755)

# ---- 1. slide listener against a fake RemoteShow -------------------------------------------------------
print("== slide listener (fake FreeShow RemoteShow)")
SHOW = {"id": "abc123", "name": "Sermon 2030-01-06", "category": "converted"}
state = {"handshakes": 0, "pins": [], "ids": [], "queue": [], "wrong_once": True}


def pkt(channel, data):
    return "42" + json.dumps(["REMOTE", {"channel": channel, "data": data}])


class Fake(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, body):
        b = body.encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def do_GET(self):
        if "sid=" not in self.path:
            state["handshakes"] += 1
            return self._send('0{"sid":"s%d","upgrades":[],"pingInterval":25000,"pingTimeout":20000}' % state["handshakes"])
        for _ in range(20):
            if state["queue"]:
                return self._send("\x1e".join(state["queue"].pop(0)))
            time.sleep(0.05)
        self._send("6")  # noop

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
        if body == "40":   # namespace connect: real socket.io acks with this client's socket id
            state["queue"].append(['40{"sid":"n%d"}' % state["handshakes"]])
        elif body.startswith("42"):
            msg = json.loads(body[2:])[1]
            if msg.get("channel") == "ACCESS":
                state["pins"].append(msg.get("data"))
                state["ids"].append(msg.get("id"))
                if state["wrong_once"]:
                    state["wrong_once"] = False
                    state["queue"].append([pkt("ERROR", "wrongPass")])
                else:
                    state["queue"] += [
                        [pkt("PROJECT", "proj1"), pkt("OUT", {"slide": None, "layout": None})],
                        ["2"],
                        [pkt("OUT", {"slide": 0, "layout": "L", "show": SHOW})],
                        [pkt("OUT", {"slide": 0, "layout": "L", "show": SHOW})],   # repeat: not logged again
                        [pkt("OUT", {"slide": 1, "layout": "L", "show": SHOW})],
                        [pkt("OUT", {"slide": None, "layout": None})],
                    ]
        self._send("ok")


sock = socket.socket()
sock.bind(("127.0.0.1", 0))
port = sock.getsockname()[1]
sock.close()
srv = ThreadingHTTPServer(("127.0.0.1", port), Fake)
srv.handle_error = lambda *a: None   # the listener is killed mid-poll at the end: not an error
threading.Thread(target=srv.serve_forever, daemon=True).start()
(W / "fs").mkdir()
(W / "fs/settings.json").write_text(json.dumps({"serverData": {"remote": {"password": "4321"}}}))
st = W / "state"
p = subprocess.Popen([sys.executable, "-I", str(SCRIPTS / "podcast-slide-listener.py")],
                     env=env(PODCAST_FREESHOW_URL=f"http://127.0.0.1:{port}",
                             PODCAST_FREESHOW_SETTINGS=W / "fs/settings.json", PODCAST_STATE_DIR=st),
                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
time.sleep(6)
p.terminate()
out = p.communicate(timeout=5)[0]
srv.shutdown()
rows = [json.loads(l) for f in sorted((st / "slides").glob("*.jsonl")) for l in f.read_text().splitlines()]
outs = [r for r in rows if "slide" in r]
check("sends the PIN from FreeShow's settings", state["pins"][:1] == ["4321"])
check("PIN message carries this client's socket id (else FreeShow hides projects from phones)",
      state["ids"][:1] == ["n1"])
check("reconnects after a rejected PIN", state["handshakes"] >= 2 and "wrongPass" in out)
check("logs the project id", any(r.get("project") == "proj1" for r in rows))
check("logs each change once: clear, slide 0, slide 1, clear",
      [(r["show"], r["slide"]) for r in outs] == [(None, None), ("abc123", 0), ("abc123", 1), (None, None)])
check("records show name + category", outs[1].get("name") == SHOW["name"] and outs[1].get("category") == "converted")

# ---- 2. PDF grab ---------------------------------------------------------------------------------------
print("== PDF grab")
imports, stick, dest = W / "imports", W / "stick", W / "pdfs"
for d in (imports / "Sermon 2030-01-06", imports / "Sermon 2030-01-13", stick):
    d.mkdir(parents=True)
(stick / "Sermon 2030-01-06.pdf").write_bytes(b"%PDF-1.4 fake")
(W / "recent.xbel").write_text(
    '<?xml version="1.0"?><xbel><bookmark href="file://%s/Sermon%%202030-01-06.pdf" modified="2030-01-02T10:00:00Z"/></xbel>'
    % stick)
genv = env(PODCAST_FREESHOW_IMPORTS=imports, PODCAST_PDF_DIR=dest, PODCAST_RECENT_XBEL=W / "recent.xbel",
           PODCAST_PDF_SEARCH=str(W / "nowhere"))
g1 = subprocess.run(["bash", str(SCRIPTS / "podcast-pdf-grab.sh")], env=genv, capture_output=True, text=True).stdout
check("copies the PDF found through the recently-used list", (dest / "Sermon 2030-01-06.pdf").read_bytes() == b"%PDF-1.4 fake")
check("says so when a PDF is not reachable (no file made)",
      "Sermon 2030-01-13.pdf not found" in g1 and not (dest / "Sermon 2030-01-13.pdf").exists())
g2 = subprocess.run(["bash", str(SCRIPTS / "podcast-pdf-grab.sh")], env=genv, capture_output=True, text=True).stdout
check("second run copies nothing again", "copied" not in g2)

# ---- 3. prep job ---------------------------------------------------------------------------------------
print("== prep (synthetic recording, fake whisper)")
rec = W / "rec"
rec.mkdir()
src = rec / "stream-audio-2030-01-06_0923.flac"
# song 0-60, silence 60-62, speech 62-700, closing music 700-710, room noise 710-840 (= 130 s tail)
subprocess.run(["ffmpeg", "-v", "error", "-filter_complex",
                "anoisesrc=d=60:c=pink:a=0.15:r=16000[a];anullsrc=r=16000:cl=mono,atrim=0:2[b];"
                "aevalsrc='0.03*sin(2*PI*220*t)*lt(mod(t\\,0.6)\\,0.4)':s=16000:d=638[c];"
                "anoisesrc=d=10:c=pink:a=0.1:r=16000[d];anoisesrc=d=130:c=pink:a=0.003:r=16000[e];"
                "[a][b][c][d][e]concat=n=5:v=0:a=1,aformat=channel_layouts=stereo", "-c:a", "flac", str(src)],
               check=True)
START = 1893918180.0  # 2030-01-06 09:23 local-ish; only used for the date and slide times
day = time.strftime("%m/%d/%y", time.localtime(START))
fsdocs, fscfg = W / "fsdocs", W / "fscfg"
(fsdocs / "Config").mkdir(parents=True)
fscfg.mkdir()
(fsdocs / "Config/projects.json").write_text(json.dumps({"projects": {"p1": {"name": day, "shows": [
    {"id": "ann"}, {"id": "song1"}, {"id": "abc123"}, {"id": "song2"}]}}}))
(fscfg / "shows.json").write_text(json.dumps({"ann": {"name": "Announcements", "category": "converted"},
                                              "song1": {"name": "Song", "category": "song"},
                                              "abc123": SHOW, "song2": {"name": "Closing", "category": "song"}}))
# A real one-page text PDF (pdftotext reads it): title, scripture, pew Bible line.
lines = ["Series Name: Part Two", "John 3:16-18", "Pg 100 in pew Bible"]
stream = "BT /F1 24 Tf 50 300 Td " + " ".join(f"({l}) Tj 0 -40 Td" for l in lines) + " ET"
objs = ["<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 600 400] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
        f"<< /Length {len(stream)} >>\nstream\n{stream}\nendstream",
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"]
pdf, offs = "%PDF-1.4\n", []
for i, o in enumerate(objs, 1):
    offs.append(len(pdf))
    pdf += f"{i} 0 obj\n{o}\nendobj\n"
xref = len(pdf)
pdf += f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n" + "".join(f"{o:010d} 00000 n \n" for o in offs)
pdf += f"trailer\n<< /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n"
pdfs = W / "podcast/pdfs"
pdfs.mkdir(parents=True)
(pdfs / f"{SHOW['name']}.pdf").write_text(pdf)
intros = W / "intros"
intros.mkdir()
for n in ("Ann Example", "Bob Example"):
    subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "sine=d=1", str(intros / f"{n}.mp3")], check=True)
# Fake whisper: words relative to the window it is given. Hand-over at window offset HO.
HO = 200.0
fake = W / "bin/fake-whisper"
fake.write_text(f"""#!/usr/bin/env python3
import json, sys
a = sys.argv; of = a[a.index("-of") + 1]
words = []
t = 0.0
for w in "Lord we pray for Pastor Ann and the message this morning amen".split():
    words.append((t, t + 0.3, w)); t += 0.5
t = {HO}
for w in "Thank you Pastor Bob for that prayer turn with me to John chapter three".split():
    words.append((t, t + 0.3, w)); t += 0.5
while t < {HO} + 300:
    words.append((t, t + 0.3, "word")); t += 0.5
json.dump({{"transcription": [{{"text": " " + w, "offsets": {{"from": int(s * 1000), "to": int(e * 1000)}}}}
                              for s, e, w in words]}}, open(of + ".json", "w"))
""")
fake.chmod(0o755)
penv = env(PODCAST_RECORDINGS_DIR=rec, PODCAST_OUT_DIR=W / "podcast", PODCAST_STATE_DIR=W / "pstate",
           PODCAST_FREESHOW_DOCS=fsdocs, PODCAST_FREESHOW_CONFIG=fscfg, PODCAST_WHISPER_CMD=fake,
           PODCAST_INTRO_DIR=intros, PODCAST_FREESHOW_IMPORTS=W / "none", PODCAST_RECENT_XBEL=W / "none")


def run_prep(*args, **kw):
    return subprocess.run([sys.executable, "-I", str(SCRIPTS / "podcast-prep.py"), str(src),
                           "--start-epoch", str(START), *args], env={**penv, **kw}, capture_output=True, text=True)


r = run_prep()
pj = W / "podcast/prep" / src.stem / "prep.json"
d = json.loads(pj.read_text()) if pj.is_file() else {}
tr = json.loads((W / "podcast/prep" / src.stem / "transcript.json").read_text()) if d.get("transcript") else {}
w0 = tr.get("window", [0])[0]
onset = w0 + HO
check("prep succeeds and is ready", r.returncode == 0 and d.get("status") == "ready")
if r.returncode:
    print(r.stdout[-800:], r.stderr[-800:])
check("finds the sermon show in the day's project (last imported PDF)", d.get("sermon_show", {}).get("id") == "abc123")
check(f"title + scripture from page 1 (got {d.get('title')!r} / {d.get('scripture')!r})",
      d.get("title") == "Series Name: Part Two" and d.get("scripture") == "John 3:16-18")
check(f"no slide log: speech region found near 62 s (got {d.get('evidence', {}).get('speech_region')})",
      d.get("evidence", {}).get("speech_region") in (60, 90))
check(f"start = just before the hand-over word (in {d.get('suggested_in')}, word {onset})",
      d.get("suggested_in") is not None and onset - 1.6 <= d["suggested_in"] <= onset - 0.1)
check(f"end snapped to where the closing music stops (got {d.get('suggested_out')})",
      d.get("suggested_out") is not None and 708 <= d["suggested_out"] <= 712)
check(f"intro suggested from 'pray for Pastor Ann and the message' (got {d.get('intro')})", d.get("intro") == "Ann Example")
check("flags say: check by ear (no slide log)", any("no slide log" in f for f in d.get("flags", [])))
wf = json.loads((W / "podcast/prep" / src.stem / "waveform.json").read_text())
check(f"waveform: 20 peaks/s ({len(wf['peaks'])} for 840 s)", abs(len(wf["peaks"]) - 840 * 20) <= 20 and max(wf["peaks"]) <= 1)

# With a slide log: the first sermon slide anchors the start.
(W / "pstate/slides").mkdir(parents=True)
logday = time.strftime("%Y-%m-%d", time.localtime(START))
(W / "pstate/slides" / f"{logday}.jsonl").write_text(
    json.dumps({"t": START + 30, "show": "ann", "slide": 0}) + "\n" +
    json.dumps({"t": START + onset + 20, "show": "abc123", "slide": 0}) + "\n")
r = run_prep("--force")
d = json.loads(pj.read_text())
check(f"slide log used: reason mentions the slide ({d.get('in_reason')})", "slide" in (d.get("in_reason") or ""))
check(f"slide anchor still lands on the hand-over (in {d.get('suggested_in')})", onset - 1.6 <= d["suggested_in"] <= onset - 0.1)
check("slide time recorded as evidence", abs((d["evidence"]["slide"] or 0) - (onset + 20)) < 0.01)
check("--force reuses the earlier transcript (no second whisper run)", "reusing the earlier transcript" in r.stdout + r.stderr)

# No PDF (older weeks): the title typed into titles.json is used.
(W / "podcast/titles.json").write_text(json.dumps({logday: {"title": "Typed Title", "scripture": "Ruth 1:1-7"}}))
r = run_prep("--label", "typed", "--no-transcript", PODCAST_FREESHOW_DOCS=str(W / "none"))
d2 = json.loads((W / "podcast/prep/typed/prep.json").read_text())
check(f"no PDF: title from titles.json (got {d2.get('title')!r})",
      d2.get("title") == "Typed Title" and d2.get("scripture") == "Ruth 1:1-7"
      and not any("type the title" in f for f in d2.get("flags", [])))

(W / "podcast/titles.json").write_text(json.dumps({logday: {"title": "Typed Title", "intro": "Bob Example"}}))
r = run_prep("--label", "typed-intro")
d2 = json.loads((W / "podcast/prep/typed-intro/prep.json").read_text())
check(f"typed intro in titles.json beats the transcript cue (got {d2.get('intro')!r})", d2.get("intro") == "Bob Example")
(W / "podcast/titles.json").unlink()
shutil.rmtree(W / "podcast/prep/typed-intro")  # keep the drafts check below to one prepared day

r = run_prep("--force", FAKE_RELAY_STATE="active")
check("refuses while the livestream is live (exit 3)", r.returncode == 3)

print("== ATEM file listing")
import importlib.util
_s = importlib.util.spec_from_file_location("pp", SCRIPTS / "podcast-prep.py")
pp = importlib.util.module_from_spec(_s)
_s.loader.exec_module(pp)
pp.R.list_intros = lambda: [Path("Ann Example.mp3"), Path("Bob Example.mp3")]
_w = [[i, i + 0.4, w] for i, w in enumerate("speak through bob as he has prepared for today's sermon amen".split())]
check(f"intro from 'speak through Bob as he has prepared' (got {pp.suggest_intro(_w, 20)[0]!r})",
      pp.suggest_intro(_w, 20)[0] == "Bob Example")
_w = [[i, i + 0.4, w] for i, w in enumerate("amen thank you, ann, for the prayer. we are finishing the book".split())]
check(f"intro from 'Thank you, Ann, for the prayer' = the other one (got {pp.suggest_intro(_w, 1)[0]!r})",
      pp.suggest_intro(_w, 1)[0] == "Bob Example")
check(f"'thank you, Ann' timed just before the start still counts (got {pp.suggest_intro(_w, 2.5)[0]!r})",
      pp.suggest_intro(_w, 2.5)[0] == "Bob Example")
_w = [[i, i + 0.4, w] for i, w in enumerate("so as we hear from pastor ann now we pray that you'd guide his words as he brings our message amen".split())]
check("'Thank you, Rob. Appreciate that prayer' is the prayer-thanks cue",
      bool(pp.PRAYER_THANKS.match("thank you rob appreciate that prayer this morning leading us in that")))
check(f"intro from 'as we hear from Pastor Ann now' (got {pp.suggest_intro(_w, 30)[0]!r})", pp.suggest_intro(_w, 30)[0] == "Ann Example")
_w = [[0, 1, "go"], [1, 2, "in"], [2, 3, "peace."], [5, 600, "(people"], [600, 1200, "chattering)"]]
check(f"recorder left running: end at the last words (got {pp.chatter_tail(_w, 1200)})", pp.chatter_tail(_w, 1200) == 3)
_w2 = _w + [[1200, 1205, "."], [1205, 1210, "."]]
check(f"whisper's '.' over silence is not a word (got {pp.chatter_tail(_w2, 1210)})", pp.chatter_tail(_w2, 1210) == 3)
check("short chatter after the last words: no change", pp.chatter_tail(_w[:3], 60) is None)
check("no words after the last ones (music), no chatter label: no change", pp.chatter_tail(_w[:3], 1200) is None)
_tj = W / "short-transcript.json"
_tj.write_text(json.dumps({"window": [10, 100], "model": pp.WHISPER_MODEL, "words": [[20, 21, "a"], [90, 91, "b"]]}))
_real_tr, pp.transcribe = pp.transcribe, lambda src, w0, w1, wd, labels=False: [[w0 + 1, w0 + 2, "c"]]
_got = pp.saved_words(_tj, 10, 160, "src", W)
pp.transcribe = _real_tr
check(f"earlier transcript that stopped short: reused + only the rest transcribed (got {_got})",
      [w[2] for w in _got] == ["a", "b", "c"] and _got[-1][0] == 101)
L = ("-rw-rw-rw- 1 root root 5779749860 Nov 26 01:04 Service 2026-11-25 01.mp4\n"
     "-rw-rw-rw- 1 root root       4096 Nov 26 01:04 ._Service 2026-11-25 01.mp4\n"
     "-rw-rw-rw- 1 root root  182570648 Nov 26 01:06 Service 2026-11-25 02.mp4\n")
check("picks the largest part of the day, skips macOS ._ files",
      pp.atem_pick(L, "2026-11-25") == (5779749860, "Service 2026-11-25 01.mp4") and pp.atem_pick(L, "2026-11-26") is None)

print("== sermon start cue")
ws, t = [], 0.0
for x in "Lord bless this time in Jesus name Amen. Thank you, Matt, for that prayer this morning. Turn".split():
    ws.append([t, t + 0.4, x]); t += 0.4  # no pause at all, as whisper often reports it
while t < 1200:
    ws.append([t, t + 0.3, "word"]); t += 0.5
i, why = pp.choose_start(ws, None, 0)
check(f"'Thank you, <name>, for that prayer' found with no pause before it ({ws[i][2]!r}: {why})",
      ws[i][2] == "Thank" and ws[i - 1][2] == "Amen.")
check("not matched near the end (closing thanks)", pp.prayer_thanks(ws[:20]) == [])
# Applause after the closing song: song -15 dB to 100 s, applause -16 to 106 s, then chatter -30 dB.
pk = []
for k in range(160):
    pk += [-15.0 if k < 100 else -16.0 if k < 106 else -30.0] * pp.PEAKS_PER_SEC
_real = pp.transcribe
pp.transcribe = lambda *a, **kw: [[90.0, 99.0, "(upbeat music)"], [100.5, 103.0, "(audience applauding)"],
                                  [120.0, 125.0, "(audience chattering)"]]
clap = pp.applause_end("x", 100.0, 160.0, pk, W)
pp.transcribe = lambda *a, **kw: [[90.0, 99.0, "(upbeat music)"]]
none = pp.applause_end("x", 100.0, 160.0, pk, W)
pp.transcribe = _real
check(f"applause found after the song and ends where it falls to the chatter ({clap})",
      clap is not None and 100 <= clap[0] <= 101 and clap[1] == 106.0 and none is None)
lv = [-90.0] * 100 + [-30.0] * 50   # 100 ms frames: mic down for 10 s, then talking
check("start in silence moves to where talking begins", pp.speech_onset(lv, 3.0) == 10.0)
check("start already in talking stays", pp.speech_onset(lv, 11.0) is None)

check("lists the service days, skips ._ files",
      pp.atem_dates(L + "-rw-rw-rw- 1 root root 9 Aug  9 10:48 Service 2026-08-09 01.mp4\n") == ["2026-11-25"])
# Real names on the ATEM disk (2026-12-13 listing): typed dates, 'Untitled NN' dated by the UTC file time
L2 = ("-rw-rw-rw- 1 root root 3138581860 Apr 26  2026 04-26-26.mp4\n"
      "-rw-rw-rw- 1 root root 4479247848 Jun 21 16:05 06-21-2026.mp4\n"
      "-rw-rw-rw- 1 root root   17207624 Jul 19 15:54 Untitled 13.mp4\n"
      "-rw-rw-rw- 1 root root 2538018628 Aug 23 15:43 Untitled 15.mp4\n"
      "-rw-rw-rw- 1 root root 2768033936 Oct  4 15:44 Untitled 20.mp4\n"
      "-rw-rw-rw- 1 root root       4096 Oct  4 15:44 ._Untitled 20.mp4\n")
got = [(d, n) for d, s, n in pp.atem_files(L2, now=pp.datetime(2026, 12, 13, 19, 0))]
check(f"typed and 'Untitled' names dated; tiny clips skipped ({got})",
      got == [("2026-04-26", "04-26-26.mp4"), ("2026-06-21", "06-21-2026.mp4"), ("2026-08-23", "Untitled 15.mp4"),
              ("2026-10-04", "Untitled 20.mp4")])

print("== import folder (downloaded services)")
(W / "podcast/import").mkdir(parents=True, exist_ok=True)
shutil.copy(src, W / "podcast/import/Sunday Service 2030-02-03.flac")
(W / "podcast/import/2030-02-10 notes.txt").write_text("x")
_old = time.time() - 600
os.utime(W / "podcast/import/Sunday Service 2030-02-03.flac", (_old, _old))
r = run_prep("--auto")
pji = W / "podcast/prep/import-2030-02-03/prep.json"
di = json.loads(pji.read_text()) if pji.exists() else {}
check(f"file with a date in the import folder prepared as import-<date> (status {di.get('status')}, date {di.get('date')})",
      di.get("status") == "ready" and di.get("date") == "2030-02-03")
check("non-audio file in the import folder ignored", not (W / "podcast/prep/import-2030-02-10").exists())
shutil.rmtree(W / "podcast/prep/import-2030-02-03")  # keep the drafts check below to one prepared day
shutil.rmtree(W / "podcast/import")

print("== drafts (back catalog)")
fr = W / "bin/fake-render"
fr.write_text("#!/bin/bash\nprintf '%s\\n' \"$@\" > \"$(dirname \"$0\")/render-args\"\n"
              "o=\"${@: -1}\"; while [[ $# -gt 0 ]]; do [[ $1 == -o ]] && o=$2; shift; done\n"
              "mkdir -p \"$(dirname \"$o\")\"; echo x > \"$o\"\n")
fr.chmod(0o755)
denv = {**penv, "PODCAST_RENDER_CMD": str(fr)}
r = subprocess.run([sys.executable, "-I", str(SCRIPTS / "podcast-drafts.py"), "--since", "2000-01-01"],
                   env=denv, capture_output=True, text=True)
args = (W / "bin/render-args").read_text().splitlines() if (W / "bin/render-args").exists() else []
check(f"draft rendered with the suggestions ({r.stdout.strip()[-120:]})",
      r.returncode == 0 and "--intro" in args and args[args.index("--title") + 1].endswith("(John 3:16-18)")
      and args[args.index("--description") + 1] == "Pastor Ann Example")  # (its 2nd line is the church)
r2 = subprocess.run([sys.executable, "-I", str(SCRIPTS / "podcast-drafts.py"), "--since", "2000-01-01"],
                    env=denv, capture_output=True, text=True)
check("second run: episode exists, nothing redone", "Series" not in r2.stdout and r2.returncode == 0)

shutil.rmtree(W, ignore_errors=True)
print()
if FAILED:
    print(f"{FAILED} check(s) failed")
    sys.exit(1)
print("all passed")
