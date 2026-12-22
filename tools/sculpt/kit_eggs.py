"""Яйца и мелочи: девять яиц, гнездо, монета, сундук, три зелья, лакомство, клочок шерсти.
Главная мысль: в каждом яйце уже кто-то живёт, и его видно. Снежное светится знаком сквозь иней, шишка раскрылась и показывает янтарь, жеода треснула,
пустынное сторожит скарабей, сладкое завязано бантом как подарок, лавовое еле держит жар, грибное спит под шляпкой, космическое носит кольцо, из меха йети смотрят глаза.
Скорлупа у всех одна (Oval EGG: высота 5,5, ширина 4,4), украшения поднимают рост до 6. Перед в -Y, стоит на z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('eggs', {'Snow': '#F6FBFF', 'Pale': '#CBE4FF', 'Ice': '#7CCBFF', 'Ice2': '#3F8CEB', 'Navy': '#2B3C94', 'Leaf': '#63C23F', 'Leaf2': '#2C8446', 'Lime': '#BDEB55', 'Bark': '#7A4A2C', 'Wood': '#C07F3E', 'Cream': '#FFF1D2', 'Vio': '#8F63F2', 'Vio2': '#5232B0',
    'Pink': '#F58CFF', 'Rose': '#FF6DB4', 'Red': '#F03F58', 'Gold': '#FFC53A', 'Gold2': '#E28A1C', 'Teal': '#25BDB4', 'Teal2': '#176178', 'Lapis': '#2A57D0', 'Obs': '#3B2A44', 'Obs2': '#66496A', 'Orange': '#FF7A2A', 'Night': '#2A2478', 'Night2': '#4C3DBE', 'Straw': '#EBC36E', 'Lilac': '#C9B0FF',
    'GlowIce': '#8FF6FF', 'GlowFire': '#FFC83A', 'GlowMint': '#5CFFC0'})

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

def scale(m, a, z, w, l, lift, main, tip, under, o=EGG, curl=0.0, down=False, group='scale', ridge=.2):
    """Чешуя, лист, клок меха: гранёный клин от точки (a, z) вверх (down: вниз), кончик отходит на lift."""
    P, N, X, Y = o.frame(a, z, 180 if down else 0); f = lambda x, y, off: o.on(P + X * x + Y * y, off)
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
flake = lambda r: [[(x * math.cos(t) + y * math.sin(t), y * math.cos(t) - x * math.sin(t)) for x, y in q] for t in [i * math.pi / 3 for i in range(6)] for q in ([(-.13 * r, .1 * r), (0, 0), (.13 * r, .1 * r), (.11 * r, .8 * r), (0, r), (-.11 * r, .8 * r)], [(0, .5 * r), (.36 * r, .78 * r), (.26 * r, .9 * r), (0, .68 * r)], [(0, .5 * r), (0, .68 * r), (-.26 * r, .9 * r), (-.36 * r, .78 * r)])]

# ---------- яйца ----------
@K.prop
def egg_snow(m):
    """Яйцо, примёрзшее к сугробу: снежная шапка с завитком и сосульками, ледяная корона сбоку, вязаный северный пояс, на лбу горит снежинка."""
    shell(m, lambda i, j: ('Ice2', 'Ice2', 'Ice', 'Ice', 'Pale', 'Pale', 'Pale')[i], (0, .6, 1.4, 2.2, 3.1, 4.1, 4.9), 14)
    strip(m, 'Navy', [(a, 1.62) for a in range(0, 360, 24)], .5, .12); strip(m, 'Snow', [(a, 2.1) for a in range(0, 360, 24)], .1, .19); strip(m, 'Snow', [(a, 1.14) for a in range(0, 360, 24)], .1, .19)
    for i in range(12): mark(m, ('Snow', 'GlowIce')[i % 2], [[(0, .3), (.26, 0), (0, -.3), (-.26, 0)]], i * 30, 1.62, .2)
    mark(m, 'GlowIce', flake(1.02), 0, 3.12, .22); mark(m, 'Snow', star(6, .55, .2), 92, 2.85, .16); mark(m, 'Snow', star(6, .55, .2), -92, 2.85, .16); mark(m, 'GlowIce', star(6, .8, .28), 180, 3.0, .18)
    zb = [4.25, 4.2, 4.0, 3.5, 2.75, 3.45, 4.0, 3.3, 2.45, 3.2, 3.95, 3.7, 3.1, 3.7, 4.2, 3.9, 3.0, 3.6, 4.05, 3.4, 2.6, 3.4, 3.95, 3.4, 2.9, 3.6, 4.05, 4.2]
    drape(m, 'Snow', zb, .3, (4.5, 5.05), lip='Pale', top=(0, 0, 5.6))
    m.pipe([(0, .15, 4.9), (.75, .3, 6.0), (-.5, .1, 6.3), (-1.0, -.25, 6.0), (-.75, -.35, 5.6)], lambda s: 1.1 * (1 - s) ** .8 + .08, ['Snow'], 'Body', 'swirl', n=7, sides=7)
    for i in (4, 8, 12, 16, 20, 24): p = EGG.at(360 * i / 28, zb[i], .2); m.lock([p + A(0, 0, .3), p + A(0, 0, -.2), p + A(0, 0, -.75)], .17, .17, (0, 1, 0), ['GlowIce' if i % 8 else 'Ice'], 'Body', 'ice', n=1, w0=1, mirror=False)
    for a, z, l, w, c, t in ((62, 4.7, 1.7, .4, 'Ice', .8), (88, 4.35, 1.3, .34, 'Ice2', .5), (40, 4.95, 1.2, .3, 'GlowIce', 1.1)): p, n, *_ = EGG.frame(a, z); gem(m, p - n * .1, n + A(0, 0, t), l, w, c, 'Snow' if c != 'GlowIce' else c)
    for a, l, w, t, c in ((24, 1.5, .42, 40, 'Ice'), (66, 2.2, .5, 36, 'Ice2'), (112, 1.6, .44, 44, 'Ice'), (160, 2.1, .5, 34, 'Ice2'), (205, 1.5, .42, 42, 'Ice'), (250, 2.2, .5, 36, 'Ice2'), (300, 1.7, .46, 42, 'Ice'), (338, 2.0, .44, 38, 'Ice2')):
        b = math.radians(a); d = A(math.sin(b), -math.cos(b), 0); gem(m, d * 1.35 + A(0, 0, .3), d * math.sin(math.radians(t)) + A(0, 0, math.cos(math.radians(t))), l, w, c, 'Pale')
    m.lathe([(2.1, 0), (2.0, .3), (1.2, .55)], ['Snow'], sides=11, wob=.16, seed=4)

@K.prop
def egg_pine(m):
    """Шишка, которая распускается: снизу бурые чешуи, выше листья отгибаются, наверху бутон открыт, в нём горит янтарь и проклюнулся росток."""
    shell(m, 'Leaf2', (0, .8, 2.2, 3.6, 4.3), 10)
    for i, (z, n, w, l, lift, c, t) in enumerate(((.05, 9, .64, 1.2, .3, 'Bark', 'Wood'), (.5, 10, .68, 1.3, .36, 'Bark', 'Wood'), (1.05, 10, .72, 1.35, .42, 'Wood', 'Straw'))): [scale(m, 360 * (j + .5 * (i % 2)) / n, z, w, l, lift, c, t, 'Bark', ridge=.16) for j in range(n)]
    for i, (z, n, w, l, lift, c, t) in enumerate(((1.6, 9, .74, 1.75, .5, 'Leaf2', 'Leaf'), (2.35, 8, .78, 1.8, .55, 'Leaf2', 'Leaf'), (3.1, 7, .8, 1.85, .62, 'Leaf', 'Lime'), (3.75, 6, .74, 1.9, .95, 'Leaf', 'Lime'))): [leaf(m, 360 * (j + .5 * ((i + 1) % 2)) / n, z, w, l, lift, c, t, 'Leaf2' if i < 3 else 'Lime', curl=.12 + .1 * i) for j in range(n)]
    m.stone((0, 0, 5.0), (.92, .92, .95), 'GlowFire', 4, 20, flat=-9); m.lathe([(1.15, 4.2), (1.25, 4.62), (.7, 4.75)], ['Straw'], sides=8)
    for s in (1, -1): m.lock([(.08 * s, 0, 5.75), (.3 * s, 0, 6.5), (1.35 * s, -.25, 6.35)], .52, .2, (0, .3, 1), ['Lime' if s > 0 else 'Leaf'], 'Body', 'leafs', n=4, w0=.25, peak=.6, mirror=False)
    for a, z in ((22, 1.75), (-48, 2.45), (100, 2.5), (165, 1.8), (-128, 1.75)): m.stone(EGG.at(a, z, .55), (.22, .22, .3), 'GlowFire', 2, 10, flat=-9)

@K.prop
def egg_crystal(m):
    """Жеода: гранёная каменная скорлупа треснула наискосок, внутри светится друза, от разлома бегут трещины, крупные кристаллы пробили макушку и бок."""
    hull(m, lambda c, n, q: ('Vio2', 'Vio2', 'Night2')[q % 3] if c[2] < 2.6 else ('Vio2', 'Night2', 'Vio')[q % 3], 64, 5, jit=.05)
    rim = [(-.25, 2.0), (.42, 1.55), (.5, .95), (1.12, .55), (.78, -.1), (1.0, -.75), (.35, -1.0), (.2, -1.75), (-.4, -1.2), (-1.02, -1.1), (-.85, -.3), (-1.3, .15), (-.72, .7), (-.82, 1.3)]; a0, z0 = 14, 2.75; P, N, X, Y = EGG.frame(a0, z0)
    for i in range(len(rim)): p, q = rim[i], rim[(i + 1) % len(rim)]; m.decal('_cut', P, N, [(0, 0), p, q], 'shell', both=False)
    m.t = [t for t in m.t if t[0] != '_cut']
    ring = lambda k, off: [EGG.on(P + X * x * k + Y * y * k, 0) + N * off for x, y in rim]; R = [[EGG.on(P + X * x * k + Y * y * k, o_) for x, y in rim] for k, o_ in ((1.24, -.16), (1.12, .22), (.9, .16))] + [ring(.8, -.3), ring(.66, -.8), [P - N * 1.3]]
    for i, c in enumerate(('Lilac', 'Lilac', 'Pink', 'Rose', 'GlowIce')):
        n = len(rim)
        for j in range(n): q = [R[i][j], R[i][(j + 1) % n]] + ([R[i + 1][(j + 1) % n], R[i + 1][j]] if len(R[i + 1]) > 1 else [R[i + 1][0]]); g = sum(q) / len(q); face(m, c, q, (g - P) + N * .3 if i == 0 else (N if i == 1 else P + N * 1.5 - g), 'rim')
    for x, y, dx, dy, l, w, c in ((.1, 1.1, -.1, -.35, 1.6, .32, 'Pink'), (.62, .35, -.6, -.1, 1.5, .34, 'Lilac'), (-.65, .35, .5, -.2, 1.6, .36, 'Pink'), (.05, .1, .05, .1, 2.15, .46, 'GlowIce'), (.5, -.5, -.4, .3, 1.5, .32, 'Pink'), (-.5, -.6, .4, .3, 1.5, .34, 'Lilac'), (0, -1.0, 0, .4, 1.4, .28, 'GlowIce')):
        gem(m, P + X * x + Y * y - N * 1.1, N + X * dx * .6 + Y * dy * .6, l, w, c, {'Pink': 'Lilac', 'Lilac': 'Snow'}.get(c), neck=.5)
    for a, z, l, w, c, ti in ((205, 4.6, 1.8, .52, 'Vio', .9), (110, 4.3, 2.0, .56, 'Pink', .8), (150, 5.0, 1.7, .5, 'Lilac', 1.2), (258, 4.2, 1.5, .44, 'Pink', .8), (85, 4.7, 1.1, .34, 'GlowIce', .5), (225, 2.4, 1.3, .5, 'Vio', 0), (190, 1.9, 1.8, .54, 'Pink', .2), (165, 2.9, 1.2, .42, 'Lilac', .3), (208, 2.0, 1.1, .34, 'GlowIce', .5)):
        p, n, *_ = EGG.frame(a, z); gem(m, p - n * .3, n + A(0, 0, ti), l, w, c, {'Pink': 'Lilac', 'Lilac': 'Snow', 'Vio': 'Lilac'}.get(c))
    for path in ([(-12, 3.7), (-34, 3.95), (-46, 3.6), (-62, 3.8), (-78, 3.4)], [(38, 2.1), (54, 1.75), (66, 2.05), (84, 1.7), (100, 1.85)], [(16, 1.1), (30, .8), (22, .45)], [(-20, 2.6), (-40, 2.3), (-52, 2.5)], [(44, 3.3), (60, 3.55), (72, 3.35)]):
        strip(m, 'GlowIce', path, .09, .05, False)

@K.prop
def egg_desert(m):
    """Сокровище фараона: золотая скорлупа в чаше лотоса, полосатый платок, спереди скарабей раскинул крылья, наверху солнце в рогах."""
    shell(m, lambda i, j: 'Gold' if i < 4 else ('Lapis', 'Gold')[j % 2], (0, .6, 1.4, 2.4, 3.4, 4.2, 4.9))
    for i, (n, z, w, l, lift, c, t) in enumerate(((9, .05, .74, 1.75, .4, 'Teal', 'Gold'), (9, .0, .66, 1.25, .5, 'Lapis', 'Teal'))): [scale(m, 360 * (j + .5 * (i % 2)) / n, z, w, l, lift, c, t, 'Teal2', ridge=.14) for j in range(n)]
    strip(m, ['Lapis', 'Red', 'Lapis', 'Teal'], [(a, 3.72) for a in range(0, 360, 18)], .28, .14); strip(m, 'Gold2', [(a, 4.08) for a in range(0, 360, 24)], .11, .22); strip(m, 'Gold2', [(a, 3.36) for a in range(0, 360, 24)], .09, .18)
    for s in (1, -1):   # крылья скарабея: золотое плечо, под ним два ряда перьев
        for i in range(6): scale(m, s * (17 + i * 11), 2.75 + .055 * i, .3, 1.0 + .16 * i, .2, ('Lapis', 'Teal')[i % 2], 'Red', 'Gold2', down=True, ridge=.1)
        for i in range(6): scale(m, s * (15 + i * 11), 2.86 + .055 * i, .27, .55 + .06 * i, .3, ('Teal', 'Lapis')[i % 2], ('Teal', 'Lapis')[i % 2], 'Gold2', down=True, ridge=.1)
        strip(m, 'Gold', [(s * 8, 2.75), (s * 26, 3.02), (s * 48, 3.16), (s * 74, 3.14)], .13, .4, False)
        mark(m, 'Lapis', [ngon(7, .26, 0, .46), [(-.09, .3), (.09, .3), (.11, -.62), (-.11, -.62)], [(-.4, .14), (.4, .14), (.4, -.06), (-.4, -.06)]], s * 118, 2.4, .14); mark(m, 'Gold', [ngon(6, .11, 0, .46)], s * 118, 2.4, .2)
    mark(m, 'Lapis', [[(-.95, .1), (-.2, .42), (.5, .36), (.95, .06), (.3, -.26), (-.4, -.24)], [(-.12, -.2), (.12, -.2), (.05, -.85), (-.16, -.8)], [(.3, -.2), (.5, -.2), (1.0, -.6), (.85, -.72)]], 180, 2.5, .13); mark(m, 'Snow', [[(-.6, .08), (-.1, .28), (.5, .2), (.68, .04), (.2, -.14), (-.3, -.12)]], 180, 2.5, .19); mark(m, 'Teal2', [ngon(7, .2, 0, .06)], 180, 2.5, .26)
    mark(m, 'Teal2', [ngon(9, .56, 0, -.3, 1.3)], 0, 2.35, .5, dome=.18, inset=.66); mark(m, 'Teal', [ngon(7, .42, 0, .5, .75)], 0, 2.35, .5, dome=.12, inset=.66); mark(m, 'Gold', [[(-.05, .3), (.05, .3), (.05, -1.0), (-.05, -1.0)]], 0, 2.35, .7, inset=1)
    for s in (1, -1): mark(m, 'Gold', [[(s * .4, -.5), (s * .95, -.72), (s * .92, -.86), (s * .4, -.68)], [(s * .3, .8), (s * .5, 1.1), (s * .34, 1.16), (s * .14, .84)]], 0, 2.35, .3)
    mark(m, 'Red', [ngon(8, .32, 0, 1.36)], 0, 2.35, .3, dome=.12, inset=.75)
    m.lathe([(.62, 5.1), (.7, 5.32), (.42, 5.45)], ['Gold2'], sides=8)
    m.cyl((0, -.2, 5.88), (0, .2, 5.88), .5, .5, 'Red', 10, .09); m.lock([(.25, 0, 5.3), (1.2, 0, 5.4), (.95, 0, 6.5)], .24, .24, (0, 1, 0), ['Gold'], 'Body', 'horn', n=4, w0=1)

@K.prop
def egg_candy(m):
    """Подарок из кондитерской: розовая скорлупа в бумажном стаканчике, белая глазурь с посыпкой, лента и большой бант, наверху крем с вишней."""
    shell(m, 'Rose', (0, .8, 1.6, 2.4, 3.2, 4.0), 14)
    n = 20; R = [[A(r * (1 + (.045 if j % 2 else -.045)) * math.sin(2 * math.pi * j / n), -r * (1 + (.045 if j % 2 else -.045)) * math.cos(2 * math.pi * j / n), z + (.12 if j % 2 else 0) * (z > .5)) for j in range(n)] for r, z in ((1.35, 0), (2.3, 1.45), (2.02, 1.4))]
    for i in range(2):
        for j in range(n): q = [R[i][j], R[i][(j + 1) % n], R[i + 1][(j + 1) % n], R[i + 1][j]]; face(m, ('Teal', 'Cream')[j // 2 % 2], q, (sum(q) / 4 * A(1, 1, 0)) if i == 0 else A(0, 0, 1), 'cup')
    face(m, 'Teal', R[0], A(0, 0, -1), 'cup')
    drape(m, 'Cream', [3.95, 3.6, 2.9, 3.5, 3.85, 3.2, 2.3, 3.1, 3.7, 3.65, 2.9, 3.5, 3.75, 3.3, 2.5, 3.2, 3.7, 3.5, 2.9, 3.5, 3.75, 3.2, 2.3, 3.2, 3.85, 3.6, 2.9, 3.5], .28, (4.2, 4.85), lip='Pink', top=(0, 0, 5.6))
    C = ('Red', 'Teal', 'Gold', 'Vio', 'Lime', 'Rose')
    for i in range(18): mark(m, C[i % 6], [[(-.27, -.1), (.27, -.1), (.27, .1), (-.27, .1)]], i * 137.5 + 14, 4.05 + .95 * (i % 5) / 4, .42, i * 67, inset=.8, sink=-.2)
    for a, z in ((52, 2.75), (-52, 2.75), (100, 2.6), (-100, 2.6), (150, 2.75), (180, 2.7), (-150, 2.75)): mark(m, 'Cream', [ngon(6, .24)], a, z, .09)
    m.lathe([(1.05, 5.05), (1.1, 5.35), (.6, 5.62), (.62, 5.75), (0, 6.0)], ['Pink'], sides=8, wob=.05)
    strip(m, 'Red', [(a, 2.05) for a in range(0, 360, 24)], .28, .13)
    for s in (1, -1):   # бант: петли с тёмной серединой, хвосты, узел
        m.lock([(.1 * s, -2.35, 2.1), (1.2 * s, -3.05, 3.5), (2.05 * s, -2.6, 2.5)], .82, .34, (0, -1, .2), ['Red'], 'Body', 'bow', n=4, w0=.35, peak=.6, mirror=False); m.lock([(.35 * s, -2.7, 2.2), (1.2 * s, -3.2, 3.05), (1.72 * s, -2.95, 2.5)], .4, .2, (0, -1, .2), ['Rose'], 'Body', 'bow', n=3, w0=.3, peak=.6, mirror=False)
        m.lock([(.15 * s, -2.3, 1.95), (.7 * s, -2.75, 1.4), (1.05 * s, -2.75, .45)], .44, .16, (0, -1, 0), ['Red'], 'Body', 'bow', n=3, w0=.6, peak=.7, mirror=False)
    m.stone((0, -2.6, 2.1), (.44, .38, .42), 'Red', 3, 14, flat=-9)
    m.stone((0, 0, 6.15), (.5, .5, .45), 'Red', 8, 16, flat=-9); m.lock([(0, 0, 6.45), (.1, 0, 6.8), (.45, 0, 6.95)], .09, .09, (0, 1, 0), ['Leaf2'], 'Body', 'stem', n=2, w0=1, mirror=False)

@K.prop
def egg_lava(m):
    """Яйцо, которое еле держит жар: чёрные плиты обсидиана плавают на свете, из макушки рвётся пламя, по бокам рога, внизу натекла лава."""
    from scipy.spatial import SphericalVoronoi
    shell(m, 'GlowFire', (0, .9, 2.2, 3.6, 4.7), 10)
    n = 34; i = np.arange(n) + .5; rnd = np.random.default_rng(11); ph = np.arccos(1 - 2 * i / n); th = math.pi * (1 + 5 ** .5) * i; P = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) + rnd.normal(0, .09, (n, 3)); P /= np.linalg.norm(P, axis=1)[:, None]
    sv = SphericalVoronoi(P); sv.sort_vertices_of_regions()
    for k, r in enumerate(sv.regions):
        c = P[k]
        if c[2] > .8: continue
        V = [sv.vertices[x] for x in r]; V = [v for j, v in enumerate(V) if np.linalg.norm(v - V[j - 1]) > .12]; mid = sum(V) / len(V); f = lambda v, s, off: EGG.on(EGG.C + (mid + (v - mid) * s) * A(1, 1, 1.25), off); h = .26 + .16 * ((k * 7) % 3) / 2; N = f(mid, 1, 1) - f(mid, 1, 0); m_ = len(V); w = (.86, .8, .9)[k % 3]
        for j in range(m_): a, b = V[j], V[(j + 1) % m_]; q = [f(a, w, -.02), f(b, w, -.02), f(b, w - .2, h), f(a, w - .2, h)]; up = sum(q) / 4 - f(mid, 1, 0); face(m, 'Obs' if up[2] < .25 else 'Obs2', q, up, 'plate'); face(m, ('Obs', 'Obs2')[(k + (j > m_ // 2)) % 2], [q[3], q[2], f(mid, 1, h + .12)], N, 'plate')
    for a, r, l, w, dx, c in ((0, .7, 1.2, .42, .6, 'Red'), (60, .7, 1.4, .42, .6, 'Orange'), (120, .7, 1.2, .42, .6, 'Red'), (180, .7, 1.4, .42, .6, 'Orange'), (240, .7, 1.2, .42, .6, 'Red'), (300, .7, 1.4, .42, .6, 'Orange'), (40, .28, 1.75, .5, .3, 'GlowFire'), (220, .28, 2.0, .5, .1, 'GlowFire')):
        b = math.radians(a); d = A(math.sin(b), -math.cos(b), 0); p = d * r + A(0, 0, 4.75); m.lock([p, p + d * .5 + A(0, 0, l * .5), p + d * dx * .3 + A(.3, 0, l)], w, w * .75, tuple(d), [c], 'Body', 'flame', n=3, w0=.9, mirror=False)
    m.pipe([(1.5, -.1, 3.6), (3.2, -.1, 3.5), (3.3, -.3, 5.0), (2.5, -.5, 5.9)], lambda s: .52 * (1 - s) ** .75 + .03, ['Obs2', 'Orange'], 'Body', 'horn', n=8, sides=6, wave=.08, border=(.62,), mirror=True)
    for a, r in ((20, .8), (95, .65), (170, .85), (245, .7), (310, .6)): b = math.radians(a); m.stone((1.6 * math.sin(b), -1.6 * math.cos(b), .06), (r, r * .8, .24), 'GlowFire' if a % 2 else 'Orange', a, 12, rot=(0, 0, a), flat=-.2)

@K.prop
def egg_shroom(m):
    """Яйцо спит под грибной шляпкой: шляпка сдвинута на затылок, под ней светятся пластинки, на шее оборка, по скорлупе горят пятна, у ног малыши-грибы."""
    shell(m, lambda i, j: ('Teal2', 'Teal2', 'Teal', 'Teal', 'Teal')[i], (0, .7, 1.7, 2.8, 3.8), sides=14)
    n0 = len(m.t); cap = Oval(3.95, 3.0, .55, 2.1); n = 16; wave = lambda j: .13 * math.sin(j * 2.1) + .08 * math.sin(j * 5.3)
    rim = [cap.at(360 * j / n, 3.95) + A(0, 0, wave(j)) for j in range(n)]; low = [p * A(.93, .93, 1) - A(0, 0, .34) for p in rim]; I = [EGG.at(360 * j / n, 3.6, -.25) + A(0, 0, .35) for j in range(n)]; T = [[cap.at(360 * (j + .5 * (i % 2)) / n, z) for j in range(n)] for i, z in enumerate((4.6, 5.3, 5.8), 1)]
    for j in range(n): k = (j + 1) % n; face(m, ('GlowMint', 'Vio2')[j % 2], [low[j], low[k], I[k], I[j]], A(0, 0, -1), 'gill'); face(m, 'Pink', [low[j], low[k], rim[k], rim[j]], rim[j] - cap.C, 'cap')
    G = [rim] + T
    for i in range(3):
        for j in range(n):
            k = (j + 1) % n; a, b, c, d = G[i][j], G[i][k], G[i + 1][k], G[i + 1][j]
            for t in (((a, b, d), (b, c, d)) if i % 2 == 0 else ((a, b, c), (a, c, d))): face(m, ('Vio2', 'Vio', 'Vio')[i], list(t), sum(t) / 3 - cap.C, 'cap')
    for j in range(n): face(m, 'Vio', [T[2][j], T[2][(j + 1) % n], A(0, 0, 6.05)], A(0, 0, 1), 'cap')
    for a, z, r in ((-24, 4.8, .62), (32, 4.55, .46), (80, 5.0, .6), (128, 4.5, .5), (178, 5.0, .62), (226, 4.5, .48), (282, 4.95, .56), (0, 5.75, .42)): mark(m, 'Lilac', [ngon(7, r * 1.22)], a, z, .1, o=cap, inset=.85); mark(m, 'GlowMint', [ngon(7, r * .85)], a, z, .2, o=cap, inset=.75, dome=.07)
    m.turn(n0, (-13, 5, 0), about=(0, 0, 3.9))
    sk = [[EGG.at(360 * j / 16, 3.35, .05) for j in range(16)], [EGG.at(360 * j / 16, 2.95 - .2 * (j % 2), .5 + .14 * (j % 2)) for j in range(16)], [EGG.at(360 * j / 16, 2.85, .1) for j in range(16)]]
    for i in range(2):
        for j in range(16): k = (j + 1) % 16; q = [sk[i][j], sk[i][k], sk[i + 1][k], sk[i + 1][j]]; face(m, ('Cream', 'Lilac')[i], q, sum(q) / 4 * A(1, 1, 0) * (1 if i == 0 else 0) + A(0, 0, .5 if i == 0 else -1), 'skirt')
    for a, z, r in ((6, 2.0, .46), (34, 1.35, .3), (-24, 1.25, .34), (66, 2.0, .34), (105, 1.5, .44), (150, 2.0, .3), (185, 1.6, .5), (-140, 1.9, .3), (-95, 1.4, .44), (-60, 2.1, .3)): mark(m, 'GlowMint', [ngon(7, r)], a, z, .13, dome=.08, inset=.8)
    for x, y, h, r, t in ((-1.75, -1.3, 1.45, .8, -12), (1.95, -.95, 1.05, .62, 14), (1.35, 1.65, .85, .5, 10), (-.9, 1.9, 1.3, .7, -8)): m.lathe([(.3, 0), (.22, h * .7)], ['Lilac'], (x, y, 0), (0, t, 0), 6); m.lathe([(.12, h * .62), (r, h * .68), (r * .85, h * .95), (r * .4, h * 1.2), (0, h * 1.26)], ['GlowMint', 'Rose', 'Rose', 'Pink'], (x, y, 0), (0, t, 0), 8)

@K.prop
def egg_space(m):
    """Маленькая вселенная: ночная скорлупа, спереди крутится галактика, вокруг золотые звёзды, наклонное кольцо с лунами, наверху звезда."""
    shell(m, lambda i, j: ('Night', 'Night', 'Night2', 'Night2', 'Vio2', 'Vio2', 'Vio2')[i], (0, .6, 1.4, 2.4, 3.4, 4.4, 5.1), 14)
    u = lambda t, r: (r * math.cos(t), r * math.sin(t))
    for s in range(3):
        for i in range(5): t = s * 2.094 + i * .5; r = .34 + i * .29; w = .27 - i * .035; mark(m, ('GlowIce', 'Pink', 'Pink', 'Rose', 'Vio')[i], [[u(t, r - w), u(t + .52, r + .29 - w), u(t + .52, r + .29 + w * .8), u(t, r + w)]], 4, 3.1, .2 - .02 * i, inset=.95)
    mark(m, 'GlowIce', [ngon(8, .4)], 4, 3.1, .34, dome=.14)
    for a, z, r in ((58, 4.1, .46), (-52, 4.35, .42), (66, 1.45, .46), (-62, 1.2, .42), (104, 3.3, .56), (142, 1.5, .44), (-108, 3.3, .56), (-150, 1.7, .44), (10, 1.0, .36), (150, 4.4, .4)): mark(m, 'Gold', star(4, r, r * .3), a, z, .17, rot=8)
    for a, z in ((34, 1.35), (-36, 1.8), (80, 2.7), (-80, 2.4), (30, 4.6), (-24, 4.75), (125, 2.4), (-128, 2.5), (-140, 4.3), (165, 1.0)): mark(m, 'GlowIce', [[(0, .16), (.13, 0), (0, -.16), (-.13, 0)]], a, z, .12)
    mark(m, 'Teal', [ngon(9, .7)], 182, 3.2, .3, dome=.2, inset=.75); mark(m, 'Gold', [[(-1.15, -.28), (-1.05, -.42), (1.15, .28), (1.05, .42)]], 182, 3.2, .42)
    n0 = len(m.t); N = 24   # кольцо в две дорожки, внутренний край светится
    prof = [(2.5, 0), (2.62, .12), (2.86, .14), (3.4, .1), (3.4, -.1), (2.62, -.12)]; L = [[A(r * math.cos(2 * math.pi * j / N), r * math.sin(2 * math.pi * j / N), z) for j in range(N)] for r, z in prof]; mid = 2.95
    for i in range(6):
        for j in range(N): k = (j + 1) % N; q = [L[i][j], L[i][k], L[(i + 1) % 6][k], L[(i + 1) % 6][j]]; g = sum(q) / 4; face(m, ('GlowIce', 'GlowIce', 'Gold', 'Gold2', 'Gold2', 'GlowIce')[i], q, g - unit(g * A(1, 1, 0)) * mid, 'ring')
    for x, y, r, c in ((2.35, -1.95, .62, 'Rose'), (-2.9, 1.0, .46, 'Lilac'), (-1.5, -2.6, .36, 'Teal')): m.stone((x, y, .05), (r, r, r), c, 3, 18, flat=-9)
    m.turn(n0, (14, -20, 0), (0, 0, 2.35))
    for q in star(5, .82, .36): m.badge('Gold', [q], (0, 0, 5.85), (0, -1, 0), thick=.36, bone='Body')

@K.prop
def egg_yeti(m):
    """Из белого меха смотрят два ледяных глаза: лохматая скорлупа, закрученные рога, ледяная корона, пара клыков. Самое редкое, самое живое."""
    shell(m, 'Ice', (0, .9, 2.2, 3.6, 4.7), 10)
    rows = [(1.1, 10, .76, 1.3, .5, 'Ice2', 'Ice'), (1.75, 10, .8, 1.4, .55, 'Ice', 'Pale'), (2.45, 10, .8, 1.5, .55, 'Pale', 'Snow'), (3.2, 10, .78, 1.5, .55, 'Pale', 'Snow'), (3.95, 9, .76, 1.4, .55, 'Pale', 'Snow'), (4.6, 7, .76, 1.4, .55, 'Snow', 'Snow')]
    for i, (z, n, w, l, lift, c, t) in enumerate(rows):
        for j in range(n):
            a = 360 * (j + .5 * (i % 2)) / n; f = abs((a + 180) % 360 - 180)
            if f < 40 and 3 < z < 4.2: continue
            scale(m, a, z, w, l * (1.12 if j % 2 else .95) * (.8 if f < 30 and z > 4.2 else 1), lift, c, t, 'Ice2', down=True)
    mark(m, 'Navy', [[(-1.5, .1), (-1.1, .62), (0, .75), (0, -.5), (-.9, -.75)], [(0, .75), (1.1, .62), (1.5, .1), (.9, -.75), (0, -.5)]], 0, 3.05, .3, inset=.95)
    for s in (1, -1):
        mark(m, 'GlowIce', [[(s * .2, -.18), (s * .6, -.36), (s * 1.12, .0), (s * 1.06, .3), (s * .3, .12)]], 0, 3.05, .44); mark(m, 'Navy', [[(s * .56, -.26), (s * .7, -.26), (s * .74, .16), (s * .6, .16)]], 0, 3.05, .5)
        for x, l in ((.5, .62),): p = EGG.at(s * 16, 2.42, .52); m.lock([p + A(0, 0, .16), p + A(0, -.1, -.2), p + A(0, 0, -l)], .17, .17, (0, -1, 0), ['Cream'], 'Body', 'fang', n=2, w0=1, mirror=False)
    scale(m, 0, 4.5, .62, 1.5, .85, 'Snow', 'Snow', 'Ice2', down=True)
    m.pipe([(1.3, .1, 4.1), (2.6, .6, 5.6), (3.9, .5, 3.4), (2.7, -.6, 2.4), (2.35, -1.0, 3.7), (3.1, -1.1, 3.8)], lambda s: .56 * (1 - s) ** .7 + .06, ['Navy', 'Night2', 'Pale'], 'Body', 'horn', n=12, sides=6, wave=.1, border=(.42, .8), mirror=True)
    strip(m, 'Ice2', [(a, 4.72) for a in range(0, 360, 36)], .26, .52); mark(m, 'GlowIce', [ngon(6, .3)], 0, 4.72, .68, dome=.1); m.lathe([(1.3, 5.0), (.9, 5.35), (0, 5.5)], ['Snow'], sides=8, wob=.1)
    for i in range(8): a = i * 45; p, n, *_ = EGG.frame(a, 4.78); gem(m, p + n * .25 - A(0, 0, .1), A(0, 0, 1) + n * A(1, 1, 0) * .4, (1.6, 1.05)[i % 2], (.36, .28)[i % 2], ('GlowIce', 'Ice')[i % 2], ('GlowIce', 'Snow')[i % 2], 4)

K.done()
