// Рисует кадры из записи сцены прыжка (divenum.py) с любой точки, без облака. node divedraw.mjs <имя> <side|back|front|top|cam|body|body2> <q от> <q до> <шаг в кадрах> [столбцов] [ширина кадра]
// body: вплотную к другу сбоку, body2: с другой стороны, cam: камера игры. Лист out/dive/<имя>_<вид>.jpg
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module'; import { execFileSync } from 'child_process';
const require = createRequire(import.meta.url); const { chromium } = require('playwright');
const web = process.env.WEB, [name, eye, from, to, step, cols, wide] = process.argv.slice(2), W = +(wide || 384), H = Math.round(W * 9 / 16);
const L = fs.readFileSync(`out/dive/${name}.jsonl`, 'utf8').split('\n').filter(Boolean).map(x => JSON.parse(x)), head = L.shift();
const map = p => p === '/' ? 'tools/preview/page.html' : p === '/palettes.json' || p === '/thin.json' || p === '/art.json' ? 'assets' + p : p.startsWith('/skin/') ? 'out/models/' + path.basename(p).replace('.json', '.skin.json') : p.startsWith('/three/') ? web + '/node_modules' + p : p.startsWith('/fonts/') ? p.replace(/\/fonts\/([^/]+)\/(.+)/, (_, f, k) => `${web}/node_modules/@fontsource/${f}/files/${f}-${k}-normal.woff2`) : '';
const srv = http.createServer((q, r) => { if (/geo|kits/.test(q.url)) return r.end('{}'); const f = map(q.url); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/octet-stream'); fs.createReadStream(f).pipe(r); }).listen(0);
const sub = (a, b) => a.map((x, i) => x - b[i]), cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], unit = a => { const n = Math.hypot(...a); return a.map(x => x / n); };
const look = (e, a, fov) => { const z = unit(sub(e, a)), x = unit(cross([0, 1, 0], z)), y = cross(z, x); return [[...e, x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2]], fov]; };
const roadY = z => { let b = head.road[0]; for (const r of head.road) if (Math.abs(r[0] - z) < Math.abs(b[0] - z)) b = r; return b[1]; };
const jobs = [], K = head.K, glow = {};
{ const d = JSON.parse(fs.readFileSync(`out/models/${head.id}.skin.json`)); for (const m in d.meshes) if (m !== 'Skin') glow[m] = 'fff2b0'; }
let still = [];
L.forEach((f, i) => { if (f.o.length) still = f.o; if (f.q < +from || f.q > +to || i % +step) return;
  const g = f.b.Body, s = [g[0], roadY(g[2]), g[2]], pal = f.p.UpperTorso ? f.p.UpperTorso[0] : f.last || s, at = (x, y, z) => [s[0] + x * K, s[1] + y * K, s[2] + z * K];
  // Хранитель смотрит вдоль -Z: x вправо, y вверх, z назад.
  const cams = { side: () => look(at(-76, 24, -10), at(0, 25, -10), 46), right: () => look(at(76, 24, -10), at(0, 25, -10), 46), front: () => look(at(8, 24, -62), at(0, 20, 0), 48), back: () => look(at(-30, 30, 55), at(0, 20, 0), 48), top: () => look(at(-1, 80, -8), at(0, 0, -8), 48), cam: () => f.cam,
    body: () => look([pal[0] - 17, pal[1] + 3, pal[2] - 3], pal, 46), body2: () => look([pal[0] + 17, pal[1] + 3, pal[2] - 9], pal, 46), bodyf: () => look([pal[0] - 3, pal[1] + 4, pal[2] - 17], pal, 46) };
  const parts = [['s:' + head.id, f.b, head.scale, head.look, 0, 0, glow]];
  if (!f.hid) for (const p in f.p) { const [c, z, h] = f.p[p]; parts.push([p === 'Head' ? 'o' : 'b', c, z.slice(0, 3), h, 0, 0]); }
  for (const [c, z, h] of still) parts.push(['b', c, z.slice(0, 3), h, 0, 0]);
  const e = eye === 'cam' ? f.cam[0] : [0, 0, 0];
  for (let k = -12; k < 16; k++) { const z = s[2] + k * 16, y = roadY(z); parts.push(['b', [s[0], y - 1, z, 1, 0, 0, 0, 1, 0, 0, 0, 1], [120, 2, 16], k % 2 ? 'dfe7ee' : 'cbd6df', 0, 0]); }
  jobs.push({ i: jobs.length, tag: `${f.q.toFixed(2)}`, d: { name: '', view: [W, H], parts, gui: [], fog: 'bcd3e6', sky: '8fb8dc', clock: 14, gloom: 0, cam: cams[eye]() } }); });
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), dir = `out/dive/${name}_${eye}`;
fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
async function work() { const p = await b.newPage({ viewport: { width: W, height: H } }); p.on('pageerror', e => console.log(e.message)); await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready');
  for (let j; (j = jobs.shift());) { await p.evaluate(d => window.draw(d), j.d); await p.waitForTimeout(30); await p.screenshot({ path: `${dir}/${String(j.i).padStart(3, '0')}_${j.tag}.png` }); } }
await Promise.all([1, 2].map(work)); await b.close(); srv.close();
execFileSync('python3', ['-I', '-c', `
import sys,glob
from PIL import Image,ImageDraw
d,c,W,H=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); f=sorted(glob.glob(d+'/*.png')); s=Image.new('RGB',(c*W,-(-len(f)//c)*H))
for i,x in enumerate(f):
    s.paste(Image.open(x).convert('RGB'),(i%c*W,i//c*H)); ImageDraw.Draw(s).text((i%c*W+5,i//c*H+3),x[:-4].split('_')[-1],fill='red',font_size=16)
s.save(d+'.jpg',quality=86); print(d+'.jpg',s.size,len(f))`, dir, cols || '5', String(W), String(H)], { stdio: 'inherit' });
