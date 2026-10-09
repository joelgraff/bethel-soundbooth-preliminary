// Soundbooth Control Dashboard — main page logic.
// Everything here reads from the real API in dashboard/backend/app; nothing
// on this page is sample/fake data. Where a subsystem isn't built yet (the AI
// agent bridge) the UI says so instead of faking it.

// HDMI_OUTPUTS + the grid render/refresh/load functions live in hdmi-grid.js
// (shared with widget-livestream.js) — included before this file in
// index.html.

// Unit backing the tally strip's on-air lamp — the exact same service
// renderQuickActions() already reads for the Start/Stop Livestream button,
// so the two can never disagree about whether the program is live.
const RELAY_UNIT = "ffmpeg-srt-relay.service";

// SECTION_QUICK_FIX and stateOf() live in service-state.js (shared with the cockpit panels).

let latestServicesResponse = null;
let latestUnitIndex = {}; // unit -> {display_name, group, ...status}

function tick() {
  const now = new Date().toLocaleString(undefined, {
    weekday: "short", hour: "2-digit", minute: "2-digit",
  });
  document.getElementById("clock").textContent = now;
  document.getElementById("tally-clock").textContent = now;
}
tick();
setInterval(tick, 30000);

// Tally strip. Reads only from state the page already has (latestUnitIndex,
// latestServicesResponse) — called from renderQuickActions() and
// renderHealth() after each of them refreshes, so whichever finishes last on
// a given poll leaves it correct; never a separate fetch of its own.
function updateTally() {
  const lamp = document.getElementById("tally-lamp");
  const label = document.getElementById("tally-label");
  const sub = document.getElementById("tally-sub");
  const relay = latestUnitIndex[RELAY_UNIT];
  const live = relay && relay.active_state === "active";
  lamp.classList.toggle("live", !!live);
  label.textContent = live ? "Program on air" : "Off air";

  // One fact, not several joined with a separator glyph — the bar is slim on
  // purpose, and "the one thing that matters most" means picking one thing:
  // which feed is live while it's live, otherwise how much of the rig is up.
  const prog = HDMI_OUTPUTS.find((o) => o.program);
  if (live && prog) {
    sub.textContent = `${prog.display} feed`;
  } else if (latestServicesResponse) {
    const total = latestServicesResponse.services.length;
    const running = latestServicesResponse.services.filter((s) => stateOf(s).cls === "good").length;
    sub.textContent = `${running} of ${total} services running`;
  } else {
    sub.textContent = "";
  }
}

document.getElementById("logout-btn").addEventListener("click", async () => {
  await api.logout();
  window.location.href = "/login.html";
});

// ---------- Health ----------

let healthLoadedAt = null;

async function loadHealth() {
  let data;
  try {
    data = await api.health();
  } catch (err) {
    renderHealthError(err);
    return;
  }
  healthLoadedAt = Date.now();
  renderHealth(data);
}

function renderHealth(data) {
  const banner = document.getElementById("health-banner");
  const headline = document.getElementById("health-headline");
  const sub = document.getElementById("health-sub");
  const iconEl = document.getElementById("health-icon");
  const issuesEl = document.getElementById("health-issues");

  banner.classList.remove("good", "warn", "fail");
  let cls = "good", text = "All Systems Normal", color = "var(--good)";
  if (data.fail > 0) { cls = "fail"; text = "Attention Needed"; color = "var(--fail)"; }
  else if (data.warn > 0) { cls = "warn"; text = "Running With Warnings"; color = "var(--warn)"; }
  banner.classList.add(cls);
  headline.textContent = text;
  iconEl.innerHTML = data.fail > 0 || data.warn > 0
    ? ICONS.warningTriangle(32, color)
    : ICONS.checkCircle(32, color);
  // Stat chips, not a dot-joined "N passed · N warnings · N failures" line —
  // three discrete numbers scan faster than one prose sentence when this is
  // what gets glanced at mid-service.
  sub.innerHTML = `
    <div class="stat-chips">
      <div class="chip good"><b>${data.pass}</b><span>passed</span></div>
      <div class="chip warn"><b>${data.warn}</b><span>warning${data.warn === 1 ? "" : "s"}</span></div>
      <div class="chip fail"><b>${data.fail}</b><span>failure${data.fail === 1 ? "" : "s"}</span></div>
    </div>
    <div style="margin-top:6px;">updated ${timeAgo(healthLoadedAt)}</div>`;

  issuesEl.classList.remove("stale");

  const issues = (data.checks || []).filter((c) => c.level === "WARN" || c.level === "FAIL");
  issuesEl.innerHTML = issues.map((issue) => {
    const iconColor = issue.level === "FAIL" ? "var(--fail)" : "var(--warn)";
    const fix = SECTION_QUICK_FIX[issue.section];
    return `
      <div class="health-issue" id="health-issue-${escapeHtml(issue.section)}">
        <div style="display:flex; align-items:center; gap:12px;">
          ${ICONS.warningTriangle(18, iconColor)}
          <div style="font-size:13.5px;"><span class="mono" style="color:var(--text-faint); font-size:11px;">${escapeHtml(issue.section)}</span> &nbsp;${escapeHtml(issue.message)}</div>
        </div>
        ${fix ? `<button class="btn btn-warn btn-sm">Quick Fix</button>` : ""}
      </div>`;
  }).join("");

  // Wire quick-fix buttons — zip against only the issues that got a
  // button (querySelectorAll only finds those), not the full issues list,
  // or the two would drift out of alignment as soon as one issue has no fix.
  const issuesWithFix = issues.filter((issue) => SECTION_QUICK_FIX[issue.section]);
  issuesEl.querySelectorAll("button.btn-warn").forEach((btn, i) => {
    const fix = SECTION_QUICK_FIX[issuesWithFix[i].section];
    btn.addEventListener("click", async () => {
      btn.disabled = true;
      try {
        await api.restart(fix.unit);
        showToast(`Restarted ${fix.unit}`);
        await Promise.all([loadHealth(), loadServices()]);
      } catch (err) {
        showToast(`Failed: ${err.message}`);
      } finally {
        btn.disabled = false;
      }
    });
  });

  renderTroubleshooting(issues);
  updateTally();
}

function renderHealthError(err) {
  const banner = document.getElementById("health-banner");
  banner.classList.remove("good", "warn");
  banner.classList.add("fail");
  document.getElementById("health-headline").textContent = "Health check unavailable";
  document.getElementById("health-icon").innerHTML = ICONS.warningTriangle(32, "var(--fail)");
  document.getElementById("health-sub").textContent = err.message || "Could not reach the health check.";

  // The banner above is the only thing this function used to touch — the
  // detailed issue lists below kept showing whatever they last loaded with no
  // indication it might no longer be current, which is actively misleading
  // during exactly the moment (a backend hiccup) an operator needs to trust
  // this page. Mark them stale instead of leaving them looking live.
  [document.getElementById("health-issues"), document.getElementById("trbl-issues")].forEach((el) => {
    if (!el || !el.children.length || el.classList.contains("stale")) return;
    el.classList.add("stale");
    const notice = document.createElement("div");
    notice.className = "stale-notice";
    notice.textContent = "Health check unavailable — showing last known status.";
    el.prepend(notice);
  });
}

function renderTroubleshooting(issues) {
  const el = document.getElementById("trbl-issues");
  el.classList.remove("stale");
  if (issues.length === 0) {
    el.innerHTML = `<div style="font-size:12.5px; color:var(--text-muted);">Nothing needs attention.</div>`;
    return;
  }
  // A compact index, not a second full copy of "Attention Needed" above (same
  // full message + Quick Fix button already live there — repeating both here
  // was pure duplication). issue-sub is single-line/truncated by CSS; the full
  // message is still in the title tooltip, and a click jumps to and briefly
  // highlights the matching row up top rather than repeating it.
  el.innerHTML = issues.map((issue) => `
    <div class="issue-row ${issue.level === "FAIL" ? "fail" : "warn"}" data-jump-section="${escapeHtml(issue.section)}" title="${escapeHtml(issue.message)}">
      ${ICONS.warningTriangle(14, issue.level === "FAIL" ? "var(--fail)" : "var(--warn)")}
      <div class="issue-body">
        <div class="issue-title">${escapeHtml(issue.section)}</div>
        <div class="issue-sub">${escapeHtml(issue.message)}</div>
      </div>
    </div>`).join("");

  el.querySelectorAll("[data-jump-section]").forEach((row) => {
    row.addEventListener("click", () => {
      const target = document.getElementById(`health-issue-${row.dataset.jumpSection}`);
      if (!target) return;
      target.scrollIntoView({ behavior: "smooth", block: "center" });
      target.classList.add("flash-highlight");
      setTimeout(() => target.classList.remove("flash-highlight"), 1500);
    });
  });
}

// ---------- Services ----------

async function loadServices() {
  let data;
  try {
    data = await api.services();
  } catch (err) {
    return;
  }
  latestServicesResponse = data;
  latestUnitIndex = {};
  data.services.forEach((s) => { latestUnitIndex[s.unit] = s; });
  renderServices(data);
  renderQuickActions(data);
  renderLogPicker(data);
}

function renderServices(data) {
  const listEl = document.getElementById("svc-list");
  const byUnit = latestUnitIndex;
  // Rebuilding via innerHTML resets scrollTop to 0 — this runs on an 8s poll,
  // so without saving/restoring it an operator scrolled down to check on a
  // service below the fold gets snapped back to the top before they can read it.
  const savedScrollTop = listEl.scrollTop;

  let html = "";
  let running = 0, total = 0, anyFail = false, anyOther = false;
  data.groups.forEach((group) => {
    html += `<div class="lbl svc-group-label">${escapeHtml(group.label)}</div>`;
    group.units.forEach((entry) => {
      const svc = byUnit[entry.unit] || {};
      const st = stateOf(svc);
      total++;
      if (st.cls === "good") running++;
      if (st.cls === "fail") anyFail = true;
      if (st.cls !== "good") anyOther = true;

      const actions = entry.actions || [];
      let actionButtons = "";
      if (actions.includes("restart")) {
        actionButtons += `<button class="icon-btn" data-action="restart" data-unit="${entry.unit}" title="Restart">${ICONS.restart()}</button>`;
      }
      if (actions.includes("start") || actions.includes("stop")) {
        const isRunning = st.cls === "good";
        const nextAction = isRunning ? "stop" : "start";
        const label = isRunning ? "Stop" : "Start";
        actionButtons += `<button class="btn ${isRunning ? "btn-ghost" : "btn-primary"} btn-sm" data-action="${nextAction}" data-unit="${entry.unit}">${label}</button>`;
      }

      html += `
        <div class="svc-row" data-row-unit="${entry.unit}">
          <div class="svc-dot ${st.cls}"></div>
          <div class="svc-name">
            <a href="/service.html?unit=${encodeURIComponent(entry.unit)}">${escapeHtml(entry.display_name)}</a>
            <span class="svc-unit mono">${escapeHtml(entry.unit.replace(".service", ""))}</span>
          </div>
          <div class="svc-state ${st.cls}">${st.label}</div>
          <div class="svc-actions">${actionButtons}</div>
        </div>`;
    });
  });
  listEl.innerHTML = html;
  listEl.scrollTop = savedScrollTop;

  const summaryEl = document.getElementById("svc-summary");
  summaryEl.textContent = `${running} of ${total} running`;
  summaryEl.className = "pill " + (anyFail ? "pill-fail" : anyOther ? "pill-warn" : "pill-good");

  listEl.querySelectorAll("button[data-action]").forEach((btn) => {
    btn.addEventListener("click", () => handleAction(btn.dataset.unit, btn.dataset.action));
  });
}

async function handleAction(unit, action, confirmToken) {
  const row = document.querySelector(`[data-row-unit="${CSS.escape(unit)}"]`);
  if (row) row.classList.add("is-loading");
  try {
    let result;
    if (action === "restart") result = await api.restart(unit);
    else if (action === "start") result = await api.start(unit, confirmToken);
    else result = await api.stop(unit, confirmToken);

    if (result && result.requires_confirmation) {
      showConfirmModal({
        title: action === "start" ? "Start service?" : "Stop service?",
        message: result.message,
        confirmLabel: action === "start" ? "Start" : "Stop",
        onConfirm: () => handleAction(unit, action, result.confirm_token),
      });
      return;
    }
    showToast(`${unit}: ${action} done`);
    await Promise.all([loadServices(), loadHealth()]);
  } catch (err) {
    showToast(`Failed: ${err.message}`);
  } finally {
    if (row) row.classList.remove("is-loading");
  }
}

function renderQuickActions(data) {
  const el = document.getElementById("quick-actions");
  el.innerHTML = data.quick_actions.map((qa) => {
    const svc = latestUnitIndex[qa.unit] || {};
    const isRelay = qa.id === "livestream_start";
    let action = qa.action, label = qa.label, caption = qa.caption, primary = false;
    if (isRelay) {
      const isRunning = svc.active_state === "active";
      action = isRunning ? "stop" : "start";
      label = isRunning ? "Stop Livestream" : "Start Livestream";
      caption = isRunning ? "Currently live" : "Currently off";
      primary = !isRunning;
    }
    const icon = qa.unit.includes("srt-relay") ? ICONS.broadcast()
      : qa.unit.includes("audio-routes") ? ICONS.speaker()
      : qa.unit.includes("display") ? ICONS.tv()
      : ICONS.camera();
    return `
      <button class="btn ${primary ? "btn-primary" : "btn-ghost"}" data-qa-unit="${qa.unit}" data-qa-action="${action}">
        ${icon}
        <span>
          <div class="qa-label">${escapeHtml(label)}</div>
          <div class="qa-caption">${escapeHtml(caption)}</div>
        </span>
      </button>`;
  }).join("");

  el.querySelectorAll("button[data-qa-unit]").forEach((btn) => {
    btn.addEventListener("click", () => handleAction(btn.dataset.qaUnit, btn.dataset.qaAction));
  });
  updateTally();
}

// ---------- A/V sync calibration ----------
// Rolled into the dashboard specifically so it can coordinate with the DP-4
// preview capture over the shared :5002 UDP tee instead of racing it — see
// dashboard/backend/app/calibrate.py.

document.getElementById("calibrate-btn").addEventListener("click", runCalibration);

async function runCalibration() {
  const btn = document.getElementById("calibrate-btn");
  const resultEl = document.getElementById("calibrate-result");
  btn.disabled = true;
  btn.textContent = "Running… (~12s, DP-4 preview will pause)";
  resultEl.style.display = "none";
  try {
    const data = await api.calibrate();
    const interp = data.interpret;
    let cls = "good", label = "In sync";
    if (interp.verdict === "no_markers") {
      cls = "warn";
      label = "No calibration pattern detected";
    } else if (!interp.in_sync) {
      cls = "warn";
      label = interp.verdict === "audio_late" ? "Audio is late" : "Audio is early";
    }
    resultEl.style.background = cls === "good" ? "var(--good-bg)" : "var(--warn-bg)";
    resultEl.style.border = `1px solid ${cls === "good" ? "var(--good-border)" : "var(--warn-border)"}`;
    const suggested = interp.suggested_delay_meaningful !== false
      ? ` · Suggested: ${interp.suggested_delay_sec}s`
      : "";
    resultEl.innerHTML = `
      <div style="font-weight:700; margin-bottom:4px;">${escapeHtml(label)}</div>
      <div>${escapeHtml(interp.note || "")}</div>
      <div style="margin-top:6px; color:var(--text-muted);">Current delay: ${interp.current_delay_sec}s${suggested}</div>
      <div style="margin-top:4px; font-size:11px; color:var(--text-faint);">Applying a new delay is a manual step (edit the config, restart the program encode) — not done automatically from here.</div>`;
    resultEl.style.display = "block";
  } catch (err) {
    resultEl.style.background = "var(--fail-bg)";
    resultEl.style.border = "1px solid var(--fail-border)";
    resultEl.textContent = `Calibration failed: ${err.message}`;
    resultEl.style.display = "block";
  } finally {
    btn.disabled = false;
    btn.textContent = "Run A/V Sync Check";
  }
}

// Service log picker, board recording and livestream schedule live in service-log.js,
// recording.js and schedule.js (shared with the cockpit panels).

// ---------- init ----------

(async function init() {
  await bootstrapLocalToken();
  await Promise.all([loadHealth(), loadServices(), loadHdmiGrid(), initRecording(), initSchedule()]);
  connectAgentChat();
  setInterval(() => { loadHealth(); loadServices(); }, 8000);
})();
