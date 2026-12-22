"""Мир «вулкан»: 12 предметов одного набора. Замысел: остывшее и раскалённое в одном предмете. Снаружи сизый базальт и чёрное стекло с синим отливом, внутри жар, и он всегда виден через щель.
Земля здесь тёмно-бурая, поэтому камень холодный, сине-фиолетовый, а верхние грани засыпаны светлым пеплом: силуэт отделяется от земли сверху, а от неба снизу. Жар идёт слоями: красная корка, оранжевый край, жёлтая середина.
Декор светится только из глубины. Препятствия горят широко: по ним лава течёт снаружи полосами. Идущий по трассе видит сторону +Y, поэтому препятствия и вулкан хороши с обеих сторон, а титан ворот смотрит навстречу саням."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from scipy.spatial import SphericalVoronoi

K = Kit('lava', {'Ash': '#EADFDB', 'AshD': '#B3A3AE', 'Slate': '#5F5F92', 'SlateL': '#8584BC', 'SlateD': '#38355F', 'Obs': '#2B2346', 'ObsL': '#4A66D8', 'ObsV': '#7A4BC4', 'Char': '#4C2F3C', 'CharL': '#7A4A50', 'Red': '#E02F1B', 'RedD': '#8E1524', 'Or': '#FF7420', 'Yel': '#FFC42E',
    'Teal': '#2CC7B9', 'TealD': '#177D8C', 'Sulf': '#F7DD55', 'Glow': '#FFAE1C', 'GlowRed': '#FF4E12', 'GlowHot': '#FFE88A'})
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

def tongue(m, pts, w, t, up, col=glass, n=5, sides=5, w0=.75, peak=.3, group='glass'):
    """Язык обсидиана: гранёное застывшее пламя, цвет граней по стороне света."""
    n0 = len(m.t); m.lock(pts, w, t, up, ['Obs'], 'Body', group, n=n, sides=sides, w0=w0, peak=peak, mirror=False); recol(m, n0, col) if callable(col) else [t_.__setitem__(0, col) for t_ in m.t[n0:]]

def fire(m, at, h, w, lean=(0, 0), cols=('GlowRed', 'Glow'), n=4):
    """Язычок пламени: красный корень, жёлтый кончик."""
    p = A(*at); l = A(lean[0], lean[1], 0); m.lock([p, p + A(0, 0, h * .55) - l * .5, p + A(0, 0, h) + l], w, w * .8, (0, 1, .1), list(cols), 'Body', 'fire', n=n, w0=.7, peak=.3, border=.45, zig=0, mirror=False)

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
        for j in range(5):
            a, b, c, e = G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]; q = (a + b + c + e) / 4 - (P[i] + P[i + 1]) / 2
            for tr in ((a, b, c), (a, c, e)): tr = np.array(tr); m.t.append([f(i, j), tr if np.cross(tr[1] - tr[0], tr[2] - tr[0]) @ q > 0 else tr[[0, 2, 1]], [{'Body': 1.0}] * 3, group])
    q = G[-1]; o = P[-1] - P[-2]
    for j in range(1, 5): tr = np.array((q[0], q[j], q[j + 1])); m.t.append([cols[0], tr if np.cross(tr[1] - tr[0], tr[2] - tr[0]) @ o > 0 else tr[[0, 2, 1]], [{'Body': 1.0}] * 3, group])

def shell(m, n0):
    """Поверхность камня, добавленного после n0: функция(точка внутри, направление) -> (точка, нормаль)."""
    h = ConvexHull(np.concatenate([t[1] for t in m.t[n0:]])); E = h.equations
    def on(o, d):
        o, d = A(*o), unit(A(*d)); a = E[:, :3] @ d; b = -(E[:, :3] @ o + E[:, 3]); t = np.where(a > 1e-6, b / np.maximum(a, 1e-6), 1e9); i = np.argmin(t); return o + d * t[i], E[i, :3]
    return on

def crack(m, on, o, dirs, w=.35, col='Glow', group='crack'):
    """Трещина по камню: ломаная через направления dirs, острые концы."""
    Q = [on(o, d) for d in dirs]; n = len(Q); L, R = [], []
    for i, (p, k) in enumerate(Q): d = unit(Q[min(n - 1, i + 1)][0] - Q[max(0, i - 1)][0]); x = unit(np.cross(d, k)); g = w * (.12 if i in (0, n - 1) else 1) * (1 + .25 * (-1) ** i); L.append(p - x * g + k * .07); R.append(p + x * g + k * .07)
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
    wisp(m, [(-3.4, -1.2, 0), (-5.0, -1.8, 4), (-4.0, -2.0, 8), (-6.4, -2.2, 12.5)], 1.7, 1.5, n=6); wisp(m, [(.6, 2.6, 0), (1.8, 3.6, 4), (.4, 3.6, 8.5), (2.8, 4.0, 12.5)], 1.7, 1.5, n=6); wisp(m, [(4.6, 1.4, 0), (6.4, 1.8, 3), (6.2, 2.0, 5.6), (8.2, 2.2, 8)], 1.2, 1.1, n=5, sides=5)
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
        x = lambda y: .5 * y * .575; Y = [.6, 1.5, 1.9, 2.0, 2.8, 4.1, 4.45, 4.55, 5.6, 7.2]; Z = [11.2, 11.15, 10.4, hs[0] + .9, hs[0] + .1, hs[0], hs[0] - .6, hs[1] + .7, hs[1], hs[1] - .1]
        flow(m, [(x(q * y) * 2, q * y, z) for y, z in zip(Y, Z)] + [(q * 4.2, q * 7.3, .8), (q * 4.4, q * 8.2, .2)], lambda s: 1.9 + .5 * s, .4)
    for q in (1, -1): pool(m, 2.6, .5, (q * 4.4, q * 8.0, 0), 7, 3, .7)

@K.prop
def lava_side(m):
    """Вал: лава застыла и вздыбилась плитами, между плитами светится жар. Шов приходится на щель, поэтому стык не виден."""
    prof = [A(-4.5, 0, 0), A(-3.7, 0, 2.2), A(-1.7, 0, 3.6), A(1.5, 0, 3.9), A(3.7, 0, 2.3), A(4.5, 0, 0)]; L = 10.3; B = [{'Body': 1.0}] * 3
    def face(c, t, o): t = np.array(t); m.t.append([c, t if np.cross(t[1] - t[0], t[2] - t[0]) @ A(*o) > 0 else t[[0, 2, 1]], B, 'core'])
    for i in range(5):
        a, b, y = prof[i], prof[i + 1], A(0, L, 0); [face('Glow' if i in (1, 2, 3) else 'GlowRed', t, (a + b) / 2) for t in ((a - y, b - y, b + y), (a - y, b + y, a + y))]
    for s in (1, -1): [face('GlowRed', [q + A(0, L * s, 0) for q in (prof[0], prof[i], prof[i + 1])], (0, s, 0)) for i in range(1, 5)]
    S = lambda u: prof[int(min(4, u))] * (1 - (u - int(min(4, u)))) + prof[int(min(4, u)) + 1] * (u - int(min(4, u))); N = lambda u: unit(A(S(u)[0] * .75, 0, S(u)[2] * .8 + .6)); rnd = np.random.default_rng(3); j = lambda k=.12: rnd.uniform(-k, k); e = .22
    def plate(q, h, tilt, col, bevel):
        q = [(max(.03, min(4.97, a)), b) for a, b in q]; c = np.mean(q, 0); pt = lambda k, f: [S(a) + A(0, b, 0) + N(a) * max(-.1, f * (h + tilt * (b - c[1]))) for a, b in ((c + (np.array(p) - c) * k) for p in q)]; rings(m, [pt(1, -.05), pt(.96, .72), pt(.74, 1)] if bevel else [pt(1, -.05), pt(.86, 1)], lambda i, w: 'RedD' if i == 0 else 'SlateL', 'plate', (False, True), top=col)
    for u0, u1, cuts, H in ((.04, 1.3, (-10.3, -5.4, .6, 5.4, 10.3), (.7, 1.0, .6, .9)), (3.42, 4.96, (-10.3, -6.2, -.8, 4.6, 10.3), (.9, .6, 1.0, .7))):
        for k, (y0, y1) in enumerate(zip(cuts, cuts[1:])): plate([(u0, y0 + e), (u1 + j(), y0 + e + abs(j(.5)) * (k > 0)), (u1 + j(), y1 - e - abs(j(.5)) * (k < 3)), (u0, y1 - e)], H[k], 0, ('Slate', 'SlateL')[k % 2], False)
    for k, (y0, y1, h, t) in enumerate(((-10.3, -6.4, .9, .1), (-6.4, -1.9, 1.5, -.2), (-1.9, 1.7, .7, .05), (1.7, 6.3, 1.6, .22), (6.3, 10.3, .9, -.1))):
        y = (y0 + y1) / 2; plate([(1.42 + j(), y0 + e), (3.28 + j(), y0 + e), (3.42, y + j(.6)), (3.28 + j(), y1 - e), (1.42 + j(), y1 - e), (1.3, y + j(.6))][:5 + k % 2], h, t, ('Ash', 'AshD')[k == 2], True)
    for t in m.t: t[1][:, 2] = np.maximum(t[1][:, 2], 0); t[1][:, 0] = np.clip(t[1][:, 0], -4.5, 4.5)

@K.prop
def lava_bit1(m):
    """Камешек раскололся, внутри ещё горячо; рядом осколок обсидиана."""
    for s, l, sd in ((1, 14, 3), (-1, 20, 5)): half(m, (s * .12, 0, 1.0), (1.35, 1.25, 1.4), s, l, sd, 12)
    boulder(m, (-1.2, 1.5, .5), (.95, .8, .8), 4, 9, col=glass)

@K.prop
def lava_bit2(m):
    """Огнецвет: лепестки пламени раскрылись на угольной луковице."""
    boulder(m, (0, 0, .35), (.95, .9, .7), 2, 10, col=lambda c, n: 'CharL' if n[2] > .3 else 'Char')
    for i in range(4): a = TAU * i / 4 + .4; c, s_ = math.cos(a), math.sin(a); wisp(m, [(c * .3, s_ * .3, .6), (c * 1.0, s_ * 1.0, 1.4), (c * 1.7, s_ * 1.7, 1.5)], .5, .3, 'GlowRed' if i % 2 else 'Or', 3, 4, 'fire')
    wisp(m, [(0, 0, .7), (-.2, 0, 1.8), (.25, 0, 3.0)], .52, .46, 'Glow', 3, 5, 'fire')

@K.prop
def lava_o1(m):
    """Препятствие: глыба лопнула пополам, скол светится слоями от корки до белого жара, между половинами бьёт пламя, на обе стороны льётся лава."""
    for s, sd, sz, z in ((1, 2, (4.2, 4.2, 5.6), 3.9), (-1, 7, (3.8, 3.9, 4.6), 3.2)):
        n1 = len(m.t); half(m, (s * .7, 0, z), sz, s, 15, sd, 30); on = shell(m, n1); o = (s * 2.4, 0, 3.4)
        for q in (1, -1): crack(m, on, o, [(s * .4, q * 1, 1.1), (s * .8, q * 1, .5), (s * .6, q * 1, .05), (s * 1.0, q * .9, -.5)], .34); crack(m, on, o, [(s * .8, q * 1, .5), (s * 1.3, q * .6, .45), (s * 1.5, q * .2, .8)], .28)
    boulder(m, (0, 0, 1.0), (2.2, 3.6, 2.4), 5, 18, col=lambda c, n: 'GlowHot' if n[2] > .5 else 'Glow', group='core')
    for q in (1, -1): flow(m, [(0, q * 2.0, 3.6), (0, q * 3.3, 2.7), (.1, q * 3.8, 1.2), (0, q * 4.3, .3)], lambda s: 1.6 + 1.2 * s, .5); pool(m, 2.4, .5, (0, q * 3.2, 0), 8, 4, .55)
    for x, y, h, w in ((-.2, .2, 6.8, 1.35), (-1.0, -1.4, 4.8, .95), (.7, 1.6, 4.4, .9)): wisp(m, [(x, y, 3.0), (x - .6, y, 3.0 + h * .5), (x + .6, y, 3.0 + h)], w, w * .8, 'GlowRed', 4, 5, 'fire'); wisp(m, [(x, y, 3.0), (x - .4, y, 3.0 + h * .35), (x + .2, y, 3.0 + h * .72)], w * .7, w * .95, 'Glow', 3, 4, 'fire')
    for x, y, a, sd in ((3.9, 2.4, 1.6, 1), (4.0, -2.3, 1.5, 2), (-4.0, 2.0, 1.4, 3), (-3.8, -2.4, 1.6, 4)): boulder(m, (x, y, .8), (a, a * .9, a), sd, 10)

@K.prop
def lava_o2(m):
    """Препятствие: три толстых базальтовых столба в раскалённых поясах, в макушках чаши с лавой, она переливается через край."""
    for x, y, r, h, sp, B, l in ((.3, 0, 2.5, 9.2, .5, ((1.6, 2.5), (4.2, 5.1), (6.6, 7.5)), (.3, 0)), (-3.1, .9, 2.0, 6.3, .3, ((1.3, 2.1), (3.7, 4.5)), (-.3, 0)), (3.4, -.7, 1.9, 4.9, .8, ((1.2, 2.0), (3.2, 4.0)), (.4, 0))):
        hexcol(m, x, y, r, h, 'Ash', spin=sp, bands=[(a, b, 'GlowRed') for a, b in B], lean=l, bev=.24); X, Y = x + l[0], y + l[1]; m.cyl((X, Y, h - .1), (X, Y, h + .16), r * .66, r * .6, 'Glow', 6, spin=sp)
        for q in (1, -1): a = math.radians(q * 90 + 22 * (x > 1) - 18 * (x < -1)); c, s_ = math.cos(a), math.sin(a); f = lambda k, z: (X + c * r * k - l[0] * (h - z) / h, Y + s_ * r * k, z); flow(m, [f(.45, h + .1), f(.95, h + .1), f(1.02, h - .6), f(1.02, h * .62), f(1.02, h * .46)], lambda s: 1.7 - .5 * s, .4, ('Red', 'Glow'))
    boulder(m, (0, 0, 0), (5.5, 4.2, 1.3), 8, 24, flat=-.05)
    for x, y, a in ((-2.2, -2.6, 1.3), (2.4, 2.5, 1.4), (-4.4, -1.2, .9)): boulder(m, (x, y, .9), (a, a, a), int(20 + x), 10)

@K.prop
def lava_r(m):
    """Катится: раскалённый шар в плитах корки, жар светится во все щели. Ось Y, центр (0, 0, 5)."""
    m.stone((0, 0, 5), (4.1, 4.1, 4.1), 'Glow', 2, 42, flat=-9, group='core'); plates(m, (0, 0, 5), 4.15, 19, 5, .87, .83)

@K.prop
def lava_s(m):
    """Гейзер-кратер: каменное кольцо в минеральных ступенях, жерло открыто на 7 studs, со дна светит, по стенкам стекают горячие ручьи."""
    n = 16; rnd = np.random.default_rng(4); K_ = [rnd.uniform(.94, 1.04) for _ in range(n)]; J = [rnd.uniform(-.3, .3) for _ in range(n)]
    P = ((5.75, 0, 0), (5.5, 1.0, .3), (5.05, 1.15, .3), (4.85, 2.2, .6), (4.5, 2.35, .6), (4.3, 3.4, 1), (3.95, 3.65, 1), (3.62, 3.3, .8), (3.5, .7, 0)); C = ('Slate', 'Sulf', 'Slate', 'Or', 'SlateD', 'Ash', 'Red', 'GlowRed')
    rings(m, [[A(p[0] * (K_[j] if i < 7 else 1), p[1] * (K_[j] if i < 7 else 1), max(0, z + J[j] * k)) for j, p in enumerate(circ(r, 0, n))] for i, (r, z, k) in enumerate(P)], lambda i, j: ('Slate', 'SlateD', 'SlateL', 'Slate')[j % 4] if C[i] == 'Slate' else C[i], 'crater', (False, False)); m.cyl((0, 0, .5), (0, 0, .75), 3.6, 3.6, 'Glow', 16); m.cyl((0, 0, .7), (0, 0, .95), 2.0, 1.7, 'GlowHot', 10)
    for a in (100, 215, 330): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); flow(m, [(c * r, s_ * r, z) for r, z in ((3.7, 3.55), (4.3, 3.6), (4.6, 2.5), (5.0, 2.3), (5.2, 1.3), (5.6, 1.1), (5.85, .1))], lambda s: .95 + .5 * s, .3)
    for a, k in ((40, 1.1), (150, 1.3), (275, 1.2)): boulder(m, (5.0 * math.cos(math.radians(a)), 5.0 * math.sin(math.radians(a)), .5), (k, k, k), a, 10, col=glass)

@K.prop
def lava_gate(m):
    """Титан держит въезд: каменный великан навис над дорогой и упёрся кулаками в землю по сторонам. Плечи и голова это перемычка, руки это столбы. Тело сложено из базальтовых глыб, в суставах видно раскалённую сердцевину, на плечах лежит пепел, вдоль хребта гребень обсидианового пламени. Смотрит навстречу саням (+Y)."""
    for s in (1, -1):
        X = lambda *p: A(p[0] * s, p[1], p[2])
        tube(m, [X(39, 0, 2), X(39.6, -1, 13), X(40.4, -2, 22), X(36, -2, 30), X(27, -1.5, 36), X(12, -1, 35), X(0, -1, 34)], lambda t: 3.4 + 1.6 * min(1, max(0, (t - .55) * 4)), 'Glow', 11, 6, group='core')
        for (x, y, z), a, sd, n in (((39.0, .5, 4.4), (5.7, 6.2, 4.9), 11, 22), ((39.3, -.8, 14.6), (5.3, 5.8, 5.0), 12, 22), ((40.2, -2.2, 23.2), (4.4, 5.0, 3.4), 13, 18), ((36.6, -2, 30.4), (5.8, 6.4, 4.2), 14, 20), ((25.5, -1.6, 37.2), (11.0, 9.4, 7.2), 15, 28), ((10.6, .4, 33.6), (8.4, 8.6, 6.4), 16, 22)):
            n0 = len(m.t); boulder(m, X(x, y, z), a, sd + (s > 0) * 20, n, flat=-.8); on = shell(m, n0)
            if sd in (12, 15, 16):
                for q in (1, -1): crack(m, on, X(x, y, z), [(-.6 * s, q, .75), (.0, q, .3), (-.25 * s, q, -.05), (.35 * s, q, -.5)], .1 * a[0], 'GlowRed')
        for i in range(4): boulder(m, X(34.6 + 2.75 * i, 6.6 - .35 * abs(i - 1.4), 3.4), (1.5, 2.5, 3.5), 40 + i, 11, (0, 0, 0), flat=-.9)
        for x, y, z, h, w, l in ((20, -3, 41, 5, 2.6, 2.5), (30, -3, 41.5, 4.4, 2.3, 3.0), (39.4, -4, 32.5, 6.0, 1.9, 3.0), (43.2, -4, 24.6, 4.0, 1.3, 1.4)): wisp(m, [X(x, y, z - 2), X(x + l * .3, y - .5, z + h * .4), X(x + l, y - 1, z + h)], w, w * .85, glass, 4, 5)
        flow(m, [X(31.4, 7.0, 36), X(33.4, 7.6, 33.2), X(36.4, 5.4, 30), X(37.6, 5.0, 25), X(38.6, 5.4, 19), X(38.8, 5.6, 14), X(38.6, 6.4, 9.4), X(38.8, 9.8, 6.4), X(38.9, 10.4, 1)], lambda t: 2.2 + 1.6 * t, .8); pool(m, 5.4, .9, X(38.8, 10.6, 0), 9, 4, .8)
        # голова: половина
        m.box(X(3.5, 16.0, 37.4), (7.0, 3.4, 2.3), 'Ash', rot=(-8, 14 * s, 8 * s), bevel=.4); boulder(m, X(5.7, 13.4, 31.6), (2.7, 3.2, 3.0), 50 + s, 14); n = [(-1.7, -.8), (1.5, -.9), (2.0, .3), (1.2, 1.1), (-1.6, .5)]; o = X(3.5, 16.3, 34.6); rings(m, [[o + A(s * u, d, v) for u, v in n] for d in (-1.5, .5)], 'GlowHot', 'eyes', (False, True))
        wisp(m, [X(5.0, 9.5, 38.5), X(9.6, 9.5, 41.4), X(14.2, 10.5, 41.4), X(17.2, 12.5, 43.6), X(16.4, 14.0, 46)], 2.5, 2.3, lambda c, k: 'ObsL' if k[2] > .35 else 'ObsV' if k[0] * s > .6 else 'Obs', 7, 6)
        m.lock([X(4.2, 16.0, 29.0), X(5.0, 18.4, 30.4), X(4.6, 18.6, 33.2)], 1.05, 1.0, (0, 1, 0), ['Ash'], 'Body', 'teeth', n=3, sides=5, w0=1, peak=.2, mirror=False)
        m.box(X(1.55, 16.6, 30.5), (1.7, 1.2, 1.5), 'Ash', bevel=.2, taper=(1.15, 1))
    boulder(m, (0, 9.6, 36.2), (7.4, 6.6, 5.4), 60, 26, flat=-.75); boulder(m, (0, 16.0, 33.6), (2.3, 2.6, 2.7), 61, 14); m.box((0, 12.8, 29.8), (10.4, 7.6, 2.8), 'Glow', bevel=.3)
    m.box((0, 13.2, 27.3), (11.8, 9.4, 3.2), 'SlateL', rot=(4, 0, 0), bevel=.7, taper=(1.12, 1.05)); m.box((0, 13.6, 28.9), (12.6, 9.0, .9), 'Ash', rot=(4, 0, 0), bevel=.25)
    n0 = len(m.t); boulder(m, (0, -4.6, 36.6), (12.5, 8.4, 7.0), 63, 28, flat=-.8); on = shell(m, n0)
    for a in (-1, 0, 1): crack(m, on, (0, -4, 36), [(a * .5, -.5, 1), (a * .7 + .2, -1, .5), (a * .7 - .15, -1, .1), (a * .9, -1, -.4)], 1.0, 'GlowRed')
    for x, y, h in ((0, -5.5, 3.6), (7.5, -6.5, 3.2), (-7.5, -6.5, 3.4)): wisp(m, [(x, y, 40.5), (x * 1.1, y - 1, 43), (x * 1.3, y - 2.6, 42.6 + h * .9)], 2.4, 2.0, glass, 4, 5)

@K.prop
def lava_big(m):
    """Вулкан: крутой ребристый конус с проломленным жерлом. Из пролома вниз змеёй идёт река лавы, падает с двух уступов и заливает озеро у подножия; сзади течёт вторая. У подошвы базальтовые соты и застывшее обсидиановое пламя, над жерлом фонтан огня и тяжёлый пепельный султан, его сносит ветром, а снизу его подсвечивает жар."""
    Z = [0, 9, 20, 24, 40, 56, 60, 76, 90, 99]; RR = [60, 51, 44, 37, 31, 26.5, 22.5, 18.5, 15.5, 14.6]; n = 26
    rim = lambda a: -13 * math.exp(-((a - 90) / 26) ** 2) - 6 * math.exp(-((a - 262) / 18) ** 2) + 2.6 * math.sin(math.radians(a * 5))
    rad = lambda a, z: float(np.interp(z, Z, RR)) * (1 + (.11 - .0007 * z) * math.cos(math.radians(5 * a + 90)) + .035 * math.sin(math.radians(11 * a)))
    P = lambda a, z, o=0: A((rad(a, z) + o) * math.cos(math.radians(a)), (rad(a, z) + o) * math.sin(math.radians(a)), z); G = []
    for i, z in enumerate(Z): G.append([P(a := 360 * (j + .5 * (i % 2)) / n, z) + A(0, 0, rim(a) * max(0, (z - 70) / 29)) for j in range(n)])
    n0 = len(m.t); rings(m, G, 'x', 'cone', (False, False))
    for t in m.t[n0:]:
        c, k = t[1].mean(0), unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); a = math.degrees(math.atan2(c[1], c[0])); e = 74 + 5 * math.sin(math.radians(5 * a)) + 4 * math.sin(math.radians(13 * a)); t[0] = 'Ash' if c[2] > e or k[2] > .75 else 'AshD' if c[2] > e - 9 or k[2] > .6 else 'SlateL' if k @ unit(A(.5, .3, .6)) > .62 else 'SlateD' if k @ unit(A(.5, .3, .6)) < .12 else 'Slate'
    top = G[-1]; ins = [[A(p[0] * k, p[1] * k, p[2] - d) for p in top] for k, d in ((1, 0), (.8, .5), (.68, 9))]; rings(m, ins, lambda i, j: ('Ash', 'GlowRed')[i], 'rim', (False, False)); m.cyl((0, 0, 82), (0, 0, 86), 11.5, 11, 'GlowHot', 14)
    def river(pts, w, lake=None):
        q = [P(a, z, o) for a, z, o in pts]; flow(m, [q[0] * A(.6, .6, 1) + A(0, 0, -.5)] + q, w, 1.7)
    river([(90, 87.5, .6), (89, 80, .8), (84, 70, .8), (77, 61, 1.2), (76, 58.6, 2.6), (80, 50, 1.2), (92, 42, 1.0), (102, 33, 1.0), (103, 25, 1.4), (100, 21, 3.2), (94, 14, 1.4), (90, 8, 1.4), (90, 1.5, 1.5)], lambda s: 9 + 9 * s)
    river([(262, 93, .6), (264, 82, .8), (270, 70, .8), (272, 60.5, 1.2), (270, 57, 2.4), (264, 44, 1.0), (260, 30, 1.0), (262, 24, 1.4), (266, 19, 3), (268, 6, 1.4), (268, 1, 1.5)], lambda s: 6 + 6 * s)
    pool(m, 19, 2.2, (0, 60, 0), 12, 3, .7, ('Red', 'GlowRed', 'Glow')); pool(m, 12, 2.0, (-2, -61, 0), 10, 4, .7, ('Red', 'GlowRed', 'Glow'))
    for a, d, r, h in ((24, 50, 14, 27), (196, 48, 12, 22)):
        x, y = d * math.cos(math.radians(a)), d * math.sin(math.radians(a)); m.lathe([(r * 1.3, -1), (r * .8, h * .42), (r * .42, h), (r * .28, h), (r * .2, h * .84)], ['Slate', 'SlateL', 'Ash', 'GlowRed', 'GlowRed'], (x, y, 0), sides=9, wob=.08, seed=int(a)); m.cyl((x, y, h * .84), (x, y, h * .92), r * .3, r * .3, 'GlowHot', 8)
    for a, d, r, h in ((140, 55, 6.5, 30), (150, 62, 6.5, 20), (131, 61, 6.5, 17), (142, 67, 6, 10), (330, 54, 6.5, 26), (320, 60, 6.5, 17), (339, 61, 6, 13)): hexcol(m, d * math.cos(math.radians(a)), d * math.sin(math.radians(a)), r, h, spin=.5, bev=.2)
    for a, d, h, w in ((52, 60, 34, 5.5), (60, 66, 22, 4), (230, 58, 36, 5.5), (222, 64, 22, 4), (300, 60, 24, 4.4)): x, y = d * math.cos(math.radians(a)), d * math.sin(math.radians(a)); wisp(m, [(x, y, -1), (x - w * .8, y, h * .3), (x + w * .5, y, h * .65), (x - w * .3, y, h)], w, w * .85, glass, 6, 5)
    for x, y, h, w in ((0, 0, 44, 6.5), (-6, 3, 30, 4.2), (6, -2, 33, 4.6)): wisp(m, [(x, y, 84), (x - 3, y, 84 + h * .4), (x + 2, y, 84 + h * .75), (x + 7, y, 84 + h)], w, w, 'Glow' if h > 40 else 'GlowRed', 5, 6, 'fire')
    smoke = lambda c, k: 'GlowRed' if k[2] < -.72 and c[2] < 134 else 'Red' if k[2] < -.4 and c[2] < 142 else 'AshD' if k[2] > .5 else 'SlateD' if k[0] < -.3 or k[2] < -.2 else 'Slate'
    for x, y, z, a, b, c, sd in ((6, 0, 124, 13, 12, 9, 1), (-7, 3, 129, 10, 10, 8, 2), (17, -2, 134, 15, 14, 11, 3), (4, 4, 140, 13, 13, 10, 4), (27, 0, 147, 16, 14, 11, 5), (14, -3, 151, 12, 12, 9, 6), (42, 2, 155, 12, 11, 8, 7), (54, 1, 160, 7, 7, 5, 8)): boulder(m, (x, y, z), (a, b, c), sd, 24, flat=-.75, col=smoke, group='smoke')

K.done()
