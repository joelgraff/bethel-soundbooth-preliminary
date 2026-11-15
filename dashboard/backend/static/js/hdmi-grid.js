// Shared HDMI preview grid — used by the main dashboard (index.html) and by
// any cockpit widget that also needs a glance at the four outputs (see
// widget-livestream.js). Split out of dashboard.js so a widget doesn't have
// to pull in the whole dashboard page's logic just for this piece.
//
// All four tiles poll a real captured JPEG (see dashboard/README.md for the
// capture pipeline): DP-2/DP-3 via Mutter ScreenCast, DP-4/LIVESTREAM via
// dedicated ffmpeg-capture UDP tee legs (:5002 and :5001 respectively —
// each its own port so neither competes with ffplay's :5000 or the SRT
// relay's :5003 for an exclusive unicast reader). DP-1 (the booth's own
// operator screen) is deliberately not shown — lowest value to preview
// remotely, and it's what an operator standing at the booth already sees.

const HDMI_OUTPUTS = [
  { display: "DP-4", name: "Overflow TVs", role: "Program feed to the 2 overflow TVs (chapel / fellowship area)", program: true },
  { display: "LIVESTREAM", name: "SRT relay", role: "Encode leg sent to the SRT relay (Subsplash)" },
  { display: "DP-2", name: "FreeShow Primary", role: "Front (sanctuary main screen)" },
  { display: "DP-3", name: "FreeShow Stage", role: "Stage confidence monitor" },
];

function renderHdmiGrid() {
  const grid = document.getElementById("hdmi-grid");
  grid.innerHTML = HDMI_OUTPUTS.map((o) => `
    <div class="hdmi-tile" id="hdmi-${o.display}">
      ${o.program ? '<div class="hdmi-badge">PROGRAM</div>' : ""}
      <div class="hdmi-dot off" id="hdmi-dot-${o.display}"></div>
      <img class="hdmi-img" id="hdmi-img-${o.display}" style="display:none; width:100%; height:100%; object-fit:cover;">
      <div class="hdmi-placeholder" id="hdmi-placeholder-${o.display}">${ICONS.monitor(36)}</div>
      <div class="hdmi-caption">
        <div class="name"><span class="mono" style="color:var(--text-faint); margin-right:6px;">${escapeHtml(o.display)}</span>${escapeHtml(o.name)}</div>
        <div class="role" id="hdmi-role-${o.display}">${escapeHtml(o.role)}</div>
      </div>
    </div>`).join("");
}

// Keep the last good frame on screen instead of going dark: a frame is fetched whole, checked, and only
// then swapped in (a half-written/failed/404 response leaves the previous picture); when the output
// reports unavailable or fetches keep failing, the old frame stays up for FRAME_HOLD_MS with an amber
// dot and "no new frame Ns" before the tile falls back to the placeholder (2026-10-18).
const FRAME_HOLD_MS = 60000;
const hdmiLast = {};      // display -> ms timestamp of the last frame actually shown
const hdmiBusy = {};      // display -> a fetch is in flight
const hdmiObjUrl = {};    // display -> current blob URL (revoked when replaced)

async function fetchFrame(o, img) {
  const res = await fetch(`/api/outputs/${o.display}/frame.jpg?t=${Date.now()}`, { cache: "no-store" });
  if (!res.ok) throw new Error(`frame ${res.status}`);
  const blob = await res.blob();
  if (blob.size < 500 || !/image\/jpeg/.test(blob.type)) throw new Error("bad frame");
  const url = URL.createObjectURL(blob);
  await new Promise((resolve, reject) => {  // decode off-screen first; a corrupt JPEG rejects here
    const probe = new Image();
    probe.onload = resolve;
    probe.onerror = () => reject(new Error("undecodable frame"));
    probe.src = url;
  }).catch((err) => { URL.revokeObjectURL(url); throw err; });
  if (hdmiObjUrl[o.display]) URL.revokeObjectURL(hdmiObjUrl[o.display]);
  hdmiObjUrl[o.display] = url;
  img.src = url;
  hdmiLast[o.display] = Date.now();
}

async function refreshHdmiTile(o) {
  if (hdmiBusy[o.display]) return;
  hdmiBusy[o.display] = true;
  const img = document.getElementById(`hdmi-img-${o.display}`);
  const placeholder = document.getElementById(`hdmi-placeholder-${o.display}`);
  const roleEl = document.getElementById(`hdmi-role-${o.display}`);
  const dot = document.getElementById(`hdmi-dot-${o.display}`);
  const showFrame = (good, note) => {
    img.style.display = "block";
    placeholder.style.display = "none";
    roleEl.textContent = note ? `${o.role} — ${note}` : o.role;
    dot.className = good ? "hdmi-dot good" : "hdmi-dot warn";
  };
  try {
    let reason = "";
    try {
      const status = await api.outputStatus(o.display);
      if (status.available) {
        await fetchFrame(o, img);
        showFrame(true, "");
        return;
      }
      reason = status.reason || "not available";
    } catch (err) {
      reason = err.message || "no new frame";
    }
    const last = hdmiLast[o.display];
    const age = last ? Date.now() - last : Infinity;
    if (age <= FRAME_HOLD_MS) {
      showFrame(false, `no new frame ${Math.round(age / 1000)}s`);
    } else {
      img.style.display = "none";
      placeholder.style.display = "flex";
      roleEl.textContent = `${o.role} — ${reason}`;
      dot.className = "hdmi-dot off";
    }
  } finally {
    hdmiBusy[o.display] = false;
  }
}

async function loadHdmiGrid() {
  renderHdmiGrid();
  await Promise.all(HDMI_OUTPUTS.map(refreshHdmiTile));
  setInterval(() => HDMI_OUTPUTS.forEach(refreshHdmiTile), 1000);
}
