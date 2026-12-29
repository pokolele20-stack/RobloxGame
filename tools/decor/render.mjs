// Кадры стройки: node tools/decor/render.mjs <имя,имя|all> . Мир, предметы и позы сняты в облаке (get.sh), сборка и подписи в shots.js.
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const require = createRequire(import.meta.url); const { chromium } = require('playwright'); const web = process.env.WEB, out = process.env.SHOW || 'out/show';
fs.mkdirSync(out, { recursive: true }); if (!fs.realpathSync(out).startsWith(fs.realpathSync('.') + '/')) throw Error('папка вывода ведёт наружу: ' + fs.realpathSync(out));
const all = JSON.parse(fs.readFileSync('out/preview/kits.json', 'utf8')), own = JSON.parse(fs.readFileSync('out/decor/models/kit_decor.skin.json', 'utf8'));
if (fs.existsSync('out/decor/models/kit_part.skin.json')) Object.assign(own, JSON.parse(fs.readFileSync('out/decor/models/kit_part.skin.json', 'utf8')));
for (const n in own) all[n] = { kit: 'kit_yard', m: own[n] }; const kits = JSON.stringify(all);
const map = p => p === '/' ? 'tools/preview/page.html' : p === '/geo.json' ? 'out/preview' + p : /^\/(palettes|thin|art)\.json$/.test(p) ? 'assets' + p : p.startsWith('/skin/') ? 'out/models/' + path.basename(p).replace('.json', '.skin.json') : p.startsWith('/three/') ? web + '/node_modules' + p : p.startsWith('/d/') ? 'out/decor/' + path.basename(p) : p.startsWith('/box/') ? 'out/decor/models/' + path.basename(p) : p.startsWith('/js/') ? 'tools/decor/' + path.basename(p)
  : p.startsWith('/icons/') ? 'out/preview' + p : p.startsWith('/fonts/') ? p.replace(/\/fonts\/([^/]+)\/(.+)/, (_, f, k) => `${web}/node_modules/@fontsource/${f}/files/${f}-${k}-normal.woff2`) : '';
const srv = http.createServer((q, r) => { const u = q.url.split('?')[0]; if (u === '/kits.json') return r.end(kits); const f = map(u); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/octet-stream'); fs.createReadStream(f).pipe(r); }).listen(0);
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const DPR = +(process.env.DPR || 2);
const p0 = await b.newPage(); await p0.goto(`http://localhost:${srv.address().port}/`); await p0.waitForFunction('window.ready'); await p0.addScriptTag({ type: 'module', url: '/js/shots.js' }); await p0.waitForFunction('window.SHOTS'); const names = await p0.evaluate(() => Object.keys(window.SHOTS)); await p0.close();
const list = process.argv[2] === 'all' ? names : process.argv[2].split(',').flatMap(a => a.endsWith('*') ? names.filter(n => n.startsWith(a.slice(0, -1))) : [a]);
async function work() { for (let n; (n = list.shift());) {
  const p = await b.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: DPR }); p.on('pageerror', e => console.log(n, 'ошибка', e.stack.slice(0, 600))); p.on('console', m => ['error', 'log'].includes(m.type()) && !/404/.test(m.text()) && console.log(n, m.text().slice(0, 300)));
  await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready'); await p.addScriptTag({ type: 'module', url: '/js/shots.js' }); await p.waitForFunction('window.SHOTS');
  const t = Date.now(); const [w, h] = await p.evaluate(async ([n, d]) => window.shoot(n, d), [n, DPR]); await p.setViewportSize({ width: w, height: h }); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(200);
  await p.screenshot({ path: `${out}/${n}.png` }); console.log(n, w, h, ((Date.now() - t) / 1000).toFixed(0) + ' с'); await p.close();
} }
await Promise.all(Array.from({ length: +(process.env.JOBS || 2) }, work)); await b.close(); srv.close();
