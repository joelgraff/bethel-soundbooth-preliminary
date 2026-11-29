// Cockpit widget: livestream start/stop + the four DP output preview tiles.
// A pinned, always-on page for DP-1 (see docs/dp1-desktop-cockpit-plan.md) —
// deliberately just this one card and the HDMI grid, not the full dashboard,
// so it can sit permanently in a narrow tiled column without navigation.
// Same confirm-token flow as the main dashboard's quick-action button
// (dashboard.js renderQuickActions) — this is a second, minimal view onto
// the same REST endpoints, not a separate authority path.

const RELAY_UNIT = "ffmpeg-srt-relay.service";

async function refreshRelayStatus() {
  const lamp = document.getElementById("relay-lamp");
  const label = document.getElementById("relay-label");
  const sub = document.getElementById("relay-sub");
  const btn = document.getElementById("relay-btn");
  let data;
  try {
    data = await api.services();
  } catch (err) {
    label.textContent = "Status unavailable";
    sub.textContent = err.message;
    return;
  }
  const svc = data.services.find((s) => s.unit === RELAY_UNIT);
  const isRunning = !!svc && svc.active_state === "active";
  relayLive = isRunning;
  renderCountdown();
  lamp.className = isRunning ? "tally-lamp live" : "tally-lamp";
  label.textContent = isRunning ? "LIVE — on Subsplash" : "Off air";
  sub.textContent = isRunning ? "Streaming now" : "Not streaming";
  btn.textContent = isRunning ? "Stop Livestream" : "Start Livestream";
  btn.className = `btn widget-relay-btn ${isRunning ? "btn-warn" : "btn-primary"}`;
  btn.disabled = false;
  btn.onclick = () => handleRelayAction(isRunning ? "stop" : "start");
}

async function handleRelayAction(action, confirmToken) {
  const btn = document.getElementById("relay-btn");
  btn.disabled = true;
  try {
    const fn = action === "start" ? api.start : api.stop;
    const result = await fn(RELAY_UNIT, confirmToken);
    if (result && result.requires_confirmation) {
      showConfirmModal({
        title: action === "start" ? "Start Livestream?" : "Stop Livestream?",
        message: result.message,
        confirmLabel: action === "start" ? "Start" : "Stop",
        onConfirm: () => handleRelayAction(action, result.confirm_token),
      });
      return;
    }
    showToast(action === "start" ? "Livestream started" : "Livestream stopped");
  } catch (err) {
    showToast(`Failed: ${err.message}`);
  } finally {
    await refreshRelayStatus();
  }
}

let recNow = false;
let recBusy = false;

async function recControl(action) {
  recBusy = true;
  document.getElementById("rec-btn").disabled = true;
  try {
    await api.atemRecordingControl(action);
    showToast(action === "start" ? "Recording started" : "Recording stopped");
  } catch (err) {
    showToast(`Failed: ${err.message}`);
  } finally {
    recBusy = false;
    setTimeout(refreshRecording, 2000);
    setTimeout(refreshRecording, 8000);
  }
}

function handleRecClick() {
  if (!recNow) { recControl("start"); return; }
  showConfirmModal({
    title: "Stop recording?",
    message: "This stops the ATEM disk recording now. While the stream is live, autostart will start a new recording within about a minute.",
    confirmLabel: "Stop",
    onConfirm: () => recControl("stop"),
  });
}

// ATEM record-to-disk (atem-record-follow.service starts it when the stream goes live and stops
// it ~2 min after the stream ends). Read-only here: the backend serves the follower's last view.
async function refreshRecording() {
  const lamp = document.getElementById("rec-lamp");
  const label = document.getElementById("rec-label");
  const sub = document.getElementById("rec-sub");
  const btn = document.getElementById("rec-btn");
  let r;
  try {
    r = await api.atemRecording();
  } catch (err) {
    r = { available: false, reason: err.message };
  }
  // Manual start/stop uses its own ATEM session (not the follower's), so keep it usable when the status is unknown.
  btn.disabled = recBusy;
  btn.textContent = r.available && r.recording ? "Stop Recording" : "Start Recording";
  btn.className = `btn widget-relay-btn ${r.available && r.recording ? "btn-warn" : "btn-primary"}`;
  recNow = !!(r.available && r.recording);
  if (!r.available) {
    // Unknown status is an alert, not a neutral state: the follower (or ATEM link) is down, so nothing
    // would start the recording. Red while the stream is live, amber otherwise.
    lamp.className = relayLive ? "tally-lamp rec" : "tally-lamp warn";
    label.textContent = relayLive ? "Recording status UNKNOWN — stream is live" : "Record to disk: status unknown";
    sub.textContent = (r.reason || "") + (relayLive ? " · press Start Recording to be sure" : "");
    return;
  }
  const hours = r.disk_hours_left != null ? `${Math.floor(r.disk_hours_left)} h left` : "";
  if (r.recording) {
    lamp.className = "tally-lamp rec";
    label.textContent = "Recording to disk";
    sub.textContent = [r.filename, r.disk, hours].filter(Boolean).join(" · ");
  } else if (r.live) {
    lamp.className = "tally-lamp warn";
    label.textContent = "NOT recording to disk";
    sub.textContent = r.disk ? "Live, but the ATEM is not recording — starting automatically…" : "No recording disk in the ATEM";
  } else {
    lamp.className = "tally-lamp";
    label.textContent = "Not recording";
    sub.textContent = r.disk ? `Autostart · ${r.disk} · ${hours}` : "No recording disk in the ATEM";
  }
}

// Countdown to the next auto-start: the recurring timer (livestream-autostart.timer) or a one-time
// event start (transient livestream-once.timer), whichever is sooner. The server supplies epoch
// seconds; ticking is local so it stays smooth between 30 s refreshes. "Change" edits both.
// schedule.js (shared with the Schedule card) supplies SCHED_DAYS / parseSimpleSpec / buildSpec.
let schedule = null;
let relayLive = false;

async function refreshCountdownSchedule() {
  try {
    schedule = await api.scheduleGet();
  } catch (err) {
    schedule = null;
  }
  schedArmed = !!(schedule && schedule.armed);
  renderCountdown();
}

function fmtCountdown(sec) {
  const d = Math.floor(sec / 86400);
  const h = Math.floor((sec % 86400) / 3600);
  const m = Math.floor((sec % 3600) / 60);
  const s = sec % 60;
  const p2 = (n) => String(n).padStart(2, "0");
  if (d > 0) return `${d}d ${h}h ${p2(m)}m`;
  return h > 0 ? `${h}:${p2(m)}:${p2(s)}` : `${p2(m)}:${p2(s)}`;
}

// Epoch seconds -> "Sunday, October 18, 9:23 AM" (browser local time = booth time).
function whenText(epoch) {
  const d = new Date(epoch * 1000);
  const day = d.toLocaleDateString("en-US", { weekday: "long", month: "long", day: "numeric" });
  const t = d.toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit", hour12: true });
  return `${day}, ${t}`;
}

// The soonest upcoming start: {epoch, text, kind} or null.
function nextStart() {
  if (!schedule) return null;
  const c = [];
  if (schedule.armed && schedule.next_run_epoch) {
    c.push({ epoch: schedule.next_run_epoch, text: schedule.next_run, kind: "recurring" });
  }
  if (schedule.once_epoch) {
    c.push({ epoch: schedule.once_epoch, text: schedule.once_text, kind: "one-time" });
  }
  c.sort((a, b) => a.epoch - b.epoch);
  return c[0] || null;
}

function renderCountdown() {
  const box = document.getElementById("relay-countdown");
  const time = document.getElementById("countdown-time");
  const sub = document.getElementById("countdown-sub");
  const kindEl = document.getElementById("countdown-kind");
  kindEl.textContent = "";
  kindEl.title = "";
  if (!schedule || !schedule.installed || relayLive) { box.hidden = true; return; }
  box.hidden = false;
  if (schedule.autostart_running) {
    time.textContent = "Starting…";
    sub.textContent = "waiting for the camera";
    return;
  }
  const n = nextStart();
  if (!n) {
    time.textContent = "";
    sub.textContent = "Auto-start not armed";
    return;
  }
  const left = Math.max(0, n.epoch - Math.floor(Date.now() / 1000));
  time.textContent = fmtCountdown(left);
  sub.textContent = whenText(n.epoch);
  kindEl.textContent = n.kind === "one-time" ? "①" : "↻";
  kindEl.title = n.kind === "one-time" ? "One-time start (special event)" : "Recurring weekly start";
}

// ---- schedule editor (modal) ----
function closeScheduleEditor() { document.getElementById("modal-root").innerHTML = ""; }

function openScheduleEditor() {
  if (!schedule) { showToast("Schedule unavailable"); return; }
  const simple = schedule.schedule.length === 1 ? parseSimpleSpec(schedule.schedule[0]) : null;
  const root = document.getElementById("modal-root");
  const recurring = simple
    ? `<div class="sched-day-row" id="sched-days"></div>
       <div class="row" style="margin-top:8px;">
         <input type="time" id="sched-time" value="${simple.time}">
         <button class="btn btn-primary btn-sm" id="ed-save">Save weekly</button>
       </div>`
    : `<div class="mono" style="font-size:12.5px;">${escapeHtml(schedule.schedule_text || "(none)")}</div>
       <div class="brand-sub">More complex than this editor handles — use the Schedule card or
       <span class="mono">livestream-schedule.sh --set</span>.</div>`;
  const onceNote = schedule.once_epoch
    ? `Set for ${escapeHtml(whenText(schedule.once_epoch))}`
    : "None set";
  root.innerHTML = `
    <div class="modal-backdrop" id="modal-backdrop">
      <div class="modal">
        <h3>Livestream start time</h3>
        <div class="lbl">WEEKLY AUTO-START · ${schedule.armed ? "armed" : "OFF"}</div>
        ${recurring}
        <div class="row" style="margin-top:8px;">
          <button class="btn btn-ghost btn-sm" id="ed-arm">${schedule.armed ? "Turn off" : "Turn on"}</button>
        </div>
        <div class="lbl" style="margin-top:16px;">ONE-TIME START · ${onceNote}</div>
        <div class="row" style="margin-top:8px;">
          <input type="datetime-local" id="ed-once">
          <button class="btn btn-primary btn-sm" id="ed-once-set">Set</button>
          ${schedule.once_epoch ? '<button class="btn btn-ghost btn-sm" id="ed-once-clear">Clear</button>' : ""}
        </div>
        <div class="row" style="margin-top:16px;">
          <button class="btn btn-ghost" id="ed-close">Close</button>
        </div>
      </div>
    </div>`;
  if (simple) { schedSelectedDays = new Set(simple.days); renderSchedDays(); }
  const done = async (msg) => { if (msg) showToast(msg); await refreshCountdownSchedule(); openScheduleEditor(); };
  const run = (fn, msg) => async () => {
    try { await fn(); await done(msg); } catch (err) { showToast(err.message || "Failed"); }
  };
  document.getElementById("ed-close").onclick = closeScheduleEditor;
  document.getElementById("modal-backdrop").onclick = (e) => { if (e.target.id === "modal-backdrop") closeScheduleEditor(); };
  const save = document.getElementById("ed-save");
  if (save) save.onclick = async () => {
    const time = document.getElementById("sched-time").value;
    if (!time || schedSelectedDays.size === 0) { showToast("Pick at least one day and a time"); return; }
    const spec = buildSpec([...schedSelectedDays], time);
    await run(() => api.scheduleSet(spec), `Weekly start set: ${spec}`)();
  };
  document.getElementById("ed-arm").onclick = run(() => api.scheduleArm(!schedule.armed),
    schedule.armed ? "Weekly auto-start off" : "Weekly auto-start on");
  document.getElementById("ed-once-set").onclick = async () => {
    const v = document.getElementById("ed-once").value;
    if (!v) { showToast("Pick a date and time"); return; }
    await run(() => api.scheduleOnce(v.replace("T", " ")), "One-time start set")();
  };
  const clear = document.getElementById("ed-once-clear");
  if (clear) clear.onclick = run(() => api.scheduleOnceCancel(), "One-time start cleared");
}

// Feed watchdog banner (ffmpeg-capture-watch.sh → /api/capture-health). Hidden when ok/idle.
async function refreshFeedAlert() {
  const box = document.getElementById("feed-alert");
  let d;
  try {
    d = await api.captureHealth();
  } catch (err) {
    return; // dashboard/backend issue — relay status row already shows "Status unavailable"
  }
  const show = d.level === "fail" || d.level === "warn";
  box.hidden = !show;
  if (!show) return;
  box.className = `widget-feed-alert ${d.level === "warn" ? "warn" : ""}`;
  document.getElementById("feed-alert-title").textContent =
    d.level === "fail" ? "⚠ STREAM / TV FEED PROBLEM" : "Feed auto-restarted";
  document.getElementById("feed-alert-msg").textContent = d.message || "";
}

// Camera banner (livestream-camera-watch.sh -> /api/camera-watch). Shown only when the camera is lost
// while live: the stream is kept running (protected window) and the operator should switch the ATEM.
async function refreshCameraAlert() {
  const box = document.getElementById("camera-alert");
  let d;
  try {
    d = await api.cameraWatch();
  } catch (err) {
    return;
  }
  const show = d.level === "fail" || d.level === "warn";
  box.hidden = !show;
  if (!show) return;
  box.className = `widget-feed-alert ${d.level === "warn" ? "warn" : ""}`;
  document.getElementById("camera-alert-title").textContent =
    d.level === "fail" ? "⚠ CAMERA LOST — STREAM STILL LIVE" : "Camera watch";
  document.getElementById("camera-alert-msg").textContent = d.message || "";
}

(async function init() {
  await bootstrapLocalToken();
  // Schedule/countdown first: the DP-output grid can be slow to load and must not delay "Change".
  document.getElementById("countdown-edit").addEventListener("click", openScheduleEditor);
  document.getElementById("rec-btn").addEventListener("click", handleRecClick);
  refreshCountdownSchedule();
  setInterval(refreshCountdownSchedule, 30000);
  setInterval(renderCountdown, 1000);
  // Safety banners first and independently: if any of the loads below fails, Promise.all rejects and
  // the rest of init never runs; the banners must not depend on that (found 2026-11-29).
  refreshFeedAlert();
  setInterval(refreshFeedAlert, 5000);
  refreshCameraAlert();
  setInterval(refreshCameraAlert, 5000);
  setInterval(refreshRelayStatus, 4000);
  setInterval(refreshRecording, 5000);
  await Promise.allSettled([refreshRelayStatus(), loadHdmiGrid(), refreshRecording()]);
})();
