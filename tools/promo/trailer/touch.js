// Касание: тело прыгуна (f.p из tools/preview/scenes/pair.luau) против настоящей сетки хранителя. Дополняет page.js, сводка: touch.py.
import * as T from 'three';
const v = new T.Vector3(), c = new T.Vector3(), tri = new T.Triangle();
// Внутри ли точка: сумма телесных углов треугольников. Работает и там, где части тела пересекаются.
const inside = (P, p) => { let w = 0; for (let i = 0; i < P.length; i += 9) { const ax = P[i] - p.x, ay = P[i + 1] - p.y, az = P[i + 2] - p.z, bx = P[i + 3] - p.x, by = P[i + 4] - p.y, bz = P[i + 5] - p.z, cx = P[i + 6] - p.x, cy = P[i + 7] - p.y, cz = P[i + 8] - p.z;
  const a = Math.hypot(ax, ay, az), b = Math.hypot(bx, by, bz), d = Math.hypot(cx, cy, cz), det = ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx);
  w += 2 * Math.atan2(det, a * b * d + (ax * bx + ay * by + az * bz) * d + (bx * cx + by * cy + bz * cz) * a + (cx * ax + cy * ay + cz * az) * b); } return Math.abs(w) / (4 * Math.PI) > .5; };
// Ближняя часть сетки: до дальних треугольников расстояние мерить незачем.
const part = (P, p, r) => { const o = []; for (let i = 0; i < P.length; i += 9) if ([0, 3, 6].some(k => Math.abs(P[i + k] - p[0]) < r && Math.abs(P[i + k + 1] - p[1]) < r && Math.abs(P[i + k + 2] - p[2]) < r)) for (let k = 0; k < 9; k++) o.push(P[i + k]); return o; };
const near = (P, p) => { let m = 1e9; for (let i = 0; i < P.length; i += 9) { tri.a.fromArray(P, i); tri.b.fromArray(P, i + 3); tri.c.fromArray(P, i + 6); tri.closestPointToPoint(p, c); m = Math.min(m, c.distanceToSquared(p)); } return Math.sqrt(m); };
window.measure = f => {
  if (!f.p) return { n: f.n };
  const g = window.film.objs[f.g], all = [];
  if (g) for (const m of g.children) { const q = m.geometry.attributes.position, ix = m.geometry.index; const n = ix ? ix.count : q.count; for (let i = 0; i < n; i++) { v.fromBufferAttribute(q, ix ? ix.getX(i) : i); all.push(v.x, v.y, v.z); } }
  const o = { t: f.p.t, hit: f.p.hit, kind: f.p.kind, gap: {}, deep: {}, low: 1e9, at: [], rig: {} }, root = f.p.list.find(p => /^(Upper)?Torso$/.test(p[0]))[1];
  o.close = f.p.hit > -.05 && f.p.hit < 2.9; const by = o.close ? part(all, root, 14) : [];
  const R = new T.Matrix4().set(root[3], root[4], root[5], root[0], root[6], root[7], root[8], root[1], root[9], root[10], root[11], root[2], 0, 0, 0, 1), I = R.clone().invert();
  for (const [name, k, z] of f.p.list) { const M = new T.Matrix4().set(k[3], k[4], k[5], k[0], k[6], k[7], k[8], k[1], k[9], k[10], k[11], k[2], 0, 0, 0, 1), pts = [];
    for (const x of [-.5, .5]) for (const y of [-.5, .5]) for (const w of [-.5, .5]) { v.set(x * z[0], y * z[1], w * z[2]).applyMatrix4(M); if (v.y - f.p.road < o.low) { o.low = v.y - f.p.road; o.foot = name; } pts.push(v.clone().lerp(new T.Vector3(k[0], k[1], k[2]), .12)); }
    for (let a = 0; a < 3; a++) for (const s of [-.5, .5]) { v.set(0, 0, 0).setComponent(a, s * z[a]).applyMatrix4(M); pts.push(v.clone()); }
    v.set(k[0], k[1], k[2]).applyMatrix4(I); o.rig[name] = v.toArray().map(x => +x.toFixed(2)); // место части в осях груди: по нему видно застывшую позу
    if (!o.close || !all.length) continue;
    let gap = 1e9, deep = 0; for (const p of pts) { const n = near(by, p); if (n < 4 && inside(all, p)) { deep = Math.max(deep, n); gap = 0; } else gap = Math.min(gap, n); } o.gap[name] = +gap.toFixed(2); if (deep) o.deep[name] = +deep.toFixed(2); }
  // Куда тянуться: от груди, живота и кистей до ближайшей точки хранителя, в осях груди.
  if (o.close && f.p.hit < 1.3) for (const n of ['UpperTorso', 'LowerTorso', 'LeftHand', 'RightHand', 'LeftFoot', 'RightFoot']) { const [, k, z] = f.p.list.find(p => p[0] == n) || []; if (!k) continue; v.set(k[0], k[1], k[2]); if (/Torso/.test(n)) v.addScaledVector(new T.Vector3(k[5], k[8], k[11]), -z[2] / 2); const p = v.clone(); let m = 1e9, b = new T.Vector3(); for (let i = 0; i < by.length; i += 9) { tri.a.fromArray(by, i); tri.b.fromArray(by, i + 3); tri.c.fromArray(by, i + 6); tri.closestPointToPoint(p, c); const d = c.distanceToSquared(p); if (d < m) { m = d; b.copy(c); } } (o.to ||= {})[n] = [...b.sub(p).transformDirection(I).multiplyScalar(Math.sqrt(m)).toArray().map(x => +x.toFixed(2)), +inside(all, p)]; }
  // Подбор места: сдвиг всего тела в осях груди (вверх, вперёд) и что при нём с касанием.
  if (o.close && f.p.hit > .2 && f.p.hit < 1.25 && Math.round(f.p.hit * 30) % 9 == 0) { o.fit = []; for (let y = -2; y <= 2; y++) for (let z = 0; z <= 4.5; z += .5) { let deep = 0, hands = 9, body = 9; const D = new T.Vector3(0, y, -z).transformDirection(R).multiplyScalar(Math.hypot(y, z));
    for (const [n, k, s] of f.p.list) { const M = new T.Matrix4().set(k[3], k[4], k[5], k[0] + D.x, k[6], k[7], k[8], k[1] + D.y, k[9], k[10], k[11], k[2] + D.z, 0, 0, 0, 1); for (const q of [[0, 0, -.5], [0, 0, 0], [0, -.5, 0], [0, .5, 0]]) { v.set(q[0] * s[0], q[1] * s[1], q[2] * s[2]).applyMatrix4(M); const d = near(by, v), i = d < 5 && inside(all, v); if (i && /Head|Torso/.test(n)) deep = Math.max(deep, d); const g = i ? 0 : d; if (/Hand/.test(n)) hands = Math.min(hands, g); else body = Math.min(body, g); } }
    o.fit.push([y, z, +hands.toFixed(2), +body.toFixed(2), +deep.toFixed(2)]); } }
  o.at = f.p.root; o.sun = root.slice(3); return o; };
