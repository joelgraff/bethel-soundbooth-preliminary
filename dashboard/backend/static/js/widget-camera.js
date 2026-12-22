// Cockpit widget: PTZ camera control — direction pad, zoom, home, and named
// presets. No video (see docs/dp1-desktop-cockpit-plan.md): it only drives the
// camera; the picture is on the program monitors.
//
// Movement is press-and-hold: while a button is held we re-send the drive
// command every HOLD_RESEND_MS, and send a stop on release. The backend also
// stops the camera by itself ~1.5 s after the last drive command (watchdog in
// app/ptz.py), so a lost mouse-up or a closed window cannot leave it panning.

const HOLD_RESEND_MS = 500;
const STATUS_POLL_MS = 3000;

let ptzState = { reachable: false, power: "unknown", presets: [] };
let holdTimer = null;
let holdKind = null;
let holdBusy = false;
let driveInflight = null; // promise of the drive request currently on the wire

function speedValue() {
  return parseInt(document.getElementById("ptz-speed").value, 10) || 8;
}

function setControlsEnabled(enabled) {
  document.querySelectorAll("#ptz-pad .ptz-btn, .ptz-recall, .ptz-update, #ptz-zoom")
    .forEach((b) => { b.disabled = !enabled; });
}

function renderStatus() {
  const lamp = document.getElementById("cam-lamp");
  const label = document.getElementById("cam-label");
  const sub = document.getElementById("cam-sub");
  const s = ptzState;
  const power = document.getElementById("ptz-power");
  if (s.waking) {
    lamp.className = "tally-lamp";
    label.textContent = "Camera waking up…";
    sub.textContent = "Takes about 20 seconds.";
  } else if (!s.reachable) {
    lamp.className = "tally-lamp";
    label.textContent = "Camera unreachable";
    sub.textContent = s.error || "";
  } else if (s.power !== "on") {
    lamp.className = "tally-lamp";
    label.textContent = s.power === "standby" ? "Camera in standby" : `Camera power: ${s.power}`;
    sub.textContent = s.power === "standby" ? "Wake it to use these controls." : "Power the camera on to use these controls.";
  } else {
    lamp.className = "tally-lamp live";
    label.textContent = "Camera ready";
    sub.textContent = "";
  }
  // One button: Wake in standby, Standby when on. Hidden when neither applies.
  power.hidden = !!s.waking || !s.reachable || !["on", "standby"].includes(s.power);
  power.disabled = powerBusy;
  power.textContent = s.power === "standby" ? "Wake camera" : "Standby";
  power.className = `btn btn-sm ptz-power ${s.power === "standby" ? "btn-primary" : "btn-ghost"}`;
  setControlsEnabled(s.reachable && s.power === "on");
}

// ---- power -------------------------------------------------------------
let powerBusy = false;

async function setPower(power) {
  if (powerBusy) return;
  powerBusy = true;
  stopHold(true);
  noteCommand();
  renderStatus();
  try {
    const res = await api.ptzPower(power);
    ptzState = { ...ptzState, power: res.power === "waking" ? "standby" : res.power, waking: res.power === "waking" };
  } catch (err) {
    showToast(`Camera: ${err.message}`);
  } finally {
    powerBusy = false;
    renderStatus();
    renderPresets();
  }
}

function onPowerClick() {
  if (ptzState.power === "standby") { setPower("on"); return; }
  showConfirmModal({
    title: "Put the camera in standby?",
    message: "The camera picture goes black on the ATEM, the TVs and any recording. You can wake it again from here (about 20 seconds).",
    confirmLabel: "Standby",
    onConfirm: () => setPower("standby"),
  });
}

// The camera answers one VISCA connection at a time and goes quiet for a few seconds while it
// moves or writes a preset, so a single failed poll is NOT "camera unreachable". Don't disable
// the controls (and don't poll over a command) until it has failed several polls in a row.
const UNREACHABLE_AFTER_FAILS = 3;     // x STATUS_POLL_MS ~ 9 s
const QUIET_AFTER_COMMAND_MS = 4000;
let failStreak = 0;
let lastCommandAt = 0;
let hasGoodState = false;
function noteCommand() { lastCommandAt = Date.now(); }

async function refreshStatus() {
  if (holdTimer) return; // don't compete with an active move
  if (Date.now() - lastCommandAt < QUIET_AFTER_COMMAND_MS) return; // camera is busy with our command
  let next;
  try {
    next = await api.ptzStatus();
  } catch (err) {
    next = { reachable: false, power: "unknown", presets: ptzState.presets, error: err.message };
  }
  // "waking" is a definite answer too: the camera drops off the network while it boots.
  const ok = next.waking || (next.reachable && next.power && next.power !== "unknown");
  if (ok) {
    failStreak = 0;
    hasGoodState = true;
    ptzState = next;
  } else {
    failStreak++;
    if (!hasGoodState || failStreak >= UNREACHABLE_AFTER_FAILS) {
      ptzState = { ...next, presets: next.presets || ptzState.presets };
    } else if (next.presets) {
      ptzState = { ...ptzState, presets: next.presets }; // keep controls enabled; presets are local data
    }
  }
  renderStatus();
  renderPresets();
  syncZoomSlider();
}

// ---- zoom slider (Zoom Direct) ----------------------------------------
// Dragging sends the position at most every ZOOM_SEND_MS (one request in flight, latest value wins) and
// the final value on release. The status poll moves the slider to the camera's real zoom unless the
// operator is dragging or has just commanded a zoom.
const ZOOM_SEND_MS = 150;
let zoomDragging = false;
let zoomPending = null;
let zoomSending = false;
let zoomTimer = null;
let zoomTouchedAt = 0;

async function flushZoom() {
  zoomTimer = null;
  if (zoomSending || zoomPending === null) return;
  const value = zoomPending;
  zoomPending = null;
  zoomSending = true;
  noteCommand();
  try {
    await api.ptzZoomTo(value);
  } catch (err) {
    showToast(`Camera: ${err.message}`);
  } finally {
    zoomSending = false;
    if (zoomPending !== null) zoomTimer = setTimeout(flushZoom, ZOOM_SEND_MS);
  }
}

function queueZoom(value) {
  zoomPending = value;
  zoomTouchedAt = Date.now();
  if (!zoomTimer && !zoomSending) zoomTimer = setTimeout(flushZoom, 0);
}

function syncZoomSlider() {
  const slider = document.getElementById("ptz-zoom");
  if (zoomDragging || Date.now() - zoomTouchedAt < 6000) return;
  if (typeof ptzState.zoom === "number") slider.value = String(ptzState.zoom);
}

// ---- press-and-hold driving ------------------------------------------

async function sendDrive(kind, dir) {
  if (holdBusy) return; // one request in flight; the next tick will catch up
  holdBusy = true;
  noteCommand();
  try {
    driveInflight = kind === "zoom" ? api.ptzZoom(dir, 3) : api.ptzMove(dir, speedValue());
    await driveInflight;
  } catch (err) {
    stopHold(true);
    showToast(`Camera: ${err.message}`);
  } finally {
    holdBusy = false;
    driveInflight = null;
  }
}

function startHold(btn, kind, dir) {
  stopHold(false);
  holdKind = kind;
  btn.classList.add("held");
  sendDrive(kind, dir);
  holdTimer = setInterval(() => sendDrive(kind, dir), HOLD_RESEND_MS);
}

function stopHold(quiet) {
  if (holdTimer) {
    clearInterval(holdTimer);
    holdTimer = null;
    document.querySelectorAll(".ptz-btn.held").forEach((b) => b.classList.remove("held"));
    const kind = holdKind;
    const sendStop = () => (kind === "zoom" ? api.ptzZoom("stop", 0) : api.ptzMove("stop", 1));
    holdKind = null;
    sendStop().catch((err) => { if (!quiet) showToast(`Stop failed: ${err.message}`); });
    // A drive still on the wire can reach the camera after that stop (separate
    // HTTP requests aren't ordered); stop again once it has landed, unless a
    // new hold has started meanwhile.
    if (driveInflight) {
      driveInflight.catch(() => {}).then(() => { if (!holdTimer) sendStop().catch(() => {}); });
    }
  }
}

function wireHoldButton(btn, kind, dir) {
  btn.addEventListener("pointerdown", (e) => {
    if (btn.disabled) return;
    btn.setPointerCapture(e.pointerId);
    startHold(btn, kind, dir);
  });
  const release = () => stopHold(false);
  btn.addEventListener("pointerup", release);
  btn.addEventListener("pointercancel", release);
  btn.addEventListener("lostpointercapture", release);
}

// ---- presets -----------------------------------------------------------

// A fixed 3x3 grid for camera slots 1-9 — the presets already stored on the
// camera (numbered 1-9 in CMP), so nothing has to be re-saved. Unnamed slots
// show "Preset N" and still recall. Normal mode: tap to recall, nothing that
// could overwrite a view mid-service. Edit mode: type a name on any tile
// (empty = back to "Preset N"), and "Save view" (confirmed) to overwrite a
// slot with where the camera points now.
const GRID_SLOTS = [1, 2, 3, 4, 5, 6, 7, 8, 9];
let editMode = false;

function presetName(slot) {
  const p = (ptzState.presets || []).find((x) => x.slot === slot);
  return p ? p.name : null;
}

let lastGridSig = "";

function renderPresets() {
  // The 3 s status poll re-renders; don't wipe a name the operator is typing.
  if (editMode && document.activeElement && document.activeElement.classList
      && document.activeElement.classList.contains("ptz-rename")) return;
  const root = document.getElementById("ptz-presets");
  const enabled = ptzState.reachable && ptzState.power === "on";
  const sig = JSON.stringify([editMode, enabled, GRID_SLOTS.map((n) => presetName(n))]);
  if (sig === lastGridSig && root.innerHTML) {
    return; // nothing the grid shows has changed: leave the buttons alone
  }
  lastGridSig = sig;
  if (!editMode) {
    root.innerHTML = `<div class="ptz-preset-grid">${GRID_SLOTS.map((slot) => {
      const name = presetName(slot);
      return `<button class="btn btn-ghost ptz-recall${name ? "" : " unnamed"}" data-slot="${slot}">${
        escapeHtml(name || `Preset ${slot}`)}${name ? `<span class="ptz-slot">${slot}</span>` : ""}</button>`;
    }).join("")}</div>`;
    root.querySelectorAll(".ptz-recall").forEach((b) => { b.onclick = () => recallPreset(+b.dataset.slot); });
  } else {
    root.innerHTML = `<div class="ptz-preset-grid">${GRID_SLOTS.map((slot) => `
      <div class="ptz-edit-tile">
        <span class="ptz-slot">Preset ${slot}</span>
        <input type="text" class="ptz-rename" data-slot="${slot}" maxlength="40"
               value="${escapeHtml(presetName(slot) || "")}" placeholder="Name" aria-label="Name for preset ${slot}">
        <button class="btn btn-ghost ptz-update" data-slot="${slot}" title="Store the camera's current view in preset ${slot}">Save view</button>
      </div>`).join("")}</div>`;
    root.querySelectorAll(".ptz-rename").forEach((inp) => {
      inp.onkeydown = (e) => { if (e.key === "Enter") inp.blur(); if (e.key === "Escape") { inp.value = inp.defaultValue; inp.blur(); } };
      inp.onchange = () => renamePreset(+inp.dataset.slot, inp.value);
    });
    root.querySelectorAll(".ptz-update").forEach((b) => { b.onclick = () => updatePreset(+b.dataset.slot); });
  }
  setControlsEnabled(ptzState.reachable && ptzState.power === "on");
}

function setEditMode(on) {
  editMode = on;
  document.getElementById("ptz-edit-hint").hidden = !on;
  document.getElementById("ptz-edit-toggle").textContent = on ? "Done" : "Edit names";
  renderPresets();
}

async function renamePreset(slot, rawName) {
  const name = rawName.trim();
  const existing = presetName(slot);
  if (name === (existing || "")) return;
  try {
    const res = name
      ? await api.ptzSavePreset(name, slot, false, false)   // name only; camera untouched
      : await api.ptzDeletePreset(slot);                    // cleared -> "Preset N" again
    ptzState.presets = res.presets;
    showToast(name ? `Preset ${slot} is now “${name}”` : `Preset ${slot} name cleared`);
  } catch (err) {
    showToast(`Not renamed: ${err.message}`);
  }
  renderPresets();
}

async function recallPreset(slot) {
  noteCommand();
  try {
    await api.ptzRecall(slot);
  } catch (err) {
    showToast(`Camera: ${err.message}`);
  }
}

function confirmSave(slot, label) {
  return new Promise((resolve) => {
    showConfirmModal({
      title: `Overwrite ${label}?`,
      message: `Stores where the camera points NOW in preset ${slot}, replacing the view the camera has saved there. This can't be undone.`,
      confirmLabel: "Save view",
      onConfirm: () => resolve(true),
      onCancel: () => resolve(false),
    });
  });
}

async function updatePreset(slot) {
  const name = presetName(slot);
  const label = name ? `“${name}” (preset ${slot})` : `preset ${slot}`;
  if (!(await confirmSave(slot, label))) return;
  noteCommand();
  try {
    const res = await api.ptzSavePreset(name || `Preset ${slot}`, slot, true, true);
    if (!name) await api.ptzDeletePreset(slot);  // keep it unnamed: the save needed a name
    ptzState.presets = name ? res.presets : (await api.ptzStatus()).presets;
    renderPresets();
    showToast(`Saved view to ${label}`);
  } catch (err) {
    showToast(`Not saved: ${err.message}`);
  }
}

(async function init() {
  await bootstrapLocalToken();
  try {
    const saved = localStorage.getItem("ptz-speed");
    if (saved) document.getElementById("ptz-speed").value = saved;
  } catch (_) { /* storage unavailable: default speed */ }
  document.getElementById("ptz-speed").addEventListener("input", (e) => {
    try { localStorage.setItem("ptz-speed", e.target.value); } catch (_) { /* ignore */ }
  });
  document.querySelectorAll("#ptz-pad [data-dir]").forEach((b) => wireHoldButton(b, "move", b.dataset.dir));
  const zoomEl = document.getElementById("ptz-zoom");
  zoomEl.addEventListener("pointerdown", () => { zoomDragging = true; });
  const zoomDone = () => { zoomDragging = false; zoomTouchedAt = Date.now(); };
  zoomEl.addEventListener("pointerup", zoomDone);
  zoomEl.addEventListener("pointercancel", zoomDone);
  zoomEl.addEventListener("input", () => queueZoom(parseInt(zoomEl.value, 10)));
  document.getElementById("ptz-gear").onclick = () => {
    const box = document.getElementById("ptz-settings");
    box.hidden = !box.hidden;
  };
  document.getElementById("ptz-home").onclick = async () => {
    noteCommand();
    try { await api.ptzHome(); } catch (err) { showToast(`Camera: ${err.message}`); }
  };
  document.getElementById("ptz-power").onclick = onPowerClick;
  document.getElementById("ptz-edit-toggle").onclick = () => setEditMode(!editMode);
  // A hidden/blurred window must never keep driving the camera.
  window.addEventListener("blur", () => stopHold(true));
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) stopHold(true);
  });
  await refreshStatus();
  setInterval(refreshStatus, STATUS_POLL_MS);
})();
