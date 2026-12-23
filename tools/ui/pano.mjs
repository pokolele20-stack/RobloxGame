// Дальний план вылупления: небо и мир за зверем, дуга 120 градусов, 2048x1024, края зеркалятся.
// WEB=<node_modules> node tools/ui/pano.mjs out/preview/pano.json [мир ...] -> out/ui/pano/<мир>_{1,2}.png и <мир>.jpg посмотреть
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright'), web = process.env.WEB, out = 'out/ui/pano';
fs.mkdirSync(out, { recursive: true });
const map = p => p === '/' ? 'tools/preview/page.html' : p === '/geo.json' || p === '/kits.json' ? 'out/preview' + p : p === '/palettes.json' || p === '/thin.json' ? 'assets' + p : p.startsWith('/three/') ? web + '/node_modules' + p : p === '/pano.js' ? 'tools/ui/pano_page.js' : '';
const srv = http.createServer((q, r) => { const f = map(q.url); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/octet-stream'); fs.createReadStream(f).pipe(r); }).listen(0);
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const only = process.argv.slice(3), list = JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).filter(d => !only.length || only.includes(d.name.slice(5)));
async function work() { for (let d; (d = list.shift());) {
  const p = await b.newPage({ viewport: { width: 400, height: 300 } }), id = d.name.slice(5);
  p.on('pageerror', e => console.log('ошибка страницы', e.message)); p.on('console', m => m.type() == 'error' && console.log(id, m.text().slice(0, 400)));
  await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready');
  await p.addScriptTag({ url: '/pano.js', type: 'module' }); await p.waitForFunction('window.pano');
  const r = await p.evaluate(([d, id]) => window.pano(d, id), [d, id]);
  r.forEach((u, i) => fs.writeFileSync(`${out}/${id}${['_1.png', '_2.png', '.jpg'][i]}`, Buffer.from(u.split(',')[1], 'base64'))); console.log(id); await p.close();
} }
await Promise.all([work(), work(), work()]); await b.close(); srv.close();
