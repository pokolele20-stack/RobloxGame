// Замер вида: сцена красится по видам (хранитель, упряжка, сани), считаются точки экрана. Дополняет page.js.
import * as T from 'three';
const flat = c => new T.MeshBasicMaterial({ color: c, side: T.DoubleSide }), RED = flat(0xff0000), GREEN = flat(0x00ff00), BLUE = flat(0x0000ff), NONE = flat(0x000000), W = 192, H = 108;
const px = document.createElement('canvas'); px.width = W; px.height = H; const X = px.getContext('2d', { willReadFrequently: true });
const shot = (S, cam) => { window.paint(S, cam, W, H); X.clearRect(0, 0, W, H); X.drawImage(document.querySelector('#s canvas'), 0, 0, W, H); return X.getImageData(0, 0, W, H).data; };
const kind = (a, i) => a[i] > 128 && a[i + 1] < 90 ? 1 : a[i + 1] > 128 && a[i] < 90 && a[i + 2] < 90 ? 2 : a[i + 2] > 128 && a[i] < 90 && a[i + 1] < 90 ? 3 : 0;
window.measure = f => {
  const { S, objs, defs, kinds } = window.film, cam = window.lens([f.c, f.v], W / H), bg = S.background, fog = S.fog, skins = [], out = { n: f.n, low: {}, near: {} };
  S.background = new T.Color(0); S.fog = null; cam.updateMatrixWorld(); const v = new T.Vector3();
  for (const id in objs) { const o = objs[id], sk = defs[id], m = sk ? (id == f.g ? RED : GREEN) : /sled_/.test(kinds[id]) ? BLUE : NONE;
    o.traverse(x => { if (x.isMesh) { if (x.material.transparent && x.material.opacity < .5) x.visible = false; x.material = m; } });
    if (sk) { skins.push(o); o.guard = id == f.g; o.model = sk.model; let low = 1e9, near = 1e9, ly = (z => { let b = f.h[0]; for (const h of f.h) if (Math.abs(h[0] - z) < Math.abs(b[0] - z)) b = h; return b[1]; }); for (const x of o.children) { const p = x.geometry.attributes.position; for (let i = 0; i < p.count; i += 2) { v.fromBufferAttribute(p, i); if (i % 8 == 0) low = Math.min(low, v.y - ly(v.z)); near = Math.min(near, v.distanceTo(cam.position)); } } const k = (id == f.g ? '*' : '') + sk.model; if (id == f.g && f.o) { const e = [1e9, -1e9, 1e9, -1e9, -1e9]; for (const x of o.children) { const p = x.geometry.attributes.position; for (let i = 0; i < p.count; i += 2) { v.fromBufferAttribute(p, i); e[0] = Math.min(e[0], v.x - f.o[0]); e[1] = Math.max(e[1], v.x - f.o[0]); e[2] = Math.min(e[2], v.z - f.o[2]); e[3] = Math.max(e[3], v.z - f.o[2]); e[4] = Math.max(e[4], v.y - f.o[1]); } } out.box = e.map(Math.round); out.off = f.o[3]; } if (near > 1500) continue; out.low[k] = +low.toFixed(2); out.near[k] = +near.toFixed(1); } }
  // Звери сквозь препятствия: сколько точек зверя внутри и насколько глубоко под верхом. Коробка препятствия ужата до 80 %: края у моделей рваные.
  out.hit = {}; for (const id in objs) { const o = objs[id]; if (defs[id] || !/_(o1|o2|r|s)\//.test(kinds[id])) continue; const B = new T.Box3().setFromObject(o); const c = B.getCenter(new T.Vector3()), z = B.getSize(new T.Vector3()); if (z.y > 40) continue; const E = new T.Box3().setFromCenterAndSize(c, z.multiplyScalar(.8));
    for (const x of skins) { if (x.guard) continue; let deep = 0, k = 0; for (const m of x.children) { const p = m.geometry.attributes.position; for (let i = 0; i < p.count; i += 2) { v.fromBufferAttribute(p, i); if (E.containsPoint(v)) { k++; deep = Math.max(deep, E.max.y - v.y); } } } if (k > 6) out.hit[x.model + ' ' + kinds[id].slice(2).split('/')[0]] = [k, +deep.toFixed(1)]; } }
  const a = shot(S, cam), n = [0, 0, 0, 0]; for (let i = 0; i < a.length; i += 4) n[kind(a, i)]++;
  let hid = 0, all = 0, byG = 0; for (const q of f.q) { v.set(...q).project(cam); if (Math.abs(v.x) > 1 || Math.abs(v.y) > 1 || v.z > 1) continue; all++; const k = kind(a, (Math.floor((1 - v.y) / 2 * H) * W + Math.floor((v.x + 1) / 2 * W)) * 4); if (k == 1) byG++; if (k == 2) hid++; }
  for (const o of skins) o.visible = false; const b = shot(S, cam); let whole = 0; for (let i = 0; i < b.length; i += 4) if (kind(b, i) == 3) whole++; for (const o of skins) o.visible = true;
  S.background = bg; S.fog = fog;
  return Object.assign(out, { guard: n[1] / W / H, pets: n[2] / W / H, sled: whole ? n[3] / whole : -1, size: whole / W / H, road: all ? hid / all : 0, roadG: all ? byG / all : 0 });
};
