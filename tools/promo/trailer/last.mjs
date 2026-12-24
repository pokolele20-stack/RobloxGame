// «The stars went out»: страшная сказка (docs/tiktok10.md, 10). Звёзды здесь свои: гаснут по одной, потом рядом, потом их закрывает зверь. Дубли takes/last.luau.
import { mix, ease, out, into, seg, hill } from './kit.mjs';
const rnd = s => () => (s = (s * 16807) % 2147483647) / 2147483647, R = rnd(77), clamp = u => Math.max(0, Math.min(1, u));
// небо над дорогой: крупные звёзды в ряд, мелкие россыпью, две «планеты» над самой дорогой
const ROW = Array.from({ length: 9 }, (_, i) => ({ az: -26 + i * 6.4 + (i % 2) * .8, el: 27 + 5 * Math.sin(i * 1.3), s: .62 + .12 * (i % 3) }));
const FIRST = { az: 4, el: 24, s: .95 };
const DUST = []; while (DUST.length < 260) { const q = { az: R() * 360 - 180, el: 5 + 80 * R() ** 1.25, s: .1 + .18 * R() ** 2.4, c: ['#ffffff', '#cfe0ff', '#ffe6c4', '#ffd0f4'][Math.floor(R() * 4)], f: R() * 6.28 }; DUST.push(q); }
const PLANET = [{ az: -7.5, el: 15.5 }, { az: 7.5, el: 15.5 }];
const tw = (q, T) => .75 + .25 * Math.sin(T * 3 + (q.f ?? q.az));
// Тьма поднимается от горизонта горбом: звезда гаснет, когда тень доросла до неё.
const hump = az => 74 * Math.exp(-((az / 46) ** 2)) * (.86 + .14 * Math.cos(az * .32)); // спина с шипами
const sky = ({ first = -1, row = -1, dark = 0, planets = 0, lid = 0, all = 1 }) => (q, u, T) => [
  ...DUST.map(d => { const out = clamp((hump(d.az) * dark * 1.15 - d.el) / 4); return { ...d, k: tw(d, T) * (1 - out) * all, p: .35 }; }),
  { ...FIRST, k: 1.15 * (first < 0 ? 1 : first < .35 ? (Math.sin(first * 70) > 0 ? 1 : .25) : 0), p: 1, s: FIRST.s * (first >= 0 && first < .35 ? 1.25 : 1), c: '#fff3c8' },
  ...ROW.map((d, i) => { const v = row * 10.5 - i; return { ...d, k: row < 0 || v < 0 ? tw(d, T) : v < .5 ? 1.6 * (1 - v / .5) : 0, s: d.s * (v > 0 && v < .5 ? 1.5 : 1), p: .9 }; }),
  ...(planets ? PLANET.map(d => ({ ...d, s: 1.75, k: planets, c: '#ffd257', lid, p: .15 })) : []),
];
// Глаза зверя: светят сквозь тьму там, где у него голова.
const NEAR = .42; // точка на луче к глазу: иначе морда закрыла бы свет
const eyes = (q, o) => [-1, 1].map(i => ({ at: q.S(-26, 3, 6).lerp(q.bone('void_tarasque', 'Head', i * 16, 14, -20), NEAR), s: 3.4 * NEAR, c: '#ffd257', p: .15, k: 1, lid: 0, ...o }));
// Последнее небо: звёзды парами. Одна пара моргнула, потом все сразу.
const PAIRS = [{ az: 2, el: 33, s: .78, r: .12, n: 0 }]; for (let k = 0; PAIRS.length < 24 && k < 4000; k++) { const az = R() * 56 - 28, el = 13 + 44 * R(); if (PAIRS.every(p => Math.hypot(p.az - az, p.el - el) > 6.6)) PAIRS.push({ az, el, s: .3 + .5 * R() ** 1.6, r: (R() - .5) * .8, n: PAIRS.length }); }
const pairs = (q, u, T) => [...DUST.map(d => ({ ...d, k: tw(d, T) * .7, p: .35, s: d.s * .8 })), ...PAIRS.flatMap(p => [-1, 1].map(i => { const one = p.n == 0 ? hill(T, 8.0, 8.08, 8.14, 8.24) : 0, all = hill(T, 9.0 + (p.n % 5) * .02, 9.09 + (p.n % 5) * .02, 9.2, 9.32), look = T > 8.9 ? 1 : 0; const w = p.s * 2.3; return { az: p.az + i * w * Math.cos(p.r), el: p.el + i * w * Math.sin(p.r), s: p.s * (1 + .45 * hill(T, 9.25, 9.4, 20, 21)), k: 1, c: T > 9.15 ? '#ffd257' : '#fff6de', lid: Math.max(one, all), p: T > 9.15 ? .1 : .8 }; }))];
const SNOW = { haze: '27407a', top: '0c1236', sky: '6f8fd8', clouds: .1, sun: 'a8c0ff', key: 1.3, fill: 1.0, rim: .9, edge: .5, rays: 0, fog: [160, 1000], vig: .45, exp: 1.1 };
const NIGHT = { haze: '0d0a26', top: '05040f', sky: '3a3478', clouds: .12, sun: '625cc0', key: 1.7, fill: .75, rim: .9, edge: .5, rays: 0, fog: [90, 760], vig: .5, exp: 1.12 };
const DEEP = { ...NIGHT, haze: '07051a', fill: .5, key: .75, fog: [60, 420] };
const WARM = (k = 95) => q => ({ at: q.sled(-3.4, 8.2, -1.6), k: k * (1 + .06 * Math.sin(q.t * 23) + .05 * Math.sin(q.t * 37)) });
const mood = (id, beats, t, cam, o = {}) => ({ id, clip: 'lastquiet', zone: 'space', beats, t, cam, look: NIGHT, lamp: WARM(), stars: sky({}), sun: [2.6, .7], ...o });
const L = (q, x, y, z) => q.sled(x, y, z);
const AHEAD = [.4, .7], MOON = [2.6, .7]; // луна за спиной или над дорогой
const run = (id, clip, beats, t, cam, o = {}) => ({ id, clip, zone: 'space', beats, t, cam, look: { ...NIGHT, edge: 1.3, rim: 2, fill: 1 }, puff: .3, lamp: WARM(), mug: () => 'scared', stars: sky({ first: 1, row: 2 }), sun: MOON, ...o });
export const last = { shots: [
  mood('none', 6, [.3, 2.85], (q, u) => ({ eye: q.S(mix(18, 15, u), mix(8.6, 7, u), mix(8, 7, u)), at: q.S(-14, -1, 9), fov: 62 }), { mug: (h, T) => T < 1.7 ? 'firm' : 'relief', hide: e => e.skin == 'spirit_stag' }),
  mood('hum', 3.5, [3.3, 4.7], (q, u) => ({ eye: q.S(mix(9, 8, u), 7.4, 8), at: q.S(-2, 0, 6.6), fov: 54 }), { mug: () => 'smile' }),
  mood('star', 4.5, [5.6, 7.5], (q, u) => ({ eye: q.S(-20, 2, 7), at: q.S(30, 0, 18), fov: 60 }), { puff: .3, sun: MOON, stars: (q, u, T) => sky({ first: (T - 6) / 1, planets: .9 })(q, u, T) }),
  mood('ears', 2.5, [7.1, 8.3], (q, u) => ({ eye: q.S(mix(47.7, 44.6, u), 11.2, 9.1), at: q.S(20, 0, 12), fov: 52 }), { stars: sky({ first: 1 }) }),
  mood('row', 5, [8.5, 10.55], (q, u) => ({ eye: q.S(-20, 2, 6), at: q.S(30, 0, 19), fov: 66 }), { puff: .3, sun: MOON, stars: (q, u, T) => sky({ first: 1, row: seg(u, .12, .92), planets: .9 })(q, u, T) }),
  mood('lamp', 4, [10.55, 12.15], (q, u) => ({ eye: q.S(10, 9, 7.6), at: q.S(-2, -1.4, 7.8), fov: 60 }), { mug: () => 'scared', jolt: [[.05, .5], [.84, .8]], stars: sky({ first: 1, row: 2 }) }),
  run('half', 'lastrise', 5.5, [.1, 2.3], (q, u) => ({ eye: q.S(-26, 3, 5), at: q.S(40, 0, 36), fov: 74 }), { jolt: [[.12, .6], [.4, .6], [.68, .6]], look: { ...DEEP, fog: [30, 130] }, sun: MOON, stars: (q, u, T) => [...sky({ first: 1, row: 2 })(q, u, T), ...eyes(q, {})] }),
  run('eyes', 'lastrise', 5.5, [2.4, 4.7], (q, u) => ({ eye: q.S(-26, 3, 6), at: q.S(40, 0, mix(38, 44, u)), fov: mix(64, 46, ease(u)) }), { look: { ...DEEP, fog: [30, 130] }, sun: MOON, stars: (q, u, T) => [...sky({ first: 1, row: 2 })(q, u, T), ...eyes(q, { lid: hill(u, .3, .36, .4, .48) + hill(u, .72, .76, .78, .84) })] }),
  run('rise', 'lastrise', 6, [5, 7.7], (q, u) => ({ eye: q.S(-20, 9, 4.5), at: q.S(40, 0, mix(44, 40, u)), fov: 74 }), { jolt: [[.7, 1]], look: u => ({ ...DEEP, fog: [mix(30, 220, ease(u * 2.4)), mix(130, 900, ease(u * 2.4))], edge: 1.2, rim: 1.6 }), stars: (q, u, T) => [...sky({ first: 1, row: 2 })(q, u, T), ...eyes(q, { lid: seg(u, .06, .16) })] }),
  run('dash', 'lastunder', 3, [.1, 1.3], (q, u) => ({ eye: q.S(-24, 6, 9), at: q.S(40, 0, 26), fov: 80 }), { jolt: [[.33, .6], [.68, .8]] }),
  run('legs', 'lastunder', 4, [1.2, 2.75], (q, u) => ({ eye: q.S(11, q.sx * .9 + mix(-5, 5, u), 6.4), at: q.S(-24, q.sx * .5, 15), fov: 82 }), { jolt: [[.1, .8], [.4, .8], [.7, .8]] }),
  run('gap', 'lastunder', 4, [2.75, 4.3], (q, u) => ({ eye: q.S(mix(12, 20, ease(u)), q.sx + mix(5, 9, u), 6), at: q.S(-40, 0, mix(26, 36, u)), fov: 76 })),
  run('light', 'lastchase', 2.5, [.5, 1.5], (q, u) => ({ eye: q.S(-24, 6, 10), at: q.S(40, 0, 14), fov: 62 }), { look: NIGHT }),
  run('jaws', 'lastchase', 3.5, [1.3, 2.7], (q, u) => ({ eye: q.S(13.5, q.sx - 6, 4.4), at: q.S(-40, 0, 36), fov: 88 }), { jolt: [[.2, .6], [.5, .6], [.8, .6]] }),
  run('jump', 'lastchase', 2.5, [2.35, 3.28], (q, u) => ({ eye: q.S(-28, 5, 8), at: q.S(30, 0, 17), fov: 64 }), { look: { ...NIGHT, exp: 1.2 } }),
  { id: 'home', clip: 'lastcalm', hide: e => e.skin == 'spirit_stag' || e.d?.[1] == 'c' && e.d[4] == '6fc3ff', /* столб света над чужим бонусом */ beats: 5, t: [.35, 2.5], cam: (q, u) => ({ eye: q.S(mix(22, 17, u), 10, 8), at: q.S(-10, 0, 9), fov: 58 }), mug: (h, T) => T < 1.9 ? 'scared' : 'relief', look: SNOW, lamp: WARM(70), stars: pairs, sun: AHEAD },
  { id: 'up', clip: 'lastcalm', hide: e => e.d?.[1] == 'c' && e.d[4] == '6fc3ff', beats: 4, t: [3.7, 5.6], cam: (q, u) => ({ eye: q.S(mix(13, 12, u), 6, 6), at: q.S(-1, 0, 7), fov: 54 }), mug: (h, T) => T < 4.7 ? 'relief' : 'smile', look: SNOW, lamp: WARM(70), stars: pairs, sun: AHEAD },
  { id: 'blink', clip: 'lastcalm', puff: .4, beats: 9.5, t: [6.4, 10.4], cam: (q, u) => ({ eye: q.S(-19, 3, 4.6), at: q.S(24, 0, mix(19, 23, ease(u * 2))), fov: 72 }), mug: () => 'scared', look: SNOW, lamp: WARM(70), stars: pairs, sun: AHEAD },
], say: [
  { t: 'No one is chasing him', from: ['none', 0], to: ['none', .82], y: 330 },
  { t: 'The stars are going out', from: ['row', .3], to: ['row', .98], y: 330 },
  { t: 'Those are not planets', from: ['eyes', .5], to: ['eyes', .98], y: 330 },
], end: { shot: 'blink', at: .02, cut: ['blink', .39], y: 430 } };
