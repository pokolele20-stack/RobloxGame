"""Яйца и мелочи: девять яиц, гнездо, монета, сундук, три зелья, лакомство, клочок шерсти.
Главная мысль: в каждом яйце уже кто-то живёт, и его видно. Снежное светится знаком сквозь иней, шишка раскрылась и показывает янтарь, жеода треснула,
пустынное сторожит скарабей, сладкое завязано бантом как подарок, лавовое еле держит жар, грибное спит под шляпкой, космическое носит кольцо, из меха йети смотрят глаза.
Скорлупа у всех одна (Oval EGG: высота 5,5, ширина 4,4), макушка с украшением поднимает рост до 6,4–6,9. Перед в -Y, стоит на z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('eggs', {'Snow': '#F6FBFF', 'Pale': '#CBE4FF', 'Ice': '#7CCBFF', 'Ice2': '#3F8CEB', 'Navy': '#2B3C94', 'Leaf': '#63C23F', 'Leaf2': '#2C8446', 'Lime': '#BDEB55', 'Bark': '#7A4A2C', 'Wood': '#C07F3E', 'Cream': '#FFF1D2', 'Vio': '#8F63F2', 'Vio2': '#5232B0',
    'Pink': '#F58CFF', 'Rose': '#FF6DB4', 'Red': '#F03F58', 'Gold': '#FFC53A', 'Gold2': '#E28A1C', 'Teal': '#25BDB4', 'Teal2': '#176178', 'Lapis': '#2A57D0', 'Obs': '#3B2A44', 'Obs2': '#66496A', 'Orange': '#FF7A2A', 'Night': '#2A2478', 'Night2': '#4C3DBE', 'Straw': '#EBC36E', 'Lilac': '#C9B0FF',
    'GlowIce': '#84F6F6', 'GlowGold': '#FFE874', 'GlowFire': '#FFC23A', 'GlowPink': '#FF86F2'})

def hidden(m, floor=True):
    """Убирает треугольники, которых не видно ниоткуда: торцы внутри брёвен, спинки накладок, низ коробок. Из точек грани пускаются лучи наружу; ни один не вышел на простор, значит грань лишняя.
    floor: снизу стоит земля. Подвижные узлы ничего не заслоняют и проверяются только по себе."""
    from mathutils.bvhtree import BVHTree
    node = lambda t: next(iter(t[2][0])); P = np.concatenate([t[1] for t in m.t]); size = np.linalg.norm(P.max(0) - P.min(0)); far = size * 2; near = size * .16; q = []
    m._bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); m._lo, m._hi, m._sz = P[:, 2].min(), P[:, 2].max(), size     # тени считаются по полной модели
    g = (1 + 5 ** .5) / 2; i = np.arange(400) + .5; z = 1 - 2 * i / 400; D = np.stack([np.cos(2 * math.pi * i / g) * np.sqrt(1 - z * z), np.sin(2 * math.pi * i / g) * np.sqrt(1 - z * z), z], 1)
    for b in m.bones:
        T = [t for t in m.t if node(t) == b]; W = T + ([t for t in m.t if node(t) == 'Belt'] if b == 'Body' else [])
        if not T: continue
        V = np.concatenate([t[1] for t in W]); bvh = BVHTree.FromPolygons(V.tolist(), [(i, i + 1, i + 2) for i in range(0, len(V), 3)])
        for t in T:
            a, u, v = t[1][0], t[1][1] - t[1][0], t[1][2] - t[1][0]; n = np.cross(u, v); l = np.linalg.norm(n)
            if l < 1e-6: continue
            n /= l; k = 9; S = [a + u * (.03 + .91 * x / k) + v * (.03 + .91 * y / k) + n * size * 2e-4 for x in range(k + 1) for y in range(k + 1 - x)]; E = D[D @ n > .02]; seen = False
            for p in S:
                for d in E:
                    r = far if not floor or d[2] >= -.02 else (p[2] - .05) / -d[2]
                    if r > near and bvh.ray_cast(p.tolist(), d.tolist(), r)[0] is None: seen = True; break
                if seen: break
            if seen: q.append(t)
    m.t = q; return m

make = K.make
def ready(name, f, nodes):
    """Ставит предмет на пол и убирает грани, которых не видно ни с одной стороны (яйцо качается, поэтому низ остаётся)."""
    m = make(name, f, nodes)
    for t in m.t: t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    return hidden(m, floor=False)
K.make = ready

# ---------- поверхность яйца ----------
class Oval:
    """Половинки двух эллипсоидов с общим центром: низ пузатый, верх вытянут. Все украшения садятся на неё точно."""
    def __init__(self, z, r, lo, up): self.C, self.r, self.lo, self.up = A(0, 0, z), r, lo, up
    def on(self, p, off=0.0):
        q = A(*p) - self.C; h = self.up if q[2] > 0 else self.lo; s = 1 / math.sqrt((q[0] ** 2 + q[1] ** 2) / self.r ** 2 + (q[2] / h) ** 2); q = q * s
        n = unit(A(q[0] / self.r ** 2, q[1] / self.r ** 2, q[2] / h ** 2)); o = self.C + q + n * off; return A(o[0], o[1], max(0, o[2]))
    def at(self, a, z, off=0.0):
        """Точка на высоте z под углом a: 0 спереди, 90 слева у зверя (+X)."""
        q = z - self.C[2]; h = self.up if q > 0 else self.lo; r = self.r * math.sqrt(max(1e-6, 1 - (q / h) ** 2)); a = math.radians(a); return self.on((r * math.sin(a), -r * math.cos(a), z), off)
    def frame(self, a, z, rot=0):
        P = self.at(a, z); N = unit(self.at(a, z, .1) - P); b = math.radians(a); X = A(math.cos(b), math.sin(b), 0); Y = np.cross(N, X); c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot)); return P, N, X * c + Y * s, Y * c - X * s

EGG = Oval(2.3, 2.2, 2.42, 3.2)

def face(m, color, pts, out, group='hard', bone='Body'):
    """Многоугольник веером, лицом в сторону out."""
    for i in range(1, len(pts) - 1):
        q = [pts[0], pts[i], pts[i + 1]]; n = np.cross(q[1] - q[0], q[2] - q[0])
        if np.linalg.norm(n) > 1e-7: m.t.append([color, np.array(q if n @ out > 0 else [q[0], q[2], q[1]]), [{bone: 1.0}] * 3, group])

def shell(m, color, zs=(0, .55, 1.3, 2.2, 3.1, 4.0, 4.8, 5.3), sides=16, o=EGG, group='shell'):
    """Гладкая скорлупа. color(i пояс, j грань) -> имя."""
    R = [[o.at(360 * (j + .5 * (i % 2)) / sides, z) for j in range(sides)] for i, z in enumerate(zs)]; col = color if callable(color) else lambda i, j: color
    face(m, col(0, 0), R[0], A(0, 0, -1), group); top = o.C + A(0, 0, o.up)
    for i in range(len(R) - 1):
        for j in range(sides):
            k = (j + 1) % sides; a, b, c, d = R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]; n = (a + b + c + d) / 4 - o.C
            for t in (((a, b, d), (b, c, d)) if i % 2 == 0 else ((a, b, c), (a, c, d))): face(m, col(i, j), list(t), n, group)
    for j in range(sides): face(m, col(len(R) - 1, j), [R[-1][j], R[-1][(j + 1) % sides], top], A(0, 0, 1), group)

def hull(m, color, n, seed, o=EGG, group='shell', jit=.06):
    """Гранёная скорлупа: выпуклая оболочка точек на яйце. color(центр, нормаль, номер) -> имя."""
    rnd = np.random.default_rng(seed); i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = math.pi * (1 + 5 ** .5) * i + rnd.uniform(-.25, .25, n)
    P = np.array([o.on(o.C + A(math.cos(t) * math.sin(p), math.sin(t) * math.sin(p), math.cos(p)), rnd.uniform(-jit, jit)) for p, t in zip(ph, th)])
    for q, s in enumerate(ConvexHull(P).simplices): c = P[s].mean(0); face(m, color(c, unit(c - o.C), q), [P[x] for x in s], c - o.C, group)

def mark(m, color, polys, a, z, h=.16, rot=0, k=1.0, o=EGG, inset=.86, dome=0.0, side=None, sink=.08, bone='Body'):
    """Выпуклый знак, который облегает поверхность: polys многоугольники [(вправо, вверх)...] вокруг точки (a, z)."""
    P, N, X, Y = o.frame(a, z, rot)
    for q in polys:
        q = [A(*p) * k for p in q]; c = sum(q) / len(q); f = lambda p, off: o.on(P + X * p[0] + Y * p[1], off); lo, hi, n = [f(p, -sink) for p in q], [f(c + (p - c) * inset, h) for p in q], len(q); C = f(c, h + dome)
        for i in range(n): j = (i + 1) % n; face(m, side or color, [lo[i], lo[j], hi[j], hi[i]], lo[i] + lo[j] - 2 * f(c, 0) + N * .2, 'mark', bone)
        if dome: [face(m, color, [hi[i], hi[(i + 1) % n], C], N, 'mark', bone) for i in range(n)]
        else: face(m, color, hi, N, 'mark', bone)

def strip(m, color, path, w, h, closed=True, o=EGG, top=.72, group='band'):
    """Валик по поверхности вдоль точек path [(угол, высота)...]: w полуширина, h высота. color: имя или список по кругу."""
    n = len(path); P = [o.at(a, z) for a, z in path]; S = []
    for i in range(n):
        N = unit(o.at(*path[i], .1) - P[i]); T = unit(P[(i + 1) % n] - P[i - 1]) if closed else unit(P[min(n - 1, i + 1)] - P[max(0, i - 1)]); B = np.cross(N, T); S.append((o.on(P[i] - B * w, -.06), o.on(P[i] - B * w * top, h), o.on(P[i] + B * w * top, h), o.on(P[i] + B * w, -.06), N, B))
    for i in range(n if closed else n - 1):
        a, b = S[i], S[(i + 1) % n]; c = color if isinstance(color, str) else color[i % len(color)]
        for q, out in (((a[0], b[0], b[1], a[1]), a[4] * .4 - a[5]), ((a[1], b[1], b[2], a[2]), a[4]), ((a[2], b[2], b[3], a[3]), a[4] * .4 + a[5])): face(m, c, list(q), out, group)
    if not closed: [face(m, color if isinstance(color, str) else color[0], list(s[:4]), P[e] - P[i], group) for s, e, i in ((S[0], 0, 1), (S[-1], n - 1, n - 2))]

def drape(m, color, zb, off=.24, mid=(4.2, 4.9), o=EGG, lip=None, group='drape', top=None):
    """Шапка снега или глазури: нижний край по высотам zb (чётное число столбцов), выше столбцов вдвое меньше."""
    n = len(zb); ang = lambda i: 360 * i / n; hi = max(zb); lo = min(zb); G = [[o.at(ang(i), z, -.05) for i, z in enumerate(zb)], [o.at(ang(i), z + .06, off * (.75 + .6 * (hi - z) / (hi - lo + .01))) for i, z in enumerate(zb)], [o.at(ang(i), z + max(.35, (mid[0] - z) * .55), off) for i, z in enumerate(zb)]]
    for r in range(2):
        for i in range(n): j = (i + 1) % n; q = [G[r][i], G[r][j], G[r + 1][j], G[r + 1][i]]; face(m, lip if lip and r == 0 else color, q, sum(q) / 4 - o.C + A(0, 0, -1.5 if r == 0 else 0), group)
    H = [[o.at(ang(i), z, off) for i in range(0, n, 2)] for z in mid]; k = n // 2
    for i in range(k): j = (i + 1) % k; a, b, c = G[2][2 * i], G[2][2 * i + 1], G[2][(2 * i + 2) % n]; [face(m, color, list(t), sum(t) / 3 - o.C, group) for t in ((a, b, H[0][i]), (b, H[0][j], H[0][i]), (b, c, H[0][j]))]
    for r in range(len(mid) - 1):
        for i in range(k): j = (i + 1) % k; q = [H[r][i], H[r][j], H[r + 1][j], H[r + 1][i]]; face(m, color, q, sum(q) / 4 - o.C, group)
    T = o.C + A(0, 0, o.up + off) if top is None else A(*top)
    for i in range(k): face(m, color, [H[-1][i], H[-1][(i + 1) % k], T], A(0, 0, 1), group)

def scale(m, a, z, w, l, lift, main, tip, under, o=EGG, curl=0.0, down=False, group='scale', ridge=.2, rot=0, go=0.0):
    """Чешуя, лист, клок меха: гранёный клин от точки (a, z) вверх (down: вниз, rot: на угол), кончик отходит на lift. go: отступ корня от точки."""
    P, N, X, Y = o.frame(a, z, 180 if down else rot); f = lambda x, y, off: o.on(P + X * x + Y * (y + go), off)
    bl, br, bm, ml, mr, mc = f(-w * .62, 0, .02), f(w * .62, 0, .02), f(0, 0, ridge * .8), f(-w, l * .5, lift * .45), f(w, l * .5, lift * .45), f(0, l * .52, lift * .5 + ridge); t = f(0, l, lift) + N * curl
    for q, c in (((bl, bm, mc, ml), main), ((bm, br, mr, mc), main), ((ml, mc, t), tip), ((mc, mr, t), tip)): face(m, c, list(q), N, group)
    face(m, under, [ml, mr, t], -N + Y * .3, group); face(m, under, [bl, br, mr, ml], -N, group)

def gem(m, at, d, l, w, c, tip=None, sides=5, neck=.42):
    """Острый кристалл: короткая призма и длинное жало."""
    m.crystal(at, d, l, w, [c, tip or c], 'Body', sides=sides, neck=neck, mirror=False)

def leaf(m, a, z, w, l, lift, main, vein, under, o=EGG, curl=.12):
    """Лист: широкий у трети длины, острый кончик отогнут, две половины разного тона."""
    P, N, X, Y = o.frame(a, z); f = lambda x, y, off: o.on(P + X * x + Y * y, off); q = [(0, w * .55, .0), (.34, w, lift * .2), (.72, w * .62, lift * .62)]
    L, R, C = [f(-x, l * y, h) for y, x, h in q], [f(x, l * y, h) for y, x, h in q], [f(0, l * y, h + .17) for y, x, h in q]; t = f(0, l, lift) + N * curl
    for i in range(2): face(m, main, [L[i], C[i], C[i + 1], L[i + 1]], N); face(m, vein, [C[i], R[i], R[i + 1], C[i + 1]], N)
    face(m, main, [L[2], C[2], t], N); face(m, vein, [C[2], R[2], t], N); face(m, under, [L[1], R[1], R[2], t, L[2]], -N)

star = lambda n, r, q, s=0: [[(0, 0)] + [(R * math.sin(t), R * math.cos(t)) for R, t in ((q, 2 * math.pi * (i - .5) / n + s), (r, 2 * math.pi * i / n + s), (q, 2 * math.pi * (i + .5) / n + s))] for i in range(n)]
ngon = lambda n, r, x=0, y=0, k=1.0, s=0.0: [(x + r * math.sin(2 * math.pi * (i + s) / n), y + r * k * math.cos(2 * math.pi * (i + s) / n)) for i in range(n)]
PAW = [ngon(7, .52, 0, -.36, .86), ngon(6, .25, -.66, .2, 1.3), ngon(6, .26, -.24, .62, 1.3), ngon(6, .26, .24, .62, 1.3), ngon(6, .25, .66, .2, 1.3)]
BOLT = [[(.12, 1.0), (-.62, -.12), (-.02, -.12), (.42, .95)], [(.02, .14), (.62, .14), (-.2, -1.05)]]
flake = lambda r: [[(x * math.cos(t) + y * math.sin(t), y * math.cos(t) - x * math.sin(t)) for x, y in q] for t in [i * math.pi / 3 for i in range(6)] for q in ([(-.13 * r, .1 * r), (0, 0), (.13 * r, .1 * r), (.11 * r, .8 * r), (0, r), (-.11 * r, .8 * r)], [(0, .5 * r), (.36 * r, .78 * r), (.26 * r, .9 * r), (0, .68 * r)], [(0, .5 * r), (0, .68 * r), (-.26 * r, .9 * r), (-.36 * r, .78 * r)])]

# ---------- яйца ----------
@K.prop
def egg_snow(m):
    """Яйцо, примёрзшее к сугробу: снежная шапка с завитком и сосульками, сбоку ледяные кристаллы, вязаный северный пояс, на лбу горит снежинка."""
    shell(m, lambda i, j: ('Ice2', 'Ice2', 'Ice', 'Ice', 'Pale', 'Pale')[i], (0, .7, 1.5, 2.3, 3.2, 4.2), 14)
    strip(m, 'Navy', [(a, 1.75) for a in range(0, 360, 30)], .52, .14)
    for i in range(10): mark(m, ('GlowIce', 'Snow')[i % 2], [[(0, .36), (.32, 0), (0, -.36), (-.32, 0)]], i * 36 + 14, 1.75, .24)
    mark(m, 'GlowIce', flake(1.02), 14, 3.2, .24); mark(m, 'Snow', star(4, .55, .18), 108, 3.0, .16); mark(m, 'Snow', star(4, .55, .18), -80, 3.0, .16); mark(m, 'GlowIce', star(6, .8, .28), 188, 3.05, .18)
    zb = [4.35, 4.4, 4.2, 3.55, 2.8, 3.6, 3.9, 3.0, 2.5, 3.4, 4.0, 3.4, 2.9, 3.7, 4.2, 3.6, 2.7, 3.5, 4.0, 3.3, 2.6, 3.5, 4.1, 4.3]
    drape(m, 'Snow', zb, .3, (4.6, 5.1), lip='Pale', top=(0, 0, 5.6))
    m.pipe([(0, .25, 4.95), (.75, .3, 6.05), (-.5, .1, 6.35), (-1.05, -.25, 6.0), (-.8, -.4, 5.55)], lambda s: 1.1 * (1 - s) ** .8 + .08, ['Snow'], 'Body', 'swirl', n=7, sides=7)
    for i in (4, 8, 12, 16, 20): p = EGG.at(360 * i / 24, zb[i], .2); m.lock([p + A(0, 0, .3), p + A(0, 0, -.2), p + A(0, 0, -.85)], .19, .19, (0, 1, 0), [('GlowIce', 'Ice')[i // 4 % 2]], 'Body', 'ice', n=1, w0=1, mirror=False)
    for a, z, l, w, c, t in ((62, 4.7, 1.8, .42, 'Ice', .8), (90, 4.35, 1.3, .36, 'Ice2', .5), (36, 4.95, 1.25, .32, 'GlowIce', 1.1)): p, n, *_ = EGG.frame(a, z); gem(m, p - n * .1, n + A(0, 0, t), l, w, c, 'Snow' if c != 'GlowIce' else c)
    for a, l, w, t, c in ((52, 1.7, .46, 34, 'Ice'), (128, 1.9, .5, 30, 'Ice2'), (200, 1.6, .46, 40, 'Ice'), (262, 1.9, .5, 30, 'Ice2'), (335, 1.5, .44, 42, 'Ice')):
        b = math.radians(a); d = A(math.sin(b), -math.cos(b), 0); gem(m, d * 1.9 + A(0, 0, .25), d * math.sin(math.radians(t)) + A(0, 0, math.cos(math.radians(t))), l, w, c, 'Snow')
    m.lathe([(2.1, 0), (2.05, .4), (1.4, .75)], ['Snow'], sides=11, wob=.1, seed=9)

@K.prop
def egg_pine(m):
    """Кедровая шишка, из которой растёт лес: бурые чешуи раскрываются и к макушке зеленеют, в щелях горит янтарная смола, наверху маленькая ёлочка в снегу."""
    shell(m, 'GlowFire', (0, .8, 2.2, 3.6, 4.5), 10)
    for i, (z, n, w, l, lift, c, t) in enumerate(((.05, 9, .62, 1.2, .3, 'Bark', 'Wood'), (.5, 10, .66, 1.3, .38, 'Bark', 'Wood'), (1.05, 10, .7, 1.35, .46, 'Bark', 'Straw'), (1.7, 10, .7, 1.35, .52, 'Wood', 'Straw'), (2.35, 9, .7, 1.35, .56, 'Leaf2', 'Leaf'), (2.95, 8, .7, 1.35, .58, 'Leaf2', 'Lime'), (3.55, 7, .68, 1.35, .6, 'Leaf', 'Lime'), (4.1, 6, .62, 1.2, .55, 'Leaf', 'Lime'))):
        for j in range(n): scale(m, 360 * (j + .5 * (i % 2)) / n + 8, z, w, l, lift, c, t, 'Bark' if i < 4 else 'Leaf2', ridge=.18, curl=.08)
    m.cyl((0, 0, 4.6), (0, 0, 5.4), .22, .2, 'Bark', 6)
    for z, r, h, c in ((5.05, .98, .75, 'Leaf2'), (5.5, .76, .65, 'Leaf'), (5.92, .52, .72, 'Lime')): m.lathe([(r * .3, z + .08), (r, z), (r * .5, z + h * .5), (0, z + h)], ['Leaf2', c, c], sides=7, wob=.12, seed=int(z * 10))
    for a, z, r in ((40, 5.28, .6), (165, 5.3, .6), (285, 5.75, .42)): b = math.radians(a); m.stone((r * math.sin(b), -r * math.cos(b), z), (.42, .34, .2), 'Snow', a, 11, flat=-.3)
    for a, z in ((20, 1.75), (-50, 2.3), (104, 2.35), (175, 1.75), (-125, 1.8)): p, n_, *_ = EGG.frame(a, z); m.lock([p + n_ * .45 + A(0, 0, .35), p + n_ * .62, p + n_ * .5 - A(0, 0, .5)], .22, .22, tuple(n_), ['GlowFire'], 'Body', 'resin', n=3, w0=.3, peak=.7, mirror=False)

@K.prop
def egg_crystal(m):
    """Жеода: гранёная каменная скорлупа треснула наискосок, внутри светится друза, от разлома бегут трещины, крупные кристаллы пробили макушку и бок."""
    hull(m, lambda c, n, q: ('Vio2', 'Vio2', 'Night2')[q % 3] if c[2] < 2.6 else ('Vio2', 'Night2', 'Vio')[q % 3], 64, 5, jit=.05)
    rim = [(-.2, 1.75), (.42, 1.45), (.5, .95), (1.12, .55), (.78, -.1), (1.0, -.75), (.35, -1.0), (.2, -1.7), (-.4, -1.2), (-1.02, -1.1), (-.85, -.3), (-1.3, .15), (-.72, .7), (-.8, 1.25)]; a0, z0 = 16, 2.75; P, N, X, Y = EGG.frame(a0, z0); n = len(rim)
    for i in range(n): p, q = rim[i], rim[(i + 1) % n]; m.decal('_cut', P, N, [(0, 0), p, q], 'shell', both=False)
    m.t = [t for t in m.t if t[0] != '_cut']
    def hit(x, y, off):   # та же проекция, что и у выреза: вдоль N
        o = P + X * x + Y * y + N * 2; lo, hi = 0.0, 6.0; ins = lambda q: (lambda d: (d[0] ** 2 + d[1] ** 2) / EGG.r ** 2 + (d[2] / (EGG.up if d[2] > 0 else EGG.lo)) ** 2)(q - EGG.C); T = np.linspace(0, 4, 81); s = next((t for t in T if ins(o - N * t) <= 1), T[int(np.argmin([ins(o - N * t) for t in T]))]); return EGG.on(o - N * s, off)
    R = [[hit(x * k, y * k, off) for x, y in rim] for k, off in ((1.2, -.2), (1.13, .24), (.92, .18))] + [[hit(x * k, y * k, 0) + N * off for x, y in rim] for k, off in ((.82, -.3), (.68, -.8))] + [[P - N * 1.25]]
    for i, c in enumerate(('Lilac', 'Lilac', 'GlowPink', 'Rose', 'GlowPink')):
        for j in range(n): q = [R[i][j], R[i][(j + 1) % n]] + ([R[i + 1][(j + 1) % n], R[i + 1][j]] if len(R[i + 1]) > 1 else [R[i + 1][0]]); g = sum(q) / len(q); face(m, c, q, (g - P) + N * .3 if i == 0 else (N if i == 1 else P + N * 1.5 - g), 'rim')
    for x, y, dx, dy, l, w, c in ((.1, 1.0, -.1, -.35, 1.6, .34, 'Pink'), (.62, .35, -.6, -.1, 1.55, .34, 'GlowIce'), (-.65, .35, .5, -.2, 1.7, .38, 'Pink'), (.0, .0, .05, .1, 2.3, .5, 'GlowIce'), (.5, -.5, -.4, .3, 1.6, .34, 'Pink'), (-.5, -.6, .4, .3, 1.55, .34, 'GlowIce'), (.05, -1.0, 0, .4, 1.4, .28, 'Pink')): gem(m, P + X * x + Y * y - N * 1.1, N + X * dx * .6 + Y * dy * .6, l, w, c, {'Pink': 'Snow'}.get(c), neck=.5)
    for a, z, l, w, c, ti in ((205, 4.6, 1.8, .52, 'Vio', .9), (112, 4.2, 2.1, .58, 'Pink', .8), (150, 5.0, 1.7, .5, 'Lilac', 1.2), (258, 4.2, 1.6, .46, 'Pink', .8), (88, 4.75, 1.1, .34, 'GlowIce', .5), (225, 2.4, 1.3, .5, 'Vio', 0), (190, 1.9, 1.8, .54, 'Pink', .2), (165, 2.9, 1.2, .42, 'Lilac', .3), (208, 2.0, 1.1, .34, 'GlowIce', .5), (100, 1.3, .9, .4, 'Vio', .1)):
        p, n_, *_ = EGG.frame(a, z); gem(m, p - n_ * .3, n_ + A(0, 0, ti), l, w, c, {'Pink': 'Lilac', 'Lilac': 'Snow', 'Vio': 'Lilac'}.get(c))
    for path in ([(-12, 3.7), (-34, 3.95), (-46, 3.6), (-62, 3.8), (-78, 3.4)], [(38, 2.1), (54, 1.75), (66, 2.05), (84, 1.7), (100, 1.85)], [(18, 1.1), (32, .8), (24, .45)], [(-20, 2.6), (-40, 2.3), (-52, 2.5)], [(46, 3.3), (60, 3.55), (72, 3.35)]): strip(m, 'GlowIce', path, .09, .05, False)

@K.prop
def egg_desert(m):
    """Сокровище фараона: золотая скорлупа в чаше лотоса, полосатый платок, спереди скарабей раскинул длинные крылья и держит солнце, наверху диск в рогах."""
    shell(m, lambda i, j: 'Gold' if i < 4 else ('Lapis', 'Gold')[j % 2], (0, .7, 1.6, 2.6, 3.7, 4.5), 16)
    for i, (n, z, w, l, lift, c, t) in enumerate(((9, .05, .74, 1.6, .4, 'Teal', 'Gold'), (9, .0, .66, 1.1, .5, 'Lapis', 'Teal'))): [scale(m, 360 * (j + .5 * (i % 2)) / n, z, w, l, lift, c, t, 'Teal2', ridge=.14) for j in range(n)]
    strip(m, ['Lapis', 'Red', 'Lapis', 'Teal'], [(a, 4.05) for a in np.arange(0, 360, 22.5)], .24, .16); strip(m, 'Gold2', [(a, 4.36) for a in range(0, 360, 30)], .13, .26); a0 = 14
    for s in (1, -1):   # крыло: пять длинных перьев веером в сторону, у плеча короткие золотые
        for i, (r, l) in enumerate(((52, 2.5), (70, 2.95), (88, 3.0), (106, 2.6), (124, 2.0))): scale(m, a0, 2.6, .34, l, .14, ('Lapis', 'Teal')[i % 2], 'Red', 'Gold2', ridge=.14, rot=-s * r, go=.3)
        for i, (r, l) in enumerate(((58, 1.35), (81, 1.55), (104, 1.35))): scale(m, a0, 2.6, .36, l, .26, 'Gold', 'Gold2', 'Gold2', ridge=.14, rot=-s * r, go=.3)
        for y in (-.35, -.75): mark(m, 'Teal2', [[(s * .3, y), (s * .8, y - .25), (s * .76, y - .42), (s * .3, y - .2)]], a0, 2.3, .22)
        mark(m, 'Teal', [[(s * .03, .3), (s * .46, .2), (s * .5, -.45), (s * .03, -1.0)]], a0, 2.3, .5, inset=.8, side='Teal2')
    mark(m, 'Lapis', [[(-.95, .1), (-.2, .42), (.5, .36), (.95, .06), (.3, -.26), (-.4, -.24)], [(-.12, -.2), (.12, -.2), (.05, -.85), (-.16, -.8)], [(.3, -.2), (.5, -.2), (1.0, -.6), (.85, -.72)]], 194, 2.7, .13); mark(m, 'Snow', [[(-.6, .08), (-.1, .28), (.5, .2), (.68, .04), (.2, -.14), (-.3, -.12)]], 194, 2.7, .19); mark(m, 'Teal2', [ngon(7, .2, 0, .06)], 194, 2.7, .26)
    mark(m, 'Teal2', [ngon(8, .4, 0, .48, .75)], a0, 2.3, .55, dome=.12, inset=.7); mark(m, 'Red', [ngon(9, .38, 0, 1.16)], a0, 2.3, .4, dome=.14, inset=.75, side='Gold')
    m.lathe([(.62, 5.1), (.7, 5.32), (.42, 5.45)], ['Gold2'], sides=8)
    m.cyl((0, -.2, 5.88), (0, .2, 5.88), .5, .5, 'Red', 10, .09); m.lock([(.25, 0, 5.3), (1.2, 0, 5.4), (.95, 0, 6.5)], .24, .24, (0, 1, 0), ['Gold'], 'Body', 'horn', n=4, w0=1)

@K.prop
def egg_candy(m):
    """Подарок из кондитерской: розовая скорлупа в бумажном стаканчике, белая глазурь с посыпкой, лента и большой бант, наверху крем с вишней."""
    shell(m, 'Rose', (0, 1.0, 2.0, 3.0, 4.0), 14)
    n = 20; R = [[A(r * (1 + (.045 if j % 2 else -.045)) * math.sin(2 * math.pi * j / n), -r * (1 + (.045 if j % 2 else -.045)) * math.cos(2 * math.pi * j / n), z + (.12 if j % 2 else 0) * (z > .5)) for j in range(n)] for r, z in ((1.35, 0), (2.3, 1.45), (2.02, 1.4))]
    for i in range(2):
        for j in range(n): q = [R[i][j], R[i][(j + 1) % n], R[i + 1][(j + 1) % n], R[i + 1][j]]; face(m, ('Teal', 'Cream')[j // 2 % 2], q, (sum(q) / 4 * A(1, 1, 0)) if i == 0 else A(0, 0, 1), 'cup')
    face(m, 'Teal', R[0], A(0, 0, -1), 'cup')
    drape(m, 'Cream', [3.95, 3.5, 2.9, 3.6, 3.75, 2.9, 2.35, 3.2, 3.7, 3.4, 2.9, 3.6, 3.75, 3.1, 2.5, 3.3, 3.7, 3.4, 2.9, 3.6, 3.75, 2.9, 2.35, 3.4], .28, (4.2, 4.85), lip='Pink', top=(0, 0, 5.6))
    C = ('Red', 'Teal', 'Gold', 'Vio', 'Lime', 'Rose')
    for i in range(18): mark(m, C[i % 6], [[(-.27, -.1), (.27, -.1), (.27, .1), (-.27, .1)]], i * 137.5 + 14, 4.05 + .95 * (i % 5) / 4, .42, i * 67, inset=.8, sink=-.2)
    for a, z in ((62, 2.75), (-46, 2.75), (110, 2.7), (-100, 2.7), (155, 2.75), (-155, 2.75)): mark(m, 'Cream', [ngon(6, .25)], a, z, .09)
    m.lathe([(1.05, 5.05), (1.1, 5.35), (.6, 5.62), (.62, 5.75), (0, 6.0)], ['Pink'], sides=8, wob=.05)
    strip(m, 'Red', [(a, 2.05) for a in range(0, 360, 30)], .3, .16); n0 = len(m.t)
    for s in (1, -1):   # бант: пухлые петли, внутри петли тень, хвосты с вырезом, узел
        m.lock([(.1 * s, -2.35, 2.1), (1.25 * s, -3.0, 3.55), (2.1 * s, -2.6, 2.5)], .84, .42, (0, -1, .2), ['Red'], 'Body', 'bow', n=4, w0=.35, peak=.6, mirror=False)
        m.lock([(.15 * s, -2.3, 1.95), (.7 * s, -2.75, 1.4), (1.05 * s, -2.75, .45)], .46, .18, (0, -1, 0), ['Red'], 'Body', 'bow', n=3, w0=.6, peak=.7, mirror=False)
    m.stone((0, -2.65, 2.1), (.46, .42, .46), 'Rose', 3, 14, flat=-9); m.turn(n0, (0, 0, 9))
    m.stone((0, 0, 6.12), (.5, .5, .45), 'Red', 8, 16, flat=-9); m.lock([(0, 0, 6.4), (.1, 0, 6.7), (.45, 0, 6.8)], .1, .1, (0, 1, 0), ['Leaf2'], 'Body', 'stem', n=2, w0=1, mirror=False)

@K.prop
def egg_lava(m):
    """Яйцо, которое еле держит жар: чёрные плиты обсидиана плавают на свете, из макушки рвётся пламя, по бокам рога."""
    from scipy.spatial import SphericalVoronoi
    shell(m, 'GlowFire', (0, .9, 2.2, 3.6, 4.7), 10)
    n = 34; i = np.arange(n) + .5; rnd = np.random.default_rng(11); ph = np.arccos(1 - 2 * i / n); th = math.pi * (1 + 5 ** .5) * i; P = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) + rnd.normal(0, .09, (n, 3)); P /= np.linalg.norm(P, axis=1)[:, None]
    sv = SphericalVoronoi(P); sv.sort_vertices_of_regions()
    for k, r in enumerate(sv.regions):
        c = P[k]
        if c[2] > .8: continue
        V = [sv.vertices[x] for x in r]; V = [v for j, v in enumerate(V) if np.linalg.norm(v - V[j - 1]) > .12]; mid = sum(V) / len(V); f = lambda v, s, off: EGG.on(EGG.C + (mid + (v - mid) * s) * A(1, 1, 1.25), off); h = .26 + .16 * ((k * 7) % 3) / 2; N = f(mid, 1, 1) - f(mid, 1, 0); m_ = len(V); w = (.86, .8, .9)[k % 3]
        for j in range(m_): a, b = V[j], V[(j + 1) % m_]; q = [f(a, w, -.02), f(b, w, -.02), f(b, w - .2, h), f(a, w - .2, h)]; up = sum(q) / 4 - f(mid, 1, 0); face(m, 'Obs' if up[2] < .25 else 'Obs2', q, up, 'plate'); face(m, ('Obs', 'Obs2')[(k + (j > m_ // 2)) % 2], [q[3], q[2], f(mid, 1, h + .12)], N, 'plate')
    for a, r, l, w, dx, c in ((25, .75, 1.35, .46, .9, 'Red'), (85, .7, 1.6, .46, .7, 'Orange'), (145, .75, 1.35, .46, .9, 'Red'), (205, .7, 1.6, .46, .7, 'Orange'), (265, .75, 1.35, .46, .9, 'Red'), (325, .7, 1.6, .46, .7, 'Orange'), (60, .3, 1.8, .5, .3, 'GlowFire'), (180, .3, 2.05, .5, .1, 'GlowFire'), (300, .3, 1.7, .5, .3, 'GlowFire')):
        b = math.radians(a); d = A(math.sin(b), -math.cos(b), 0); p = d * r + A(0, 0, 4.7); m.lock([p, p + d * .55 + A(0, 0, l * .5), p + d * dx * .35 + A(.3, 0, l)], w, w * .7, tuple(d), [c], 'Body', 'flame', n=3, w0=.9, mirror=False)
    m.pipe([(1.5, -.1, 3.6), (3.2, -.1, 3.5), (3.3, -.3, 5.0), (2.5, -.5, 5.9)], lambda s: .54 * (1 - s) ** .75 + .03, ['Obs2', 'Orange'], 'Body', 'horn', n=8, sides=6, wave=.08, border=(.62,), mirror=True)

@K.prop
def egg_shroom(m):
    """Яйцо спит под грибной шляпкой: шляпка сдвинута на затылок, под ней светятся пластинки, на шее оборка, по скорлупе горят пятна, у ног малыши-грибы."""
    shell(m, lambda i, j: ('Teal2', 'Teal2', 'Teal', 'Teal', 'Teal')[i], (0, .7, 1.7, 2.8, 3.8), sides=14)
    n0 = len(m.t); cap = Oval(4.0, 3.05, .55, 2.1); n = 16; wave = lambda j: .13 * math.sin(j * 2.1) + .08 * math.sin(j * 5.3)
    rim = [cap.at(360 * j / n, 4.0) + A(0, 0, wave(j)) for j in range(n)]; low = [p * A(.95, .95, 1) - A(0, 0, .2) for p in rim]; I = [EGG.at(360 * j / n, 3.7, -.25) + A(0, 0, .35) for j in range(n)]; T = [[cap.at(360 * (j + .5 * (i % 2)) / n, z) for j in range(n)] for i, z in enumerate((4.75, 5.55), 1)]
    for j in range(n): k = (j + 1) % n; face(m, ('GlowIce', 'Vio2')[j % 2], [low[j], low[k], I[k], I[j]], A(0, 0, -1), 'gill'); face(m, 'Pink', [low[j], low[k], rim[k], rim[j]], rim[j] - cap.C, 'cap')
    face(m, 'Vio2', I, A(0, 0, -1), 'gill'); G = [rim] + T
    for i in range(2):
        for j in range(n):
            k = (j + 1) % n; a, b, c, d = G[i][j], G[i][k], G[i + 1][k], G[i + 1][j]
            for t in (((a, b, d), (b, c, d)) if i % 2 == 0 else ((a, b, c), (a, c, d))): face(m, ('Vio2', 'Vio')[i], list(t), sum(t) / 3 - cap.C, 'cap')
    for j in range(n): face(m, 'Vio', [T[1][j], T[1][(j + 1) % n], A(0, 0, 6.1)], A(0, 0, 1), 'cap')
    for a, z, r in ((-22, 4.9, .7), (32, 4.65, .56), (82, 5.05, .68), (128, 4.55, .55), (178, 5.05, .7), (226, 4.55, .54), (282, 5.0, .64), (20, 5.8, .46)): mark(m, 'GlowIce', [ngon(7, r)], a, z, .2, o=cap, inset=.74, dome=.07, side='Lilac')
    m.turn(n0, (-22, 7, 0), about=(0, 0, 3.7))
    N = 18; sk = [[EGG.at(360 * j / N, 3.05, -.03) for j in range(N)], [EGG.at(360 * j / N, 2.68 - .28 * (j % 2), .16 + .12 * (j % 2)) for j in range(N)], [EGG.at(360 * j / N, 2.75, .0) for j in range(N)]]
    for i in range(2):
        for j in range(N): k = (j + 1) % N; q = [sk[i][j], sk[i][k], sk[i + 1][k], sk[i + 1][j]]; face(m, ('Cream', 'Lilac')[i], q, sum(q) / 4 * A(1, 1, 0) * (1 if i == 0 else 0) + A(0, 0, .5 if i == 0 else -1), 'skirt')
    for a, z, r in ((14, 1.6, .5), (44, 1.1, .32), (-18, 1.0, .36), (72, 1.7, .36), (108, 1.3, .46), (150, 1.6, .32), (185, 1.4, .5), (-140, 1.6, .32), (-95, 1.3, .46), (-52, 1.6, .34)): mark(m, 'GlowIce', [ngon(6, r)], a, z, .13, dome=.08, inset=.8)
    for x, y, h, r, t in ((-1.75, -1.3, 1.45, .8, -12), (1.95, -.95, 1.05, .62, 14), (1.35, 1.65, .85, .5, 10), (-.9, 1.9, 1.3, .7, -8)): m.lathe([(.3, 0), (.22, h * .7)], ['Lilac'], (x, y, 0), (0, t, 0), 6); m.lathe([(.12, h * .62), (r, h * .68), (r * .8, h * 1.05), (0, h * 1.26)], ['GlowIce', 'Rose', 'Pink'], (x, y, 0), (0, t, 0), 8)

@K.prop
def egg_space(m):
    """Маленькая вселенная: ночная скорлупа, спереди крутится галактика, вокруг золотые звёзды, наклонное кольцо с лунами, наверху звезда."""
    shell(m, lambda i, j: ('Night', 'Night', 'Night2', 'Night2', 'Vio2', 'Vio2')[i], (0, .7, 1.6, 2.7, 3.8, 4.8), 14)
    u = lambda t, r: (r * math.cos(t), r * math.sin(t))
    for s in range(3):
        for i in range(5): t = s * 2.094 + i * .5; r = .34 + i * .29; w = .27 - i * .035; mark(m, ('GlowIce', 'GlowPink', 'GlowPink', 'Rose', 'Vio')[i], [[u(t, r - w), u(t + .52, r + .29 - w), u(t + .52, r + .29 + w * .8), u(t, r + w)]], 12, 3.1, .2 - .02 * i, inset=.95)
    mark(m, 'GlowIce', [ngon(8, .4)], 12, 3.1, .34, dome=.14)
    for a, z, r in ((66, 4.0, .48), (-48, 4.35, .42), (72, 1.35, .46), (-56, 1.2, .42), (108, 3.2, .56), (142, 1.5, .44), (-104, 3.2, .56), (-150, 1.7, .44), (16, 1.0, .36), (150, 4.4, .4)): mark(m, 'Gold', star(4, r, r * .3), a, z, .17, rot=8)
    for a, z in ((44, 1.45), (-30, 1.7), (84, 2.6), (-76, 2.4), (36, 4.65), (-16, 4.75), (125, 2.4), (-128, 2.5)): mark(m, 'GlowIce', [[(0, .18), (.15, 0), (0, -.18), (-.15, 0)]], a, z, .12)
    mark(m, 'Teal', [ngon(9, .7)], 190, 3.2, .3, dome=.2, inset=.75); mark(m, 'Gold', [[(-1.15, -.28), (-1.05, -.42), (1.15, .28), (1.05, .42)]], 190, 3.2, .42)
    n0 = len(m.t); N = 22   # кольцо в две дорожки, внутренний край светится
    prof = [(2.5, 0), (2.86, .14), (3.4, .1), (3.4, -.1), (2.62, -.12)]; L = [[A(r * math.cos(2 * math.pi * j / N), r * math.sin(2 * math.pi * j / N), z) for j in range(N)] for r, z in prof]
    for i in range(5):
        for j in range(N): k = (j + 1) % N; q = [L[i][j], L[i][k], L[(i + 1) % 5][k], L[(i + 1) % 5][j]]; g = sum(q) / 4; face(m, ('GlowPink', 'Gold', 'Gold2', 'Gold2', 'GlowPink')[i], q, g - unit(g * A(1, 1, 0)) * 2.95, 'ring')
    for x, y, r, c in ((2.0, -2.35, .6, 'Rose'), (-2.9, 1.0, .46, 'Lilac'), (-1.5, -2.6, .36, 'Teal')): m.stone((x, y, .05), (r, r, r), c, 3, 16, flat=-9)
    m.turn(n0, (14, -20, 0), (0, 0, 2.35))
    for q in star(5, .8, .36): m.badge('Gold', [q], (0, 0, 5.72), (.3, -1, 0), thick=.36, bone='Body')

@K.prop
def egg_yeti(m):
    """Из белого меха смотрят два ледяных глаза: лохматая скорлупа, закрученные рога, ледяная корона, пара клыков. Самое редкое, самое живое."""
    shell(m, 'Ice', (0, 1.2, 3.0, 4.7), 10)
    rows = [(1.1, 10, .76, 1.3, .5, 'Ice2', 'Ice'), (1.75, 10, .8, 1.4, .55, 'Ice', 'Pale'), (2.45, 10, .8, 1.5, .55, 'Pale', 'Snow'), (3.2, 10, .78, 1.5, .55, 'Pale', 'Snow'), (3.95, 9, .76, 1.4, .55, 'Pale', 'Snow'), (4.6, 7, .76, 1.4, .55, 'Snow', 'Snow')]
    for i, (z, n, w, l, lift, c, t) in enumerate(rows):
        for j in range(n):
            a = 360 * (j + .5 * (i % 2)) / n; f = abs((a + 180) % 360 - 180)
            if f < 40 and 3 < z < 4.2: continue
            scale(m, a, z, w, l * (1.12 if j % 2 else .95) * (.8 if f < 30 and z > 4.2 else 1), lift, c, t, 'Ice2', down=True)
    mark(m, 'Navy', [[(-1.5, .1), (-1.1, .62), (1.1, .62), (1.5, .1), (.9, -.75), (-.9, -.75)]], 0, 3.05, .3, inset=.95, dome=.02)
    for s in (1, -1):
        mark(m, 'GlowIce', [[(s * .2, -.2), (s * .6, -.38), (s * 1.12, .0), (s * 1.08, .32), (s * .3, .14)]], 0, 3.05, .44); mark(m, 'Navy', [[(s * .66, -.3), (s * .78, -.04), (s * .68, .22), (s * .56, -.04)]], 0, 3.05, .5)
        p = EGG.at(s * 16, 2.42, .52); m.lock([p + A(0, 0, .16), p + A(0, -.1, -.2), p + A(0, 0, -.62)], .18, .18, (0, -1, 0), ['Cream'], 'Body', 'fang', n=2, w0=1, mirror=False)
    scale(m, 0, 4.5, .62, 1.5, .85, 'Snow', 'Snow', 'Ice2', down=True)
    m.pipe([(1.3, .1, 4.1), (2.6, .6, 5.6), (3.9, .5, 3.4), (2.7, -.6, 2.4), (2.35, -1.0, 3.7), (3.1, -1.1, 3.8)], lambda s: .56 * (1 - s) ** .7 + .06, ['Navy', 'Night2', 'Pale'], 'Body', 'horn', n=10, sides=6, wave=.1, border=(.42, .8), mirror=True)
    strip(m, 'Ice2', [(a, 4.72) for a in range(0, 360, 36)], .26, .52); mark(m, 'GlowPink', [ngon(6, .32)], 0, 4.72, .7, dome=.12); m.lathe([(1.3, 5.0), (.9, 5.35), (0, 5.5)], ['Snow'], sides=8, wob=.1)
    for i in range(8): a = i * 45; p, n, *_ = EGG.frame(a, 4.78); gem(m, p + n * .25 - A(0, 0, .1), A(0, 0, 1) + n * A(1, 1, 0) * .4, (1.6, 1.05)[i % 2], (.36, .28)[i % 2], ('GlowIce', 'Ice')[i % 2], ('GlowIce', 'Snow')[i % 2], 4)

@K.prop
def egg_radiant(m):
    """Яйцо из почты севера: жемчужная скорлупа, вокруг завязана лента сияния, на лбу сургучная печать с лапой, на макушке стоит занавес сияния. Их всего сто."""
    shell(m, lambda i, j: ('Vio2', 'Vio', 'Lilac', 'Pale', 'Snow', 'Snow', 'Snow')[i], (0, .6, 1.25, 2.0, 2.9, 3.9, 4.8), 16)
    wav = lambda z, a, n, f, ph=0: [(360 * i / n, z + a * math.sin(math.radians(f * 360 * i / n + ph))) for i in range(n)]
    strip(m, ['GlowIce'], wav(1.62, .3, 24, 3), .2, .16); strip(m, ['Vio'], wav(1.2, .3, 24, 3), .2, .1); strip(m, ['GlowPink'], wav(2.06, .3, 24, 3), .15, .13)
    for a, z, r, c in ((52, 3.35, .5, 'Gold'), (-50, 3.5, .5, 'Gold'), (92, 3.0, .36, 'GlowPink'), (-95, 3.05, .36, 'GlowPink'), (132, 3.6, .46, 'Gold'), (-140, 3.4, .46, 'Gold'), (178, 3.1, .5, 'GlowIce'), (30, .75, .3, 'GlowIce'), (-34, .8, .3, 'GlowIce'), (80, .75, .3, 'GlowPink'), (-86, .75, .3, 'GlowPink')): mark(m, c, star(4, r, r * .32), a, z, .16, rot=6)
    mark(m, 'Rose', [ngon(11, .98, 0, 0, 1, .2)], 0, 3.2, .26, inset=.84); mark(m, 'Red', [ngon(11, .78)], 0, 3.2, .3); mark(m, 'Snow', PAW, 0, 3.2, .42, k=.72, inset=.8)      # сургуч с лапой
    strip(m, 'Gold', [(a, 4.42) for a in range(0, 360, 30)], .2, .2)
    m.lathe([(1.45, 4.5), (1.0, 5.0), (0, 5.3)], ['Lilac', 'Snow'], sides=10)
    for i in range(9):      # занавес сияния: языки кольцом, высокий сменяется низким, все закручены в одну сторону
        b = math.radians(40 * i); d = A(math.sin(b), -math.cos(b), 0); t = A(math.cos(b), math.sin(b), 0); h = (1.9, 1.15, 1.5)[i % 3]; o = d * 1.12 + A(0, 0, 4.55)
        m.lock([o, o + d * .22 + t * .12 + A(0, 0, h * .5), o + d * .02 + t * .5 + A(0, 0, h)], .46, .13, tuple(d), [('GlowIce', 'GlowPink', 'GlowIce')[i % 3], ('GlowPink', 'Vio', 'Lilac')[i % 3]], 'Body', 'veil', n=4, sides=6, w0=.7, peak=.35, border=.55, zig=.06, mirror=False)
    gem(m, (0, 0, 4.9), (0, 0, 1), 1.7, .42, 'Gold', 'Snow', 4)

def plate(m, color, polys, o, n, h=.12, up=(0, 0, 1), k=1.0, inset=.88, dome=0.0, side=None, bone='Body', sink=.05):
    """То же, что mark, но на плоскости: точка o, нормаль n."""
    N = unit(A(*n)); X = unit(np.cross(A(*up), N)); Y = np.cross(N, X); O = A(*o)
    for q in polys:
        q = [A(*p) * k for p in q]; c = sum(q) / len(q); f = lambda p, off: O + X * p[0] + Y * p[1] + N * off; n_ = len(q); lo, hi = [f(p, -sink) for p in q], [f(c + (p - c) * inset, h) for p in q]
        for i in range(n_): j = (i + 1) % n_; face(m, side or color, [lo[i], lo[j], hi[j], hi[i]], lo[i] + lo[j] - 2 * f(c, 0) + N * .2 * k, 'mark', bone)
        if dome: [face(m, color, [hi[i], hi[(i + 1) % n_], f(c, h + dome)], N, 'mark', bone) for i in range(n_)]
        else: face(m, color, hi, N, 'mark', bone)

@K.prop
def nest(m):
    """Гнездо у дороги: толстые ветки внахлёст, сучья торчат, внутри солома и пух, по краю перья и снег. Ложе на высоте 1,2, туда код ставит яйцо."""
    rnd = np.random.default_rng(8); m.lathe([(3.1, .1), (3.5, .9), (2.6, 1.35), (1.7, 1.18), (0, 1.12)], ['Bark', 'Straw', 'Straw', 'Cream'], sides=11, wob=.05, seed=2)
    for i in range(12):
        L = i // 4; a0 = i * 90 + L * 31 + rnd.uniform(-8, 8); span = rnd.uniform(96, 112); r0 = (3.35, 3.55, 3.2)[L]; z0 = (.62, 1.2, 1.85)[L]; out = rnd.uniform(.25, .55); c = ('Bark', 'Wood', 'Bark', 'Straw')[(i + L) % 4]
        def path(s, a0=a0, span=span, r0=r0, z0=z0, out=out): a = math.radians(a0 + span * s); r = r0 + out * (2 * s - 1) ** 2 * (1 if s > .5 else .35); return A(r * math.sin(a), -r * math.cos(a), z0 + .3 * (s - .4))
        m.pipe(path, lambda s: (.5, .46, .42)[L] * (1 - .35 * s), [c], 'Body', 'twig', n=3, sides=5, tip=False)
    for a, l, w, c, t in ((38, 2.3, .5, 'Snow', 'Ice2'), (54, 1.8, .42, 'Pale', 'Ice'), (-105, 2.2, .5, 'Snow', 'Navy')):
        b = math.radians(a); d = A(math.sin(b), -math.cos(b), 0); p = d * 3.3 + A(0, 0, 1.7); m.lock([p, p + d * .5 + A(0, 0, l * .7), p + d * 1.2 + A(0, 0, l)], w, .1, tuple(d), [c, t], 'Body', 'feather', n=3, w0=.35, peak=.5, border=.62, zig=.1, mirror=False)
    for a in range(0, 360, 60): b = math.radians(a + 11); d = A(math.sin(b), -math.cos(b), 0); m.lock([d * 2.3 + A(0, 0, 1.2), d * 2.9 + A(0, 0, 1.75), d * 3.5 + A(0, 0, 1.8 + .2 * (a % 3))], .3, .12, (0, 0, 1), ['Straw' if a % 120 else 'Cream'], 'Body', 'straw', n=2, mirror=False)
    for a, r in ((-35, 1.0), (118, .85), (215, 1.05)): b = math.radians(a); m.stone((3.3 * math.sin(b), -3.3 * math.cos(b), 2.12), (r, r * .66, .4), 'Snow', a + 90, 12, rot=(0, 0, a), flat=-.35)

@K.prop
def coin(m):
    """Монета с отпечатком лапы: толстая, с насечкой по ребру и двойным бортиком, одинаковая с обеих сторон."""
    n = 16; prof = [(1.22, -.13), (1.36, -.3), (1.6, -.3), (1.7, -.17), (1.7, .17), (1.6, .3), (1.36, .3), (1.22, .13)]; L = [[A(r * math.cos(2 * math.pi * (j + .5) / n), y, 1.7 + r * math.sin(2 * math.pi * (j + .5) / n)) for j in range(n)] for r, y in prof]; c = A(0, 0, 1.7)
    for i, col in enumerate(('Gold2', 'Gold', 'Gold', None, 'Gold', 'Gold', 'Gold2')):
        for j in range(n): k = (j + 1) % n; q = [L[i][j], L[i][k], L[i + 1][k], L[i + 1][j]]; g = sum(q) / 4 - c; out = {0: A(0, -.2, 0) - g * A(1, 0, 1), 6: A(0, .2, 0) - g * A(1, 0, 1)}.get(i, g * A(1, 6, 1) if i in (1, 5) else g); face(m, col or ('Gold2', 'Gold')[j % 2], q, out, 'coin')
    for y, i in ((-1, 0), (1, 7)): face(m, 'Straw' if 0 else 'Gold2', L[i], A(0, y, 0), 'coin'); plate(m, 'Gold', [ngon(7, .5, 0, -.34, .86), ngon(5, .25, -.66, .16, 1.25), ngon(5, .26, -.24, .6, 1.25), ngon(5, .26, .24, .6, 1.25), ngon(5, .25, .66, .16, 1.25)], (0, y * .13, 1.7), (0, y, 0), .17, dome=.05, inset=.8, side='Orange' if 0 else 'Gold')

@K.prop
def chest(m):
    """Сундук каюра: пузатый, окованный золотом, крышка приоткрыта и из щели бьёт свет, через край лезут монеты, замок с лапой, на крышке снег."""
    for i, (z, w, d, c) in enumerate(((.95, 5.7, 3.9, 'Bark'), (1.8, 5.95, 4.05, 'Wood'), (2.65, 6.2, 4.2, 'Bark'))): m.box((0, 0, z), (w, d, .86), c, bevel=0)
    for x in (2.75, -2.75):
        for y in (1.75, -1.75): m.box((x * 1.02, y * 1.04, .3), (1.05, 1.05, .6), 'Gold2', bevel=0, taper=(.8, .8)); m.box((x * 1.04, y * 1.07, 1.8), (.78, .78, 2.75), 'Gold', bevel=.14, taper=(1.12, 1.1))
    m.box((0, 0, 3.12), (6.6, 4.65, .42), 'Gold', bevel=.12); m.box((0, -.05, 3.28), (5.9, 3.95, .3), 'GlowFire', bevel=0)
    for x in (1.35, -1.35): m.box((x, -2.12, 1.8), (.6, .3, 2.5), 'Gold2', bevel=0, rot=(-3, 0, 0)); m.box((x, 2.12, 1.8), (.6, .3, 2.5), 'Gold2', bevel=0, rot=(3, 0, 0))
    for x, y, z, r, t in ((-2.0, -1.5, 3.55, .66, (68, 10, 0)), (-.9, -1.75, 3.62, .66, (50, -14, 0)), (.55, -1.6, 3.6, .7, (62, 8, 0)), (1.8, -1.6, 3.55, .64, (58, -20, 0))): n0 = len(m.t); m.cyl((0, 0, -.12), (0, 0, .12), r, r, 'GlowFire' if abs(x) < 1 else 'Gold', 8); m.cyl((0, 0, .08), (0, 0, .18), r * .6, r * .55, 'Gold', 6); m.turn(n0, t, (x, y, z))
    m.stone((-.15, -1.8, 3.75), (.42, .36, .46), 'Red', 5, 10, flat=-9); m.stone((2.5, -1.6, 3.6), (.36, .34, .42), 'Teal', 6, 10, flat=-9)
    n0 = len(m.t); arc = [(math.cos(math.radians(t)) * 2.3, math.sin(math.radians(t)) * 1.75) for t in (0, 32, 64, 90, 116, 148, 180)]   # крышка
    def half(x0, x1, k, col):
        V = [A(x, y * k, max(0, h) * k) for x in (x0, x1) for y, h in arc]; n = len(arc)
        for i in range(n - 1): face(m, col(i), [V[i], V[i + 1], V[n + i + 1], V[n + i]], (V[i] + V[i + 1]) * A(0, 1, 1), 'lid')
        for s, o in ((V[:n], x0), (V[n:], x1)): face(m, col(-1), s, A(1 if o > (x0 + x1) / 2 else -1, 0, 0), 'lid')
        face(m, col(-2), [V[0], V[n - 1], V[2 * n - 1], V[n]], A(0, 0, -1), 'lid')
    half(-3.0, 3.0, 1.0, lambda i: 'Gold2' if i == -2 else ('Wood', 'Bark')[i % 2])
    for x in (-2.95, -1.35, 1.35, 2.95): half(x - .34, x + .34, 1.09, lambda i: 'Gold')
    m.box((0, -2.3, .12), (6.5, .4, .5), 'Gold', bevel=.1); m.box((0, 2.3, .12), (6.5, .4, .5), 'Gold', bevel=0)
    m.cyl((0, -2.35, -.15), (0, -2.75, -.15), .98, .9, 'Gold', 10, .1); plate(m, 'Red', [ngon(10, .72)], (0, -2.75, -.15), (0, -1, 0), .06); plate(m, 'Snow', PAW, (0, -2.8, -.15), (0, -1, 0), .16, k=.6, inset=.8)
    for x, y, z, a, b in ((-1.9, .5, 1.72, 1.4, 1.05), (.4, .2, 1.82, 1.55, 1.15), (2.3, .9, 1.55, 1.0, .85)): m.stone((x, y, z), (a, b, .5), 'Snow', int(a * 10), 14, flat=-.3)
    m.turn(n0, (-19, 0, 0), (0, 0, 3.42), about=(0, 2.3, 0))

def bottle(m, prof, cols, neck, z, r=.52):
    """Горло, поясок из верёвки, пробка: одинаковы у всех трёх пузырьков."""
    m.lathe(prof, cols, sides=10); m.lathe([(r, z), (r * .92, z + neck), (r * 1.4, z + neck + .02), (r * 1.4, z + neck + .28), (r * .9, z + neck + .3)], ['Pale', 'Snow', 'Snow'], sides=9); m.lathe([(r * 1.35, z - .02), (r * 1.55, z + .14), (r * 1.3, z + .3)], ['Straw'], sides=9); m.lathe([(r * .8, z + neck + .2), (r * .95, z + neck + .75), (r * .6, z + neck + .88)], ['Wood', 'Straw'], sides=8)

@K.prop
def potion_speed(m):
    """Пузырёк скорости: стройная капля с синим вихрем, на груди молния, по бокам белые крылышки."""
    bottle(m, [(.75, 0), (1.3, .3), (1.5, 1.0), (1.32, 1.9), (.85, 2.75), (.52, 3.3)], ['Lapis', 'Ice2', 'Ice2', 'Ice', 'Pale'], .55, 3.25, .46)
    m.lathe([(1.0, -.0), (1.12, .22), (.9, .34)], ['Gold'], sides=10)
    for y in (-1, 1): plate(m, 'GlowFire', [[(p[0] * y * -1, p[1]) for p in q] for q in BOLT], (0, y * 1.42, 1.35), (0, y, .12), .26, k=.98, inset=.9)
    for i, (z, l, u) in enumerate(((2.35, 1.75, 1.15), (1.85, 1.5, .7), (1.4, 1.15, .3))): m.lock([(1.05 - .05 * i, 0, z - .35), (1.9, 0, z - .1 + u * .3), (1.15 + l * .75, .15, z + u)], .42, .17, (0, 1, 0), [('Snow', 'Snow', 'Pale')[i]], 'Body', 'wing', n=4, w0=.6, peak=.45)

@K.prop
def potion_coins(m):
    """Пузырёк богатства: круглый, как кошель, янтарь внутри, на пузе золотая монета с лапой, стоит в золотой чашечке."""
    bottle(m, [(.9, .1), (1.6, .45), (1.95, 1.25), (1.75, 2.15), (1.05, 2.8), (.55, 3.2)], ['Orange', 'Orange', 'Gold2', 'Straw', 'Cream'], .5, 3.15, .5)
    m.lathe([(1.35, 0), (1.45, .22), (1.75, .5), (1.9, .85), (1.78, .85)], ['Gold2', 'Gold', 'Gold', 'Gold2'], sides=10)
    for y in (-1, 1): m.cyl((0, y * 1.6, 1.62), (0, y * 2.0, 1.66), 1.0, .98, 'Gold', 12, .1); plate(m, 'Gold2', [ngon(12, .78)], (0, y * 2.0, 1.66), (0, y, .1), .03, inset=.97); plate(m, 'Cream', PAW, (0, y * 2.03, 1.66), (0, y, .1), .14, k=.66, inset=.8)

@K.prop
def potion_luck(m):
    """Пузырёк удачи: сам сделан четырёхлистником, четыре пухлых листа вокруг горящей середины."""
    H = [[(0, -.66), (.5, -.12), (.56, .24), (.3, .5), (0, .26)], [(0, .26), (-.3, .5), (-.56, .24), (-.5, -.12), (0, -.66)]]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2; x, z = 1.02 * math.cos(a), 1.95 + 1.02 * math.sin(a); c = ('Leaf', 'Leaf', 'Leaf2', 'Leaf2')[i]
        m.lathe([(.72, -.82), (1.05, -.55), (1.05, .55), (.72, .82)], [c, c, c], (x, 0, z), (90, 0, 0), 9, spin=.25)
        for y in (-1, 1): plate(m, 'Lime', H, (x, y * .82, z), (0, y, 0), .13, up=(math.cos(a), 0, math.sin(a)), inset=.88, k=1.05)
    for y in (-1, 1): plate(m, 'GlowFire', [ngon(8, .42)], (0, y * .8, 1.95), (0, y, 0), .3, dome=.12)
    m.lathe([(1.25, 0), (1.25, .3), (.7, .55), (.5, 1.0)], ['Gold', 'Gold2'], sides=10)
    m.lathe([(.5, 2.9), (.46, 3.45)], ['Pale'], sides=9); m.lathe([(.68, 3.25), (.76, 3.4), (.66, 3.56)], ['Straw'], sides=9); m.lathe([(.44, 3.5), (.44, 4.0), (.66, 4.02), (.66, 4.3), (.42, 4.32)], ['Pale', 'Snow', 'Snow'], sides=9); m.lathe([(.38, 4.2), (.46, 4.8), (.3, 4.92)], ['Wood', 'Straw'], sides=8)

@K.prop
def treat(m):
    """Лакомство: пухлая косточка-печенье стоит наискосок, с обеих сторон розовая глазурь с посыпкой."""
    n0 = len(m.t); m.box((0, 0, 0), (3.0, .95, 1.2), 'Wood', bevel=.16)
    for x in (1.47, -1.47):
        for z in (.52, -.52): m.lathe([(.55, -.52), (.74, -.36), (.74, .36), (.55, .52)], ['Straw', 'Wood', 'Straw'], (x, 0, z), (90, 0, 0), 9)
    for y in (-1, 1):
        plate(m, 'Rose', [[(-1.7, -.24), (-.95, -.5), (.95, -.5), (1.7, -.24), (1.7, .24), (.95, .5), (-.95, .5), (-1.7, .24)]], (0, y * .5, 0), (0, y, 0), .14, inset=1); plate(m, 'Rose', [ngon(8, .6, x, z) for x in (1.47, -1.47) for z in (.52, -.52)], (0, y * .5, 0), (0, y, 0), .17, inset=.9)
        for i, (x, z) in enumerate(((-1.6, .6), (-1.35, -.5), (-.7, .15), (-.1, -.2), (.45, .22), (1.0, -.1), (1.55, .65), (1.6, -.45))): r = i * 1.1; u, v = A(math.cos(r), math.sin(r)) * .21, A(-math.sin(r), math.cos(r)) * .09; plate(m, ('Cream', 'GlowFire', 'Teal', 'Lime')[i % 4], [[A(x, z) - u - v, A(x, z) + u - v, A(x, z) + u + v, A(x, z) - u + v]], (0, y * .64, 0), (0, y, 0), .14, inset=.85)
    m.turn(n0, (0, -38, 0)); P = np.concatenate([t[1] for t in m.t[n0:]]); m.turn(n0, at=(0, 0, -P[:, 2].min()))

@K.prop
def tuft(m):
    """Клочок шерсти йети: белый вихор закручен ветром, голубые корни перетянуты красным шнуром, на узле ледяная бусина."""
    for a, r, h, lean, w, c in ((-15, .42, 2.3, .8, .46, 'Snow'), (50, .42, 1.9, 1.0, .42, 'Pale'), (110, .4, 2.2, .75, .44, 'Snow'), (170, .4, 2.5, .6, .46, 'Pale'), (232, .42, 2.1, .7, .44, 'Snow'), (298, .42, 2.6, .6, .46, 'Snow'), (0, 0, 3.0, .15, .55, 'Snow')):
        b = math.radians(a); d = (math.sin(b), -math.cos(b)); n0 = len(m.t); m.flame((d[0] * r, d[1] * r, 1.12), h * .9, w * 1.38, ((.8, c), (9, 'GlowIce' if h > 2.55 else 'Snow')), (d[0] * lean * .7 + .6 * h / 3, d[1] * lean * .7), .9, 6, 5, wave=.75, seed=2.4)
    for i in range(8): b = 2 * math.pi * i / 8 + .3; d = A(math.sin(b), -math.cos(b), 0); p = d * .3 + A(0, 0, 1.1); m.lock([p, p + d * .9 + A(0, 0, -.35), p + d * (1.15 + .2 * (i % 2)) + A(0, 0, -1.08)], .44, .22, tuple(d + A(0, 0, .6)), [('Ice', 'Pale')[i % 2]], 'Body', 'fur', n=3, w0=.7, mirror=False)
    m.lathe([(.72, .85), (.92, 1.02), (.92, 1.2), (.72, 1.38)], ['Red'], sides=9, group='round'); m.ball((.05, -.98, 1.1), (.4, .36, .42), 'GlowIce')
    m.lock([(.15, -.95, 1.0), (.6, -1.45, .7), (.75, -1.5, .1)], .2, .1, (0, -1, 0), ['Red'], 'Body', 'cord', n=2, w0=.8, mirror=False); m.lock([(-.1, -.95, 1.0), (-.45, -1.4, .7), (-.5, -1.5, .15)], .2, .1, (0, -1, 0), ['Red'], 'Body', 'cord', n=2, w0=.8, mirror=False)

@K.prop
def magnet(m):
    """Подарок на дороге: пухлый красный магнит полюсами вверх, полюса светятся, на дуге золотая бляха с лапой."""
    path = [(-1.5, 4.7), (-1.5, 4.3), (-1.5, 3.9), (-1.5, 3.85), (-1.5, 2.6)] + [(-1.5 * math.cos(a), 2.1 - 1.55 * math.sin(a)) for a in np.linspace(0, math.pi, 9)] + [(1.5, 2.6), (1.5, 3.85), (1.5, 3.9), (1.5, 4.3), (1.5, 4.7)]; G = []
    for i, (x, z) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]; d = unit(A(b[0] - a[0], 0, b[1] - a[1])); n = A(-d[2], 0, d[0]); w = .68 if min(i, len(path) - 1 - i) < 3 else .76
        G.append([A(x, 0, z) + n * w * u + A(0, .74, 0) * v for u, v in ((1, .45), (.6, .9), (0, 1.1), (-.6, .9), (-1, .45), (-1, -.45), (-.6, -.9), (0, -1.1), (.6, -.9), (1, -.45))])
    m.loft([[A(-1.5, 0, 4.78)]] + G + [[A(1.5, 0, 4.78)]], ['GlowIce', 'GlowIce', 'Snow', 'Pale'] + ['Red'] * 12 + ['Pale', 'Snow', 'GlowIce', 'GlowIce'], [{'Body': 1.0}] * (len(G) + 2), 'hard')
    for y in (-1, 1): plate(m, 'Gold', [ngon(9, .82)], (0, y * .7, .62), (0, y, 0), .26, inset=.86); plate(m, 'Cream', [ngon(6, .3, 0, -.16)] + [ngon(5, .14, x, z) for x, z in ((-.36, .1), (-.13, .36), (.13, .36), (.36, .1))], (0, y * .94, .62), (0, y, 0), .1, inset=.85)

@K.prop
def shield(m):
    """Подарок на дороге: фанерный щит на колу, как дорожный знак. Синее поле, золотая кромка, белая лапа, сверху шапка снега."""
    S = [(0, -2.35), (1.35, -1.45), (1.95, -.1), (1.95, 1.6), (1.0, 1.5), (0, 2.0), (-1.0, 1.5), (-1.95, 1.6), (-1.95, -.1), (-1.35, -1.45)]; k = lambda q, f: [(x * f, z * f) for x, z in q]
    m.box((0, 0, 1.4), (.62, .5, 2.9), 'Wood', bevel=.1); m.stone((0, 0, .1), (1.25, 1.0, .55), 'Snow', 4, 14, flat=-.2)
    for y in (-1, 1):
        plate(m, 'Gold', [S], (0, y * .02, 3.5), (0, y, 0), .36, inset=.95, side='Gold2'); plate(m, 'Ice2', [k(S, .8)], (0, y * .34, 3.5), (0, y, 0), .14, inset=.95)
        plate(m, 'Snow', [ngon(7, .66, 0, -.42)] + [ngon(6, .27, x, z) for x, z in ((-.86, .16), (-.32, .72), (.32, .72), (.86, .16))], (0, y * .46, 3.5), (0, y, 0), .14, dome=.05, inset=.84)
    m.stone((1.05, 0, 5.12), (1.1, .52, .34), 'Snow', 7, 12, flat=-.3); m.stone((-1.0, 0, 5.12), (1.1, .52, .3), 'Snow', 8, 12, flat=-.3)

@K.prop
def gob(m):
    """Сгусток гейзера: гранёная капля, целиком светится. Струю из десятка таких лепит и красит src/client/Alive.luau."""
    m.stone((0, 0, 1.2), (1, 1, 1.2), 'GlowGold', 5, 26)

K.done()
