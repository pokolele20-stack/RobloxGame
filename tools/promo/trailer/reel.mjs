// Ролик страницы игры, выпуск 3 (docs/trailer3/plan.md): двое удирают от йети с его яйцом. long: длина плана в секундах, t: отрезок записи.
// Камеры ставятся здесь, движение всё из игры: какая запись откуда, смотри reel/tapes.sh.
export const WIDE = true, GAME = true;
const mix = (a, b, u) => a + (b - a) * u, ease = u => (u = Math.max(0, Math.min(1, u)), u * u * (3 - 2 * u)), hop = (t, a, b) => ease((t - a) / (b - a));
const game = q => ({ eye: q.tape.eye, at: q.tape.eye.clone().addScaledVector(q.tape.f, 30), fov: q.tape.fov });
const off = (q, x, y, z) => q.sled(x, y, z).sub(q.sled(0, 0, 0));
// Камера игры, подъехавшая к саням: тот же взгляд сзади сверху, герои крупнее.
const near = (k, f, l = .5) => q => { const s = q.sled(0, 5, 0), e = q.tape.eye.clone().lerp(s, k); return { eye: e, at: e.clone().addScaledVector(q.tape.f, 30).lerp(s, l), fov: f }; };
const yeti = q => q.bone('yeti_king', 'Head'), pair = q => q.head('pal').lerp(q.head('me'), .5), chase = (q, l) => q.head('pal').lerp(yeti(q), l);
export const SHOTS = [
  // Герой с яйцом, йети за спиной; спотыкается, ловит яйцо подбородком, слева приходят сани, прыжок. Морда йети бьёт в снег там, где он стоял.
  { id: 'flee', clip: 'flee', long: 2.6, t: [2.42, 5.4], home: [20, 5, -175], jolt: [[.288, .7], [.68, 1.2]], cam: q => { const h = q.head('me'), T = q.t, w = hop(T, 3.25, 4.3);
    return { eye: h.clone().add(q.V(mix(-11, -14, hop(T, 2.4, 3.4)), mix(-1, -1.4, w), 1)).lerp(q.V(-9, 10, -181.5), w), at: h.clone().add(q.V(0, mix(.4, 1, hop(T, 2.6, 3.2)), .5)).lerp(q.V(14, 7.5, -181), hop(T, 3.4, 4.5)), fov: mix(46, 55, w) }; } },
  { id: 'side', clip: 'run3', long: 1.1, t: [.6, 1.7], jolt: [[.55, .8]], cam: q => ({ eye: q.sled(-14, 3, -14), at: chase(q, mix(.38, .315, hop(q.t, .7, 1.1))), fov: mix(60, 63, hop(q.t, .7, 1.1)) }) },
  { id: 'run', clip: 'run2', long: 1.4, t: [.55, 1.95], cam: near(.35, 62) },
  { id: 'pan', clip: 'foe', long: 1.9, t: [.4, 2.3], jolt: [[.245, .9], [.76, .5]], cam: q => ({ eye: q.sled(4.5, 8.8, -13.5), at: chase(q, .16), fov: 42 }) },
  { id: 'egg', clip: 'eggh', long: 2.2, t: [.75, 2.95], jolt: [[.18, .7]], cam: q => { const h = q.head('pal'), w = hop(q.t, 1.2, 2.2); return { eye: h.clone().add(off(q, mix(8, 6.2, w), mix(1.5, 2, w), mix(3.6, 6.8, w))), at: h.clone().add(q.V(0, mix(-.7, -.1, w), 0)).add(off(q, 0, 0, mix(1, .2, w))), fov: 40 }; } },
  { id: 'swap', clip: 'swapb', long: 1.65, t: [.42, 2.07], cam: near(.3, 60) },
  { id: 'worm', clip: 'worm', long: 1.15, t: [1.05, 2.2], cam: near(.42, 60, .35) },
  { id: 'drake', clip: 'foe6a', long: .95, t: [1.95, 2.9], cam: game },
  { id: 'grip', clip: 'halta', long: .9, t: [0, .9], jolt: [[.37, 1.1]], cam: q => ({ eye: q.sled(-25, 8, -14), at: q.sled(0, mix(11, 13, hop(q.t, .2, .6)), 9), fov: 58 }) },
  { id: 'look', clip: 'halta', long: 1.3, t: [1.6, 2.9], cam: q => ({ eye: q.sled(8.5, 10, .5), at: pair(q).add(q.V(0, .1, 0)), fov: 46 }) },
  { id: 'leap', clip: 'hopa', long: 1.95, t: [1.05, 3.33], cam: game },
  // Игровая камера опускается раньше друга, и он на 0,15 с уходил за верх кадра: здесь она держит его до самого сугроба.
  { id: 'land', clip: 'hopb', long: 1.95, t: [.05, 2.36], cam: q => { const g = game(q), w = hop(q.t, .8, 1.03) * (1 - hop(q.t, 1.22, 1.46)), d = q.head('pal').sub(g.eye).normalize().multiplyScalar(30); return { ...g, at: g.at.clone().lerp(g.eye.clone().add(d), .6 * w), fov: g.fov + 8 * w }; } },
  { id: 'kick', clip: 'drivea', long: 1.55, t: [1.87, 3.42], cam: game },
  { id: 'end', clip: 'enda', long: 1.4, t: [0, 1.36], cam: q => ({ eye: q.sled(-15, 3.5, -14), at: chase(q, .38), fov: 62 }) },
].map(s => ({ ...s, look: { dark: 0, ...s.look } })); // сцены записаны в разное время суток, в ролике один день
