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
  lamp.className = isRunning ? "tally-lamp live" : "tally-lamp";
  label.textContent = isRunning ? "LIVE — on Subsplash" : "Off air";
  sub.textContent = isRunning ? "Streaming now" : "Not streaming";
  btn.textContent = isRunning ? "Stop Livestream" : "Start Livestream";
  btn.className = `btn ${isRunning ? "btn-warn" : "btn-primary"}`;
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

// ATEM record-to-disk (atem-record-follow.service starts it when the stream goes live and stops
// it ~2 min after the stream ends). Read-only here: the backend serves the follower's last view.
async function refreshRecording() {
  const lamp = document.getElementById("rec-lamp");
  const label = document.getElementById("rec-label");
  const sub = document.getElementById("rec-sub");
  let r;
  try {
    r = await api.atemRecording();
  } catch (err) {
    r = { available: false, reason: err.message };
  }
  if (!r.available) {
    lamp.className = "tally-lamp";
    label.textContent = "Record to disk: unknown";
    sub.textContent = r.reason || "";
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
    sub.textContent = r.disk ? `Starts with the stream · ${r.disk} · ${hours}` : "No recording disk in the ATEM";
  }
}

(async function init() {
  await bootstrapLocalToken();
  await Promise.all([refreshRelayStatus(), loadHdmiGrid(), refreshRecording()]);
  setInterval(refreshRelayStatus, 4000);
  setInterval(refreshRecording, 5000);
})();
