// Cockpit panel: the Board Recording card on its own (logic in recording.js, shared with the
// main dashboard). Tiled on the `panels` workspace of DP-1.
(async function init() {
  await bootstrapLocalToken();
  await initRecording();
  initStreamAudio();
})();
