"""Предметы: сани, яйца, деревья, скалы, ворота. Дополняет lib.py твёрдыми формами. Единицы и оси те же: studs, Z вверх, перед в -Y, пол z = 0.
Файл набора: K = Kit('snow', colors); функция с @K.prop на предмет; в конце K.done().
Просмотр: OUT=папка python3 -I tools/sculpt/kit_snow.py            все предметы одним листом <OUT>/kit_snow.jpg
          OUT=папка python3 -I tools/sculpt/kit_snow.py snow_pine 0123   один предмет крупно с выбранных сторон
Правила и список предметов: docs/props.md."""
import lib
from lib import *
from scipy.spatial import ConvexHull

class Prop(Model):
    """Один предмет. nodes: подвижные узлы имя -> точка вращения (флаг, фонарь, колесо); деталь прикрепляется к узлу через bone='имя'."""
    def __init__(self, mid, colors, nodes=None):
        super().__init__(mid, colors, {'Body': (None, (0, 0, 0), (0, 0, 1))}, gait='prop'); self.seat = None
        for n, a in (nodes or {}).items(): self.bones[n] = ('Body', A(*a), A(*a) + A(0, 0, 1))
    def faces(self, V, F, color, bone='Body', group='hard', mirror=False):
        """Выпуклое замкнутое тело: вершины V, грани F (многоугольники). color: имя слота или функция(центр грани, нормаль наружу) -> имя."""
        V = [A(*v) for v in V]; mid = sum(V) / len(V)
        for s in ((1, -1) if mirror else (1,)):
            for f in F:
                P = [V[i] for i in f]; n = sum((np.cross(P[i] - P[0], P[i + 1] - P[0]) for i in range(1, len(P) - 1)), np.zeros(3)); c = sum(P) / len(P)
                if n @ (c - mid) < 0: P, n = P[::-1], -n
                col = color(c, unit(n)) if callable(color) else color
                if s < 0: P = [p * A(-1, 1, 1) for p in P][::-1]
                for i in range(1, len(P) - 1): self.t.append([col, np.array([P[0], P[i], P[i + 1]]), [{side(bone, s < 0): 1.0}] * 3, group])
    def box(self, at, size, color, rot=(0, 0, 0), bevel=.08, taper=(1, 1), shift=(0, 0), bone='Body', group='hard', mirror=False):
        """Брус с фасками. at центр, size (x, y, z), taper сужение верха по x и y, shift сдвиг верха, bevel фаска (0: острые рёбра, 12 треугольников)."""
        x, y, z = (v / 2 for v in size); R = rotm(*rot); b = min(bevel, x * .9, y * .9, z * .9); rings = []
        for h, i in (((-z, b), (-z + b, 0), (z - b, 0), (z, b)) if b > 0 else ((-z, 0), (z, 0))):
            t = (h + z) / (2 * z); kx, ky = 1 + (taper[0] - 1) * t, 1 + (taper[1] - 1) * t; X, Y = x * kx - i, y * ky - i; c = b * .8
            q = [(X, -Y + c), (X, Y - c), (X - c, Y), (-X + c, Y), (-X, Y - c), (-X, -Y + c), (-X + c, -Y), (X - c, -Y)] if b > 0 else [(X, -Y), (X, Y), (-X, Y), (-X, -Y)]
            rings.append([R @ A(px + shift[0] * t, py + shift[1] * t, h) + A(*at) for px, py in q])
        self._rings(rings, color, bone, group, mirror)
    def _rings(self, rings, color, bone, group, mirror):
        n = len(rings[0]); V = [p for r in rings for p in r]; F = [tuple(range(n)), tuple(range(len(V) - n, len(V)))]
        F += [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(rings) - 1) for j in range(n)]; self.faces(V, F, color, bone, group, mirror)
    def beam(self, a, b, w, h, color, up=(0, 0, 1), **k):
        """Брус от точки a до точки b: ширина w, толщина h в сторону up."""
        a, b = A(*a), A(*b); d = unit(b - a); x = unit(np.cross(d, A(*up))); u = np.cross(x, d); L = np.linalg.norm(b - a); n0 = len(self.t); m = k.pop('mirror', False)
        self.box((0, 0, 0), (w, L, h), color, **k); M = np.stack([x, d, u], 1); o = (a + b) / 2; new = self.t[n0:]
        for t in new: t[1] = t[1] @ M.T + o
        if m: self.t += [[t[0], (t[1] * A(-1, 1, 1))[[0, 2, 1]], [{side(z, True): v for z, v in w_.items()} for w_ in t[2]], t[3]] for t in new]
    def cyl(self, a, b, r0, r1, color, sides=8, bevel=0, bone='Body', group='hard', mirror=False, spin=0.0):
        """Цилиндр, конус, диск от a до b."""
        a, b = A(*a), A(*b); d = unit(b - a); x = unit(np.cross(d, A(.31, .2, 1) if abs(d[2]) < .9 else A(1, 0, 0))); u = np.cross(d, x); S = [(0, r0 - bevel), (bevel, r0), (np.linalg.norm(b - a) - bevel, r1), (np.linalg.norm(b - a), r1 - bevel)] if bevel else [(0, r0), (np.linalg.norm(b - a), max(r1, .001))]
        self._rings([[a + d * h + (x * math.cos(2 * math.pi * (j + spin) / sides) + u * math.sin(2 * math.pi * (j + spin) / sides)) * r for j in range(sides)] for h, r in S], color, bone, group, mirror)
    def lathe(self, prof, colors, at=(0, 0, 0), rot=(0, 0, 0), sides=10, bone='Body', group='hard', mirror=False, wob=0.0, seed=1, spin=0.0):
        """Тело вращения вокруг Z: prof [(радиус, высота)...] снизу вверх, colors цвет каждого пояса (последний повторяется), wob неровность."""
        R = rotm(*rot); rnd = np.random.default_rng(seed); G = []
        for r, z in prof: G.append([R @ A(0, 0, z) + A(*at)] if r < 1e-4 else [R @ A(r * (1 + wob * rnd.uniform(-1, 1)) * math.cos(2 * math.pi * (j + spin) / sides), r * (1 + wob * rnd.uniform(-1, 1)) * math.sin(2 * math.pi * (j + spin) / sides), z) + A(*at) for j in range(sides)])
        self.loft(G, colors if isinstance(colors, (list, tuple)) else [colors], [{bone: 1.0}] * len(G), group, mirror=mirror)
    def stone(self, at, size, color, seed=1, n=18, rot=(0, 0, 0), flat=-.55, bone='Body', group='rock', mirror=False, top=None, topn=.55):
        """Гранёный камень, глыба льда, крона, сугроб: выпуклая оболочка случайных точек. size полуоси, flat срез низа (доля полуоси), top цвет граней, которые смотрят вверх круче topn."""
        rnd = np.random.default_rng(seed); g = (1 + 5 ** .5) / 2; i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = 2 * math.pi * i / g
        P = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) * rnd.uniform(.82, 1.12, (n, 1)) + rnd.normal(0, .05, (n, 3)); P[:, 2] = np.maximum(P[:, 2], flat); P = (P * A(*size)) @ rotm(*rot).T + A(*at)
        h = ConvexHull(P); col = color if top is None else (lambda c, m: top if m[2] > topn else (color(c, m) if callable(color) else color)); self.faces(P, [tuple(s) for s in h.simplices], col, bone, group, mirror)
    def net(self, P, color, group='net', bone='Body', loop=False, ends=None):
        """Сетка точек P[i][j]: вал, полотнище, скорлупа. Лицо смотрит вдоль (по i) x (по j). color: имя, список по i или функция(i, j, центр, нормаль) -> имя. loop: замкнуть по j. ends: цвет торцов вала, у которого первый и последний ряд лежат на полу."""
        n = len(P[0]); n0 = len(P)
        for i in range(n0 - 1):
            for j in range(n if loop else n - 1):
                k = (j + 1) % n; a, b, c, d = P[i][j], P[i + 1][j], P[i + 1][k], P[i][k]
                for q in (((a, b, c), (a, c, d)) if np.linalg.norm(a - c) <= np.linalg.norm(b - d) else ((a, b, d), (b, c, d))):
                    q = np.array(q); v = np.cross(q[1] - q[0], q[2] - q[0])
                    if np.linalg.norm(v) > 1e-6: self.t.append([color(i, j, q.mean(0), unit(v)) if callable(color) else color[min(i, len(color) - 1)] if isinstance(color, (list, tuple)) else color, q, [{bone: 1.0}] * 3, group])
        if ends: [self.net([[r[j] for r in P][::s], [A(0, P[0][j][1], 0)] * n0], ends, 'cap', bone) for j, s in ((0, 1), (-1, -1))]
    def bank(self, B, prof, k, color, low=.62, wave=0.0, group='round', cap=None):
        """Вал вдоль дороги подушками. B границы подушек по y, prof профиль [(x, z)...] от дороги наружу, k высота каждой подушки, low высота складки между ними. На обоих концах складка, профиль там один: стык соседних секций прячется в ней, торец закрыт цветом cap (color нижнего ряда)."""
        Y, H = [], []
        for a, b, h in zip(B, B[1:], k):
            for u in ((0, .1, .34, .68, .92) if b - a > 5.5 else (0, .13, .5, .87)): Y.append(a + (b - a) * u); H.append(low if u == 0 else max(low * 1.05, h * math.sin(math.pi * u) ** .42))     # у складки всегда подъём: иначе торец соседней секции торчал над ней полоской
        Y.append(B[-1]); H.append(low); n = len(prof) - 1; w = 2 * math.pi / (B[-1] - B[0])
        P = [[A((x + wave * math.sin(w * (y - B[0]) + i)) * (.6 + .4 * h) if 0 < i < n else x, y, z * h) for y, h in zip(Y, H)] for i, (x, z) in enumerate(prof)]; self.net(P, color, group, ends=cap or (color[0] if isinstance(color, (list, tuple)) else color))
    def puff(self, at, size, cols, sides=8, rot=(0, 0, 0), zig=0.0, border=(), low=-.35, n=3, group='round', bone='Body', wob=0.0, seed=1):
        """Пухлый купол без дна: сугроб, куст, ягода, шляпка. size полуоси, low низ в долях высоты, n поясов; border: на каких поясах цвет меняется на следующий из cols (или cols функция, как в net), zig: зубцы на этой границе."""
        R = rotm(*rot); rnd = np.random.default_rng(seed); e = np.linspace(math.asin(low), math.pi / 2, n + 1); w = 1 + wob * rnd.uniform(-1, 1, sides); G = []
        for i, t in enumerate(e):
            z = math.sin(t); G.append([R @ (A(math.cos(t) * math.cos(a) * w[j], math.cos(t) * math.sin(a) * w[j], z + (zig * (1 if j % 2 else -1) if i in border else 0)) * A(*size)) + A(*at) for j, a in enumerate(-2 * math.pi * (np.arange(sides) + (.5 if i % 2 and not zig else 0)) / sides)])
        self.net(G, cols if callable(cols) else [cols[min(len(cols) - 1, sum(i >= b for b in border))] for i in range(n)], group, bone, loop=True)
    def ball(self, at, size, color, rot=(0, 0, 0), bone='Body', group='round'):
        """Ягода, ком, горошина: икосаэдр с мягкими нормалями, 20 треугольников и круглый вид. size радиус или полуоси, color имя или функция(центр, нормаль)."""
        g = (1 + 5 ** .5) / 2; V = np.array([(a, b * g, 0) for a in (-1, 1) for b in (-1, 1)] + [(0, a, b * g) for a in (-1, 1) for b in (-1, 1)] + [(b * g, 0, a) for a in (-1, 1) for b in (-1, 1)]) / (1 + g * g) ** .5
        self.faces(V * (A(*size) if hasattr(size, '__len__') else size) @ rotm(*rot).T + A(*at), [tuple(f) for f in ConvexHull(V).simplices], color, bone, group)
    def leaf(self, at, yaw, l, w, h, cols, bend=.4, lobes=0, fold=.3, bone='Body', group='leaf', roll=0.0):
        """Лист домиком: жилка выше краёв, снизу плоское дно, поэтому у него есть толщина. h подъём у корня, bend провис к концу (доли длины), lobes зубцов на краю, cols: светлая половина, тёмная, низ."""
        a, r = math.radians(yaw), math.radians(roll); d, x = A(math.cos(a), math.sin(a), 0), A(-math.sin(a) * math.cos(r), math.cos(a) * math.cos(r), math.sin(r)); o = A(*at); n = max(3, 2 * lobes + 1); T = np.linspace(0, 1, n + 1); Z = A(0, 0, 1)
        W = [w * math.sin(math.pi * min(1, t * .86 + .1)) ** .8 * ((1.12 if i % 2 else .74) if lobes else 1) * (0 if i == n else 1) for i, t in enumerate(T)]; c = lambda t: o + d * l * t + Z * l * (h * t - bend * t * t)
        M = [c(t) for t in T]; E = {s: [c(t + (.05 if lobes and i % 2 else 0)) + x * s * W[i] - Z * fold * W[i] for i, t in enumerate(T)] for s in (1, -1)}
        for s in (1, -1): self.net([E[s], M] if s > 0 else [M, E[s]], cols[0 if s > 0 else 1], group, bone)
        self.net([E[-1], E[1]], cols[2], group + 'b', bone)
    def turned(self, rows, cols, sides=8, group='round', bone='Body', spin=0.0):
        """Тело вращения с зубцами снизу вверх. rows: (радиус, z[, dr[, dz]]), dr и dz сдвигают вершины через одну: рёбра, зубчатый край, лепестки. cols как в net."""
        G = []
        for r, z, *q in rows:
            dr, dz = (*q, 0, 0)[:2]; G.append([A((r + dr * e) * math.cos(a), (r + dr * e) * math.sin(a), z + dz * e) for j in range(sides) for a, e in ((-2 * math.pi * (j + spin) / sides, 1 if j % 2 else -1),)])
        self.net(G, cols, group, bone, loop=True)
    def flame(self, at, h, r, color, sway=(0, 0), twist=.5, sides=6, n=5, bone='Body', wave=.16, seed=0, group='round'):
        """Язык пламени: капля с тонким хвостом, тело изгибается волной и закручено. sway куда уходит кончик. color: имя или слои жара снизу вверх [(до какой доли высоты, имя)...], граница посреди пояса сетки (доли (i + .5) / n) ложится острыми зубцами."""
        o = A(*at); G = []; heat = color; color = heat if isinstance(heat, str) else lambda i, j, c, v: next(q for t, q in heat if (c[2] - o[2]) / h < t)
        for i in range(n + 1):
            t = i / n; w = r * (.62 + 1.5 * t if t < .25 else (1 - (t - .25) / .75) ** 1.15); c = o + A(*sway, 0) * t ** 1.6 + A(math.sin(5 * t + seed), math.cos(4 * t + seed), 0) * wave * r * min(1, 3 * t) * (1 - .3 * t) + A(0, 0, h * t)
            G.append([c + A(math.cos(a), math.sin(a), 0) * w * (1.12 if j % 2 else .84) for j in range(sides) for a in (-2 * math.pi * j / sides + twist * 2 * t + seed,)])
        self.net(G, color, group, bone, loop=True)
    def blob(self, build, color, lo, hi, h=.12, tris=500, group='blob', bone='Body'):
        """Слитная мягкая форма из мышц lib.Body: build(Body). Симметрична по x. Рисунок по ней: decal, poly, under с group='blob'."""
        b = Body(); build(b); V, F = b.mesh(lo, hi, h, tris); self.body(V, F, [{bone: 1.0}] * len(V), color, group); return b
    def on(self, n0, bone='Sway'):
        """Всё, что добавлено после n0, вешает на подвижный узел: крона, плод, парящий осколок."""
        for t in self.t[n0:]: t[2] = [{bone: 1.0}] * 3
    def turn(self, n0, rot=(0, 0, 0), at=(0, 0, 0), k=1.0, about=(0, 0, 0)):
        """Поворачивает и сдвигает всё, что добавлено после n0 = len(m.t)."""
        R = rotm(*rot); o = A(*about)
        for t in self.t[n0:]: t[1] = ((t[1] - o) * k) @ R.T + o + A(*at)
    def copy(self, n0, rot=(0, 0, 0), at=(0, 0, 0), k=1.0, about=(0, 0, 0)):
        """Повторяет детали, добавленные после n0, в другом месте (спицы, лепестки, колонны)."""
        n1 = len(self.t); self.t += [[t[0], t[1].copy(), t[2], t[3]] for t in self.t[n0:n1]]; self.turn(n1, rot, at, k, about)

class Kit:
    """Набор предметов с общей палитрой, до 32 слотов. Слоты Glow... светятся (в игре Neon), их не больше трёх."""
    def __init__(self, name, colors): self.id, self.colors, self.list = 'kit_' + name, colors, []
    def prop(self, f=None, nodes=None):
        if f is None: return lambda g: self.prop(g, nodes)
        self.list.append((f.__name__, f, nodes)); return f
    def make(self, name, f, nodes): m = Prop(name, self.colors, nodes); f(m); return m
    def done(self):
        import os, sys; from PIL import Image, ImageDraw
        if getattr(lib, 'kit_export', None): return lib.kit_export(self)
        out = os.environ.get('OUT', 'out/sculpt'); os.makedirs(out, exist_ok=True); names = sys.argv[1].split(',') if len(sys.argv) > 1 else None; views = sys.argv[2] if len(sys.argv) > 2 else '0'; V = ((38, 14), (90, 6), (4, 8), (150, 28), (215, 14), (38, 45))
        pick = [x for x in self.list if not names or x[0] in names]; W, H = (420, 400) if len(pick) > 1 else (900, 760); shots_ = []
        for name, f, nodes in pick:
            m = self.make(name, f, nodes); before = set(bpy.data.objects); m.objects(); mine = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']; P = np.concatenate([t[1] for t in m.t])
            print('TRIS', name, m.tris, 'SIZE', (P.max(0) - P.min(0)).round(1), 'FLOOR', P[:, 2].min().round(2))
            for v in views:
                f_ = f'{out}/{name}_{v}.png'; render(f_, *V[int(v)], (W, H), objs=mine); im = Image.open(f_).convert('RGB'); ImageDraw.Draw(im).text((8, 6), f'{name} {sum(m.tris)}', fill=(255, 255, 255)); shots_.append(im)
            for o in [o for o in bpy.data.objects if o not in before]: bpy.data.objects.remove(o)
        c = min(len(shots_), 4 if len(pick) > 1 else 2); sh = Image.new('RGB', (W * c, H * ((len(shots_) + c - 1) // c)))
        for i, im in enumerate(shots_): sh.paste(im, (i % c * W, i // c * H))
        sh.save(f'{out}/{self.id if len(pick) > 1 else pick[0][0]}.jpg', quality=90)
