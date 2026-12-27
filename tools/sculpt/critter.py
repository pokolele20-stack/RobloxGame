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
    return Model(mid, {**colors, **BASE}, B, gait=None)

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
