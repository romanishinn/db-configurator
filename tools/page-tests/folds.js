// A remembered "panel folded" state must never leave a blank page. Needs a built configurator: ./prototype/build.sh
const { chromium } = require('playwright');
const fs = require('fs'), os = require('os'), path = require('path');
const R = path.resolve(__dirname, '../..'), OUT = process.env.OUT || os.tmpdir();
(async () => {
  const page = path.join(OUT, 'folds.html');
  fs.writeFileSync(page, '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>' + fs.readFileSync(R + '/prototype/dist/terrace-3d.html', 'utf8') + '</body></html>');
  const b = await chromium.launch();
  const ok = (n, c) => console.log((c ? 'PASS ' : 'FAIL ') + n);
  for (const [w, h] of [[1440, 760], [1000, 800], [820, 1180], [844, 390], [390, 844]]) {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    p.on('pageerror', (e) => console.log('pageerror ' + e.message));
    await p.route(/^https?:/, (r) => r.abort());
    await p.addInitScript(() => { if (!sessionStorage.getItem('s')) { sessionStorage.setItem('s', '1'); localStorage.setItem('db.folds', '{"left":true,"right":true,"bottom":true}'); } });
    await p.goto('file://' + page);
    await p.waitForTimeout(1500);
    const shown = () => p.isVisible('aside.funnel .f-prod');
    ok(`${w}x${h} model choice visible with folded panels`, await shown());
    await p.click('aside.funnel .f-prod:not(.locked)');
    await p.waitForTimeout(800);
    const hidden = !(await p.isVisible('aside.funnel')), button = await p.isVisible('#fold-right');
    ok(`${w}x${h} next step: panel visible, or an unfold button is there`, !hidden || button);
    if (hidden && button) { await p.click('#fold-right'); ok(`${w}x${h} unfold brings the panel back`, await p.isVisible('aside.funnel')); }
    await p.screenshot({ path: path.join(OUT, `folds-${w}x${h}.png`) });
    await p.close();
  }
  await b.close();
})();
