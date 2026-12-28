// Sermon podcast wizard (widget-podcast.html): pick a prepared service recording, check the suggested
// start/end by ear, pick the intro, title it, make the MP3. Backend: app/podcast.py (/api/podcast/*).
// Edits are kept per recording in localStorage until the episode is made.
(function () {
  const $ = (id) => document.getElementById(id);
  const player = $("player");
  const aux = $("aux");
  const ZOOM_HALF = 30; // default: seconds either side of the centre of each zoom pane
  const ZOOM_STEPS = [2.5, 5, 10, 15, 30, 60, 120];  // half-widths a pane can show; the waveform has 20 peaks/s, so 2.5 s (100 peaks) is as close as it gets
  let S = null;         // current recording: {id, prep, peaks, pps, duration, words, tin, tout, ...}
  let stopAt = null;
  let renderPoll = null;

  const fmt = (t, dec = 1) => {
    if (t == null || isNaN(t)) return "–";
    const neg = t < 0; t = Math.abs(t);
    t = Math.round(t * 10 ** dec) / 10 ** dec;  // round first: 59.97 s is 1:00.0, not 0:60.0
    const h = Math.floor(t / 3600), m = Math.floor((t % 3600) / 60), s = t % 60;
    const ss = s.toFixed(dec).padStart(dec ? dec + 3 : 2, "0");
    return (neg ? "−" : "") + (h ? `${h}:${String(m).padStart(2, "0")}:${ss}` : `${m}:${ss}`);
  };
  const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
  const css = (name) => getComputedStyle(document.documentElement).getPropertyValue(name).trim();
  const esc = (s) => String(s ?? "").replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const draftKey = (id) => `podcast-draft:${id}`;
  // Same shape as the published episodes: "Title (Acts 3:1-10)" and "Pastor <name>" + the church line.
  const CHURCH_LINE = "Bethel Church, Dixon, IL";
  const defaultTitle = (p) => (p.title ? p.title + (p.scripture ? ` (${p.scripture})` : "") : "");
  // First line of the description names the speaker ("Pastor Nathan Kennedy": the intro's name). A description carried
  // over from an earlier episode or typed by hand keeps its other lines; only a "Pastor …" first line is swapped.
  const speakerLine = (intro) => (intro ? `Pastor ${intro}` : "");
  function withSpeaker(desc, intro) {
    const line = speakerLine(intro);
    if (!line) return desc;
    const lines = String(desc || "").split("\n");
    if (/^Pastor\s.+$/.test(lines[0])) lines[0] = line; else lines.unshift(line);
    return lines.join("\n");
  }
  const defaultDesc = (intro) => (intro ? `Pastor ${intro}\n${CHURCH_LINE}` : CHURCH_LINE);

  // ---- list ------------------------------------------------------------------------------------------
  async function loadList(keep) {
    let data;
    try { data = await apiFetch("/api/podcast/recordings"); }
    catch (e) { $("empty").textContent = `Could not load recordings: ${e.message}`; return; }
    const pick = $("pick");
    const prev = keep || pick.value;
    pick.innerHTML = "";
    for (const r of data.recordings) {
      const d = r.date ? new Date(r.date + "T12:00:00") : null;
      const day = d ? d.toLocaleDateString(undefined, { weekday: "short", month: "short", day: "numeric", year: "numeric" }) : r.id;
      const state = r.status === "ready" ? "" : r.status === "transcribing" ? " (still preparing)" : " (could not prepare)";
      const done = r.episode ? "  ✓ episode saved" : "";
      const src = r.source_kind === "atem" ? "  [ATEM]" : r.source_kind === "import" ? "  [download]" : "";
      const o = document.createElement("option");
      o.value = r.id;
      o.textContent = `${day} — ${r.title || "untitled"}${state}${done}${src}`;
      pick.appendChild(o);
    }
    if (!data.recordings.length) {
      $("empty").textContent = "No service recordings are prepared yet. They appear here a few minutes after a service.";
      $("empty").style.display = ""; $("main").style.display = "none";
      return;
    }
    if (prev && [...pick.options].some((o) => o.value === prev)) pick.value = prev;
    await open(pick.value);
  }

  // ---- open one recording ----------------------------------------------------------------------------
  async function open(id) {
    clearInterval(renderPoll); renderPoll = null;
    player.pause(); aux.pause();
    $("empty").textContent = "Loading…"; $("empty").style.display = ""; $("main").style.display = "none";
    const g = await apiFetch(`/api/podcast/${encodeURIComponent(id)}`);
    const tr = await apiFetch(`/api/podcast/${encodeURIComponent(id)}/transcript`).catch(() => ({ words: [] }));
    const p = g.prep;
    S = {
      id, prep: p, peaks: g.waveform.peaks || [], pps: g.waveform.peaks_per_sec || 20,
      duration: p.duration || g.waveform.duration || 0, words: tr.words || [],
      sugIn: p.suggested_in, sugOut: p.suggested_out, episode: g.episode,
    };
    const last = (g.render && g.render.choices) || {};
    let draft = {};
    try { draft = JSON.parse(localStorage.getItem(draftKey(id)) || "{}"); } catch (_) { /* none */ }
    S.tin = draft.tin ?? last.in ?? p.suggested_in ?? 0;
    S.tout = draft.tout ?? last.out ?? p.suggested_out ?? S.duration;
    S.view = { in: S.tin, out: S.tout };   // centre of each zoom pane; follows the marker only at the edges
    S.zh = { in: ZOOM_HALF, out: ZOOM_HALF };   // half-width of each zoom pane, seconds (the zoom buttons / ctrl+wheel change it)

    // intro list
    const intro = $("intro");
    intro.innerHTML = '<option value="">— pick the intro —</option>' +
      g.intros.map((n) => `<option>${esc(n)}</option>`).join("");
    intro.value = draft.intro ?? last.intro ?? p.intro ?? "";
    $("why-intro").textContent = p.intro_reason ? `Suggested because ${p.intro_reason}.` : "No suggestion: pick the speaker's intro.";
    $("title").value = draft.title ?? last.title ?? defaultTitle(p);
    $("desc").value = withSpeaker(draft.description ?? last.description ?? defaultDesc(intro.value), intro.value);
    S.descAuto = draft.description == null && last.description == null;
    $("fade-in").value = draft.fade_in ?? last.fade_in ?? 1.5;
    $("fade-out").value = draft.fade_out ?? last.fade_out ?? p.suggested_fade_out ?? 3;
    $("why-in").textContent = p.in_reason ? `start suggested from ${p.in_reason}` : "";
    $("why-in").title = [p.in_reason, p.out_reason].filter(Boolean).join("\n");

    const flags = $("flags");
    const fl = [...(p.flags || [])];
    if (p.status === "transcribing") fl.unshift("This recording is still being prepared; the suggestions may still change.");
    if (p.status === "failed") fl.unshift(`Preparing this recording failed: ${p.error || "unknown error"}`);
    flags.innerHTML = fl.length ? `<div class="flag">${fl.map(esc).join(" · ")}</div>` : "";

    $("empty").style.display = "none"; $("main").style.display = "flex";
    showResult(g.render, g.episode);
    if (g.render && g.render.state === "running") pollRender();
    redraw();
    loadAudio(id);  // the waveform does not need the audio; it may take ~20 s to be ready
  }

  async function loadAudio(id) {
    const url = `/api/podcast/${encodeURIComponent(id)}/audio`;
    player.removeAttribute("src"); player.load();
    for (let i = 0; i < 60 && S && S.id === id; i++) {
      const r = await fetch(url, { headers: { Range: "bytes=0-0" }, credentials: "same-origin" });
      if (r.status === 202) {
        $("audio-note").textContent = "Making a listening copy of the recording (about 20 s)…";
        await new Promise((res) => setTimeout(res, 4000));
        continue;
      }
      if (!r.ok) { $("audio-note").textContent = `Cannot play this recording: ${r.status}`; return; }
      player.src = url;
      $("audio-note").textContent = "";
      return;
    }
  }

  function saveDraft() {
    if (!S) return;
    localStorage.setItem(draftKey(S.id), JSON.stringify({
      tin: S.tin, tout: S.tout, intro: $("intro").value, title: $("title").value, description: S.descAuto ? undefined : $("desc").value,
      fade_in: Number($("fade-in").value), fade_out: Number($("fade-out").value),
    }));
  }

  // ---- drawing ---------------------------------------------------------------------------------------
  function prepCanvas(c) {
    const dpr = window.devicePixelRatio || 1;
    const w = c.clientWidth, h = c.clientHeight;
    if (c.width !== Math.round(w * dpr) || c.height !== Math.round(h * dpr)) {
      c.width = Math.round(w * dpr); c.height = Math.round(h * dpr);
    }
    const ctx = c.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);
    return [ctx, w, h];
  }

  function drawWave(ctx, w, h, t0, t1, color, linear) {
    const n = S.peaks.length, mid = h / 2;
    ctx.fillStyle = color;
    for (let x = 0; x < w; x++) {
      const a = Math.floor(((t0 + (t1 - t0) * x / w)) * S.pps);
      const b = Math.max(a + 1, Math.floor(((t0 + (t1 - t0) * (x + 1) / w)) * S.pps));
      let m = 0;
      for (let i = Math.max(a, 0); i < Math.min(b, n); i++) if (S.peaks[i] > m) m = S.peaks[i];
      // dB scale (-54..0 dBFS) so quiet talk is still visible next to the loud music
      const v = linear ? m : m > 0 ? clamp((20 * Math.log10(m) + 54) / 54, 0, 1) : 0;
      const y = Math.max(1, v * (h / 2 - 4));
      ctx.fillRect(x, mid - y, 1, y * 2);
    }
  }

  function vline(ctx, x, h, color, width = 2, dash) {
    ctx.save(); ctx.strokeStyle = color; ctx.lineWidth = width;
    if (dash) ctx.setLineDash(dash);
    ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, h); ctx.stroke(); ctx.restore();
  }

  function redraw() {
    if (!S) return;
    const accent = css("--accent"), muted = css("--text-faint"), wave = css("--text-muted"), good = css("--good");
    const now = player.currentTime || 0;
    // overview
    {
      const [ctx, w, h] = prepCanvas($("overview"));
      const X = (t) => t / S.duration * w;
      ctx.fillStyle = css("--accent-bg");
      ctx.fillRect(X(S.tin), 0, X(S.tout) - X(S.tin), h);
      drawWave(ctx, w, h, 0, S.duration, wave, true);  // linear: songs stand out from talk
      const ev = S.prep.evidence || {};
      if (ev.stream_stop) vline(ctx, X(ev.stream_stop), h, muted, 1, [4, 4]);
      if (ev.slide != null) vline(ctx, X(ev.slide), h, good, 1, [2, 3]);
      vline(ctx, X(S.tin), h, accent, 2); vline(ctx, X(S.tout), h, accent, 2);
      vline(ctx, X(now), h, css("--text"), 1);
      ctx.fillStyle = muted; ctx.font = "11px IBM Plex Mono, monospace";
      for (let t = 600; t < S.duration; t += 600) ctx.fillText(fmt(t, 0), X(t) + 3, h - 4);
    }
    for (const which of ["in", "out"]) {
      const c = $(`z-${which}`);
      const center = which === "in" ? S.tin : S.tout;   // the marker
      const t0 = S.view[which] - S.zh[which], t1 = S.view[which] + S.zh[which];
      const [ctx, w, h] = prepCanvas(c);
      const X = (t) => (t - t0) / (t1 - t0) * w;
      ctx.fillStyle = css("--bg");
      ctx.fillRect(0, 0, w, h);
      // cut part darker, kept part lit
      ctx.fillStyle = css("--accent-bg");
      if (which === "in") ctx.fillRect(X(center), 0, w - X(center), h);
      else ctx.fillRect(0, 0, X(center), h);
      drawWave(ctx, w, h, t0, t1, wave);
      // time ticks: a spacing that gives about 6-12 of them whatever the zoom
      ctx.fillStyle = muted; ctx.font = "10px IBM Plex Mono, monospace";
      const tickStep = [0.25, 0.5, 1, 2, 5, 10, 20, 30, 60].find((d) => (t1 - t0) / d <= 12) || 60;
      for (let s = Math.ceil(t0 / tickStep) * tickStep; s <= t1; s += tickStep) {
        vline(ctx, X(s), 6, muted, 1);
        ctx.fillText(fmt(s, tickStep < 1 ? 2 : tickStep < 5 ? 1 : 0), X(s) + 3, 12);
      }
      const fadeLen = Number($(which === "in" ? "fade-in" : "fade-out").value) || 0;
      if (fadeLen) {
        ctx.fillStyle = css("--accent-border");
        const xa = which === "in" ? X(center) : X(center - fadeLen), xb = which === "in" ? X(center + fadeLen) : X(center);
        ctx.fillRect(xa, h - 5, xb - xa, 5);
      }
      vline(ctx, X(center), h, accent, 3);
      if (now >= t0 && now <= t1) vline(ctx, X(now), h, css("--text"), 1);
      // panned away from the marker: say which way it is
      if (center < t0 || center > t1) {
        ctx.fillStyle = accent; ctx.font = "11px IBM Plex Mono, monospace";
        const label = center < t0 ? `◀ ${fmt(center)}` : `${fmt(center)} ▶`;
        ctx.fillText(label, center < t0 ? 6 : w - 6 - ctx.measureText(label).width, h - 8);
      }
      const zl = $(`zl-${which}`);
      if (zl) zl.textContent = `${fmt(t0, S.zh[which] < 5 ? 2 : 1)} – ${fmt(t1, S.zh[which] < 5 ? 2 : 1)}`;   // what is on screen
    }
    $("t-in").textContent = fmt(S.tin);
    $("t-out").textContent = fmt(S.tout);
    $("length").textContent = `Sermon length ${fmt(S.tout - S.tin, 0)} (+ intro)`;
    drawWords();
    tick();
  }

  function drawWords() {
    const box = (id, which, from, to, mark, after) => {
      // panned away from the marker: show the words of what is on screen (never less than the usual window)
      const v = S.view[which], z = S.zh[which];
      from = Math.min(from, v - z - 3); to = Math.max(to, v + z + 3);
      // skip whisper's sound labels ("applauding)", "music)"): the "(" half was already dropped
      const ws = S.words.filter((w) => w[0] >= from && w[0] <= to && (!/\)$/.test(w[2]) || w[2].includes("(")));
      const el = $(id);
      if (!ws.length) { el.innerHTML = '<span class="hint">(no transcript here)</span>'; return; }
      let marked = false;
      el.innerHTML = ws.map((w) => {
        let cls = after(w) ? "after" : "";
        if (!marked && mark(w)) { cls = "mark"; marked = true; }
        return `<span data-t="${w[0]}" class="${cls}" title="${fmt(w[0])}">${esc(w[2])}</span>`;
      }).join(" ");
      // keep the highlighted word in sight (scroll the box, not the page); panned away from it: the word at the pane's centre
      let m = el.querySelector(".mark");
      const mt = which === "in" ? S.tin : S.tout;
      if (!m || Math.abs(mt - v) > z) {
        const spans = [...el.querySelectorAll("span[data-t]")];
        m = spans.find((x) => Number(x.dataset.t) >= v) || spans[spans.length - 1] || m;
      }
      if (m) el.scrollTop = Math.max(0, m.offsetTop - el.offsetTop - el.clientHeight / 2);
    };
    box("w-in", "in", S.tin - 25, S.tin + 35, (w) => w[0] >= S.tin, (w) => w[0] >= S.tin);
    box("w-out", "out", S.tout - 40, S.tout + 15, (w) => w[0] >= S.tout, (w) => w[0] < S.tout);
  }

  function tick() {
    $("clock").textContent = `${fmt(player.currentTime || 0)} / ${fmt(S ? S.duration : 0, 0)}`;
    $("play").textContent = player.paused ? "▶ Play" : "❚❚ Pause";
    document.querySelectorAll("[data-stop]").forEach((b) => { b.disabled = player.paused; });
  }

  // ---- interaction -----------------------------------------------------------------------------------
  function setMark(which, t, dragging) {
    if (which === "in") S.tin = clamp(t, 0, S.tout - 60);
    else S.tout = clamp(t, S.tin + 60, S.duration);
    const m = which === "in" ? S.tin : S.tout, v = S.view[which], z = S.zh[which];
    if (dragging) {
      // dragged past an edge: scroll the waveform just enough to keep the line at that edge
      if (m < v - z) S.view[which] = m + z;
      if (m > v + z) S.view[which] = m - z;
    } else if (m < v - z + Math.min(2, z / 4) || m > v + z - Math.min(2, z / 4)) {
      S.view[which] = m;   // jumped out of view (word click, suggestion, playhead): centre on it
    }
    saveDraft(); redraw();
  }

  // ---- zoom panes: pan, zoom, back to the marker ---------------------------------------------------------
  // Panning slides the waveform under the yellow line: the line stays where it is on screen and the start/end time it
  // marks moves with the audio (v0 / m0 = the view centre and marker time when the pan began; dt = how far to slide,
  // seconds). Stops at the limits (the start can't go past 0 or the end, the end not within a minute of the start).
  function panWithMarker(which, v0, m0, dt) {
    const lo = which === "in" ? 0 : S.tin + 60, hi = which === "in" ? S.tout - 60 : S.duration;
    const m = clamp(m0 + dt, lo, hi);
    if (which === "in") S.tin = m; else S.tout = m;
    S.view[which] = v0 + (m - m0);
    saveDraft(); redraw();
  }
  function panBy(which, dt) {
    if (!S) return;
    panWithMarker(which, S.view[which], which === "in" ? S.tin : S.tout, dt);
  }
  // dir +1 = zoom in (narrower), -1 = zoom out. anchor (a time in the pane) stays under the pointer; default: the centre.
  function zoomBy(which, dir, anchor) {
    if (!S) return;
    const cur = S.zh[which];
    let i = ZOOM_STEPS.findIndex((z) => z >= cur - 1e-6);
    if (i < 0) i = ZOOM_STEPS.length - 1;
    const next = ZOOM_STEPS[clamp(i - dir, 0, ZOOM_STEPS.length - 1)];
    if (next === cur) return;
    const v = S.view[which];
    const a = anchor == null ? v : anchor;
    const frac = (a - (v - cur)) / (2 * cur);          // where the anchor sits across the pane, 0..1
    S.zh[which] = next;
    S.view[which] = clamp(a - frac * 2 * next + next, 0, S.duration);
    redraw();
  }
  function stopPlayback() {
    stopAt = null; player.pause(); aux.pause();   // the playhead stays where it stopped ("Start = playhead" still works)
  }

  function playFrom(t, until) {
    if (!player.src) return;
    aux.pause();
    stopAt = until ?? null;
    player.currentTime = clamp(t, 0, S.duration);
    player.play().catch(() => {});
  }

  $("overview").addEventListener("click", (e) => {
    const r = e.currentTarget.getBoundingClientRect();
    playFrom((e.clientX - r.left) / r.width * S.duration);
  });
  for (const which of ["in", "out"]) {
    // Drag the waveform to slide it under the yellow line (hand cursor; the line stays put, its time moves). Grab the yellow line (double-headed arrow, within MARK_GRAB px of it) to move
    // the marker; the line follows the pointer and the waveform stays put unless the line is pulled past an edge.
    // A plain click with no drag places the marker there. Moves are tracked on the window (not just the canvas)
    // and the marker is drawn once per frame.
    const MARK_GRAB = 10;
    const cv = $(`z-${which}`);
    cv.style.cursor = "grab";
    const at = (e) => {
      const r = cv.getBoundingClientRect();
      return S.view[which] - S.zh[which] + (e.clientX - r.left) / r.width * S.zh[which] * 2;
    };
    const markerX = () => {
      const r = cv.getBoundingClientRect(), m = which === "in" ? S.tin : S.tout;
      return r.left + (m - (S.view[which] - S.zh[which])) / (S.zh[which] * 2) * r.width;
    };
    const nearMarker = (e) => Math.abs(e.clientX - markerX()) <= MARK_GRAB;
    let busy = false, pending = null, frame = 0;
    cv.addEventListener("pointermove", (e) => { if (S && !busy) cv.style.cursor = nearMarker(e) ? "ew-resize" : "grab"; });
    const onMove = (e) => {
      pending = e;
      if (!frame) frame = requestAnimationFrame(() => { frame = 0; if (pending) setMark(which, at(pending), true); });
    };
    const onUp = (e) => {
      window.removeEventListener("pointermove", onMove);
      window.removeEventListener("pointerup", onUp);
      window.removeEventListener("pointercancel", onUp);
      if (e && e.type === "pointerup") setMark(which, at(e), true);
      pending = null; busy = false;
      cv.style.cursor = e && nearMarker(e) ? "ew-resize" : "grab";
    };
    cv.addEventListener("pointerdown", (e) => {
      if (!S || (e.button !== 0 && e.button !== 1)) return;
      e.preventDefault();
      busy = true;
      if (e.button === 0 && nearMarker(e)) {   // on the line: move the marker
        cv.style.cursor = "ew-resize";
        setMark(which, at(e), true);
        window.addEventListener("pointermove", onMove);
        window.addEventListener("pointerup", onUp);
        window.addEventListener("pointercancel", onUp);
        return;
      }
      // anywhere else: drag slides the waveform under the line; a click that never moved places the marker
      const x0 = e.clientX, v0 = S.view[which], m0 = which === "in" ? S.tin : S.tout;
      const secPerPx = (S.zh[which] * 2) / cv.getBoundingClientRect().width;
      let moved = false;
      cv.style.cursor = "grabbing";
      const move = (m) => {
        if (!moved && Math.abs(m.clientX - x0) < 4) return;
        moved = true;
        panWithMarker(which, v0, m0, -(m.clientX - x0) * secPerPx);
      };
      const up = (u) => {
        window.removeEventListener("pointermove", move);
        window.removeEventListener("pointerup", up);
        window.removeEventListener("pointercancel", up);
        busy = false;
        cv.style.cursor = nearMarker(u) ? "ew-resize" : "grab";
        if (!moved && u.type === "pointerup" && e.button === 0) setMark(which, at(u), true);
      };
      window.addEventListener("pointermove", move);
      window.addEventListener("pointerup", up);
      window.addEventListener("pointercancel", up);
    });
    // wheel / two-finger swipe pans; ctrl+wheel (or a pinch) zooms about the pointer
    let lastZoom = 0;
    cv.addEventListener("wheel", (e) => {
      if (!S) return;
      e.preventDefault();
      if (e.ctrlKey || e.metaKey) {
        if (Date.now() - lastZoom < 120) return;   // one step per flick, not one per wheel event
        lastZoom = Date.now();
        zoomBy(which, e.deltaY < 0 ? 1 : -1, at(e));
      } else {
        const d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
        panBy(which, d / cv.getBoundingClientRect().width * S.zh[which] * 2);
      }
    }, { passive: false });
    $(`w-${which}`).addEventListener("click", (e) => {
      const t = e.target.dataset && e.target.dataset.t;
      if (t == null) return;
      if (which === "in") setMark("in", Number(t) - 0.15);
      else {
        // end right after the clicked word
        const w = S.words.find((x) => x[0] === Number(t));
        setMark("out", (w ? w[1] : Number(t)) + 0.4);
      }
    });
  }
  document.querySelectorAll("[data-pan]").forEach((b) => b.addEventListener("click", () => {
    const [which, d] = b.dataset.pan.split(":");
    panBy(which, Number(d) * (S ? S.zh[which] : 0));   // half a screen
  }));
  document.querySelectorAll("[data-zoom]").forEach((b) => b.addEventListener("click", () => {
    const [which, d] = b.dataset.zoom.split(":");
    zoomBy(which, Number(d));
  }));
  document.querySelectorAll("[data-centre]").forEach((b) => b.addEventListener("click", () => {
    const which = b.dataset.centre;
    if (S) { S.view[which] = which === "in" ? S.tin : S.tout; redraw(); }
  }));
  document.querySelectorAll("[data-stop]").forEach((b) => b.addEventListener("click", stopPlayback));
  document.querySelectorAll("[data-nudge]").forEach((b) => b.addEventListener("click", () => {
    const [which, d] = b.dataset.nudge.split(":");
    setMark(which, (which === "in" ? S.tin : S.tout) + Number(d));
  }));
  $("play").addEventListener("click", () => {
    if (player.paused) { stopAt = null; aux.pause(); player.play().catch(() => {}); } else player.pause();
  });
  $("play-in").addEventListener("click", () => playFrom(S.tin));
  $("play-out").addEventListener("click", () => playFrom(S.tout - 10, S.tout));
  $("set-in").addEventListener("click", () => setMark("in", player.currentTime));
  $("set-out").addEventListener("click", () => setMark("out", player.currentTime));
  $("reset-in").addEventListener("click", () => setMark("in", S.sugIn));
  $("reset-out").addEventListener("click", () => {
    if (S.prep.suggested_fade_out) $("fade-out").value = S.prep.suggested_fade_out;
    setMark("out", S.sugOut);
  });
  player.addEventListener("timeupdate", () => {
    if (stopAt != null && player.currentTime >= stopAt) { player.pause(); stopAt = null; }
    redraw();
  });
  player.addEventListener("play", tick);
  player.addEventListener("pause", tick);

  $("play-intro").addEventListener("click", () => {
    const n = $("intro").value;
    if (!n) return;
    if (!aux.paused) { aux.pause(); $("play-intro").textContent = "▶ Listen"; return; }
    player.pause();
    aux.src = `/api/podcast/intros/${encodeURIComponent(n)}/audio`;
    aux.play().catch(() => {});
    $("play-intro").textContent = "■ Stop";
  });
  aux.addEventListener("ended", () => { $("play-intro").textContent = "▶ Listen"; });
  aux.addEventListener("pause", () => { $("play-intro").textContent = "▶ Listen"; });
  // The description follows the intro (speaker) until someone types in it.
  $("intro").addEventListener("change", () => { if (S) { $("desc").value = S.descAuto ? defaultDesc($("intro").value) : withSpeaker($("desc").value, $("intro").value); saveDraft(); } });
  document.querySelectorAll("[data-copy]").forEach((b) => b.addEventListener("click", async () => {
    const el = $(b.dataset.copy), label = b.dataset.copy === "title" ? "Title" : "Description";
    try { await navigator.clipboard.writeText(el.value); showToast(`${label} copied.`); }
    catch (_) { el.focus(); el.select(); showToast(`Could not copy automatically: the ${label.toLowerCase()} is selected, press Ctrl+C.`); }
  }));
  $("desc").addEventListener("input", () => { if (S) S.descAuto = false; });
  for (const id of ["intro", "title", "desc", "fade-in", "fade-out"]) {
    $(id).addEventListener("input", () => { saveDraft(); if (id.startsWith("fade")) redraw(); });
  }
  $("pick").addEventListener("change", () => open($("pick").value));
  // ---- where episodes are saved ("Saves to:") ----------------------------------------------------------------
  let saveCfg = null;
  function showSaveTo(cfg) {
    saveCfg = cfg;
    $("saveto-path").textContent = cfg.out_dir;
    const gb = cfg.free_bytes != null ? `${(cfg.free_bytes / 1e9).toFixed(0)} GB free` : "";
    const warn = !cfg.exists ? "folder is missing (it is created when needed)" : !cfg.writable ? "cannot write here" : "";
    $("saveto-free").textContent = [cfg.is_default ? "default folder" : "", gb, warn].filter(Boolean).join(" · ");
    $("saveto-free").style.color = !cfg.writable && cfg.exists ? "var(--danger, #e5484d)" : "";
    $("saveto-list").innerHTML = (cfg.suggestions || []).map((d) => `<option value="${esc(d)}">`).join("");
  }
  async function loadSaveTo() {
    try { showSaveTo(await apiFetch("/api/podcast/settings")); }
    catch (e) { $("saveto-path").textContent = `(could not read: ${e.message})`; }
  }
  function saveToMsg(t) { $("saveto-msg").hidden = !t; $("saveto-msg").textContent = t || ""; }
  function editSaveTo(on) { $("saveto").hidden = on; $("saveto-edit").hidden = !on; saveToMsg(""); if (on) { $("saveto-input").value = saveCfg ? saveCfg.out_dir : ""; $("saveto-input").focus(); } }
  async function setSaveTo(dir) {
    try {
      showSaveTo(await apiFetch("/api/podcast/settings", { method: "POST", body: JSON.stringify({ out_dir: dir }) }));
      editSaveTo(false); showToast(dir ? "Episodes will be saved there." : "Back to the default folder.");
    } catch (e) { saveToMsg(e.message); }
  }
  $("open-spotify").addEventListener("click", async () => {
    const b = $("open-spotify"); b.disabled = true;
    try { const r = await apiFetch("/api/podcast/open-spotify", { method: "POST", body: "{}" }); showToast(r.result === "opened" ? "Spotify for Creators opened in the middle column." : "Spotify for Creators raised."); }
    catch (e) { showToast(`Could not open it: ${e.message}`); }
    b.disabled = false;
  });
  $("saveto-change").addEventListener("click", () => editSaveTo(true));
  $("saveto-cancel").addEventListener("click", () => editSaveTo(false));
  $("saveto-save").addEventListener("click", () => setSaveTo($("saveto-input").value.trim()));
  $("saveto-default").addEventListener("click", () => setSaveTo(""));
  $("saveto-input").addEventListener("keydown", (e) => { if (e.key === "Enter") setSaveTo($("saveto-input").value.trim()); if (e.key === "Escape") editSaveTo(false); });

  $("reload").addEventListener("click", () => loadList());
  window.addEventListener("resize", redraw);
  window.addEventListener("keydown", (e) => {
    if (e.target.matches("input, textarea, select")) return;
    if (e.code === "Space") { e.preventDefault(); $("play").click(); }
    if (e.code === "Escape") stopPlayback();
  });

  // ---- render ----------------------------------------------------------------------------------------
  $("render").addEventListener("click", async () => {
    if (!$("intro").value) { showToast("Pick the intro first (step 2)."); return; }
    if (!$("title").value.trim()) { showToast("Type a title first (step 3)."); return; }
    player.pause(); aux.pause();
    try {
      await apiFetch(`/api/podcast/${encodeURIComponent(S.id)}/render`, {
        method: "POST", body: JSON.stringify({
          in: S.tin, out: S.tout, intro: $("intro").value, title: $("title").value, description: $("desc").value,
          fade_in: Number($("fade-in").value), fade_out: Number($("fade-out").value),
        }),
      });
    } catch (e) { showToast(`Could not start: ${e.message}`); return; }
    showResult({ state: "running", log: [] }, null);
    pollRender();
  });

  function pollRender() {
    clearInterval(renderPoll);
    const id = S.id;
    renderPoll = setInterval(async () => {
      if (!S || S.id !== id) { clearInterval(renderPoll); return; }
      let st;
      try { st = await apiFetch(`/api/podcast/${encodeURIComponent(id)}/render`); } catch (_) { return; }
      if (st.state === "running") { showResult(st, null); return; }
      clearInterval(renderPoll); renderPoll = null;
      const g = await apiFetch(`/api/podcast/${encodeURIComponent(id)}`);
      S.episode = g.episode;
      showResult(st, g.episode);
      if (st.state === "done") { localStorage.removeItem(draftKey(id)); loadList(id); }
    }, 2000);
  }

  function showResult(st, ep) {
    const box = $("result");
    const btn = $("render");
    st = st || { state: "none" };
    btn.disabled = st.state === "running";
    $("saveto-change").disabled = st.state === "running";
    btn.textContent = st.state === "running" ? "Making the episode…" : ep ? "Make it again (replaces the file)" : "Make episode MP3";
    let html = "";
    if (st.state === "running") {
      const pr = st.progress, pct = pr ? Math.min(99, Math.round(pr.fraction * 100)) : 0;
      html += `<div class="barlabel"><span id="bar-label">${esc(pr ? pr.label : "Starting…")}</span><span id="bar-pct">${pr ? pct + " %" : ""}${pr && pr.elapsed ? " · " + fmt(pr.elapsed, 0) : ""}</span></div>
        <div class="bar${pr ? "" : " indet"}" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"><i style="width:${pct}%"></i></div>
        <details class="log-wrap"><summary class="hint">Details</summary><div class="log">${esc((st.log || []).join("\n") || "starting…")}</div></details>`;
    } else if (st.state === "failed" || st.state === "live" || st.state === "unknown") {
      const msg = st.state === "live" ? "The livestream is on: make the episode after the service."
        : st.state === "unknown" ? "The last attempt was interrupted. Try again." : "Making the episode failed.";
      html += `<div class="flag">${msg}</div><div class="log">${esc((st.log || []).join("\n"))}</div>`;
    }
    if (ep && st.state !== "running") {
      const mb = (ep.bytes / 1e6).toFixed(1);
      html += `<div class="flag ok">Saved: ${esc(ep.title || "")} — ${fmt(ep.duration, 0)}, ${mb} MB${ep.lufs != null ? `, ${ep.lufs} LUFS` : ""}</div>
        <audio controls preload="none" src="/api/podcast/${encodeURIComponent(S.id)}/episode.mp3?v=${ep.mtime}"></audio>
        <div class="row"><span class="hint">File:</span><span class="path">${esc(ep.path)}</span>
        <button class="btn btn-ghost btn-sm" id="copy-path" title="In the upload's file chooser press Ctrl+L and paste this">Copy path</button></div>
        <div class="row"><button class="btn btn-ghost btn-sm" id="copy-desc">Copy title + description</button>
        <span class="hint">Upload the MP3 at Spotify for Creators and paste the description there.</span></div>`;
    }
    box.innerHTML = html;
    const cpp = $("copy-path");
    if (cpp) cpp.addEventListener("click", async () => {
      try { await navigator.clipboard.writeText(ep.path); showToast("Path copied: in the file chooser press Ctrl+L, then paste."); }
      catch (_) { showToast("Could not copy; select the path text and press Ctrl+C."); }
    });
    const cp = $("copy-desc");
    if (cp) cp.addEventListener("click", async () => {
      const text = [$("title").value, $("desc").value].filter(Boolean).join("\n\n");
      try { await navigator.clipboard.writeText(text); showToast("Copied."); }
      catch (_) { showToast("Could not copy; the text is also saved next to the MP3 (.txt)."); }
    });
  }

  (async function init() {
    await bootstrapLocalToken();
    await loadList();
    loadSaveTo();
  })();
})();
