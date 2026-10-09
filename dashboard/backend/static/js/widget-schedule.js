// Cockpit panel: the Livestream Schedule card on its own (logic in schedule.js, shared with the
// main dashboard). Tiled on the `panels` workspace of DP-1.
(async function init() {
  await bootstrapLocalToken();
  await initSchedule();
})();
