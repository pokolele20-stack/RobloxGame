"""Сани 9–12: комета, трон йети, лебедь северного сияния, драккар. Самые дорогие: каждые это одно большое существо или явление, корма не беднее носа.
Перед в -Y, полозья на полу. Узлы: Flag… качается вокруг вертикали, Lamp… вперёд-назад и вбок, Spin… крутится вокруг продольной оси Y, Flame… дрожит. m.seat: где сидит ездок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('sled_c', {'Gold': '#FFC23A', 'Gold2': '#D98A1F', 'Snow': '#F6FAFF', 'Ink': '#262347', 'Night': '#2F3596', 'Night2': '#5560D6', 'Rock': '#40395C', 'Rock2': '#6A6190', 'Sun': '#FFD94A', 'Hot': '#FF8630', 'Mag': '#F2458F', 'Vio': '#8C50EA', 'Sky': '#4DB6FF',
    'Fur': '#EEF4FF', 'Fur2': '#BCD0F6', 'Fur3': '#8CA5E2', 'Skin': '#4656AE', 'Red': '#E4384C', 'Ice': '#8ADFFF', 'Ice2': '#3D9FE6', 'IceW': '#DDF5FF', 'Tusk': '#FFF0D0', 'Tusk2': '#DDBB8E', 'Teal': '#17A596', 'Teal2': '#0C6478', 'Lime': '#A6E65A', 'Wood': '#A5602F', 'Wood2': '#CE8A48', 'Dark': '#583024',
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

def lantern(m, at, node, k=1.0, glow='Glow', frame='Gold', mirror=False):
    x, y, z = at; b = dict(bone=node, mirror=mirror)
    m.cyl((x, y, z), (x, y, z - .35 * k), .06 * k, .06 * k, frame, 5, **b); m.lathe([(0, .3 * k), (.62 * k, 0), (.5 * k, -.1 * k)], [frame], (x, y, z - .62 * k), sides=6, **b)
    m.lathe([(.36 * k, -.95 * k), (.42 * k, -.5 * k), (.36 * k, -.05 * k)], [glow], (x, y, z - .66 * k), sides=6, **b); m.lathe([(.3 * k, -.2 * k), (.52 * k, -.1 * k), (.52 * k, 0)], [frame], (x, y, z - 1.55 * k), sides=6, **b)
    for i in range(3): a = i * 2 * math.pi / 3; m.beam((x + .43 * k * math.cos(a), y + .43 * k * math.sin(a), z - .7 * k), (x + .43 * k * math.cos(a), y + .43 * k * math.sin(a), z - 1.6 * k), .1 * k, .1 * k, frame, up=(1, 0, 0), bevel=0, **b)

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

@K.prop(nodes={'SpinFlake': (0, 4.75, 6.3), 'FlagTail': (0, 6.3, 3.0), 'LampL': (2.75, 4.7, 6.3), 'LampR': (-2.75, 4.7, 6.3)})
def sled_yeti(m):
    """Трон йети: сам йети лёг на пузо и катит ездока на спине. Лапы вытянуты вперёд, ноги назад, на них сани и стоят. Нос: синяя морда с клыками, витыми рогами и ледяным венцом.
    На спине трон: два громадных бивня обнимают ледяную плиту, на плите корона из сосулек, сзади крутится снежинка. Корма: пухлые синие пятки с подушечками и хвостик-помпон. Силуэт: лохматая туша, бивни дугой, корона."""
    N = noise
    def torso(b):
        b.ball('Body', (0, .6, 2.9), (2.35, 4.9, 1.75)).ball('Body', (0, -3.9, 3.6), (2.0, 1.9, 1.9)).ball('Body', (1.6, -2.2, 3.0), (1.3, 1.9, 1.35)).ball('Body', (1.5, 3.9, 2.7), (1.3, 1.9, 1.4))
        b.limb('Body', (2.3, -.2, 1.5), (2.55, -4.9, .95), .95, .8, .5).limb('Body', (2.2, 3.4, 1.6), (2.45, 6.1, 1.25), 1.05, .95, .5).limb('Body', (2.3, -.4, 1.3), (2.3, 3.2, 1.3), .85, .95, .5)
    m.blob(torso, 'Fur2', (0, -7, 0), (4.4, 8.2, 6.2), .2, 480)
    # лапы вместо полозьев
    m.box((2.45, .4, .35), (1.5, 9.6, .7), 'Ice', bevel=.24, mirror=True)
    for i, (y, l) in enumerate(((-3.2, 1.0), (-.6, 1.3), (2.2, 1.1), (4.6, .9))): m.stone((2.75, y, .3), (.62, l, .5), ('Ice2', 'Ice')[i % 2], 50 + i, 14, flat=-.58, mirror=True)
    m.stone((2.5, -5.5, .95), (1.4, 1.35, 1.15), 'Skin', 3, 24, flat=-.82, mirror=True); m.stone((3.7, -5.0, .7), (.5, .8, .6), 'Skin', 12, 14, flat=-.95, rot=(0, 0, 24), mirror=True)
    for i, x in enumerate((-.96, -.33, .33, .96)):
        o = A(2.5 + x * 1.06, -6.65 + .28 * abs(x), .62); m.stone(o, (.45, .85, .66), 'Skin', 14 + i, 16, flat=-.9, rot=(0, 0, 9 * x), mirror=True); m.lock([o + A(.06 * x, -.55, .22), o + A(.12 * x, -1.05, .3), o + A(.14 * x, -1.35, -.4)], .25, .25, (1, 0, 0), ['Tusk'], 'Body', 'claws', n=2, sides=5, w0=.95)
        m.badge('GlowIce', [[(-.1, -.42), (.1, -.42), (.07, .4), (-.07, .4)]], o + A(-.05 * x, .1, .66), (0, -.12, 1), up=(0, 1, 0), thick=.2, bone='Body', mirror=True)
    for i in range(7): a = math.radians(-20 + 220 * i / 6); q = A(2.5 + 1.15 * math.cos(a), -4.0, 1.15 + 1.05 * math.sin(a)); d = A(math.cos(a), 0, math.sin(a)); [m.lock([q, q + (d * .5 + A(0, -.7, 0)) * A(s, 1, 1) * 1.0, q + d * .55 + A(0, -1.5, -.1)] if s > 0 else [p * A(-1, 1, 1) for p in (q, q + d * .5 + A(0, -.7, 0), q + d * .55 + A(0, -1.5, -.1))], .55, .26, tuple(d * A(s, 1, 1)), [('Snow', 'Fur2')[i % 2]], 'Body', 'fur', n=3, w0=.85, mirror=False) for s in (1, -1)]
    # пятки
    f = A(2.45, 6.9, 1.62); m.stone(f, (1.4, .85, 1.5), 'Skin', 7, 26, flat=-1.02, mirror=True); fr = lambda x, z, a, b, k=7: [(x + a * math.cos(2 * math.pi * i / k), z + b * math.sin(2 * math.pi * i / k)) for i in range(k)]
    m.badge('Fur3', [fr(0, -.35, .78, .66, 8), fr(-.74, .5, .24, .3), fr(-.26, .82, .25, .32), fr(.26, .82, .25, .32), fr(.74, .5, .24, .3)], f + A(0, .82, .08), (0, 1, .12), thick=.34, bone='Body', mirror=True)
    for x, z in ((-.98, 1.0), (-.36, 1.42), (.36, 1.42), (.98, 1.0)): m.stone(f + A(x, -.1, z), (.42, .55, .44), 'Skin', int(x * 9 + 30), 12, flat=-9, mirror=True); m.lock([f + A(x, .1, z + .25), f + A(x * 1.05, .25, z + .65), f + A(x * 1.1, .6, z + .85)], .19, .19, (1, 0, 0), ['Tusk'], 'Body', 'claws', n=2, w0=.9)
    # шуба: три яруса по бокам, круп
    for r, (x, z, l, k, w, c) in enumerate(((2.75, 1.75, 1.3, 9, .8, ('Fur3', 'Fur2', 'Fur3')), (2.7, 2.9, 1.8, 8, .95, ('Fur2', 'Fur', 'Fur2')), (2.2, 3.9, 2.3, 7, 1.05, ('Snow', 'Fur', 'Snow')))):
        for i in range(k):
            y = -3.6 + 8.9 * (i + .5 * (r % 2)) / (k - .5) + .5 * (N(i, r + 7) - .5); L = l * (.7 + .65 * N(i, r)) * (.55 if r == 2 and -2.2 < y < 2.8 else 1); z -= .35 * (r == 2 and -2.2 < y < 2.8) * (i > 0); q = A(x - .045 * max(0, abs(y - .4) - 3.2) ** 2, y, z + .5 * (N(i, r + 3) - .5)); v = .5 + .35 * N(r, i); m.lock([q, q + A(.5, .3 * v, -.1) * L, q + A(.34, v, -.95) * L], w * (.8 + .4 * N(i + 2, r)), .34, (1, 0, .3), [c[int(N(i, r + 5) * 3)]], 'Body', 'fur', n=2 if r == 0 else 3, w0=.8)
    for r, (y, z, w, l, k, c) in enumerate(((5.6, 2.4, 1.7, 1.5, 4, ('Fur3', 'Fur2')), (5.35, 3.3, 1.9, 2.1, 5, ('Fur2', 'Fur')), (4.7, 4.0, 1.9, 2.5, 6, ('Fur', 'Snow')))):
        for i in range(k): x = w * (i / (k - 1) * 2 - 1); L = l * (.85 + .3 * N(i, r + 4)); q = A(x, y - .16 * x * x, z - .08 * x * x); m.lock([q, q + A(.12 * x, .55, -.05) * L, q + A(.16 * x, .72, -.85) * L], .56, .3, (0, 1, .3), [c[(i + r) % 2]], 'Body', 'fur', n=3, w0=.7, mirror=False)
    for i in range(9): a = 2 * math.pi * i / 9; d = A(math.cos(a), .5, math.sin(a)); m.lock([A(0, 6.1, 3.0) + d * .2, A(0, 6.5, 3.0) + d * .75, A(0, 7.0, 3.0) + d * 1.25 - A(0, 0, .2)], .42, .3, tuple(A(0, 1, 0)), [('Snow', 'Fur')[i % 2]], 'FlagTail', 'fur', n=3, w0=.8, mirror=False)
    m.stone((0, 6.8, 3.0), (.8, .7, .8), 'Snow', 5, 16, flat=-9, bone='FlagTail')
    # морда
    n0 = len(m.t)
    def face(b): b.ball('Body', (0, 0, 0), (1.62, 1.4, 1.5)).ball('Body', (0, -1.15, -.62), (1.1, .85, .72), k=.3).ball('Body', (0, -.95, .72), (1.35, .6, .42), k=.25).ball('Body', (0, -1.0, -1.25), (.95, .75, .42), k=.2)
    m.blob(face, 'Skin', (0, -2.6, -2.2), (2.2, 1.8, 2), .11, 320, group='face'); m.stone((0, 1.0, .2), (1.75, 1.3, 1.75), 'Fur2', 21, 24, flat=-9)
    m.badge('Ink', [[(-.5, -.1), (.1, -.36), (.72, .2), (.66, .42), (-.22, .3)]], (.72, -1.36, .22), (.38, -1, .1), thick=.3, group='eyes', bone='Body', mirror=True); m.badge('GlowIce', [[(-.3, -.04), (.12, -.22), (.52, .2), (-.12, .2)]], (.74, -1.5, .24), (.38, -1, .1), thick=.3, group='eyes', bone='Body', mirror=True)
    m.stone((0, -2.0, -.28), (.46, .34, .32), 'Ink', 4, 14, flat=-9); m.badge('Ink', [[(-.85, .12), (0, -.12), (.85, .12), (.7, .32), (0, .16), (-.7, .32)]], (0, -1.92, -1.0), (0, -1, .1), thick=.3, bone='Body')
    m.lock([(.62, -1.6, -1.15), (.85, -2.2, -.85), (.8, -2.05, .2)], .27, .27, (1, 0, 0), ['Tusk'], 'Body', 'teeth', n=4, sides=5, w0=1, peak=.2)
    for x in (.18, -.18): m.lock([(x, -1.85, -.98), (x, -2.02, -.95), (x, -2.02, -.55)], .13, .11, (1, 0, 0), ['Tusk'], 'Body', 'teeth', n=2, w0=1, mirror=False)
    m.lock([(.12, -1.55, .72), (.9, -1.75, .86), (2.0, -1.1, 1.35)], .4, .34, (0, -.4, 1), ['Snow'], 'Body', 'fur', n=4, w0=.9)
    for i in range(15):      # грива-ореол вокруг лица
        a = math.radians(-150 + 300 * i / 14); d = A(math.sin(a), 0, math.cos(a)); L = 1.9 + .6 * (i % 2) + (.5 if abs(i - 7) > 4 else 0); m.lock([d * 1.25 + A(0, -.35, 0), d * (1.4 + L * .5) + A(0, -.45, 0), d * (1.35 + L) + A(0, .75, -.15)], .62, .32, (0, -1, 0), [('Fur', 'Snow')[i % 2]], 'Body', 'fur', n=3, w0=.8, mirror=False)
    for i in range(10): a = math.radians(-120 + 240 * i / 9); d = A(math.sin(a), 0, math.cos(a)); m.lock([d * 1.5 + A(0, .5, 0), d * 2.7 + A(0, .7, 0), d * 3.3 + A(0, 2.4, -.2)], .8, .36, (0, -1, .2), [('Fur3', 'Fur2')[i % 2]], 'Body', 'fur', n=2, w0=.8, mirror=False)
    for x, l in ((0, 1.7), (.42, 1.35), (.8, .95)): m.crystal((x, -1.5 + .25 * x, -1.5), (.12 * x, .1, -1), l, .26, ('Ice2', 'Ice'), 'Body', sides=5, mirror=x > 0)     # борода из сосулек
    m.pipe([(1.2, .1, 1.0), (2.2, .2, 2.6), (3.15, .1, 1.3), (2.7, -.9, -.6), (1.8, -1.5, .3)], lambda s: .56 * (1 - .7 * s), ['Rock2', 'Vio'], 'Body', 'horn', n=11, sides=6, border=(.7,), wave=.07, mirror=True)
    for a, l in ((0, 2.3), (24, 1.8), (48, 1.4)): r = math.radians(a); m.crystal((1.2 * math.sin(r), -.75, 1.25 * math.cos(r) + .15), (math.sin(r), -.12, math.cos(r)), l, .4 - .03 * a / 24, ('Ice', 'IceW'), 'Body', sides=5, mirror=a > 0)
    m.badge('GlowIce', [[(0, -.42), (.26, 0), (0, .42), (-.26, 0)]], (0, -1.5, 1.05), (0, -1, .35), thick=.4, bone='Body')
    m.turn(n0, rot=(-6, 0, 0), at=(0, -5.3, 4.75), k=1.14)
    # седло и трон
    pillow(m, (0, .1, 4.7), (3.7, 3.4, 1.2), ['Night', 'Night2', 'Night2', 'Night2'])
    rug = ((-3.35, 2.75), (-3.05, 3.6), (-2.2, 4.4), (-1.1, 4.72), (0, 4.8), (1.1, 4.72), (2.2, 4.4), (3.05, 3.6), (3.35, 2.75)); slab(m, [[(x, y, z - .05 * abs(y - .2) + (.32 if j in (0, 8) and i % 2 else 0)) for j, (x, z) in enumerate(rug)] for i, y in enumerate((-1.9, -1.35, -.3, .75, 1.8, 2.35))], .34, lambda i, j, s: 'Gold' if i in (0, 4) or j in (0, 7) else 'Night')
    star(m, (3.32, .2, 3.65), .5, .24, 6, .16, ('GlowIce', 'GlowIce'), face=(1, 0, .4), mirror=True)
    ice = lambda q, y0, y1, c: m.faces([A(x, y0 + .12 * (z - 4), z) for x, z in q] + [A(x * .9, y1 + .12 * (z - 4), z * .985) for x, z in q], [tuple(range(len(q))), tuple(range(len(q), 2 * len(q)))] + [(i, (i + 1) % len(q), len(q) + (i + 1) % len(q), len(q) + i) for i in range(len(q))], c)
    ice([(-2.5, 3.6), (-.9, 3.4), (-1.2, 7.6), (-1.9, 8.6), (-2.75, 7.2)], 2.75, 3.9, 'Ice2'); ice([(2.5, 3.6), (.9, 3.4), (1.2, 7.6), (1.9, 8.6), (2.75, 7.2)], 2.75, 3.9, 'Ice2'); ice([(-1.7, 3.4), (1.7, 3.4), (2.0, 7.4), (1.1, 8.9), (-.9, 8.9), (-2.0, 7.6)], 2.4, 4.15, 'Ice')
    pad = [(-1.35, 4.9), (1.35, 4.9), (1.6, 7.1), (.9, 8.1), (-.9, 8.1), (-1.6, 7.1)]; tube(m, [(x * 1.06, 2.36 + .12 * (z - 4), z) for x, z in pad[1:] + pad[:1]], .26, 'Gold', 11, 5); m.loft([[A(x * k, 2.45 + .12 * (z - 4) + o, 6.4 + (z - 6.4) * k) for x, z in pad] for k, o in ((1.02, .2), (1, -.15), (.8, -.42))], ['Night2'], [{'Body': 1.0}] * 3, 'soft', mirror=False)
    for x, z in ((-.62, 6.9), (.62, 6.9), (0, 6.2), (-.62, 5.5), (.62, 5.5)): m.stone((x, 2.02 + .12 * (z - 4), z), (.17, .13, .17), 'Gold', n=8, flat=-9)
    for a, l, w, c in ((0, 3.6, .62, ('Ice', 'IceW')), (20, 2.9, .54, ('Ice2', 'IceW')), (42, 2.3, .46, ('Ice', 'IceW'))): r = math.radians(a); m.crystal((1.7 * math.sin(r), 3.9, 7.6 + .9 * math.cos(r)), (math.sin(r), .08, math.cos(r)), l, w, c, 'Body', sides=6, mirror=a > 0)
    m.pipe([(1.5, 4.0, 3.4), (3.9, 4.9, 3.6), (4.3, 4.9, 7.2), (2.5, 3.9, 9.0), (1.6, 3.2, 11.4)], lambda s: .8 * (1 - .8 * s ** 1.4), ['Tusk2', 'Tusk', 'Snow'], 'Body', 'tusk', n=12, sides=7, border=(.22, .8), zig=.12, mirror=True, tip=True)
    # снежинка
    b = dict(bone='SpinFlake'); o = A(0, 4.75, 6.3)
    for i in range(6): a = math.pi * i / 3; d = A(math.sin(a), 0, math.cos(a)); x = A(math.cos(a), 0, -math.sin(a)); m.beam(o + d * .2, o + d * 1.75, .34, .3, 'IceW', up=(0, 1, 0), bevel=0, **b); [m.beam(o + d * h, o + d * (h + .42) + x * s * .5, .24, .26, 'IceW', up=(0, 1, 0), bevel=0, **b) for h in (.75, 1.2) for s in (1, -1)]
    m.cyl(o - A(0, .3, 0), o + A(0, .34, 0), .5, .42, 'GlowIce', 6, **b); m.cyl((0, 4.3, 6.3), (0, 4.6, 6.3), 2.05, 1.95, 'Night', 12, .1)
    lantern(m, (2.75, 4.7, 6.3), 'LampL', .85, 'GlowIce', 'Gold', mirror=True)
    m.seat = (0, .1, 5.4)

def plume(m, at, d, n, l, w, colors, bend=.12, nu=4, bone='Body', mirror=False, t=.2, ridge=.22):
    """Перо-льдина: плоский клин с ребром посередине. d куда растёт, n куда смотрит лицо, bend загиб кончика от лица, colors от корня к кончику."""
    d = unit(A(*d)); n = unit(A(*n) - d * (A(*n) @ d)); x = np.cross(d, n); G = []
    for i in range(nu + 1):
        s = i / nu; k = w * (.5 + .5 * math.sin(math.pi / 2 * min(1, s / .55))) * (1 if s < .6 else math.sqrt(max(0, 1 - ((s - .6) / .4) ** 2)) + .02); c = A(*at) + d * l * s - n * bend * l * s * s; G.append([c - x * k, c + n * ridge * w * (1 - s * .5) + d * .04 * l, c + x * k])
    slab(m, G, t, lambda i, j, q: colors[min(len(colors) - 1, int(i / nu * len(colors)))], bone, 'plume', mirror)

@K.prop(nodes={'FlagAurL': (3.0, 1.0, 5.6), 'FlagAurR': (-3.0, 1.0, 5.6), 'SpinStar': (0, 5.9, 9.4), 'FlagTail': (0, 4.6, 4.4)})
def sled_aurora(m):
    """Северное сияние: ледяной лебедь плывёт по снегу. Шея буквой S, на голове венец; крылья подняты и раскрыты, как лира, между перьями-льдинами поднимаются ленты сияния от зелёного к розовому.
    Корма: веер хвоста, над ним между крыльями крутится полярная звезда. Полозья изогнуты волной с гребнем пены. Силуэт: изгиб шеи и два высоких крыла."""
    N = noise
    # полозья-волны
    tube(m, [(2.35, 7.2, 1.5), (2.4, 6.4, .8), (2.45, 4.6, .55), (2.45, 1.5, .5), (2.45, -2.6, .5), (2.45, -5.0, .7), (2.45, -6.9, 1.6), (2.45, -7.6, 3.0), (2.45, -6.8, 4.1), (2.45, -5.8, 3.7), (2.45, -5.9, 2.9)], lambda s: .54 * min(1, .4 + 5 * s) * (1 - .55 * max(0, s - .7) / .3), 'Ice2', 20, 6, mirror=True, tip=True); m.box((2.45, 0, .2), (1.3, 8.2, .4), 'IceW', bevel=.12, mirror=True)
    m.stone((2.45, -5.95, 2.95), (.5, .5, .5), 'Gold', 5, 16, flat=-9, mirror=True); m.stone((2.35, 7.25, 1.6), (.46, .46, .46), 'Gold', 6, 14, flat=-9, mirror=True)
    for a, l in ((78, 1.5), (52, 1.9), (26, 1.6)): r = math.radians(a); plume(m, (2.45, -7.0 - .25 * math.sin(r), 2.4 + 1.5 * math.cos(r)), (0, -math.sin(r) * .75, math.cos(r) + .35), (1, 0, 0), l, .5, ('Ice', 'IceW', 'Snow'), nu=3, mirror=True)
    for y, a, l, c in ((-2.8, -.35, 1.7, ('Ice', 'IceW')), (-2.0, .2, 1.4, ('Ice2', 'Ice')), (2.2, -.2, 1.5, ('Ice2', 'Ice')), (3.1, .35, 1.8, ('Ice', 'IceW'))): m.crystal((2.5, y, .7), (-.35, a, 1), l + .3, .46, c, 'Body', sides=6)
    # корпус-грудь
    e = lambda y: 1 - (abs(y + .2) / 6.6) ** 2.6; sec = ((2.5, 4.7), (2.95, 3.9), (2.5, 2.7), (1.3, 1.95)); lift = lambda y: .07 * max(0, y - 1.5) ** 2 + .08 * max(0, -y - 2.2) ** 2; Y = np.linspace(-4.7, 5.0, 8)
    G = [[*[A(-x * e(y), y, z + lift(y)) for x, z in sec], A(0, y, 1.75 + lift(y)), *[A(x * e(y), y, z + lift(y)) for x, z in sec[::-1]]] for y in Y]; slab(m, G, .5, lambda i, j, s: ('Snow', 'IceW', 'Ice', 'Ice2')[min(j, 7 - j)] if s > 0 else 'Night2')
    for i, sg in ((0, -1), (7, 1)): m.faces([A(*(G[i][j] * A(.95, 1, 1))) + A(0, o * sg, 0) for o in (-.1, .4) for j in range(9)], [tuple(range(9)), tuple(range(9, 18))] + [(j, (j + 1) % 9, 9 + (j + 1) % 9, 9 + j) for j in range(9)], 'IceW')
    tube(m, [g[8] + A(0, 0, .1) for g in G], .3, 'Gold', 9, 6, mirror=True)
    for r, (z, l, k, c) in enumerate(((2.75, 2.0, 7, ('Ice', 'Ice2')), (3.65, 2.2, 6, ('IceW', 'Ice')), (4.4, 2.2, 6, ('Snow', 'IceW')))):      # перья по бортам
        for i in range(k): y = -4.3 + 8.6 * (i + .5 * (r % 2)) / (k - .4); x = (2.5, 2.95, 2.62)[r] * e(y) + .22; L = l * (.9 + .25 * N(i, r)); q = A(x, y, z + lift(y)); m.lock([q, q + A(.32, L * .5, .02), q + A(.12, L, -.38)], .7, .22, (1, 0, .1), [c[(i + r) % 2]], 'Body', 'fur', n=3, w0=.45, peak=.42)
    for r, (y, z, w, c) in enumerate(((-4.5, 3.1, 1.2, 'Ice'), (-4.7, 4.0, 1.4, 'IceW'), (-4.8, 4.9, 1.2, 'Snow'))):      # грудь
        for i in range(4 + r % 2): x = w * ((i / (3 + r % 2)) * 2 - 1); q = A(x, y + .22 * x * x, z); m.lock([q, q + A(.25 * x, -.55, -.35), q + A(.3 * x, -.35, -1.35)], .6, .24, (.3 * x, -1, .2), [c], 'Body', 'fur', n=3, w0=.8, mirror=False)
    # шея и голова
    m.pipe(spline([(0, -3.7, 3.4), (0, -5.0, 4.6), (0, -5.9, 6.1), (0, -5.4, 7.7), (0, -4.7, 9.0), (0, -5.2, 10.2), (0, -6.2, 10.6)]), lambda s: 1.3 - .75 * min(1, s * 1.6) + .1 * s, ['Snow'], 'Body', 'neck', n=13, sides=8, tip=False)
    for i in range(7): s_ = .16 + .1 * i; q = spline([(0, -3.7, 3.4), (0, -5.0, 4.6), (0, -5.9, 6.1), (0, -5.4, 7.7), (0, -4.7, 9.0), (0, -5.2, 10.2), (0, -6.2, 10.6)]); c = q(s_); d = unit(q(s_ + .02) - q(s_)); r = 1.3 - .75 * min(1, s_ * 1.6); b_ = unit(np.cross(A(1, 0, 0), d)); [m.lock([c + (A(1, 0, 0) * math.sin(a) + b_ * math.cos(a)) * r * .8, c + (A(1, 0, 0) * math.sin(a) + b_ * math.cos(a)) * (r + .3) - d * .5, c + (A(1, 0, 0) * math.sin(a) + b_ * math.cos(a)) * (r + .12) - d * 1.25], .42 - .03 * i, .16, tuple(A(1, 0, 0) * math.sin(a) + b_ * math.cos(a)), [('IceW', 'Snow')[i % 2]], 'Body', 'fur', n=2, w0=.8, mirror=False) for a in ((2.2, 4.08, 3.14) if i % 2 else (2.65, 3.63))]
    n0 = len(m.t); m.stone((0, 0, 0), (.82, 1.15, .82), 'Snow', 8, 26, flat=-9)
    m.lathe([(.55, 0), (.5, .35), (.36, 1.0), (.3, 1.45), (0, 1.7)], ['Ink', 'Hot', 'Hot', 'Sun'], (0, -.75, -.1), rot=(98, 0, 0), sides=6); m.stone((0, -.95, .38), (.3, .32, .26), 'Ink', 3, 12, flat=-9)
    m.badge('Ink', [[(-.5, -.12), (0, -.2), (.42, .06), (.12, .22), (-.25, .16)]], (.62, -.5, .2), (.9, -.55, .15), thick=.3, bone='Body', mirror=True); m.badge('GlowIce', [[(-.22, -.06), (.02, -.12), (.24, .08), (0, .12)]], (.72, -.58, .22), (.9, -.55, .15), thick=.3, bone='Body', mirror=True)
    m.cyl((0, .25, .45), (0, .35, .95), .62, .7, 'Gold', 9, .08)
    for a, l in ((0, 1.35), (38, 1.1), (76, .85)): r = math.radians(a); m.crystal((.5 * math.sin(r), .28 - .3 * math.cos(r) * 0, .85), (.45 * math.sin(r), .3, 1), l, .22, ('GlowAur', 'GlowAur') if a == 0 else ('Ice', 'IceW'), 'Body', sides=5, mirror=a > 0)
    m.turn(n0, rot=(8, 0, 0), at=(0, -6.5, 10.65), k=1.12)
    # кресло
    pillow(m, (0, .3, 3.5), (3.7, 3.5, 1.3), ['Night', 'Night2', 'Night2', 'Vio']); m.box((0, .3, 2.95), (3.9, 3.7, .5), 'Gold', bevel=.14)
    for i, (a, l, c) in enumerate(((46, 3.4, 'IceW'), (24, 4.2, 'Snow'), (0, 4.6, 'IceW'))): r = math.radians(a); plume(m, (.9 * math.sin(r), 2.6 + .12 * i, 3.6), (math.sin(r), .16, math.cos(r)), (0, -1, 0), l, .95, ('Night2', 'Vio', c), mirror=a > 0)
    # крылья
    yaw = math.radians(15); a_ = A(math.sin(yaw), math.cos(yaw), 0); P = lambda a, b, o=0: A(2.35, -1.9, 4.3) + a_ * a + A(0, 0, b) + A(math.cos(yaw), -math.sin(yaw), 0) * (o + .03 * b + .006 * b * b); D = lambda t: a_ * math.sin(math.radians(t)) + A(.05, 0, math.cos(math.radians(t))); face = A(-.35, 1, .1)
    tube(m, [P(0, -.6), P(-.35, 1.6), P(.1, 3.6), P(1.1, 5.0)], lambda s: .62 * (1 - .5 * s), 'Snow', 7, 6, mirror=True)
    W = [(1.0, 4.1, 12, 4.0, .76), (1.2, 3.4, 26, 4.4, .8), (1.3, 2.7, 40, 4.5, .82), (1.3, 1.9, 54, 4.4, .8), (1.2, 1.1, 68, 4.1, .76), (1.0, .3, 82, 3.7, .7)]
    for i, (a, b, t, l, w) in enumerate(W): plume(m, P(a, b), D(t), face, l, w, ('Ice2', 'Ice', 'IceW', 'Snow'), bend=.05, mirror=True)
    for r, (k, l, w, o, c) in enumerate(((6, 2.8, .58, .28, ('Ice', 'IceW')), (6, 2.2, .5, .5, ('Snow', 'IceW')))):
        for i in range(k): s_ = i / (k - 1); b = 4.5 - 4.6 * s_; q = P(-.25 + .5 * (1 - abs(2 * s_ - 1)) + .25 * (b > 3), b, o * .6); t = 16 + 66 * s_; m.lock([q, q + D(t) * l * .55 + A(.22, -.05, 0), q + D(t) * l], w, .17, (math.cos(yaw), -math.sin(yaw), .1), [c[i % 2]], 'Body', 'fur', n=3 if r else 2, w0=.5, peak=.45)
    # ленты сияния между перьями
    hue = ('Teal', 'Teal', 'Sky', 'Vio', 'Mag')
    for i, (a, b, t, l) in enumerate(((1.6, 4.2, 19, 5.0), (1.8, 3.2, 33, 5.7), (1.9, 2.3, 47, 5.9), (1.8, 1.4, 61, 5.7))):
        q = P(a, b, -.12); d = D(t); u = np.cross(d, A(-1, 0, 0)); w = A(-.35, .75, .1); l *= .95; band(m, [q, q + d * l * .3 + u * .2, q + d * l * .55 - u * .2 + w * .2, q + d * l * .8 + u * .25 + A(-.2, 0, .2), q + d * l * 1.02 - u * .1 + A(-.1, .2, .4)], lambda s, u=u: u + A(.5, -.3, 0), lambda s: .6 * (.6 + .5 * math.sin(math.pi * s)) * (1 if s < .95 else .2), .2, lambda i, j, s_: ('GlowAur' if i < 5 else 'GlowIce') if j == 1 and i < 7 else hue[min(4, int(i / 8 * 5))], 8, 3, 'FlagAurL', mirror=True)
    # хвост и полярная звезда
    fan = lambda t, l, k=.3, up=1: (A(.9 * math.sin(t), 5.0, 4.4), unit(A(math.sin(t), k, up * math.cos(t))) * l)
    for i in range(5): t = math.radians(-76 + 38 * i); o, d = fan(t, 3.9 - .25 * abs(i - 2)); plume(m, o, d, (0, 1, -.3), np.linalg.norm(d), 1.1, ('Ice2', 'Ice', 'IceW', 'Snow'), bend=-.1, bone='FlagTail')
    for i in range(4):      # сияние между перьями хвоста
        t = math.radians(-57 + 38 * i); o, d = fan(t, 4.9 - .3 * abs(i - 1.5)); x = A(math.cos(t), 0, -math.sin(t)); o = o + A(0, .28, 0); band(m, [o, o + d * .35 + x * .2, o + d * .65 - x * .2, o + d + x * .15 + A(0, .3, 0)], x, lambda s: .62 * (.6 + .45 * math.sin(math.pi * s)) * (1 if s < .95 else .2), .2, lambda i_, j, s_: ('GlowAur' if i_ < 4 else 'GlowIce') if j == 1 and i_ < 6 else hue[min(4, int(i_ / 7 * 5))], 7, 3, 'FlagTail')
    for i in range(5): t = math.radians(-64 + 32 * i); o, d = fan(t, 2.7, .75, -1); plume(m, o + A(0, .3, -.5), d, (0, 1, .5), np.linalg.norm(d), 1.0, ('Ice2', 'Ice', 'Snow'), bend=.12, nu=3, bone='FlagTail')
    star(m, (0, 5.75, 4.2), 1.5, .95, 6, .5, ('Gold', 'Sun'), 'FlagTail', face=(0, 1, .1)); m.stone((0, 6.2, 4.25), (.5, .32, .5), 'GlowAur', 8, 14, flat=-9, bone='FlagTail')
    b = dict(bone='SpinStar'); star(m, (0, 5.9, 9.4), 1.5, .55, 4, .42, ('GlowAur', 'Snow'), **b); star(m, (0, 5.9, 9.4), 1.05, .5, 4, .5, ('GlowIce', 'Snow'), spin=math.pi / 4, **b)
    m.seat = (0, .3, 4.3)

def rosette(m, at, face, R, k, colors, mirror=True, bone='Body'):
    """Резной медальон-цветок: волнистый золотой край, цветное поле, внутри узор номер k: звезда, лапа, цветок, снежинка."""
    f = unit(A(*face)); o = A(*at); star(m, o, R, R * .9, 8, .26, ('Gold', 'Gold2'), bone, face=face, mirror=mirror); m.cyl(o - f * .1, o + f * .27, R * .74, R * .7, colors[0], 10, bone=bone, mirror=mirror); q = o + f * .3
    if k == 0: star(m, q, R * .6, R * .24, 5, .14, (colors[1], 'Gold'), bone, face=face, mirror=mirror)
    elif k == 1: pawmark(m, q, face, R * .52, colors[1], .24, bone=bone, sides=6); n = len(m.t); m.t += [[c, (P * A(-1, 1, 1))[[0, 2, 1]], w, g] for c, P, w, g in m.t[-5 * 24:]] if mirror else []
    elif k == 2: star(m, q, R * .6, R * .36, 6, .16, (colors[1], colors[1]), bone, face=face, mirror=mirror); m.stone(q + f * .1, (R * .2,) * 3, 'Gold', 3, 10, flat=-9, mirror=mirror)
    else: star(m, q, R * .62, R * .14, 6, .16, ('IceW', 'Snow'), bone, face=face, mirror=mirror)

@K.prop(nodes={'FlagSail': (0, -2.5, 9.8), 'FlagPen': (0, -3.0, 12.0), 'LampL': (1.75, 6.5, 6.3), 'LampR': (-1.75, 6.5, 6.3), 'FlagTail': (0, 6.9, 7.2)})
def sled_drakkar(m):
    """Драккар: лодка внахлёст из досок, которую везёт на себе морской змей. Нос: резная голова змея с гривой-плавниками, золотыми завитками и усами. Корма: его хвост, завитый вверх, с широким плавником-веером.
    По бортам цветные медальоны-розетки с узорами. Полосатый парус с золотой лапой стоит впереди кресла: ездок виден на его фоне, а снизу остаётся просвет на упряжку. Силуэт: змей дугой, парус, хвост."""
    N = noise
    # полозья-волны на резных стойках
    tube(m, [(2.2, 7.0, 2.6), (2.25, 6.8, 1.5), (2.3, 5.4, .65), (2.3, 2.8, .52), (2.3, -2.6, .52), (2.3, -4.9, .7), (2.3, -6.7, 1.6), (2.3, -7.4, 3.0), (2.3, -6.7, 4.2), (2.3, -5.7, 4.1), (2.3, -5.4, 3.3)], lambda s: .55 * min(1, .5 + 5 * s) * (1 - .4 * max(0, s - .7) / .3), 'Dark', 17, 6, mirror=True); m.stone((2.3, -5.4, 3.05), (.52, .52, .52), 'Gold', 5, 16, flat=-9, mirror=True); m.stone((2.2, 7.0, 2.75), (.48, .48, .48), 'Gold', 6, 14, flat=-9, mirror=True)
    for y, z, d in ((-6.05, 1.2, (0, -1, .75)), (-7.35, 2.6, (0, -.25, 1))): m.cyl(A(2.3, y, z) - unit(A(*d)) * .24, A(2.3, y, z) + unit(A(*d)) * .24, .68, .68, 'Gold', 7, .1, mirror=True)
    m.box((2.3, .1, .2), (1.35, 8.4, .4), 'Gold', bevel=.12, mirror=True)
    for y, k in ((-2.9, -1), (0, 0), (2.9, 1)): m.box((1.95, y, 1.35), (.8, 1.25, 1.7), 'Wood2', rot=(-6 * k, -14, 0), bevel=.14, taper=(.9, .7), mirror=True); m.box((2.12, y, 1.0), (1.05, 1.35, .36), 'Gold', rot=(0, -14, 0), bevel=.1, mirror=True)
    # корпус: четыре пояса досок внахлёст, нос и корма взлетают вверх
    b_ = lambda y: max(.1, 1 - (abs(y) / 6.5) ** 2.3); up = lambda y: .085 * max(0, abs(y) - 1.6) ** 2; lev = ((.35, 1.55), (1.55, 1.85), (2.45, 2.65), (2.85, 3.65), (3.0, 4.65)); Y = np.linspace(-6.1, 6.1, 10)
    pt = lambda k, y, o=0: A((lev[k][0] + o) * b_(y) + .12, y, lev[k][1] + up(y) * (.55 + .14 * k))
    for k, c in enumerate(('Dark', 'Wood', 'Wood2', 'Teal')): slab(m, [[pt(k, y, .34), pt(k + 1, y, .02) + A(0, 0, .14)] for y in Y], .34, lambda i, j, q, c=c: c if q >= 0 else 'Dark', mirror=True)
    tube(m, [pt(4, y, .05) + A(0, 0, .18) for y in np.linspace(-5.9, 5.9, 9)], .34, 'Red', 11, 6, mirror=True)
    m.faces([(x * b_(y) * 2.5, y, 2.7 + o) for o in (0, .35) for x, y in ((1, -4.4), (1, 0), (1, 4.4), (-1, 4.4), (-1, 0), (-1, -4.4))], [tuple(range(6)), tuple(range(6, 12))] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], 'Wood')
    for y in (-3.6, 3.7): m.box((0, y, 4.3 + up(y) * .8), (4.9 * b_(y), .75, .4), 'Wood2', bevel=.1)
    for i, y in enumerate((-3.5, -1.2, 1.1, 3.4)): x = 3.22 * b_(y) + .12; rosette(m, (x + .1, y, 4.05 + up(y) * .95), (1, .34 * math.copysign(min(1, (abs(y) / 5) ** 1.5), y), .12), 1.12, i, (('Night', 'Sun'), ('Red', 'Snow'), ('Teal2', 'Mag'), ('Night2', 'Snow'))[i])
    # змей: шея из форштевня
    neck = [(0, -4.4, 1.9), (0, -6.0, 2.5), (0, -7.0, 4.2), (0, -6.7, 6.2), (0, -5.7, 7.7), (0, -5.7, 9.2), (0, -6.6, 9.9)]; tail = [(0, 4.4, 1.9), (0, 6.2, 2.7), (0, 7.2, 4.5), (0, 6.8, 6.3), (0, 6.6, 7.4), (0, 7.2, 8.4)]
    rn, rt = (lambda s: 1.12 - .42 * s), (lambda s: 1.12 - .72 * s ** 1.2)
    for P, r, k, sg in ((neck, rn, 9, 1), (tail, rt, 9, 1)):
        c = spline(P); m.pipe(c, r, ['Teal'], 'Body', 'neck', n=11, sides=8, tip=False)
        for i in range(k):      # брюшные щитки снаружи дуги, гребень внутри
            s_ = .1 + .86 * i / k; q = c(s_); d = unit(c(s_ + .02) - c(s_ - .02)); o = unit(np.cross(A(1, 0, 0), d)) * (1 if P is tail else -1); o = o if (o[1] < 0) == (P is neck) or abs(o[1]) < .2 else -o; R = r(s_); L = .62
            m.faces([q + o * R * .78 + d * L * a + A(x * R * w, 0, 0) for a, w in ((-.55, .62), (.62, .7)) for x in (-1, 1)] + [q + o * (R * 1.0 + .16 * (a < 0) + .08) + d * L * a + A(x * R * w * .72, 0, 0) for a, w in ((-.55, .62), (.62, .7)) for x in (-1, 1)], [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)], ('Lime', 'Sun')[i % 2])
            if s_ > .2:      # чешуя по бокам шеи и хвоста
                for a in ((.35,) if i % 2 else (-.25, .8)): v = unit(A(1, 0, 0) * math.cos(a) + (o * -1) * math.sin(a)); m.lock([q + v * R * .86, q + v * (R + .16) - d * .4, q + v * (R * .98) - d * .95], .42 * (1.2 - .5 * s_), .14, tuple(v), ['Teal2'], 'Body', 'scale', n=2, w0=.7, peak=.4)
            if .12 < s_ and (P is neck or s_ < .9): m.lock([q - o * R * .8, q - o * (R + .55) + d * .25 * -1, q - o * (R + .95 - .3 * s_) - d * .95], .5, .26, (1, 0, 0), [('Hot', 'Red')[i % 2]], 'Body', 'crest', n=3, w0=.85, mirror=False)
    # голова
    n0 = len(m.t)
    def skull(b): b.ball('Body', (0, .1, .05), (1.0, 1.15, .9)).ball('Body', (0, -1.3, .02), (.78, 1.15, .52), k=.3).ball('Body', (.62, -.55, .5), (.42, .62, .3), k=.2).ball('Body', (0, -2.15, .22), (.6, .42, .4), k=.2).ball('Body', (.75, .2, -.25), (.45, .7, .5), k=.25)
    m.blob(skull, 'Teal', (0, -3, -1.4), (1.8, 1.7, 1.5), .09, 300, group='face')
    m.faces([(-.72, .2, -.62), (.72, .2, -.62), (.55, -2.0, -1.12), (-.55, -2.0, -1.12), (-.62, .3, -1.25), (.62, .3, -1.25), (.45, -1.9, -1.55), (-.45, -1.9, -1.55)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], lambda c, n: 'Mag' if n[2] > .5 else 'Teal2')
    m.lock([(0, -.3, -.6), (0, -1.6, -.72), (0, -2.5, -.95)], .3, .14, (0, 0, 1), ['Mag'], 'Body', 'tongue', n=3, w0=.9, mirror=False)
    for y, x, l in ((-2.25, .42, .5), (-1.75, .6, .42), (-1.3, .66, .36)): m.lock([(x, y, -.3), (x * 1.04, y - .03, -.55), (x, y, -.3 - l)], .17, .15, (1, 0, 0), ['Tusk'], 'Body', 'teeth', n=2, w0=1)
    m.lock([(.42, -1.85, -1.1), (.46, -1.92, -.85), (.44, -1.88, -.6)], .16, .15, (1, 0, 0), ['Tusk'], 'Body', 'teeth', n=2, w0=1)
    m.badge('Ink', [[(-.42, -.1), (.06, -.26), (.52, .14), (.4, .32), (-.2, .2)]], (.72, -.82, .3), (.85, -.7, .25), thick=.36, group='eyes', bone='Body', mirror=True); m.badge('GlowHot', [[(-.24, -.04), (.08, -.16), (.36, .13), (-.1, .13)]], (.8, -.9, .33), (.85, -.7, .25), thick=.36, group='eyes', bone='Body', mirror=True)
    m.lock([(.2, -1.5, .62), (.85, -1.05, .98), (1.55, -.05, 1.35)], .32, .26, (.3, -.3, 1), ['Gold'], 'Body', 'hard', n=4, w0=.8)
    m.pipe([(.55, .3, .7), (1.0, 1.0, 2.3), (1.3, 2.4, 2.4), (1.25, 2.5, 1.0), (1.2, 1.5, 1.2)], lambda s: .34 * (1 - .6 * s), ['Gold'], 'Body', 'horn', n=9, sides=6, mirror=True)
    m.pipe([(.5, -2.3, .15), (1.4, -3.1, .1), (1.9, -2.6, -1.0), (1.5, -1.9, -1.6), (1.5, -2.4, -2.0)], lambda s: .19 * (1 - .5 * s), ['Gold'], 'Body', 'horn', n=8, sides=5, mirror=True, tip=True)
    for a, l, c in ((62, 2.5, 'Red'), (92, 2.7, 'Hot'), (122, 2.4, 'Red'), (150, 1.9, 'Hot')): r = math.radians(a); d = A(math.sin(r) * .8, .75, math.cos(r) * .9); m.lock([(.75, .35, -.1), A(.8, .45, -.05) + d * l * .5 + A(.2, -.1, 0), A(.8, .45, -.1) + d * l], .5, .16, (.6, -.7, .1), [c], 'Body', 'fur', n=3, w0=.6)
    m.stone((.3, -2.52, .42), (.16, .14, .12), 'Ink', 2, 8, flat=-9, mirror=True); m.turn(n0, rot=(8, 0, 0), at=(0, -7.0, 10.0), k=1.15)
    # хвостовой плавник-веер
    for a, l, w, c in ((0, 2.4, .5, 'Hot'), (28, 3.0, .56, 'Red'), (54, 3.5, .58, 'Hot'), (80, 3.3, .54, 'Red'), (104, 2.5, .48, 'Hot')): r = math.radians(a); m.lock([(0, 7.0, 8.0), A(0, 7.15, 8.2) + A(math.sin(r), .12, math.cos(r) * .9) * l * .55, A(0, 7.3, 8.2) + A(math.sin(r), .3, math.cos(r) * .8 + .1) * l], w, .2, (0, -1, .1), [c, 'Sun'], 'FlagTail', 'fur', n=4, w0=.55, border=.75, mirror=a > 0)
    m.stone((0, 7.15, 8.1), (.62, .55, .62), 'Gold', 5, 16, flat=-9, bone='FlagTail')
    # мачта и парус
    tube(m, [(0, -3.0, 2.6), (0, -3.0, 11.6)], .36, 'Wood', 1, 8); m.cyl((0, -3.0, 2.9), (0, -3.0, 3.6), .75, .6, 'Gold', 8, .1); m.stone((0, -3.0, 11.9), (.52, .52, .6), 'Gold', 4, 14, flat=-9)
    b = dict(bone='FlagSail'); tube(m, [(-3.75, -2.5, 9.9), (0, -2.5, 10.15), (3.75, -2.5, 9.9)], .3, 'Wood2', 6, 6, **b); [m.stone((x, -2.5, 9.88), (.42, .42, .42), 'Gold', 6, 12, flat=-9, **b) for x in (-3.8, 3.8)]
    sail = [[(x * (3.5 + .12 * math.sin(math.pi * v)), -2.4 + 1.1 * math.sin(math.pi * (.06 + .74 * v)) * (1 - .55 * x * x), 9.85 + .22 * (1 - x * x) - v * (4.05 - .55 * (1 - x * x) + (.32 if round((x + 1) * 7) % 2 else 0) * (v == 1))) for v in np.linspace(0, 1, 6)] for x in np.linspace(-1, 1, 15)]
    slab(m, sail, .26, lambda i, j, q: ('Red', 'Snow')[(i // 2) % 2] if j < 4 else 'Gold', **b)
    for sg in (1, -1): y = -1.42 + sg * .1; m.cyl((0, y - .05, 8.0), (0, y + sg * .1, 8.0), 1.62, 1.58, 'Night', 12, **b); pawmark(m, (0, y + sg * .16, 7.95), (0, sg, .02), 1.12, 'Sun', .24, bone='FlagSail')
    for k in range(3): slab(m, [[(.1 * math.sin(2 * (k + u)), -3.1 + 1.0 * (k + u), 11.75 - .1 * (k + u) - v * (.95 - .28 * (k + u))) for v in (0, 1)] for u in (0, 1)], .2, ('Red', 'Hot', 'Sun')[k], 'FlagPen')

    # кресло
    pillow(m, (0, 1.2, 3.85), (3.6, 3.3, 1.2), ['Night', 'Red', 'Red', 'Red']); m.box((0, 1.2, 3.2), (3.8, 3.4, .6), 'Wood2', bevel=.14)
    sh = [(-1.6, 3.2), (1.6, 3.2), (1.95, 5.6), (1.3, 7.0), (0, 7.6), (-1.3, 7.0), (-1.95, 5.6)]; m.faces([(x, 2.75 + .12 * (z - 3) + o, z) for o in (0, .6) for x, z in sh], [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)], lambda c, n: 'Red' if n[1] < -.5 else 'Wood'); tube(m, [(x * 1.04, 3.05 + .12 * (z - 3), z) for x, z in sh[1:] + sh[:1]], .3, 'Gold', 12, 6)
    for r, z in enumerate((7.2,)):
        for i in range(5): x = (i - 2) * .72; q = A(x, 3.75 + .05 * r, z - .1 * x * x); m.lock([q, q + A(.05 * x, .65, .1), q + A(.08 * x, .6, -1.5)], .52, .26, (0, 1, .3), [('Fur', 'Fur2')[(i + r) % 2]], 'Body', 'fur', n=3, w0=.8, mirror=False)
    # фонари на кормовых крюках
    tube(m, [(1.2, 4.9, 5.0), (1.7, 5.6, 6.4), (1.8, 6.4, 6.9), (1.75, 6.7, 6.4)], .22, 'Gold', 7, 6, mirror=True, tip=True); lantern(m, (1.75, 6.5, 6.4), 'LampL', 1.15, 'GlowHot', 'Dark', mirror=True)
    m.seat = (0, 1.2, 4.6)

K.done()
