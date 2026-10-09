// Cockpit panel: the service list (state dot + restart / start-stop), docked under the
// livestream widget on DP-1. Same endpoints and confirm-token flow as the main dashboard's
// Services card (dashboard.js renderServices / handleAction), in a narrow single column.

async function loadServices() {
  let data;
  try {
    data = await api.services();
  } catch (err) {
    document.getElementById("svc-summary").textContent = "unavailable";
    return;
  }
  renderServices(data);
}

function renderServices(data) {
  const listEl = document.getElementById("svc-list");
  const byUnit = {};
  data.services.forEach((s) => { byUnit[s.unit] = s; });
  // Keep the operator's scroll position across the poll (innerHTML resets it).
  const savedScrollTop = listEl.scrollTop;

  let html = "";
  let running = 0, total = 0, anyFail = false, anyOther = false;
  data.groups.forEach((group) => {
    html += `<div class="lbl svc-group-label">${escapeHtml(group.label)}</div>`;
    group.units.forEach((entry) => {
      const st = stateOf(byUnit[entry.unit] || {});
      total++;
      if (st.cls === "good") running++;
      if (st.cls === "fail") anyFail = true;
      if (st.cls !== "good") anyOther = true;

      const actions = entry.actions || [];
      let buttons = "";
      if (actions.includes("restart")) {
        buttons += `<button class="icon-btn" data-action="restart" data-unit="${escapeHtml(entry.unit)}" title="Restart">${ICONS.restart()}</button>`;
      }
      if (actions.includes("start") || actions.includes("stop")) {
        const isRunning = st.cls === "good";
        buttons += `<button class="btn ${isRunning ? "btn-ghost" : "btn-primary"} btn-sm" data-action="${isRunning ? "stop" : "start"}" data-unit="${escapeHtml(entry.unit)}">${isRunning ? "Stop" : "Start"}</button>`;
      }
      html += `
        <div class="svc-row" data-row-unit="${escapeHtml(entry.unit)}">
          <div class="svc-dot ${st.cls}"></div>
          <div class="svc-name">${escapeHtml(entry.display_name)}</div>
          <div class="svc-state ${st.cls}">${st.label}</div>
          <div class="svc-actions">${buttons}</div>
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
    await loadServices();
  } catch (err) {
    showToast(`Failed: ${err.message}`);
  } finally {
    if (row) row.classList.remove("is-loading");
  }
}

(async function init() {
  await bootstrapLocalToken();
  await loadServices();
  setInterval(loadServices, 8000);
})();
