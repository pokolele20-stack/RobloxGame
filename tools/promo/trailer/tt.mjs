// Вертикальные ролики для TikTok: CUT=ttchase («Can a bunny outrun it?») и CUT=ttbo («Something bigger is coming»). Дубли: takes/tt.luau.
// Поля плана те же, что в shots.mjs. count: на плане виден счётчик метров, число берётся из дубля.
const mix = (a, b, u) => a + (b - a) * u, ease = u => (u = Math.max(0, Math.min(1, u)), u * u * (3 - 2 * u)), out = u => 1 - (1 - u) ** 3, into = u => u ** 3;
const run = (T, ...K) => { if (T <= K[0][0]) return K[0][1]; for (let i = 1; i < K.length; i++) if (T < K[i][0]) return mix(K[i - 1][1], K[i][1], ease((T - K[i - 1][0]) / (K[i][0] - K[i - 1][0]))); return K[K.length - 1][1]; };
const CHASE = [
  { id: 'hook', clip: 'ttbunny', beats: 2.5, t: [.5, 1.45], cam: (q, u) => ({ eye: q.S(mix(33, 28, u), mix(6, 4, u), mix(1.4, 2.4, u)), at: q.S(-4, 1, mix(12, 11, u)), fov: 72, roll: mix(.06, -.02, u) }), jolt: [[-.02, 2]] },
  { id: 'paws', clip: 'ttbunny', beats: 1.5, t: [1.5, 2.1], cam: (q, u) => ({ eye: q.S(mix(14, 6, u), 27, mix(6, 8, u)), at: q.S(mix(-1, -4, u), 0, 11), fov: 80, roll: .05 }) },
  { id: 'rider', clip: 'ttbunny', beats: 2, t: [2.1, 2.9], cam: (q, u) => ({ eye: q.S(mix(13, 11, u), mix(-7, -4, u), mix(6, 5, u)), at: q.S(-4, 1, mix(10, 13, u)), fov: 66, roll: .08 }) },
  { id: 'leap', clip: 'ttbunny', beats: 2, t: [3.0, 3.64], k: [[0, 1.6], [.45, .7], [1, .9]], cam: (q, u) => ({ eye: q.P(642, 6, 1.3), at: q.S(-2, 0, mix(5, 11, u)), fov: 80 }) },
  { id: 'crush', clip: 'ttbunny', beats: 1, t: [3.64, 3.93], cam: (q, u) => ({ eye: q.P(646, -26, 5), at: q.S(mix(-8, -14, u), 0, 11), fov: 78, roll: .06 }), jolt: [[.1, 2]] },
  { id: 'rise', clip: 'ttmeet1b', beats: 2, t: [.95, 1.75], cam: (q, u) => ({ eye: q.S(mix(-24, -20, u), mix(-24, -28, u), mix(7, 5, u)), at: q.S(mix(38, 20, u), mix(38, 34, u), mix(20, 26, u)), fov: 80 }) },
  { id: 'slam', clip: 'ttmeet1b', beats: 2, t: [1.66, 2.4], k: [[0, 1.2], [.35, .7], [1, 1]], cam: (q, u) => ({ eye: q.S(50, mix(-4, 2, u), 2.6), at: q.S(6, mix(1, 0, u), mix(20, 12, u)), fov: 70 }), jolt: [[.35, 3]] },
  { id: 'reach', clip: 'ttend', beats: 1.5, t: [.12, .72], cam: (q, u) => ({ eye: q.S(mix(12, 6, u), -19, 6), at: q.S(mix(-4, -8, u), 0, 11), fov: 74, roll: .06 }) },
  { id: 'spring', clip: 'ttend', beats: 1.5, t: [.74, 1.24], cam: (q, u) => ({ eye: q.S(30, mix(-5, -4, u), 4.4), at: q.S(6, mix(0, 1, u), mix(9, 15, u)), fov: 66, roll: -.05 }) },
  { id: 'stack', clip: 'ttbig', beats: 2, t: [.14, 1.0], cam: (q, u) => ({ eye: q.S(mix(150, 138, u), mix(-10, -4, u), mix(9, 7, u)), at: q.S(20, 2, 14), fov: 30 }) },
  { id: 'under', clip: 'ttbig', beats: 1.5, t: [1.0, 1.7], cam: (q, u) => ({ eye: q.S(mix(80, 66, u), mix(-15, -9, u), mix(5, 3, u)), at: q.bone('inferno_dragon', 'Head').lerp(q.S(20, 0, 10), .3), fov: 68, roll: -.08 }) },
  { id: 'smash', clip: 'ttbig', beats: 1.5, t: [1.62, 2.3], cam: (q, u) => ({ eye: q.S(mix(32, 22, u), -15, 4), at: q.S(mix(8, 0, u), 0, 10), fov: 78 }) },
  { id: 'worm', clip: 'ttmeet4g', zone: 'desert', beats: 1.5, t: [1.42, 2.1], cam: (q, u) => ({ eye: q.S(-30, 10, 8), at: q.S(50, -4, 26), fov: 80 }) },
  { id: 'octo', clip: 'ttmeet5g', zone: 'candy', puff: .35, beats: 1.5, t: [1.6, 2.25], cam: (q, u) => ({ eye: q.S(-22, mix(-30, -34, u), 8), at: q.S(mix(56, 30, u), mix(38, 44, u), 20), fov: 80 }) },
  { id: 'hippo', clip: 'ttmeet6g', zone: 'lava', beats: 1.5, t: [.85, 1.5], cam: (q, u) => ({ eye: q.S(-40, mix(-16, -20, u), 7), at: q.S(mix(80, 60, u), mix(30, 34, u), mix(34, 16, u)), fov: 80 }) },
  { id: 'whale', clip: 'ttmeet8g', zone: 'space', look: { exp: 1.35, key: 2.6, fill: 2.3 }, beats: 1.5, t: [1.35, 2.05], cam: (q, u) => ({ eye: q.S(-36, mix(14, 18, u), 6), at: q.S(mix(60, 34, u), mix(-20, -24, u), 30), fov: 82 }) },
  { id: 'tail', clip: 'ttmeet8g', zone: 'space', look: { exp: 1.35, key: 2.6, fill: 2.3 }, beats: 2.5, t: [2.3, 3.15], cam: (q, u) => ({ eye: q.S(mix(4, -2, u), mix(-9, -5, u), mix(9, 7, u)), at: q.S(-74, 7, mix(21, 22, u)), fov: mix(58, 54, u), roll: mix(.04, -.03, u) }) },
  { id: 'title', clip: 'ttend', beats: 4, t: [1.04, 1.84], k: [[0, 1], [.55, .6], [.8, 1.3], [1, 1.5]], cam: (q, u) => ({ eye: q.S(mix(38, 34, u), mix(9, 6, u), 2), at: q.S(-6, mix(0, -6, u), mix(15, 12, u)), fov: 80 }), jolt: [[.82, 3]] },
];
// Сцена спасения: сани стоят на 1055, мерки от них.
const HOME = 1055, A = (q, d, x, y) => q.P(HOME + d, x, y);
const FEAR = { open: 1.2, pupil: .18, brow: 1.2, worry: .9, hair: .9 };
const BO = [
  { id: 'maw', clip: 'ttsaveA', beats: 2, t: [.86, 1.33], cam: (q, u) => ({ eye: A(q, mix(27, 25, u), mix(-9, -8, u), 3), at: A(q, -8, -2, mix(20, 14, u)), fov: 78, roll: mix(.05, -.02, u) }), jolt: [[.55, 3]] },
  { id: 'pin', clip: 'ttsaveA', beats: 1.5, t: [1.3, 1.9], cam: (q, u) => ({ eye: A(q, 16, 10, mix(32, 28, u)), at: A(q, -4, 0, 3), fov: 60, roll: mix(0, .06, u) }) },
  { id: 'growl', clip: 'ttsaveA', beats: 2, t: [1.9, 2.75], cam: (q, u) => ({ eye: A(q, mix(16, 14, u), 5, 3), at: A(q, -8, -6, 13), fov: mix(76, 68, u) }) },
  { id: 'quake', clip: 'ttsaveB', beats: 2, t: [.05, .55], cam: (q, u) => ({ eye: A(q, mix(37, 35, u), -7, 2.2), at: A(q, 14, -3.5, 7.5), fov: 52 }), jolt: [[.4, 3]] },
  { id: 'look', clip: 'ttsaveB', beats: 2, t: [.4, 1.05], cam: (q, u) => ({ eye: A(q, mix(26, 24, u), -4, 13), at: q.bone('yeti_king', 'Head'), fov: 52 }), jolt: [[.25, 3]], face: (u, T) => ({ open: run(T, [.5, .2], [.72, 1.3]), pupil: run(T, [.5, .4], [.72, .14]), brow: run(T, [.5, -.2], [.72, 1.4]), worry: run(T, [.55, 0], [.75, .9]), hair: run(T, [.6, 0], [.8, 1.4]) }) },
  { id: 'far', clip: 'ttsaveB', beats: 1.5, t: [.95, 1.5], cam: (q, u) => ({ eye: A(q, 6, 22, 5), at: q.bone('big_bo', 'Body'), fov: 30 }), jolt: [[.1, 1], [.7, 1.5]] },
  { id: 'hands', clip: 'ttsaveB', beats: 1.5, t: [1.45, 2.05], cam: (q, u) => ({ eye: A(q, 44, -4, 3), at: q.bone('big_bo', 'Head'), fov: 70 }), jolt: [[.3, 2]] },
  { id: 'cower', clip: 'ttsaveB', beats: 1, t: [2.0, 2.3], cam: (q, u) => ({ eye: A(q, 22, -16, 6), at: A(q, -12, -8, 16), fov: 62 }), face: () => FEAR },
  { id: 'over', clip: 'ttsaveB', beats: 2, t: [2.25, 3.05], cam: (q, u) => ({ eye: A(q, 34, -34, 3), at: A(q, mix(20, -4, u), 2, mix(32, 20, u)), fov: 84 }), face: () => FEAR },
  { id: 'nab', clip: 'ttsaveB', puff: .2, beats: 1.5, t: [3.05, 3.5], cam: (q, u) => ({ eye: A(q, -26, -58, 10), at: A(q, -16, 6, 24), fov: 66 }), jolt: [[.05, 3]], face: () => FEAR },
  { id: 'shake', clip: 'ttsaveB', puff: .2, beats: 1.5, t: [3.45, 3.9], cam: (q, u) => ({ eye: A(q, mix(-104, -100, u), -8, 7), at: A(q, -20, 11, 29), fov: 56 }), face: () => FEAR },
  { id: 'throw', clip: 'ttsaveB', beats: 1.5, t: [3.85, 4.5], cam: (q, u) => ({ eye: A(q, mix(-46, -58, u), -64, 6), at: A(q, mix(-38, -76, u), 12, mix(28, 16, u)), fov: 76 }), jolt: [[.6, 2.5]], face: () => FEAR },
  { id: 'roar', clip: 'ttsaveB', beats: 2, t: [4.72, 5.42], cam: (q, u) => ({ eye: A(q, -78, 0, 10), at: q.bone('big_bo', 'Head'), fov: mix(62, 54, u) }) },
  { id: 'kind', clip: 'ttsaveB', beats: 2.5, t: [5.45, 6.25], cam: (q, u) => ({ eye: A(q, 18, -10, 7), at: A(q, -12, 8, 20), fov: 70 }) },
  { id: 'push', clip: 'ttsaveB', beats: 1.5, t: [6.3, 6.95], cam: (q, u) => ({ eye: A(q, 40, -12, 4), at: A(q, -4, 4, 14), fov: 70 }) },
  { id: 'title', clip: 'ttsaveB', beats: 3.5, t: [6.95, 8.1], cam: (q, u) => ({ eye: q.S(mix(44, 36, u), mix(-15, -10, u), mix(5, 3, u)), at: q.S(-6, mix(1, 0, u), 11.5), fov: 56 }) },
  { id: 'again', clip: 'ttend', beats: 2.5, t: [.16, 1.08], cam: (q, u) => ({ eye: q.S(mix(38, 36, u), mix(-3, -8, u), 2.4), at: q.S(-8, -1, mix(15, 21, u)), fov: 78, roll: mix(-.03, .05, u) }) },
];
export const TT = { ttchase: CHASE, ttbo: BO };
// Надписи: строки, цвет плиты и букв, с какого плана по какой. Счётчик стоит внизу на всём ролике, если назван план поимки.
export const TTSAY = {
  ttchase: [[['Can a bunny', 'outrun it?'], 'FFE23D', '22194A', 'hook', 'paws'], [['Giants strike too'], '35A2FF', 'FFFFFF', 'rise', 'slam'], [['Same road, later'], '3FDC5A', '22194A', 'stack', 'smash'], [['A giant in every world'], '35A2FF', 'FFFFFF', 'worm', 'whale'], [['How far will', 'you get?'], 'FFE23D', '22194A', 'tail', 'tail']],
  ttbo: [[['Caught at 1,033 m', 'Game over?'], 'FF4D5E', 'FFFFFF', 'maw', 'pin'], [['Something is coming'], '35A2FF', 'FFFFFF', 'quake', 'look'], [['Call Big Bo'], 'FFE23D', '22194A', 'nab', 'throw']],
};
export const TTEND = { ttchase: { shot: 'title', at: .06, y: 330, caught: .72 }, ttbo: { shot: 'title', at: .1, y: 330 } }; // название: план, доля плана, высота в точках 1080×1920; caught: доля, когда поймали
