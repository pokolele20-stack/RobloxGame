// Вещи и тела героев ролика «reel»: скруглённые части тела, причёски, ушанка друга, лица. Имена r_* приходят из reel/people.luau.
import * as T from 'three';
const lin = h => new T.Color('#' + h);
// Скруглённый брусок со своими нормалями.
export function block(x, y, z, r = .1, n = 3) {
  r = Math.min(r, x / 2, y / 2, z / 2); const s = n * 2 + 1, g = new T.BoxGeometry(1, 1, 1, s, s, s), p = g.attributes.position, q = g.attributes.normal, v = new T.Vector3(), c = new T.Vector3();
  for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i); const f = [x, y, z].map((w, k) => { const a = v.getComponent(k), m = w / 2 - r, t = Math.round((a + .5) * s); return t <= n ? [-m, -(1 - t / n)] : [m, (t - n - 1) / n]; });
    c.set(...f.map(a => a[0])); v.set(...f.map(a => a[1])); if (v.lengthSq() < 1e-6) v.fromBufferAttribute(q, i); const k = [0, 1, 2].map(j => Math.tan(v.getComponent(j) * Math.PI / 4)); v.set(...k).normalize(); p.setXYZ(i, c.x + v.x * r, c.y + v.y * r, c.z + v.z * r); q.setXYZ(i, v.x, v.y, v.z); } return g; }
// Сборка вещи из кусков: [форма, цвет, место, поворот, размер].
const join = list => { const P = [], N = [], C = []; for (const [g0, hex, at = [0, 0, 0], turn = [0, 0, 0], size = [1, 1, 1]] of list) { const g = g0.index ? g0.toNonIndexed() : g0.clone(), m = new T.Matrix4().compose(new T.Vector3(...at), new T.Quaternion().setFromEuler(new T.Euler(...turn)), new T.Vector3(...size)); g.applyMatrix4(m); P.push(...g.attributes.position.array); N.push(...g.attributes.normal.array); const c = lin(hex); for (let i = 0; i < g.attributes.position.count; i++) C.push(c.r, c.g, c.b); }
  const g = new T.BufferGeometry(); for (const [k, a] of [['position', P], ['normal', N], ['color', C]]) g.setAttribute(k, new T.Float32BufferAttribute(a, 3)); return g; };
const ball = (n = 14) => new T.SphereGeometry(.5, n, n), half = () => new T.SphereGeometry(.5, 22, 12, 0, Math.PI * 2, 0, Math.PI / 2);
// Прядь: сплюснутый конус с мягким корнем, острый конец вниз.
const lock = () => { const g = new T.LatheGeometry([[0, .5], [.3, .46], [.46, .3], [.5, .05], [.4, -.2], [.2, -.42], [0, -.5]].map(p => new T.Vector2(...p)), 10); g.computeVertexNormals(); return g; };
const ring = (n, f) => [...Array(n).keys()].map(f), polar = (a, r) => [Math.sin(a) * r, -Math.cos(a) * r]; // a = 0 спереди (-Z)
const WEAR = {
  // Каштановые пряди из-под шапки сзади.
  r_hair_me: () => { const A = '7A4A26', B = '8F5A30', out = [];
    for (const a of [-2.75, -2.35, -1.95, -1.5, 1.5, 1.95, 2.35, 2.75, 3.14]) { const [x, z] = polar(a, .59); out.push([lock(), Math.abs(a) > 2.2 && Math.abs(a) < 2.6 ? B : A, [x, Math.abs(a) < 1.6 ? .16 : .02, z], [0, -a, .12 * Math.sign(a)], [.42, Math.abs(a) < 1.6 ? .52 : .78, .22]]); } return join(out); },
  // Волосы друга целиком под ушанкой: между мехом они читались как раскрытый рот.
  r_hair_pal: () => join([[ball(4), '33201A', [0, .1, 0], [0, 0, 0], [.1, .1, .1]]]),
  // Ушанка: купол, меховой отворот, уши, на отвороте лыжные очки.
  r_hat_pal: () => { const O = 'FF7A1A', D = 'E8600A', F = 'FFF1DC', G = 'F2DDBE', out = [[half(), O, [0, .42, .02], [0, 0, 0], [1.36, 1.16, 1.36]], [ball(), F, [0, 1.02, .02], [0, 0, 0], [.34, .3, .34]]];
    for (const a of [.8, 2.35, 3.93, 5.5]) { const [x, z] = polar(a, .5); out.push([block(.07, .62, .1, .03), D, [x * 1.02, .66, z * 1.02 + .02], [Math.cos(a) * -.55, 0, Math.sin(a) * -.55]]); }
    out.push(...ring(16, i => { const a = i / 16 * 6.2832, [x, z] = polar(a, .66); return [ball(10), i % 2 ? F : G, [x, .42 + (Math.abs(a - 3.14) > 2.2 ? .08 : 0), z], [0, -a, 0], [.36, .36, .26]]; }));
    out.push([block(1.0, .42, .2, .09), F, [0, .62, -.68], [-.12, 0, 0]]);
    // Назатыльник закрывает голову сзади до шеи, снизу меховая опушка.
    for (const a of [2.0, 2.45, 2.9, 3.38, 3.83, 4.28]) { const [x, z] = polar(a, .6); out.push([block(.5, .84, .2, .09), O, [x, .02, z], [0, -a, 0]], [block(.52, .24, .28, .1), Math.round(a * 2.2) % 2 ? F : G, [x * 1.04, -.4, z * 1.04], [0, -a, 0]]); }
    for (const s of [-1, 1]) { out.push([block(.2, .82, .6, .09), O, [s * .7, .0, .06], [0, 0, s * .1]], [block(.12, .7, .48, .06), F, [s * .61, -.02, .06], [0, 0, s * .1]], [block(.24, .2, .64, .08), F, [s * .74, -.4, .06], [0, 0, s * .1]]); }
    out.push([block(.96, .32, .16, .08), '2E2350', [0, .66, -.82], [-.12, 0, 0]]); for (const s of [-1, 1]) out.push([block(.38, .22, .1, .08), '37D6FF', [s * .22, .665, -.885], [-.12, 0, 0]], [block(.1, .06, .02, .01), 'E8FCFF', [s * .22 - .06, .71, -.94], [-.12, 0, .5]]);
    out.push([block(1.42, .1, .1, .04), '2E2350', [0, .66, -.62], [-.12, 0, 0]]); return join(out); } };
const made = {};
// Форма для вещи: null, если это не наша.
const LIMB = /\/(Left|Right)(Upper|Lower)(Arm|Leg)$|\/(Left|Right)(Hand|Foot)$|\/(Upper|Lower)Torso$/;
export function own(k, z) { if (k.startsWith('r:')) { const n = k.slice(2); return made[WEAR[n] ? n : n + z] ??= WEAR[n] ? { g: WEAR[n](), vc: true, one: false } : { g: block(z[0], z[1], z[2], .06, 2), vc: false, size: z }; }
  if (LIMB.test(k)) { const key = k.split('/')[1] + z; return made[key] ??= { g: block(z[0], z[1], z[2], /Hand/.test(k) ? .16 : /Torso/.test(k) ? .13 : /Foot/.test(k) ? .11 : .17), vc: false, size: z }; } return null; }

// ---------- лицо: рисуется по значениям FaceControls, как у живых голов Roblox
const INK = '#2a1a22';
export function face() { const c = document.createElement('canvas'); c.width = 1024; c.height = 256; const x = c.getContext('2d', { willReadFrequently: true }), t = new T.DataTexture(new Uint8Array(1024 * 256 * 4), 1024, 256); t.flipY = true; t.magFilter = T.LinearFilter; t.minFilter = T.LinearMipmapLinearFilter; t.generateMipmaps = true; t.colorSpace = T.SRGBColorSpace; t.wrapS = T.RepeatWrapping; t.anisotropy = 4; let was = ''; // холст прямо в текстуре иногда застывал на старом лице, поэтому точки переносятся сами
  const X = u => 512 + u * 163, Y = v => 128 - v * 200; // u, v: доли головы от середины лица
  const line = (p, w, col = INK) => { x.strokeStyle = col; x.lineWidth = w; x.lineCap = x.lineJoin = 'round'; x.beginPath(); x.moveTo(X(p[0]), Y(p[1])); x.quadraticCurveTo(X(p[2]), Y(p[3]), X(p[4]), Y(p[5])); x.stroke(); };
  return { t, draw(skin, f) { const key = skin + JSON.stringify(f); if (key == was) return; was = key; x.fillStyle = '#' + skin; x.fillRect(0, 0, 1024, 256); const g = k => { const v = n => f[n] || 0; switch (k) { case 'EyesLookX': return v('EyesLookLeft') - v('EyesLookRight'); case 'EyesLookY': return v('EyesLookUp') - v('EyesLookDown'); case 'EyesClosed': return Math.min(v('LeftEyeClosed'), v('RightEyeClosed')); case 'WinkL': return v('LeftEyeClosed') - g('EyesClosed'); case 'WinkR': return v('RightEyeClosed') - g('EyesClosed'); case 'LipCornerPuller': return (v('LeftLipCornerPuller') + v('RightLipCornerPuller')) / 2; case 'Smirk': return v('RightLipCornerPuller') - v('LeftLipCornerPuller'); case 'LipStretcher': return v('LeftLipStretcher'); case 'LipCornerDepressor': return v('LeftLipCornerDown'); case 'BrowRaiser': return v('LeftOuterBrowRaiser'); case 'InnerBrowRaiser': return v('LeftInnerBrowRaiser'); case 'UpperLidRaiser': return v('LeftEyeUpperLidRaiser'); case 'CheekRaiser': return v('LeftCheekRaiser'); } return v(k); };
    // щёки
    for (const s of [-1, 1]) { const r = x.createRadialGradient(X(s * .56), Y(-.06), 2, X(s * .56), Y(-.06), 30); r.addColorStop(0, 'rgba(240,80,70,.34)'); r.addColorStop(1, 'rgba(240,80,70,0)'); x.fillStyle = r; x.fillRect(X(s * .56) - 32, Y(-.06) - 32, 64, 64); }
    // глаза: белок, зрачок с бликом, веки
    for (const s of [-1, 1]) { const shut = Math.min(1, g('EyesClosed') + (s > 0 ? g('WinkR') : g('WinkL'))), wide = 1 + .34 * g('UpperLidRaiser') - .3 * g('Squint') - .16 * g('CheekRaiser'), ex = X(s * .34), ey = Y(.12), rx = 24, ry = Math.max(0, 34 * wide * (1 - shut));
      if (ry < 6) { const up = g('CheekRaiser') > .3 || g('LipCornerPuller') > .5 ? 1 : -.6; line([s * .34 - .17, .1 - .02 * up, s * .34, .1 + .12 * up, s * .34 + .17, .1 - .02 * up], 9); }
      else { x.save(); x.fillStyle = INK; x.beginPath(); x.ellipse(ex, ey, rx + 5, ry + 5, 0, 0, 7); x.fill(); x.beginPath(); x.ellipse(ex, ey, rx, ry, 0, 0, 7); x.clip(); x.fillStyle = '#fff'; x.fillRect(ex - 60, ey - 60, 120, 120); const px = ex + g('EyesLookX') * 12, py = ey - g('EyesLookY') * 13, small = 1 - .28 * g('UpperLidRaiser');
        x.fillStyle = f.iris || '#5b3a22'; x.beginPath(); x.ellipse(px, py, 15 * small, 19 * small, 0, 0, 7); x.fill(); x.fillStyle = '#140d12'; x.beginPath(); x.ellipse(px, py, 10 * small, 13 * small, 0, 0, 7); x.fill(); x.fillStyle = '#fff'; x.beginPath(); x.ellipse(px - 5, py - 7, 4.6, 5.6, 0, 0, 7); x.fill(); x.restore(); }
      // брови
      const up = .05 * g('BrowRaiser') + .02, inn = .09 * g('InnerBrowRaiser') - .1 * g('Corrugator'), out = -.05 * g('InnerBrowRaiser') + .05 * g('Corrugator'); const by = .37 + up; line([s * .19, by + inn, s * .34, by + .05 + (inn + out) / 2, s * .52, by + out], 13, f.brow || '#4a2c18'); }
    // рот: улыбка растёт в углы, челюсть открывает его, зубы и язык видны
    const jaw = g('JawDrop'), smile = g('LipCornerPuller'), sad = g('LipCornerDepressor'), wide = g('LipStretcher'), round = g('Funneler'), W0 = .2 + .12 * smile + .1 * wide - .1 * round, my = -.24 + .02 * smile, bend = .1 * smile - .09 * sad, off = g('Smirk') * .05;
    if (jaw < .1) { line([-W0, my + bend * .7 - off, 0, my - bend, W0, my + bend * .7 + off], 11); if (wide > .4) { x.fillStyle = '#fff'; } }
    else { const H0 = .06 + .3 * jaw, top = my + .04 + bend * .5, path = () => { x.beginPath(); x.moveTo(X(-W0), Y(top + bend * .45 - off)); x.quadraticCurveTo(X(0), Y(top - bend * .5 + .05 * jaw - .03 * wide), X(W0), Y(top + bend * .45 + off)); x.bezierCurveTo(X(W0 * 1.02), Y(top - H0 * (1 + .1 * round)), X(-W0 * 1.02), Y(top - H0 * (1 + .1 * round)), X(-W0), Y(top + bend * .45 - off)); x.closePath(); };
      path(); x.fillStyle = '#6d1420'; x.fill(); x.save(); path(); x.clip(); x.fillStyle = '#ff7f86'; x.beginPath(); x.ellipse(X(0), Y(top - H0 * .92), W0 * 120, H0 * 78, 0, 0, 7); x.fill(); x.fillStyle = '#fff'; x.fillRect(X(-W0), Y(top + .09), W0 * 326, .09 * 200 + 8 + 5 * wide); if (wide > .5) x.fillRect(X(-W0), Y(top - H0 * .66), W0 * 326, 16); x.restore(); path(); x.strokeStyle = INK; x.lineWidth = 9; x.lineJoin = 'round'; x.stroke(); }
    t.image.data.set(x.getImageData(0, 0, 1024, 256).data); t.needsUpdate = true; } }; }
