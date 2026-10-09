// Cockpit panel: what needs attention + a service log viewer. The issue list is the same
// health check the Health panel shows, in compact form (the main dashboard's version jumps to the
// full row above it; a panel has no such row, so each entry here carries its full message).
// The log picker is service-log.js, shared with the main dashboard.

async function loadIssues() {
  const el = document.getElementById("trbl-issues");
  let data;
  try {
    data = await api.health();
  } catch (err) {
    el.innerHTML = `<div style="font-size:12.5px; color:var(--text-muted);">Health check unavailable: ${escapeHtml(err.message)}</div>`;
    return;
  }
  const issues = (data.checks || []).filter((c) => c.level === "WARN" || c.level === "FAIL");
  el.innerHTML = issues.length === 0
    ? `<div style="font-size:12.5px; color:var(--text-muted);">Nothing needs attention.</div>`
    : issues.map((issue) => `
      <div class="issue-row ${issue.level === "FAIL" ? "fail" : "warn"}">
        ${ICONS.warningTriangle(14, issue.level === "FAIL" ? "var(--fail)" : "var(--warn)")}
        <div class="issue-body">
          <div class="issue-title">${escapeHtml(issue.section)}</div>
          <div class="issue-sub" style="white-space:normal;">${escapeHtml(issue.message)}</div>
        </div>
      </div>`).join("");
}

(async function init() {
  await bootstrapLocalToken();
  await loadIssues();
  try {
    renderLogPicker(await api.services());
  } catch (err) {
    document.getElementById("log-view").textContent = `Could not load services: ${err.message}`;
  }
  setInterval(loadIssues, 15000);
})();
