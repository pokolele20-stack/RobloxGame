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
  // Герой с яйцом, йети у него за спиной; спотыкается, подхватывает яйцо у самого снега, прыгает в сани из-под морды: прыжок виден сбоку, между санями и пастью. Флаг снят: он закрывал голову прыгуна.
  { id: 'flee', clip: 'flee', long: 2.75, t: [2.36, 5.06], home: [20, 5, -175], hide: e => /^m:(flag|sled_husky\/Flag)/.test(e.d[1]), jolt: [[.2, .7], [.72, 1.2]], cam: q => { const h = q.head('me'), T = q.t, low = hop(T, 2.45, 3), far = hop(T, 2.95, 3.45), w = hop(T, 3.55, 4.3);
    return { eye: h.clone().add(q.V(mix(mix(-7.6, -11, low), -14, far), mix(-.3, -.8, low), mix(mix(.6, 2, low), -1, far))).lerp(q.V(-8, 2.4, -175.5), w), at: h.clone().lerp(yeti(q), mix(mix(.13, .1, low), .27, far)).add(q.V(0, mix(-.1, -.3, low), 0)).lerp(q.V(11.5, 7.6, -181.2), w), fov: mix(mix(51, 54, far), 49, w) }; } },
  { id: 'side', clip: 'run3', long: 1, t: [.74, 1.74], jolt: [[.46, .8]], cam: q => ({ eye: q.sled(-14, 3, -14), at: chase(q, mix(.38, .315, hop(q.t, .7, 1.1))), fov: mix(60, 63, hop(q.t, .7, 1.1)) }) },
  // Кулак йети падает в снег рядом с санями, комья летят в объектив, сани уходят в последний миг.
  { id: 'run', clip: 'run3', long: 1, t: [2.33, 3.33], jolt: [[.55, 1.4]], cam: q => { const w = hop(q.t, 2.9, 3.33); return { eye: q.sled(mix(11, 11.5, w), 2, mix(14, 18, w)), at: q.sled(-4.5, mix(5.6, 5, w), 2), fov: 58 }; } },
  { id: 'pan', clip: 'foe', long: 1.9, t: [.4, 2.3], jolt: [[.245, .9], [.76, .5]], cam: q => ({ eye: q.sled(4.5, 8.8, -13.5), at: chase(q, .16), fov: 42 }) },
  { id: 'egg', clip: 'eggh', long: 2.45, t: [.29, 2.95], jolt: [[.317, .7]], cam: q => { const h = q.head('pal'), v = hop(q.t, 1.2, 1.75); return { eye: h.clone().add(off(q, mix(4, 6, v), mix(4.6, 2, v), mix(6, 6.8, v))), at: h.clone().add(q.V(0, mix(-1, -.1, v), 0)).add(off(q, 0, 0, mix(.5, .2, v))), fov: mix(42, 41, v) }; } },
  { id: 'swap', clip: 'swapb', long: 1.5, t: [.42, 1.95], cam: near(.3, 60) },
  // Оба пригнулись, червь перелетает через сани и уходит в песок у них за спиной.
  { id: 'worm', clip: 'worm', long: 1.05, t: [1, 2.05], cam: q => { const w = hop(q.t, 1.15, 1.7); return { eye: q.sled(mix(-8.5, -8.6, w), mix(7.5, 8.6, w), mix(-6, -9, w)), at: q.sled(0, mix(7.5, 12.5, w), 6), fov: mix(56, 76, w) }; } },
  // Снежок дракону в пасть.
  { id: 'drake', clip: 'drake', long: .75, t: [1.55, 2.3], look: { fill: 2.15 }, cam: q => ({ eye: q.sled(22, 3.5, -14), at: q.sled(0, 6, 2).lerp(q.bone('inferno_dragon', 'Head'), .43), fov: 40 }) },
  { id: 'grip', clip: 'halta', long: 1.15, t: [0, 1.15], jolt: [[.29, 1.1]], cam: q => { const w = hop(q.t, .4, .9); return { eye: q.sled(mix(19, 13.5, w), mix(3, 15, w), mix(-13, -19, w)), at: q.sled(0, mix(8, 5, w), 7).lerp(yeti(q), mix(.47, .46, w)), fov: 64 }; } },
  { id: 'look', clip: 'halta', long: 1.45, t: [1.22, 2.67], cam: q => ({ eye: q.sled(8.5, 10, .5), at: pair(q).add(q.V(0, .1, 0)), fov: 46 }) },
  { id: 'leap', clip: 'hopa', long: 2.2, t: [.55, 3.2], cam: game },
  { id: 'land', clip: 'hopb', long: 1.85, t: [0, 2.3], cam: game },
  { id: 'kick', clip: 'drivea', long: 1.5, t: [1.82, 3.32], look: { fill: 1.9 }, cam: q => ({ eye: q.sled(-14, 5, -5), at: q.sled(1, 8.5, 13).lerp(q.head('pal'), .35 * hop(q.t, 2.2, 2.7)), fov: 54 }) },
  { id: 'end', clip: 'enda', long: 1.4, t: [0, 1.36], cam: q => ({ eye: q.sled(-15, 3.5, -14), at: chase(q, .38), fov: 62 }) },
].map(s => ({ ...s, look: { dark: 0, ...s.look } })); // сцены записаны в разное время суток, в ролике один день
