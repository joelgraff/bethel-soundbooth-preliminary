// Shared by the kiosk and the TV: stage scaling, the shared state, sample content and the words on each screen.
// The kiosk owns the flow (kiosk.js); the TV only draws what the state says (tv.js).
'use strict';

const W = 1280, H = 720;

function fit() {
  const s = document.querySelector('.stage');
  const k = Math.min(innerWidth / W, innerHeight / H);
  s.style.transform = `translate(${(innerWidth - W * k) / 2}px, ${(innerHeight - H * k) / 2}px) scale(${k})`;
}
addEventListener('resize', fit);

function esc(s) {
  return String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
const sleep = ms => new Promise(r => setTimeout(r, ms));

// ---- The shared state: one copy on the server; the kiosk posts it, everyone waits for changes. ----
const Sync = {
  v: 0,
  run: '',          // the server's run ID: a new one means it restarted and its count began again
  state: null,
  async run(onchange) {
    for (;;) {
      try {
        const r = await fetch('/api/state?v=' + this.v, { cache: 'no-store' });
        const j = await r.json();
        if (j.run !== this.run || j.v > this.v) { this.run = j.run; this.v = j.v; this.state = j.state; onchange(this.state); }
      } catch (e) {
        await sleep(1000);
      }
    }
  },
  async push(state, reset) {
    this.state = state;
    try {
      const r = await fetch('/api/state', { method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ state, reset: !!reset }) });
      const j = await r.json();
      if (j.run !== this.run || j.v > this.v) { this.run = j.run; this.v = j.v; }
    } catch (e) { /* the next change sends it again */ }
  },
};

// ---- Sample content (the real app gets these from the template and the creator) ----
const QUESTIONS = [
  'What is one thing from this week’s passage that stuck with you?',
  'Where have you seen that lived out?',
  'So what does it mean to love your neighbor when your neighbor is hard to love?',
  'What makes that hard for you?',
  'What is one small step you could take this week?',
  'How can we pray for each other?',
];
const MODES = {
  conversation: { seats: 3, label: 'Have a conversation' },
  voice: { seats: 1, label: 'Record my voice' },
};

function scriptParts(text) {
  const t = String(text || '').trim();
  if (!t) return [];
  let parts = t.split(/\n\s*\n/).map(s => s.replace(/\s+/g, ' ').trim()).filter(Boolean);
  if (parts.length === 1) {   // one long block: two sentences at a time
    const s = parts[0].match(/[^.!?]+[.!?]+["”’)]*\s*|[^.!?]+$/g) || [parts[0]];
    parts = [];
    for (let i = 0; i < s.length; i += 2) parts.push(s.slice(i, i + 2).join('').trim());
  }
  return parts;
}
function partsOf(st) { return st.mode === 'voice' ? scriptParts(st.script) : QUESTIONS; }

// ---- Words: the headline and the one line under it, for the kiosk or the TV ----
function first(p) { return (p.name || '').trim().split(/\s+/)[0] || 'Someone'; }
function listNames(ps) {
  const n = ps.map(first);
  return n.length <= 1 ? n.join('') : n.slice(0, -1).join(', ') + ' and ' + n[n.length - 1];
}
function initial(p) { return (first(p)[0] || '?').toUpperCase(); }

function where(st) {
  const s = st.screen;
  if (s === 'people' || s === 'script' || s === 'check') return 'Step 1 of 4 · Get ready';
  if (s === 'countdown' || s === 'record') return 'Step 2 of 4 · Record';
  if (s === 'allset') return 'Step 3 of 4 · We finish it';
  return '';
}

function pendingSeat(st) { return st.people.findIndex(p => !p.agreed); }
function checkDone(st) { return st.check.i >= st.people.length; }

function words(st, tv) {
  const ps = st.people, voice = st.mode === 'voice';
  switch (st.screen) {
    case 'people': {
      const i = pendingSeat(st);
      if (!ps.length) return voice
        ? { h: 'Who’s reading today?', p: tv ? 'Add your name on the computer.' : 'Click + to add your name.' }
        : { h: 'Who’s at the table?', p: tv ? 'Add each person on the computer, one per microphone.' : 'Click + to add each person, one per microphone.' };
      if (i >= 0) return { h: `${first(ps[i])}, please agree to be recorded.`,
        p: tv ? 'Scan this code with your phone, or agree on the computer.' : 'Scan this with your phone, or click your name to read it here.' };
      if (voice) return { h: `Thanks, ${first(ps[0])}.`, p: tv ? 'Next: your script.' : 'Click Next for your script.' };
      if (ps.length < MODES.conversation.seats) return { h: 'Is everyone here?',
        p: tv ? 'Next, a quick sound check.' : 'Click + to add someone else, or Next to check the room.' };
      return { h: 'Everyone’s here.', p: tv ? 'Next, a quick sound check.' : 'Click Next to check the room.' };
    }
    case 'script':
      return tv ? { h: 'Paste your script on the computer.', p: 'It shows here, big, while you read.' }
        : { h: 'Do you have a script?', p: 'Paste it here and it shows on the TV while you read.' };
    case 'check': {
      if (checkDone(st)) return voice
        ? { h: `You sound good, ${first(ps[0])}.`, p: tv ? 'Get comfortable. Recording starts in a moment.' : 'Click Next when you’re ready. We’ll count you in.' }
        : { h: 'Everyone sounds good.', p: tv ? 'Get comfortable. Recording starts in a moment.' : 'Click Next when you’re ready. We’ll count you in.' };
      const p = ps[st.check.i], mic = st.check.i + 1;
      if (st.check.nudge) return { h: `Mic ${mic} is a little quiet.`, p: `Turn knob ${mic} a quarter turn to the right, then say your name again, ${first(p)}.`, nudge: true };
      const done = ps.slice(0, st.check.i);
      return { h: `${first(p)}, say your name.`,
        p: `We’re listening on mic ${mic}.` + (done.length ? ` ${listNames(done)} ${done.length > 1 ? 'are' : 'is'} all set.` : '') };
    }
    case 'allset': {
      const c = ps[0];
      return { h: tv ? 'Thank you!' : 'All done. Thank you!',
        p: tv ? 'We’ll take it from here.'
          : c && c.email ? `We’ll email ${first(c)} when it’s ready to watch, usually within the hour.`
            : 'It will be in My projects when it’s ready, usually within the hour.' };
    }
  }
  return { h: '', p: '' };
}

// ---- Pieces ----
function faceClass(st, i) {
  const p = st.people[i];
  if (st.screen === 'people') return p.agreed ? 'done' : (i === pendingSeat(st) ? 'now' : 'wait');
  if (st.screen === 'check') {
    if (i < st.check.i) return 'done';
    if (i === st.check.i) return st.check.nudge ? 'nudge' : 'now';
    return '';
  }
  if (st.screen === 'allset') return 'done';
  return '';
}

function faceHTML(st, i, tag) {
  const p = st.people[i];
  const label = `${esc(p.name)}${p.agreed ? ', agreed' : ', needs to agree'}`;
  const open = tag === 'button' ? `<button type="button" class="face ${faceClass(st, i)}" data-act="person" data-arg="${i}" aria-label="${label}">`
    : `<div class="face ${faceClass(st, i)}">`;
  return `${open}<span class="disc">${esc(initial(p))}</span><span class="who">${esc(first(p))}</span></${tag === 'button' ? 'button' : 'div'}>`;
}

function qrHTML(path) {
  return `<div class="qr"><img alt="QR code: scan with your phone" src="/api/qr?path=${encodeURIComponent(path)}" onerror="this.parentNode.classList.add('missing'); this.remove()"></div>`;
}

function clock(ms) {
  const t = Math.max(0, Math.floor(ms / 1000));
  const h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60, s = t % 60;
  return (h ? h + ':' + String(m).padStart(2, '0') : m) + ':' + String(s).padStart(2, '0');
}
function elapsedMs(st) {
  return st.rec.running ? Date.now() - st.rec.start : st.rec.elapsed * 1000;
}

const ICONS = {
  talk: '<path d="M4 5h11v8H8l-4 3z"></path><path d="M15 9h5v8l-3-2h-6v-2"></path>',
  mic: '<rect x="9" y="3" width="6" height="11" rx="3"></rect><path d="M5 11a7 7 0 0 0 14 0M12 18v3"></path>',
  photo: '<rect x="3" y="5" width="15" height="12" rx="2"></rect><path d="M21 8v11H7"></path><circle cx="8" cy="10" r="1.5"></circle><path d="M18 15l-4-4-6 6"></path>',
  music: '<path d="M9 18V5l11-2v13"></path><circle cx="6" cy="18" r="3"></circle><circle cx="17" cy="16" r="3"></circle>',
  play: '<path d="M8 5v14l11-7z"></path>',
};
function icon(name) {
  return `<svg viewBox="0 0 24 24" fill="none" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name]}</svg>`;
}

const PROJECTS = [
  { title: 'Thursday Bible study, week 6', note: 'ready to watch', ready: true },
  { title: 'Youth trip slideshow', note: 'we’re finishing it (about 20 min)', ready: false },
];
