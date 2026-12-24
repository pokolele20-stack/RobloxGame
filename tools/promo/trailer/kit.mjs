// Общее для роликов из road.mjs: плавности и камеры.
export const mix = (a, b, u) => a + (b - a) * u, ease = u => (u = Math.max(0, Math.min(1, u)), u * u * (3 - 2 * u)), out = u => 1 - (1 - Math.max(0, Math.min(1, u))) ** 3, into = u => u ** 3, seg = (u, a, b) => ease((u - a) / (b - a));
export const hill = (t, a, b, c, d) => ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)));
export const keyed = (keys, t) => { let a = keys[0]; if (t <= a[0]) return a[1]; for (const b of keys) { if (b[0] > t) return a[1] + (b[1] - a[1]) * ease((t - a[0]) / (b[0] - a[0])); a = b; } return a[1]; };
// Оси площадки, что стоит у дороги: d, x, y точка на трассе, yaw её поворот (как on(d, x, y) * A(0, yaw, 0) в дубле).
export const axes = (d, x, y, yaw) => (q, a, b, c) => { const o = q.P(d, x, y), f = q.P(d + 3, x, y).sub(q.P(d - 3, x, y)).normalize(), r = q.V(-f.z, 0, f.x).normalize(), C = Math.cos(yaw), S = Math.sin(yaw); return o.clone().addScaledVector(r, C * a + S * c).addScaledVector(f, S * a - C * c).add(q.V(0, b, 0)); };
