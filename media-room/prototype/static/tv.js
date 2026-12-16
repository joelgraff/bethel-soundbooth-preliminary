// The room TV: follows the kiosk at room size. No buttons, nothing to click; it only draws the shared state.
'use strict';

const stage = document.getElementById('stage');
let st = null;

function timeNow() { return new Date().toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' }); }
function say(w) { return `<div class="say${w.nudge ? ' nudge' : ''}"><h1>${esc(w.h)}</h1>${w.p ? `<p>${esc(w.p)}</p>` : ''}</div>`; }
function faces() { return `<div class="faces">${st.people.map((_, i) => faceHTML(st, i, 'div')).join('')}</div>`; }
const quietTop = () => `<header class="tvtop"><span></span><span class="clock" id="clock">${timeNow()}</span></header>`;
const mid = (html, gap = 36) => `<div class="middle" style="gap: ${gap}px">${html}</div>`;

const SCREENS = {
  home() {
    return quietTop() + mid(say({ h: 'Welcome to the Media Room', p: 'Start at the computer on the table.' }));
  },
  projects() {
    if (!st.watching) return SCREENS.home();
    return quietTop() + mid(`<span class="label">Now playing</span><div class="screenbox">${icon('play').replace('<svg', '<svg width="72" height="72" style="stroke: #9AA79F"')}<span>${esc(st.watching)}</span><span style="font-size: 18px">(In the real room the video plays here.)</span></div>`, 24);
  },
  people() {
    const i = pendingSeat(st);
    return quietTop() + mid((st.people.length ? faces() : '') + say(words(st, true)) + (i >= 0 ? qrHTML('/agree?seat=' + i) : ''), 30);
  },
  script() {
    return quietTop() + mid(say(words(st, true)));
  },
  check() {
    return quietTop() + mid(faces() + say(words(st, true)), 44);
  },
  countdown() {
    return quietTop() + mid(`<span class="label">Recording in</span><div class="count">${st.count}</div>`, 0);
  },
  record() {
    const parts = partsOf(st), q = Math.min(st.rec.q, Math.max(0, parts.length - 1));
    const top = `<header class="tvtop"><span class="rec">REC</span><span class="timer" id="timer">${clock(elapsedMs(st))}</span></header>`;
    let body;
    if (st.mode === 'voice') {
      body = parts.length
        ? `<p class="script">${esc(parts[q])}</p>${parts[q + 1] ? `<p class="script next">${esc(parts[q + 1])}</p>` : ''}`
        : say({ h: 'Just talk. Take your time.', p: '' });
      return top + mid(body, 32);
    }
    body = `<span class="label">Question ${q + 1} of ${parts.length}</span><h1 class="prompt">${esc(parts[q])}</h1>`;
    const minis = st.people.map(p => `<div class="mini"><span>${esc(initial(p))}</span>${esc(first(p))}</div>`).join('');
    return top + mid(body, 24) + `<div class="tvfaces">${minis}</div>`;
  },
  allset() {
    return quietTop() + mid(faces() + say(words(st, true)), 44)
      + `<div class="proto">${qrHTML('/phone')}<span>Prototype only:<br>scan to try the phone review</span></div>`;
  },
};

function render() {
  if (!st) return;
  stage.innerHTML = (SCREENS[st.screen] || SCREENS.home)();
}

setInterval(() => {
  const t = document.getElementById('timer');
  if (t && st && st.screen === 'record') t.textContent = clock(elapsedMs(st));
  const c = document.getElementById('clock');
  if (c) c.textContent = timeNow();
}, 250);

document.addEventListener('contextmenu', e => e.preventDefault());
fit();
Sync.run(s => { st = s; render(); });
