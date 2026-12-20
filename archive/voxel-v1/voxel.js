// Воксельные модели, заданные кодом. Единица = один воксель, Y вверх, морда смотрит в +Z.
// Сетка симметрична по X: воксели с индексами x и -x-1 зеркальны.

export class Vox {
  constructor() { this.m = new Map(); }
  static key(x, y, z) { return x + ',' + y + ',' + z; }
  has(x, y, z) { return this.m.has(Vox.key(x, y, z)); }
  get(x, y, z) { return this.m.get(Vox.key(x, y, z)); }
  set(x, y, z, c) { this.m.set(Vox.key(x, y, z), c); }

  box(x0, y0, z0, x1, y1, z1, c) {
    for (let x = x0; x <= x1; x++) for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) this.set(x, y, z, c);
  }
  // Эллипсоид по центрам вокселей. c — цвет или функция (x, y, z) => цвет.
  ellipsoid(cx, cy, cz, rx, ry, rz, c) {
    for (let x = Math.floor(cx - rx) - 1; x <= cx + rx + 1; x++)
      for (let y = Math.floor(cy - ry) - 1; y <= cy + ry + 1; y++)
        for (let z = Math.floor(cz - rz) - 1; z <= cz + rz + 1; z++) {
          const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, dz = (z + 0.5 - cz) / rz;
          if (dx * dx + dy * dy + dz * dz <= 1) this.set(x, y, z, typeof c === 'function' ? c(x, y, z) : c);
        }
  }
  // Коробка со скошенными рёбрами и углами (фаска c вокселей).
  rbox(x0, y0, z0, x1, y1, z1, c, col) {
    const e = (v, a, b) => Math.max(0, a + c - v, v - (b - c));
    for (let x = x0; x <= x1; x++) for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++)
      if (e(x, x0, x1) + e(y, y0, y1) + e(z, z0, z1) <= c) this.set(x, y, z, col);
  }
  // Перекрасить самый передний (по +Z) воксель в столбце (x, y).
  paintFront(x, y, c) {
    for (let z = 40; z >= -40; z--) if (this.has(x, y, z)) { this.set(x, y, z, c); return; }
  }
  recolor(fn) {
    for (const [k, c] of this.m) {
      const [x, y, z] = k.split(',').map(Number);
      const n = fn(x, y, z, c);
      if (n) this.m.set(k, n);
    }
  }
}

const mx = (x) => -x - 1;

export const PAL = {
  orange: [0.94, 0.47, 0.14],
  orangeDark: [0.80, 0.34, 0.10],
  cream: [1.0, 0.91, 0.76],
  brown: [0.20, 0.12, 0.09],
  white: [1, 1, 1],
  ember: [1.0, 0.80, 0.28],      // светится
  emberHot: [1.0, 0.95, 0.70],   // светится
  shell: [0.96, 0.94, 0.90],
  shellBand: [0.26, 0.74, 0.78],
  shellBandDark: [0.16, 0.55, 0.62],
};
export const GLOW = new Set(['ember', 'emberHot']);

export function buildFox() {
  const v = new Vox();
  const both = (x0, y0, z0, x1, y1, z1, c) => { v.box(x0, y0, z0, x1, y1, z1, c); v.box(mx(x1), y0, z0, mx(x0), y1, z1, c); };

  // хвост: дуга вверх, кремовый кончик, огонёк
  v.rbox(-2, 5, -10, 1, 9, -7, 1, 'orange');
  v.rbox(-3, 8, -13, 2, 15, -9, 1, 'orange');
  v.rbox(-2, 15, -12, 1, 18, -10, 1, 'cream');
  v.box(-1, 19, -12, 0, 21, -11, 'ember');
  v.box(-1, 22, -11, 0, 22, -11, 'emberHot');
  v.set(-1, 20, -11, 'emberHot'); v.set(0, 20, -11, 'emberHot');

  // тело и лапы
  v.rbox(-4, 2, -7, 3, 8, 3, 1, 'orange');
  for (const [z0, z1] of [[1, 3], [-7, -5]]) {
    both(1, 0, z0, 3, 2, z1, 'orange');
    both(1, 0, z0, 3, 1, z1, 'brown');
    both(1, 0, z1 + 1, 3, 0, z1 + 1, 'brown');
  }

  // голова: крупная, со скошенными рёбрами
  v.rbox(-7, 8, 0, 6, 18, 10, 2, 'orange');
  // уши
  const ear = [[3, 6], [3, 6], [4, 6], [4, 5], [5, 5]];
  ear.forEach(([x0, x1], k) => {
    const c = k >= 3 ? 'brown' : 'orange';
    both(x0, 19 + k, 3, x1, 19 + k, 5, c);
  });
  both(4, 19, 5, 5, 20, 5, 'cream');
  both(5, 21, 5, 5, 21, 5, 'cream');
  // щёки-кисточки
  both(7, 9, 5, 7, 11, 8, 'cream');
  both(8, 9, 6, 8, 10, 7, 'cream');
  // морда
  v.box(-2, 9, 11, 1, 11, 12, 'cream');

  // раскраска по маскам
  v.recolor((x, y, z, c) => {
    const ax = Math.abs(x + 0.5);
    if (c !== 'orange') return null;
    if (y >= 8 && z >= 7 && (y <= 11 || (y === 12 && ax > 4))) return 'cream';   // низ морды
    if (y >= 2 && y <= 7 && z >= 2 && ax < 3 && y < 8) return 'cream';           // манишка
    if (y === 2 && z > -6 && z < 3 && ax < 3) return 'cream';                    // брюхо
    if (ax < 1 && y >= 16 && z >= 4) return 'orangeDark';                        // отметина на лбу
    if (ax < 1 && y >= 8 && z <= -1 && z >= -7 && y <= 8) return 'orangeDark';   // полоса на спине
    return null;
  });

  // глаза и нос
  for (const y of [12, 13, 14]) { both(2, y, 10, 3, y, 10, 'brown'); }
  v.set(2, 14, 10, 'white'); v.set(mx(3), 14, 10, 'white');
  v.box(-1, 11, 12, 0, 11, 12, 'brown');
  return v;
}

export function buildEgg() {
  const v = new Vox();
  // профиль яйца: радиус слоя по высоте, низ шире верха
  const R = [3.2, 4.4, 5.1, 5.5, 5.7, 5.7, 5.5, 5.2, 4.8, 4.3, 3.7, 3.0, 2.2, 1.3];
  R.forEach((r, y) => {
    for (let x = -7; x <= 6; x++) for (let z = -7; z <= 6; z++) {
      if ((x + 0.5) ** 2 + (z + 0.5) ** 2 > r * r) continue;
      const a = Math.atan2(z + 0.5, x + 0.5);
      const tri = Math.abs(((a / Math.PI * 3) % 2 + 2) % 2 - 1); // зигзаг 0..1
      const mid = Math.round(4 + tri * 3);
      v.set(x, y, z, y >= mid && y < mid + 2 ? 'shellBand' : y === mid - 1 ? 'shellBandDark' : 'shell');
    }
  });
  return v;
}

function hash(x, y, z) {
  let h = (x * 374761393 + y * 668265263 + z * 2147483647) | 0;
  h = (h ^ (h >>> 13)) * 1274126177 | 0;
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}

const FACES = [
  { n: [1, 0, 0], u: [0, 1, 0], v: [0, 0, 1] },
  { n: [-1, 0, 0], u: [0, 0, 1], v: [0, 1, 0] },
  { n: [0, 1, 0], u: [0, 0, 1], v: [1, 0, 0] },
  { n: [0, -1, 0], u: [1, 0, 0], v: [0, 0, 1] },
  { n: [0, 0, 1], u: [1, 0, 0], v: [0, 1, 0] },
  { n: [0, 0, -1], u: [0, 1, 0], v: [1, 0, 0] },
];
const CORNERS = [[-1, -1], [1, -1], [1, 1], [-1, 1]];
const AO = [0.70, 0.83, 0.93, 1.0];

// Возвращает { solid, glow }: массивы позиций, нормалей, цветов и индексов.
// Скрытые грани отброшены, затенение в углах запечено в цвет вершин.
export function meshVox(vox, filter) {
  const out = { position: [], normal: [], color: [], index: [] };
  for (const [k, cname] of vox.m) {
    if (!filter(cname)) continue;
    const [x, y, z] = k.split(',').map(Number);
    const base = PAL[cname];
    const j = GLOW.has(cname) ? 1 : 0.975 + hash(x, y, z) * 0.05;
    for (const f of FACES) {
      const [nx, ny, nz] = f.n;
      if (vox.has(x + nx, y + ny, z + nz)) continue;
      const start = out.position.length / 3;
      const ao = [];
      for (const [su, sv] of CORNERS) {
        const ux = f.u[0] * su, uy = f.u[1] * su, uz = f.u[2] * su;
        const vx = f.v[0] * sv, vy = f.v[1] * sv, vz = f.v[2] * sv;
        const s1 = vox.has(x + nx + ux, y + ny + uy, z + nz + uz) ? 1 : 0;
        const s2 = vox.has(x + nx + vx, y + ny + vy, z + nz + vz) ? 1 : 0;
        const cr = vox.has(x + nx + ux + vx, y + ny + uy + vy, z + nz + uz + vz) ? 1 : 0;
        const a = (s1 && s2) ? 0 : 3 - (s1 + s2 + cr);
        ao.push(a);
        const b = (GLOW.has(cname) ? 1 : AO[a]) * j;
        out.position.push(x + 0.5 + 0.5 * (nx + ux + vx), y + 0.5 + 0.5 * (ny + uy + vy), z + 0.5 + 0.5 * (nz + uz + vz));
        out.normal.push(nx, ny, nz);
        out.color.push(base[0] * b, base[1] * b, base[2] * b);
      }
      if (ao[0] + ao[2] > ao[1] + ao[3]) out.index.push(start, start + 1, start + 2, start, start + 2, start + 3);
      else out.index.push(start + 1, start + 2, start + 3, start + 1, start + 3, start);
    }
  }
  return out;
}
