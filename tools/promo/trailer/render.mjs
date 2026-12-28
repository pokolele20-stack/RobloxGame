// Рисует записанные клипы кадрами: node tools/promo/trailer/render.mjs <клип> [шаг] [ширина]. Итог out/trailer/<клип>/00001.jpg…
// Четвёртым словом список кадров: 10-57,80 рисует только их. HIGH=390 вместе с шириной 844: экран телефона. PLAIN=1: обычное лицо вместо испуганного. Слово check: вместо кадров замер вида (check.js), touch: касание прыгуна с хранителем (touch.js) в out/trailer/<клип>.check.json, сводка: python3 tools/promo/trailer/check.py
// Клип делится на куски между страницами, каждая сначала проигрывает начало без отрисовки.
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const require = createRequire(import.meta.url); const { chromium } = require('playwright');
const web = process.env.WEB, [name, step = '1', width = '1920', word] = process.argv.slice(2), check = word == 'check' || word == 'touch', dir = `out/trailer/${name}`;
const map = p => p === '/' ? 'tools/preview/page.html' : p === '/film.js' ? 'tools/promo/trailer/page.js' : p === '/check.js' ? `tools/promo/trailer/${word}.js` : p === '/kits.json' && process.env.OWN ? 'out/preview/kits_own.json' : p === '/geo.json' || p === '/kits.json' ? 'out/preview' + p : p === '/palettes.json' || p === '/thin.json' || p === '/art.json' ? 'assets' + p : p.startsWith('/icons/') ? 'out/preview' + p : p.startsWith('/skin/') ? 'out/models/' + path.basename(p).replace('.json', '.skin.json') : p.startsWith('/three/') ? web + '/node_modules' + p : '';
const srv = http.createServer((q, r) => { const f = map(q.url); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/octet-stream'); fs.createReadStream(f).pipe(r); }).listen(0);
fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
const lines = fs.readFileSync(dir + '.jsonl', 'utf8').split('\n'), w = +width, h = +(process.env.HEIGHT || process.env.HIGH || Math.round(w * 9 / 16)), every = +step, N = lines.length, K = Math.min(+(process.env.PAGES || 3), Math.ceil(N / 20));
const only = word && !check && new Set(word.split(',').flatMap(r => { const [a, b = a] = r.split('-').map(Number); return Array.from({ length: b - a + 1 }, (_, i) => a + i); }));
const rows = [];
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
await Promise.all([...Array(K).keys()].map(async j => {
  const p = await b.newPage({ viewport: { width: w, height: h } }); p.on('pageerror', e => console.log('ошибка страницы', e.message));
  if (process.env.PLAIN) await p.addInitScript('window.plain = true'); await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready'); await p.addScriptTag({ url: '/film.js', type: 'module' }).catch(() => {}); await p.waitForFunction('window.filmReady'); if (check) { await p.addScriptTag({ url: '/check.js', type: 'module' }); await p.waitForFunction('window.measure'); }
  let done = 0; const from = Math.floor(N * j / K), to = Math.floor(N * (j + 1) / K);
  for (let i = from; i < to; i += 1) { if (only ? !only.has(i) : i % every) continue;
    const ok = await p.evaluate(([l, w, h, c]) => window.filmStep(l, w, h, c), [lines.slice(done, i + 1), w, h, check]); done = i + 1; if (!ok) continue; if (check) { rows[i] = ok; continue; }
    await p.screenshot({ path: `${dir}/${String(i).padStart(5, '0')}.jpg`, type: 'jpeg', quality: 94 }); }
  await p.close(); }));
await b.close(); srv.close();
if (check) fs.writeFileSync(dir + '.check.json', JSON.stringify(rows.map((r, i) => r && { i, ...r }).filter(Boolean)));
