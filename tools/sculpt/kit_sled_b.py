"""Сани 5–8: солнечная ладья, пряничные сани, лавовый бык-вездеход, грибной дом. Одна главная мысль на сани, корма не беднее носа: игрок почти всё время видит её.
Перед в -Y, полозья на полу. Узлы: Flag… качается вокруг вертикали, Lamp… вперёд-назад и вбок, Spin… крутится вокруг продольной оси Y, Flame… дрожит. m.seat: где сидит ездок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane
from scipy.spatial import ConvexHull

K = Kit('sled_b', {'Gold': '#FFC531', 'Gold2': '#DE8E28', 'Cream': '#FFF6E4', 'Dark': '#4B2B3A', 'Turq': '#22C9BE', 'Turq2': '#0F8794', 'Lapis': '#2F5BDB', 'Lapis2': '#22348A', 'Red': '#EE3647', 'Pink': '#FF7ABF', 'Pink2': '#D8398F',
    'Ginger': '#CC7D3C', 'Ginger2': '#9C5430', 'Waffle': '#FFCE70', 'Choc': '#6E3B30', 'Mint': '#7BEFD0', 'Sky': '#58B9FF', 'Vio': '#A06BF8', 'Obs': '#4A3F60', 'Obs2': '#6C5F88', 'Obs3': '#2E263D', 'Ember': '#DB411F', 'Orange': '#FF8A2A', 'Bone': '#F1D9AE',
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
    """Толстый гнутый лист по сетке точек G[i][j]: борт, одеяло, листок, парус. t: толщина или функция(i, j). color: имя или функция(i, j, сторона): 1 лицо (по du x dv), -1 изнанка, 0 торец."""
    G = np.array(G, float); nu, nv = G.shape[0] - 1, G.shape[1] - 1; N = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)); L = np.linalg.norm(N, axis=2)
    for i, j in zip(*np.where(L < 1e-6)): N[i, j] = N[min(max(i, 1), nu - 1), min(max(j, 1), nv - 1)]
    N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[:, :, None]; T = np.array([[t(i, j) if callable(t) else t for j in range(nv + 1)] for i in range(nu + 1)])[:, :, None]; a, b = G + N * T / 2, G - N * T / 2; c = color if callable(color) else (lambda *_: color); Q = []
    for i in range(nu):
        for j in range(nv): q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; Q += [(c(i, j, 1), [a[x] for x in q]), (c(i, j, -1), [b[x] for x in q[::-1]])]
    for i in range(nu): Q += [(c(i, 0, 0), [a[i, 0], b[i, 0], b[i + 1, 0], a[i + 1, 0]]), (c(i, nv - 1, 0), [a[i + 1, nv], b[i + 1, nv], b[i, nv], a[i, nv]])]
    for j in range(nv): Q += [(c(0, j, 0), [a[0, j + 1], b[0, j + 1], b[0, j], a[0, j]]), (c(nu - 1, j, 0), [a[nu, j], b[nu, j], b[nu, j + 1], a[nu, j + 1]])]
    for s in ((1, -1) if mirror else (1,)):
        for col, q in Q:
            for tri in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
                P = np.array(tri) * A(s, 1, 1); m.t.append([col, P if s > 0 else P[[0, 2, 1]], [{side(bone, s < 0): 1.0}] * 3, group])

def pillow(m, at, size, color, rot=(0, 0, 0), bone='Body', n=12, e=.55):
    """Пухлая подушка: стопка скруглённых прямоугольников с выпуклым верхом."""
    R = rotm(*rot); x, y, z = (v / 2 for v in size); f = lambda v: math.copysign(abs(v) ** e, v); G = []
    for k, h in ((.8, -1), (1, -.45), (1, .25), (.84, .8), (.45, 1.05)): G.append([R @ A(x * k * f(math.cos(2 * math.pi * (j + .5) / n)), y * k * f(math.sin(2 * math.pi * (j + .5) / n)), z * h) + A(*at) for j in range(n)])
    m.loft(G, color if isinstance(color, list) else [color], [{bone: 1.0}] * 5, 'soft', mirror=False)

def star(m, at, R, r, n, d, colors, bone='Body', n0=None, up=(0, 0, 1), face=(0, 1, 0), spin=0.0, mirror=False):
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

@K.prop(nodes={'SpinSun': (0, 4.3, 6.05), 'LampL': (2.75, 6.75, 3.2), 'LampR': (-2.75, 6.75, 3.2), 'FlagBow': (0, -6.0, 5.6)})
def sled_sun(m):
    """Солнечная ладья: лодка-полумесяц из золотого тростника, по борту бахрома из капель бирюзы, на носу глаза Ра и высокий стебель с раскрытым лотосом.
    Корма: крылатый скарабей держит над головой солнце, лучи солнца вращаются. Силуэт: полумесяц, цветок спереди, диск с лучами и размах крыльев сзади."""
    # полозья: бирюзовые, золотая подошва, завитки
    P = [(2.75, 6.7, 2.9), (2.75, 6.65, 1.7), (2.75, 5.9, .8), (2.75, 4.6, .56), (2.75, -3.6, .56), (2.75, -5.0, .8)] + volute((-5.4, 2.4), 1.65, -50, 190, .8, 4, 2.75)
    f = rail(m, P, lambda s: .56 * (1 - .3 * max(0, s - .7) / .3), 'Turq', 2, 6, mirror=True); e = A(*P[-1]); m.cyl(e - A(.5, 0, 0), e + A(.5, 0, 0), .66, .66, 'Gold', 8, mirror=True); m.cyl(e, e + A(.62, 0, 0), .32, .26, 'Red', 6, mirror=True)
    m.box((2.75, .1, .18), (1.5, 8.8, .36), 'Gold', bevel=.12, mirror=True); d = unit(f(.74) - f(.72)); m.cyl(f(.73) - d * .25, f(.73) + d * .25, .68, .68, 'Gold', 7, mirror=True)
    for y, k in ((-2.7, -.5), (.3, 0), (3.3, .5)): a, b = A(2.75, y + k, .8), A(2.0, y + k * .2, 2.4); m.lathe([(.56, 0), (.4, .95), (.84, 1.8)], ['Gold2', 'Lapis'], tuple(a), aim(b - a), 6, mirror=True)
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
    m.box((0, .3, 3.3), (3.7, 3.4, .9), 'Gold', bevel=.16); pillow(m, (0, .2, 4.0), (3.5, 3.2, 1.0), ['Red', 'Red', 'Red', 'Pink'], n=10)
    sh = [(-1.6, 3.3), (1.6, 3.3), (1.95, 4.9), (1.5, 5.9), (0, 6.35), (-1.5, 5.9), (-1.95, 4.9)]; B = lambda o: [(x, 1.85 + .16 * (z - 3.3) + o, z) for x, z in sh]
    m.faces(B(0) + B(.5), [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)], lambda c, n: 'Lapis' if n[1] < -.5 else 'Gold2'); tube(m, [(x * 1.04, 2.1 + .16 * (z - 3.3), z) for x, z in sh[1:] + sh[:1]], .34, 'Gold', 9, 5)
    for i, a in enumerate((-50, 0, 50)): a = math.radians(a); feather(m, (0, 1.85, 4.0), (math.sin(a), .16 * math.cos(a), math.cos(a)), 1.9 - .2 * abs(i - 1), .6, ('Turq', 'Cream'), (0, -1, .16), mirror=False, group='fan', tip=False)
    m.stone((0, 1.75, 4.15), (.42, .3, .42), 'Gold', 3, 10, flat=-9)
    for i, (l, c) in enumerate(((2.8, 'Lapis'), (2.1, 'Turq'))): m.lock([(1.95, 1.9, 4.45 + .42 * i), (2.1, .6, 4.8 + .4 * i), (1.9, 1.9 - l, 4.4 + .4 * i)], .36, .24, (1, 0, .4), [c, 'Gold'], 'Body', 'arm', n=3, w0=.9, border=.7)
    # солнце
    o = A(0, 4.3, 6.05); b = dict(bone='SpinSun'); star(m, o, 3.0, 1.75, 12, .5, ('Glow', 'Gold'), **b); star(m, o, 2.5, 1.6, 12, .64, ('Orange', 'Red'), spin=math.pi / 12, **b)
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
        for i in range(n): t = i / (n - 1); a = math.radians(a0 + (a1 - a0) * t); feather(m, (.8 + .1 * t, y, 4.35 - .7 * t), (math.sin(a), .06, math.cos(a)), min(l0 + (l1 - l0) * t, 2.95 / max(.3, math.sin(a))), w_, (c, c1), tip=r == 0)
    # нос: стебель, перевязи, лотос, глаз Ра
    P = [(0, -4.6, 4.5), (0, -5.5, 4.75), (0, -6.15, 5.7), (0, -6.3, 7.0)]; f = spline(P); R = lambda s: 1.02 - .56 * s; tube(m, P, R, 'Turq2', 6, 7)
    for s, c in ((.38, 'Gold'), (.5, 'Red'), (.62, 'Gold')): d = unit(f(s + .02) - f(s - .02)); r = R(s) + .13; m.cyl(f(s) - d * .17, f(s) + d * .17, r, r, c, 7)
    lotus(m, f(1.0), (0, -.42, 1), 1.32)
    o = (w(-4.1) * 1.07 + .3, -4.0, 4.35); nn = (1, -.62, -.05); b = dict(bone='Body', mirror=True)
    m.badge('Lapis2', [[(-1.0, .02), (-.4, .58), (.4, .58), (1.05, .05), (.4, -.45), (-.4, -.45)], [(-.2, -.4), (.15, -.4), (-.1, -1.0), (-.4, -1.0)], [(.4, -.35), (.7, -.2), (1.2, -.7), (.95, -.9)]], o, nn, thick=.3, **b); m.badge('Cream', [[(-.75, .03), (-.3, .38), (.35, .38), (.75, .05), (.3, -.26), (-.3, -.26)]], o, nn, thick=.46, **b); m.badge('Lapis2', [[(.33 * math.cos(t), .06 + .33 * math.sin(t)) for t in np.arange(6) * TAU / 6]], o, nn, thick=.62, **b)
    # лотосы-фонари на хвостах полозьев
    lotus(m, (2.75, 6.7, 3.1), (.12, .2, 1), .9, 'LampL', True, ((5, 54, 1.0, 'Turq2', 'Turq'), (6, 26, 1.1, 'Pink2', 'Pink')), n=2, base=False)
    # лента на стебле
    for s, (z, l, c) in enumerate(((5.85, 2.6, 'Red'), (5.5, 2.0, 'Turq'))): slab(m, [[(.35 * math.sin(i * 1.3 + s) * i / 4, -5.6 + l * i / 4, z - .1 * i + v + .12 * math.sin(i * 1.6 + s)) for v in (-.3, .3)] for i in range(5)], .16, c, 'FlagBow', 'ribbon')
    m.seat = (0, .2, 4.5)

K.done()
