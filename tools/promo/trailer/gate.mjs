// «Wrong time to be closed»: ворота, у которых встали догонялки. Дубли takes/gate.luau.
import { mix, ease, out, into, seg, hill, keyed } from './kit.mjs';
const W = 5000, P = W + 900, me = m => () => m;
const NIGHT = { sky: '2a3f9c', haze: '4d68c4', top: '0c1240', exp: 1, key: 1.7, fill: 1.0, clouds: .15 }, DUSK = { sky: '27406e', haze: '3f6b72', top: '0f1a48', exp: 1.08, key: 2, fill: 1.1, clouds: .2 };
const angry = (o = {}) => () => ({ dark: 1, open: .75, pupil: .26, brow: .8, ...o }), puzzled = look => (u, T) => ({ dark: 1, open: .95, pupil: .3, brow: .1, worry: .35, look: look ? look(T) : [0, 0] });
export const gate = { shots: [
  { id: 'run', clip: 'gateshut', mug: me('scared'), face: angry(), beats: 4, t: [.1, 1.5], cam: (q, u) => ({ eye: q.S(mix(18, 15, u), -8, 7), at: q.S(-7, 1.6, 7.4), fov: 62 }) },
  { id: 'near', clip: 'gateshut', mug: me('glad'), beats: 3, t: [.55, 1.75], cam: (q, u) => ({ eye: q.S(-15, 3, 12), at: q.S(30, 0, 13), fov: 62 }) },
  { id: 'skid', clip: 'gateshut', mug: me('scared'), beats: 4, t: [1.75, 3.0], cam: (q, u) => ({ eye: q.P(W - 22, 17, 5), at: q.P(mix(W - 46, W - 27, u), 0, 5.5), fov: 62 }), jolt: [[.8, 2]] },
  { id: 'deer', clip: 'gateshut', mug: me('oops'), beats: 6, t: [3.4, 6.2], cam: (q, u) => ({ eye: q.P(W - mix(48, 45, u), 6, 9), at: q.P(W, 0, 23), fov: 68 }) },
  { id: 'both', clip: 'gateshut', mug: me('oops'), face: angry({ brow: .5 }), beats: 4.5, t: [6.7, 8.3], cam: (q, u) => ({ eye: q.P(W - 17, -9, 7), at: q.P(W - 45, 1, 10), fov: 62 }) },
  { id: 'deer2', clip: 'gateshut', mug: me('oops'), beats: 3, t: [8.2, 9.3], cam: (q, u) => ({ eye: q.P(W - 44, 9, 14), at: q.P(W, 0, 25), fov: 58 }) },
  { id: 'sit', clip: 'gateshut', mug: me('calm'), face: puzzled(), beats: 7, t: [9.3, 12.1], cam: (q, u) => ({ eye: q.P(W - 16, 8, 6), at: q.P(W - 48, 0, 10), fov: 62 }) },
  { id: 't1', clip: 'gatetrain', mug: me('firm'), beats: 3, t: [.2, 1.4], home: [-45, 6, 150], cam: (q, u) => ({ eye: q.V(-35.5, 8, 145), at: q.V(-45, 7.2, 149.6), fov: 36 }) },
  { id: 'wait', clip: 'gatewait', face: puzzled(), look: NIGHT, beats: 4, t: [.9, 2.9], cam: (q, u) => ({ eye: q.P(W - 7, 9, 8), at: q.P(W - 48, 0, 16), fov: 66 }) },
  { id: 't2', clip: 'gatetrain', mug: me('firm'), beats: 3, t: [2.6, 3.8], home: [-45, 6, 150], cam: (q, u) => ({ eye: q.V(-34, 5, 147), at: q.V(-46, 5.2, 150), fov: 48 }) },
  { id: 'wait2', clip: 'gatewait', face: () => ({ dark: 1, open: .02 }), look: NIGHT, beats: 3.5, t: [3.6, 5.4], cam: (q, u) => ({ eye: q.P(W - 9, -8, mix(34, 30, u)), at: q.P(W - 46, 0, 11), fov: 60 }) },
  { id: 'back', clip: 'gateopen', mug: me('firm'), face: () => ({ dark: 1, open: .02 }), beats: 4, t: [1.1, 2.35], cam: (q, u) => ({ eye: q.P(W - 82, 10, 8), at: q.P(W - 135, -3, 11), fov: 64 }) },
  { id: 'crack', clip: 'gateopen', mug: me('firm'), beats: 4.5, t: [2.55, 3.35], cam: (q, u) => ({ eye: q.P(W - 74, 3, 9), at: q.P(W, 0, 20), fov: 62 }) },
  { id: 'thru', clip: 'gateopen', mug: me('glad'), face: angry(), beats: 3.5, t: [3.0, 4.25], cam: (q, u) => ({ eye: q.P(W + 34, 12, 6), at: q.P(W - 10, 0, 13), fov: 62 }) },
  { id: 'bonk', clip: 'gateopen', face: puzzled(), beats: 4, t: [3.95, 5.5], cam: (q, u) => ({ eye: q.P(W - 26, 54, 15), at: q.P(W - 17, 0, 15), fov: 60 }), jolt: [[.12, 2.5]] },
  { id: 'no2', clip: 'gateopen', face: puzzled(), beats: 4.5, t: [5.35, 6.95], cam: (q, u) => ({ eye: q.P(W - 20, -52, 18), at: q.P(W - 15, 0, 19), fov: 60 }) },
  { id: 'calm', clip: 'gateafter', mug: (h, T) => T < 3.2 ? 'relief' : 'glad', look: DUSK, beats: 7.5, t: [1.3, 4.45], cam: (q, u) => ({ eye: q.P(P + 12, -9, 7), at: q.P(P - 3, 3.2, 7.4), fov: 52 }) },
  { id: 'eyes', clip: 'gateafter', mug: (h, T) => T < 5.4 ? 'smile' : 'scared', look: DUSK, beats: 6, t: [4.45, 6.95], cam: (q, u) => ({ eye: q.P(P + 12, -9, 7), at: q.P(P - 3, 3.2, 7.4), fov: mix(52, 46, u) }) },
  { id: 'leap', clip: 'gateafter', mug: me('scared'), look: DUSK, beats: 1.75, t: [6.95, 7.55], cam: (q, u) => ({ eye: q.P(P + 12, -9, 6), at: q.P(P - 3, 3.2, mix(8, 17, u * u)), fov: mix(56, 66, u) }) },
], say: [
  { t: 'Almost safe', from: ['run', 0], to: ['run', .97] },
  { t: 'Come back faster', from: ['deer', .3], to: ['deer', .97], back: 'FFE23D' },
  { t: 'Um', from: ['both', .25], to: ['both', .97] },
  { t: 'Hi', from: ['sit', .05], to: ['sit', .4], y: 1330, x: 620 },
  { t: 'He just waited', from: ['wait', .1], to: ['wait', .97], back: 'BFE3FF' },
  { t: 'Come back faster', from: ['no2', .12], to: ['no2', .97], back: 'FFE23D' },
], end: { shot: 'calm', at: .42, y: 430, off: ['eyes', .1] } };
