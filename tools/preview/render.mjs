import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const require = createRequire(import.meta.url); const { chromium } = require('playwright');
const web = process.env.WEB, name = process.argv[2], out = process.env.SHOW || 'out/preview';
const map = p => p === '/' ? 'tools/preview/page.html' : p === '/geo.json' || p === '/kits.json' ? out + p : p === '/palettes.json' || p === '/thin.json' || p === '/art.json' ? 'assets' + p : p.startsWith('/skin/') ? 'out/models/' + path.basename(p).replace('.json', '.skin.json') : p.startsWith('/three/') ? web + '/node_modules' + p
  : p.startsWith('/icons/') ? out + p : p.startsWith('/fonts/') ? p.replace(/\/fonts\/([^/]+)\/(.+)/, (_, f, k) => `${web}/node_modules/@fontsource/${f}/files/${f}-${k}-normal.woff2`) : '';
const srv = http.createServer((q, r) => { const f = map(q.url); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/octet-stream'); fs.createReadStream(f).pipe(r); }).listen(0);
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const list = JSON.parse(fs.readFileSync(`${out}/${name}.json`, 'utf8'));
async function work() { let p, key, n = 0; for (let d; (d = list.shift());) {
  if (process.env.SKIP && fs.existsSync(`${out}/${d.name}.png`)) continue; // SKIP=1: дорисовать недостающее
  if (key !== d.view.join() || ++n % 60 === 0) { // за сотни кадров страница съедает всю память: раз в 60 открываем новую
    // страница одна на все кадры одного размера: геометрия миров весит 55 МБ, читать её на каждый кадр долго
    await p?.close(); key = d.view.join(); p = await b.newPage({ viewport: { width: d.view[0], height: d.view[1] }, deviceScaleFactor: +(process.env.DPR || 1) });
    p.on('pageerror', e => console.log('ошибка страницы', e.message));
    await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready');
  }
  if (d.name === 'pics') { // картинки предметов для интерфейса, прозрачный фон
    const r = await p.evaluate(async d => { await need(d); const o = {}, go = (n, u) => { if (n.v) o[u] = small(n, 256, 256); (n.c || []).forEach(c => go(c, n.n)); }; d.gui.forEach(g => go(g, '')); return o; }, d);
    fs.mkdirSync('out/ui', { recursive: true }); for (const k in r) { fs.writeFileSync(`out/ui/${k}.png`, Buffer.from(r[k].split(',')[1], 'base64')); console.log(k); } continue;
  }
  await p.evaluate(d => window.draw(d), d); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(400);
  try { await p.screenshot({ path: `${out}/${d.name}.png` }); } catch (e) { if (d.again) throw e; d.again = true; list.unshift(d); key = null; continue; } // изредка Chromium кадр не отдаёт: новая страница и ещё раз
  const o = await p.evaluate(() => window.over); console.log(d.name, 'деталей', d.parts.length, o.length ? 'не влезло: ' + [...new Set(o)].slice(0, 12).join(' | ') : '');
} }
await Promise.all(Array.from({ length: +(process.env.JOBS || 3) }, work));
await b.close(); srv.close();
