"""Сани 9–12: комета, трон йети, лебедь северного сияния, драккар. Самые дорогие: каждые это одно большое существо или явление, корма не беднее носа.
Перед в -Y, полозья на полу. Узлы: Flag… качается вокруг вертикали, Lamp… вперёд-назад и вбок, Spin… крутится вокруг продольной оси Y, Flame… дрожит. m.seat: где сидит ездок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('sled_c', {'Gold': '#FFC23A', 'Gold2': '#D98A1F', 'Snow': '#F6FAFF', 'Ink': '#262347', 'Night': '#2F3596', 'Night2': '#5560D6', 'Rock': '#40395C', 'Rock2': '#6A6190', 'Sun': '#FFD94A', 'Hot': '#FF8630', 'Mag': '#F2458F', 'Vio': '#8C50EA', 'Sky': '#4DB6FF',
    'Fur': '#EEF4FF', 'Fur2': '#BCD0F6', 'Fur3': '#8CA5E2', 'Skin': '#4656AE', 'Skin2': '#7389E0', 'Ice': '#8ADFFF', 'Ice2': '#3D9FE6', 'IceW': '#DDF5FF', 'Tusk': '#FFF0D0', 'Tusk2': '#DDBB8E', 'Teal': '#17A596', 'Teal2': '#0C6478', 'Lime': '#A6E65A', 'Wood': '#A5602F', 'Wood2': '#CE8A48', 'Dark': '#583024',
    'GlowHot': '#FFCB52', 'GlowIce': '#7DF3FF', 'GlowAur': '#7BFFB4'})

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

def pawmark(m, at, n, k, color, thick=.3, up=(0, 0, 1), bone='Body', sides=7):
    """Выпуклый знак лапы: подушка и четыре пальца."""
    ov = lambda x, z, a, b: [((x + a * math.cos(2 * math.pi * i / sides)) * k, (z + b * math.sin(2 * math.pi * i / sides)) * k) for i in range(sides)]
    m.badge(color, [ov(0, -.35, .56, .48), ov(-.74, .2, .22, .3), ov(-.28, .68, .23, .32), ov(.28, .68, .23, .32), ov(.74, .2, .22, .3)], at, n, up=up, thick=thick, bone=bone)

def star(m, at, R, r, n, d, colors, bone='Body', n0=None, up=(0, 0, 1), face=(0, 1, 0), spin=0.0, mirror=False):
    """Гранёная звезда лицом к face: R лучи, r впадины, n лучей, d полутолщина. colors: светлая и тёмная грань луча."""
    N = unit(A(*face)); X = unit(np.cross(A(*up), N)); U = np.cross(N, X); o = A(*at); P = [o + (X * math.sin(a) + U * math.cos(a)) * (R if k % 2 == 0 else r) for k, a in ((k, math.pi * k / n + spin) for k in range(2 * n))]
    for sg in (1, -1):
        for k in range(2 * n): q = np.array([o + N * d * sg, P[k], P[(k + 1) % (2 * n)]]); q = q if np.cross(q[1] - q[0], q[2] - q[0]) @ N * sg > 0 else q[[0, 2, 1]]; m.t += [[colors[k % 2], q * A(s, 1, 1) if s > 0 else (q * A(-1, 1, 1))[[0, 2, 1]], [{side(bone, s < 0): 1.0}] * 3, 'star'] for s in ((1, -1) if mirror else (1,))]

def band(m, pts, wide, w, t, color, n=10, nv=3, bone='Body', mirror=False, cup=0.0, group='ribbon'):
    """Лента через точки pts: wide направление ширины (вектор или функция доли), w полуширина (число или функция), cup прогиб поперёк. color: функция(i, j, сторона) или имя."""
    c = spline(pts); W = wide if callable(wide) else (lambda s: A(*wide)); f = w if callable(w) else (lambda s: w); G = []
    for i in range(n + 1): s = i / n; d = unit(c(min(1, s + .01)) - c(max(0, s - .01))); x = W(s); x = unit(x - d * (x @ d)); u = np.cross(x, d); G.append([c(s) + x * f(s) * v + u * cup * f(s) * (1 - v * v) for v in np.linspace(-1, 1, nv + 1)])
    slab(m, G, t, color, bone, group, mirror); return G

def aim(q):
    """Углы rot, при которых местная ось Z смотрит вдоль q."""
    q = unit(A(*q)); return (0, math.degrees(math.atan2(math.hypot(q[0], q[1]), q[2])), math.degrees(math.atan2(q[1], q[0])))

def crust(m, at, r, n, h, gap, colors, keep=lambda q: True, seed=1, bone='Body', group='rock'):
    """Растрескавшаяся корка на шаре: n плит Вороного, ужатых в gap(направление) раз, между ними видно ядро. colors: низ, бок, верх."""
    from scipy.spatial import SphericalVoronoi
    P = np.random.default_rng(seed).normal(size=(n, 3)); P /= np.linalg.norm(P, axis=1)[:, None]
    for _ in range(4): F = P[:, None] - P[None]; D = np.maximum((F ** 2).sum(2), .01); P = P + (F / D[:, :, None] ** 1.5).sum(1) * .03; P /= np.linalg.norm(P, axis=1)[:, None]
    sv = SphericalVoronoi(P); sv.sort_vertices_of_regions(); o = A(*at); g = np.random.default_rng(seed + 9)
    for q, reg in zip(P, sv.regions):
        if not keep(q): continue
        k = gap(q); V = [sv.vertices[i] for i in reg]; ring = lambda f, e: [o + unit(q + (v - q) * f) * e * (1 + .05 * g.uniform(-1, 1)) for v in V]; m.loft([ring(k, r * .94), ring(k, r + h * .5), ring(k * .72, r + h)], list(colors), [{bone: 1.0}] * 3, group, mirror=False)

noise = lambda i, j: math.sin(i * 12.9898 + j * 78.233) * 43758.5453 % 1

@K.prop(nodes={'FlagA': (0, 4.4, 5.2), 'FlagL': (1.8, 4.0, 4.6), 'FlagR': (-1.8, 4.0, 4.6), 'SpinRing': (0, 3.5, 4.9), 'FlameCore': (0, 5.3, 4.1)})
def sled_comet(m):
    """Комета: нос это раскалённый болид, камень на нём лопнул и светится, пламя обтекает корпус рядами от жёлтого к фиолетовому. Корпус цвета ночи в звёздах.
    Корма: горящее ядро-звезда, из него вверх и назад летят три длинные ленты хвоста, вокруг всего крутится кольцо планеты с тремя лунами. Силуэт: шар, кольцо, три летящие ленты."""
    N = noise
    # полозья: две гладкие стрелы ночи с золотой подошвой
    tube(m, [(2.55, 7.0, 2.7), (2.6, 6.6, 1.5), (2.6, 5.2, .68), (2.6, 2.6, .55), (2.6, -2.4, .55), (2.6, -4.8, .75), (2.6, -6.7, 1.7), (2.65, -7.5, 3.2), (2.75, -7.0, 4.7), (2.85, -6.0, 5.0)], lambda s: .55 * min(1, .4 + 5 * s) * (1 - .4 * max(0, s - .7) / .3), 'Night2', 18, 6, mirror=True); m.stone((2.87, -5.85, 5.0), (.52, .52, .52), 'Sun', 5, 16, flat=-9, mirror=True); m.stone((2.55, 7.05, 2.85), (.45, .45, .45), 'Sun', 6, 14, flat=-9, mirror=True); m.box((2.6, .1, .2), (1.35, 7.8, .4), 'Gold', bevel=.12, mirror=True)
    for y, k in ((-2.2, .9), (1.5, .9)): m.faces([(1.6, y - .8, 2.4), (1.6, y + .9, 2.4), (2.6, y + .4 + k, .8), (2.6, y - .7 + k, .8), (2.1, y - .8, 2.6), (2.1, y + .9, 2.6), (3.0, y + .4 + k, .8), (3.0, y - .7 + k, .8)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 'Vio', mirror=True)
    # корпус-капля
    e = lambda y: 1 - (abs(y + .6) / 7.2) ** 2.4; sec = ((2.62, 5.0), (3.0, 4.2), (2.6, 3.0), (1.4, 2.15)); lift = lambda y: .06 * max(0, y - 1.5) ** 2 + .05 * max(0, -y - 2.5) ** 2; Y = np.linspace(-4.6, 5.0, 8)
    G = [[*[A(-x * e(y), y, z + lift(y)) for x, z in sec], A(0, y, 1.9 + lift(y)), *[A(x * e(y), y, z + lift(y)) for x, z in sec[::-1]]] for y in Y]; slab(m, G, .5, lambda i, j, s: ('Night', 'Night', 'Night2')[int(N(i, min(j, 7 - j)) * 3)] if s > 0 else 'Vio')
    m.faces([A(*(G[7][j] * A(.95, 1, 1))) + A(0, o, 0) for o in (-.1, .35) for j in range(9)], [tuple(range(9)), tuple(range(9, 18))] + [(j, (j + 1) % 9, 9 + (j + 1) % 9, 9 + j) for j in range(9)], 'Night2')
    tube(m, [g[8] + A(0, 0, .1) for g in G], .3, 'Gold', 9, 6, mirror=True); tube(m, [(-2.62 * e(5), 5.05, 5.85), (0, 5.3, 6.0), (2.62 * e(5), 5.05, 5.85)], .3, 'Gold', 4, 6)
    for i, (y, z, r) in enumerate(((.2, 4.0, .55), (1.6, 3.2, .34), (2.7, 4.5, .4), (4.0, 3.7, .5), (3.3, 3.0, .28))): star(m, (3.22 * e(y) - .12 * (4.2 - z), y, z + lift(y)), r, r * .34, 4, .16, ('Snow', 'Sun'), face=(1, .1, -.15), mirror=True)
    # болид
    C = A(0, -5.4, 4.0); m.stone(C, (2.2, 2.2, 2.2), 'GlowHot', 3, 40, flat=-9)
    crust(m, C, 2.12, 20, .42, lambda q: .8 if q[1] < -.6 else .88, ('Rock', 'Rock', 'Rock2'), lambda q: q[1] < .5, seed=6)
    pan = [(-2.15, 2.6), (2.15, 2.6), (2.5, 4.9), (1.7, 6.0), (0, 6.5), (-1.7, 6.0), (-2.5, 4.9)]; m.faces([(x, -3.55 + o + .06 * (z - 3), z) for o in (0, .5) for x, z in pan], [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)], 'Night'); tube(m, [(x * 1.02, -3.2 + .06 * (z - 3), z) for x, z in pan[2:]], .28, 'Gold', 9, 6)
    star(m, (0, -2.95, 4.9), .85, .4, 5, .2, ('GlowIce', 'GlowIce'), face=(0, 1, 0))
    for x, z, r in ((1.35, 4.3, .4), (-1.4, 5.1, .36), (-.9, 3.9, .3), (1.2, 5.45, .28)): star(m, (x, -2.98, z), r, r * .4, 4, .14, ('Snow', 'Sun'))
    # пламя обтекает корпус
    for i, (y, r, k, l, w, c) in enumerate(((-.9, 3.3, 10, 3.6, .85, 'Vio'), (-2.3, 3.15, 11, 3.5, .85, 'Mag'), (-3.6, 2.95, 12, 3.3, .8, 'Hot'), (-4.6, 2.65, 12, 2.9, .75, 'Sun'))):
        for j in range(k):
            a = 2 * math.pi * (j + .5 * (i % 2)) / k; q = A(math.sin(a), 0, -math.cos(a))
            if q[2] > (.2, .3, .62, 1.1)[i]: continue
            L = l * (.78 + .5 * N(i, j)); o = A(0, y, 4.0) + q * A(r, 1, r * .84) * .9; m.lock([o, o + q * .75 + A(0, L * .45, .1), o + q * (.35 + .55 * N(j, i)) + A(0, L, .3)], w, .26, tuple(q), [c], 'Body', 'fur', n=3, w0=.75, mirror=False)
    # кресло
    pillow(m, (0, .1, 3.3), (3.9, 3.5, 1.3), ['Vio', 'Mag', 'Mag', 'Mag']); m.box((0, .1, 2.7), (4.1, 3.7, .5), 'Gold', bevel=.14)
    sh = [(-1.75, 3.0), (1.75, 3.0), (2.1, 5.2), (1.5, 6.6), (0, 7.4), (-1.5, 6.6), (-2.1, 5.2)]; m.faces([(x, 1.75 + .14 * (z - 3) + o, z) for o in (0, .55) for x, z in sh], [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)], lambda c, n: 'Mag' if n[1] < -.5 else 'Night'); tube(m, [(x * 1.04, 2.03 + .14 * (z - 3), z) for x, z in sh[1:] + sh[:1]], .28, 'Gold', 12, 6)
    star(m, (0, 1.95, 5.5), .9, .4, 5, .22, ('Sun', 'Gold'), face=(0, -1, .14)); star(m, (0, 2.75, 5.6), 1.1, .48, 5, .24, ('Sun', 'Gold'), face=(0, 1, -.14))
    # ядро на корме
    b = dict(bone='FlameCore'); m.cyl((0, 5.0, 4.1), (0, 5.5, 4.1), 1.75, 1.6, 'Gold', 12, .12); star(m, (0, 5.7, 4.1), 2.1, 1.3, 8, .8, ('Hot', 'Sun'), **b); star(m, (0, 6.0, 4.1), 1.5, .85, 8, .8, ('GlowHot', 'GlowHot'), spin=math.pi / 8, **b); star(m, (0, 6.25, 4.1), .85, .5, 8, .75, ('Snow', 'GlowHot'), **b)
    # хвост: три ленты
    ramp_ = ('Sun', 'Hot', 'Mag', 'Vio', 'Night2', 'Sky'); hue = lambda n: (lambda i, j, s: ('GlowHot' if i < n * .55 else 'GlowIce') if j == 2 and i < n - 1 and s else ramp_[min(5, int(i / n * 4) + (1, 0, 0, 0, 1)[j])])
    tw = lambda a0, a1: (lambda s: A(math.cos(math.radians(a0 + (a1 - a0) * s)), math.sin(math.radians(a0 + (a1 - a0) * s)), 0)); wd = lambda w: (lambda s: w * (.28 + .92 * math.sin(math.pi * min(1, .14 + .84 * s)) if s < .97 else .1))
    band(m, [(0, 4.3, 5.2), (0, 5.7, 6.5), (.5, 6.1, 8.5), (-.3, 7.6, 10.4), (.5, 9.8, 11.6)], tw(0, 46), wd(1.45), .32, hue(12), 12, 5, 'FlagA', cup=.3)
    band(m, [(1.6, 4.0, 4.6), (2.5, 5.7, 5.3), (2.55, 6.7, 7.1), (2.0, 8.0, 8.8), (2.5, 10.1, 9.4)], tw(-24, 50), wd(1.2), .32, hue(12), 12, 5, 'FlagL', mirror=True, cup=.3)
    star(m, (.5, 9.85, 11.65), .95, .45, 5, .34, ('Sun', 'Gold'), 'FlagA', face=(.25, 1, -.1)); star(m, (2.55, 10.2, 9.45), .8, .38, 5, .3, ('Sun', 'Gold'), 'FlagL', face=(.25, 1, -.1), mirror=True)
    # кольцо с лунами
    b = dict(bone='SpinRing'); n0 = len(m.t); ring = lambda r0, r1, t, col, y=0: slab(m, [[A(r * math.cos(a), y, r * math.sin(a)) for r in (r0, r1)] for a in np.linspace(0, 2 * math.pi, 29)], t, col, 'SpinRing', 'ring')
    ring(2.95, 3.22, .5, 'Gold'); ring(3.2, 3.52, .26, lambda i, j, s: 'GlowIce'); ring(3.5, 3.75, .42, lambda i, j, s: ('Vio', 'Vio', 'Sky')[i % 3])
    for a, r, c in ((35, .74, 'Sky'), (160, .52, 'Hot'), (275, .62, 'Mag')): q = A(math.cos(math.radians(a)), 0, math.sin(math.radians(a))) * 3.4; m.stone(q, (r, r, r), c, int(a), 20, flat=-9, **b); m.cyl(q - A(.05, .12, .1), q + A(.05, .12, .1), r * 1.4, r * 1.4, 'Snow', 9, **b)
    m.turn(n0, rot=(9, 0, 5), at=(0, 3.5, 4.9))
    m.seat = (0, .1, 4.1)

K.done()
