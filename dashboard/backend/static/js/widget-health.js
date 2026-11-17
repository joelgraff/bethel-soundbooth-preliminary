// Cockpit panel: system health + quick actions, docked under the camera widget on DP-1.
// A minimal second view onto the same REST endpoints as the main dashboard's health banner
// and quick-action row (dashboard.js renderHealth / renderQuickActions) — not a separate
// authority path. The Start/Stop Livestream action lives in the livestream widget, and
// "Restart Camera Preview" (CMP) is left out because CMP is manual-only now.

const PANEL_SKIP_ACTIONS = new Set(["livestream_start", "camera_restart"]);
let healthLoadedAt = null;

async function loadHealth() {
  let data;
  try {
    data = await api.health();
  } catch (err) {
    const banner = document.getElementById("health-banner");
    banner.classList.remove("good", "warn");
    banner.classList.add("fail");
    document.getElementById("health-headline").textContent = "Health check unavailable";
    document.getElementById("health-icon").innerHTML = ICONS.warningTriangle(28, "var(--fail)");
    document.getElementById("health-sub").textContent = err.message || "Could not reach the health check.";
    return;
  }
  healthLoadedAt = Date.now();
  renderHealth(data);
}

function renderHealth(data) {
  const banner = document.getElementById("health-banner");
  banner.classList.remove("good", "warn", "fail");
  let cls = "good", text = "All Systems Normal", color = "var(--good)";
  if (data.fail > 0) { cls = "fail"; text = "Attention Needed"; color = "var(--fail)"; }
  else if (data.warn > 0) { cls = "warn"; text = "Running With Warnings"; color = "var(--warn)"; }
  else if (data.idle) { text = "Booth Hardware Off"; }  // board + ATEM off, no stream: see the INFO line
  banner.classList.add(cls);
  document.getElementById("health-headline").textContent = text;
  document.getElementById("health-icon").innerHTML = data.fail > 0 || data.warn > 0
    ? ICONS.warningTriangle(28, color)
    : ICONS.checkCircle(28, color);
  document.getElementById("health-sub").innerHTML = `
    <div class="stat-chips">
      <div class="chip good"><b>${data.pass}</b><span>passed</span></div>
      <div class="chip warn"><b>${data.warn}</b><span>warn</span></div>
      <div class="chip fail"><b>${data.fail}</b><span>fail</span></div>
    </div>
    <div style="margin-top:6px;">updated ${timeAgo(healthLoadedAt)}</div>`;

  const issues = (data.checks || []).filter((c) => c.level === "WARN" || c.level === "FAIL" || c.level === "INFO");
  const issuesEl = document.getElementById("health-issues");
  issuesEl.innerHTML = issues.map((issue, i) => {
    const iconColor = issue.level === "FAIL" ? "var(--fail)" : issue.level === "INFO" ? "var(--text-faint)" : "var(--warn)";
    const fix = issue.level === "INFO" ? null : SECTION_QUICK_FIX[issue.section];
    return `
      <div class="health-issue">
        <div style="display:flex; align-items:flex-start; gap:10px;">
          ${ICONS.warningTriangle(16, iconColor)}
          <div style="font-size:12.5px;"><span class="mono" style="color:var(--text-faint); font-size:11px;">${escapeHtml(issue.section)}</span> ${escapeHtml(issue.message)}</div>
        </div>
        ${fix ? `<button class="btn btn-warn btn-sm" data-fix="${i}">Quick Fix</button>` : ""}
      </div>`;
  }).join("");
  issuesEl.querySelectorAll("button[data-fix]").forEach((btn) => {
    const fix = SECTION_QUICK_FIX[issues[Number(btn.dataset.fix)].section];
    btn.addEventListener("click", async () => {
      btn.disabled = true;
      try {
        await api.restart(fix.unit);
        showToast(`Restarted ${fix.unit}`);
        await loadHealth();
      } catch (err) {
        showToast(`Failed: ${err.message}`);
      } finally {
        btn.disabled = false;
      }
    });
  });
}

async function loadQuickActions() {
  let data;
  try {
    data = await api.services();
  } catch (err) {
    return;
  }
  const el = document.getElementById("quick-actions");
  el.innerHTML = data.quick_actions
    .filter((qa) => !PANEL_SKIP_ACTIONS.has(qa.id))
    .map((qa) => {
      const icon = qa.unit.includes("audio-routes") ? ICONS.speaker()
        : qa.unit.includes("display") ? ICONS.tv()
        : ICONS.restart();
      return `
        <button class="btn btn-ghost" data-qa-unit="${escapeHtml(qa.unit)}" data-qa-action="${escapeHtml(qa.action)}">
          ${icon}
          <span>
            <div class="qa-label">${escapeHtml(qa.label)}</div>
            <div class="qa-caption">${escapeHtml(qa.caption || "")}</div>
          </span>
        </button>`;
    }).join("");
  el.querySelectorAll("button[data-qa-unit]").forEach((btn) => {
    btn.addEventListener("click", () => runAction(btn, btn.dataset.qaUnit, btn.dataset.qaAction));
  });
}

async function runAction(btn, unit, action, confirmToken) {
  btn.disabled = true;
  try {
    const fn = action === "restart" ? api.restart : action === "start" ? api.start : api.stop;
    const result = await fn(unit, confirmToken);
    if (result && result.requires_confirmation) {
      showConfirmModal({
        title: `${action[0].toUpperCase()}${action.slice(1)} service?`,
        message: result.message,
        confirmLabel: action[0].toUpperCase() + action.slice(1),
        onConfirm: () => runAction(btn, unit, action, result.confirm_token),
      });
      return;
    }
    showToast(`${unit}: ${action} done`);
    await loadHealth();
  } catch (err) {
    showToast(`Failed: ${err.message}`);
  } finally {
    btn.disabled = false;
  }
}

(async function init() {
  await bootstrapLocalToken();
  await Promise.all([loadHealth(), loadQuickActions()]);
  setInterval(loadHealth, 15000);
})();
