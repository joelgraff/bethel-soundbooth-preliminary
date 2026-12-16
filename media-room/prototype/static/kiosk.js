// The kiosk: the desk monitor with the mouse and keyboard. It owns the flow and posts every change so the TV
// follows. Keys: Enter = the main button, Esc = back (or close a box). Clicker (Page Down/Up or arrows) moves
// through the questions or script while recording.
// Prototype-only keys: Q during the room check = pretend a mic is quiet; Ctrl+Shift+R = start the room fresh.
'use strict';

const stage = document.getElementById('stage');
let st = null;                          // the shared state (Sync.state)
const ui = { dialog: null, form: {}, error: '', toast: '' };
let toastTimer = 0, checkTimer = 0, countTimer = 0;

const clone = o => JSON.parse(JSON.stringify(o));
function set(fn) { const s = clone(st); fn(s); st = s; render(); Sync.push(s); }

function toast(msg) {
  ui.toast = msg; render();
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { ui.toast = ''; render(); }, 3500);
}

// ---------- Screens ----------
function topBar(left, right) {
  return `<header class="top">${left}<span class="where">${esc(where(st))}</span><span>${right}</span></header>`;
}
const STATUS = '<button type="button" class="status" data-act="status">Room ready</button>';
const back = label => `<button type="button" class="link" data-act="back">‹ ${esc(label)}</button>`;
function say(w) { return `<div class="say${w.nudge ? ' nudge' : ''}"><h1>${esc(w.h)}</h1><p>${esc(w.p)}</p></div>`; }
function mainBtn(label, act, off) {
  return `<button type="button" class="main" data-act="${off ? '' : act}" data-main="${act}"${off ? ' aria-disabled="true"' : ''}>${esc(label)}</button>`;
}
function second(label, act) { return `<button type="button" class="second" data-act="${act}">${esc(label)}</button>`; }

const SCREENS = {
  home() {
    const tile = (mode, ic, name) => `<button type="button" class="tile" data-act="tile" data-arg="${mode}"><span class="disc">${icon(ic)}</span><span class="name">${esc(name)}</span></button>`;
    const ready = PROJECTS.filter(p => p.ready).length;
    return topBar('<span class="brand">Media Room</span>', `<button type="button" class="link" data-act="help">Help</button>${STATUS}`)
      + `<div class="middle" style="gap: 48px">${say({ h: 'What would you like to make?', p: 'Pick one. We’ll walk you through it.' })}
        <div class="tiles">${tile('conversation', 'talk', 'Have a conversation')}${tile('voice', 'mic', 'Record my voice')}
        <button type="button" class="tile" data-act="photos"><span class="disc">${icon('photo')}</span><span class="name">Make a video from photos</span></button>
        <div class="tile later"><span class="disc">${icon('music')}</span><span class="name">Record a performance</span><span class="soon">Coming later</span></div></div></div>`
      + second(`My projects · ${ready} ready to watch`, 'projects');
  },

  projects() {
    const w = st.watching;
    const rows = PROJECTS.map((p, i) => p.ready
      ? `<button type="button" class="row" data-act="watch" data-arg="${i}"><b>${esc(p.title)}</b><span>${esc(p.note)}</span></button>`
      : `<div class="row off"><b>${esc(p.title)}</b><span>${esc(p.note)}</span></div>`).join('');
    return topBar(back('Home'), STATUS)
      + `<div class="middle">${w ? say({ h: 'Playing on the TV.', p: w }) : say({ h: 'Your projects', p: 'Click one that’s ready to watch it on the TV.' })}
        ${w ? '' : `<div class="rows">${rows}</div>`}</div>`
      + (w ? mainBtn('Stop playing', 'stopwatch') : '');
  },

  people() {
    const max = MODES[st.mode].seats, ps = st.people;
    const faces = ps.map((_, i) => faceHTML(st, i, 'button')).join('')
      + (ps.length < max ? `<button type="button" class="face add" data-act="add" aria-label="Add a person"><span class="disc"></span><span class="who">${ps.length ? 'Add a person' : 'Add'}</span></button>` : '');
    const i = pendingSeat(st);
    const ok = ps.length > 0 && i < 0;
    return topBar(back('Home'), STATUS)
      + `<div class="middle" style="gap: 26px"><div class="faces">${faces}</div>${say(words(st))}${i >= 0 ? qrHTML('/agree?seat=' + i) : ''}</div>`
      + mainBtn(st.mode === 'voice' ? 'Next: your script' : 'Next: check the room', 'next', !ok);
  },

  script() {
    return topBar(back('Back'), STATUS)
      + `<div class="middle" style="gap: 24px">${say(words(st))}
        <label class="field" style="width: 900px"><textarea id="script" rows="7" placeholder="Paste or type your script. Leave a blank line between paragraphs.">${esc(ui.form.script ?? st.script)}</textarea></label></div>`
      + `<div class="actions">${second('No script, I’ll just talk', 'noscript')}${mainBtn('Next: check the room', 'next')}</div>`;
  },

  check() {
    const faces = st.people.map((_, i) => faceHTML(st, i, 'div')).join('');
    return topBar(back('Back'), STATUS)
      + `<div class="middle" style="gap: 40px"><div class="faces">${faces}</div>${say(words(st))}</div>`
      + mainBtn('Next: start recording', 'next', !checkDone(st));
  },

  countdown() {
    return topBar('<span></span>', '<span></span>')
      + `<div class="middle" style="gap: 8px"><div class="say"><p>Recording in</p></div><div class="count">${st.count}</div></div>`
      + second('Wait, not yet', 'back');
  },

  record() {
    return topBar('<span class="recpill">Recording</span>', '<span style="width: 130px"></span>')
      + `<div class="middle" style="gap: 20px"><span class="timer" id="timer">${clock(elapsedMs(st))}</span>
        <div class="say"><p>Talk as long as you like. Everything is saved as you go.</p></div>
        <button type="button" class="stop" data-act="stop" aria-label="Stop recording" style="margin-top: 12px"></button>
        <span style="margin-top: 6px; font-size: 22px; font-weight: 800">Stop when you’re done</span></div>`
      + second('Start this part over', 'over');
  },

  allset() {
    const faces = st.people.map((_, i) => faceHTML(st, i, 'div')).join('');
    return topBar('<span></span>', STATUS)
      + `<div class="middle" style="gap: 40px"><div class="faces">${faces}</div>${say(words(st))}</div>`
      + `<div class="actions">${second('Keep recording', 'resume')}${mainBtn('Finish', 'finish')}</div>`;
  },
};

// ---------- Dialogs: one question at a time ----------
const DIALOGS = {
  person() {
    const i = ui.dialog.seat, isNew = i >= st.people.length, f = ui.form;
    const creator = i === 0;
    return `<h2>${isNew ? `Who’s at mic ${i + 1}?` : `Hi, ${esc(first({ name: f.name }))}`}</h2>
      <label class="field">Name<input id="name" value="${esc(f.name)}" autocomplete="off"></label>
      ${creator ? `<label class="field">Email <small>We’ll send the finished recording here.</small><input id="email" type="email" value="${esc(f.email)}" autocomplete="off"></label>` : ''}
      <label class="check"><input type="checkbox" id="under18"${f.under18 ? ' checked' : ''}> I’m under 18</label>
      ${f.under18 ? `<label class="field">A parent’s email <small>We’ll ask them too. You can still record; we wait for their yes before sharing.</small><input id="parentEmail" type="email" value="${esc(f.parentEmail)}" autocomplete="off"></label>` : ''}
      <div class="release">I agree that Bethel may record me today and share the recording, once I’ve seen it, in its services, website and podcasts.</div>
      ${ui.error ? `<span class="error">${esc(ui.error)}</span>` : ''}
      <div class="actions">${isNew ? '' : '<button type="button" class="link" data-act="remove" style="margin-right: auto">Remove</button>'}
        ${second('I’ll agree on my phone', 'phone')}<button type="button" class="main" data-act="agree" data-main="agree">I agree</button></div>`;
  },
  over() {
    const what = st.mode === 'voice' ? 'this part of the script' : `question ${st.rec.q + 1}`;
    return `<h2>Start ${esc(what)} over?</h2><p>We’ll set aside what you just recorded and go back to the start of ${esc(what)}.</p>
      <div class="actions">${second('Keep going', 'close')}<button type="button" class="main" data-act="overyes" data-main="overyes">Start it over</button></div>`;
  },
  help() {
    return `<h2>Need a hand?</h2><p>Press Esc to go back a step. To start again, go back to Home.</p>
      <p>If something seems stuck, ask the person who booked the room.</p>
      <div class="actions"><button type="button" class="main" data-act="close" data-main="close">Got it</button></div>`;
  },
};

function openDialog(name, extra) { ui.dialog = { name, ...extra }; ui.error = ''; render(); }
function closeDialog() { ui.dialog = null; ui.form = {}; ui.error = ''; render(); }

// ---------- Actions ----------
function goCheck(s) { s.screen = 'check'; s.check = { i: 0, nudge: false }; }

function savePerson(agreed) {
  const f = ui.form, i = ui.dialog.seat;
  const name = (f.name || '').trim();
  if (!name) { ui.error = 'Please type your name.'; return render(); }
  if (agreed && f.under18 && !/.+@.+\..+/.test(f.parentEmail || '')) { ui.error = 'Please add a parent’s email.'; return render(); }
  const p = { name, email: (f.email || '').trim(), agreed, under18: !!f.under18, parentEmail: (f.parentEmail || '').trim() };
  ui.dialog = null; ui.form = {}; ui.error = '';
  set(s => { s.people[i] = p; });
}

const ACT = {
  tile(mode) { set(s => { Object.assign(s, { screen: 'people', mode, people: [], script: '', watching: null }); }); },
  photos() { toast('Photo videos come in a later step of the build.'); },
  projects() { set(s => { s.screen = 'projects'; s.watching = null; }); },
  watch(i) { set(s => { s.watching = PROJECTS[i].title; }); },
  stopwatch() { set(s => { s.watching = null; }); },
  status() { toast('Everything’s connected: the mics, the TV and the clicker.'); },
  help() { openDialog('help'); },
  close() { closeDialog(); },
  add() { ui.form = {}; openDialog('person', { seat: st.people.length }); },
  person(i) { i = +i; ui.form = { ...st.people[i] }; openDialog('person', { seat: i }); },
  agree() { savePerson(true); },
  phone() { savePerson(false); },
  remove() { const i = ui.dialog.seat; closeDialog(); set(s => { s.people.splice(i, 1); }); },
  noscript() { ui.form.script = ''; set(s => { s.script = ''; goCheck(s); }); },
  next() {
    if (st.screen === 'people') set(s => { if (s.mode === 'voice') s.screen = 'script'; else goCheck(s); });
    else if (st.screen === 'script') { const t = ui.form.script ?? st.script; set(s => { s.script = t; goCheck(s); }); }
    else if (st.screen === 'check') set(s => { s.screen = 'countdown'; s.count = 3; });
  },
  back() {
    const to = { projects: 'home', people: 'home', script: 'people', check: st.mode === 'voice' ? 'script' : 'people', countdown: 'check' }[st.screen];
    if (to) set(s => { s.screen = to; s.watching = null; if (to === 'check') s.check = { i: s.people.length, nudge: false }; });
  },
  stop() { set(s => { s.rec.elapsed = (Date.now() - s.rec.start) / 1000; s.rec.running = false; s.screen = 'allset'; }); },
  resume() { set(s => { s.rec.start = Date.now() - s.rec.elapsed * 1000; s.rec.running = true; s.screen = 'record'; }); },
  over() { openDialog('over'); },
  overyes() {
    closeDialog();
    const what = st.mode === 'voice' ? 'This part' : `Question ${st.rec.q + 1}`;
    set(s => { s.rec.start = Date.now() - s.rec.partAt * 1000; });
    toast(`${what} again, from the start.`);
  },
  finish() { ui.form = {}; ui.dialog = null; st = freshLocal(); render(); Sync.push(st); },
};

function freshLocal() {
  return { screen: 'home', mode: 'conversation', people: [], script: '', check: { i: 0, nudge: false },
    rec: { start: 0, elapsed: 0, q: 0, partAt: 0 }, watching: null, approved: false };
}

function movePart(d) {
  const n = partsOf(st).length;
  if (!n) return;
  const q = Math.min(n - 1, Math.max(0, st.rec.q + d));
  if (q === st.rec.q) return;
  set(s => { s.rec.q = q; s.rec.partAt = (Date.now() - s.rec.start) / 1000; });
}

// ---------- Timers that stand in for the real room ----------
let lastKey = '';
function schedule() {
  const key = [st.screen, st.check.i, st.check.nudge, st.count, st.people.length].join('|');
  if (key === lastKey) return;   // only a new moment restarts the timers
  lastKey = key;
  clearTimeout(checkTimer);
  if (st.screen === 'check' && !checkDone(st)) {
    // The real room listens for each name; the prototype hears it after a few seconds.
    checkTimer = setTimeout(() => set(s => {
      if (s.check.nudge) s.check.nudge = false; else s.check.i += 1;
    }), st.check.nudge ? 6000 : 4000);
  }
  clearTimeout(countTimer);
  if (st.screen === 'countdown') {
    countTimer = setTimeout(() => set(s => {
      if (s.count > 1) { s.count -= 1; return; }
      s.screen = 'record';
      s.rec = { start: Date.now(), elapsed: 0, q: 0, partAt: 0, running: true };
    }), 1000);
  }
}

// ---------- Drawing ----------
function render() {
  if (!st) return;
  const a = document.activeElement, focusId = a && a.id, caret = a && 'selectionStart' in a ? [a.selectionStart, a.selectionEnd] : null;
  const body = (SCREENS[st.screen] || SCREENS.home)();
  const dlg = ui.dialog ? `<div class="dim"><div class="dialog" role="dialog" aria-modal="true">${DIALOGS[ui.dialog.name]()}</div></div>` : '';
  stage.innerHTML = `<div class="panel">${body}</div>${dlg}${ui.toast ? `<div class="toast" role="status">${esc(ui.toast)}</div>` : ''}`;
  const again = focusId && document.getElementById(focusId);
  if (again) { again.focus(); if (caret && again.setSelectionRange) try { again.setSelectionRange(...caret); } catch (e) { /* email inputs */ } }
  else if (ui.dialog) { const f = stage.querySelector('.dialog input:not([type=checkbox]), .dialog .main'); if (f) f.focus(); }
  else if (st.screen === 'script') { const t = document.getElementById('script'); if (t) t.focus(); }
  schedule();
}

stage.addEventListener('click', e => {
  const b = e.target.closest('[data-act]');
  if (!b || !b.dataset.act) return;
  ACT[b.dataset.act] && ACT[b.dataset.act](b.dataset.arg);
});
stage.addEventListener('input', e => {
  const t = e.target;
  if (!t.id) return;
  ui.form[t.id] = t.type === 'checkbox' ? t.checked : t.value;
  if (t.type === 'checkbox') render();   // show or hide the parent's email
});

addEventListener('keydown', e => {
  if (!st) return;
  const k = e.key, a = document.activeElement;
  if (e.ctrlKey && e.shiftKey && (k === 'R' || k === 'r')) { e.preventDefault(); ACT.finish(); return; }
  if (k === 'F5' || (e.ctrlKey && (k === 'r' || k === 'w'))) { e.preventDefault(); return; }   // clickers send F5
  if (k === 'Escape') { e.preventDefault(); if (ui.dialog) closeDialog(); else ACT.back(); return; }
  if (k === 'Enter') {
    if (a && (a.tagName === 'TEXTAREA' || a.tagName === 'BUTTON')) return;   // buttons press themselves
    const m = stage.querySelector(ui.dialog ? '.dialog [data-main]' : '.panel [data-main]');
    if (m && m.dataset.act) { e.preventDefault(); ACT[m.dataset.act](); }
    return;
  }
  if (ui.dialog) return;
  if (st.screen === 'record') {
    if (['PageDown', 'ArrowRight', 'ArrowDown'].includes(k)) { e.preventDefault(); movePart(1); }
    if (['PageUp', 'ArrowLeft', 'ArrowUp'].includes(k)) { e.preventDefault(); movePart(-1); }
  }
  if (st.screen === 'check' && (k === 'q' || k === 'Q') && !checkDone(st)) set(s => { s.check.nudge = true; });
});

setInterval(() => {
  const t = document.getElementById('timer');
  if (t && st && st.screen === 'record') t.textContent = clock(elapsedMs(st));
}, 250);

fit();
Sync.run(s => { st = s; render(); });
