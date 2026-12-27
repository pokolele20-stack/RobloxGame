"""Общее для жителей обочины: заготовка модели, тело из шаров и трубок, иглы, коробки и тела вращения. Звери в arrive_*.py."""
from lib import *
from giant_kit import eye, ball
one = lambda n: {n: 1.0}
BASE = dict(White='#ffffff', Dark='#160f22', Glow='#ffffff')

def new(mid, colors, bones, eyes=()):
    """eyes: [(точка, радиус, кость головы, хвост имени)...]; кости глаз и век добавляются сами."""
    B = dict(bones)
    for o, r, h, n in eyes:
        for k in ('EyeL', 'LidL'): B[k + n] = (h, tuple(o), tuple(A(*o) + A(.1, -.3, 0)))
    m = Model(mid, {**colors, **BASE}, B, gait=None); m.tall = 'full'; return m # рост считается по всей лепке: k в сценке это ровно её увеличение

def skin(m, parts, lo, hi, tris=1100, h=.1, color='Main', soft=.32, group='body'):
    """parts: ('o', кость, центр, радиусы[, слияние]) шар, ('l', кость, a, b, ra, rb[, слияние]) трубка."""
    b = Body()
    for q in parts:
        if q[0] == 'o': b.ball(q[1], q[2], q[3], k=q[4] if len(q) > 4 else .4)
        else: b.limb(q[1], q[2], q[3], q[4], q[5], q[6] if len(q) > 6 else .35)
    V, F = b.mesh(lo, hi, h, tris); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, soft), color, group); return b

def look(m, eyes, skin_=('Main', 'Deep'), d=(.7, -.8, .08), **k):
    for o, r, h, n in eyes: eye(m, A(*o), r, d, skin=skin_, head=h, n=n, **k)

def slab(m, bn, c, size, col, group='hard', rot=(0, 0, 0), taper=(1, 1), bev=.12, mirror=False):
    """Коробка со скошенными рёбрами. col: цвет или (низ, бок, верх)."""
    x, y, z = (v / 2 for v in size); R = rotm(*rot); b = min(bev, x * .8, y * .8, z * .8); G = []
    for h, i in ((-z, b), (-z + b, 0), (z - b, 0), (z, b)):
        t = (h + z) / (2 * z); X, Y = x * (1 + (taper[0] - 1) * t) - i, y * (1 + (taper[1] - 1) * t) - i; G.append([A(*c) + R @ A(p, q, h) for p, q in ((X, -Y), (X, Y), (-X, Y), (-X, -Y))])
    cs = (col,) * 3 if isinstance(col, str) else col; m.loft([[A(*c) + R @ A(0, 0, -z)]] + G + [[A(*c) + R @ A(0, 0, z)]], [cs[0], cs[0], cs[1], cs[2], cs[2]], [one(bn)] * 6, group, mirror=mirror)

def drum(m, bn, a, b, prof, cols, n=10, group='round', mirror=False, wob=0, seed=1):
    """Тело вращения вдоль a-b: prof [(доля пути, радиус)...], радиус 0 закрывает конец."""
    a, b = A(*a), A(*b); d = b - a; u = unit(d); x = unit(np.cross(u, A(.3, .2, 1) if abs(u[2]) < .9 else A(1, 0, 0))); y = np.cross(u, x); rnd = np.random.default_rng(seed); W = 1 + wob * rnd.uniform(-1, 1, (len(prof), n))
    m.loft([[a + d * t] if r < 1e-4 else [a + d * t + (x * math.cos(TAU * j / n) + y * math.sin(TAU * j / n)) * r * W[i][j] for j in range(n)] for i, (t, r) in enumerate(prof)], cols, [one(bn)] * len(prof), group, mirror=mirror)
TAU = 2 * math.pi

def spikes(m, bn, c, r, dirs, l, w, cols, back=(0, 0, 0), group='spike'):
    """Иглы из эллипсоида: dirs направления, back добавка наклона."""
    c, r = A(*c), A(*r)
    for i, d in enumerate(dirs):
        d = unit(A(*d)); p = c + d * r * .92; q = unit(d + A(*back)); L = l * (1 + .16 * ((i * 7) % 5 - 2) / 2); m.lock([p, p + (d + q) * .25 * L, p + (d + q) * .5 * L], w, w * .7, tuple(unit(np.cross(q, A(1, .1, .2)))), cols, bn, group, n=3, sides=4, border=.55, w0=1.0, peak=.1, mirror=False)

def sphere(n):
    g = (1 + 5 ** .5) / 2; i = np.arange(n) + .5; p = np.arccos(1 - 2 * i / n); t = TAU * i / g; return np.stack([np.cos(t) * np.sin(p), np.sin(t) * np.sin(p), np.cos(p)], 1)

def shade(m, n0, top, side, low, k=.45):
    """Красит грани, добавленные после n0, по наклону: верх, бока, низ."""
    for t in m.t[n0:]:
        a, b, c = t[1]; q = unit(np.cross(b - a, c - a))[2]; t[0] = top if q > k else low if q < -.2 else side

def show(m, **far):
    """Лист: far {кость: сдвиг} ставит отдельные предметы рядом со зверем, только для картинки."""
    import sys
    if 'export' not in sys.argv[0]:
        for bn, d in far.items():
            kids = {bn} | {n for n, (p, a, b) in m.bones.items() if p == bn}
            for t in m.t:
                if max(t[2][0], key=t[2][0].get) in kids: t[1] = t[1] + A(*d)
            for n in kids: p, a, b = m.bones[n]; m.bones[n] = (p, A(*a) + A(*d), A(*b) + A(*d))
    shots(m)

def biped(w=1., head=1., arm=1., leg=1., y=0., spine=None):
    """Стоящий зверёк как белка: кости и мышцы для new и skin. w ширина тела, head голова, y на сколько выше стоит голова."""
    B = {'Body': (None, (0, 0, .9), (0, 0, 2.4)), 'Spine': ('Body', (0, 0, 2.3), (0, -.1, 3.8)), 'Head': ('Spine', (0, -.1, 4.0 + y), (0, -.4, 6 + y)), 'Jaw': ('Head', (0, -1.0 * head, 4.5 + y), (0, -1.8 * head, 4.35 + y)),
         'ArmL': ('Spine', (1.0 * w, -.25, 3.5 + y), (1.6 * w, -.7, 2.7 + y)), 'HandL': ('ArmL', (1.6 * w, -.7, 2.7 + y), (1.35 * w, -1.6, 2.5 + y)), 'LegL': ('Body', (1.1 * w, .1, 1.0), (1.2 * w, -1.2, .3))}
    P = [('o', 'Body', (0, 0, 1.6), (1.55 * w, 1.4 * w, 1.45), .6), ('o', 'Spine', (0, -.05, 3.2 + y * .7), (1.2 * w, 1.05 * w, 1.2 + y * .4), .7), ('o', 'Head', (0, -.3, 5.2 + y), (1.4 * head, 1.25 * head, 1.2 * head), .4),
         ('o', 'LegL', (1.2 * w, -.25, 1.05), (.72 * leg, 1.0 * leg, .85), .3), ('o', 'LegL', (1.2 * w, -1.15, .32), (.46 * leg, .95 * leg, .32), .3), ('l', 'ArmL', (1.0 * w, -.25, 3.5 + y), (1.6 * w, -.7, 2.7 + y), .4 * arm, .32 * arm, .3), ('l', 'HandL', (1.6 * w, -.7, 2.7 + y), (1.35 * w, -1.6, 2.5 + y), .32 * arm, .36 * arm, .2)]
    return B, P

def quad(L=2.4, w=1.1, h=1.9, head=1.0, hy=0., legs=.42, neck=.5):
    """Зверёк на четырёх лапах: L половина длины, w ширина, h высота спины. Голова у (0, -L - .9, h + .7 + hy)."""
    H = A(0, -L - .7, h + .75 + hy)
    B = {'Body': (None, (0, .2, h * .7), (0, .2, h + 1)), 'Chest': ('Body', (0, -.2, h * .9), (0, -L * .8, h)), 'Head': ('Chest', (0, -L + .1, h + .35 + hy * .5), tuple(H + A(0, -.6, .1))), 'Jaw': ('Head', tuple(H + A(0, -.4 * head, -.45 * head)), tuple(H + A(0, -1.4 * head, -.5 * head))),
         'LegFL': ('Chest', (w * .85, -L * .62, h * .72), (w * .95, -L * .7, .2)), 'LegBL': ('Body', (w * .9, L * .62, h * .72), (w, L * .6, .2))}
    P = [('o', 'Body', (0, L * .42, h), (w, L * .72, h * .56), .6), ('o', 'Chest', (0, -L * .42, h), (w * .95, L * .62, h * .54), .6), ('l', 'Chest', (0, -L * .8, h + .1), tuple(H + A(0, .2, -.1)), neck * 1.2, neck, .5), ('o', 'Head', tuple(H), (1.1 * head, 1.05 * head, .95 * head), .4),
         ('l', 'LegFL', (w * .85, -L * .62, h * .75), (w * .98, -L * .72, .25), legs * 1.15, legs * .9, .3), ('l', 'LegBL', (w * .9, L * .62, h * .78), (w * 1.02, L * .62, .25), legs * 1.3, legs * .95, .3)]
    return B, P, H

def tail(m, pts, r, cols, bones, group='tail', **k):
    """Хвост трубой по четырём точкам. r: функция доли длины; bones [(кость, с какой доли)...]."""
    m.pipe([tuple(p) for p in pts], r, cols, bones, group, **{**dict(n=9, sides=8, tip=True), **k})

def crystal(m, bn, a, b, r, cols=('GemD', 'Gem', 'GemL'), n=6, tip=.3, group='gem', mirror=False, seed=0):
    """Гранёный кристалл от a к b."""
    drum(m, bn, a, b, [(0, 0), (0, r * .8), (1 - tip, r), (1, 0)], [cols[0], cols[1], cols[2]], n, group, mirror=mirror, wob=.06, seed=seed)

def torus(m, bn, c, R, r, col, n=16, k=9, axis=(1, 0, 0), group='round'):
    """Бублик вокруг axis. col(i, j): цвет грани по доле круга i из n и трубки j из k (j=0 наружу)."""
    c = A(*c); a = unit(A(*axis)); x = unit(np.cross(a, A(0, .3, 1))); y = np.cross(a, x); v = one(bn)
    d = lambda i: x * math.cos(TAU * i / n) + y * math.sin(TAU * i / n); p = lambda i, j: c + d(i) * (R + r * math.cos(TAU * j / k)) + a * r * math.sin(TAU * j / k)
    for i in range(n):
        for j in range(k):
            P = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]; o = c + d(i + .5) * R
            if np.dot(np.cross(P[1] - P[0], P[2] - P[0]), sum(P) / 4 - o) < 0: P = P[::-1]
            for q in ((0, 1, 2), (0, 2, 3)): m.t.append([col(i, j), np.array([P[z] for z in q]), [v] * 3, group])

def fluff(m, bn, c, r, cols, n=26, seed=3, group='fluff', k=.42):
    """Пышный ком: много шаров на сфере. cols: тон внизу, середина, верх."""
    c = A(*c); rnd = np.random.default_rng(seed); ball(m, tuple(c), (r * .86,) * 3, cols[0], bn, group, (6, 10), mirror=False)
    for d in sphere(n):
        q = r * k * rnd.uniform(.85, 1.15); ball(m, tuple(c + d * r * .78), (q, q, q), cols[2] if d[2] > .35 else cols[1] if d[2] > -.35 else cols[0], bn, group, (4, 7), mirror=False)

def coil(m, bn, c, r, cols, turns=5, w=.34, per=9, curl=1.0, squash=1.0, seed=2, group='fluff'):
    """Сахарная вата: мягкое ядро, намотанные пряди разных тонов от низа к макушке и завиток наверху."""
    c = A(*c); rnd = np.random.default_rng(seed); ball(m, tuple(c), (r * .9, r * .9, r * .9 * squash), [cols[0], cols[1], cols[1], cols[2]], bn, group, (7, 12), mirror=False)
    n = int(turns * per); P = []
    for i in range(n + 1):
        t = i / n; f = math.pi * (.1 + .86 * t); g = TAU * turns * t; q = r * (.94 + .07 * math.sin(i * 2.4 + seed) + .04 * rnd.uniform(-1, 1)); P.append(c + A(math.cos(g) * math.sin(f) * q, math.sin(g) * math.sin(f) * q, -math.cos(f) * q * squash))
    e = P[-1]; k = r * .42 * curl
    for i in range(1, 8): t = i / 7; g = TAU * turns + t * 4.2; P.append(e + A(math.cos(g) * k * (1 - t * .75) - math.cos(TAU * turns) * k, math.sin(g) * k * (1 - t * .75) - math.sin(TAU * turns) * k, k * 1.9 * t))
    N = len(P); R = []
    for i, p in enumerate(P):
        d = unit(P[min(N - 1, i + 1)] - P[max(0, i - 1)]); u = unit(p - c + A(1e-3, 0, 0)); x = unit(np.cross(d, u)); u = np.cross(x, d)
        h = w * r * min(1, .35 + i / 4) * (1 if i < n else 1 - .8 * (i - n) / 7) * (1 + .14 * math.sin(i * 1.7 + seed)); R.append([p + x * h * math.cos(TAU * j / 5) + u * h * .8 * math.sin(TAU * j / 5) for j in range(5)])
    m.loft([[P[0]]] + R + [[P[-1] + A(0, 0, .02)]], [cols[(i // max(1, per // 2 + 1)) % len(cols)] for i in range(N + 1)], [one(bn)] * (N + 2), group, mirror=False)
    for i in range(7): # выбившиеся пряди
        d = unit(A(math.cos(i * 2.4 + seed), math.sin(i * 2.4 + seed), rnd.uniform(-.6, .8))); s = unit(np.cross(d, A(0, 0, 1))); p = c + d * r * A(1, 1, squash) * .95; m.lock([p - s * .1 * r, p + d * .28 * r + s * .1 * r, p + d * .3 * r + s * .42 * r], r * .1, r * .07, tuple(d), [cols[2], cols[1]], bn, group, n=3, sides=4, border=.6, mirror=False)
