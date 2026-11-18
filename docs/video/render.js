// Render the transition frames of every step in plan.json from scenes.html, and write an ffmpeg concat list
// in which the last frame of each step is held for the rest of the step. Used by build-video.py.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');

(async () => {
  const plan = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const out = plan.out; fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
  await page.goto(plan.page);
  await page.waitForFunction(() => window.READY === true, null, { timeout: 30000 });
  const n = Math.max(2, Math.round(plan.trans * plan.fps));   // frames per transition
  const dt = 1 / plan.fps;
  const list = [];
  let k = 0;
  for (const step of plan.steps) {
    for (let i = 0; i < n; i++) {
      const p = i / (n - 1);
      await page.evaluate(([s, p]) => window.setState(Object.assign({}, s, { p })), [step.state, p]);
      const f = path.join(out, String(++k).padStart(5, '0') + '.png');
      await page.screenshot({ path: f });
      const hold = i === n - 1 ? Math.max(dt, step.duration - (n - 1) * dt) : dt;
      list.push(`file '${f}'\nduration ${hold.toFixed(4)}`);
    }
  }
  list.push(`file '${path.join(out, String(k).padStart(5, '0') + '.png')}'`);   // concat demuxer needs the last file twice
  fs.writeFileSync(path.join(out, 'list.txt'), list.join('\n') + '\n');
  await browser.close();
  console.log(`frames: ${k} rendered`);
})().catch(e => { console.error(e); process.exit(1); });
