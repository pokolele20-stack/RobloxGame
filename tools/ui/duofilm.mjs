// Сцены окна «Вдвоём» кадр за кадром из одного прохода в облаке: ролик в 30 к/с и кадры стыков без сотен запусков.
// node tools/ui/duofilm.mjs <сцена>.jsonl <папка> <ширина> [кадр,кадр... | от-до] [глаз x,y,z,точка x,y,z,угол]    глаз: смотреть со стороны, оси мира сцены
// Запись <сцена>.jsonl делает tools/preview/scenes/duofilm.luau словом tape. Свет как у окон в tools/preview/page.html.
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const require = createRequire(import.meta.url); const { chromium } = require('playwright');
const web = process.env.WEB, [file, dir, wide, pick, eye] = process.argv.slice(2), W = +wide, H = Math.round(W * 208 / 374);
const map = p => p === '/geo.json' || p === '/kits.json' ? 'out/preview' + p : p === '/palettes.json' || p === '/thin.json' || p === '/art.json' ? 'assets' + p : p.startsWith('/skin/') ? 'out/models/' + path.basename(p).replace('.json', '.skin.json') : p.startsWith('/three/') ? web + '/node_modules' + p : '';
const page = fs.readFileSync('tools/preview/page.html', 'utf8').replace('window.ready=1;', `
let S,row={},obj={},cam;
window.begin=async(d,W,H)=>{await need(d);R.setPixelRatio(1);R.setSize(W,H);R.setClearColor('#'+d.sky,1);S=new T.Scene();S.add(new T.AmbientLight(0xfff8f8,2.5));const l=new T.DirectionalLight(0xffffff,2.2);l.position.set(-.6,1,-.7);S.add(l)};
window.next=(d,W,H,eye,draw)=>{for(const k in d.d)row[k]=d.d[k];cam=eye?[eye[0],eye[1]]:d.cam;for(const k in d.d)obj[k]=(obj[k]||[]).map(o=>(S.remove(o),o.geometry.dispose&&k==1&&o.geometry.dispose(),0))&&(()=>{const p=row[k],t=scene([p],false),c=[...t.children];c.forEach(o=>S.add(o));return c})();if(!draw)return;R.render(S,camera(cam,W/H));return R.domElement.toDataURL('image/jpeg',.94)};window.ready=1;`);
const srv = http.createServer((q, r) => { if (q.url === '/') { r.setHeader('content-type', 'text/html'); return r.end(page); } const f = map(q.url); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : 'application/octet-stream'); fs.createReadStream(f).pipe(r); }).listen(0);
const rows = fs.readFileSync(file, 'utf8').trim().split('\n').map(x => JSON.parse(x)), [from, to] = (pick || '').includes('-') ? pick.split('-').map(Number) : [0, 1e9];
const want = pick && !pick.includes('-') ? new Set(pick.split(',').map(Number)) : { has: i => i >= from && i <= to };
let look; if (eye) { const e = eye.split(',').map(Number), sub = (a, b) => a.map((x, i) => x - b[i]), cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], unit = a => { const n = Math.hypot(...a); return a.map(x => x / n); };
  const z = unit(sub(e.slice(0, 3), e.slice(3, 6))), x = unit(cross([0, 1, 0], z)), y = cross(z, x); look = [[...e.slice(0, 3), x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2]], e[6]]; }
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 64, height: 64 } });
p.on('pageerror', e => console.log('ошибка страницы', e.message)); await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready', null, { timeout: 120000 });
fs.mkdirSync(dir, { recursive: true }); await p.evaluate(([d, W, H]) => window.begin(d, W, H), [rows[0], W, H]); const t0 = Date.now(); let n = 0;
for (const d of rows) { const draw = want.has(d.n), u = await p.evaluate(([d, W, H, e, w]) => window.next(d, W, H, e, w), [d, W, H, look, draw]); if (draw) { n++; fs.writeFileSync(`${dir}/${String(d.n).padStart(3, '0')}.jpg`, Buffer.from(u.split(',')[1], 'base64')); } }
console.log(path.basename(file), n, 'кадров', ((Date.now() - t0) / 1000).toFixed(0), 'с'); await b.close(); srv.close();
