// Shared by the main dashboard (dashboard.js) and the cockpit panels (widget-health.js,
// widget-services.js) so the two views can never disagree about a service's state or which
// health issues get a Quick Fix button.

// Best-effort mapping from a health-check "section" (the exact strings
// soundbooth-health.sh's log_result calls use — verified against
// audio-routing/scripts/soundbooth-health.sh, not guessed) to a real
// quick-fix action. Left out entirely (no button) for anything hardware/
// network — restarting a service won't fix an unplugged cable or a
// powered-off camera. Two of these keys were silently dead until this
// review (never matched a real section name, so their buttons never
// rendered): one for the CMP camera preview (CMP removed 2026-11-17), and
// "displays" — meant for xrandr/monitor-connectivity checks, which are
// hardware-only (no monitor detected, connector down, XAUTHORITY unset) —
// was removed rather than renamed, since restarting ffmpeg-display.service
// genuinely can't fix any of those, matching the principle above.
const SECTION_QUICK_FIX = {
  "audio": { unit: "ensure-audio-routes.service", action: "restart" },
  "foh-graph": { unit: "ensure-audio-routes.service", action: "restart" },
  "video": { unit: "ffmpeg-display.service", action: "restart" },
};

function stateOf(svc) {
  if (svc.active_state === "active") return { cls: "good", label: "Running" };
  // A unit built to retry until its hardware shows up (FOH bridge, board off) is waiting, not starting or broken.
  if (svc.active_state === "activating" && svc.sub_state === "auto-restart" && svc.waiting_label) return { cls: "off", label: svc.waiting_label };
  if (svc.active_state === "activating") return { cls: "warn", label: "Starting" };
  if (svc.active_state === "failed" || svc.result === "exit-code") return { cls: "fail", label: "Failed" };
  return { cls: "off", label: "Stopped" };
}
