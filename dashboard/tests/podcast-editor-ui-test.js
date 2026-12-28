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
  const context = await browser.newContext({ viewport: { width: 1500, height: 1300 }, permissions: ["clipboard-read", "clipboard-write"] });
  const page = await context.newPage();
  // booth.test is not a secure origin (the real one, 127.0.0.1, is), so give the page a stand-in clipboard
  await page.addInitScript(() => { let clip = ""; Object.defineProperty(navigator, "clipboard", { value: { writeText: async (t) => { clip = t; }, readText: async () => clip } }); });
  page.on("pageerror", (e) => { console.log("  page error:", e.message); failed++; });

  let opened = 0;
  let saveDir = "/home/x/Recordings/podcast"; const saved = [];
  const peaks = Array.from({ length: DURATION * 20 }, (_, i) => 0.1 + 0.6 * Math.abs(Math.sin(i / 40)));
  const words = [];
  for (let t = 250; t < 330; t++) words.push([t, t + 0.5, `w${t}`]);          // words around 300 s
  for (let t = 520; t < 560; t++) words.push([t, t + 0.5, `e${t}`]);          // and around the end marker
  const prep = { id: "t1", status: "ready", date: "2026-12-20", duration: DURATION, suggested_in: IN, suggested_out: OUT,
                 evidence: {}, flags: [], in_reason: "test", out_reason: "test", intro: "", title: "Test" };

  await page.route("http://booth.test/**", async (route) => {
    const url = new URL(route.request().url());
    const p = url.pathname;
    if (p === "/api/podcast/open-spotify") { opened++; return route.fulfill({ json: { ok: true, result: "opened" } }); }
    if (p === "/api/podcast/t1/render") {
      if (route.request().method() === "POST") return route.fulfill({ json: { state: "running" } });
      return route.fulfill({ json: { state: "running", log: ["measuring"], progress: { fraction: 0.42, label: "Measuring the sermon's loudness", elapsed: 75 } } });
    }
    if (p === "/api/podcast/settings") {
      if (route.request().method() === "POST") {
        const want = JSON.parse(route.request().postData() || "{}").out_dir;
        if (want === "/nope") return route.fulfill({ status: 409, json: { detail: "this computer cannot write to that folder" } });
        saveDir = want || "/home/x/Recordings/podcast"; saved.push(want);
      }
      return route.fulfill({ json: { out_dir: saveDir, is_default: saveDir === "/home/x/Recordings/podcast", exists: true, writable: true,
        free_bytes: 250e9, suggestions: ["/home/x/Recordings/podcast", "/media/x/USBSTICK"] } });
    }
    if (p === "/api/podcast/recordings") return route.fulfill({ json: { recordings: [{ id: "t1", date: "2026-12-20", status: "ready", episode: false }] } });
    if (p === "/api/podcast/t1") return route.fulfill({ json: { prep, waveform: { peaks, peaks_per_sec: 20, duration: DURATION }, intros: ["Nathan Kennedy", "Ron West"], render: null, episode: null } });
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

  // t-in / t-out show "m:ss.s" (or h:mm:ss.s); pane labels show "from – to"
  const secs = (t) => { const neg = /^[−-]/.test(t); const v = t.replace(/^[−-]/, "").split(":").map(Number).reduce((a, b) => a * 60 + b, 0); return neg ? -v : v; };
  const centre = async (w) => { const [a, b] = (await range(w)).split(" – ").map(secs); return (a + b) / 2; };
  const gap = async (w) => secs(await txt(`#t-${w}`)) - (await centre(w));   // where the line sits across the pane; 0 = middle

  console.log("== panning slides the waveform under the line: the line stays put on screen, its time moves with the audio");
  await click('[data-pan="out:-1"]');
  check("end pane slid half a screen earlier", (await range("out")) === "8:00.0 – 9:00.0", await range("out"));
  check("the end time moved with the audio (9:00 -> 8:30)", (await txt("#t-out")) === "8:30.0", await txt("#t-out"));
  check("the line is still in the middle of the pane", Math.abs(await gap("out")) < 0.01, String(await gap("out")));
  for (let i = 0; i < 7; i++) await click('[data-pan="out:-1"]');
  check("end pane can slide well before the old point (4:30 - 5:30)", (await range("out")) === "4:30.0 – 5:30.0", await range("out"));
  check("the end time followed (5:00)", (await txt("#t-out")) === "5:00.0", await txt("#t-out"));
  check("transcript shows the words under the line", (await txt("#w-out")).includes("w300"));
  await click("#reset-out");
  check("Back to suggestion restores the end and the view", (await txt("#t-out")) === "9:00.0" && (await range("out")) === "8:30.0 – 9:30.0", `${await txt("#t-out")} ${await range("out")}`);
  await click('[data-pan="in:1"]'); await click('[data-pan="in:1"]');
  check("start pane slides later too (half a screen per click)", (await range("in")) === "1:30.0 – 2:30.0" && (await txt("#t-in")) === "2:00.0", `${await range("in")} ${await txt("#t-in")}`);
  await click("#reset-in");
  check("start back on its suggestion", (await txt("#t-in")) === "1:00.0" && (await range("in")) === "0:30.0 – 1:30.0", `${await txt("#t-in")} ${await range("in")}`);
  for (let i = 0; i < 40; i++) await click('[data-pan="in:-1"]');
  check("the start stops at 0:00 (the audio can't slide past the start of the recording)", (await txt("#t-in")) === "0:00.0" && (await range("in")) === "−0:30.0 – 0:30.0", `${await txt("#t-in")} ${await range("in")}`);
  await click("#reset-in");

  console.log("== an off-centre line keeps its place on screen while panning; the Marker button centres the view on it");
  const b0 = await (await page.$("#z-out")).boundingBox();
  const mx = b0.x + b0.width / 2, my = b0.y + b0.height / 2;
  await page.mouse.move(mx, my); await page.mouse.down(); await page.mouse.move(mx + 150, my, { steps: 6 }); await page.mouse.up();
  const off = await gap("out");
  check("dragging the line off to the side leaves it off-centre", off > 5, String(off));
  await click('[data-pan="out:-1"]');
  check("panning keeps the line at the same place on screen", Math.abs((await gap("out")) - off) < 0.05, `${await gap("out")} vs ${off}`);
  await click('[data-centre="out"]');
  check("Marker button centres the view on the line", Math.abs(await gap("out")) < 0.01, String(await gap("out")));
  await click("#reset-out");
  await click('[data-centre="out"]');   // Back to suggestion moves the line but leaves the view where it was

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

  console.log("== mouse: wheel slides, ctrl+wheel zooms, dragging the waveform slides it, the line moves the marker");
  await click('[data-zoom="out:-1"]'); await click('[data-zoom="out:-1"]'); await click('[data-zoom="out:-1"]');
  const before = await range("out");
  const box = await (await page.$("#z-out")).boundingBox();
  const cx = box.x + box.width / 2, cy = box.y + box.height / 2;
  await page.mouse.move(cx, cy);
  await page.mouse.wheel(0, 300);
  check("wheel pans the view", (await range("out")) !== before, await range("out"));
  check("wheel moved the end time with the audio, line still in the middle", (await txt("#t-out")) !== "9:00.0" && Math.abs(await gap("out")) < 0.01, `${await txt("#t-out")} ${await gap("out")}`);
  await click("#reset-out"); await click('[data-centre="out"]');
  const w0 = await range("out");
  // Playwright's mouse.wheel carries no modifier keys: send the wheel event with ctrlKey set (what a pinch or Ctrl+scroll sends)
  await page.$eval("#z-out", (c, [x, y]) => c.dispatchEvent(new WheelEvent("wheel", { deltaY: -100, ctrlKey: true, clientX: x, clientY: y, bubbles: true, cancelable: true })), [cx, cy]);
  check("ctrl+wheel zooms in (2 min across)", (await range("out")) === "8:00.0 – 10:00.0", await range("out"));
  check("ctrl+wheel did not move the marker", (await txt("#t-out")) === "9:00.0");
  await click('[data-centre="out"]');
  const v0 = await range("out");
  const cursorOf = () => page.$eval("#z-out", (c) => getComputedStyle(c).cursor);
  await page.mouse.move(cx - 200, cy);
  check("hand cursor over the waveform", (await cursorOf()) === "grab", await cursorOf());
  await page.mouse.move(cx, cy);
  check("double-headed arrow only on the marker line", (await cursorOf()) === "ew-resize", await cursorOf());
  await page.mouse.move(cx + 40, cy);
  check("...and the hand again just beside it", (await cursorOf()) === "grab", await cursorOf());
  await page.mouse.move(cx - 200, cy); await page.mouse.down(); await page.mouse.move(cx - 300, cy, { steps: 5 });
  check("closed hand while dragging the waveform", (await cursorOf()) === "grabbing", await cursorOf());
  await page.mouse.move(cx - 400, cy, { steps: 5 }); await page.mouse.up();
  check("dragging the waveform slides it", (await range("out")) !== v0, await range("out"));
  check("...the line stays in the middle while its time moves", (await txt("#t-out")) !== "9:00.0" && Math.abs(await gap("out")) < 0.01, `${await txt("#t-out")} ${await gap("out")}`);
  await click("#reset-out"); await click('[data-centre="out"]');
  await page.mouse.move(cx, cy); await page.mouse.down(); await page.mouse.move(cx + 60, cy, { steps: 5 }); await page.mouse.up();
  check("dragging the yellow line moves the marker", (await txt("#t-out")) !== "9:00.0", await txt("#t-out"));
  await click("#reset-out"); await click('[data-centre="out"]');
  check("Back to suggestion restores it", (await txt("#t-out")) === "9:00.0", await txt("#t-out"));
  await page.mouse.click(cx - 100, cy);
  check("a plain click (no drag) puts the marker there", (await txt("#t-out")) !== "9:00.0", await txt("#t-out"));
  await page.mouse.move(cx - 150, cy); await page.mouse.down(); await page.mouse.move(cx - 152, cy); await page.mouse.up();
  const afterTinyWiggle = await txt("#t-out");
  check("a 2 px wobble while clicking still counts as a click", afterTinyWiggle !== "9:00.0");

  console.log("== description names the speaker; title and description have Copy buttons");
  await page.selectOption("#intro", "Nathan Kennedy");
  check("first line is the speaker (Pastor Nathan Kennedy)", (await page.inputValue("#desc")).split("\n")[0] === "Pastor Nathan Kennedy", await page.inputValue("#desc"));
  await page.fill("#desc", "Pastor Nathan Kennedy\nMy own second line");
  await page.selectOption("#intro", "Ron West");
  check("switching speaker swaps only the first line", (await page.inputValue("#desc")) === "Pastor Ron West\nMy own second line", await page.inputValue("#desc"));
  await page.fill("#desc", "No speaker here\nBethel");
  await page.selectOption("#intro", "Nathan Kennedy");
  check("a description without one gets the speaker line added on top", (await page.inputValue("#desc")) === "Pastor Nathan Kennedy\nNo speaker here\nBethel", await page.inputValue("#desc"));
  await page.fill("#title", "Series: Part 3");
  await page.click('[data-copy="title"]');
  check("Copy next to the title copies the title", (await page.evaluate(() => navigator.clipboard.readText())) === "Series: Part 3");
  await page.click('[data-copy="desc"]');
  check("Copy next to the description copies all of it", (await page.evaluate(() => navigator.clipboard.readText())) === "Pastor Nathan Kennedy\nNo speaker here\nBethel");

  console.log("== where episodes are saved");
  check("step 4 shows the folder and free space", (await txt("#saveto-path")) === "/home/x/Recordings/podcast" && (await txt("#saveto-free")).includes("250 GB free") && (await txt("#saveto-free")).includes("default"), await txt("#saveto-free"));
  check("the edit row is hidden until asked", !(await page.isVisible("#saveto-edit")));
  await click("#saveto-change");
  check("Change… opens the editor with the current folder", (await page.isVisible("#saveto-edit")) && (await page.inputValue("#saveto-input")) === "/home/x/Recordings/podcast");
  check("mounted drives are offered", (await page.$$eval("#saveto-list option", (o) => o.map((x) => x.value))).includes("/media/x/USBSTICK"));
  await page.fill("#saveto-input", "/nope"); await click("#saveto-save");
  await page.waitForFunction(() => document.getElementById("saveto-msg").textContent.length > 0, null, { timeout: 5000 }).catch(() => {});
  check("a refused folder shows the reason and stays open", (await txt("#saveto-msg")).includes("cannot write") && (await page.isVisible("#saveto-edit")), await txt("#saveto-msg"));
  await page.fill("#saveto-input", "/media/x/USBSTICK"); await click("#saveto-save");
  await page.waitForFunction(() => document.getElementById("saveto-path").textContent === "/media/x/USBSTICK", null, { timeout: 5000 }).catch(() => {});
  check("accepted: shown, editor closed, not 'default' any more", (await txt("#saveto-path")) === "/media/x/USBSTICK" && !(await page.isVisible("#saveto-edit")) && !(await txt("#saveto-free")).includes("default"), await txt("#saveto-path"));
  await click("#saveto-change"); await click("#saveto-default");
  await page.waitForFunction(() => document.getElementById("saveto-path").textContent === "/home/x/Recordings/podcast", null, { timeout: 5000 }).catch(() => {});
  check("Back to default sends an empty folder", saved[saved.length - 1] === "" && (await txt("#saveto-path")) === "/home/x/Recordings/podcast");
  await click("#saveto-change"); await click("#saveto-cancel");
  check("Cancel closes it without saving", !(await page.isVisible("#saveto-edit")) && saved.length === 2);

  console.log("== Spotify button and the render progress bar");
  await click("#open-spotify");
  await page.waitForFunction(() => document.getElementById("open-spotify").disabled === false);
  check("Open Spotify for Creators calls the launcher", opened === 1);
  await page.selectOption("#intro", "Nathan Kennedy"); await page.fill("#title", "T");
  await click("#render");
  await page.waitForSelector("#bar-pct", { timeout: 8000 });
  check("progress bar shows percent and elapsed time", (await txt("#bar-pct")).startsWith("42 %") && (await txt("#bar-pct")).includes("1:15"), await txt("#bar-pct"));
  check("progress bar shows the stage", (await txt("#bar-label")).includes("Measuring the sermon"));
  check("bar width follows the fraction", (await page.$eval(".bar > i", (e) => e.style.width)) === "42%");
  check("the technical log is folded away under Details", !(await page.isVisible(".log-wrap .log")));

  console.log("== playback can be stopped from the zoom panes");
  const paused = () => page.$eval("#player", (p) => p.paused);
  const stops = async () => {   // the buttons follow the player on the next UI tick: let them settle first
    await page.waitForTimeout(400);
    return page.$$eval("[data-stop]", (bs) => bs.map((b) => b.disabled));
  };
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
