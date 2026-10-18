// Cockpit panel: Health / Services / Troubleshooting as tabs in one window (left column, under the
// camera). Each tab is the existing widget page in an iframe (same origin, same session), so those
// pages stay the single implementation; they can still be opened on their own.
// The Health tab carries a badge so a problem is visible while another tab is showing.

const TABS = ["health", "services", "troubleshooting"];
const TAB_KEY = "soundbooth.opsTab";

function savedTab() {
  try {
    const t = localStorage.getItem(TAB_KEY);
    if (TABS.includes(t)) return t;
  } catch (_) { /* storage unavailable: default tab */ }
  return "health";
}

function showTab(name) {
  document.querySelectorAll(".ops-tab").forEach((b) => b.classList.toggle("active", b.dataset.tab === name));
  document.querySelectorAll(".ops-frame").forEach((f) => f.classList.toggle("active", f.dataset.tab === name));
  try { localStorage.setItem(TAB_KEY, name); } catch (_) { /* ignore */ }
}

async function refreshBadge() {
  const badge = document.getElementById("ops-badge");
  try {
    const data = await api.health();
    const checks = data.checks || [];
    const fail = checks.filter((c) => c.level === "FAIL").length;
    const warn = checks.filter((c) => c.level === "WARN").length;
    badge.hidden = fail + warn === 0;
    badge.textContent = String(fail + warn);
    badge.className = `ops-badge ${fail ? "fail" : "warn"}`;
  } catch (_) {
    badge.hidden = true;
  }
}

(async function init() {
  await bootstrapLocalToken(); // sets the session cookie the framed pages rely on
  document.querySelectorAll(".ops-tab").forEach((b) => b.addEventListener("click", () => showTab(b.dataset.tab)));
  document.querySelectorAll(".ops-frame").forEach((f) => { f.src = `/widget-${f.dataset.tab}.html`; });
  showTab(savedTab());
  refreshBadge();
  setInterval(refreshBadge, 15000);
})();
