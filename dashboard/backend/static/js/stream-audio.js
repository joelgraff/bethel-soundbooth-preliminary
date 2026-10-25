// Livestream audio recorder card (USB 33/34 -> FLAC). stream-audio-follow.service starts it with
// the stream and stops it ~2 min after; this card shows its state and lets the operator start or
// stop it by hand. A hand-stop while live holds for the rest of that stream.
let saNow = false;
let saBusy = false;

function saFmtElapsed(sec) {
  if (sec == null) return "";
  const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
  return h ? `${h}h ${m}m` : `${m}m ${sec % 60}s`;
}

async function saControl(action) {
  saBusy = true;
  document.getElementById("sa-btn").disabled = true;
  try {
    await api.streamAudioControl(action);
    showToast(action === "start" ? "Livestream audio recording started" : "Livestream audio recording stopped");
  } catch (err) {
    showToast(`Failed: ${err.message}`);
  } finally {
    saBusy = false;
    refreshStreamAudio();
    setTimeout(refreshStreamAudio, 2000);
  }
}

function saHandleClick() {
  if (!saNow) { saControl("start"); return; }
  showConfirmModal({
    title: "Stop livestream audio recording?",
    message: "This stops the audio-only FLAC recording now. If the stream is live it will not restart until the next stream; press Start to resume.",
    confirmLabel: "Stop",
    onConfirm: () => saControl("stop"),
  });
}

async function refreshStreamAudio() {
  const lamp = document.getElementById("sa-lamp");
  const label = document.getElementById("sa-label");
  const sub = document.getElementById("sa-sub");
  const btn = document.getElementById("sa-btn");
  let r;
  try {
    r = await api.streamAudio();
  } catch (err) {
    r = { available: false, reason: err.message };
  }
  saNow = !!(r.available && r.recording);
  btn.textContent = saNow ? "Stop Recording" : "Start Recording";
  btn.className = `btn widget-relay-btn ${saNow ? "btn-warn" : "btn-primary"}`;
  btn.disabled = saBusy || !!(r.board_recording && !saNow);

  if (!r.available) {
    lamp.className = r.live ? "tally-lamp rec" : "tally-lamp warn";
    label.textContent = r.live ? "Livestream audio status UNKNOWN — stream is live" : "Livestream audio: status unknown";
    sub.textContent = r.reason || "";
    return;
  }
  const mb = r.bytes != null ? `${(r.bytes / 1048576).toFixed(0)} MB` : "";
  if (saNow) {
    const problems = [];
    if (r.overruns) problems.push(`${r.overruns} overrun${r.overruns > 1 ? "s" : ""}`);
    if (r.usb_errors) problems.push(`${r.usb_errors} USB error${r.usb_errors > 1 ? "s" : ""}`);
    if (r.stale) problems.push("monitor silent");
    const info = [r.file, saFmtElapsed(r.elapsed_sec), mb, r.kbps != null ? `${r.kbps} kB/s` : ""].filter(Boolean).join(" · ");
    if (problems.length) {
      lamp.className = "tally-lamp warn";
      label.textContent = `Recording — USB trouble: ${problems.join(", ")}`;
    } else {
      lamp.className = "tally-lamp rec";
      label.textContent = "Recording livestream audio";
    }
    sub.textContent = problems.length ? `${info} · gaps possible, check the file` : info;
  } else if (r.board_recording) {
    lamp.className = "tally-lamp";
    label.textContent = "Board Recording is using the PreSonus";
    sub.textContent = "Stop it (below) to record livestream audio";
  } else if (r.failed) {
    lamp.className = r.live ? "tally-lamp rec" : "tally-lamp warn";
    label.textContent = "Livestream audio recording FAILED";
    sub.textContent = "Is the PreSonus on and connected? Press Start to try again";
  } else if (r.live) {
    lamp.className = "tally-lamp warn";
    label.textContent = "NOT recording livestream audio";
    sub.textContent = "Live — starting automatically (unless you stopped it)";
  } else {
    lamp.className = "tally-lamp";
    label.textContent = "Livestream audio: not recording";
    sub.textContent = "Starts with the stream";
  }
}

function initStreamAudio() {
  document.getElementById("sa-btn").addEventListener("click", saHandleClick);
  refreshStreamAudio();
  setInterval(refreshStreamAudio, 5000);
}
