#!/usr/bin/env node
// Behaviour test for backend/static/js/widget-camera.js: press-and-hold driving.
// Runs the real source against a tiny DOM/api stub (no browser). exit 0 = pass.
// The point: a camera must never be left driving. Covers resend-while-held,
// stop on release / pointercancel / lost capture / window blur / hidden tab,
// stop after a failed drive, and that disabled buttons don't drive.
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../backend/static/js/widget-camera.js"), "utf8");
let failed = 0;
const check = (label, cond) => { console.log((cond ? "  ok   - " : "  FAIL - ") + label); if (!cond) failed++; };

async function makeEnv({ failDrive = false, failPower = false, statuses = null } = {}) {
  const calls = [], toasts = [], modals = [];
  const statusCalls = [];
  const timers = new Map();
  let nextTimer = 1;
  const listeners = {};
  const mkEl = () => {
    const el = {
      disabled: false, value: "8", dataset: {}, innerHTML: "", textContent: "", className: "", classList: {
        _s: new Set(), add(c) { this._s.add(c); }, remove(c) { this._s.delete(c); }, has(c) { return this._s.has(c); },
      }, _l: {},
      addEventListener(t, f) { (this._l[t] = this._l[t] || []).push(f); },
      setPointerCapture() {}, querySelectorAll() { return []; },
    };
    return el;
  };
  const els = {};
  const getEl = (id) => (els[id] = els[id] || mkEl());
  const held = [];
  const doc = {
    getElementById: getEl,
    querySelectorAll: (sel) => (sel === ".ptz-btn.held" ? held : []),
    addEventListener(t, f) { listeners["doc:" + t] = f; },
    hidden: false,
  };
  const api = {
    ptzMove: async (d, s) => { calls.push(["move", d, s]); if (failDrive && d !== "stop") throw new Error("boom"); return {}; },
    ptzZoom: async (d) => { calls.push(["zoom", d]); if (failDrive && d !== "stop") throw new Error("boom"); return {}; },
    ptzStatus: async () => {
      statusCalls.push(1);
      if (statuses && statuses.length) return statuses.shift();
      return { reachable: true, power: "on", presets: [] };
    },
    ptzHome: async () => ({}),
    ptzPower: async (p) => { calls.push(["power", p]); if (failPower) throw new Error("the livestream is running"); return { power: p === "on" ? "waking" : p }; },
  };
  const ctx = {
    document: doc, api, escapeHtml: (s) => s, showToast: (t) => toasts.push(t), showConfirmModal: (m) => modals.push(m),
    bootstrapLocalToken: async () => {}, localStorage: { getItem: () => null, setItem() {} },
    window: { addEventListener(t, f) { listeners["win:" + t] = f; } },
    setInterval: (f, ms) => { const id = nextTimer++; timers.set(id, { f, ms }); return id; },
    clearInterval: (id) => timers.delete(id),
    parseInt, console,
  };
  vm.createContext(ctx);
  vm.runInContext(src.replace("const HOLD_RESEND_MS", "var HOLD_RESEND_MS"), ctx);
  for (let i = 0; i < 4; i++) await new Promise((r) => setImmediate(r)); // let init() finish
  return { ctx, toasts, modals, calls, statusCalls, timers, listeners, mkEl, held, base: timers.size };
}

const tick = () => new Promise((r) => setImmediate(r));
const fire = (btn, type) => (btn._l[type] || []).forEach((f) => f({ pointerId: 1 }));
const tickAll = (timers) => timers.forEach((t) => t.f());

(async () => {
  // press -> immediate drive + repeating timer; release -> timer cleared + stop
  let e = await makeEnv();
  let btn = e.mkEl(); btn.dataset = { dir: "left" };
  e.ctx.wireHoldButton(btn, "move", "left");
  fire(btn, "pointerdown"); await tick();
  check("press drives immediately at the slider speed", JSON.stringify(e.calls) === '[["move","left",8]]');
  check("a resend timer is running while held", e.timers.size === e.base + 1);
  tickAll(e.timers); await tick();
  check("held button re-sends the drive command", e.calls.length === 2 && e.calls[1][1] === "left");
  fire(btn, "pointerup"); await tick();
  check("release clears the timer", e.timers.size === e.base);
  check("release sends a stop", e.calls[e.calls.length - 1][0] === "move" && e.calls[e.calls.length - 1][1] === "stop");

  // each way of losing the pointer must stop
  for (const ev of ["pointercancel", "lostpointercapture"]) {
    e = await makeEnv(); btn = e.mkEl(); e.ctx.wireHoldButton(btn, "move", "up");
    fire(btn, "pointerdown"); await tick(); fire(btn, ev); await tick();
    check(`${ev} stops`, e.timers.size === e.base && e.calls[e.calls.length - 1][1] === "stop");
  }

  // zoom holds stop with a zoom stop, not a pan/tilt stop
  e = await makeEnv(); btn = e.mkEl(); e.ctx.wireHoldButton(btn, "zoom", "in");
  fire(btn, "pointerdown"); await tick(); fire(btn, "pointerup"); await tick();
  check("zoom release sends a ZOOM stop", e.calls[e.calls.length - 1][0] === "zoom" && e.calls[e.calls.length - 1][1] === "stop");

  // disabled buttons never drive
  e = await makeEnv(); btn = e.mkEl(); btn.disabled = true; e.ctx.wireHoldButton(btn, "move", "down");
  fire(btn, "pointerdown"); await tick();
  check("disabled button does not drive", e.calls.length === 0 && e.timers.size === e.base);

  // a failed drive must stop the hold loop (no endless failing resends)
  e = await makeEnv({ failDrive: true }); btn = e.mkEl(); e.ctx.wireHoldButton(btn, "move", "right");
  fire(btn, "pointerdown"); await tick(); await tick();
  check("failed drive ends the hold loop", e.timers.size === e.base);

  // window blur / hidden tab while held
  e = await makeEnv(); btn = e.mkEl(); e.ctx.wireHoldButton(btn, "move", "left");
  fire(btn, "pointerdown"); await tick();
  e.ctx.stopHold(true); await tick();
  check("stopHold(true) (used by blur/hidden) stops quietly", e.timers.size === e.base && e.calls[e.calls.length - 1][1] === "stop");

  // blur/visibility handlers are actually registered by init
  e = await makeEnv();
  await tick(); await tick();
  check("init registers window blur handler", typeof e.listeners["win:blur"] === "function");
  check("init registers visibilitychange handler", typeof e.listeners["doc:visibilitychange"] === "function");

  // preset grid: always 9 buttons for camera slots 1-9, named or "Preset N"
  e = await makeEnv();
  vm.runInContext('ptzState.presets = [{ name: "Pulpit", slot: 2 }, { name: "Choir", slot: 9 }, { name: "Extra", slot: 20 }]', e.ctx);
  e.ctx.renderPresets();
  let html = e.ctx.document.getElementById("ptz-presets").innerHTML;
  const slots = [...html.matchAll(/class="btn btn-ghost ptz-recall[^"]*" data-slot="(\d+)"/g)].map((m) => +m[1]);
  check("grid shows exactly slots 1-9 in order", JSON.stringify(slots) === "[1,2,3,4,5,6,7,8,9]");
  check("named slot shows its name", /data-slot="2">Pulpit/.test(html));
  check("unnamed slot shows Preset N", /data-slot="5">Preset 5</.test(html));
  check("slot outside the grid is not shown", !html.includes("Extra"));
  e.ctx.setEditMode(true);
  html = e.ctx.document.getElementById("ptz-presets").innerHTML;
  check("edit mode: 9 name boxes", (html.match(/class="ptz-rename"/g) || []).length === 9);
  check("edit mode: named slot prefilled", /data-slot="2" maxlength="40"\s+value="Pulpit"/.test(html));

  // status polls: one bad poll must not disable the controls; several in a row must
  const BAD = { reachable: false, power: "unknown", error: "camera did not answer in time" };
  const GOOD = { reachable: true, power: "on", presets: [] };
  const st = (env) => vm.runInContext("ptzState.reachable", env.ctx);
  const seq = [];
  e = await makeEnv({ statuses: seq });           // init() already consumed its own poll
  seq.push(GOOD, BAD, GOOD, BAD, BAD, BAD);
  vm.runInContext("ptzState = { reachable: false, power: 'unknown', presets: [] }; failStreak = 0; hasGoodState = false; lastCommandAt = 0;", e.ctx);
  await e.ctx.refreshStatus();
  check("first good poll -> reachable", st(e) === true);
  await e.ctx.refreshStatus();
  check("one failed poll keeps controls enabled", st(e) === true);
  await e.ctx.refreshStatus();
  await e.ctx.refreshStatus(); await e.ctx.refreshStatus();
  check("two failures in a row still enabled", st(e) === true);
  await e.ctx.refreshStatus();
  check("three failures in a row -> unreachable", st(e) === false);

  e = await makeEnv();
  const before = e.statusCalls.length;
  vm.runInContext("noteCommand()", e.ctx);
  await e.ctx.refreshStatus();
  check("no status poll right after a command (camera busy)",
        e.statusCalls.length === before);

  // power button: Wake in standby, Standby (confirmed) when on, hidden while waking / unreachable
  const setState = (env, s) => { vm.runInContext(`ptzState = ${JSON.stringify({ presets: [], ...s })}`, env.ctx); env.ctx.renderStatus(); };
  e = await makeEnv();
  let pw = e.ctx.document.getElementById("ptz-power"), lbl = e.ctx.document.getElementById("cam-label");
  check("on -> button says Standby", pw.hidden === false && pw.textContent === "Standby");
  pw.onclick(); await tick();
  check("Standby asks first, sends nothing yet", e.modals.length === 1 && e.calls.length === 0);
  e.modals[0].onConfirm(); await tick(); await tick();
  check("confirmed -> standby sent, button turns into Wake", JSON.stringify(e.calls) === '[["power","standby"]]' && pw.textContent === "Wake camera");
  pw.onclick(); await tick(); await tick();
  check("Wake needs no confirmation", e.modals.length === 1 && JSON.stringify(e.calls[1]) === '["power","on"]');
  check("waking: says so, button hidden", pw.hidden === true && /waking/.test(lbl.textContent));
  vm.runInContext("lastCommandAt = 0", e.ctx);
  await e.ctx.refreshStatus();
  check("next poll reads on -> ready", lbl.textContent === "Camera ready" && pw.textContent === "Standby");
  setState(e, { reachable: false, power: "unknown", waking: true });
  check("off the network while booting -> still 'waking', not unreachable", /waking/.test(lbl.textContent));
  setState(e, { reachable: false, power: "unknown" });
  check("unreachable -> no power button", pw.hidden === true && /unreachable/.test(lbl.textContent));
  e = await makeEnv({ failPower: true });
  e.ctx.onPowerClick(); e.modals[0].onConfirm(); await tick(); await tick();
  pw = e.ctx.document.getElementById("ptz-power");
  check("refused standby -> reason shown, state unchanged, button usable",
        /livestream is running/.test(e.toasts[0]) && pw.textContent === "Standby" && pw.disabled === false);

  // the preset grid is not rebuilt on every poll
  e = await makeEnv();
  vm.runInContext("ptzState = { reachable: true, power: 'on', presets: [{name:'Pulpit',slot:2}] }; lastGridSig = '';", e.ctx);
  e.ctx.renderPresets();
  const el = e.ctx.document.getElementById("ptz-presets");
  el.innerHTML = el.innerHTML + "<!--marker-->";
  e.ctx.renderPresets();
  check("unchanged grid is left alone (no rebuild)", el.innerHTML.includes("<!--marker-->"));
  vm.runInContext("ptzState.presets = [{name:'Choir',slot:2}]", e.ctx);
  e.ctx.renderPresets();
  check("a rename rebuilds the grid", !el.innerHTML.includes("<!--marker-->") && el.innerHTML.includes("Choir"));

  console.log(failed ? `\n=== ${failed} failed ===` : "\n=== all passed ===");
  process.exit(failed ? 1 : 0);
})();
