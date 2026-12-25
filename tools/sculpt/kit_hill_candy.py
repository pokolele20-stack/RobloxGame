"""Горка мира 5 «сладости». Силуэт: половина свадебного торта-замка, разрезанного ножом. Ярусы ступенями растут из-под дороги к обрыву, на обрыве ровный срез.
Три главные вещи: срез слоями, в середине полость сердцем, из неё течёт ягодная начинка; вишня с дом на взбитых сливках сбоку среза; ярусы в глазури с потёками, на краях зефир и башенки с вафельными колпаками, в стенах вафельные окошки со светом.
_pit лужа сливок с кусками торта и шоколада; _land вафельный скат на зефирных подушках."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_parts import *

W = world('candy'); K = W.K; h = hill('candy'); L = h.up
# ярус: верх, где начинается, полуширина слева (+X) и справа, стенка, глазурь, потёки от и до
T = [(7.0, 11, 61, 61, 'ChocD', 'Cream', 2.0, 3.6), (26, 43, 57, 57, 'Mint', 'Cream', 3.5, 9), (47, 67, 41, 51, 'Cream', 'Choc', 4, 10), (67, 91, 38.5, 45, 'Pink', 'Cream', 4, 9.5), (85.4, 126, 36, 38, 'Mint', 'Choc', 3.5, 9)]

def rim(k, sg, step=3.0, off=0.0):
    """Край яруса сверху от среза вперёд до дороги: точки (x, s), нормали наружу."""
    top, s0, a, b = T[k][:4]; w = (a if sg > 0 else b) + off; D = L - s0 + off; e = 2 / 2.7; P = []
    for t in np.linspace(0, math.pi / 2, 160):
        x, s = w * math.cos(t) ** e, D * math.sin(t) ** e
        if x < 31.4: break
        P.append((sg * x, L - s))
    Q, d, q = line(P, step); return Q, np.stack([d[:, 1], -d[:, 0]], 1) * (sg if d[0, 1] > 0 else -sg) * (1 if d[0, 1] > 0 else 1), q

def wall(m, k, sg):
    """Стенка яруса с пухлым подолом, терраса сверху, глазурь с потёками."""
    top, s0, a, b, col, ice, lo, hi = T[k]; bot = T[k - 1][0] - .6 if k else -6.0; Q, N, q = rim(k, sg); n = len(Q)
    if (N[0] @ A(sg, 0)) < 0: N = -N
    V = lambda i, o, z: A(Q[i][0] + N[i][0] * o, -(Q[i][1] + N[i][1] * o), z); mid = (bot + top) / 2; idx = list(range(0, n - 1, 3 if k < 2 else 2)) + [n - 1]
    out = lambda c: A(sg, .35, 0)
    sheet(m, [[V(i, .9, bot) for i in idx], [V(i, .9, bot + 1.7) for i in idx], [V(i, 0, bot + 2.6) for i in idx], [V(i, .1, top - .8) for i in idx]], (lambda i, j, c, v: 'ChocD' if i < 2 else col), out, 'round')
    # терраса: от края до борта дороги, у самой дороги закрыта стенкой внутрь
    inner = [A(sg * 31.4, -Q[i][1], top) for i in idx]; sheet(m, [[V(i, -.8, top) for i in idx], inner], ice, (0, 0, 1), 'terr')
    if k < 4: sheet(m, [inner, [A(sg * 31.4, -Q[i][1], min(top, h.road(Q[i][1]) - 1)) for i in idx]], ice, (-sg, 0, 0), 'terr')
    d = drips(n, 11 * k + (3 if sg > 0 else 7), lo, hi); d[0] = lo; d[-1] = lo
    sheet(m, [[V(i, -.9, top + .15) for i in range(n)], [V(i, 1.2, top - .5) for i in range(n)], [V(i, 1.05 + .06 * d[i], top - d[i] * .8) for i in range(n)], [V(i, .2, top - d[i] - .5) for i in range(n)]], ice, lambda c: A(sg, .3, .5), 'round')

def ramp(m, sg):
    """Бок дороги над террасами: рулет слоями вдоль подъёма и шоколад, стекающий из-под бортика."""
    S = np.r_[np.arange(0, L, 8.0), L]; under = lambda s: max([-6.0] + [t[0] - .5 for i, t in enumerate(T) if s >= rim(i, sg)[0][-1][1] + 9]); R = [(1.6, 31.4, 'CakeL'), (6.5, 31.9, 'CakeL'), (9, 31.6, 'Cream'), (12, 32, 'Cream'), (13, 31.5, 'Choc'), (18, 31.9, 'Choc'), (20.5, 31.5, 'Red'), (24, 31.9, 'CakeL'), (32, 31.4, 'CakeL')]
    sheet(m, [[A(sg * x, -s, max(under(s), h.road(s) - o)) for s in S] for o, x, _ in R], [c for *_, c in R[1:]], (sg, 0, 0), 'ramp')
    s = np.r_[np.arange(4, L - 1, 3.0), L]; d = drips(len(s), 40 + sg, 2.6, 6.5); d[-1] = 3
    r = [h.road(v) for v in s]; V = lambda o, z: [A(sg * o, -v, max(q - z(i), -5)) for i, (v, q) in enumerate(zip(s, r))]
    sheet(m, [V(30.6, lambda i: 1.6), V(33.2, lambda i: 2.2), V(32.9, lambda i: 1 + d[i] * .85), V(31.5, lambda i: 1.6 + d[i])], 'Choc', (sg, 0, .4), 'round')

LAYERS = [(-6, 1.6, 'ChocD'), (1.6, 3.8, 'Cream'), (3.8, 7, 'ChocD'), (7, 13.4, 'CakeL'), (13.4, 15.6, 'Cream'), (15.6, 22.6, 'Choc'), (22.6, 26, 'Cream'), (26, 32.6, 'CakeL'), (32.6, 34.6, 'Red'), (34.6, 36.8, 'Cream'), (36.8, 43.4, 'CakeL'), (43.4, 47, 'Choc'),
    (47, 53.6, 'Choc'), (53.6, 56.6, 'Mint'), (56.6, 63.6, 'Choc'), (63.6, 67, 'Cream'), (67, 73, 'CakeL'), (73, 75, 'Red'), (75, 77, 'Cream'), (77, 85.4, 'CakeL')]

def face(m):
    """Срез: бисквит крошится мелкими гранями, крем выдавлен наружу валиком, между ними варенье. Вокруг виден слой обмазки."""
    r = np.random.default_rng(5); wave = lambda x, z: .55 * math.sin(x * .11 + z) + .35 * math.sin(x * .23 + 2 * z)
    for z0, z1, c in LAYERS:
        t = next(t for t in T if z1 <= t[0] + .01); a, b = t[2], t[3]; soft = c in ('Cream', 'Red', 'Mint') and z1 - z0 < 3.3; edge = [t_[0] for t_ in T] + [-6]; w0, w1 = (0 if z0 in edge else 1), (0 if z1 in edge else 1)
        n = round((a + b) / (5.6 if not soft else 7.5)); X = np.linspace(-b, a, n + 1); lo = lambda x: z0 + w0 * wave(x, z0); hi = lambda x: z1 + w1 * wave(x, z1)
        if soft: G = [[A(x, -L - .1, lo(x)) for x in X], [A(x, -L - 1.3 - .35 * math.sin(x * .7 + z0), (lo(x) + hi(x)) / 2 - .2) for x in X], [A(x, -L - .1, hi(x)) for x in X]]
        else:
            q = max(1, round((z1 - z0) / 3)); G = [[A(x, -L - .1, lo(x)) for x in X]] + [[A(x + (r.uniform(-1.4, 1.4) if 0 < j < n else 0), -L - (r.uniform(-.1, 1.0) if 0 < j < n else .1), lo(x) + (hi(x) - lo(x)) * (i + .0) / q + r.uniform(-.5, .5)) for j, x in enumerate(X)] for i in range(1, q)] + [[A(x, -L - .1, hi(x)) for x in X]]
        dark = {'CakeL': 'Cake', 'Choc': 'ChocD'}.get(c, c); sheet(m, G, (lambda i, j, p, v: dark if not soft and r.random() < .05 else c), (0, -1, 0), 'round' if soft else 'crumb')
    for k, t in enumerate(T):      # обмазка по краю среза и сверху ступеней
        z0 = T[k - 1][0] if k else -6
        for sg, w in ((1, t[2]), (-1, t[3])):
            c = 'Cream' if t[4] in ('Mint', 'Pink') else 'Choc' if k else 'ChocD'; m.box((sg * (w - .3), -L - .2, (z0 + t[0]) / 2), (2.2, 2.6, t[0] - z0 + .4), t[4], bevel=0)

def heart(k, n=18):
    """Контур сердца: ширина 2k."""
    return [(k * (16 * math.sin(t) ** 3) / 16, k * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15) for t in [TAU * j / n for j in range(n)]]

def jam(m):
    """Начинка: полость сердцем посреди среза в валике варенья, из неё по слоям сползает джем до самой земли."""
    cx, cz = -5, 56; R = lambda k, y: [A(cx + a, -L - y, cz + b) for a, b in heart(k)]
    sheet(m, [R(16.6, .2), R(16.2, 2.6), R(14.6, 3.3), R(13, 2.2), R(12.4, .7)], ['RedD', 'Red', 'Red', 'RedD'], (0, -1, 0), 'round', loop=True); sheet(m, [R(12.6, .8), R(7.5, 2.2), [A(cx, -L - 2.6, cz - 1)] * 18], 'GlowPink', (0, -1, 0), 'glow', loop=True)
    # потёки начинаются по нижнему краю сердца, длина у каждого своя, средний доходит до земли
    X = np.linspace(-1, 1, 29); D = np.interp(X, [-1, -.93, -.84, -.74, -.66, -.56, -.46, -.36, -.27, -.16, -.02, .1, .18, .28, .38, .5, .57, .66, .76, .86, .94, 1], [2, 15, 17, 14, 5, 23, 28, 25, 11, 41, 45, 42, 14, 26, 29, 25, 9, 16, 19, 15, 4, 1.5]); G = []
    for u in (0, .1, .35, .7, .92, 1.0): G.append([A(cx + x * 14.6 + .5 * math.sin(6 * u + 3 * x), -L - .1 - (0 if u == 1 else (2.2 + .9 * math.cos(16 * x + 1)) * (1 if u < .9 else .8)), max(cz - 15.2 + 15 * abs(x) ** 1.15 - D[j] * u, -4)) for j, x in enumerate(X)])
    sheet(m, G, 'Red', (0, -1, .1), 'round')
    for x, z, l, w in ((-7.2, 44, 19, 1.0), (-.6, 38, 36, 1.35), (5.4, 43, 20, .9)):      # светлые струи поверх джема
        V = [(cx + x + .5 * math.sin(3 * u + x), z - l * u, w * (math.sin(math.pi * min(1, .1 + u * .9)) ** .6 + .05)) for u in np.linspace(0, 1, 7)]; sheet(m, [[A(a - b, -L - 2.9, z) for a, z, b in V], [A(a, -L - 4.7, z) for a, z, b in V], [A(a + b, -L - 2.9, z) for a, z, b in V]], 'GlowPink', (0, -1, 0), 'glow')

def top(m):
    """Глазурь над срезом: свисает из-под края дороги."""
    X = np.arange(-38, 36.1, 2.0); d = drips(len(X), 9, 3, 10); d[0] = d[-1] = 3; z = 85.4; V = lambda y, f: [A(x, -L - y, f(j)) for j, x in enumerate(X)]
    sheet(m, [V(-2, lambda j: z), V(1.0, lambda j: z), V(2.2, lambda j: z - 1.4), V(1.9, lambda j: z - d[j] * .8), V(.3, lambda j: z - d[j] - .5)], 'Choc', (0, -1, .3), 'round')

def mallow(m, at, r, c, rot=(0, 0, 0)):
    """Зефирка: бочонок с фаской."""
    m.lathe([(r * .92, -.3), (r * 1.05, r * .75), (r * .84, r * 1.5), (0, r * 1.66)], [c], at, rot, 7, group='round')

def berry(m, at, r, a=0.0):
    """Половинка клубники на срезе: красная, внутри светлая, лицом вперёд, повёрнута на a."""
    q = [(0, -1.25), (.55, -.75), (.95, 0), (.85, .62), (.36, .82), (0, .7), (-.36, .82), (-.85, .62), (-.95, 0), (-.55, -.75)]; n = len(q); c, s = math.cos(a), math.sin(a); R = lambda k, y: [A(at[0] + (x * c - z * s) * r * k, at[1] - y, at[2] + (x * s + z * c) * r * k) for x, z in q]
    sheet(m, [R(1, 0), R(1, 1.0), R(.64, 1.6)], 'Red', (0, -1, 0), 'round', loop=True); sheet(m, [R(.64, 1.6), [A(at[0], at[1] - 1.9, at[2])] * n], 'Cream', (0, -1, 0), 'berry', loop=True)

def turret(m, at, r, hh, col, roof):
    """Башенка: зефирный столбик, светлое окошко, вафельный колпак с шариком. hh вся высота."""
    x, y, z = at; m.lathe([(r * 1.08, -.5), (r, 1.2), (r, hh * .42), (r * 1.2, hh * .46), (r * 1.2, hh * .54)], [col, col, 'Cream', 'Cream'], at, sides=8, group='tur')
    m.net([[A(x + r * k * math.cos(-TAU * (j + .5 * i) / 8), y + r * k * math.sin(-TAU * (j + .5 * i) / 8), z + hh * q) for j in range(8)] for i, (k, q) in enumerate(((1.36, .52), (.8, .72), (.1, .93)))], lambda i, j, c, v: roof[(i + j) % 2], 'roof', loop=True); m.ball((x, y, z + hh * .94), r * .3, 'Red')

def window(m, p, n, w=5.4, hh=8.4):
    """Вафельное окошко: рама, светлое стекло, решётка, ставень-карниз из крема."""
    N = unit(A(*n)); X = unit(np.cross(A(0, 0, 1), N)); Z = A(0, 0, 1); o = A(*p); arch = [(-.5, 0), (.5, 0), (.5, .62), (.32, .9), (0, 1), (-.32, .9), (-.5, .62)]; R = lambda k, t, dz=0: [o + X * a * w * k + Z * (hh * .5 + (b - .5) * hh * (k if k < 1 else 1 + (k - 1) * w / hh) + dz) + N * t for a, b in arch]; f = lambda c: N
    sheet(m, [R(1.3, -.4), R(1.26, 1.3), R(.96, .7)], ['Waffle', 'CakeL'], f, 'win', loop=True); sheet(m, [R(.98, .6), [o + Z * hh * .5 + N * .6] * 7], 'Glow', f, 'win', loop=True)
    for a, b in ((o + N * .8, o + N * .8 + Z * hh * .95), (o - X * w * .48 + Z * hh * .42 + N * .8, o + X * w * .48 + Z * hh * .42 + N * .8)): d = unit(np.cross(b - a, N)) * .32; sheet(m, [[a - d, b - d], [a + d + N * .3, b + d + N * .3]], 'Waffle', f, 'win')
    m.beam(o - X * w * .85 - Z * .4 + N * .9, o + X * w * .85 - Z * .4 + N * .9, 1.8, 1.2, 'Cream', bevel=0)

def cherry(m, at, r):
    """Вишня с дом: блик, ямка, хвостик с листом, под ней гнездо взбитых сливок."""
    x, y, z = at; W.whip(m, (x, y, z - r * 1.05), r * 1.12, r * 1.0, 'Cream', 8, .3, prof=((.86, 0), (1.05, .16), (1.0, .42), (.8, .66)), dent=.84)
    hot = unit(A(.55, -.45, .72)); m.lathe([(r * .3, -r * .97), (r * .72, -r * .72), (r * .97, -r * .22), (r * .99, r * .22), (r * .8, r * .64), (r * .42, r * .9), (r * .1, r * .78)], ['RedD', 'RedD', 'Red'], at, (0, 9, 0), 14, group='round')
    P = lambda a, b, k=1.0: A(*at) + r * k * unit(hot + a * unit(np.cross(hot, A(0, 0, 1))) + b * unit(np.cross(np.cross(hot, A(0, 0, 1)), hot)))
    G = [[P(k * .34 * math.cos(TAU * j / 8), k * .2 * math.sin(TAU * j / 8), 1.035) for j in range(8)] for k in (1, 0)]; sheet(m, G, 'Cream', lambda c: hot, 'shine', loop=True)

def edge(k, sg):
    Q, N, q = rim(k, sg); return Q, N if N[0] @ A(sg, 0) > 0 else -N, q

@K.prop
def hill_candy_up(m):
    m.lit = lambda v: .44; r = np.random.default_rng(4)
    for sg in (1, -1):
        for k in range(5): wall(m, k, sg)
        ramp(m, sg)
    S = np.linspace(0, L, 15); sheet(m, [[A(x, -s, h.road(s) - 1.6 if s else -2) for s in S] for x in (-31.4, 31.4)], 'CakeL', (0, 0, 1), 'top')
    face(m); jam(m); top(m)
    for x, z, q, a in ((27, 14.6, 3.5, .5), (-31, 14.4, 3.9, -.3), (45, 14.4, 2.8, -.7), (-24, 34.9, 3.8, .2), (24, 35, 4.0, -.35), (-42, 34.8, 3.0, .6), (26, 55.2, 3.4, .3), (-31, 55, 3.6, -.5), (9, 75.4, 3.0, .4), (-19, 75, 3.4, -.2), (27, 75.4, 2.7, -.6)): berry(m, (x, -L - .3, z), q, a)
    for i in range(36):      # поры бисквита
        z0, z1, c = [q for q in LAYERS if q[2] in ('CakeL', 'Choc') and q[1] - q[0] > 5][i % 8]; t = next(t for t in T if z1 <= t[0] + .01); x, z, q = r.uniform(-t[3] + 4, t[2] - 4), r.uniform(z0 + 1.6, z1 - 1.6), r.uniform(.5, 1.0); w = r.uniform(1.2, 1.9)
        if not (abs(x + 5) < 17 and z < 70): sheet(m, [[A(x + q * w * math.cos(TAU * j / 6), -L - 1.15, z + q * math.sin(TAU * j / 6)) for j in range(6)], [A(x, -L - .95, z)] * 6], 'Cake' if c == 'CakeL' else 'ChocD', (0, -1, 0), 'pore', loop=True)
    cherry(m, (49.5, -L + 14, 40), 12)
    for k, sg in ((1, 1), (1, -1), (2, 1), (2, -1), (3, 1), (3, -1)):      # башенка на переднем углу каждого яруса: видна с подъезда
        Q, N, q = edge(k, sg); a = len(Q) - 1 - (3 if k < 4 else 2); q = 4.6 if k == 1 else 3.9 if k < 4 else 3.0; p = Q[a] - N[a] * (q * .9); p[0] = sg * max(abs(p[0]), 31.6 + q * 1.3); turret(m, (p[0], -p[1], T[k][0] - .2), q, h.road(p[1]) + (6.6 if k < 4 else 3.4) - T[k][0], ('Cream', 'Pink', 'Mint', 'Cream')[k - 1], ('Waffle', 'Cake'))
    # зефир на краях ярусов: группами разного роста
    for k in range(1, 5):
        for sg in (1, -1):
            Q, N, q = edge(k, sg); s = 3.6 if k > 1 else 6.0; i = 0
            while s < q[-1] - 13:
                a = min(len(Q) - 1, int(np.searchsorted(q, s))); big = r.uniform(2.3, 3.2) if k < 4 else 1.9; p = Q[a] - N[a] * (big * .7)
                if not (k == 1 and sg > 0 and p[1] > L - 32): mallow(m, (p[0], -p[1], T[k][0]), big, 'Pink' if i % 4 == 1 else 'Cream' if T[k][5] == 'Choc' or i % 4 == 2 else 'Mint' if i % 4 == 3 and T[k][4] != 'Mint' else 'Pink')
                s += big * 2.2 + (r.uniform(.8, 2) if i % 3 != 2 else r.uniform(11, 17)); i += 1
    for k, sg, f in ((1, 1, .1), (1, 1, .42), (1, 1, .68), (1, -1, .12), (1, -1, .36), (1, -1, .66), (2, 1, .3), (2, 1, .62), (2, -1, .2), (2, -1, .5), (3, 1, .2), (3, 1, .52), (3, -1, .3), (3, -1, .62), (4, 1, .45), (4, -1, .4)):
        Q, N, q = edge(k, sg); a = int(len(Q) * f); window(m, (Q[a][0], -Q[a][1], T[k - 1][0] + 4.2), (N[a][0], -N[a][1], 0), 4.6 if k > 1 else 5.4, 7.2 if k > 1 else 8.2)
    check(m, h.road, (0, L), name='up')

def wedge(m, at, l, w, hh, rot):
    """Упавший кусок торта: клин слоями, сверху глазурь, на спинке крем."""
    n0 = len(m.t); q = [(0, -l * .55), (w / 2, l * .4), (0, l * .5), (-w / 2, l * .4)]; Z = [(0, 'CakeL'), (.3, 'Cream'), (.4, 'Red'), (.47, 'CakeL'), (.77, 'Choc'), (1, 'Choc')]; R = lambda k, z: [A(x * k, y * k, z * hh) for x, y in q]
    for (a, c), (b, _) in zip(Z, Z[1:]): k = 1.05 if c in ('Cream', 'Red', 'Choc') and a else 1; sheet(m, [R(.96, a), R(k, a), R(k, b), R(.96, b)], c, lambda p: A(p[0], p[1], 0), 'slice%d' % (a * 100), loop=True)
    sheet(m, [R(1.05, 1), [A(0, 0, hh * 1.03)] * 4], 'Choc', (0, 0, 1), 'slice', loop=True); sheet(m, [R(1.0, 0), [A(0, 0, 0)] * 4], 'CakeL', (0, 0, -1), 'slice', loop=True); W.whip(m, (0, l * .2, hh), w * .24, w * .34, 'Cream', 6, .4); m.ball((0, l * .2, hh + w * .34), w * .14, 'Red'); m.turn(n0, rot, at)

def bar(m, at, nx, ny, a, t, rot):
    """Обломок плитки шоколада: дольки с фаской."""
    n0 = len(m.t); m.box((0, 0, 0), (nx * a, ny * a, t), 'ChocD', bevel=.3)
    for i in range(nx):
        for j in range(ny): m.box(((i - (nx - 1) / 2) * a, (j - (ny - 1) / 2) * a, t * .5 + .5), (a * .84, a * .84, 1.2), 'Choc', bevel=0, taper=(.72, .72))
    m.turn(n0, rot, at)

def macaron(m, at, r, c, rot):
    n0 = len(m.t); m.lathe([(r * .7, -r * .62), (r, -r * .4), (r * 1.02, -r * .16), (r * .92, -r * .14), (r * .92, r * .14), (r * 1.02, r * .16), (r, r * .4), (r * .66, r * .66), (0, r * .74)], [c, c, 'Cream', 'Cream', 'Cream', c], sides=9, group='round'); m.turn(n0, rot, at)

@K.prop
def hill_candy_pit(m):
    m.lit = lambda v: .46; r = np.random.default_rng(8); g = -2.3
    W.puddle(m, 50, 1.5, 'Cream', 9, 3, (0, 0, g), 1.32); W.puddle(m, 19, 1.4, 'Red', 7, 5, (-6, 50, g + 1.6), 1.0, 'Pink')
    n0 = len(m.t); wedge(m, (-24, 22, 5), 38, 26, 17, (74, 8, 118)); wedge(m, (25, -16, .6), 26, 18, 12, (-8, 5, -40)); bar(m, (33, 26, 2.6), 3, 4, 7, 2.6, (24, -16, 28)); bar(m, (-33, -26, 1.2), 2, 3, 6.4, 2.4, (-22, 12, -30)); bar(m, (3, 6, -.6), 2, 1, 6, 2.2, (10, 14, 65)); trim(m, n0, (0, 0, -7), (0, 0, -1))
    macaron(m, (-4, -30, 3.4), 7.2, 'Mint', (24, 10, 0)); macaron(m, (43, 2, 4.2), 6.2, 'Pink', (66, 0, 40)); macaron(m, (-46, -4, 3.2), 5.6, 'Mint', (12, -24, 0)); cherry(m, (10, 27, 4.4), 4.6); cherry(m, (-20, -52, 3.4), 3.6)
    for x, y, q in ((-44, 46, 8), (46, 52, 7), (38, -46, 6)): W.whip(m, (x, y, g + 1), q, q * 1.15, 'Cream', 7, .5)
    for x, y, q, c in ((-10, 46, 3.6, 'Cream'), (22, 48, 3.2, 'Pink'), (18, -46, 3, 'Mint'), (-38, -48, 3.2, 'Pink'), (30, 6, 2.8, 'Pink')): mallow(m, (x, y, g + 1), q, c, (r.uniform(-50, 50), r.uniform(-50, 50), 0))
    for i in range(10): a = 2.4 * i; d = 13 + 3.6 * i; W.sprinkle(m, (d * math.cos(a), 1.35 * d * math.sin(a), g + 2.1), (0, 0, 1), r.uniform(0, 3.1), 4.4, .75, W.SPR[i % 6])
    check(m, lambda s: 99, (-99, 99), name='pit')

@K.prop
def hill_candy_land(m):
    m.lit = lambda v: .46; r = np.random.default_rng(3); R = lambda s: h.ramp(s) if s > 0 else h.low; D = h.down; X = 38.5; S = np.r_[-3.0, np.linspace(0, D, 9)]
    top_ = [[A(x, -s, max(R(s) - 1.6, -2.2) if abs(x) < 32 else max(R(s) - .9, -2)) for s in S] for x in (-X, -31.4, 31.4, X)]; sheet(m, top_, 'Waffle', (0, 0, 1), 'waf')
    low = lambda s: max(R(s) - 5.4, -5)
    for sg in (1, -1):      # борт вафли: рёбра решётки сверху и сбоку
        sheet(m, [[A(sg * X, -s, max(R(s) - .9, -2)) for s in S], [A(sg * X, -s, low(s)) for s in S]], 'CakeL', (sg, 0, 0), 'waf')
        for x in (32.4, X): [m.beam((sg * x, -a, max(R(a) - .6, -1.8)), (sg * x, -b, max(R(b) - .6, -1.8)), 1.5, 1.7, 'Waffle', bevel=0) for a, b in zip(S, S[1:])]
        for s in np.arange(-2.4, D - 4, 5.2): m.beam((sg * 32, -s, R(s) - .5), (sg * (X + .5), -s, R(s) - .5), 1.4, 1.5, 'Waffle', bevel=0); m.beam((sg * X, -s, R(s) - .6), (sg * X, -s - 1.6, low(s) - .1), 1.4, 1.2, 'Waffle', up=(sg, 0, 0), bevel=0)
    n = 15; x = np.linspace(-X, X, n); sheet(m, [[A(v, 3, R(0) - .9) for v in x], [A(v, 3, R(0) - 5.4) for v in x]], 'CakeL', (0, 1, 0), 'waf')
    for v in x[::1]: m.box((v, 3.3, R(0) - 3.1), (1.4, 1.6, 4.8), 'Waffle', bevel=0)
    for z in (-1, -5.3): m.box((0, 3.4, R(0) + z), (2 * X + 1.6, 1.9, 1.5), 'Waffle', bevel=.3)
    sheet(m, [[A(v, .5, z) for v in (-X, X)] for z in (R(0) - 5, -4)], 'Cream', (0, 1, 0), 'waf')
    # подушки из зефира под вафлей: торцом к летящим, сплющены весом, между ними крем
    x0 = -38.0
    for w, c in ((17, 'Cream'), (14.5, 'Pink'), (18.5, 'Cream'), (13, 'Mint'), (16.5, 'Pink')):
        n0 = len(m.t); m.lathe([(.5, -.8), (.8, -.7), (1, 0), (1.03, 8), (1, 18), (1, 30)], [c], sides=14, group='round'); hh = (R(0) - 5.4 + 6) / 2
        for t in m.t[n0:]: t[1] = np.array([[x0 + w / 2 + p[0] * w * .53, 1.6 - p[2] + (0 if p[2] > 0 else -p[2] * .4), np.clip(p[1] * hh * 1.12, -hh, hh) + R(0) - 5.4 - hh] for p in t[1]])
        q = np.concatenate([t[1] for t in m.t[n0:]]); o = q.mean(0)
        for t in m.t[n0:]:
            if nrm(t[1]) @ (t[1].mean(0) - o) < 0: t[1] = t[1][[0, 2, 1]]
        for t in m.t[n0:]:      # у хвоста вафля ложится на землю и прижимает их
            for p in t[1]: p[2] = min(p[2], R(-p[1]) - 4.4)
        x0 += w - .6
    for sg in (1, -1):      # крем, выдавленный из-под вафли, и зефир у бока
        s = np.arange(-3, D - 7, 2.8); d = drips(len(s), 5 + sg, 2, 6); V = lambda o, f: [A(sg * o, -v, max(low(v) + f(i), -3)) for i, v in enumerate(s)]; sheet(m, [V(X - 1.5, lambda i: 1), V(X + 1.7, lambda i: .4), V(X + 1.5, lambda i: -d[i] * .8), V(X - .6, lambda i: -d[i] - .5)], 'Cream', (sg, 0, .3), 'round')
        for s, q, c in ((3, 6.2, 'Pink'), (13.5, 5, 'Cream'), (21.5, 3.6, 'Mint')): mallow(m, (sg * (X + q * .5), -s - (2 if sg < 0 else 0), -3), q, c if sg > 0 else {'Pink': 'Mint', 'Mint': 'Pink'}.get(c, c), (0, 0, 20))
    check(m, h.ramp, (0, D), name='land')
K.done()
