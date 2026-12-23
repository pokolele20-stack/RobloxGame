// Дополняет tools/preview/page.html: проигрывает запись кадр за кадром. Сцена живёт между кадрами, частицы считаются здесь.
import * as T from 'three';
const W = 1920, H = 1080, FPS = 30;
let rand = (() => { let a = 7; return () => (a = (a * 16807) % 2147483647) / 2147483647; })();
const S = new T.Scene(), objs = {}, defs = {}, kinds = {}; window.film = { S, objs, defs, kinds };
const hemi = new T.HemisphereLight(0xdfe8ff, 0xffffff, 1.5), sun = new T.DirectionalLight(0xfff4e0, 2.5);
sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.0006; sun.shadow.normalBias = .6;
{ const q = sun.shadow.camera; q.left = q.bottom = -130; q.right = q.top = 130; q.far = 500; }
S.add(hemi, sun, sun.target);
const M4 = c => new T.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
const ball = new T.IcosahedronGeometry(.5, 3);
function make(d) {
  const [id, k, c, z, h, tr, neon, gl] = d, old = objs[id];
  if (old) S.remove(old);
  kinds[id] = k;
  if (k[0] == 's') { defs[id] = { model: k.slice(2), scale: z, look: h, glow: gl }; objs[id] = new T.Group(); S.add(objs[id]); return; }
  const o = window.piece(k == 'o' ? 'b' : k, c, z, h, tr, neon);
  if (k == 'o') o.geometry = ball;
  o.userData.z = o.userData.u; objs[id] = o; S.add(o);
}
function move(id, c) {
  const o = objs[id]; if (!o) return;
  if (defs[id]) { S.remove(o); const g = new T.Group(), d = defs[id]; window.skinned(g, d.model, c, d.scale, d.look, d.glow, true); for (const m of o.children) m.geometry.dispose(); objs[id] = g; S.add(g); return; }
  o.matrix.copy(M4(c)).scale(new T.Vector3(...o.userData.u));
}
// Частицы: мягкое пятно для дыма и снега, звёздочка для искр.
const tex = smoke => { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d');
  if (smoke) { const g = x.createRadialGradient(32, 32, 2, 32, 32, 31); g.addColorStop(0, 'rgba(255,255,255,.95)'); g.addColorStop(.55, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); }
  else { x.translate(32, 32); x.fillStyle = '#fff'; x.beginPath(); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, r = i % 2 ? 7 : 31; x.lineTo(Math.cos(a) * r, Math.sin(a) * r); } x.fill(); }
  return new T.CanvasTexture(c); };
const smokeTex = tex(1), starTex = tex(0), parts = [], ems = {}, due = {};
function spawn(box, d) { // d: цвет1 цвет2 размер1 размер2 прозрачность жизньОт жизньДо скоростьОт скоростьДо разброс ax ay az сопротивление свечение дым
  const [c0, c1, s0, s1, t0, l0, l1, v0, v1, sp, ax, ay, az, drag, glow, smoke] = d;
  const m = new T.SpriteMaterial({ map: smoke ? smokeTex : starTex, color: '#' + c0, transparent: true, depthWrite: false, blending: glow > .5 ? T.AdditiveBlending : T.NormalBlending, rotation: rand() * 6.28 });
  const o = new T.Sprite(m); o.position.set(box[0] + (rand() - .5) * box[3], box[1] + (rand() - .5) * box[4], box[2] + (rand() - .5) * box[5]);
  const th = Math.min(sp, 180) * Math.PI / 180, a = rand() * 6.28, u = th >= 3.1 ? Math.acos(1 - 2 * rand()) : th * Math.sqrt(rand()), v = v0 + (v1 - v0) * rand();
  parts.push({ o, v: new T.Vector3(Math.sin(u) * Math.cos(a), Math.cos(u), Math.sin(u) * Math.sin(a)).multiplyScalar(v), life: l0 + (l1 - l0) * rand(), age: 0, s0, s1, t0, acc: new T.Vector3(ax, ay, az), drag, c0: new T.Color('#' + c0), c1: new T.Color('#' + c1), spin: (rand() - .5) * 4 });
  S.add(o);
}
function particles(f, dt) {
  for (const e of f.ed) ems[e[0]] = e.slice(1);
  for (const [id, x, y, z, sx, sy, sz, rate] of f.em) { const n = (due[id] || 0) + rate * dt; for (let i = 0; i < Math.floor(n); i++) spawn([x, y, z, sx, sy, sz], ems[id]); due[id] = n % 1; }
  for (const b of f.b) for (let i = 0; i < b[3]; i++) { const [x, y, z, , c0, c1, s, l, v, sp, g, drag, glow, smoke] = b; spawn([x, y, z, 1, 1, 1], [c0, c1, s, smoke ? s * 2 : 0, smoke ? .35 : 0, l * .6, l, v * .5, v, sp, 0, -g, 0, drag, glow, smoke]); }
  for (let i = parts.length - 1; i >= 0; i--) { const p = parts[i]; p.age += dt; const u = p.age / p.life; if (u >= 1) { S.remove(p.o); p.o.material.dispose(); parts.splice(i, 1); continue; }
    p.v.addScaledVector(p.acc, dt); if (p.drag) p.v.multiplyScalar(Math.pow(2, -p.drag * dt)); p.o.position.addScaledVector(p.v, dt); p.o.scale.setScalar(Math.max(.01, p.s0 + (p.s1 - p.s0) * u)); p.o.material.opacity = (1 - p.t0) * (1 - u); p.o.material.color.copy(p.c0).lerp(p.c1, u); p.o.material.rotation += p.spin * dt; }
}
let sky = '';
window.filmStep = async (lines, w, h, still) => { // проигрывает строки, рисует последнюю
  let f; const dt = 1 / FPS;
  for (const line of lines) { f = JSON.parse(line); if (f.cut) { for (const p of parts.splice(0)) S.remove(p.o); window.filmCut = f.cut; continue; }
    for (const d of f.ad) if (d[1][0] == 's') await window.need({ k: d[1] });
    f.ad.forEach(make); f.rm.forEach(i => { if (objs[i]) S.remove(objs[i]); delete objs[i]; delete defs[i]; }); f.last = f.mv; for (const [i, c] of f.mv) if (!defs[i]) move(i, c); else window.pend[i] = c;
    particles(f, dt); }
  if (!f || f.cut) return null;
  for (const i in window.pend) move(i, window.pend[i]); window.pend = {};
  if (still) return Object.assign(window.measure(f), { part: window.filmCut });
  const dark = f.k > 18.5 || f.k < 5, cam = window.lens([f.c, f.v], w / h);
  if (sky != f.s + f.f) { sky = f.s + f.f; const c = document.createElement('canvas'); c.width = 4; c.height = 256; const x = c.getContext('2d'), g = x.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, '#' + f.s); g.addColorStop(.62, '#' + f.f); x.fillStyle = g; x.fillRect(0, 0, 4, 256); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; S.background = t; S.fog = new T.Fog('#' + f.f, 240, 1150); }
  hemi.groundColor.set('#' + f.f); hemi.intensity = dark ? 1.7 : 1.5; sun.intensity = dark ? 1.2 : 2.5;
  const at = new T.Vector3(0, 0, -55).applyQuaternion(cam.quaternion).add(cam.position); sun.position.copy(at).add(new T.Vector3(-90, 170, 60)); sun.target.position.copy(at);
  window.paint(S, cam, w, h); return true;
};
window.pend = {}; window.filmReady = 1;
