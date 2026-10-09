// Service log picker — shared by the main dashboard (dashboard.js) and its cockpit panel.
// Moved verbatim out of dashboard.js 2026-10-09; depends only on api.js / ui.js / icons.js.

// ---------- Service log picker ----------

function renderLogPicker(data) {
  const select = document.getElementById("log-unit-select");
  if (select.options.length > 0) return; // build once
  const opts = ['<option value="">Choose a service…</option>'];
  data.groups.forEach((group) => {
    group.units.forEach((entry) => {
      opts.push(`<option value="${entry.unit}">${escapeHtml(entry.display_name)} (${group.label})</option>`);
    });
  });
  select.innerHTML = opts.join("");
  select.addEventListener("change", async () => {
    const unit = select.value;
    const view = document.getElementById("log-view");
    if (!unit) { view.textContent = "Select a service above."; return; }
    view.textContent = "Loading…";
    try {
      const res = await api.logs(unit, 40);
      view.innerHTML = res.lines.length
        ? res.lines.map((l) => `<div>${escapeHtml(l)}</div>`).join("")
        : "<div>No recent log lines.</div>";
      view.scrollTop = view.scrollHeight;
    } catch (err) {
      view.textContent = `Could not load log: ${err.message}`;
    }
  });
}
