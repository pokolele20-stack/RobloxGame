"""Сани 5–8: солнечная ладья, пряничные сани, лавовый бык-вездеход, грибной дом. Одна главная мысль на сани, корма не беднее носа: игрок почти всё время видит её.
Перед в -Y, полозья на полу. Узлы: Flag… качается вокруг вертикали, Lamp… вперёд-назад и вбок, Spin… крутится вокруг продольной оси Y, Flame… дрожит. m.seat: где сидит ездок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane, skin
from scipy.spatial import ConvexHull

K = Kit('sled_b', {'Gold': '#FFC531', 'Gold2': '#DE8E28', 'Cream': '#FBEDDA', 'Turq': '#22C9BE', 'Turq2': '#0F8794', 'Lapis': '#2F5BDB', 'Lapis2': '#22348A', 'Red': '#EE3647', 'Pink': '#FF7ABF', 'Pink2': '#D8398F',
    'Ginger': '#CC7D3C', 'Ginger2': '#9C5430', 'Waffle': '#FFCE70', 'Choc': '#6E3B30', 'Mint': '#7BEFD0', 'Sky': '#58B9FF', 'Vio': '#A06BF8', 'Obs': '#4B3D55', 'Obs2': '#77647C', 'Obs3': '#2C2233', 'Ember': '#DB411F', 'Orange': '#FF8A2A', 'Bone': '#F1D9AE',
    'Cap': '#C93FC4', 'Cap2': '#7B2FB5', 'Root': '#82544C', 'Root2': '#583842', 'Moss': '#6FCB5E', 'Glow': '#FFE27A', 'GlowHot': '#FFAE33', 'GlowTeal': '#6FFFE0'})
TAU = 2 * math.pi
noise = lambda i, j=0: math.sin(i * 12.9898 + j * 78.233) * 43758.5453 % 1

def spline(pts):
    """Гладкая кривая ровно через точки pts: функция доли длины 0..1."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def tube(m, pts, r, color, n=12, sides=6, bone='Body', group='hard', mirror=False, tip=False, **k):
    """Труба через точки: корень, верёвка, ветка, полоз. r: число или функция доли."""
    m.pipe(spline(pts), r if callable(r) else (lambda s: r), [color], bone, group, n=n, sides=sides, tip=tip, mirror=mirror, **k)

def slab(m, G, t, color, bone='Body', group='hard', mirror=False):
    """Толстый гнутый лист по сетке точек G[i][j]: борт, одеяло, листок, парус. t: толщина или функция(i, j). color: имя или функция(i, j, сторона): 1 лицо (по du x dv), -1 изнанка, 0 торец; None: грань не нужна."""
    G = np.array(G, float); nu, nv = G.shape[0] - 1, G.shape[1] - 1; N = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)); L = np.linalg.norm(N, axis=2)
    for i, j in zip(*np.where(L < 1e-6)): N[i, j] = N[min(max(i, 1), nu - 1), min(max(j, 1), nv - 1)]
    N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[:, :, None]; T = np.array([[t(i, j) if callable(t) else t for j in range(nv + 1)] for i in range(nu + 1)])[:, :, None]; a, b = G + N * T / 2, G - N * T / 2; c = color if callable(color) else (lambda *_: color); Q = []
    for i in range(nu):
        for j in range(nv): q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; Q += [(c(i, j, 1), [a[x] for x in q]), (c(i, j, -1), [b[x] for x in q[::-1]])]
    for i in range(nu): Q += [(c(i, 0, 0), [a[i, 0], b[i, 0], b[i + 1, 0], a[i + 1, 0]]), (c(i, nv - 1, 0), [a[i + 1, nv], b[i + 1, nv], b[i, nv], a[i, nv]])]
    for j in range(nv): Q += [(c(0, j, 0), [a[0, j + 1], b[0, j + 1], b[0, j], a[0, j]]), (c(nu - 1, j, 0), [a[nu, j], b[nu, j], b[nu, j + 1], a[nu, j + 1]])]
    for s in ((1, -1) if mirror else (1,)):
        for col, q in Q:
            if col is None: continue
            for tri in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
                P = np.array(tri) * A(s, 1, 1); m.t.append([col, P if s > 0 else P[[0, 2, 1]], [{side(bone, s < 0): 1.0}] * 3, group])

def pillow(m, at, size, color, rot=(0, 0, 0), bone='Body', n=12, e=.55):
    """Пухлая подушка: стопка скруглённых прямоугольников с выпуклым верхом."""
    R = rotm(*rot); x, y, z = (v / 2 for v in size); f = lambda v: math.copysign(abs(v) ** e, v); G = []
    for k, h in ((.8, -1), (1, -.45), (1, .25), (.84, .8), (.45, 1.05)): G.append([R @ A(x * k * f(math.cos(2 * math.pi * (j + .5) / n)), y * k * f(math.sin(2 * math.pi * (j + .5) / n)), z * h) + A(*at) for j in range(n)])
    m.loft(G, color if isinstance(color, list) else [color], [{bone: 1.0}] * 5, 'soft', mirror=False)

def star(m, at, R, r, n, d, colors, bone='Body', up=(0, 0, 1), face=(0, 1, 0), spin=0.0, mirror=False):
    """Гранёная звезда лицом к face: R лучи, r впадины, n лучей, d полутолщина. colors: светлая и тёмная грань луча."""
    N = unit(A(*face)); X = unit(np.cross(A(*up), N)); U = np.cross(N, X); o = A(*at); P = [o + (X * math.sin(a) + U * math.cos(a)) * (R if k % 2 == 0 else r) for k, a in ((k, math.pi * k / n + spin) for k in range(2 * n))]
    for sg in (1, -1):
        for k in range(2 * n): q = np.array([o + N * d * sg, P[k], P[(k + 1) % (2 * n)]]); q = q if np.cross(q[1] - q[0], q[2] - q[0]) @ N * sg > 0 else q[[0, 2, 1]]; m.t += [[colors[k % 2], q * A(s, 1, 1) if s > 0 else (q * A(-1, 1, 1))[[0, 2, 1]], [{side(bone, s < 0): 1.0}] * 3, 'star'] for s in ((1, -1) if mirror else (1,))]

class Spl(Curl):
    """Кривая через точки для полосатых труб: рамка без перекрута."""
    def __init__(self, pts, up=(0, 1, 0), n=240):
        f = spline(pts); self.S = np.linspace(0, 1, n); self.P = np.array([f(s) for s in self.S]); self.L = np.linalg.norm(np.diff(self.P, axis=0), axis=1).sum(); d = np.gradient(self.P, axis=0); self.D = d / np.linalg.norm(d, axis=1)[:, None]; u = A(*up); U = []
        for t in self.D: u = unit(u - t * (u @ t)); U.append(u)
        self.U = np.array(U)

def rings(m, G, color, bone='Body', group='hard', caps=(True, True)):
    """Оболочка по кольцам точек (кольцо из одной точки: макушка). color: имя или функция(i пояс, j грань). Развёрнута наружу по объёму."""
    f = color if callable(color) else (lambda i, j: color); tr = []
    for i in range(len(G) - 1):
        a, b = G[i], G[i + 1]; n = max(len(a), len(b))
        for j in range(n):
            k = (j + 1) % n; c = f(i, j)
            if len(b) == 1: tr.append((c, (a[j], a[k], b[0])))
            elif len(a) == 1: tr.append((c, (a[0], b[k], b[j])))
            elif np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-9: tr += [(c, (a[j], a[k], b[k])), (c, (a[j], b[k], b[j]))]
            else: tr += [(c, (a[j], a[k], b[j])), (c, (a[k], b[k], b[j]))]
    for q, i, fl in ((G[0], 0, True), (G[-1], len(G) - 2, False)):
        if len(q) > 2 and caps[0 if fl else 1]: o = sum(q) / len(q); tr += [(f(i, j), (o, q[(j + 1) % len(q)], q[j]) if fl else (o, q[j], q[(j + 1) % len(q)])) for j in range(len(q))]
    o = sum(sum(q) for q in G) / sum(len(q) for q in G); vol = sum(np.dot(p[0] - o, np.cross(p[1] - o, p[2] - o)) for _, p in tr)
    for c, p in tr: m.t.append([c, np.array(p if vol > 0 else (p[0], p[2], p[1]), float), [{bone: 1.0}] * 3, group])

def aim(q):
    """Углы rot, при которых местная ось Z смотрит вдоль q."""
    q = unit(A(*q)); return (0, math.degrees(math.atan2(math.hypot(q[0], q[1]), q[2])), math.degrees(math.atan2(q[1], q[0])))

def chunk(m, pts, color, sym=True, bone='Body', group='hard', mirror=False):
    """Гранёная глыба: выпуклая оболочка точек. sym: точки с x > 0 повторяются с другой стороны. color: имя или функция(центр, нормаль)."""
    P = [A(*p) for p in pts]; P += [p * A(-1, 1, 1) for p in P if p[0] > 1e-6] if sym else []; h = ConvexHull(np.array(P)); m.faces(P, [tuple(s) for s in h.simplices], color, bone, group, mirror)

def mold(m, n0, k=(1, 1, 1), rot=(0, 0, 0), at=(0, 0, 0)):
    """Сжимает детали после n0 по осям, потом поворачивает и ставит на место."""
    for t in m.t[n0:]: t[1] = t[1] * A(*k)
    m.turn(n0, rot, at)

def volute(c, r0, a0, a1, r1=.3, n=6, x=0.0):
    """Точки завитка в плоскости (y, z) вокруг центра c: от угла a0 к a1 (градусы, 0 вперёд, 90 вверх), радиус от r0 к r1."""
    return [(x, c[0] - (r0 + (r1 - r0) * i / n) * math.cos(math.radians(a0 + (a1 - a0) * i / n)), c[1] + (r0 + (r1 - r0) * i / n) * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

def rail(m, pts, r, color, k=2, sides=6, bone='Body', group='hard', mirror=False, tip=False, **kw):
    """Труба через точки, где сегментов по k на каждый промежуток: прямые куски дешёвые, повороты гладкие. Точки ставь чаще там, где гнётся."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; n = len(P) - 1
    def at(s):
        i = max(0, min(int(s * n), n - 1)); t = s * n - i; a, b, c, e = Q[i:i + 4]; u, v = np.linalg.norm(b - a), np.linalg.norm(c - b); w = np.linalg.norm(e - c); p, q = (c - a) * v / (u + v), (e - b) * v / (v + w)
        return (2 * t ** 3 - 3 * t * t + 1) * b + (t ** 3 - 2 * t * t + t) * p + (3 * t * t - 2 * t ** 3) * c + (t ** 3 - t * t) * q
    m.pipe(at, r if callable(r) else (lambda s: r), [color] if isinstance(color, str) else color, bone, group, n=n * k, sides=sides, tip=tip, mirror=mirror, **kw); return at

def feather(m, o, d, l, w, colors, up=(0, 1, 0), bow=.12, t=.15, border=.62, bone='Body', mirror=True, group='wing', tip=True):
    """Перо с круглым концом: o корень, d направление, colors цвет пера и кончика. tip: скруглённый кончик, иначе срезанный."""
    d = unit(A(*d)); u = unit(A(*up)); x = np.cross(d, u); o = A(*o); G = [[o + d * l * s + u * bow * math.sin(math.pi * s) + x * w * k * a + u * t * k * b for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))] for s, k in (((0, .5), (border, 1), (.87, .84), (1, .34)) if tip else ((0, .5), (border + .06, 1), (1, .45)))]
    m.loft(G, [colors[0], colors[1], colors[1]], [{bone: 1.0}] * len(G), group, mirror=mirror)

def lotus(m, at, d, k, bone='Body', mirror=False, rows=((5, 60, 1.0, 'Turq2', 'Turq'), (6, 40, 1.15, 'Pink2', 'Pink'), (4, 14, 1.1, 'Pink', 'Cream')), heart='Glow', n=3, base=True):
    """Лотос лицом вдоль d: ряды лепестков (сколько, раскрытие в градусах, длина, цвет низа, цвет кончика) и светящаяся сердцевина."""
    n0 = len(m.t); R = rotm(*aim(d)); o = A(*at); kw = dict(bone=bone, group='petal', mirror=False)
    for r, (c, a, l, c0, c1) in enumerate(rows):
        for i in range(c): t = TAU * (i + .5 * (r % 2)) / c + .3 * r; q = A(math.cos(t), math.sin(t), 0); a_ = math.radians(a); e = q * math.sin(a_) + A(0, 0, math.cos(a_)); m.lock([q * .1, q * .42 + e * l * .42, e * l * 1.35 + q * .1], .4 if c > 5 else .5, .15, tuple(q - A(0, 0, .3)), [c0, c1], bone, 'petal', n=n, w0=.5, peak=.45, border=.6, mirror=False)
    m.lathe([(.44, .1), (.4, .7), (0, .9)], [heart], sides=6, **kw); base and m.lathe([(.2, -.35), (.46, -.05), (.3, .25)], ['Turq2'], sides=6, **kw)
    for t in m.t[n0:]: t[1] = (t[1] * k) @ R.T + o
    if mirror: m.t += [[t[0], (t[1] * A(-1, 1, 1))[[0, 2, 1]], [{side(bone, True): 1.0}] * 3, t[3]] for t in m.t[n0:]]

@K.prop(nodes={'SpinSun': (0, 4.3, 6.05), 'LampL': (2.65, 6.66, 2.9), 'LampR': (-2.65, 6.66, 2.9), 'FlagBow': (0, -6.0, 5.6)})
def sled_sun(m):
    """Солнечная ладья: лодка-полумесяц из золотого тростника, по борту бахрома из капель бирюзы, на носу глаза Ра и высокий стебель с раскрытым лотосом.
    Корма: крылатый скарабей держит над головой солнце, лучи солнца вращаются. Силуэт: полумесяц, цветок спереди, диск с лучами и размах крыльев сзади."""
    # полозья: бирюзовые, золотая подошва, завитки
    P = [(2.65, 6.7, 2.9), (2.65, 6.65, 1.7), (2.65, 5.9, .8), (2.65, 4.6, .61), (2.65, -3.6, .61), (2.65, -5.0, .8)] + volute((-5.4, 2.4), 1.65, -50, 190, .8, 4, 2.65)
    f = rail(m, P, lambda s: .56 * (1 - .3 * max(0, s - .7) / .3), 'Turq', 2, 6, mirror=True); e = A(*P[-1]); m.cyl(e - A(.5, 0, 0), e + A(.5, 0, 0), .66, .66, 'Gold', 8, mirror=True); m.cyl(e, e + A(.62, 0, 0), .32, .26, 'Red', 6, mirror=True)
    m.box((2.65, .1, .18), (1.5, 8.8, .36), 'Gold', bevel=.12, mirror=True); d = unit(f(.74) - f(.72)); m.cyl(f(.73) - d * .25, f(.73) + d * .25, .68, .68, 'Gold', 7, mirror=True)
    for y, k in ((-2.7, -.5), (.3, 0), (3.3, .5)): a, b = A(2.65, y + k, .8), A(2.0, y + k * .2, 2.4); m.lathe([(.56, 0), (.4, .95), (.84, 1.8)], ['Gold2', 'Lapis'], tuple(a), aim(b - a), 6, mirror=True)
    # ладья-полумесяц: полосы вдоль, как связки тростника
    w = lambda y: 2.75 * (1 - (abs(y - .3) / (6.0 if y < 0 else 6.6)) ** 2.4) ** .75; lo = lambda y: 1.95 + (.062 if y < 0 else .05) * y * y; hi = lambda y: 4.2 + (.066 if y < 0 else .036) * y * y
    sec = ((1.0, 1.0), (1.1, .74), (.98, .44), (.62, .16), (0, 0)); Y = np.linspace(-5.2, 5.3, 8); ring = lambda y, k=0.0: [A(-x * (w(y) + k), y, lo(y) - k + (hi(y) - lo(y) + k) * z) for x, z in sec] + [A(x * (w(y) + k), y, lo(y) - k + (hi(y) - lo(y) + k) * z) for x, z in sec[-2::-1]]; G = [ring(y) for y in Y]
    slab(m, G, .5, lambda i, j, s: (('Gold', 'Lapis', 'Gold', 'Gold2')[min(j, 7 - j)] if s > 0 else 'Ginger'))
    for y in (-2.75, 4.0): tube(m, ring(y, .3), .3, 'Gold', 8, 5)
    tube(m, [g[8] + A(0, 0, .12) for g in G], .36, 'Gold', 9, 6, mirror=True)
    for q, sg in ((G[0], -1), (G[-1], 1)): m.faces([p + A(0, o * sg, 0) for o in (-.1, .3) for p in q], [tuple(range(9)), tuple(range(9, 18))] + [(j, (j + 1) % 9, 9 + (j + 1) % 9, 9 + j) for j in range(9)], 'Gold')
    chunk(m, [(.9, -5.2, 5.6), (1.9, -3.3, 4.75), (.9, -5.2, 5.0), (1.9, -3.3, 4.3)], 'Lapis'); m.beam((-2.0, -3.25, 4.65), (2.0, -3.25, 4.65), .5, .6, 'Gold', bevel=.12)
    chunk(m, [(2.1, -3.2, 3.2), (2.3, 1, 2.9), (2.1, 4.2, 3.2), (1.5, -3.2, 2.6), (1.5, 4.2, 2.6)], 'Ginger'); m.box((0, -2.0, 3.25), (2.3, 2.6, .24), 'Red', bevel=0); m.box((0, -2.0, 3.2), (2.9, 2.6, .2), 'Gold', bevel=0)
    # бахрома из капель
    for i, y in enumerate(np.linspace(-1.75, 3.15, 6)):
        c = ('Turq', 'Red')[i % 2]; m.badge(c, [[(-.34, .1), (-.44, -.55), (0, -1.2), (.44, -.55), (.34, .1)]], (w(y) * 1.07 + .32, y, hi(y) - .25), (1, .035 * y * abs(y), .06), thick=.36, bone='Body', mirror=True)
    # трон
    m.box((0, .3, 3.3), (3.7, 3.4, .9), 'Gold', bevel=0); pillow(m, (0, .2, 4.0), (3.5, 3.2, 1.0), ['Red', 'Red', 'Red', 'Pink'], n=8)
    sh = [(-1.6, 3.3), (1.6, 3.3), (1.95, 4.9), (1.5, 5.9), (0, 6.35), (-1.5, 5.9), (-1.95, 4.9)]; B = lambda o: [(x, 1.85 + .16 * (z - 3.3) + o, z) for x, z in sh]
    m.faces(B(0) + B(.5), [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)], lambda c, n: 'Lapis' if n[1] < -.5 else 'Gold2'); tube(m, [(x * 1.04, 2.1 + .16 * (z - 3.3), z) for x, z in sh[1:] + sh[:1]], .34, 'Gold', 9, 5)
    for i, a in enumerate((-50, 0, 50)): a = math.radians(a); feather(m, (0, 1.85, 4.0), (math.sin(a), .16 * math.cos(a), math.cos(a)), 1.9 - .2 * abs(i - 1), .6, ('Turq', 'Gold'), (0, -1, .16), mirror=False, group='fan', tip=False)
    m.stone((0, 1.75, 4.15), (.42, .3, .42), 'Gold', 3, 10, flat=-9)
    for i, (l, c) in enumerate(((2.8, 'Lapis'), (2.1, 'Turq'))): m.lock([(1.95, 1.9, 4.45 + .42 * i), (2.1, .6, 4.8 + .4 * i), (1.9, 1.9 - l, 4.4 + .4 * i)], .36, .24, (1, 0, .4), [c, 'Gold'], 'Body', 'arm', n=3, w0=.9, border=.7)
    # солнце
    o = A(0, 4.3, 6.05); b = dict(bone='SpinSun'); star(m, o, 2.94, 1.75, 12, .5, ('Glow', 'Gold'), **b); star(m, o, 2.5, 1.6, 12, .64, ('Orange', 'Red'), spin=math.pi / 12, **b)
    m.lathe([(1.5, -.66), (1.92, -.42), (1.92, .42), (1.5, .66)], ['Red', 'Gold', 'Red'], tuple(o), (90, 0, 0), 12, **b); m.lathe([(1.56, -.8), (1.56, .8)], ['Glow'], tuple(o), (90, 0, 0), 12, **b)
    for sg in (1, -1): star(m, o + A(0, .8 * sg, 0), 1.3, .62, 8, .22, ('Gold', 'Orange'), **b); m.cyl(o + A(0, .8 * sg, 0), o + A(0, 1.12 * sg, 0), .5, .4, 'Red', 8, **b)
    m.cyl((0, 2.4, 5.2), (0, 4.0, 6.05), .4, .5, 'Gold2', 6)
    # скарабей
    n0 = len(m.t)
    for s in (1, -1): n1 = len(m.t); m.lathe([(0, -1.0), (.62, -.78), (.98, -.2), (.98, .3), (.7, .8), (0, 1.0)], ['Turq2', 'Turq2', 'Turq', 'Turq', 'Turq'], sides=9, group='shell'); mold(m, n1, (.92, .85, 1.42), (0, -5 * s, 0), (.72 * s, .1, -.35))
    n1 = len(m.t); m.lathe([(.5, -.6), (1.0, -.3), (1.0, .2), (.6, .6)], ['Lapis2', 'Lapis', 'Lapis'], sides=9, group='shell2'); mold(m, n1, (1.5, .9, .8), (0, 0, 0), (0, .05, 1.3)); m.lock([(0, .8, 1.0), (0, 1.05, -.3), (0, .7, -1.35)], .2, .14, (0, 1, 0), ['Gold'], 'Body', 'shell', n=3, w0=.9, mirror=False)
    n1 = len(m.t); m.lathe([(.4, -.5), (.85, -.1), (.8, .3), (.4, .55)], ['Gold'], sides=8, group='shell2'); mold(m, n1, (1, .75, .8), (0, 0, 0), (0, 0, 2.0)); m.stone((.62, .35, 2.1), (.28, .28, .28), 'Red', 4, 10, flat=-9, mirror=True)
    for x, z in ((.8, 0),): m.stone((x, .93, z), (.36, .2, .46), 'Gold', 5, 9, flat=-9, mirror=True)
    m.turn(n0, rot=(-10, 0, 0), at=(0, 6.2, 3.05), k=.92)
    for P, r in (([(1.1, 5.9, 4.4), (2.1, 6.2, 4.7), (2.45, 5.8, 5.6), (1.95, 4.95, 6.3)], .3), ([(1.3, 6.2, 3.3), (2.05, 6.6, 3.1), (2.2, 6.5, 2.3)], .27)): tube(m, P, lambda s, r=r: r * (1 - .3 * s), 'Lapis', 4, 5, mirror=True)
    # крылья скарабея: три ряда перьев
    for r, (n, l0, l1, a0, a1, w_, c, c1, y) in enumerate(((7, 3.4, 2.3, 36, 140, .46, 'Turq', 'Cream', 5.6), (5, 2.35, 1.7, 46, 132, .48, 'Red', 'Gold', 5.85))):
        for i in range(n): t = i / (n - 1); a = math.radians(a0 + (a1 - a0) * t); feather(m, (.8 + .1 * t, y, 4.35 - .7 * t), (math.sin(a), .06, math.cos(a)), min(l0 + (l1 - l0) * t, 2.75 / max(.3, math.sin(a))), w_, (c, c1), tip=r == 0)
    # нос: стебель, перевязи, лотос, глаз Ра
    P = [(0, -4.6, 4.5), (0, -5.5, 4.75), (0, -6.15, 5.7), (0, -6.3, 7.0)]; f = spline(P); R = lambda s: 1.02 - .56 * s; tube(m, P, R, 'Turq2', 6, 7)
    for s, c in ((.38, 'Gold'), (.5, 'Red'), (.62, 'Gold')): d = unit(f(s + .02) - f(s - .02)); r = R(s) + .13; m.cyl(f(s) - d * .17, f(s) + d * .17, r, r, c, 7)
    lotus(m, f(1.0), (0, -.42, 1), 1.32)
    o = (w(-4.1) * 1.07 + .3, -4.0, 4.35); nn = (1, -.62, -.05); b = dict(bone='Body', mirror=True)
    m.badge('Lapis2', [[(-1.0, .02), (-.4, .58), (.4, .58), (1.05, .05), (.4, -.45), (-.4, -.45)], [(-.2, -.4), (.15, -.4), (-.1, -1.0), (-.4, -1.0)], [(.4, -.35), (.7, -.2), (1.2, -.7), (.95, -.9)]], o, nn, thick=.3, **b); m.badge('Cream', [[(-.75, .03), (-.3, .38), (.35, .38), (.75, .05), (.3, -.26), (-.3, -.26)]], o, nn, thick=.46, **b); m.badge('Lapis2', [[(.33 * math.cos(t), .06 + .33 * math.sin(t)) for t in np.arange(6) * TAU / 6]], o, nn, thick=.62, **b)
    # лотосы-фонари на хвостах полозьев
    lotus(m, (2.65, 6.66, 2.88), (.1, .42, 1), .82, 'LampL', True, ((5, 54, 1.0, 'Turq2', 'Turq'), (5, 26, 1.1, 'Pink2', 'Pink')), n=2, base=False)
    # лента на стебле
    for s, (z, l, c) in enumerate(((5.85, 2.6, 'Red'), (5.5, 2.0, 'Turq'))): slab(m, [[(.35 * math.sin(i * 1.3 + s) * i / 4, -5.6 + l * i / 4, z - .1 * i + v + .12 * math.sin(i * 1.6 + s)) for v in (-.3, .3)] for i in range(5)], .16, c, 'FlagBow', 'ribbon')
    m.seat = (0, .2, 4.5)

SPR = ('Sky', 'Gold', 'Cream', 'Mint', 'Red', 'Vio')          # посыпка

def stripes(m, pts, r, cols=('Red', 'Cream'), w=3, sides=6, pitch=1.6, up=(0, 1, 0), bone='Body', mirror=False, tip=False, most=60):
    """Карамельная трость: винтовые полосы шириной w граней."""
    cane(m, Spl(pts, up), r if callable(r) else (lambda s: r), lambda ph, j, s: cols[(ph // w) % len(cols)], bone, 'cane', sides, pitch, flat=1.0, tip=tip, mirror=mirror, most=most)

def sprinkle(m, o, n, i, l=.56, t=.2, bone='Body'):
    """Палочка посыпки лежит на поверхности: o точка, n нормаль, i номер (цвет и поворот). Низа нет: он в глазури."""
    n = unit(A(*n)); a = 2.4 * i; x = unit(np.cross(n, A(.31, .2, 1) if abs(n[2]) < .9 else A(1, 0, 0))); d = x * math.cos(a) + np.cross(n, x) * math.sin(a); w = np.cross(n, d) * t * .75; d = d * l / 2; o = A(*o)
    m.faces([o - d - w - n * .06, o - d + w - n * .06, o - d * .8 + n * t, o + d - w - n * .06, o + d + w - n * .06, o + d * .8 + n * t], [(0, 1, 2), (3, 4, 5), (0, 2, 5, 3), (1, 2, 5, 4)], SPR[i % 6], bone, 'spr')

def puff(m, at, r, color, bone='Body', sides=8):
    """Мягкий гранёный шар: вата, крем."""
    m.lathe([(0, -r), (r * .72, -r * .7), (r, 0), (r * .72, r * .7), (0, r)], [color], at, (13, 9, 20), sides, bone, 'puff')

def drips(L):
    """Край глазури: на каждый потёк длины из L четыре точки, круглый кончик. Возвращает [(доля пути, длина)...]."""
    return [((i + f) / len(L), l * g) for i, l in enumerate(L) for f, g in ((0, .12), (.3, .85), (.5, 1.0), (.7, .85))] + [(1, .1)]

def donut(m, at, R, r, tilt, dough, glaze, n=18, seed=1):
    """Пончик стоит на ребре, ось вдоль Y. Глазурь с обеих сторон, по ободу полоска теста с волнистым краем. Возвращает точку на глазури: f(угол по кругу, угол по толщине)."""
    n0 = len(m.t); G = []; e = lambda t, s: 48 + 13 * math.sin(3 * t + s) + 8 * math.sin(5 * t + 2 * s)
    p = lambda t, f, k=1.0: A((R + r * k * math.cos(math.radians(f))) * math.sin(t), r * k * math.sin(math.radians(f)), (R + r * k * math.cos(math.radians(f))) * math.cos(t))
    for i in range(n + 1): t = TAU * i / n; a, b = e(t, seed), e(t, seed + 2); G.append([p(t, -b, .94), p(t, 0, .97), p(t, a, .94), p(t, a, 1.07), p(t, 95, 1.1), p(t, 140, 1.06), p(t, 180, 1.02), p(t, 220, 1.06), p(t, 265, 1.1), p(t, 360 - b, 1.07)])
    k = len(G[0])
    for i in range(n):
        for j in range(k):
            a, b, c, d = G[i][j], G[i + 1][j], G[i + 1][(j + 1) % k], G[i][(j + 1) % k]; o = A(R * math.sin(TAU * (i + .5) / n), 0, R * math.cos(TAU * (i + .5) / n))
            for q in ((a, b, c), (a, c, d)): q = np.array(q); q = q if np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - o) > 0 else q[[0, 2, 1]]; m.t.append([dough if j < 2 else glaze, q, [{'Body': 1.0}] * 3, 'donut'])
    m.turn(n0, (tilt, 0, 0), at); M = rotm(tilt, 0, 0); return lambda t, f: (M @ p(math.radians(t), f, 1.1) + A(*at), M @ (p(math.radians(t), f, 2) - p(math.radians(t), f, 1)))

@K.prop(nodes={'LampCloud': (2.55, 6.2, 5.6), 'SpinLolly': (0, 6.35, 3.4), 'FlagBelt': (-2.5, 6.2, 7.6)})
def sled_candy(m):
    """Пряничные сани: трон это стоящий на ребре огромный пончик в розовой глазури, сквозь дырку видно ездока. Полозья из полосатой карамели загнуты выше носа, нос это рулет с кремовой спиралью.
    Корма: крутится спиральный леденец, справа вафельный рожок дымит сахарной ватой, слева на трости вьётся мармеладная лента. Силуэт: кольцо пончика, два крюка, облако."""
    # полозья-трости
    stripes(m, [(3.0, 6.5, 2.7), (3.0, 6.3, 1.5), (3.0, 5.3, .77), (3.0, 4.0, .6), (3.0, 0, .6), (3.0, -3.8, .6), (3.0, -5.6, .95), (3.0, -7.0, 2.2), (3.0, -7.35, 4.2), (3.0, -7.0, 6.0), (3.0, -5.9, 6.7), (3.0, -4.8, 6.2), (3.0, -4.45, 5.3)], .57, mirror=True, up=(1, 0, 0), pitch=1.35); [puff(m, (3.0 * sg, 6.5, 2.95), .7, 'Pink') for sg in (1, -1)]
    # ножки из мармеладных капель
    for y, c in ((-3.0, 'Mint'), (.4, 'Vio'), (3.8, 'Sky')): m.lathe([(.86, 0), (.9, .3), (.62, 1.15), (.34, 1.5)], [c], (2.88, y, .77), (0, -20, 0), 6, mirror=True)
    # борта: пряник с глазурью
    top = lambda y: float(np.interp(y, [-4.6, -3.4, -1.6, .4, 2.2, 3.8, 5.0, 5.9], [5.5, 4.95, 4.3, 4.2, 4.75, 5.75, 6.1, 5.5])); bot = lambda y: 2.1 + .035 * y * y; X = lambda y: 2.5 - .012 * y * y
    Y = np.linspace(-4.6, 5.9, 10); m.box((0, .6, 2.55), (4.6, 10.2, .6), 'Choc', bevel=.12)
    slab(m, [[(X(y) + .16 * (v % 3 > 0), y, bot(y) + (top(y) - bot(y)) * v / 3) for v in range(4)] for y in Y], .62, lambda i, j, s: 'Ginger' if s else 'Ginger2', mirror=True)
    slab(m, [[(X(y) - .32, y, top(y) - .2), (X(y) - .1, y, top(y) + .22), (X(y) + .4, y, top(y) + .1), (X(y) + .55, y, top(y) - .5 - d)] for y, d in ((-4.75 + 10.8 * t, d) for t, d in drips((.35, .6, .3, .55, .32, .7, .35)))], .3, lambda i, j, s: 'Cream' if s <= 0 else None, group='glaze', mirror=True)
    rail(m, [(X(y) + .5, y, bot(y) + .42 + .17 * (-1) ** i) for i, y in enumerate(np.linspace(-4.0, 5.3, 11))], .16, 'Cream', 1, 4, mirror=True)
    for i, y in enumerate((-2.45, -.85, .75, 2.35, 3.95)): z = bot(y) + .98 + .5 * (i == 4) + .25 * (i in (0, 3)); m.cyl((X(y) + .3, y, z), (X(y) + .72, y, z), .4, .3, ('Red', 'Mint', 'Gold', 'Vio', 'Sky')[i], 7, mirror=True)
    for i, (y, dz) in enumerate(((-3.3, .1), (-2.2, .42), (-1.1, .12), (.1, .38), (1.3, .14), (2.4, .4), (3.5, .16), (4.6, .42))):
        for sg in (1, -1): sprinkle(m, (sg * (X(y) + .58 + .12 * dz), y, top(y) - dz), (sg, 0, .22), i, .62, .26)
    # нос: рулет
    C = A(0, -5.35, 4.35); r0 = 1.5; m.cyl(C - A(2.45, 0, 0), C + A(2.45, 0, 0), r0, r0, 'Waffle', 14, .12)
    for s in (1, -1): tube(m, [C + A(2.45 * s, r * math.cos(a), r * math.sin(a)) for a, r in ((TAU * k / 7 + .6, 1.22 - 1.1 * k / 15) for k in range(16))], .19, 'Pink2', 18, 4)
    slab(m, [[C + A(x, -(r0 + .12) * math.sin(math.radians(a)), (r0 + .12) * math.cos(math.radians(a))) for a in (-72, -28, 16, 52, 66 + d)] for x, d in ((-2.3 + 4.6 * t, 44 * d) for t, d in drips((.7, 1.0, .55, 1.1, .8)))], .3, lambda i, j, s: 'Pink' if s <= 0 else None, group='glaze')
    for i, (x, a) in enumerate(((-1.9, 20), (-1.2, 62), (-.7, -8), (-.2, 40), (.4, 72), (.8, 12), (1.4, 48), (1.9, 0), (0, -40), (-1.4, -36), (1.5, -44), (-1.7, 78), (1.6, 80))): a = math.radians(a); n = A(0, -math.sin(a), math.cos(a)); sprinkle(m, C + A(x, 0, 0) + n * (r0 + .3), n, i)
    # фары: светящийся мармелад
    q, d = A(1.5, -6.45, 3.0), A(.12, -1, .12); m.lathe([(.95, -.5), (1.02, 0), (.7, .3)], ['Red', 'Cream'], tuple(q), aim(d), 8, mirror=True); m.lathe([(.68, .2), (.62, .6), (.3, .95), (0, 1.0)], ['Glow'], tuple(q), aim(d), 8, mirror=True)
    # сиденье: зефир
    pillow(m, (0, .5, 3.7), (4.0, 3.7, 1.6), ['Cream', 'Cream', 'Pink', 'Cream']); m.box((0, -4.35, 3.4), (4.6, .6, 1.9), 'Ginger', bevel=0); m.box((0, -2.6, 2.95), (3.4, 1.5, .4), 'Mint', bevel=.12)
    # трон-пончик
    f = donut(m, (0, 3.6, 5.95), 1.98, .98, -7, 'Waffle', 'Pink')
    k = 0
    for t in range(0, 360, 24):
        for a in ((75, 130) if t % 48 else (105,)): p, n = f(t + 7 * (a % 3), a); sprinkle(m, p, n, k); k += 1
        p, n = f(t + 12, 262 - 20 * (t % 48 > 0)); k += 1
        if t < 100 or t > 260: sprinkle(m, p, n, k)
    # корма: пряничная доска, леденец
    B = [(-2.3, 2.1), (2.3, 2.1), (2.55, 3.9), (1.5, 4.75), (0, 4.95), (-1.5, 4.75), (-2.55, 3.9)]; m.faces([(x, y + .1 * (z - 2), z) for y in (5.3, 5.85) for x, z in B], [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)], 'Ginger')
    rail(m, [(x * .88, 5.9 + .1 * (z - 2), 3.45 + (z - 3.45) * .86) for x, z in B + B[:1]], .16, 'Cream', 1, 4)
    for x in (1.75,): m.lathe([(.42, -.1), (.42, .15), (.2, .5)], ['Red'], (x, 6.0, 4.15), (-90, 0, 0), 7, mirror=True)
    o = A(0, 6.35, 3.4); q = lambda r, a, y: o + A(r * math.sin(a), y, r * math.cos(a)); N = 12
    for y0, y1 in ((.3, .42), (-.3, -.42)):
        G = [[q(r, TAU * (j + tw) / N, y) for j in range(N)] for r, tw, y in ((1.36, 0, 0), (1.22, 0, y0), (.9, .8, y1), (.45, 1.9, y1))] + [[q(0, 0, y1)]]; rings(m, G, lambda i, j: ('Red', 'Cream', 'Pink')[(j % 6) // 2], 'SpinLolly', 'lolly', (False, False))
    # вафельный рожок с сахарной ватой
    n0 = len(m.t); rings(m, [[A(r * math.cos(TAU * j / 10), r * math.sin(TAU * j / 10), z) for j in range(10)] for r, z in ((.3, 0), (.55, .7), (.8, 1.4), (1.05, 2.1))], lambda i, j: ('Waffle', 'Ginger')[(i + j) % 2], group='cone'); m.lathe([(1.05, 2.0), (1.24, 2.15), (1.2, 2.45), (.8, 2.5)], ['Waffle'], sides=10, group='cone'); m.turn(n0, (-14, 5, 0), (2.33, 5.9, 3.1))
    for x, y, z, r, c in ((0, 0, .25, 1.12, 'Sky'), (.62, -.15, .1, .62, 'Pink'), (-.7, .1, .35, .66, 'Sky'), (.45, .7, .5, .66, 'Sky'), (-.3, .8, .2, .6, 'Pink'), (.05, .5, 1.25, .86, 'Pink'), (-.4, .95, 1.7, .55, 'Sky'), (.3, 1.05, 1.95, .6, 'Sky'), (.1, 1.35, 2.45, .42, 'Pink')): puff(m, (2.46 + x, 6.05 + y, 6.0 + z), r, c, 'LampCloud', 8 if r > .8 else 7)
    # трость с мармеладной лентой
    stripes(m, [(-2.5, 6.1, 2.6), (-2.5, 6.15, 4.4), (-2.5, 6.2, 6.4), (-2.5, 6.25, 8.2)], .3, ('Mint', 'Cream'), pitch=1.9); puff(m, (-2.5, 6.25, 8.35), .5, 'Gold')
    slab(m, [[(-2.5 + .4 * math.sin(i * 1.25) * i / 5, 6.35 + 1.65 * i / 5, 8.05 - .55 * v - .5 * (i / 5) ** 1.5 + .2 * math.sin(i * 1.5 + .4)) for v in range(4)] for i in range(6)], .2, lambda i, j, s: ('Pink2', 'Cream', 'Pink2')[j] if s else 'Pink2', 'FlagBelt', 'ribbon')
    m.seat = (0, .4, 4.4)

def plate(m, Q, o, h=.3, gap=.88, top=.74, colors=('Obs', 'Obs2'), bone='Body'):
    """Каменная плита на поверхности: Q углы по кругу, o точка внутри корпуса. Плита ужата в gap раз, в щелях светится лава. colors: бок, верх."""
    Q = [A(*q) for q in Q]; c = sum(Q) / len(Q); n = unit(sum((np.cross(Q[i] - c, Q[(i + 1) % len(Q)] - c) for i in range(len(Q))), np.zeros(3))); n = n if n @ (c - A(*o)) > 0 else -n
    rings(m, [[c + (q - c) * gap - n * .06 for q in Q], [c + (q - c) * top + n * h for q in Q]], lambda i, j: colors[0], bone, 'plate', (False, False)); T = [c + (q - c) * top + n * h for q in Q]
    for i in range(1, len(T) - 1): q = np.array([T[0], T[i], T[i + 1]]); m.t.append([colors[1], q if np.cross(q[1] - q[0], q[2] - q[0]) @ n > 0 else q[[0, 2, 1]], [{bone: 1.0}] * 3, 'plate'])

def tongues(m, at, d, l, r, bone, mirror=False, lean=(0, .15, 0)):
    """Пламя: снаружи низкие языки врозь, за ними повыше, в середине длинный светящийся. at корень, d куда бьёт, l длина, r радиус, lean снос кончиков ветром."""
    d = unit(A(*d)); x = unit(np.cross(d, A(0, 1, .2))); u = np.cross(d, x); o = A(*at); L = A(*lean)
    for h, c, w, e, z, n in ((.56, ['Ember'], .5, 1.5, 0, 2), (.8, ['Orange'], .5, .95, .5, 3)):
        for i in range(3): a = TAU * (i + z) / 3 + .5; q = x * math.cos(a) + u * math.sin(a); v = np.cross(d, q); g = h * (1 + .14 * (i - 1)); m.lock([o + q * r * .5, o + q * r * e * 1.15 + d * l * .3, o + q * r * e * .75 + v * r * .5 + d * l * g * .7, o + q * r * e * 1.15 + d * l * g + L * l * .55], r * w, r * .36, tuple(q), c, bone, 'flame', n=n, w0=.8, peak=.3, mirror=mirror)
    m.lock([o, o + d * l * .4 + x * r * .35, o + d * l * .7 - x * r * .5 + L * l * .3, o + d * l + L * l * .6], r * .84, r * .74, tuple(u), ['Glow', 'GlowHot'], bone, 'flame', n=4, w0=.8, peak=.3, border=.5, mirror=mirror)

@K.prop(nodes={'FlameL1': (2.8, 6.2, 5.4), 'FlameR1': (-2.8, 6.2, 5.4), 'FlameL2': (1.75, 5.9, 6.4), 'FlameR2': (-1.75, 5.9, 6.4), 'SpinCore': (0, 6.3, 3.6), 'FlagTail': (0, 5.6, 5.1), 'LampRing': (0, -7.7, 3.4)})
def sled_lava(m):
    """Лавовый бык-вездеход: корпус из обсидиановых плит, между ними светится лава; впереди бычья голова с широкими рогами и кольцом в носу, под крыльями пружины на толстых лыжах, за сиденьем вулкан со светящимся кратером.
    Корма: топка с крутящимся вентилятором, по бокам четыре латунные трубы мотора загибаются вверх и пышут пламенем, над топкой машет огненная кисточка хвоста. Силуэт: рога, вулкан, пять языков огня."""
    N = noise
    # лыжи
    Sk = [(6.9, 1.9), (6.1, .8), (4.8, .38), (0, .38), (-4.4, .38), (-5.6, .7), (-6.5, 1.35)]
    slab(m, [[(2.85 + v * (1 - (.16, 0, 0, 0, 0, 0, .3)[i]), y, z + .12 * abs(v)) for v in (-.8, 0, .8)] for i, (y, z) in enumerate(Sk)], .76, lambda i, j, s: 'Obs2' if s <= 0 else 'Obs', mirror=True)
    h = rail(m, [(2.85, -5.9, .95), (2.85, -6.9, 1.7), (2.85, -7.3, 2.8), (2.85, -6.9, 3.8), (2.85, -6.1, 3.9), (2.85, -5.8, 3.3)], lambda s: .66 * (1 - .45 * s), ['Obs', 'Ember'], 2, 6, mirror=True, border=(.74,)); d = unit(h(.3) - h(.26)); m.cyl(h(.28) - d * .3, h(.28) + d * .3, .8, .8, 'Gold', 8, mirror=True)
    m.box((2.85, 6.98, 1.9), (1.2, .2, .4), 'GlowHot', rot=(-35, 0, 0), bevel=0, mirror=True)
    for y0, y1 in ((-3.9, -1.6), (-1.2, 1.2), (1.6, 3.9)): m.box((3.52, (y0 + y1) / 2, .5), (.36, y1 - y0, .3), 'GlowHot', bevel=0, mirror=True)
    for y in (-3.0, 3.0):
        m.cyl((2.85, y, .7), (2.5, y, 3.0), .34, .34, 'Obs3', 6, mirror=True)
        for i in range(2): a = A(2.85, y, .95) + A(-.35, 0, 2.3) * (.16 + .3 * i); m.cyl(a, a + unit(A(-.35, 0, 2.3)) * .4, .68, .68, 'Orange', 6, mirror=True)
        m.box((2.88, y, .85), (1.4, 1.7, .5), 'Obs3', bevel=0, taper=(.7, .7), mirror=True)
        # крылья над лыжами
        slab(m, [[(2.1 + (.4 + .09 * (k in (1, 2, 3))) * v, y + dy, z + (.2 if v == 0 else -.06 * v * v)) for v in range(4)] for k, (dy, z) in enumerate(((-2.0, 2.4), (-1.35, 3.3), (0, 3.75), (1.35, 3.3), (2.0, 2.4)))], .42, lambda i, j, s: ('Obs', 'Obs2')[(i + j) % 2] if s else 'Ember', mirror=True)
    # корпус: светящееся ядро и плиты
    Y = (-4.9, -3.4, -1.7, 0, 1.7, 3.4, 5.0); W = (1.75, 2.35, 2.3, 2.15, 2.35, 2.6, 2.1); H = (5.4, 5.3, 4.6, 4.3, 4.6, 5.0, 4.9); Lo = (2.4, 1.9, 1.75, 1.7, 1.75, 1.9, 2.5)
    sec = ((.88, 1.0), (1.12, .68), (1.0, .28), (.55, 0)); jit = lambda i, j: 0 if i in (0, 6) else .55 * (N(i, j) - .5)
    ring = lambda i: [A(W[i] * x, Y[i] + jit(i, j), Lo[i] + (H[i] - Lo[i]) * (z + (.1 * (N(j, i) - .5) if 0 < j < 3 else 0))) for j, (x, z) in enumerate(sec)]; G = [ring(i) for i in range(7)]
    slab(m, [[p * A(-1, 1, 1) for p in g] + g[::-1] for g in G], .5, lambda i, j, s: 'GlowHot' if s > 0 else 'Obs3')
    for i in range(6):
        for j in range(3): q = [G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]]; [plate(m, [p * A(sg, 1, 1) for p in q], (0, Y[i], 3.4), .34 + .14 * N(i, j + 7), .9, .74, (('Obs3', 'Obs'), ('Obs', 'Obs2'), ('Obs3', 'Obs2'))[int(N(i + 3, j) * 3)]) for sg in (1, -1)]
    m.box((0, 0, 2.3), (3.6, 9.4, .6), 'Obs3', bevel=0)
    for i in range(6): p, q = G[i][0], G[i + 1][0]; [plate(m, [(sg * (p[0] - .5), p[1], p[2] + .1), (sg * (q[0] - .5), q[1], q[2] + .1), (sg * (q[0] + .38), q[1], q[2] + .02), (sg * (p[0] + .38), p[1], p[2] + .02)], (0, (p[1] + q[1]) / 2, 3), .38, 1.0, .8, ('Obs3', ('Obs2', 'Obs')[i % 2])) for sg in (1, -1)]
    # бычья голова: лепится около нуля и ставится на шею с наклоном
    n0 = len(m.t); chunk(m, [(1.35, .3, 1.5), (1.75, .3, .1), (1.1, .3, -1.5), (1.1, -1.2, 1.8), (1.62, -1.75, 1.05), (.9, -2.3, 1.2), (1.45, -1.7, -.5), (.85, -1.9, -1.4), (.72, -3.1, .2)], lambda c, n: 'Obs2' if n[2] > .5 else 'Obs')
    chunk(m, [(.66, -2.5, .42), (1.0, -3.1, .1), (1.2, -3.8, -.3), (.8, -4.1, -.2), (1.25, -3.8, -1.05), (.8, -4.0, -1.5), (.95, -2.5, -1.5), (.5, -3.7, -1.75)], lambda c, n: 'Obs3' if n[1] < -.8 else 'Obs2')
    b = dict(bone='Body', mirror=True); m.badge('GlowHot', [[(-.34, -.05), (-.12, -.3), (.24, -.2), (.36, .14), (0, .26)]], (.68, -4.06, -.6), (.3, -1, .05), thick=.3, **b); m.badge('Glow', [[(-.62, -.3), (.2, -.38), (.66, .0), (.5, .3), (-.6, .06)]], (1.38, -2.2, .42), (.8, -1, .12), thick=.4, **b); m.badge('Obs3', [[(-.2, -.4), (.04, -.4), (.1, .2), (-.14, .18)]], (1.38, -2.2, .42), (.8, -1, .12), thick=.56, **b)
    m.lock([(.35, -2.75, .75), (1.2, -2.35, .98), (2.1, -1.2, 1.5)], .36, .42, (0, -.6, 1), ['Obs3'], 'Body', 'hard', n=3, w0=.9); m.badge('GlowHot', [[(-.26, .3), (0, -.95), (.26, .3), (0, .85)]], (0, -2.1, 1.32), (0, -.45, 1), thick=.24, bone='Body')
    H_ = rail(m, [(.8, -.5, 1.15), (2.2, -.5, 1.55), (3.2, -.65, 2.2), (3.55, -1.0, 3.15), (3.2, -1.5, 4.1)], lambda s: .8 * (1 - .86 * s ** 1.4), ['Bone', 'Orange'], 2, 6, mirror=True, tip=True, border=(.64,)); d = unit(H_(.2) - H_(.16)); m.cyl(H_(.16), H_(.16) + d * .5, .92, .88, 'Gold', 7, mirror=True)
    m.lock([(1.5, -.6, .7), (2.6, -.9, .7), (3.3, -1.3, -.2)], .58, .26, (0, -.7, .7), ['Obs', 'Ember'], 'Body', 'hard', n=3, w0=.7, border=.55)
    for x, y1, z1, y2, z2, c in ((0, -.2, 2.9, .9, 3.3, 'Orange'), (-.6, -.1, 2.6, .9, 2.75, 'Ember'), (.6, -.1, 2.6, .9, 2.75, 'Ember'), (-.3, -1.6, 2.45, -2.5, 1.75, 'Ember'), (.35, -1.5, 2.4, -2.3, 1.9, 'Orange'), (-.85, -1.4, 2.2, -2.0, 1.6, 'Orange'), (.9, -1.4, 2.2, -2.0, 1.6, 'Ember')): m.lock([(x * .8, -.5, 1.5), (x * 1.1, y1, z1), (x * 1.3, y2, z2)], .46, .34, (0, -.5 if y2 < 0 else .5, 1), [c], 'Body', 'mane', n=3, w0=.8, mirror=False)
    m.pipe(lambda s: A(.66 * math.sin(TAU * s), -3.98 - .12 * math.cos(TAU * s), -1.55 + .66 * math.cos(TAU * s)), lambda s: .18, ['Gold'], 'LampRing', 'hard', n=9, sides=5, tip=False); m.turn(n0, (9, 0, 0), (0, -4.0, 4.75), .95)
    # капот, руль, прибор
    chunk(m, [(1.75, -4.4, 5.3), (2.0, -3.0, 5.0), (1.75, -4.4, 3.6), (2.0, -3.0, 3.6), (1.0, -4.3, 6.0), (.9, -3.2, 5.7)], 'Obs'); m.cyl((0, -3.5, 5.3), (0, -2.85, 5.62), .72, .68, 'Gold', 9); m.cyl((0, -2.9, 5.6), (0, -2.76, 5.67), .5, .5, 'Glow', 9); m.beam((-.1, -2.72, 5.6), (.22, -2.7, 5.95), .12, .1, 'Ember', bevel=0)
    rail(m, [(.4, -3.3, 5.5), (1.2, -3.0, 6.0), (1.9, -2.5, 6.1), (2.5, -2.0, 5.95)], .17, 'Gold2', 1, 5, mirror=True); m.cyl((1.75, -2.62, 6.12), (2.6, -1.92, 5.92), .28, .28, 'Ember', 6, mirror=True)
    # сиденье и спинка
    pillow(m, (0, -.1, 3.55), (3.5, 3.3, 1.4), ['Obs3', 'Ember', 'Ember', 'Orange'], n=8); pillow(m, (0, 1.85, 4.9), (3.0, 2.8, .9), ['Obs3', 'Ember', 'Ember', 'Orange'], (82, 0, 0), n=8)
    # вулкан за сиденьем: по склонам течёт лава, кратер светится
    v = lambda r, z, k: [A(r * (1 + k * (-1) ** i) * math.cos(TAU * i / 10), 3.45 + .82 * r * (1 + k * (-1) ** i) * math.sin(TAU * i / 10), z + .8 * k * (-1) ** i) for i in range(10)]
    rings(m, [v(1.95, 4.3, 0), v(1.6, 5.3, .05), v(1.05, 6.5, .06), v(.86, 7.05, .1), v(.55, 6.75, 0), [A(0, 3.45, 6.9)]], lambda i, j: 'GlowHot' if i > 3 or (i == 3 and j % 2) or (j in (1, 6, 8) and i > 0) or (j == 6) else ('Obs2', 'Obs')[(i + j) % 2] if i < 3 else 'Ember', group='volcano', caps=(False, False))
    # топка с вентилятором
    chunk(m, [(1.6, 3.3, 5.0), (1.6, 3.3, 2.2), (1.75, 5.6, 4.6), (1.5, 5.7, 2.3), (1.1, 5.4, 5.3), (1.1, 3.6, 5.6)], 'Obs3'); o = A(0, 6.3, 3.6); b = dict(bone='SpinCore')
    m.lathe([(1.35, -.6), (1.75, -.45), (1.75, 0), (1.42, .12), (1.38, -.06)], ['Obs', 'Obs2', 'Obs', 'GlowHot'], (0, 6.0, 3.6), (-90, 0, 0), 12)
    for i in range(6): a = TAU * i / 6; e = lambda r, w: o + A(r * math.sin(a + w), 0, r * math.cos(a + w)); f = A(0, .16, 0); m.faces([e(.3, -.5) - f, e(1.3, -.02) - f, e(1.3, .5) + f, e(.3, .5) + f, e(.3, -.5) + f * .4, e(1.3, -.02) + f * .4, e(1.3, .5) + f * 2, e(.3, .5) + f * 2], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6)], 'Obs3', **b)
    m.cyl(o - A(0, .5, 0), o + A(0, .45, 0), .5, .36, 'Gold', 7, **b)
    for i in range(6): a = TAU * (i + .5) / 6; m.stone((1.58 * math.sin(a), 6.08, 3.6 + 1.58 * math.cos(a)), (.22, .18, .22), 'Gold', 3, 6, flat=-9)
    # четыре трубы мотора
    for P, r, node in (([(2.1, 1.7, 3.6), (2.85, 2.9, 4.2), (2.95, 4.6, 4.0), (2.85, 5.7, 4.2), (2.8, 6.1, 5.2)], .42, 'FlameL1'), ([(1.3, 3.4, 5.0), (1.75, 4.6, 5.0), (1.8, 5.5, 5.2), (1.75, 5.85, 6.2)], .42, 'FlameL2')):
        f = rail(m, P, r, 'Gold2', 2, 6, mirror=True); e = f(1.0); d = unit(f(1.0) - f(.96)); m.lathe([(r, -.35), (r * 1.25, 0), (r * 1.9, .5), (r * 1.4, .52)], ['Gold', 'Gold', 'GlowHot'], tuple(e), aim(d), 8, mirror=True)
        s = .6; d_ = unit(f(s + .02) - f(s - .02)); m.cyl(f(s) - d_ * .2, f(s) + d_ * .2, r * 1.42, r * 1.42, 'Gold', 7, mirror=True); tongues(m, e + d * .45, d + A(0, .1, 0), 2.3, .62, node, True)
    # хвост с огненной кисточкой
    tube(m, [(0, 5.2, 4.9), (0, 6.2, 5.0), (.45, 7.0, 5.7), (-.1, 6.9, 6.6), (0, 6.7, 7.1)], .24, 'Obs2', 7, 5, 'FlagTail'); m.cyl((0, 6.7, 6.95), (0, 6.72, 7.3), .46, .46, 'Gold', 7, bone='FlagTail'); tongues(m, (0, 6.7, 7.15), (0, .1, 1), 1.85, .6, 'FlagTail')
    m.seat = (0, -.1, 4.2)

def cap(m, at, R_, h, lean, top, rim, gill, glow=None, bone='Body', n=12, dots=7, seed=1, bell=.62, mirror=False, skip=(), swirl=False):
    """Шляпка гриба: at верх ножки, R_ радиус, h высота купола, lean наклон (x, y) в градусах. Снизу светящиеся пластинки через одну. swirl тёмные полосы винтом, как на раковине. dots пухлые крапины, glow цвет каждой третьей."""
    n0 = len(m.t); w = lambda j: 1 + .035 * math.sin(3 * TAU * j / n + seed); ring = lambda r, z, tw=0: [A(r * R_ * w(j) * math.cos(TAU * (j + tw) / n), r * R_ * w(j) * math.sin(TAU * (j + tw) / n), z * h) for j in range(n)]; T = ((.97, .16, 0), (.8, bell, 1), (.46, .92, 2.2)) if not swirl else ((.97, .16, 0), (.86, .5, .8), (.68, .76, 1.8), (.4, .95, 3.2))
    rings(m, [ring(.3, .1), ring(.93, -.1), ring(1.0, -.02)] + [ring(*t) for t in T] + [[A(0, 0, h)]], lambda i, j: (gill if j % 2 else rim) if i == 0 else rim if i < 3 or (swirl and j % 4 == 0) else top, bone, 'cap', (True, False))
    f = lambda t: (float(np.interp(t, [0, .46, .8, .97, 1], [1, .92, bell, .16, -.02])))
    for i in (i for i in range(dots) if i not in skip):
        a = 2.4 * i + seed; r = (.06, .5, .72, .55, .76, .6, .7, .86, .84)[i % 9]; c = A(r * R_ * math.cos(a), r * R_ * math.sin(a), f(r) * h); e = .04; g = (f(r + e) - f(r - e)) * h / (2 * e * R_); q = unit(A(-g * math.cos(a), -g * math.sin(a), 1)); u = unit(np.cross(q, A(.2, .3, 1) if abs(q[2]) < .9 else A(1, 0, 0))); v = np.cross(q, u); k = R_ * (.2, .15, .11)[i % 3] * (1.25 if i == 0 else 1)
        ring = lambda o, k: [o + (u * math.cos(TAU * j / 5) + v * math.sin(TAU * j / 5)) * k for j in range(5)]; rings(m, [ring(c - q * .08, k), ring(c + q * k * .45, k * .62)], glow if glow and i % 3 == 1 else 'Cream', bone, 'dots', (False, True))
    m.turn(n0, (lean[0], lean[1], 0), at)
    if mirror: m.t += [[t[0], (t[1] * A(-1, 1, 1))[[0, 2, 1]], [{side(bone, True): 1.0}] * 3, t[3]] for t in m.t[n0:]]

def shelf(m, at, d, r, cols, tilt=12, n=7):
    """Гриб-трутовик полочкой: полукруг с полосами, растёт от точки at наружу вдоль d. cols: от корня к светлому краю."""
    d = unit(A(d[0], d[1], 0)); s = A(-d[1], d[0], 0); o = A(*at); k = math.tan(math.radians(tilt)); P = lambda q, a, z: o + (d * math.sin(a) + s * math.cos(a)) * r * q + A(0, 0, z + q * r * k * math.sin(a)); T = [math.pi * i / n for i in range(n + 1)]; g = [(0, .3), (.45, .3), (.78, .22), (1.0, .02), (.6, -.2), (0, -.32)]
    for (q0, z0), (q1, z1), c in zip(g, g[1:], cols):
        for a, b in zip(T, T[1:]):
            Q = [P(q0, a, z0 * r), P(q1, a, z1 * r), P(q1, b, z1 * r), P(q0, b, z0 * r)]; Q = Q[1:] if q0 == 0 else Q[:3] if q1 == 0 else Q
            if q0 == 0: Q = [P(0, 0, z0 * r)] + [P(q1, a, z1 * r), P(q1, b, z1 * r)]
            for i in range(1, len(Q) - 1): t = np.array([Q[0], Q[i], Q[i + 1]]); nn = np.cross(t[1] - t[0], t[2] - t[0]); w = t.mean(0) - (o + d * r * .4); m.t.append([c, t if nn @ (w + A(0, 0, .5 * r * (1 if z0 + z1 > .1 else -1))) > 0 else t[[0, 2, 1]], [{'Body': 1.0}] * 3, 'shelf'])

@K.prop(nodes={'LampDoor': (1.75, 6.9, 5.1), 'LampL': (.6, -6.0, 5.4), 'LampR': (-.6, -6.0, 5.4), 'SpinMill': (-1.95, 7.5, 3.85)})
def sled_shroom(m):
    """Улитка везёт грибной дом: вместо раковины на корме стоит толстая белая ножка с дверью и окошками под огромной лиловой шляпкой, рядом выросли два домика поменьше.
    Нос: добродушная морда, глаза на стебельках качаются. По бортам полки грибов-трутовиков и волна улиткиной подошвы, полозья это толстые корни с мхом. Силуэт: рожки с глазами, большая шляпка, две малых."""
    # полозья-корни
    P = [(2.8, 6.9, 2.6), (2.8, 6.6, 1.4), (2.8, 5.7, .8), (2.8, 4.3, .61), (2.8, -3.8, .61), (2.8, -5.4, .85), (2.8, -6.7, 1.9), (2.8, -7.2, 3.2), (2.75, -6.9, 4.3), (2.7, -6.2, 4.7)]
    rail(m, P, lambda s: .56 * min(1, .5 + 4 * s) * (1 - .5 * max(0, s - .7) / .3), 'Root', 2, 6, mirror=True, tip=True)
    for y, z, r, k in ((-5.9, 1.55, -42, .7), (-.9, 1.0, 0, 1.0), (2.3, 1.0, 0, .85)): m.stone((2.8, y, z), (.5, k, .28), 'Moss', 90 + int(k * 10), 12, rot=(r, 0, 0), flat=-.3, mirror=True)
    for y, k in ((-2.8, -.7), (.6, .3), (3.8, .7)): tube(m, [(1.5, y, 2.3), (2.4, y + k * .3, 2.0), (2.85, y + k, 1.2), (2.8, y + k * 1.6, .5)], lambda s: .55 - .2 * s, 'Root2', 3, 5, mirror=True)
    # корпус: тело улитки
    w = lambda y: 2.55 * (1 - (abs(y - .4) / 6.1) ** 2.6) ** .6; lo = lambda y: 1.9 + .035 * y * y; hi = lambda y: 4.1 + .032 * y * y; sec = ((1.0, 1.0), (1.06, .62), (.86, .22), (0, 0)); Y = np.linspace(-4.7, 5.4, 8)
    G = [[A(-x * w(y), y, lo(y) + (hi(y) - lo(y)) * z) for x, z in sec] + [A(x * w(y), y, lo(y) + (hi(y) - lo(y)) * z) for x, z in sec[-2::-1]] for y in Y]; slab(m, G, .5, lambda i, j, s: ('Turq' if j in (0, 5) else 'Turq2') if s > 0 else 'Root')
    q = G[-1]; m.faces([p + A(0, o, 0) for o in (-.1, .3) for p in q], [tuple(range(7)), tuple(range(7, 14))] + [(j, (j + 1) % 7, 7 + (j + 1) % 7, 7 + j) for j in range(7)], 'Turq')
    slab(m, [[(w(y) * .86, y, lo(y) + .6), (w(y) + .62 - .16 * math.cos(i * TAU / 5), y, lo(y) + .02 + .24 * math.cos(i * TAU / 5))] for i, y in enumerate(np.linspace(-4.9, 5.5, 21))], .34, 'Mint', group='foot', mirror=True)
    for i, y in enumerate((-3.35, -1.55, .3, 2.15)):
        for sg in (1, -1): shelf(m, (sg * w(y) * .98, y, lo(y) + (hi(y) - lo(y)) * (.66 if i % 2 else .54)), (sg, .05 * y), 1.12 + .14 * (i % 2), (('Cap', 'Cream', 'Cap2', 'Bone', 'Cap2'), ('Pink2', 'Pink', 'Cream', 'Bone', 'Cap2'))[i % 2], n=5)
    tube(m, [g_[6] + A(0, 0, .1) for g_ in G], .4, 'Moss', 9, 5, mirror=True, wave=.12)
    # голова: шея, щёки, глаза на стебельках
    b = m.blob(lambda b: b.limb('Body', (0, -5.3, 3.1), (0, -5.7, 3.7), 1.58, 1.42, k=.5).limb('Body', (0, -5.5, 3.6), (0, -5.95, 4.7), 1.4, 1.2, k=.5).ball('Body', (.55, -6.5, 4.35), (.72, .62, .6), k=.4), 'Turq', (-2, -7.6, 1), (2.2, -2.8, 6.4), .17, 230, 'snail'); m.decal('Mint', (0, -7, 3.9), (0, -1, -.1), [(-1.25, .1), (-.9, .55), (.9, .55), (1.25, .1), (.9, -2.4), (-.9, -2.4)], 'snail', both=False)
    m.box((0, -3.95, 3.75), (3.8, .8, 2.1), 'Moss', bevel=.16); on = lambda x, z: skin(b, (x, -5.6, z), (0, -1, 0))[0]
    for x0, z0, x1, z1 in ((0, 3.86, .5, 3.95), (.5, 3.95, .98, 4.3)): m.beam(on(x0, z0), on(x1, z1), (.24), .18, 'Lapis2', up=(0, -1, 0), bevel=0, mirror=True)
    p = on(.95, 4.72); m.cyl(p - A(.1, -.2, 0), p + A(.06, -.1, .02), .34, .3, 'Pink', 7, mirror=True)
    o = dict(bone='LampL', mirror=True); tube(m, [(.55, -5.85, 5.3), (.75, -6.1, 6.2), (1.1, -6.45, 7.05)], lambda s: .4 - .12 * s, 'Turq', 4, 6, **o); e = A(1.15, -6.5, 7.45); m.lathe([(0, -.72), (.52, -.5), (.72, 0), (.52, .5), (0, .72)], ['Turq', 'Turq', 'Cream', 'Cream'], tuple(e), (90, 0, 7), 8, **o)
    d = unit(A(.12, -1, -.02)); m.cyl(e + d * .5, e + d * .74, .46, .42, 'GlowTeal', 8, **o); m.cyl(e + d * .7, e + d * .82, .27, .22, 'Lapis2', 7, **o); m.lock([e + A(-.72, .1, .3), e + A(0, -.5, .86), e + A(.74, .15, .36)], .42, .2, (0, -.2, 1), ['Turq2'], 'LampL', 'lid', n=4, prof=lambda s: .4 + .6 * math.sin(math.pi * min(.99, s + .08)))
    tube(m, [(.9, -6.5, 4.0), (1.35, -7.1, 3.75), (1.55, -7.5, 4.05)], lambda s: .24 - .06 * s, 'Turq', 4, 5, mirror=True); m.stone((1.57, -7.52, 4.15), (.26, .26, .26), 'Mint', 3, 9, flat=-9, mirror=True)
    # сиденье из мха
    m.stone((0, -.1, 3.2), (1.9, 2.0, 1.05), 'Moss', 5, 24, flat=-.5); chunk(m, [(2.0, -4.0, 3.2), (2.2, 3.5, 3.2), (1.5, -4.0, 2.4), (1.5, 3.5, 2.4)], 'Moss')
    # дом: ножка, юбка, шляпка
    n0 = len(m.t); m.lathe([(2.05, 0), (1.9, 1.0), (1.5, 2.6), (1.6, 4.3)], ['Bone', 'Cream', 'Cream'], sides=12, group='stem')
    rings(m, [[A(r * (1 + .1 * (j % 2) * (i == 1)) * math.cos(TAU * j / 16), r * (1 + .1 * (j % 2) * (i == 1)) * math.sin(TAU * j / 16), z - .22 * (j % 2) * (i == 1)) for j in range(16)] for i, (r, z) in enumerate(((1.5, 3.7), (2.25, 3.0), (1.5, 3.2)))], lambda i, j: ('Cream', 'Bone')[i], group='skirt', caps=(False, False)); m.turn(n0, (-5, 0, 0), (0, 4.4, 2.3))
    cap(m, (0, 4.7, 6.05), 3.55, 2.5, (-9, 0), 'Cap', 'Cap2', 'GlowTeal', n=16, dots=12, seed=.6, skip=(0, 1, 3, 6, 11), swirl=True)
    # дверь, окошки
    dr = [(-.72, 0), (.72, 0), (.78, 1.1), (.5, 1.75), (0, 2.0), (-.5, 1.75), (-.78, 1.1)]; b = dict(up=(0, 0, 1), bone='Body')
    m.badge('Root2', [[(x * 1.28, z * 1.12 - .1) for x, z in dr]], (0, 6.42, 2.75), (0, 1, -.08), thick=.5, **b); m.badge('Ginger', [dr], (0, 6.5, 2.75), (0, 1, -.08), thick=.6, **b); m.badge('GlowHot', [[(.34 * math.cos(TAU * i / 7), 1.3 + .34 * math.sin(TAU * i / 7)) for i in range(7)]], (0, 6.55, 2.75), (0, 1, -.08), thick=.66, **b); m.stone((-.45, 6.85, 3.45), (.15, .15, .15), 'Gold', 2, 8, flat=-9)
    for a, z, k in ((62, 4.0, .55), (-62, 4.0, .55), (118, 4.4, .5), (-118, 4.4, .5)):
        t = math.radians(a); n = A(math.sin(t), math.cos(t), -.1); o = A(0, 4.42 + .09 * (z - 2.3), z) + unit(n * A(1, 1, 0)) * 1.62; c = [(math.cos(TAU * i / 7), math.sin(TAU * i / 7)) for i in range(7)]; m.badge('Root2', [[(x * k * 1.35, y * k * 1.35) for x, y in c]], o, n, thick=.4, **b); m.badge('Glow', [[(x * k, y * k) for x, y in c]], o, n, thick=.56, **b); m.badge('Root2', [[(-.08, -k), (.08, -k), (.08, k), (-.08, k)], [(-k, -.08), (k, -.08), (k, .08), (-k, .08)]][:2 if z < 4.2 else 1], o, n, thick=.66, **b)
    # крыльцо-полочки и фонарь у двери
    shelf(m, (0, 6.0, 2.35), (0, 1), 1.5, ('Moss', 'Moss', 'Cream', 'Bone', 'Cap2'), 4, 6)
    tube(m, [(1.2, 5.9, 4.9), (1.6, 6.6, 5.5), (1.75, 6.95, 5.35)], .16, 'Root', 4, 5); m.lathe([(0, .1), (.5, -.25), (.42, -.35)], ['Cap'], (1.75, 6.95, 5.2), sides=6, bone='LampDoor'); m.lathe([(.3, -1.0), (.44, -.7), (.34, -.3)], ['Glow'], (1.75, 6.95, 5.2), sides=6, bone='LampDoor')
    # малые домики
    for x, y, z0, z, r, h, l in ((-2.35, 5.3, 3.0, 5.0, 1.35, 1.25, (-12, -14)), (2.45, 4.9, 3.0, 4.2, 1.1, 1.0, (-8, 16))):
        tube(m, [(x * .6, y - .4, z0 - .3), (x * .95, y, z0 + .5), (x, y, z + .1)], lambda s, r=r: r * (.52 - .12 * s), 'Cream', 4, 7); cap(m, (x, y, z), r, h, l, 'Pink', 'Pink2', 'GlowTeal', n=10, dots=5, seed=x); m.badge('Glow', [[(.24 * math.cos(TAU * i / 6), .24 * math.sin(TAU * i / 6)) for i in range(6)]], (x, y + r * .43, (z0 + z) / 2 + .3), (0, 1, 0), thick=.3, **b)
    # подушка-спинка и вертушка у двери
    pillow(m, (0, 2.35, 4.85), (2.7, 2.6, .9), ['Pink2', 'Pink', 'Pink', 'Cream'], (80, 0, 0), n=8)
    tube(m, [(-1.3, 6.2, 2.4), (-1.85, 7.0, 2.6), (-1.95, 7.15, 3.95)], .15, 'Root', 4, 5); o = A(-1.95, 7.5, 3.85); b = dict(bone='SpinMill')
    for i in range(5): a = TAU * i / 5; e = A(math.sin(a), 0, math.cos(a)); v = A(math.cos(a), 0, -math.sin(a)); m.lock([o + e * .1, o + e * .55 + v * .35, o + e * 1.05 + v * .1], .36, .12, (0, 1, .1), [('Gold', 'Pink', 'Mint', 'Gold', 'Pink')[i]], 'SpinMill', 'petal', n=2, w0=.5, peak=.5, mirror=False)
    m.cyl(o - A(0, .4, 0), o + A(0, .24, 0), .26, .2, 'Red', 6, **b)
    # слуховое окно на шляпке и труба
    n0 = len(m.t); chunk(m, [(.62, 0, -.5), (.62, 0, .45), (0, 0, 1.0), (.62, -1.3, -.5), (.62, -1.3, .45), (0, -1.3, 1.0)], 'Cream'); m.faces([(-.95, .3, .35), (0, .3, 1.35), (.95, .3, .35), (-.95, -1.5, .35), (0, -1.5, 1.35), (.95, -1.5, .35), (-.8, .3, .1), (0, .3, .98), (.8, .3, .1), (-.8, -1.5, .1), (0, -1.5, .98), (.8, -1.5, .1)], [(0, 1, 4, 3), (1, 2, 5, 4), (0, 1, 7, 6), (1, 2, 8, 7), (0, 3, 9, 6), (2, 5, 11, 8)], 'Ginger')
    m.cyl((0, -.1, .15), (0, .12, .15), .46, .46, 'Glow', 8); m.badge('Root2', [[(-.06, -.46), (.06, -.46), (.06, .46), (-.06, .46)], [(-.46, -.06), (.46, -.06), (.46, .06), (-.46, .06)]], (0, .12, .15), (0, 1, 0), thick=.1, bone='Body'); m.turn(n0, (-6, 0, 0), (0, 7.45, 7.1))
    m.cyl((-1.65, 5.2, 7.7), (-1.75, 5.3, 8.75), .44, .38, 'Root', 7); m.cyl((-1.75, 5.3, 8.65), (-1.77, 5.32, 8.95), .56, .54, 'Turq', 7)
    # фонарики-грибы на носах полозьев
    cap(m, (2.7, -6.05, 4.75), .95, .85, (-26, 14), 'Pink', 'Pink2', 'Glow', n=9, dots=4, seed=2, mirror=True); m.lathe([(.3, -.6), (.26, .15)], ['Cream'], (2.7, -6.1, 4.75), (-20, 8, 0), 6, mirror=True)
    m.seat = (0, -.1, 4.0)

K.done()
