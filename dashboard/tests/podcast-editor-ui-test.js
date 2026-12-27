#!/usr/bin/env node
// Behaviour test for the sermon podcast editor (backend/static/widget-podcast.html + js/widget-podcast.js):
// the Start / End zoom panes can be panned, zoomed and brought back to the marker without moving the marker,
// the transcript follows the visible part, and playback can be stopped from either pane.
// Runs the real page in headless Chromium against the real static files, with every /api call stubbed
// (nothing is written anywhere). Needs Playwright: NODE_PATH=$HOME/node_modules (skips, exit 0, without it).
// exit 0 = pass.
const fs = require("fs");
const path = require("path");

let chromium;
try { ({ chromium } = require("playwright")); } catch (e) {
  console.log("SKIP: playwright not installed (NODE_PATH=$HOME/node_modules)"); process.exit(0);
}

const STATIC = path.join(__dirname, "../backend/static");
const DURATION = 600, IN = 60, OUT = 540;
let failed = 0;
const check = (label, cond, extra = "") => { console.log((cond ? "  ok   - " : "  FAIL - ") + label + (cond ? "" : ` ${extra}`)); if (!cond) failed++; };

// 600 s of 8 kHz 8-bit mono silence: enough for the player to really play and pause
function silentWav(sec) {
  const rate = 8000, n = rate * sec, b = Buffer.alloc(44 + n, 128);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate, 28);
  b.writeUInt16LE(1, 32); b.writeUInt16LE(8, 34); b.write("data", 36); b.writeUInt32LE(n, 40);
  return b;
}
const WAV = silentWav(DURATION);
const MIME = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".svg": "image/svg+xml", ".png": "image/png" };

(async () => {
  const browser = await chromium.launch({ args: ["--autoplay-policy=no-user-gesture-required"] });
  const page = await browser.newPage({ viewport: { width: 1500, height: 1300 } });
  page.on("pageerror", (e) => { console.log("  page error:", e.message); failed++; });

  const peaks = Array.from({ length: DURATION * 20 }, (_, i) => 0.1 + 0.6 * Math.abs(Math.sin(i / 40)));
  const words = [];
  for (let t = 250; t < 330; t++) words.push([t, t + 0.5, `w${t}`]);          // words around 300 s
  for (let t = 520; t < 560; t++) words.push([t, t + 0.5, `e${t}`]);          // and around the end marker
  const prep = { id: "t1", status: "ready", date: "2026-12-20", duration: DURATION, suggested_in: IN, suggested_out: OUT,
                 evidence: {}, flags: [], in_reason: "test", out_reason: "test", intro: "", title: "Test" };

  await page.route("http://booth.test/**", async (route) => {
    const url = new URL(route.request().url());
    const p = url.pathname;
    if (p === "/api/podcast/recordings") return route.fulfill({ json: { recordings: [{ id: "t1", date: "2026-12-20", status: "ready", episode: false }] } });
    if (p === "/api/podcast/t1") return route.fulfill({ json: { prep, waveform: { peaks, peaks_per_sec: 20, duration: DURATION }, intros: ["A"], render: null, episode: null } });
    if (p === "/api/podcast/t1/transcript") return route.fulfill({ json: { words } });
    if (p === "/api/podcast/t1/audio") {
      const m = /bytes=(\d+)-(\d*)/.exec(route.request().headers()["range"] || "");
      if (!m) return route.fulfill({ status: 200, body: WAV, headers: { "Content-Type": "audio/wav", "Accept-Ranges": "bytes" } });
      const a = Number(m[1]), z = m[2] ? Math.min(Number(m[2]), WAV.length - 1) : WAV.length - 1;
      return route.fulfill({ status: 206, body: WAV.subarray(a, z + 1),
        headers: { "Content-Type": "audio/wav", "Accept-Ranges": "bytes", "Content-Range": `bytes ${a}-${z}/${WAV.length}` } });
    }
    if (p.startsWith("/api/")) return route.fulfill({ json: {} });
    const file = path.join(STATIC, p === "/" ? "widget-podcast.html" : p);
    if (!file.startsWith(STATIC) || !fs.existsSync(file)) return route.fulfill({ status: 404, body: "" });
    return route.fulfill({ body: fs.readFileSync(file), headers: { "Content-Type": MIME[path.extname(file)] || "application/octet-stream" } });
  });

  await page.goto("http://booth.test/widget-podcast.html");
  await page.waitForSelector("#main", { state: "visible" });
  await page.waitForFunction(() => document.getElementById("player").readyState >= 2, null, { timeout: 15000 });

  const txt = (id) => page.$eval(id, (e) => e.textContent.trim());
  const click = (sel) => page.click(sel);
  const range = (w) => txt(`#zl-${w}`);

  console.log("== the panes start centred on the markers, 1 minute shown");
  check("start marker 1:00.0", (await txt("#t-in")) === "1:00.0");
  check("end marker 9:00.0", (await txt("#t-out")) === "9:00.0");
  check("start pane shows 0:30 - 1:30", (await range("in")) === "0:30.0 – 1:30.0", await range("in"));
  check("end pane shows 8:30 - 9:30", (await range("out")) === "8:30.0 – 9:30.0", await range("out"));

  console.log("== panning moves the view, not the marker");
  await click('[data-pan="out:-1"]');
  check("end pane panned half a screen earlier", (await range("out")) === "8:00.0 – 9:00.0", await range("out"));
  check("end marker unchanged", (await txt("#t-out")) === "9:00.0");
  for (let i = 0; i < 7; i++) await click('[data-pan="out:-1"]');
  check("end pane can go well before the marker (4:30 - 5:30)", (await range("out")) === "4:30.0 – 5:30.0", await range("out"));
  check("transcript shows the words of the visible part", (await txt("#w-out")).includes("w300"));
  check("end marker still unchanged", (await txt("#t-out")) === "9:00.0");
  await click('[data-centre="out"]');
  check("Marker button brings the view back", (await range("out")) === "8:30.0 – 9:30.0", await range("out"));
  await click('[data-pan="in:1"]'); await click('[data-pan="in:1"]');
  check("start pane pans later too (half a screen per click)", (await range("in")) === "1:30.0 – 2:30.0", await range("in"));
  await click('[data-centre="in"]');
  check("start pane back on its marker", (await range("in")) === "0:30.0 – 1:30.0");
  for (let i = 0; i < 40; i++) await click('[data-pan="in:-1"]');
  check("panning stops at the start of the recording (centre 0:00)", (await range("in")) === "−0:30.0 – 0:30.0", await range("in"));
  await click('[data-centre="in"]');

  console.log("== zoom");
  await click('[data-zoom="out:1"]');
  check("zoom in: 30 s -> 15 s either side", (await range("out")) === "8:45.0 – 9:15.0", await range("out"));
  await click('[data-zoom="out:1"]');
  check("again: 10 s either side", (await range("out")) === "8:50.0 – 9:10.0", await range("out"));
  await click('[data-zoom="out:-1"]');
  check("zoom out: 15 s", (await range("out")) === "8:45.0 – 9:15.0", await range("out"));
  for (let i = 0; i < 6; i++) await click('[data-zoom="out:1"]');
  check("closest zoom is 5 s across", (await range("out")) === "8:57.50 – 9:02.50", await range("out"));
  for (let i = 0; i < 10; i++) await click('[data-zoom="out:-1"]');
  check("widest zoom is 4 minutes across", (await range("out")) === "7:00.0 – 11:00.0", await range("out"));
  await click('[data-centre="out"]');
  check("start pane zoom is independent", (await range("in")) === "0:30.0 – 1:30.0");

  console.log("== mouse: wheel pans, ctrl+wheel zooms, shift-drag pans, plain drag moves the marker");
  await click('[data-zoom="out:-1"]'); await click('[data-zoom="out:-1"]'); await click('[data-zoom="out:-1"]');
  const before = await range("out");
  const box = await (await page.$("#z-out")).boundingBox();
  const cx = box.x + box.width / 2, cy = box.y + box.height / 2;
  await page.mouse.move(cx, cy);
  await page.mouse.wheel(0, 300);
  check("wheel pans the view", (await range("out")) !== before, await range("out"));
  check("wheel left the end marker alone", (await txt("#t-out")) === "9:00.0");
  await click('[data-centre="out"]');
  const w0 = await range("out");
  // Playwright's mouse.wheel carries no modifier keys: send the wheel event with ctrlKey set (what a pinch or Ctrl+scroll sends)
  await page.$eval("#z-out", (c, [x, y]) => c.dispatchEvent(new WheelEvent("wheel", { deltaY: -100, ctrlKey: true, clientX: x, clientY: y, bubbles: true, cancelable: true })), [cx, cy]);
  check("ctrl+wheel zooms in (2 min across)", (await range("out")) === "8:00.0 – 10:00.0", await range("out"));
  check("ctrl+wheel did not move the marker", (await txt("#t-out")) === "9:00.0");
  await click('[data-centre="out"]');
  const v0 = await range("out");
  await page.keyboard.down("Shift");
  await page.mouse.move(cx, cy); await page.mouse.down(); await page.mouse.move(cx - 200, cy, { steps: 5 }); await page.mouse.up();
  await page.keyboard.up("Shift");
  check("shift-drag pans the view", (await range("out")) !== v0, await range("out"));
  check("shift-drag left the end marker alone", (await txt("#t-out")) === "9:00.0");
  await click('[data-centre="out"]');
  await page.mouse.click(cx - 100, cy);
  check("a plain click still moves the marker", (await txt("#t-out")) !== "9:00.0", await txt("#t-out"));

  console.log("== playback can be stopped from the zoom panes");
  const paused = () => page.$eval("#player", (p) => p.paused);
  const stops = () => page.$$eval("[data-stop]", (bs) => bs.map((b) => b.disabled));
  check("both Stop buttons disabled while nothing plays", (await stops()).every(Boolean) && (await stops()).length === 2);
  await click("#play-in");
  await page.waitForFunction(() => !document.getElementById("player").paused && document.getElementById("player").currentTime > 0.3, null, { timeout: 8000 });
  check("Play from start is playing", !(await paused()));
  check("Stop buttons enabled while playing", (await stops()).every((d) => !d));
  await page.click('.zoom:nth-of-type(1) [data-stop]');
  check("Stop in the start pane stops it", await paused());
  const t1 = await page.$eval("#player", (p) => p.currentTime);
  check("...and leaves the playhead where it was", t1 > 60, String(t1));
  check("Stop buttons disabled again", (await stops()).every(Boolean));
  await click("#play-out");
  await page.waitForFunction(() => !document.getElementById("player").paused, null, { timeout: 8000 });
  await page.click('.zoom:nth-of-type(2) [data-stop]');
  check("Stop in the end pane stops it", await paused());
  await click("#play-in");
  await page.waitForFunction(() => !document.getElementById("player").paused, null, { timeout: 8000 });
  await page.keyboard.press("Escape");
  check("Esc stops it", await paused());

  if (process.env.EDITOR_SHOT) await page.screenshot({ path: process.env.EDITOR_SHOT, fullPage: true });
  await browser.close();
  console.log(failed ? `\n=== ${failed} failed ===` : "\n=== all passed ===");
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
