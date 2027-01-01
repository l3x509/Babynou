#!/usr/bin/env node
// Babynou screen smoke test: opens every main screen in a real browser and fails on
//   - JavaScript errors
//   - sideways scrolling (something wider than the phone)
//   - squeezed text: a block of words crammed into a very narrow box (the bug where the
//     Trends numbers ended up inside a 44px circle, one word per line)
// It runs at phone widths 320 and 390, light and dark, English and French, with a full
// local log (no account, no network).
//
// Run: npm i -D playwright && npx playwright install chromium && node tests/smoke.mjs
// Screenshots of every screen go to tests/shots/ (look at them when something fails).

import { chromium } from 'playwright';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const shots = path.join(root, 'tests/shots');
fs.mkdirSync(shots, { recursive: true });

const types = { '.html': 'text/html; charset=utf-8', '.js': 'application/javascript', '.png': 'image/png', '.webmanifest': 'application/manifest+json', '.svg': 'image/svg+xml' };
const server = http.createServer((req, res) => {
  const u = decodeURIComponent(req.url.split('?')[0]);
  if (u.endsWith('/config.js')) { res.setHeader('content-type', types['.js']); return res.end('window.NESTLING_CONFIG={premiumOpen:true};'); }
  const f = path.join(root, u === '/' ? 'index.html' : u);
  if (!f.startsWith(root) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.statusCode = 404; return res.end(); }
  res.setHeader('content-type', types[path.extname(f)] || 'application/octet-stream');
  fs.createReadStream(f).pipe(res);
}).listen(0);
const base = `http://127.0.0.1:${server.address().port}/`;

// A believable 3-week log for a 9-week-old, in local mode.
function seed() {
  const now = Date.now(), H = 3600e3, D = 24 * H, E = [];
  const birth = new Date(now - 65 * D); const b = birth.toISOString().slice(0, 10);
  for (let i = 0; i < 21 * 8; i++) {
    const t = now - i * 3 * H - (i % 3) * 600e3;
    E.push({ id: 'b' + i, type: i % 4 ? 'bottle' : 'breast', start: t, end: i % 4 ? null : t + 14 * 60e3, amount: i % 4 ? 85 + (i % 5) * 10 : undefined, side: i % 4 ? undefined : (i % 8 ? 'L' : 'R') });
    if (i % 2 === 0) E.push({ id: 'd' + i, type: 'diaper', start: t - 20 * 60e3, kind: ['wet', 'dirty', 'mixed'][i % 3] });
    if (i % 3 === 0) E.push({ id: 's' + i, type: 'sleep', start: t - 2.5 * H, end: t - 40 * 60e3 });
  }
  E.push({ id: 'g1', type: 'growth', start: now - 30 * D, weight: 3.9, length: 53, head: 36 });
  E.push({ id: 'g2', type: 'growth', start: now - 5 * D, weight: 4.9, length: 57, head: 38 });
  E.push({ id: 't1', type: 'temp', start: now - 2 * D, temp: 37.4 });
  E.push({ id: 'sx', type: 'sleep', start: now - 30 * D, end: now - 30 * D + 21.4 * H }); // a probable slip: By the numbers should flag it
  E.push({ id: 'p1', type: 'pump', start: now - 1 * D, amount: 120 });
  E.push({ id: 'n1', type: 'note', start: now - 3 * H, text: 'Dark green poop, otherwise happy.' });
  return JSON.stringify({ app: 'nestling', version: 1, profile: { name: 'Riyah', birth: b, sex: 'f', units: 'imperial' }, entries: E, teeth: {} });
}

const screens = [
  ['home', async p => {}],
  ['history', async p => { await p.click('.tabbar [data-view=history]'); }],
  ['trends', async p => { await p.click('.tabbar [data-view=history]'); await p.click('[data-hist=trends]'); }],
  ['ask', async p => { await p.click('.tabbar [data-view=ask]'); }],
  ['ask-topic', async p => { await p.click('.tabbar [data-view=ask]'); await p.click('.atile >> nth=0'); }],
  ['ask-answer', async p => { await p.click('.tabbar [data-view=ask]'); await p.click('.atile >> nth=0'); await p.click('[data-act=askFaq] >> nth=0'); }],
  ['health', async p => { await p.click('.tabbar [data-view=health]'); }],
  ['family', async p => { await p.click('.tabbar [data-view=family]'); }],
  ['settings', async p => { await openSettings(p); }],
];
const openSettings = async p => { await p.click('.tabbar [data-view=family]'); await p.click('[data-view=settings] >> nth=0'); await p.waitForTimeout(150); };
// Every Settings section listed in the Settings menu (found at run time, so new sections are covered too).
async function settingsSections(browser) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 800 } }); const p = await ctx.newPage();
  await ctx.route(/^https?:\/\/(?!127\.0\.0\.1)/, r => r.fulfill({ status: 200, body: '' }));
  await p.goto(base); await p.waitForTimeout(300); await openSettings(p);
  const ks = await p.evaluate(() => [...new Set([...document.querySelectorAll('[data-act=setSec][data-k]')].map(b => b.dataset.k).filter(Boolean))]);
  await ctx.close(); return ks;
}

// Squeezed text: an element whose own text wraps into 3+ lines while being narrower than 70px.
const squeezedJS = () => {
  const out = [];
  for (const el of document.querySelectorAll('body *')) {
    if (el.closest('svg,.tabbar,canvas,table')) continue;
    const own = [...el.childNodes].filter(n => n.nodeType === 3).map(n => n.textContent).join('').trim();
    if (own.split(/\s+/).length < 3) continue;
    const r = el.getBoundingClientRect(); if (!r.width || r.width >= 70) continue;
    const lh = parseFloat(getComputedStyle(el).lineHeight) || parseFloat(getComputedStyle(el).fontSize) * 1.3;
    if (r.height / lh >= 2.8) out.push(`"${own.slice(0, 40)}" in ${Math.round(r.width)}px (${el.tagName.toLowerCase()}.${[...el.classList].join('.')})`);
  }
  return out;
};

const problems = [];
const browser = await chromium.launch();
for (const k of await settingsSections(browser)) screens.push(['settings-' + k, async p => { await openSettings(p); await p.click(`[data-act=setSec][data-k="${k}"] >> nth=0`); }]);
for (const [w, dark, lang] of [[390, false, 'en'], [320, true, 'en'], [360, false, 'fr']]) {
  const ctx = await browser.newContext({ viewport: { width: w, height: 800 }, colorScheme: dark ? 'dark' : 'light' });
  await ctx.route(/^https?:\/\/(?!127\.0\.0\.1)/, r => r.fulfill({ status: 200, body: '' }));
  await ctx.addInitScript(([data, l]) => {
    if (!localStorage.getItem('nestling.v1')) localStorage.setItem('nestling.v1', data);
    localStorage.setItem('nestling.prefs', JSON.stringify({ lang: l, aiOK: 1, mcDone: [] }));
  }, [seed(), lang]);
  for (const [name, go] of screens) {
    const page = await ctx.newPage(); const errs = [];
    page.on('pageerror', e => errs.push(e.message));
    page.on('console', m => { if (m.type() === 'error' && !/Failed to load resource|net::ERR/.test(m.text())) errs.push(m.text()); });
    const tag = `${name} @${w}${dark ? ' dark' : ''} ${lang}`;
    try {
      await page.goto(base); await page.waitForTimeout(400);
      await go(page); await page.waitForTimeout(350);
      const over = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
      if (over > 1) problems.push(`${tag}: page is ${over}px wider than the screen`);
      for (const s of await page.evaluate(squeezedJS)) problems.push(`${tag}: squeezed text ${s}`);
      await page.screenshot({ path: path.join(shots, `${name}-${w}${dark ? '-dark' : ''}-${lang}.png`), fullPage: true });
    } catch (e) { problems.push(`${tag}: could not open (${e.message.split('\n')[0]})`); }
    errs.forEach(e => problems.push(`${tag}: JavaScript error: ${e}`));
    await page.close();
  }
  await ctx.close();
}
await browser.close(); server.close();

if (problems.length) { console.log(`✗ ${problems.length} problem(s)\n` + problems.map(p => '  ' + p).join('\n')); process.exit(1); }
console.log(`✓ ${screens.length * 3} screens look fine (screenshots in tests/shots/)`);
