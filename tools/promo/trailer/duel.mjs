// «He was winning»: хвастун и тот, кто едет ровно. Дубли takes/duel.luau.
import { mix, ease, out, into, seg, hill, keyed } from './kit.mjs';
const LINE = 2200, GAP = 64, WALL = LINE + 500;
const PINK = { sky: 'a9b6ff', haze: 'ffd9ee', top: '7d8cff', key: 3, fill: 1.3 }, A = { sun: [2.3, .75] }, B = { sun: [-.6, .75], zone: 'candy', look: PINK };
const HE = 'e9a36b', mug = (his, my = 'calm') => (h, T) => h == HE ? (typeof his == 'function' ? his(T) : his) : (typeof my == 'function' ? my(T) : my);
export const duel = { shots: [
  { id: 'go', clip: 'duelgo', mug: mug('grin', 'firm'), ...A, sun: [-.5, .8], beats: 5, t: [.5, 2.4], cam: (q, u) => ({ eye: q.P(LINE + mix(-52, -44, u), 32, mix(13, 11, u)), at: q.P(LINE + mix(10, 50, u), 32, 5), fov: 58 }) },
  { id: 'wave', clip: 'duelshow', mug: mug('grin'), ...B, beats: 5, t: [.6, 2.9], cam: (q, u) => ({ eye: q.S(mix(-19, -15, u), GAP + mix(-6, 4, u), 10.5), at: q.S(4, GAP, 6), fov: 50 }) },
  { id: 'hop1', clip: 'duelours', mug: mug('grin', 'firm'), ...A, beats: 4, t: [.7, 2.3], cam: (q, u) => ({ eye: q.S(mix(34, 26, u), mix(-13, -10, u), 5), at: q.S(-8, 1, 8), fov: 58 }) },
  { id: 'pose', clip: 'duelshow', mug: mug('grin'), ...B, beats: 5.5, t: [3.3, 5.5], cam: (q, u) => ({ eye: q.S(mix(-7, -15, u), GAP + mix(18, 9, u), 9 + q.sy * .8), at: q.S(mix(-1, 1, u), GAP, 7.2 + q.sy), fov: 52 }) },
  { id: 'hop2', clip: 'duelours', mug: mug('grin', 'firm'), ...A, sun: [-2.1, .8], beats: 4, t: [2.4, 3.95], cam: (q, u) => ({ eye: q.S(mix(15, 11, u), q.sx * .5 - 27, 10), at: q.S(-7, q.sx * .8, 7.5), fov: 62 }) },
  { id: 'nap', clip: 'duelshow', mug: mug('smile'), ...B, beats: 5, t: [7.0, 9.2], cam: (q, u) => ({ eye: q.S(mix(-7, 3, u), GAP + 17, 12 + q.sy * .6), at: q.S(mix(-2.5, .5, u), GAP, 5.6 + q.sy * .75), fov: 54 }) },
  { id: 'look', clip: 'duelcrash', mug: mug('grin'), ...B, beats: 7.5, t: [.7, 3.38], k: [[0, 1.3], [.45, 1.2], [.7, .6], [1, .45]], cam: (q, u) => ({ eye: q.S(-15, GAP + 11 + mix(-5, -7, u), mix(9, 8, u)), at: q.S(8, GAP + 11, 8), fov: 54 }) },
  { id: 'bonk', clip: 'duelcrash', mug: mug(T => T < 3.7 ? 'scared' : T < 5.6 ? 'dizzy' : 'oops'), ...B, beats: 5, t: [3.38, 5.25], cam: (q, u) => ({ eye: q.P(WALL - mix(46, 41, u), GAP - 5, 10), at: q.P(WALL, GAP - mix(1, 5, u), mix(10.5, 7.5, seg(u, .4, .8))), fov: 48 }), jolt: [[.02, 2], [.17, 3]] },
  { id: 'loom', clip: 'duelcrash', mug: mug('dizzy'), ...B, beats: 3, t: [5.2, 6.25], cam: (q, u) => ({ eye: q.P(WALL - 4.5, GAP - 11, mix(6, 7, u)), at: q.P(WALL - 26, GAP - 6, mix(8, 13, u)), fov: 64 }) },
  { id: 'cover', clip: 'duelcrash', mug: mug('scared'), ...B, beats: 3, t: [6.0, 7.05], cam: (q, u) => ({ eye: q.P(WALL - mix(27, 24, u), GAP - 5, mix(4, 3, u)), at: q.P(WALL - 10, GAP - 7, 4.2), fov: 48 }) },
  { id: 'pass', clip: 'duelpass', mug: mug('sad', 'smile'), ...B, beats: 6, t: [.9, 3.8], cam: (q, u) => ({ eye: q.P(WALL - mix(9, 11, u), GAP - 8, 6), at: q.P(WALL - 30, GAP - mix(13, 16, u), 5), fov: 60 }) },
  { id: 'bye', clip: 'duelpass', mug: mug('sad', 'smile'), ...A, beats: 3.5, t: [2.6, 4.1], cam: (q, u) => ({ eye: q.S(mix(15, 12, u), 19, 7), at: q.S(-3, 10, 5.5), fov: 54 }) },
  { id: 'cup', clip: 'duelagain', mug: mug('sad', 'glad'), ...A, beats: 3, t: [.05, 1.3], cam: (q, u) => ({ eye: q.S(mix(12, 14, u), 26, 5), at: q.S(-3, 18, 7.5), fov: 52 }) },
  { id: 'ask', clip: 'duelagain', mug: mug('sad', 'calm'), ...B, beats: 4, t: [1.6, 3.2], cam: (q, u) => ({ eye: q.S(5, GAP - 34, 8), at: q.S(-1, GAP - 18, 6), fov: 48 }) },
  { id: 'nod', clip: 'duelagain', mug: mug('smile', 'smile'), ...A, beats: 3, t: [3.2, 4.4], cam: (q, u) => ({ eye: q.S(5, 32, 7.5), at: q.S(-2, 18, 5.6), fov: 48 }) },
  { id: 'again', clip: 'duelagain', mug: mug('grin', 'firm'), ...A, sun: [-.5, .8], beats: 5.5, t: [4.4, 5.9], cam: (q, u) => ({ eye: q.P(LINE + mix(-46, -52, u), 32, 13), at: q.P(LINE + 10, 32, 5), fov: 58 }) },
], say: [
  { t: 'My friend never loses', from: ['go', 0], to: ['go', .96], y: 425 },
  { t: 'He is so far ahead', from: ['wave', .12], to: ['wave', .97], y: 425 },
  { t: 'Now he is posing', from: ['pose', .1], to: ['pose', .97], y: 425 },
  { t: 'Now he is sleeping', from: ['nap', .1], to: ['nap', .97], y: 425 },
  { t: 'Um, look behind you', from: ['look', .32], to: ['look', .97], back: 'FFE23D', y: 425 },
  { t: 'Bye', from: ['bye', .1], to: ['bye', .97], back: 'FFE23D', y: 425 },
  { t: 'Again?', from: ['ask', .3], to: ['ask', .97], y: 420 },
], end: { shot: 'again', at: .12, y: 430 } };
