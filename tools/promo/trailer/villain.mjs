// «His side of the story»: погоня глазами йети. Дубли takes/villain.luau.
import { mix, ease, out, into, seg, hill, keyed, axes } from './kit.mjs';
const L = axes(1500, 84, -2.4, .9), Y = 'yeti_king';
const N = { clip: 'villainnest', sun: [-1.7, .7], shadow: 60 }, W = { clip: 'villainwall', sun: [.7, .8] }, R = { clip: 'villainramp', sun: [.9, .7] }, H = { clip: 'villainbell', sun: [.7, .8] }, G = { clip: 'villaingate', sun: [2.6, .8] };
const DUSK = { sky: '9aa0e0', haze: 'f6d3c6', top: '7f8ad8', sun: 'ffc49a', key: 2.7, fill: 1.25 }, D = { clip: 'villaindown', sun: [-1.5, .34], shadow: 60, look: DUSK };
const sad = (o = {}) => ({ dark: 1, open: 1.05, pupil: .5, look: [0, -.12], worry: 1.4, brow: .35, sad: .8, ...o });
const head = q => q.bone(Y, 'Head', 0, 0, -6);
export const villain = { shots: [
  { id: 'steal', ...N, beats: 4.5, t: [.3, 1.95], cam: (q, u) => ({ eye: L(q, mix(7.5, 5, ease(u)), mix(1.6, 2.6, u), mix(-41, -37, ease(u))), at: L(q, 0, mix(6.2, 8.6, u), -17), fov: 46, roll: mix(-.05, .02, u) }) },
  { id: 'sneak', ...N, beats: 3.5, t: [1.95, 3.2], cam: (q, u) => ({ eye: L(q, mix(-8, -10, u), 1.5, mix(-43, -50, u)), at: L(q, mix(.5, -2, u), 6.5, -20), fov: 54, roll: .04 }) },
  { id: 'pat', ...N, beats: 4.5, t: [3.3, 4.97], cam: (q, u) => ({ eye: L(q, mix(18, 15, u), mix(5, 4.4, u), mix(-37, -34, u)), at: L(q, 1, mix(5, 4.4, u), -15.5), fov: 48, roll: -.03 }), jolt: [[.28, .5], [.51, .4], [.69, .3]] },
  { id: 'face', ...N, beats: 4, t: [4.97, 6.15], cam: (q, u) => ({ eye: L(q, mix(-5, -3, u), mix(4, 5, u), mix(-41, -37, u)), at: head(q), fov: 40 }), face: (u, T) => ({ dark: 1, open: 1.2 * ease((T - 5.0) / .1), pupil: mix(.18, .52, ease((T - 5.42) / .25)), look: [0, -.55 * hill(T, 5.35, 5.5, 5.95, 6.2)], worry: 1.4 * ease((T - 5.45) / .3), brow: mix(.8, .3, ease((T - 5.4) / .3)), sad: ease((T - 5.6) / .3) }) },
  { id: 'far', ...N, beats: 3, t: [6.5, 7.75], cam: (q, u) => { const c = q.sled(0, 3, -10); return { eye: L(q, 13, mix(24, 26, u), 17), at: c.lerp(L(q, 8, 4, -60), .35), fov: 42 }; } },
  { id: 'go', ...N, beats: 2.5, t: [7.85, 8.95], cam: (q, u) => ({ eye: L(q, 7, 2.6, -50), at: L(q, 2, mix(9, 12, u), -10), fov: 60 }), face: () => sad({ brow: -.1, worry: .8, look: [.2, .1] }) },
  { id: 'w1', ...W, beats: 3.5, t: [.72, 2.24], cam: (q, u) => ({ eye: q.P(2100 + 46, 6, 6), at: q.P(2100 - 10, 0, 10), fov: 50 }), jolt: [[.96, 2.4]], face: () => ({ open: 1, pupil: .34, worry: .4, look: [0, -.2] }) },
  { id: 'w2', ...W, beats: 3, t: [2.44, 3.88], cam: (q, u) => ({ eye: q.P(2094, mix(35, 33, u), 20), at: q.bone(Y, 'Head', 0, -1, -8), fov: 50 }), jolt: [[.02, 2]], face: (u, T) => ({ open: 1.25, pupil: .2, look: [.36 * Math.cos(T * 11), .36 * Math.sin(T * 11)], worry: .8, brow: .5 }) },
  { id: 'w3', ...W, beats: 3, t: [4.12, 5.4], cam: (q, u) => ({ eye: q.P(2100 + 52, -7, 15), at: q.P(2100 - 14, 0, 11), fov: 46 }), jolt: [[.36, 2]], face: (u, T) => T < 4.5 ? { open: 1.2, pupil: .16, look: [.3 * Math.cos(T * 11), .3 * Math.sin(T * 11)], worry: .8, brow: .5 } : sad({ look: [.15, -.1] }) },
  { id: 'r1', ...R, beats: 3, t: [1.05, 2.3], cam: (q, u) => ({ eye: q.P(2500 + 58, -14, 4), at: q.P(2500, 0, mix(10, 8, u)), fov: 56 }), face: () => sad({ open: 1.1, worry: .5, look: [0, .2] }) },
  { id: 'r2', ...R, beats: 4, t: [2.3, 4.1], k: [[0, .6], [.25, .7], [.45, 1.3], [1, 1]], cam: (q, u) => ({ eye: q.P(2500 + 116, -20, 6), at: q.P(2500 + mix(6, 48, ease(u * 1.5)), 0, mix(10, 7, u)), fov: 42, roll: .03 }), jolt: [[.02, 1.4], [.32, 3]], face: (u, T) => T < 2.8 ? { open: 1.25, pupil: .2, look: [0, -.2], worry: 1.2, brow: .8 } : { dark: 1 } },
  { id: 'r3', ...R, beats: 2.5, t: [3.95, 5.2], cam: (q, u) => { const h = head(q); return { eye: h.clone().add(q.P(2560, 5, 0).sub(q.P(2540, 0, 0))).add(q.V(0, -2.5, 0)), at: h, fov: 48 }; }, face: (u, T) => sad({ open: 1.05 * ease((T - 4.1) / .15), lid: .2, look: [.1, .25] }) },
  { id: 'b1', ...H, beats: 4, t: [1.0, 2.42], cam: (q, u) => ({ eye: q.S(mix(24, 20, u), mix(-15, -12, u), 7), at: q.S(-15, 3, 11.5), fov: 62 }), face: () => sad({ open: 1.1, look: [-.1, -.35], worry: .5 }) },
  { id: 'b2', ...H, beats: 3.5, t: [2.42, 3.75], cam: (q, u) => ({ eye: q.P(2900 + 50, 5, 5), at: q.P(2900 + 2, 6, 14), fov: 56 }), jolt: [[.1, 1.2], [.72, 1.6]], face: (u, T) => ({ open: 1.1, pupil: .3, look: [-.4 * ease((T - 2.8) / .2), .4 * ease((T - 2.9) / .2)], worry: .9, brow: .7 }) },
  { id: 'b3', ...H, beats: 3, t: [3.75, 5.0], cam: (q, u) => { const h = head(q); return { eye: h.clone().add(q.P(2925, -4, 0).sub(q.P(2900, 0, 0))), at: h, fov: 42 }; }, face: () => sad({ look: [0, .1] }) },
  { id: 'g1', ...G, beats: 3.5, t: [.85, 2.1], cam: (q, u) => ({ eye: q.P(5000 + 40, 8, 5), at: q.P(5000 - 12, 0, 10), fov: 56 }), jolt: [[.95, 3]], face: () => sad({ open: 1.1, worry: .4, look: [0, -.2] }) },
  { id: 'g2', ...G, beats: 3.5, t: [2.2, 3.75], cam: (q, u) => ({ eye: q.P(4997, mix(28, 27, u), 18), at: q.bone(Y, 'Head', 0, 0, -7), fov: 50 }), face: (u, T) => T < 2.45 ? { open: 1.2, pupil: .18, worry: .6, brow: .8 } : sad({ look: [-.1, .3 * hill(T, 2.6, 2.9, 3.3, 3.6)] }) },
  { id: 'g3', ...G, beats: 3.5, t: [4.0, 5.6], cam: (q, u) => ({ eye: q.P(4994, mix(33, 31, u), mix(14, 12.5, u)), at: head(q).add(q.V(0, .5, 0)), fov: 48 }), face: (u, T) => sad({ lid: .28 * ease((T - 4.6) / .5), look: [.1, -.35] }) },
  { id: 'home', clip: 'villainhome', sun: [2.7, .24], look: DUSK, beats: 3.5, t: [.9, 3.1], cam: (q, u) => ({ eye: q.P(1440 + mix(50, 56, u), -16, 4), at: q.P(1440 + mix(4, 18, u), 2, 9.5), fov: 48 }), face: () => sad({ lid: .22, look: [0, -.45] }) },
  { id: 'lie', ...D, beats: 5.5, t: [.75, 3.3], cam: (q, u) => ({ eye: L(q, mix(6, 4, ease(u)), mix(5, 3.6, u), mix(-36, -33, ease(u))), at: L(q, -.5, mix(10.4, 7.6, ease(u)), -15), fov: 64 }), face: (u, T) => sad({ open: 1.05 * (1 - ease((T - 2.95) / .16)), lid: .1 + .45 * ease((T - 2.3) / .5), look: [.2, -.5] }) },
  { id: 'peek', ...D, beats: 9.5, t: [3.6, 7.9], cam: (q, u) => ({ eye: L(q, mix(3, 13.5, ease(u * 1.6)), mix(9, 5.4, ease(u * 1.6)), mix(-44, -63, ease(u * 1.6))), at: L(q, mix(-.5, 5, ease(u * 1.6)), mix(7, 6.2, u), -30), fov: 46 }), face: (u, T) => ({ dark: 1, one: 1, open: 1.15 * ease((T - 6.3) / .12), pupil: .3, look: [0, -.2] }) },
], say: [ // мысли йети
  { t: ['His side', 'of the story'], from: ['steal', 0], to: ['sneak', .8], back: 'FFE23D' },
  { t: 'Where is my egg?', from: ['face', .4], to: ['face', 1], tail: true },
  { t: 'Hey, that is mine', from: ['go', .05], to: ['w1', .35], tail: true },
  { t: 'Ow', from: ['w2', .2], to: ['w2', 1], tail: true },
  { t: 'Not fair', from: ['r3', .3], to: ['r3', 1], tail: true },
  { t: 'Just give it back', from: ['b1', .1], to: ['b1', .85], tail: true },
  { t: 'So close', from: ['g2', .35], to: ['g3', .5], tail: true },
  { t: ['At least', 'I have you'], from: ['lie', .2], to: ['lie', .85], y: 1400 },
], end: { shot: 'peek', at: .655, y: 330 } };
