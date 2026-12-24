// Вертикальные ролики для TikTok: CUT=tt1 «Кто внутри», CUT=tt2 «Размер». Как собрать и что где видно: docs/tiktok.md.
// Кадр 9×16: fov считается по высоте, поэтому расстояние берётся от ширины героя: width сколько студов помещается поперёк кадра.
const mix = (a, b, u) => a + (b - a) * u, ease = u => (u = Math.max(0, Math.min(1, u)), u * u * (3 - 2 * u)), out = u => 1 - (1 - u) ** 3, into = u => u ** 3, seg = (u, a, b) => ease((u - a) / (b - a));
const far = (width, fov) => width / (2 * Math.tan(fov * Math.PI / 360) * 9 / 16);
const orb = (c, r, az, el) => c.clone().add({ x: Math.sin(az) * Math.cos(el) * r, y: Math.sin(el) * r, z: Math.cos(az) * Math.cos(el) * r });
// Камера вокруг точки c: ширина кадра, сторона, подъём, объектив. low: на сколько студов взгляд ниже точки (герой выше середины кадра).
const view = (c, { w, az = 0, el = 0, fov = 50, roll = 0, low = 0, floor = 2001.5 }) => { const eye = orb(c, far(w, fov), az, el); eye.y = Math.max(floor, eye.y); return { eye, at: c.clone().add({ x: 0, y: -low, z: 0 }), fov, roll }; };
const front = q => { const a = q.S(0, 0, 0).clone(), b = q.S(9, 0, 0); return Math.atan2(b.x - a.x, b.z - a.z); }; // сторона, куда бегут: с неё видно морды
const E = (q, x, y, z) => q.V(x, 2001 + y, 4000 + z), HATCH = { home: [0, 2005, 4000], sun: [.5, .7] };
export const TT = {};

// ---------- «Кто внутри»: космическое яйцо стучит между чужими, ответ в конце. Удары в дубле pick: 0,4 .8 2,6 3,4 5 5,3; взрыв 7,02.
const V0 = { ...HATCH, clip: 'pickvoid_tarasque', clean: 1 };
const EYE = [-1.95, .6, -4.9]; // левый глаз зверя пустоты в осях кости Head: последний кадр ныряет в него, первый начинается с такого же глаза в яйце
const RIDE = { clip: 'ride', sun: [.6, .55], clean: 2 }, RUN = .62; // RUN: во сколько раз зверь в упряжке меньше, чем на помосте
const nose = q => q.bone('void_tarasque', 'Head').x;
const eyeOf = q => q.item('/Slit__GlowDark') || E(q, -.4, 2.2, 1.8);
TT.tt1 = { shots: [
  { id: 'eye', ...V0, beats: 1.5, t: [1.95, 2.5], cam: (q, u) => { const e = eyeOf(q), k = seg(u, .28, .95); return view(e.lerp(E(q, -.2, 3, 1), k * .8), { w: mix(1.7, 1.45, seg(u, 0, .3)) + 7 * k, az: mix(-.12, .18, u), el: mix(.05, -.02, u), fov: mix(34, 52, k), roll: mix(.1, -.04, u) }); } },
  { id: 'paw', ...V0, beats: 1.5, t: [3.36, 4.34], k: [[0, 2.2], [.4, 1.6], [.6, .6], [1, .8]], cam: (q, u) => ({ eye: E(q, mix(2.4, -1.6, ease(u)), mix(1.4, .7, u), mix(9.5, 6.4, ease(u * 1.4))), at: E(q, mix(0, -.3, u), mix(3.3, 1.7, ease(u * 1.5)), 1), fov: 66, roll: mix(.08, -.12, ease(u)) }), jolt: [[0, .8], [.42, 1.8]] },
  { id: 'em1', ...HATCH, clip: 'pickember_tarsier', beats: 1, t: [1.86, 2.4], k: [[0, 1.2], [1, .8]], cam: (q, u) => ({ eye: E(q, mix(-2.5, 3.2, u), 1.2, mix(8.5, 15, out(u))), at: E(q, 0, mix(3.6, 6.2, ease(u)), 0), fov: 62, roll: mix(-.1, .06, u) }), jolt: [[.12, 1.6]] },
  { id: 'em2', ...HATCH, clip: 'pickember_tarsier', beats: 2, t: [2.5, 3.12], cam: (q, u) => { const h = q.bone('ember_tarsier', 'Head'); return view(h, { w: mix(12, 7.6, out(u)), az: mix(-.5, -.1, ease(u)), el: mix(-.05, .06, u), fov: 48, roll: mix(.1, -.03, ease(u)), low: .8 }); } },
  { id: 'v1', ...V0, beats: 1, t: [2.72, 3.32], cam: (q, u) => ({ eye: orb(E(q, 0, 3.4, 0), mix(11, 8.6, u), mix(.7, .1, ease(u)), mix(.34, .1, u)), at: E(q, 0, 3.4, 0), fov: 56, roll: mix(.16, -.06, ease(u)) }), jolt: [[.2, 1.4]] },
  { id: 'st1', ...HATCH, clip: 'pickmoss_shoebill', beats: 1, t: [2.3, 2.9], k: [[0, 1.2], [1, .8]], cam: (q, u) => ({ eye: E(q, mix(3, -3, u), 1.1, mix(8.5, 16, out(u))), at: E(q, 0, mix(3.6, 6.6, ease(u)), 0), fov: 64, roll: mix(.1, -.06, u) }), jolt: [[.17, 1.6]] },
  { id: 'st2', ...HATCH, clip: 'pickmoss_shoebill', beats: 2, t: [4.15, 5.0], cam: (q, u) => { const h = q.bone('moss_shoebill', 'Head'); return view(h, { w: mix(11, 6, out(u)), az: mix(.5, .08, ease(u)), el: mix(-.12, -.02, u), fov: 50, roll: mix(-.08, .04, u), low: .2 }); } },
  { id: 'v2', ...V0, beats: 1, t: [4.86, 5.32], cam: (q, u) => ({ eye: E(q, mix(-5, 4, u), mix(.9, 2, u), mix(9.4, 8.6, u)), at: E(q, 0, 3.3, 0), fov: 58, roll: mix(-.14, .12, u) }), jolt: [[.15, 1.6]] },
  { id: 'cr1', ...HATCH, clip: 'pickdune_ammit', beats: 1, t: [2.75, 3.35], k: [[0, 1.2], [1, .8]], cam: (q, u) => ({ eye: E(q, mix(-3, 3, u), 1.2, mix(8.5, 19, out(u))), at: E(q, 0, mix(4, 7.5, ease(u)), 0), fov: 64, roll: mix(-.1, .05, u) }), jolt: [[.17, 1.8]] },
  { id: 'cr2', ...HATCH, clip: 'pickdune_ammit', beats: 1, t: [4.05, 4.5], cam: (q, u) => { const h = q.bone('dune_ammit', 'Head'); return view(h, { w: mix(13, 9, u), az: mix(-.9, -.45, u), el: mix(-.12, .02, u), fov: 40, roll: mix(.06, -.02, u) }); } },
  { id: 'cr3', ...HATCH, clip: 'pickdune_ammit', beats: 2, t: [5.35, 6.1], cam: (q, u) => ({ eye: E(q, mix(8, -1, ease(u)), mix(1.2, 2.2, u), mix(23, 25, u)), at: E(q, 0, 8.5, 0), fov: 58, roll: mix(.08, -.05, u) }), jolt: [[.55, 2]] },
  { id: 'v3', ...V0, beats: 1, t: [5.25, 5.75], cam: (q, u) => ({ eye: orb(E(q, 0, 3.4, 0), mix(9.6, 8, u), mix(-.8, -.1, ease(u)), mix(.5, .1, ease(u))), at: E(q, 0, 3.3, 0), fov: 60, roll: mix(-.2, .1, ease(u)) }), jolt: [[.12, 1.8]] },
  { id: 'kr1', ...HATCH, clip: 'pickcandy_kraken', beats: 1.5, t: [3.93, 4.85], k: [[0, 1.3], [.4, .9], [1, 1]], cam: (q, u) => ({ eye: E(q, mix(6, -4, ease(u)), mix(.9, 1.6, u), mix(8.5, 21, out(u))), at: E(q, 0, mix(4, 8, ease(u)), 0), fov: 68, roll: mix(.12, -.06, u) }), jolt: [[.1, 1.8], [.5, 1.2]] },
  { id: 'kr2', ...HATCH, clip: 'pickcandy_kraken', beats: 1.5, t: [5.85, 6.55], cam: (q, u) => { const h = q.bone('candy_kraken', 'Head'); return view(h, { w: mix(17, 11, out(u)), az: mix(.3, -.05, u), el: mix(-.05, .08, u), fov: 42, roll: mix(-.06, .03, u) }); } },
  { id: 'kr3', ...HATCH, clip: 'pickcandy_kraken', beats: 2.5, t: [6.85, 8.15], k: [[0, 1.5], [.4, .7], [.62, 1.5], [1, .8]], cam: (q, u) => ({ eye: E(q, mix(-7, 6, u), mix(1.2, 3, u), mix(24, 29, u)), at: E(q, 0, mix(9, 9.5, u), 0), fov: 62, roll: mix(-.08, .05, u) }), jolt: [[.66, 2.6]] },
  { id: 'hush', ...V0, beats: 2, t: [6.0, 7.0], cam: (q, u) => ({ eye: E(q, mix(-2.4, -.6, u), mix(.8, 1.6, u), mix(11.5, 7, into(u))), at: E(q, 0, 3.5, 0), fov: 58, roll: mix(-.06, .02, u) }), jolt: [[.08, .9]] },
  { id: 'dark', ...V0, beats: 1, t: [7.02, 7.44], cam: (q, u) => ({ eye: E(q, mix(5, 7, u), 1.2, mix(20, 27, out(u))), at: E(q, 0, 7, 0), fov: 62, roll: mix(.12, 0, u) }), jolt: [[0, 2.4]] },
  { id: 'wake', ...V0, beats: 1.5, t: [7.45, 8.2], cam: (q, u) => { const h = q.bone('void_tarasque', 'Head'); return view(h, { w: mix(9, 15, ease(u)), az: mix(-.35, -.55, u), el: mix(.05, -.06, u), fov: 38, roll: mix(.05, 0, u) }); } },
  { id: 'rise', ...V0, beats: 1.5, t: [8.4, 9.2], cam: (q, u) => ({ eye: E(q, mix(12, 7, u), .9, mix(33, 28, u)), at: E(q, 0, mix(10, 14, ease(u)), -4), fov: mix(62, 68, u), roll: mix(-.07, .03, u) }), jolt: [[.2, 1.6], [.65, 2]] },
  { id: 'rear', ...V0, beats: 2.5, t: [10.1, 11.36], k: [[0, 1.2], [.6, .8], [.85, .7], [1, 1.6]], cam: (q, u) => ({ eye: E(q, mix(-9, -4, u), .8, mix(42, 37, ease(u))), at: E(q, 0, mix(13, 18, ease(u)), 0).add(q.V(nose(q) * .4, 0, 0)), fov: 68, roll: mix(.06, -.04, u) }), jolt: [[.15, .8], [.4, .8]] },
  { id: 'slam', ...V0, puff: .35, beats: 1.5, t: [11.36, 11.95], cam: (q, u) => ({ eye: E(q, mix(-3, -9, u), mix(1, 2.4, u), mix(42, 53, out(u))), at: E(q, nose(q) * .4, mix(12, 14, u), 0), fov: 60, roll: mix(.1, 0, u) }), jolt: [[.02, 3.6]] },
  { id: 'hero', ...V0, puff: .3, beats: 1.5, t: [11.95, 12.8], cam: (q, u) => ({ eye: E(q, mix(-14, -6, ease(u)), mix(.8, 1.6, u), mix(50, 44, u)), at: E(q, nose(q) * .45, mix(14, 16, u), 0), fov: 62, roll: mix(-.06, .02, u) }) },
  // и он же везёт сани: сверху видно всё сразу, зверь, сани, король йети сзади
  { id: 'ride1', ...RIDE, beats: 2.5, t: [.1, 1.2], cam: (q, u) => ({ eye: q.S(mix(66, 70, u), mix(22, 7, ease(u)), mix(40, 62, ease(u))), at: q.S(mix(22, 18, u), mix(3, 1, u), 6), fov: 64, roll: mix(.1, -.03, ease(u)) }), jolt: [[0, 1.2]] },
  { id: 'ride2', ...RIDE, beats: 1.5, t: [1.4, 2.1], cam: (q, u) => { const h = q.bone('void_tarasque', 'Chest'), at = h.lerp(q.S(20, 0, 9), .3); at.y += 5; return { eye: q.S(mix(74, 68, u), mix(-15, 8, ease(u)), mix(1.8, 3, u)), at, fov: mix(68, 64, u), roll: mix(-.1, .05, u) }; }, jolt: [[.1, 1], [.6, 1]] },
  { id: 'dive', ...RIDE, beats: 1.5, t: [2.4, 3.0], cam: (q, u) => { const k = into(u), e = q.bone('void_tarasque', 'Head', ...EYE.map(v => v * RUN)), c = q.bone('void_tarasque', 'Chest'), f = seg(u, 0, .7), w = mix(24, 3.4 * RUN, out(u * .5 + .5 * k)), at = c.lerp(e, f), a = front(q); return view(at, { w, az: a + mix(-.35, .12, u), el: mix(-.05, .05, u), fov: mix(56, 34, k), roll: mix(0, .1, k), floor: -99 }); } },
],
  // Надписи: вид, с какого плана (и какой его доли) по какой, слова. odds: шанс и редкость, числа из src/shared/Eggs.luau (0,1 % при полном весе 100,1).
  say: [
    { kind: 'words', a: ['eye', 0], b: ['paw', 1], text: "What's inside?", y: .17, px: 118 },
    { kind: 'odds', a: ['em1', .3], b: ['em2', 1], text: '60%', tag: 'Common', back: 'C9D3E6', ink: '22194A' },
    { kind: 'plate', a: ['v1', 0], b: ['v1', 1], text: 'Still in there', back: 'FF3D8B', ink: 'FFFFFF', y: .72 },
    { kind: 'odds', a: ['st1', .3], b: ['st2', 1], text: '28%', tag: 'Rare', back: '3FA9FF', ink: 'FFFFFF' },
    { kind: 'odds', a: ['cr1', .3], b: ['cr3', 1], text: '10%', tag: 'Epic', back: 'B25CFF', ink: 'FFFFFF' },
    { kind: 'odds', a: ['kr1', .3], b: ['kr3', 1], text: '2%', tag: 'Legendary', back: 'FFB81F', ink: '22194A' },
    { kind: 'odds', a: ['hush', .1], b: ['dark', 1], text: '0.1%', tag: 'Secret', back: 'FF3D8B', ink: 'FFFFFF' },
    { kind: 'plate', a: ['slam', .5], b: ['hero', 1], text: 'Void Beast', back: 'FF3D8B', ink: 'FFFFFF', y: .72 },
    { kind: 'title', a: ['ride1', .25], b: ['dive', .35], text: 'Race a Yeti', tag: 'on Roblox', y: .165 },
  ] };

// ---------- «Размер»: пять зверей приходят к игроку, каждый больше прошлого, и камере каждый раз приходится отступить. Потом все пятеро в одной упряжке.
const WALK = { clip: 'size', zone: 'pine', sun: [.7, .7] }, CREW = { clip: 'crew', zone: 'pine', sun: [.6, .6], clean: 2 };
const W = (q, x, y, z) => q.S(-z, x, y); // оси дубля size: вперёд на зрителя -z, право кадра -x
const head = (q, n, x, y, z) => q.bone(n, 'Head', x, y, z);
TT.tt2 = { shots: [
  { id: 'hop', ...WALK, beats: 2, t: [.06, .95], cam: (q, u) => { const h = head(q, 'frost_jerboa'); return { eye: W(q, mix(-7.4, -3.8, ease(u)), mix(.8, 1.6, u), mix(-3.4, -11, out(u))), at: h.clone().add({ x: 0, y: mix(.3, .1, u), z: 0 }), fov: mix(56, 54, u), roll: mix(-.12, .04, ease(u)) }; }, jolt: [[.3, .6], [.9, .8]] },
  { id: 'pair', ...WALK, beats: 1.5, t: [.95, 1.62], cam: (q, u) => ({ eye: W(q, mix(-3.4, -.6, ease(u)), mix(1, 2, u), mix(-13, -17, out(u))), at: W(q, mix(-1.3, -2.2, u), mix(2.2, 2.6, u), -2), fov: 52, roll: mix(.06, -.03, u) }) },
  { id: 'boar1', ...WALK, beats: 1.5, t: [1.88, 2.55], cam: (q, u) => ({ eye: W(q, mix(-2, 1.5, u), 1.4, mix(-14, -18, out(u))), at: W(q, mix(5.5, 2, ease(u)), 3.4, 1), fov: 60, roll: mix(-.1, .05, ease(u)) }), jolt: [[.5, 1.8]] },
  { id: 'boar2', ...WALK, beats: 1, t: [2.8, 3.2], cam: (q, u) => view(head(q, 'lava_babirusa'), { w: mix(9, 6.6, u), az: front(q) + mix(-.5, -.2, u), el: mix(-.05, .05, u), fov: 42, roll: mix(.06, 0, u), floor: -99 }) },
  { id: 'rap1', ...WALK, beats: 1.5, t: [3.5, 4.2], cam: (q, u) => ({ eye: W(q, mix(-11, -8, u), mix(1.2, .9, u), mix(-13, -17, out(u))), at: W(q, mix(-10, -5.5, ease(u)), mix(8, 5.6, ease(u)), 6), fov: 62, roll: mix(.12, -.05, ease(u)) }), jolt: [[.85, 2.2]] },
  { id: 'rap2', ...WALK, beats: 1.5, t: [4.5, 5.15], cam: (q, u) => { const h = head(q, 'magma_therizino'); return { eye: W(q, mix(-7.5, -6.4, u), mix(1, 2.2, u), mix(-3.4, -4.4, u)), at: h.lerp(W(q, -8.6, 1.5, 9), mix(1, 0, ease(u * 1.6))), fov: mix(66, 56, u), roll: mix(-.08, .04, u) }; } },
  { id: 'mam1', ...WALK, beats: 1.5, t: [5.1, 5.9], cam: (q, u) => ({ eye: W(q, mix(20, 17, u), 1, mix(-3, -8, u)), at: W(q, mix(15.5, 12, u), mix(5, 9, ease(u)), 22), fov: 60, roll: mix(.08, -.04, u) }), jolt: [[.2, 1.4], [.86, 1.6]] },
  { id: 'mam2', ...WALK, beats: 2, t: [6.15, 7.0], cam: (q, u) => ({ eye: W(q, mix(20, 13, u), mix(1.4, 2.4, u), mix(-16, -26, out(u))), at: W(q, mix(8, 5, u), mix(9.5, 8, u), 11), fov: 60, roll: mix(-.08, .03, u) }), jolt: [[.55, 2.6]] },
  { id: 'sky', ...WALK, beats: 1.5, t: [7.2, 7.8], cam: (q, u) => ({ eye: W(q, mix(-1, 0, u), mix(48, 24, into(u)), mix(13, 5, u)), at: W(q, .5, 2, 1), fov: 56, roll: mix(.3, -.05, u) }) },
  { id: 'land', ...WALK, beats: 1.5, t: [7.86, 8.45], cam: (q, u) => ({ eye: W(q, mix(3, 0, u), mix(1, 1.8, u), mix(-26, -34, out(u))), at: W(q, 0, mix(9, 12, u), 14), fov: 58, roll: mix(.1, 0, u) }), jolt: [[.14, 4]] },
  { id: 'tilt', ...WALK, beats: 2, t: [8.6, 9.3], cam: (q, u) => ({ eye: W(q, mix(3.2, 1.2, u), mix(4.4, 2.6, u), mix(-10, -9, u)), at: W(q, -.6, mix(4, 16.5, ease(u * 1.15)), 22), fov: mix(56, 62, u), roll: mix(-.07, .03, u) }) },
  { id: 'roar', ...WALK, beats: 1.5, t: [9.3, 9.95], cam: (q, u) => view(head(q, 'yeti_king'), { w: mix(19, 13.5, out(u)), az: front(q) + mix(.35, .05, u), el: mix(-.2, -.05, u), fov: 50, roll: mix(.08, -.03, u), floor: -99 }), jolt: [[0, 1.6], [.4, 1.2]] },
  { id: 'all', ...WALK, beats: 3, t: [11.1, 12.4], cam: (q, u) => ({ eye: W(q, mix(9, -1, ease(u)), mix(1.2, 5, u), mix(-17, -40, out(u))), at: W(q, 0, mix(8, 9.5, u), 10), fov: 56, roll: mix(-.05, 0, u) }) },
  { id: 'go1', ...CREW, beats: 2, t: [.8, 1.8], cam: (q, u) => ({ eye: q.S(mix(94, 102, u), mix(-30, -20, ease(u)), mix(4, 9, u)), at: q.S(mix(50, 46, u), 0, 6), fov: 58, roll: mix(-.1, .04, u) }), jolt: [[.1, 1.6], [.5, 1.6]] },
  { id: 'go2', ...CREW, beats: 2, t: [2.4, 3.3], cam: (q, u) => ({ eye: q.S(mix(-30, -24, u), mix(20, 7, ease(u)), mix(22, 34, u)), at: q.S(mix(20, 26, u), 0, 3), fov: 62, roll: mix(.1, -.04, u) }), jolt: [[.2, 1]] },
  { id: 'go3', ...CREW, beats: 2.5, t: [4.0, 5.1], cam: (q, u) => ({ eye: q.S(mix(110, 98, u), mix(9, -4, ease(u)), mix(34, 54, u)), at: q.S(mix(46, 36, u), 0, 4), fov: 60, roll: mix(-.08, .04, u) }) },
  { id: 'last', ...CREW, beats: 2.5, t: [5.6, 6.75], cam: (q, u) => { const h = head(q, 'frost_jerboa'); return view(h, { w: mix(17, 5.5, ease(u)), az: front(q) + mix(.5, .12, u), el: mix(.12, -.02, u), fov: 50, roll: mix(.1, -.12, u), floor: -99 }); } },
],
  // имена и редкость из src/shared/PetData.luau
  say: [
    { kind: 'words', a: ['hop', 0], b: ['pair', .95], text: 'Which one pulls\nyour sled?', y: .17, px: 112 },
    { kind: 'plate', a: ['hop', .55], b: ['pair', 1], text: 'Common', back: 'C9D3E6', ink: '22194A', y: .735 },
    { kind: 'plate', a: ['boar1', .45], b: ['boar2', 1], text: 'Rare', back: '3FA9FF', ink: 'FFFFFF', y: .735 },
    { kind: 'plate', a: ['rap1', .6], b: ['rap2', 1], text: 'Epic', back: 'B25CFF', ink: 'FFFFFF', y: .735 },
    { kind: 'plate', a: ['mam1', .2], b: ['mam2', 1], text: 'Legendary', back: 'FFB81F', ink: '22194A', y: .735 },
    { kind: 'plate', a: ['tilt', .15], b: ['roar', 1], text: 'Secret', back: 'FF3D8B', ink: 'FFFFFF', y: .735 },
    { kind: 'words', a: ['all', .1], b: ['go1', .8], text: 'All of them', y: .17, px: 134 },
    { kind: 'title', a: ['go2', .1], b: ['last', .4], text: 'Race a Yeti', tag: 'on Roblox', y: .165 },
  ] };
