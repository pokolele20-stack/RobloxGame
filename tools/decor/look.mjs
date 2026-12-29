// Смотровой стол вещей: node tools/decor/look.mjs <файл.jpg> <предмет,предмет...> [ширина клетки]
// Ряд на вещь: спереди-сбоку, справа, сзади, слева, сверху под углом стройки (55°) на клетках следа, карточка 90 px.
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright'), web = process.env.WEB;
const [file, list, cell = 300] = process.argv.slice(2), names = list.split(',');
const time = f => fs.existsSync(f) ? fs.statSync(f).mtimeMs : 0, SRC = ['out/models/kit_decor', 'out/decor/models/kit_decor', 'out/decor/models/kit_part'].filter(f => time(f + '.skin.json')).sort((a, b) => time(a + '.skin.json') - time(b + '.skin.json')); // свежее сверху
const own = {}; for (const f of SRC) Object.assign(own, JSON.parse(fs.readFileSync(f + '.skin.json')));
const boxes = {}; for (const f of SRC) Object.assign(boxes, JSON.parse(fs.readFileSync(f + '.box.json')));
const kits = {}, slots = {}; for (const n of names) {
  if (own[n]) { kits[n] = { kit: 'kit_decor', m: own[n] }; continue; }
  for (const f of fs.readdirSync('out/models').filter(f => /^kit_.*skin.json$/.test(f) && fs.existsSync('out/models/' + f.replace('skin', 'box')))) { const box = JSON.parse(fs.readFileSync('out/models/' + f.replace('skin', 'box'), 'utf8')); if (box[n]) { const k = f.replace('.skin.json', ''); kits[n] = { kit: JSON.parse(fs.readFileSync(`assets/models/${k}.json`)).look || k, m: JSON.parse(fs.readFileSync('out/models/' + f))[n] }; boxes[n] = box[n]; break; } } }
const pal = JSON.parse(fs.readFileSync('assets/palettes.json')); const dec = fs.existsSync('out/decor/models/kit_decor.json') ? JSON.parse(fs.readFileSync('out/decor/models/kit_decor.json')) : fs.existsSync('out/decor/models/kit_part.json') ? JSON.parse(fs.readFileSync('out/decor/models/kit_part.json')) : null;
if (dec) pal.kit_decor = { colors: Object.values(dec.slots).map(c => c.slice(1)) };
const info = {}; for (const n of names) { const id = n.replace('decor_', ''), m = fs.readFileSync('src/shared/Decor.luau', 'utf8').match(new RegExp(`\\t${id} = \\{.*? w = (\\d+), d = (\\d+)`)); info[n] = { foot: n.startsWith('decor_') && m ? [+m[1], +m[2]] : null, box: boxes[n], slots: Object.fromEntries(Object.keys(pal[kits[n].kit].colors).map(i => [i, 0])), glow: {} };
  const k = kits[n].kit == 'kit_decor' ? dec : JSON.parse(fs.readFileSync(`assets/models/${kits[n].kit}.json`)); for (const p in boxes[n]) { const s = p.split('__')[1]; if (s != 'Skin') info[n].glow[p] = k.slots[s].slice(1); } }
const body = { '/geo.json': '{}', '/kits.json': JSON.stringify(kits), '/palettes.json': JSON.stringify(pal), '/thin.json': '[]' };
const srv = http.createServer((q, r) => { const u = q.url.split('?')[0]; if (body[u]) return r.end(body[u]); const f = u == '/' ? 'tools/preview/page.html' : u.startsWith('/three/') ? web + '/node_modules' + u : ''; if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : 'text/html'); fs.createReadStream(f).pipe(r); }).listen(0);
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage(); p.on('pageerror', e => console.log(e.stack.slice(0, 500)));
await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.ready');
const url = await p.evaluate(async ([names, info, S]) => {
  const T = await import('three'), { R } = window.inner; R.shadowMap.type = T.PCFSoftShadowMap; R.setPixelRatio(1);
  const V = [[28, 16], [90, 12], [205, 20], [-90, 12], [0, 55], [28, 22]], c = document.createElement('canvas'); c.width = S * 5 + 130; c.height = S * names.length; const x = c.getContext('2d'); x.fillStyle = '#c8d6ea'; x.fillRect(0, 0, c.width, c.height); x.font = '13px sans-serif';
  names.forEach((n, row) => { const { box, foot, glow } = info[n], lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9]; for (const k in box) for (let i = 0; i < 3; i++) { lo[i] = Math.min(lo[i], box[k][0][i] - box[k][1][i] / 2); hi[i] = Math.max(hi[i], box[k][0][i] + box[k][1][i] / 2); }
    V.forEach(([yaw, pit], col) => { const s = new T.Scene(), card = col == 5; for (const k in box) { const g = k in glow; s.add(window.piece((g ? 't:' : 'm:') + n + '/' + k, [...box[k][0], 1, 0, 0, 0, 1, 0, 0, 0, 1], box[k][1], g ? glow[k] : 'ffffff', 0, g)); }
      if (!card) { const f = new T.Mesh(new T.PlaneGeometry(200, 200), new T.MeshStandardMaterial({ color: '#C3D8F2', roughness: .8 })); f.rotation.x = -Math.PI / 2; f.receiveShadow = true; s.add(f); }
      if (foot && col == 4) for (let i = 0; i < foot[0]; i++) for (let j = 0; j < foot[1]; j++) { const f = new T.Mesh(new T.PlaneGeometry(3.4, 3.4), new T.MeshBasicMaterial({ color: '#5fd07a', transparent: true, opacity: .45 })); f.rotation.x = -Math.PI / 2; f.position.set((i - foot[0] / 2 + .5) * 3.5, .03, (j - foot[1] / 2 + .5) * 3.5); s.add(f); }
      s.add(new T.HemisphereLight(0xdfe8ff, '#c3d8f2', card ? 2 : 1.55)); const l = new T.DirectionalLight(0xfff1d8, 2.5); l.position.set(40, 90, -45); l.castShadow = !card; l.shadow.mapSize.set(1024, 1024); const q = l.shadow.camera, z = Math.max(12, Math.hypot(...lo.map((v, i) => hi[i] - v))); q.left = q.bottom = -z; q.right = q.top = z; q.far = 300; l.shadow.normalBias = .1; l.shadow.bias = -.0005; s.add(l);
      const mid = lo.map((v, i) => (v + hi[i]) / 2), r = Math.hypot(...lo.map((v, i) => hi[i] - v)) / 2 * .92, a = yaw * Math.PI / 180, e = pit * Math.PI / 180, fov = 28, D = r / Math.sin(fov / 2 * Math.PI / 180), cam = new T.PerspectiveCamera(fov, 1, .1, 1000); cam.position.set(mid[0] + D * Math.sin(a) * Math.cos(e), mid[1] + D * Math.sin(e), mid[2] - D * Math.cos(a) * Math.cos(e)); cam.lookAt(...mid);
      const w = card ? 90 : S; R.setSize(w, w); R.setClearColor(card ? '#36a2ff' : '#c8d6ea', 1); R.render(s, cam); x.drawImage(R.domElement, col * S + (card ? 20 : 0), row * S + (card ? 60 : 0)); });
    x.fillStyle = '#22194A'; x.fillText(`${n}  ${hi.map((v, i) => (v - lo[i]).toFixed(1)).join(' × ')}  ${Object.keys(box).length} дет.`, 8, row * S + 16); });
  return c.toDataURL('image/jpeg', .9); }, [names, info, +cell]);
fs.writeFileSync(file, Buffer.from(url.split(',')[1], 'base64')); await b.close(); srv.close();
