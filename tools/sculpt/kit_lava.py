"""Мир «вулкан»: 12 предметов одного набора. Замысел: остывшее и раскалённое в одном предмете. Снаружи сизый базальт и чёрное стекло с синим отливом, внутри жар, и он всегда виден через щель.
Земля здесь тёмно-бурая, поэтому камень холодный, сине-фиолетовый, а верхние грани засыпаны светлым пеплом: силуэт отделяется от земли сверху, а от неба снизу. Жар идёт слоями: красная корка, оранжевый край, жёлтая середина.
Декор светится только из глубины. Препятствия горят широко: по ним лава течёт снаружи полосами. Идущий по трассе видит сторону +Y, поэтому препятствия и вулкан хороши с обеих сторон, а титан ворот смотрит навстречу саням."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from scipy.spatial import SphericalVoronoi

K = Kit('lava', {'Ash': '#EADFDB', 'AshD': '#B3A3AE', 'Slate': '#5F5F92', 'SlateL': '#8584BC', 'SlateD': '#38355F', 'Obs': '#2B2346', 'ObsL': '#4A66D8', 'ObsV': '#7A4BC4', 'Char': '#4C2F3C', 'CharL': '#7A4A50', 'Red': '#E02F1B', 'RedD': '#8E1524', 'Or': '#FF7420',
    'Sulf': '#F7DD55', 'Glow': '#FFAE1C', 'GlowRed': '#FF4E12', 'GlowHot': '#FFE88A'})
TAU = 2 * math.pi

def spline(pts):
    """Гладкая кривая ровно через точки: функция доли длины 0..1."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def tube(m, pts, r, color, n=10, sides=6, tip=False, group='hard', **k): m.pipe(spline(pts), r if callable(r) else (lambda s: r), [color], 'Body', group, n=n, sides=sides, tip=tip, **k)

def rings(m, G, color, group='hard', caps=(True, True), closed=True, top=None):
    """Оболочка по кольцам точек (кольцо из одной точки: макушка). color: имя или функция(i пояс, j грань). Развёрнута наружу по объёму. top: цвет плоской крышки из n - 2 треугольников."""
    f = color if callable(color) else (lambda i, j: color); tr = []
    for i in range(len(G) - 1):
        a, b = G[i], G[i + 1]; n = max(len(a), len(b))
        for j in range(n if closed else n - 1):
            k = (j + 1) % n; c = f(i, j)
            if len(b) == 1: tr.append((c, (a[j], a[k], b[0])))
            elif len(a) == 1: tr.append((c, (a[0], b[k], b[j])))
            elif np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-9: tr += [(c, (a[j], a[k], b[k])), (c, (a[j], b[k], b[j]))]
            else: tr += [(c, (a[j], a[k], b[j])), (c, (a[k], b[k], b[j]))]
    for q, i, fl in ((G[0], 0, True), (G[-1], len(G) - 2, False)):
        if len(q) > 2 and not fl and top: tr += [(top, (q[0], q[j], q[j + 1])) for j in range(1, len(q) - 1)]
        elif len(q) > 2 and caps[0 if fl else 1]: o = sum(q) / len(q); tr += [(f(i, j), (o, q[(j + 1) % len(q)], q[j]) if fl else (o, q[j], q[(j + 1) % len(q)])) for j in range(len(q))]
    o = sum(sum(q) for q in G) / sum(len(q) for q in G); vol = sum(np.dot(p[0] - o, np.cross(p[1] - o, p[2] - o)) for _, p in tr)
    for c, p in tr: m.t.append([c, np.array(p if vol > 0 else (p[0], p[2], p[1]), float), [{'Body': 1.0}] * 3, group])

def strip(m, L, R, color, out, group='lava', lift=0.0):
    """Лента по двум рядам точек (река лавы), лицом в сторону out. lift: середина приподнята, цвета (край, середина)."""
    c = color if isinstance(color, tuple) else (color, color); M = [(A(*a) + A(*b)) / 2 + unit(A(*out)) * lift for a, b in zip(L, R)]
    for P, Q, col in ((L, M, c[1]), (M, R, c[1])):
        for i in range(len(P) - 1):
            for t in ((P[i], P[i + 1], Q[i + 1]), (P[i], Q[i + 1], Q[i])): t = np.array(t, float); t = t if np.cross(t[1] - t[0], t[2] - t[0]) @ A(*out) > 0 else t[[0, 2, 1]]; m.t.append([col, t, [{'Body': 1.0}] * 3, group])

def circ(r, z, n, a0=0.0): return [A(r * math.cos(TAU * (j + a0) / n), r * math.sin(TAU * (j + a0) / n), z) for j in range(n)] if r > 1e-6 else [A(0, 0, z)]

def basalt(c, n): return 'Ash' if n[2] > .62 else 'SlateL' if n[2] > .25 else 'SlateD' if n[2] < -.3 or n[0] < -.55 else 'Slate'
def glass(c, n): return 'AshD' if n[2] > .8 else 'ObsL' if n[0] > .45 else 'ObsV' if n[0] < -.55 else 'Obs'

def recol(m, n0, f):
    for t in m.t[n0:]: P = t[1]; t[0] = f(P.mean(0), unit(np.cross(P[1] - P[0], P[2] - P[0])))

def boulder(m, at, size, seed=1, n=18, rot=(0, 0, 0), flat=-.6, col=basalt, group='rock'): m.stone(at, size, col, seed, n, rot, flat, group=group)

def hexcol(m, x, y, r, h, top='Ash', side=('Slate', 'SlateD', 'SlateL'), z=0.0, spin=0.0, slope=(0, 0), bands=(), lean=(0, 0), bev=.18):
    """Базальтовый шестигранник: скошенная макушка с фаской. bands [(низ, верх, цвет)] светящиеся пояса."""
    q = lambda k, zz, s=0: [A(x + r * k * math.cos(TAU * (j + spin) / 6) + lean[0] * (zz - z) / h, y + r * k * math.sin(TAU * (j + spin) / 6) + lean[1] * (zz - z) / h, zz + s * r * (slope[0] * math.cos(TAU * (j + spin) / 6) + slope[1] * math.sin(TAU * (j + spin) / 6))) for j in range(6)]
    Z = [(z, 1, None)]; [Z.extend([(a, 1, c), (b, 1, None)]) for a, b, c in bands]; G = [q(1, Z[0][0])] + [q(k, a) for a, k, _ in Z[1:]] + [q(1, z + h - bev * r, 1), q(1 - bev, z + h, 1)]; C = [None] + [c for _, _, c in Z[1:]] + [top]
    rings(m, G, lambda i, j: C[i] if C[i] else side[(j + i) % len(side)] if len(side) > 3 else side[(0, 2, 0, 1, 1, 2)[j]], 'hex', (False, True))

def pool(m, R, h, at=(0, 0, 0), n=9, seed=1, sq=1.0, cols=('RedD', 'GlowRed', 'Glow')):
    """Лужа лавы: тёмная корка по краю, внутри светлее."""
    rnd = np.random.default_rng(seed); k = [rnd.uniform(.86, 1.12) for _ in range(n)]; f = lambda s, z: [A(p[0] * s * k[j], p[1] * s * k[j] * sq, z) + A(*at) for j, p in enumerate(circ(R, 0, n))]
    rings(m, [f(1, -.05), f(.93, h), f(.76, h * .8), f(.42, h * .9), [A(0, 0, h) + A(*at)]], lambda i, j: cols[(0, 0, 1, 2)[i]], 'pool', (False, False))

def flow(m, pts, w, t=.5, cols=('GlowRed', 'Glow'), group='lava', out=(0, 0, 1)):
    """Поток лавы по точкам: валик с красными краями и жёлтой серединой. w ширина или функция доли, out куда смотрит верх в начале (дальше поворачивается вместе с потоком)."""
    P = [A(*p) for p in pts]; n = len(P); G = []; u = unit(A(*out)); X = None
    for i in range(n):
        d = unit(P[min(n - 1, i + 1)] - P[max(0, i - 1)]); x = np.cross(d, u); x = unit(x) if np.linalg.norm(x) > .2 else X; u = unit(np.cross(x, d)); X = x; k = (w(i / (n - 1)) if callable(w) else w) / 2
        G.append([P[i] - x * k - u * t * .5, P[i] - x * k * .8 + u * t * .6, P[i] - x * k * .38 + u * t, P[i] + x * k * .38 + u * t, P[i] + x * k * .8 + u * t * .6, P[i] + x * k - u * t * .5])
    n0 = len(m.t); f = lambda i, j: cols[1] if j == 2 else cols[0]
    for i in range(n - 1):
        for j in range(6):     # последняя полоса это спина: поток свисает со ступеней, и сзади его тоже видно
            a, b, c, e = G[i][j], G[i + 1][j], G[i + 1][(j + 1) % 6], G[i][(j + 1) % 6]; q = (a + b + c + e) / 4 - (P[i] + P[i + 1]) / 2
            for tr in ((a, b, c), (a, c, e)): tr = np.array(tr); m.t.append([f(i, j), tr if np.cross(tr[1] - tr[0], tr[2] - tr[0]) @ q > 0 else tr[[0, 2, 1]], [{'Body': 1.0}] * 3, group])
    for q, o in ((G[0], P[0] - P[1]), (G[-1], P[-1] - P[-2])):
        for j in range(1, 5): tr = np.array((q[0], q[j], q[j + 1])); m.t.append([cols[0], tr if np.cross(tr[1] - tr[0], tr[2] - tr[0]) @ o > 0 else tr[[0, 2, 1]], [{'Body': 1.0}] * 3, group])

def shell(m, n0):
    """Поверхность камня, добавленного после n0: функция(точка внутри, направление) -> (точка, нормаль)."""
    h = ConvexHull(np.concatenate([t[1] for t in m.t[n0:]])); E = h.equations
    def on(o, d):
        o, d = A(*o), unit(A(*d)); a = E[:, :3] @ d; b = -(E[:, :3] @ o + E[:, 3]); t = np.where(a > 1e-6, b / np.maximum(a, 1e-6), 1e9); i = np.argmin(t); return o + d * t[i], E[i, :3]
    return on

def crack(m, on, o, dirs, w=.35, col='Glow', group='crack', fine=2):
    """Трещина по камню: ломаная через направления dirs, острые концы. Точки ложатся на каждую грань, поэтому полоса не тонет."""
    D = [unit(A(*d)) for d in dirs]; T = np.linspace(0, len(D) - 1, (len(D) - 1) * fine + 1); C = []
    for t in T: i = min(int(t), len(D) - 2); C.append(D[i] * (1 - t + i) + D[i + 1] * (t - i))
    Q = [on(o, d) for d in C]; n = len(Q); L, R = [], []; O = A(*o)
    for i, (p, k) in enumerate(Q):
        d = unit(Q[min(n - 1, i + 1)][0] - Q[max(0, i - 1)][0]); x = unit(np.cross(d, k)); g = w * (.1 if i in (0, n - 1) else 1.15 if i % (2 * fine) == fine else .8)
        for S, e in ((L, -1), (R, 1)): q, nq = on(o, p + x * g * e - O); S.append(q + unit(nq + k) * (.05 + .22 * w))
    for i in range(n - 1):
        k = unit(Q[i][1] + Q[i + 1][1])
        for t in ((L[i], L[i + 1], R[i + 1]), (L[i], R[i + 1], R[i])): t = np.array(t); m.t.append([col, t if np.cross(t[1] - t[0], t[2] - t[0]) @ k > 0 else t[[0, 2, 1]], [{'Body': 1.0}] * 3, group])

def half(m, at, size, s, lean, seed=1, n=26, col=basalt, open_=.0):
    """Половина расколотого камня: скол смотрит на -X * s, на сколе слои жара от корки к середине. lean наклон наружу."""
    rnd = np.random.default_rng(seed); g = (1 + 5 ** .5) / 2; i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = TAU * i / g; P = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) * rnd.uniform(.86, 1.1, (n, 1)); P[:, 0] = np.maximum(P[:, 0] + .12, 0); P[:, 2] = np.maximum(P[:, 2], -.72); P = P * A(*size); h = ConvexHull(P); n0 = len(m.t)
    m.faces(P, [tuple(q) for q in h.simplices], lambda c, k: 'Red' if k[0] < -.93 else 'x', group='rock'); m.t[n0:] = [t for t in m.t[n0:] if t[0] == 'x' or True]
    q = P[P[:, 0] < 1e-6][:, 1:]; c = q[ConvexHull(q).vertices]; o = c.mean(0)
    for k, x, cl in ((.84, -.22, 'GlowRed'), (.62, -.4, 'Glow'), (.34, -.55, 'GlowHot')): r = [A(x, *(o + (p - o) * k)) for p in c]; b = [A(0, *(o + (p - o) * min(1, k * 1.08))) for p in c]; rings(m, [b, r], cl, 'core', (False, True))
    if s < 0:
        for t in m.t[n0:]: t[1] = (t[1] * A(-1, 1, 1))[[0, 2, 1]]
    m.turn(n0, (0, lean * s, 0), at, about=(0, 0, -.72 * size[2]))
    for t in m.t[n0:]:
        if t[0] == 'x': t[0] = col(t[1].mean(0), unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])))

def plates(m, c, R, n, seed, h, gap=.86, cols=('RedD', 'Red'), top=('Slate', 'SlateD')):
    """Шар в плитах: ячейки Вороного на сфере, между ними щели. cols: низ бока, скос; top: цвета плит по очереди."""
    rnd = np.random.default_rng(seed); i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = TAU * i * 2 / (1 + 5 ** .5); P = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) + rnd.normal(0, .16, (n, 3)); P /= np.linalg.norm(P, axis=1)[:, None]
    for _ in range(3):
        v = SphericalVoronoi(P); v.sort_vertices_of_regions(); P = P * .45 + np.array([unit(sum(v.vertices[r])) for r in v.regions]) * .55; P /= np.linalg.norm(P, axis=1)[:, None]
    v = SphericalVoronoi(P); v.sort_vertices_of_regions()
    for k, r in enumerate(v.regions):
        q = [v.vertices[j] for j in r]; q = [p for j, p in enumerate(q) if np.linalg.norm(p - q[j - 1]) > .2]; o = unit(sum(q)); f = lambda s, z: [unit(o + (p - o) * s) * z + A(*c) for p in q]; rings(m, [f(gap, R - .1), f(gap * .97, R + h * .65), f(gap * .74, R + h)], lambda i, j: cols[i], 'plate', (False, True), top=top[k % len(top)])

def wisp(m, pts, w, t, col=glass, n=7, sides=6, group='glass', root=.7, belly=.28):
    """Застывший язык пламени: идёт точно через точки, живот внизу, кончик загнут."""
    n0 = len(m.t); f = spline(pts); r = lambda s: w * ((root + (1 - root) * math.sin(math.pi / 2 * s / belly)) if s < belly else math.cos(math.pi / 2 * ((s - belly) / (1 - belly)) ** 1.25)); m.pipe(f, r, ['Obs'], 'Body', group, n=n, sides=sides, squash=t / w)
    if callable(col): recol(m, n0, col)
    else:
        for t_ in m.t[n0:]: t_[0] = col

@K.prop
def lava_a(m):
    """Обсидиановый столб: пламя, которое застыло чёрным стеклом. Языки закручены ветром в одну сторону, между ними ещё горит сердцевина, у корней бегут ручейки жара."""
    wisp(m, [(-1.0, .3, 0), (-2.6, .4, 5), (-.6, .3, 11), (2.6, 0, 16), (1.8, 0, 21), (-1.6, 0, 26)], 3.0, 2.5, n=10); wisp(m, [(3.0, -.6, 0), (4.6, -.9, 4.5), (3.0, -1.1, 9), (4.4, -1.2, 13.5), (7.6, -1.2, 17)], 1.95, 1.7, n=8)
    wisp(m, [(-3.4, -1.2, 0), (-5.0, -1.8, 4), (-4.0, -2.0, 8), (-6.4, -2.2, 12.5)], 1.7, 1.5, n=6); wisp(m, [(.6, 2.6, 0), (1.8, 3.6, 4), (.4, 3.6, 8.5), (2.8, 4.0, 12.5)], 1.7, 1.5, n=6); wisp(m, [(-2.4, .2, 7.5), (-4.6, 0, 10), (-3.6, 0, 13), (-5.4, 0, 16)], 1.15, 1.0, n=5, sides=5); wisp(m, [(4.6, 1.4, 0), (6.4, 1.8, 3), (6.2, 2.0, 5.6), (8.2, 2.2, 8)], 1.2, 1.1, n=5, sides=5)
    wisp(m, [(.2, -2.4, 0), (-.8, -3.2, 3.5), (.6, -2.9, 7.5), (-.4, -2.6, 11)], 1.5, 1.2, 'Glow', 5, 5, 'fire'); wisp(m, [(-2.4, 2.0, 0), (-3.2, 2.7, 3.4), (-1.8, 2.7, 6.6), (-3.0, 2.8, 10)], 1.4, 1.2, 'Glow', 5, 5, 'fire'); wisp(m, [(1.4, -1.6, 8), (2.2, -1.7, 11), (.6, -1.5, 14.5)], 1.0, .8, 'GlowRed', 4, 5, 'fire')
    n0 = len(m.t); boulder(m, (.4, .2, 0), (6.8, 5.4, 1.8), 3, 26, flat=-.05); on = shell(m, n0)
    for a in (250, 95, 175, 320): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); crack(m, on, (0, 0, 0), [(c * k + .12 * (-1) ** i * s_, s_ * k - .12 * (-1) ** i * c, z) for i, (k, z) in enumerate(((.45, 1), (.7, .7), (.9, .45), (1, .12)))], .34)
    for x, y, a in ((-4.6, 2.6, 1.0), (3.4, -3.6, 1.2), (-2.0, -4.4, .8)): boulder(m, (x, y, .9), (a, a * .9, a * .9), int(9 + x), 10, col=glass)

@K.prop
def lava_b(m):
    """Обугленное дерево: толстый скрученный ствол с огнём в дупле, крона-облака из тлеющих углей. Сверху угли в пепле, снизу раскалены, из них рвутся язычки."""
    tube(m, [(-1.6, 0, -.3), (-.6, 0, 2.6), (1.4, 0, 5.2), (.6, 0, 8.2), (-1.0, 0, 10.6)], lambda s: 2.3 - 1.35 * s ** .7, 'Char', 7, 8); tube(m, [(1.2, 0, 5.4), (3.6, -.4, 6.8), (5.0, -.6, 8.8)], lambda s: 1.05 - .4 * s, 'Char', 4, 5); tube(m, [(.2, .2, 7.6), (-2.6, .9, 8.2), (-4.4, 1.2, 9.6)], lambda s: .9 - .3 * s, 'Char', 4, 5); recol(m, 0, lambda c, n: 'CharL' if n[2] > .2 or n[0] > .5 else 'Char')
    for a, l in ((20, 3.4), (100, 3.0), (170, 3.6), (250, 3.0), (315, 3.4)): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); m.lock([(-1.4 + c * .8, s_ * .8, 2.0), (-1.4 + c * l * .7, s_ * l * .7, 1.0), (-1.4 + c * l, s_ * l, -.3)], .95, .8, (0, 0, 1), ['Char'], 'Body', 'root', n=2, sides=5, w0=.9, peak=.1, mirror=False)
    coal = lambda c, n: 'Ash' if n[2] > .5 else 'Glow' if n[2] < -.5 else 'GlowRed' if n[2] < -.12 else 'CharL' if n[0] < -.1 else 'Red'
    for x, y, z, a, b, c, sd, k in ((-1.4, 0, 12.4, 3.7, 3.2, 2.3, 1, 30), (5.3, -.7, 9.9, 2.8, 2.6, 1.8, 2, 24), (-5.1, 1.3, 10.6, 2.7, 2.5, 1.7, 3, 24), (1.9, 1.5, 13.4, 2.4, 2.1, 1.6, 5, 22), (-2.4, -2.0, 11.0, 1.7, 1.5, 1.2, 6, 16), (3.4, .9, 11.2, 1.5, 1.4, 1.1, 7, 16)): boulder(m, (x, y, z), (a, b, c), sd, k, flat=-.7, col=coal, group='coal')
    for x, y, z, h, l in ((-1.6, -.3, 13.6, 2.3, 1.0), (5.5, -.8, 10.8, 2.6, .9), (-5.4, 1.2, 11.4, 2.4, -.8), (2.2, 1.6, 13.8, 1.7, .7)):
        for q, u, cl, k in ((1, .7, 'GlowRed', 1), (.6, 1.1, 'Glow', .72)): wisp(m, [(x, y, z - .3), (x - l * .5, y, z + h * .5 * k), (x + l * k, y, z + h * k)], 1.0 * q, 1.0 * u, cl, 3, 4, 'fire')
    for q in (1, -1): n = 8; o = [A(-.55 + .42 * (z / 2) + x, q * 1.98, 2.7 + z) for x, z in [((1.15 + .15 * (j % 2)) * math.cos(TAU * j / n), (1.9 - .25 * (j % 2)) * math.sin(TAU * j / n)) for j in range(n)]]; c = sum(o) / n; rings(m, [[p - A(0, q * .7, 0) for p in o], [p + A(0, q * .16, 0) for p in o], [c + (p - c) * .7 + A(0, q * .16, 0) for p in o], [c + (p - c) * .62 - A(0, q * .2, 0) for p in o], [c - A(0, q * .2, 0)]], lambda i, j: ('Char', 'CharL', 'GlowRed', 'Glow')[i], 'hollow', (False, False))
    n0 = len(m.t); boulder(m, (-1.2, 0, 0), (4.8, 4.2, 1.1), 4, 20, flat=-.05)

@K.prop
def lava_c(m):
    """Базальтовая лестница: соты из шестигранных столбов поднимаются к одному, расплавленному внутри, и с него на две стороны по ступеням льётся лава."""
    R = 1.62; g = [(0, 0, 11.2), (1, 0, 9.4), (0, 1, 8.8), (-1, 1, 9.8), (-1, 0, 7.4), (0, -1, 6.6), (1, -1, 7.8), (2, -1, 5.4), (2, 0, 4.2), (1, 1, 5.8), (-2, 1, 5.0), (-2, 2, 3.0), (-1, 2, 5.4), (0, 2, 3.6), (-1, -1, 3.6), (0, -2, 2.6), (1, -2, 3.8), (3, -1, 2.4)]
    for i, (a, b, h) in enumerate(g): hexcol(m, R * 1.74 * (a + b * .5), R * 1.51 * b, R, h, 'GlowHot' if i == 0 else 'Ash', spin=.5, slope=(.12 * ((i * 7) % 3 - 1), .1 * ((i * 5) % 3 - 1)) if i and (a, b) not in ((0, -1), (0, -2), (0, 1), (0, 2)) else (0, 0), bev=.2)
    for q, hs in ((-1, (6.6, 2.6)), (1, (8.8, 3.6))):
        x = lambda y: .5 * y * .575; Y = [.6, 1.5, 1.9, 2.0, 2.8, 4.1, 4.45, 4.55, 5.2, 5.9]; Z = [11.2, 11.15, 10.4, hs[0] + .9, hs[0] + .1, hs[0], hs[0] - .6, hs[1] + .7, hs[1], hs[1] - .1]
        flow(m, [(x(q * y) * 2, q * y, z) for y, z in zip(Y, Z)] + [(q * 3.9, q * 6.3, .8), (q * 4.0, q * 6.7, .2)], lambda s: 1.7 + .4 * s, .4)
    for q in (1, -1): pool(m, 2.4, .5, (q * 4.0, q * 6.2, 0), 7, 3, .7)

def slabs(m, sides, tops, puff):
    """Лава застыла и вздыбилась плитами, между плитами светится жар. Шов приходится на щель, поэтому стык не виден. sides: разрезы и изломы плит на двух склонах, tops: верхние плиты (от, до, высота, наклон), puff: где дымок."""
    prof = [A(-4.5, 0, 0), A(-2.3, 0, 3.3), A(2.0, 0, 3.6), A(4.5, 0, 0)]; L = 10.3; B = [{'Body': 1.0}] * 3; y = A(0, L, 0)
    def face(c, t, o): t = np.array(t); m.t.append([c, t if np.cross(t[1] - t[0], t[2] - t[0]) @ A(*o) > 0 else t[[0, 2, 1]], B, 'core'])
    for i in range(3): a, b = prof[i], prof[i + 1]; [face(('GlowRed', 'Glow', 'GlowRed')[i], t, (a + b) / 2) for t in ((a - y, b - y, b + y), (a - y, b + y, a + y))]
    for s in (1, -1): [face('GlowRed', [q + y * s for q in (prof[0], prof[i], prof[i + 1])], (0, s, 0)) for i in (1, 2)]
    S = lambda u: prof[int(min(2, u))] * (1 - (u - int(min(2, u)))) + prof[int(min(2, u)) + 1] * (u - int(min(2, u))); e = .2
    def plate(q, n, h, tilt, col, bevel):
        c = np.mean(q, 0); pt = lambda k, f: [S(a) + A(0, b, 0) + unit(A(*n)) * max(-.1, f * (h + tilt[0] * (b - c[1]) + tilt[1] * (a - c[0]))) for a, b in ((c + (np.array(p) - c) * k) for p in q)]; rings(m, [pt(1, -.05), pt(.97, .7), pt(.76, 1)] if bevel else [pt(1, -.05), pt(.84, 1)], lambda i, w: ('RedD' if bevel else 'SlateD') if i == 0 else 'SlateL', 'plate', (False, True), top=col)
    for f, n, (cut, bend) in zip((0, 2), ((-.8, 0, .55), (.82, 0, .55)), sides):
        for k in range(4):
            a, b = cut[k] + e, cut[k + 1] - e; da, db = (bend[k - 1] if k else 0), (bend[k] if k < 3 else 0); lo, hi = (.03, .95) if f == 0 else (2.97, 2.05); q = [(lo, a - da * .5), (hi, a + da), (hi, b + db), (lo + (hi - lo) * .45, b + db * .2 + .1 * (k < 3)), (lo, b - db * .5)]; plate(q, n, (.7, 1.3, .5, 1.0)[(k + f) % 4], (0, 0), ('Slate', 'SlateL', 'SlateD', 'Slate')[(k + f) % 4], False)
    for k, (y0, y1, h, t) in enumerate(tops):
        c = (y0 + y1) / 2; p, q = (0, .8, -1.0, .9, -.8)[k], (.8, -1.0, .9, -.8, 0)[k] * (k < len(tops) - 1); o = (0, .1, -.06, .08, 0)[k] * (k < len(tops) - 1); plate([(1.06 + o, y0 + e - p), (1.84 + o, y0 + e + p), (1.94 + o * .5, c + (.7 if k % 2 else -.5)), (1.84 + o, y1 - e + q), (1.06 + o, y1 - e - q), (1.02 + o * .5, c)][:6 - k % 2], (0, 0, 1), h, t, ('Ash', 'AshD')[k == 2], True)
    wisp(m, [A(2.2, .2, 3.2) + A(*puff), A(3.0, .5, 4.8) + A(*puff), A(2.2, .2, 6.6) + A(*puff)], 1.0, .85, glass, 3, 3)
    for t in m.t: t[1][:, 2] = np.maximum(t[1][:, 2], 0); t[1][:, 0] = np.clip(t[1][:, 0], -4.5, 4.5); t[1][:, 1] = np.clip(t[1][:, 1], -L, L)

@K.prop
def lava_side(m):
    """Вал: пять плит гребнем."""
    slabs(m, (((-10.3, -5.9, .7, 4.4, 10.3), (.9, -1.0, 1.1)), ((-10.3, -4.7, -1.0, 5.5, 10.3), (-1.0, .9, -1.1))), ((-10.3, -6.6, .9, (.08, .4)), (-6.6, -1.8, 1.7, (-.24, -.3)), (-1.8, 1.6, .7, (0, .5)), (1.6, 6.4, 1.8, (.24, .4)), (6.4, 10.3, .9, (-.05, -.4))), (0, 0, 0))

@K.prop
def lava_side2(m):
    """Вал: одна плита встала дыбом, рядом широкая просела."""
    slabs(m, (((-10.3, -7.4, -2.2, 3.4, 10.3), (-1.0, 1.1, -.9)), ((-10.3, -6.0, 1.2, 4.6, 10.3), (1.0, -1.0, .9))), ((-10.3, -4.6, 1.1, (-.12, .3)), (-4.6, .4, 2.6, (.3, -.5)), (.4, 6.2, .6, (.05, .3)), (6.2, 10.3, 1.4, (-.2, -.3))), (0, 5.4, -.6))

@K.prop
def lava_bit1(m):
    """Каменная жеода раскололась, внутри ещё горячо; рядом осколок обсидиана."""
    for s, l, sd in ((1, 16, 3), (-1, 24, 5)): half(m, (s * .14, 0, 1.0), (1.35, 1.3, 1.45), s, l, sd, 14)
    wisp(m, [(-1.5, .9, 0), (-1.7, 1.0, 1.0), (-2.0, 1.15, 1.9)], .7, .6, glass, 3, 4)

@K.prop
def lava_bit2(m):
    """Огонёк на углях: язычки закручены в одну сторону, внутри белый жар."""
    m.puff((0, 0, -.3), (1.7, 1.55, 1.1), lambda i, j, c, n: 'AshD' if i else 'Char', 7, low=.2, n=2, wob=.1)
    m.flame((0, 0, .5), 2.8, .85, ((.13, 'GlowRed'), (.38, 'GlowHot'), (.63, 'Glow'), (9, 'GlowRed')), (.5, 0), .5, 6, 4)     # брюхо светлое, к кончику остывает
    for i, (h, r) in enumerate(((1.7, .55), (2.1, .6))): a = TAU * i / 2 + .5; m.flame((.95 * math.cos(a), .95 * math.sin(a), .4), h, r, ((.17, 'RedD'), (.5, 'Glow'), (9, 'GlowRed')), (.55 * math.cos(a + .9), .55 * math.sin(a + .9)), .5, 6, 3, seed=i)

@K.prop
def lava_o1(m):
    """Препятствие: глыба лопнула пополам, скол светится слоями от корки до белого жара, между половинами бьёт пламя, на обе стороны льётся лава."""
    for s, sd, sz, z in ((1, 2, (4.0, 4.1, 5.5), 3.8), (-1, 7, (3.8, 3.9, 4.6), 3.2)):
        n1 = len(m.t); half(m, (s * .7, 0, z), sz, s, 15, sd, 30); on = shell(m, n1); o = (s * 2.4, 0, 3.4)
        for q in (1, -1): crack(m, on, o, [(s * .4, q * 1, 1.1), (s * .8, q * 1, .5), (s * .6, q * 1, .05), (s * 1.0, q * .9, -.5)], .34); crack(m, on, o, [(s * .8, q * 1, .5), (s * 1.3, q * .6, .45), (s * 1.5, q * .2, .8)], .28)
    boulder(m, (0, 0, 1.0), (2.2, 3.6, 2.4), 5, 18, col=lambda c, n: 'GlowHot' if n[2] > .5 else 'Glow', group='core')
    for q in (1, -1): flow(m, [(0, q * 2.0, 3.6), (0, q * 3.3, 2.7), (.1, q * 3.6, 1.2), (0, q * 4.0, .3)], lambda s: 1.6 + 1.2 * s, .5); pool(m, 2.4, .5, (0, q * 3.0, 0), 8, 4, .55)
    for x, y, h, w in ((-.2, .2, 6.8, 1.35), (-1.0, -1.4, 4.8, .95), (.7, 1.6, 4.4, .9)): wisp(m, [(x, y, 3.0), (x - .6, y, 3.0 + h * .5), (x + .6, y, 3.0 + h)], w, w * .8, 'GlowRed', 4, 5, 'fire'); wisp(m, [(x, y, 3.0), (x - .4, y, 3.0 + h * .35), (x + .2, y, 3.0 + h * .72)], w * .7, w * .95, 'Glow', 3, 4, 'fire')
    for x, y, a, sd in ((3.7, 2.4, 1.6, 1), (3.8, -2.3, 1.5, 2), (-4.0, 2.0, 1.4, 3), (-3.8, -2.4, 1.6, 4)): boulder(m, (x, y, .8), (a, a * .9, a), sd, 10)

@K.prop
def lava_o2(m):
    """Препятствие: три толстых базальтовых столба в раскалённых поясах, в макушках чаши с лавой, она переливается через край."""
    for x, y, r, h, sp, B, l in ((.3, 0, 2.5, 9.2, .5, ((1.6, 2.5), (4.2, 5.1), (6.6, 7.5)), (.3, 0)), (-3.1, .9, 2.0, 6.3, .3, ((1.3, 2.1), (3.7, 4.5)), (-.3, 0)), (3.4, -.7, 1.9, 4.9, .8, ((1.2, 2.0), (3.2, 4.0)), (.4, 0))):
        hexcol(m, x, y, r, h, 'Ash', spin=sp, bands=[(a, b, 'GlowRed') for a, b in B], lean=l, bev=.24); X, Y = x + l[0], y + l[1]; m.cyl((X, Y, h - .1), (X, Y, h + .16), r * .66, r * .6, 'Glow', 6, spin=sp)
        for q in (1, -1): a = math.radians(q * 90 + 22 * (x > 1) - 18 * (x < -1)); c, s_ = math.cos(a), math.sin(a); f = lambda k, z: (X + c * r * k - l[0] * (h - z) / h, Y + s_ * r * k, z); flow(m, [f(.45, h + .1), f(.95, h + .1), f(1.02, h - .6), f(1.02, h * .62), f(1.02, h * .46)], lambda s: 1.7 - .5 * s, .4)
    boulder(m, (0, 0, 0), (5.5, 4.2, 1.3), 8, 24, flat=-.05)
    for x, y, a in ((-2.2, -2.6, 1.4), (2.4, 2.5, 1.5), (-4.3, -1.2, 1.0)): boulder(m, (x, y, .9), (a, a, a), int(20 + x), 10)

@K.prop
def lava_r(m):
    """Катится: раскалённый шар в плитах корки, жар светится во все щели. Ось Y, центр (0, 0, 5)."""
    m.stone((0, 0, 5), (4.1, 4.1, 4.1), 'Glow', 2, 42, flat=-9, group='core'); plates(m, (0, 0, 5), 4.15, 19, 5, .87, .83)

@K.prop
def lava_s(m):
    """Гейзер-кратер: каменное кольцо в минеральных ступенях, край рваный, жерло открыто на 7 studs, со дна светит, через край бежит кипяток лавы."""
    n = 18; rnd = np.random.default_rng(9); wv = lambda j, a, b: .05 * math.sin(TAU * j * 3 / n + a) + .035 * math.sin(TAU * j * 5 / n + b); top = [.48 * math.sin(TAU * j * 2 / n + 1) + .26 * math.sin(TAU * j * 5 / n) for j in range(n)]
    P = ((5.65, 0, 0), (5.4, .9, .25), (4.9, 1.15, .3), (4.72, 1.95, .6), (4.35, 2.2, .7), (4.2, 3.0, 1), (3.9, 3.25, 1), (3.6, 2.8, .9), (3.5, .7, 0)); C = ('Slate', 'Sulf', 'Slate', 'Or', 'SlateD', 'Ash', 'Red', 'GlowRed')
    rings(m, [[A(p[0], p[1], 0) * (1 + wv(j, i * .9, i * 1.7) if i < 6 else 1) + A(0, 0, max(0, z + top[j] * k)) for j, p in enumerate(circ(r, 0, n))] for i, (r, z, k) in enumerate(P)], lambda i, j: ('Slate', 'SlateL', 'SlateD')[(j * 7 + i) % 3] if C[i] == 'Slate' else C[i], 'crater', (False, False)); m.cyl((0, 0, .5), (0, 0, .75), 3.6, 3.6, 'Glow', 12); m.cyl((0, 0, .7), (0, 0, .95), 2.0, 1.7, 'GlowHot', 8)
    for a, w in ((75, 1.5), (205, 1.2), (318, 1.7)): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); h = float(np.interp((a / 360 * n) % n, range(n + 1), top + top[:1])); flow(m, [(c * r, s_ * r, z + h * k) for r, z, k in ((3.55, 3.0, 1), (4.15, 3.2, 1), (4.6, 2.1, .7), (4.95, 1.9, .6), (5.2, 1.0, .3), (5.6, .8, .2), (5.8, .1, 0))], lambda s: w * (.8 + .4 * s), .3)
    for a, k in ((35, 1.2), (150, 1.5), (262, 1.3)): boulder(m, (4.8 * math.cos(math.radians(a)), 4.8 * math.sin(math.radians(a)), .5), (k, k, k), a, 10, col=glass)

@K.prop
def lava_gate(m):
    """Титан держит въезд: каменный великан навис над дорогой и упёрся кулаками в землю по сторонам. Плечи и голова это перемычка, руки это столбы. Тело сложено из огромных базальтовых глыб, в стыках видно раскалённую сердцевину, с локтей стекает лава, на плечах лежит пепел, вдоль хребта гребень обсидианового пламени. Смотрит навстречу саням (+Y)."""
    for s in (1, -1):
        X = lambda *p: A(p[0] * s, p[1], p[2]); path = []
        tube(m, [X(38.6, 0, 3), X(38.6, -1, 14), X(38.0, -2, 25), X(33, -2, 32), X(24, -1.5, 34), X(12, -1, 33), X(0, -1, 32)], lambda t: 4.4 + .8 * t, 'Glow', 10, 6, group='core')
        for (x, y, z), a, sd, n in (((38.5, .4, 5.0), (6.3, 8.4, 5.6), 11, 24), ((38.6, -.6, 15.4), (6.3, 7.9, 7.4), 12, 26), ((38.2, -1.8, 26.2), (6.4, 7.2, 6.4), 14, 24), ((28.6, -1.8, 34.6), (11.2, 10.6, 7.0), 15, 32), ((12.2, -.4, 32.0), (8.4, 9.0, 6.4), 16, 24)):
            n0 = len(m.t); boulder(m, X(x, y, z), a, sd, n, flat=-.8)
            if s < 0: # левая рука зеркалом: проём ровный
                for t in m.t[n0:]: t[1] = ((t[1] - X(x, y, z)) * A(-1, 1, 1) + X(x, y, z))[[0, 2, 1]]
                recol(m, n0, basalt)
            for t in m.t[n0:]: # проём 64 x 24 свободен
                q = t[1]
                if x > 35: q[:, 0] = s * np.maximum(np.abs(q[:, 0]), 32.2)
                else: q[:, 2] = np.maximum(q[:, 2], 24.6)
            on = shell(m, n0)
            if sd in (15, 12, 14):
                for q in ((1, -1) if sd == 15 else (-1,)): crack(m, on, X(x, y, z), [(-.7 * s, q, .8), (-.1 * s, q, .4), (-.35 * s, q, .05), (.3 * s, q, -.45)], .08 * a[0], 'GlowRed'); crack(m, on, X(x, y, z), [(-.1 * s, q, .4), (.5 * s, q, .5), (.8 * s, q, .2)], .055 * a[0], 'GlowRed')
            if sd < 15: path = [on(X(x, y, z), (.05 * s, 1, .5)), on(X(x, y, z), (.05 * s, 1, -.4))] + path
        flow(m, [X(38.2, 3.0, 31.6)] + [p + A(0, 1.0, .2) for p, k in path[:-1]] + [X(38.8, 12.0, 5.0), X(38.8, 12.2, .6)], lambda t: 3.2 + 1.6 * t, .9, out=(0, 1, .6)); pool(m, 5.4, .9, X(39, 12.4, 0), 9, 4, .8)
        for i in range(4): m.box(X(33.9 + 3.1 * i, 8.6 - .5 * abs(i - 1.5), 2.9), (2.9, 5.6, 5.8 - .5 * abs(i - 1.5)), 'SlateL' if i % 2 else 'Slate', (-6, 0, (i - 1.5) * -4 * s), 0, (.8, .72), (0, -.6))
        for x, y, z, h, w, l in ((20.5, -5, 38.5, 6, 3.0, 2.5), (30.5, -5, 39, 5.6, 2.8, 3.0), (39.4, -4, 29.5, 7, 2.4, 2.6)): wisp(m, [X(x, y, z - 2), X(x + l * .3, y - .5, z + h * .4), X(x + l, y - 1, z + h)], w, w * .85, glass, 4, 5)
    n0 = len(m.t); boulder(m, (0, -5, 33.6), (13, 8.6, 6.4), 63, 28, flat=-.8); on = shell(m, n0)
    for a in (-1, 0, 1): crack(m, on, (0, -5, 33), [(a * .6, -.5, 1), (a * .9 + .3, -1, .5), (a * .8 - .2, -1, .1), (a * 1.1, -1, -.4)], .9, 'GlowRed')
    for x, y, h in ((0, -5.5, 5), (8, -6.5, 4.4)): wisp(m, [(x, y, 37), (x * 1.1, y - 1, 40), (x * 1.3, y - 2.6, 39.6 + h * .9)], 2.8, 2.4, glass, 4, 5)
    wisp(m, [(-8, -6.5, 37), (-8.8, -7.5, 40), (-10.4, -9.1, 43.6)], 2.8, 2.4, glass, 4, 5)
    # голова: лоб нависает, глаза в тени, нижняя челюсть вперёд, рога в стороны и вверх
    h0 = len(m.t)
    for s in (1, -1):
        X = lambda *p: A(p[0] * s, p[1], p[2])
        m.box(X(3.4, 15.8, 36.7), (6.9, 4.0, 2.4), 'Ash', rot=(-8, -17 * s, 8 * s), bevel=.45); boulder(m, X(6.0, 13.2, 31.8), (3.0, 3.6, 3.4), 50, 14); o = X(3.5, 16.5, 33.9); rings(m, [[o + A(s * u, d, v) for u, v in ((-1.8, -.9), (1.4, -1.0), (2.2, .4), (1.6, 1.5), (-1.7, .1))] for d in (-1.8, .5)], 'GlowHot', 'eyes', (False, True))
        wisp(m, [X(4.6, 10.5, 35.6), X(9.0, 11.0, 36.6), X(13.0, 12.0, 35.8), X(15.6, 13.4, 37.0), X(15.0, 14.4, 41.5)], 2.6, 2.4, lambda c, k: 'ObsL' if k[2] > .35 else 'ObsV' if k[0] * s > .6 else 'Obs', 7, 6)
        m.lock([X(4.6, 16.4, 28.2), X(5.6, 19.0, 29.8), X(5.0, 19.0, 33.0)], 1.2, 1.15, (0, 1, 0), ['Ash'], 'Body', 'teeth', n=3, sides=5, w0=1, peak=.2, mirror=False); m.box(X(1.6, 16.9, 30.4), (1.9, 1.3, 1.7), 'Ash', bevel=0, taper=(1.25, 1))
    boulder(m, (0, 9.6, 35.4), (7.4, 7.0, 4.9), 60, 26, flat=-.75); boulder(m, (0, 16.6, 32.9), (2.6, 3.0, 2.6), 61, 14); m.box((0, 13.0, 29.6), (10.6, 8.0, 2.8), 'Glow', bevel=0)
    m.box((0, 13.6, 27.1), (12.6, 10.4, 3.4), 'SlateL', rot=(5, 0, 0), bevel=.8, taper=(1.1, 1.05)); m.box((0, 14.0, 28.6), (12.6, 9.6, .9), 'AshD', rot=(5, 0, 0), bevel=0)
    m.turn(h0, k=1.27, about=(0, 8, 25.2))

@K.prop
def lava_big(m):
    """Вулкан: крутой ребристый конус с проломленным жерлом. Из пролома вниз змеёй идёт река лавы, падает с уступов и заливает озеро у подножия; сзади течёт вторая. Склоны в светящихся трещинах. У подошвы базальтовые соты и застывшее обсидиановое пламя, над жерлом фонтан огня и тяжёлый пепельный султан: его сносит ветром, а снизу подсвечивает жар."""
    Z = [0, 10, 21, 25, 40, 55, 59, 76, 90, 99]; RR = [60, 51, 44, 36.5, 31, 27, 22.5, 18.5, 15.5, 14.6]; n = 28; rd = math.radians
    rim = lambda a: -13 * math.exp(-((a - 90) / 26) ** 2) - 6 * math.exp(-((a - 262) / 18) ** 2) + 2.6 * math.sin(rd(a * 5)); wave = lambda a, z: (6.5 * math.sin(rd(2 * a + 30)) + 4 * math.sin(rd(3 * a - 60)) + 2.0 * math.sin(rd(7 * a))) * max(0, min(1, z / 18)) * max(0, min(1, (92 - z) / 25))
    rad = lambda a, z: float(np.interp(z, Z, RR)) * (1 + (.11 - .0007 * z) * math.cos(rd(5 * a + 90)) + .04 * math.sin(rd(11 * a)))
    P = lambda a, z, o=0: A((rad(a, z) + o) * math.cos(rd(a)), (rad(a, z) + o) * math.sin(rd(a)), z + wave(a, z) + rim(a) * max(0, (z - 70) / 29)); n0 = len(m.t); G = [[P(360 * (j + .5 * (i % 2)) / n, z) for j in range(n)] for i, z in enumerate(Z)]; rings(m, G, 'x', 'cone', (False, False)); sun = unit(A(.5, .3, .6))
    for t in m.t[n0:]:
        c, k = t[1].mean(0), unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); a = math.degrees(math.atan2(c[1], c[0])); e = 76 + 6 * math.sin(rd(5 * a)) + 5 * math.sin(rd(13 * a)); t[0] = 'Ash' if c[2] > e or k[2] > .75 else 'AshD' if c[2] > e - 8 or k[2] > .62 else 'SlateL' if k @ sun > .66 else 'SlateD' if k @ sun < .2 or c[2] < 6 else 'Slate'
    ins = [[A(p[0] * k, p[1] * k, p[2] - d) for p in G[-1]] for k, d in ((1, 0), (.8, .5), (.68, 9))]; rings(m, ins, lambda i, j: ('Ash', 'GlowRed')[i], 'rim', (False, False)); m.cyl((0, 0, 82), (0, 0, 86), 11.5, 11, 'GlowHot', 14)
    def river(pts, w): q = [P(a, z, o) for a, z, o in pts]; flow(m, [q[0] * A(.6, .6, 1) + A(0, 0, -.5)] + q, w, 1.7)
    river([(90, 99, .6), (89, 88, .9), (84, 74, 1.0), (77, 62, 1.6), (76, 57.5, 2.8), (80, 49, 1.4), (92, 41, 1.2), (102, 33, 1.2), (103, 26, 1.8), (100, 20.5, 3.4), (94, 14, 1.6), (90, 8, 1.6), (90, 1.5, 1.5)], lambda s: 9.5 + 11 * s)
    river([(262, 99, .6), (264, 86, .9), (270, 72, 1.0), (272, 61, 1.6), (270, 56.5, 2.6), (264, 44, 1.2), (260, 30, 1.4), (262, 25.5, 1.8), (266, 19, 3.2), (268, 7, 1.6), (268, 1, 1.5)], lambda s: 7 + 8 * s)
    pool(m, 26, 2.4, (-4, 66, 0), 13, 3, .72, ('Red', 'GlowRed', 'Glow')); pool(m, 17, 2.2, (-2, -64, 0), 11, 4, .7, ('Red', 'GlowRed', 'Glow'))
    for a, z0, z1, w in ((28, 26, 54, 3.4), (56, 60, 86, 2.6), (130, 60, 82, 2.6), (152, 26, 51, 3.6), (212, 27, 53, 3.4), (226, 61, 88, 2.6), (318, 26, 54, 3.4), (345, 60, 84, 2.6)):
        q = [(a + b * (1 + (z0 > 50) * .5), z0 + (z1 - z0) * u, w * g) for b, u, g in ((-1, 0, .1), (3, .2, .8), (-3, .38, 1.1), (-1, .58, .8), (5, .74, .9), (3, 1, .1))]; L, R = [[P(b + sg * math.degrees(g / rad(b, z)), z, .7) for b, z, g in q] for sg in (-.5, .5)]; strip(m, L, R, 'GlowRed', (math.cos(rd(a)), math.sin(rd(a)), .5), 'crack', .3)
    for a, d, r, h in ((24, 52, 14, 28), (196, 50, 12, 22)):
        x, y = d * math.cos(rd(a)), d * math.sin(rd(a)); m.lathe([(r * 1.3, -1), (r * .8, h * .42), (r * .42, h), (r * .28, h), (r * .2, h * .84)], ['Slate', 'SlateL', 'Ash', 'GlowRed', 'GlowRed'], (x, y, 0), sides=9, wob=.08, seed=int(a)); m.cyl((x, y, h * .84), (x, y, h * .92), r * .3, r * .3, 'GlowHot', 8); wisp(m, [(x, y, h * .8), (x - 1, y, h + 2), (x + 2, y, h + 8)], r * .34, r * .34, 'GlowRed', 3, 6, 'fire')
    for a, d, r, h in ((140, 55, 6.5, 32), (150, 62, 6.5, 21), (131, 61, 6.5, 17), (142, 67, 6, 10), (330, 54, 6.5, 28), (320, 60, 6.5, 18), (339, 61, 6, 13), (60, 63, 6, 15)): hexcol(m, d * math.cos(rd(a)), d * math.sin(rd(a)), r, h, spin=.5, bev=.2)
    for a, d, h, w in ((50, 60, 36, 5.8), (116, 66, 24, 4.2), (230, 58, 38, 5.8), (222, 64, 24, 4.4), (300, 60, 26, 4.6)): x, y = d * math.cos(rd(a)), d * math.sin(rd(a)); wisp(m, [(x, y, -1), (x - w * .8, y, h * .3), (x + w * .5, y, h * .65), (x - w * .3, y, h)], w, w * .85, glass, 6, 5)
    wisp(m, [(0, 0, 82), (-3, 0, 100), (2, 0, 114), (6, 0, 128)], 5.6, 5.6, 'Glow', 5, 6, 'fire')
    for a, r, h, w in ((25, 13, 19, 3.6), (95, 12, 15, 3.4), (165, 14, 17, 3.6), (240, 12, 20, 3.4), (305, 13, 15, 3.4)): c, s_ = math.cos(rd(a)), math.sin(rd(a)); wisp(m, [(c * 3, s_ * 3, 84), (c * r * .5, s_ * r * .5, 100 + h * .35), (c * r * .95, s_ * r * .95, 100 + h * .75), (c * r * 1.7, s_ * r * 1.7, 100 + h)], w, w, 'GlowRed', 5, 5, 'fire')
    for x, y, z, r in ((27, 6, 112, 4.6), (-26, 3, 117, 4.0), (-22, -12, 104, 3.4), (22, 16, 101, 3.6), (3, -25, 112, 4.0)): boulder(m, (x, y, z), (r, r, r), int(z), 12, col=lambda c, k: 'Glow' if k[2] < -.2 else 'GlowRed' if k[2] < .3 else 'SlateD', flat=-2, group='fire')
    smoke = lambda c, k: 'GlowRed' if k[2] < -.6 and c[2] < 136 else 'Red' if k[2] < -.35 and c[2] < 146 else 'AshD' if k[2] > .45 else 'SlateD' if k[2] < -.3 else 'Slate' if k @ sun > .1 else 'SlateD'
    for x, y, z, a, b, c, sd in ((5, 0, 127, 13, 13, 10, 1), (-7, 4, 132, 10, 10, 8, 2), (16, -4, 136, 14, 13, 11, 3), (4, 5, 142, 13, 13, 10, 4), (26, 2, 147, 15, 14, 11, 5), (14, -3, 151, 12, 12, 9, 6), (40, 0, 154, 12, 11, 8.5, 7), (52, 1, 159, 7.5, 7, 5.5, 8)): boulder(m, (x, y, z), (a, b, c), sd, 42, flat=-.8, col=smoke, group='smoke')

K.done()
