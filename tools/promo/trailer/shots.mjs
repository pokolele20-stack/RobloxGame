// Раскадровка ролика. Каждый план: дубль (takes/*.luau), отрезок его времени t, длина в долях музыки, ход времени k и камера.
// k: [[доля плана, скорость]…], скорости приводятся к отрезку t, поэтому замедление не сдвигает склейку. Описание планов словами: docs/trailer.md.
import { bo, BO } from './bo.mjs';
import { TT } from './tt.mjs';
import { TT as PETS } from './pets.mjs';
import { TT as ROAD } from './road.mjs';
import { FPS, BPM } from './grid.mjs';
export { FPS, BPM };
export const BEAT = 60 / BPM * FPS;
const mix = (a, b, u) => a + (b - a) * u, ease = u => (u = Math.max(0, Math.min(1, u)), u * u * (3 - 2 * u)), out = u => 1 - (1 - u) ** 3, into = u => u ** 3;
// Логово йети: оси тела в мире. Сцена яйца: x вправо, y вверх от помоста, z к зрителю.
const L = (q, x, y, z) => q.V(96 - .801 * x - .598 * -z, y, -150 - .598 * x + .801 * -z), E = (q, x, y, z) => q.V(x, 2001 + y, 4000 + z);
const orb = (c, r, az, el) => c.clone().add({ x: Math.sin(az) * Math.cos(el) * r, y: Math.sin(el) * r, z: Math.cos(az) * Math.cos(el) * r });
const EGGHOME = [0, 2005, 4000];
// Вторая копия ролика (CUT=bo): из первой берутся готовые кадры, дальше свои планы с добрым великаном. Своё лежит в bo.mjs.
export const CUT = globalThis.CUT ?? globalThis.process?.env?.CUT ?? '';
// Ролики с сюжетом (docs/tiktok10.md) лежат каждый в своём файле <CUT>.mjs: SHOTS планы, SAY надписи, PLAY сцены с куклами.
const OWN = CUT && !['bo', ...Object.keys(TT), ...Object.keys(PETS), ...Object.keys(ROAD)].includes(CUT) ? await import('./' + CUT + '.mjs') : null;
export const PLAY = OWN?.PLAY || {}, TEXT = OWN?.SAY || [], COVER = OWN?.COVER;
const ONE = [
  // --- крючок
  { id: 'eye', clip: 'lair', beats: 2, t: [.5, 1.29], k: [[0, 1.5], [1, .7]], cam: (q, u) => { const e = q.bone('yeti_king', 'Head', -1.84, -.43, -5.6), b = mix(1.15, .5, out(u)); return { eye: e.clone().add(L(q, -3.2 * b, -1.0 * b, -6.6 * b).sub(L(q, 0, 0, 0))), at: e, fov: 40 }; }, look: { vig: .7 } },
  { id: 'over', clip: 'start', beats: 2, t: [.6, 1.02], k: [[0, 1.3], [.45, .6], [1, 1.2]], cam: (q, u) => { const h = q.bone('yeti_king', 'Chest'); return { eye: q.V(15, 1.8, -206), at: q.V(h.x * .6, Math.max(11, h.y + 2), h.z), fov: mix(36, 76, u), roll: .12 * (1 - u) }; }, jolt: [[.69, 2]], sun: [.6, .5] },
  { id: 'maw', clip: 'lair', beats: 2, t: [3.35, 4.4], cam: (q, u) => { const m = q.bone('yeti_king', 'Jaw', 0, 1, -3), b = mix(1, .1, into(u)); return { eye: m.clone().add(L(q, 17 * b * (1 - u), (3 - 11 * (1 - u)) * b, -31 * b).sub(L(q, 0, 0, 0))), at: m, fov: mix(48, 80, into(u)), roll: mix(.12, 0, u) }; }, fade: u => ease((u - .84) / .16) },
  // --- вылупление
  // Удары льва по часам дубля: .4 .8 2.6 3.4 5 5.3, лапа 3,95, взрыв 6,76, лапы на полу 7,9, глаза открылись 9,93, рёв 11. Дракон: вдох 1,2, огонь 2,36.
  { id: 'egg1', clip: 'eggsun_lion', beats: 2, t: [.4, 1.18], home: EGGHOME, sun: [.5, .7], clean: 1, puff: .6, cam: (q, u) => ({ eye: E(q, mix(5, -5.4, ease(u * 1.15)), mix(.6, 2.4, ease(u)), mix(9, 6.4, ease(u))), at: E(q, 0, mix(3.5, 3.3, u), 0), fov: 58, roll: mix(.1, -.08, ease(u)) }), jolt: [[0, .8], [.5, 1.2]] },
  { id: 'egg2', clip: 'eggsun_lion', beats: 1.5, t: [1.44, 2.4], home: EGGHOME, sun: [.5, .7], clean: .4, cam: (q, u) => { const e = E(q, -.52, 3.05, 1.4), r = mix(6.4, 3.1, out(u)); return { eye: orb(e, r, mix(-1.15, -.72, ease(u)), mix(-.12, .08, u)), at: e, fov: 44, roll: mix(-.1, .04, u) }; } },
  { id: 'egg4', clip: 'eggsun_lion', beats: 1.5, t: [3.4, 4.4], k: [[0, 2.4], [.38, 1.9], [.5, .55], [1, .8]], home: EGGHOME, sun: [.5, .7], clean: .4, puff: .16, look: { exp: 1.12 }, cam: (q, u) => ({ eye: E(q, mix(1.2, -2.5, ease(u * 1.5)), mix(1.3, .75, ease(u * 1.6)), mix(8.2, 5.3, ease(u * 1.3))), at: E(q, -.2, mix(3.2, 1.95, ease(u * 1.7)), 1), fov: 56, roll: mix(.05, -.12, ease(u * 1.5)) }), jolt: [[0, .7], [.33, 1.6]] },
  { id: 'egg5', clip: 'eggsun_lion', beats: 1, t: [5, 5.6], home: EGGHOME, sun: [.5, .7], clean: 1, cam: (q, u) => ({ eye: orb(E(q, 0, 3.6, 0), mix(9.4, 7.8, u), mix(.75, -.15, ease(u)), mix(.52, .12, ease(u))), at: E(q, 0, 3.5, 0), fov: 60, roll: mix(.2, -.12, ease(u)) }), jolt: [[0, 1.1], [.5, 1.4]] },
  { id: 'egg6', clip: 'eggsun_lion', beats: 1, t: [6.12, 6.76], home: EGGHOME, sun: [.5, .7], cam: (q, u) => ({ eye: E(q, mix(-3, -1.4, u), mix(.7, .5, u), mix(11, 6.8, into(u))), at: E(q, 0, 3.5, 0), fov: 54, roll: mix(-.06, .03, u) }), jolt: [[.08, .9]] },
  { id: 'lion1', clip: 'eggsun_lion', beats: 2, t: [6.77, 8.12], k: [[0, 1.5], [.12, .75], [.35, 1], [.5, 2.9], [.72, 2.2], [1, .5]], home: EGGHOME, sun: [.5, .7], clean: 1.5, puff: .55, cam: (q, u) => { const c = q.bone('sun_lion', 'Chest'); return { eye: E(q, mix(-3, 8.5, ease(u)), mix(.7, 1.6, u), mix(12, 18, out(Math.min(1, u * 1.35)))), at: c.lerp(E(q, 0, 5.5, 0), .35).add(q.V(0, ease(u * 3 - 1.7) * 1.2, 0)), fov: mix(68, 58, u), roll: mix(.12, -.06, ease(u)) }; }, jolt: [[0, 1.6], [.78, 2]] },
  { id: 'lion2', clip: 'eggsun_lion', beats: 1, t: [9.78, 10.2], home: EGGHOME, sun: [.5, .7], look: { exp: .85 }, cam: (q, u) => { const h = q.bone('sun_lion', 'Head', 0, 1.2, 0); return { eye: q.bone('sun_lion', 'Head', mix(4, 1.6, u), mix(-.5, .6, u), mix(-15, -12, out(u))), at: h, fov: 44, roll: mix(.05, 0, u) }; } },
  { id: 'lion3', clip: 'eggsun_lion', beats: 1.5, t: [10.78, 11.6], k: [[0, 1.6], [.3, 1], [1, .9]], home: EGGHOME, sun: [.5, .7], puff: .4, cam: (q, u) => { const h = q.bone('sun_lion', 'Head'); return { eye: E(q, mix(15, 21, ease(u)), mix(1.4, 4.6, ease(u)), mix(17, 9.5, ease(u))), at: h.lerp(E(q, 0, 7, 4), mix(.4, .25, u)).add(q.V(0, mix(.2, 1.4, u), 0)), fov: mix(56, 52, u), roll: mix(.12, -.06, ease(u)) }; }, jolt: [[.2, 1.8]] },
  { id: 'drake1', clip: 'egginferno_dragon', beats: 1, t: [1.35, 2.12], home: EGGHOME, sun: [.5, .7], roof: '1d0a1e', look: { exp: 1.15 }, cam: (q, u) => { const h = q.bone('inferno_dragon', 'Head'); return { eye: h.clone().add(q.V(mix(3, -4, ease(u)), mix(-3.4, -2, u), mix(9.5, 8, u))), at: h.clone().add(q.V(0, -1.6, 0)), fov: 54, roll: mix(.1, -.05, u) }; } },
  { id: 'drake2', clip: 'egginferno_dragon', beats: 1.5, t: [2.41, 3.22], k: [[0, 1.2], [.3, .9], [1, 1]], home: EGGHOME, sun: [.5, .7], roof: '1d0a1e', puff: .5, cam: (q, u) => { const h = q.bone('inferno_dragon', 'Head'); return { eye: E(q, mix(7, -4, ease(u)), mix(1, 2, u), mix(11, 17, out(u))), at: h.lerp(E(q, 2, 21, 0), mix(.25, .35, u)), fov: mix(70, 60, out(u)), roll: mix(-.16, .06, u) }; }, jolt: [[0, 2], [.5, .8]] },
  // --- тренировка
  { id: 'paws', clip: 'train', beats: 2, t: [.1, .9], home: [-79, 10, 147], cam: (q, u) => ({ eye: q.V(-91, 4.6, mix(143, 150, u)), at: q.V(-79, 5, mix(146, 149, u)), fov: 46 }) },
  { id: 'crew', clip: 'train', beats: 2, t: [.9, 1.7], home: [-45, 7, 150], cam: (q, u) => ({ eye: q.V(mix(-34, -47, ease(u)), mix(7, 11, u), mix(150, 163, u)), at: q.V(mix(-47, -64, ease(u)), 7.5, mix(148, 140, u)), fov: 56 }) },
  { id: 'gallop', clip: 'train', beats: 1, t: [1.7, 2.1], home: [-79, 10, 147], cam: (q, u) => { const c = q.V(-79, 9.5, 148); return { eye: q.V(-99, 8, 146), at: c, fov: 50 }; } },
  { id: 'match', clip: 'chase', beats: 4, t: [1.02, 2.75], cam: (q, u) => { const c = q.bone('sun_lion', 'Chest'), w = ease((u - .25) / .6); return { eye: q.S(mix(18, 50, w), mix(-26, -17, w), mix(8, 9, w)), at: c.clone().lerp(q.S(-2, 9, 8), w), fov: mix(50, 60, w) }; } },
  // --- погоня
  { id: 'back', clip: 'chase', beats: 2, t: [6.88, 7.68], cam: (q, u) => ({ eye: q.S(mix(5, 12, ease(u)), mix(-6, -3, u), mix(5, 8, u)), at: q.bone('yeti_king', 'Head').lerp(q.S(-14, 4, 8), mix(.75, .2, ease(u * 1.3))), fov: mix(50, 58, u) }) },
  { id: 'over2', clip: 'chase', beats: 3, t: [5.05, 6.2], k: [[0, 1.2], [.5, .8], [1, .9]], cam: (q, u) => ({ eye: q.P(1822, 15, 1.4), at: q.S(mix(16, -30, ease(u)), mix(5, 27, ease(u)), mix(7, 13, u)), fov: 70 }), sun: [.5, .5], jolt: [[.4, .8]] },
  { id: 'foot', clip: 'chase', beats: 1, t: [1.3, 1.72], cam: (q, u) => ({ eye: q.S(mix(12, 7, u), mix(17, 14, u), 2), at: q.S(-26, 32, 16), fov: 62, roll: -.08 }) },
  { id: 'should', clip: 'chase', beats: 2, t: [0, 1.2], cam: (q, u) => ({ eye: q.S(mix(-74, -66, u), 14, mix(30, 26, u)), at: q.S(14, 10, 5), fov: 56, roll: .04 }) },
  { id: 'leap1', clip: 'leap', beats: 2, t: [1.0, 1.95], k: [[0, 2], [.4, .5], [1, .7]], cam: (q, u) => ({ eye: q.P(940, -10, 1.2), at: q.P(912, -3, 9), fov: 70 }) },
  { id: 'leap2', clip: 'leap', beats: 1, t: [1.3, 1.8], cam: (q, u) => ({ eye: q.S(4, -30, 6), at: q.S(0, 0, 6), fov: 56 }) },
  { id: 'crush', clip: 'leap', beats: 2, t: [1.75, 2.4], k: [[0, 1.4], [.5, .5], [1, 1.4]], cam: (q, u) => ({ eye: q.P(962, -15, 2), at: q.bone('yeti_king', 'Head').lerp(q.S(-40, 0, 6), .3), fov: 60 }) },
  { id: 'rush1', clip: 'rush', beats: 2, t: [.85, 1.85], cam: (q, u) => ({ eye: q.S(mix(-11, -20, ease(u)), mix(-6, 4, u), mix(3, 5, u)), at: q.S(40, 0, 7), fov: mix(58, 92, ease(u)), roll: mix(.12, -.05, u) }), jolt: [[.15, 1]] },
  { id: 'rush2', clip: 'rush', beats: 3, t: [1.78, 2.4], k: [[0, 2.4], [.35, .35], [.7, .5], [1, 2.4]], cam: (q, u) => ({ eye: q.P(1972, 23, 3), at: q.S(14, 0, 7), fov: 62 }) },
  { id: 'top', clip: 'chase', beats: 2, t: [3.0, 3.6], cam: (q, u) => ({ eye: q.S(mix(18, 15, u), mix(2, 5, u), mix(66, 46, u)), at: q.S(-8, 14, 4), fov: mix(52, 58, u), roll: mix(-.1, .15, u) }) },
  { id: 'zoom', clip: 'chase', beats: 2, t: [3.275, 3.58], cam: (q, u) => { const h = q.S(-28, 34, 22), e = q.S(9, 5, 11), v = ease(u), n = h.distanceTo(e), D = mix(31, n, v); return { eye: h.clone().lerp(e, D / n), at: q.bone('yeti_king', 'Head').lerp(h, .6), fov: 2 * Math.atan(20 / D) * 180 / Math.PI }; } },
  // --- миры
  { id: 'gate', clip: 'gate2', beats: 2, t: [.55, 1.75], cam: (q, u) => ({ eye: q.S(-22, -8, 14), at: q.S(40, 0, 10), fov: 74 }) },
  ...[['crystal', 3], ['desert', 4], ['candy', 5], ['lava', 6], ['shroom', 7], ['space', 8]].map(([zone, n], i) => { const len = [2, 1, 1, 2, 1, 2], from = [0, 2, 3, 4, 6, 7]; return { id: 'w' + n, zone, look: n > 6 ? { exp: 1.35, key: 2.6, fill: 2.3 } : {}, clip: 'worlds' + n, beats: len[i], t: [.15 + i * .2, .15 + i * .2 + len[i] * .56], cam: (q, u) => { const w = (from[i] + u * len[i]) / 9, a = mix(.62, -2.45, w); return { eye: q.S(6 + Math.cos(a) * 54, Math.sin(a) * 26, mix(4, 15, ease(w))), at: q.S(mix(-12, 8, w), mix(9, 4, w), mix(12, 9, w)), fov: mix(58, 70, Math.sin(w * Math.PI)) }; } }; }),
  // --- финал
  { id: 'jump1', clip: 'ramp', beats: 2, t: [1.5, 2.12], k: [[0, 1.3], [1, .7]], cam: (q, u) => ({ eye: q.P(783, -9, 1), at: q.S(12, 0, 8), fov: 66 }), sun: [.5, .5] },
  { id: 'jump2', clip: 'ramp', beats: 2, t: [1.96, 2.6], cam: (q, u) => ({ eye: q.S(mix(12, 4, u), -25, 4), at: q.S(-6, 0, 8), fov: 66 }) },
  { id: 'jump3', clip: 'ramp', beats: 1, t: [2.3, 2.9], cam: (q, u) => ({ eye: q.S(58, -17, 2.4), at: q.S(-14, 5, 11), fov: 54 }) },
  { id: 'title', clip: 'pounce', beats: 7, t: [.8, 1.16], k: [[0, 3.4], [.25, 1], [.32, .32], [1, .32]], cam: (q, u) => ({ eye: q.S(mix(104, 84, u), mix(-22, -26.5, u), mix(3.4, 4.6, u)), at: q.S(-2, 2, mix(11, 15, ease(u * 2))), fov: mix(41, 41, u) }) },
];
function build(raw) { let b = 0; return raw.map(s => { const o = { ...s, a: Math.round(b * BEAT) }; b += s.beats; o.b = Math.round(b * BEAT); o.sec = (o.b - o.a) / FPS; o.t0 = s.t[0]; const K = s.k || [[0, 1], [1, 1]]; let sum = 0; for (let i = 1; i < K.length; i++) sum += (K[i][0] - K[i - 1][0]) * (K[i][1] + K[i - 1][1]) / 2; o.K = K.map(([u, v]) => [u, v * (s.t[1] - s.t[0]) / sum / o.sec]); return o; }); }
// Вертикальные ролики для TikTok: погоня и Бо в tt.mjs, питомцы (tt1, tt2) в pets.mjs.
const FIRST = build(ONE), RAW = CUT == 'bo' ? bo(FIRST) : OWN ? OWN.SHOTS.map(s => s.long ? { ...s, beats: s.long * FPS / BEAT } : s) : TT[CUT] || PETS[CUT]?.shots || ROAD[CUT]?.shots || ONE;
// WIDE: лёжа, как в игре. GAME: без приписанных гор, снега и лучей. beats в таком файле даны секундами.
export const GAME = !!OWN?.GAME;
export const TALL = !!OWN && !OWN.WIDE || CUT in TT || CUT in PETS || CUT in ROAD, SHOTS = RAW == ONE ? FIRST : build(RAW), FRAMES = SHOTS[SHOTS.length - 1].b;
export const speed = (s, u) => { const K = s.K; if (u <= 0) return K[0][1]; for (let i = 1; i < K.length; i++) if (u <= K[i][0]) return mix(K[i - 1][1], K[i][1], (u - K[i - 1][0]) / (K[i][0] - K[i - 1][0] || 1)); return K[K.length - 1][1]; };
export const gone = (s, u) => { let r = 0; for (let i = 1; i < s.K.length; i++) { const [a, p] = s.K[i - 1], [b, q] = s.K[i]; if (u <= a) break; const e = Math.min(u, b), v = mix(p, q, (e - a) / (b - a || 1)); r += (e - a) * (p + v) / 2; } return r * s.sec; };
// Момент ролика в секундах, когда в плане наступает миг дубля T0.
export const when = (s, T0) => { let a = 0, b = 1; for (let i = 0; i < 30; i++) { const m = (a + b) / 2; if (s.t0 + gone(s, m) < T0) a = m; else b = m; } return s.a / FPS + a * s.sec; };
export function frameOf(n) { const s = SHOTS.find(s => n >= s.a && n < s.b), u = (n - s.a) / (s.b - s.a); return { shot: s, u, T0: s.t0 + gone(s, u), dt: speed(s, u) / FPS }; }
// Надписи: слова, цвет плиты, цвет букв, с какого плана и по какой (включительно).
export const SAY = [['Hatch it', 'FFE23D', '22194A', 'egg1', 'egg4'], ['Train it', '3FDC5A', '22194A', 'paws', 'gallop'], ['Hitch it up', '35A2FF', 'FFFFFF', 'match', 'match'], ['Now run', 'FF4D5E', 'FFFFFF', 'back', 'over2']];
// Звуки сверх записанных: план, доля плана, звук игры, высота, громкость.
const CUES1 = [['eye', 0, 'near', .5, .9], ['eye', .25, 'crack', .6, .5], ['over', .72, 'smash', .5, 1.4], ['maw', 0, 'roar', .95, 1.5], ['egg1', 0, 'crack', 1.2, .7], ['egg1', .5, 'crack', 1, 1], ['egg2', .1, 'near', 1, .5], ['egg4', 0, 'crack', .95, .8], ['egg4', .33, 'crack', .7, 1.1], ['egg4', .36, 'roar', 1.8, .4], ['egg5', 0, 'crack', .85, 1.1], ['egg5', .5, 'crack', .62, 1.3], ['egg6', .05, 'near', .7, .8], ['lion1', 0, 'roar', 1.05, 1.1], ['lion1', .78, 'smash', .6, 1.1], ['lion2', .3, 'near', .6, .6], ['lion3', .2, 'roar', .68, 1.4], ['drake1', 0, 'boost', .6, .6], ['drake2', 0, 'nitro', .8, .8], ['drake2', 0, 'roar', .62, 1.3], ['drake2', 0, 'smash', .5, .9],
  ['back', 0, 'roar', 1, 1.2], ['over2', .55, 'step', .5, 1.6], ['foot', .3, 'smash', .5, 1.2], ['should', .3, 'smash', .6, .7], ['crush', .1, 'smash', .6, 1.4], ['top', .4, 'smash', .5, 1], ['w3', 0, 'zone', 1, .7], ['w4', 0, 'step', .5, 1.5], ['w5', 0, 'step', .55, 1.5], ['w6', 0, 'roar', .85, .9], ['w7', 0, 'step', .5, 1.5], ['w8', 0, 'zone', .8, .7], ['jump3', .5, 'land', .6, 1.2], ['title', 0, 'jump', .5, .9], ['title', .1, 'roar', .85, 1.4], ['title', .29, 'smash', .5, 1.5]];
export const CUES = CUT == 'bo' ? BO.cues(CUES1, SHOTS) : CUES1, TITLE = CUT == 'bo' ? BO.title : ['title', .29]; // план и его доля, когда буквы названия встали
