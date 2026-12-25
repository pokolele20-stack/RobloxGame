"""Горки мира 3 «кристаллы».
Силуэт: хрустальный мост-собор взбирается в небо: стрельчатые арки от пилона к пилону, каждая выше прошлой, пилоны это друзы, их острия торчат над дорогой.
Три главные вещи: витраж-роза под обрывом, розовые и бирюзовые лепестки вокруг золотой звезды, между стёклами светятся щели; арки вдоль боков; секция моста с хрустальными рёбрами и светящимися подвесками.
hill_crystal_up только опоры: полотно падает под хранителем, они остаются; hill_crystal_seg секция 20 studs; hill_crystal_pit обломки прошлых секций среди друз; hill_crystal_land уцелевший устой."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_kit import *
W = world('crystal'); K = W.K; h = hill('crystal'); gem = W.gem

def rib(m, P, r, pal, n=8, sides=5, taper=None, spin=0.0):
    """Ребро арки: гранёный брус по кривой, цвет от света."""
    at = W.spline(P); R = W.steps(taper) if taper else lambda s: 1; cord(m, at, lambda s: r * R(s), lambda s, c, n_: W.tone(pal, n_), n, sides, 0, spin, True, 'gem')

def pylon(m, x, y, top, r, pal, pal2, seed=0, base=7.0):
    """Пилон: главный кристалл от земли до острия, вокруг него три младших, внизу порода со мхом."""
    s = 1 if x > 0 else -1; rnd = np.random.default_rng(seed); W.crag(m, (x + s * 1.5, y, -4), base + 4, r * 1.75, seed + 1, sides=7); W.crag(m, (x + s * r * 1.5, y + r * .9, -4), base * .6 + 4, r * 1.1, seed + 3); W.crag(m, (x + s * r * .9, y - r * 1.5, -4), base * .45 + 4, r * 1.1, seed + 5)
    gem(m, (x, y, 0), (s * .015, 0, 1), top, r, pal, sides=6, neck=.86, base=.84, cut=True, spin=seed * .7, bands=())
    for i, (a, k, w, t) in enumerate(((.2, .66, .56, .10), (2.1, .5, .5, .13), (4.2, .4, .5, .16), (5.4, .27, .42, .28))): gem(m, (x + s * r * .85 * math.cos(a), y + r * .95 * math.sin(a), base * .5), (s * t * (1 + .5 * math.cos(a)), t * math.sin(a), 1), top * k, r * w, (pal2, pal)[i % 2], sides=5 if i > 1 else 6, neck=.74, spin=i + seed, cut=i == 0)

PIER = ((38, 'teal', 'pink'), (70, 'pink', 'teal'), (104, 'teal', 'pink'))
X = 40.0
@K.prop
def hill_crystal_up(m):
    m.lit = lambda v: .72 if v[1] < -128 else .3
    for s in (1, -1):
        for i, (d, a, b) in enumerate(PIER):
            if s < 0: a, b = b, a
            top = h.road(d) + (6.5 if d < 100 else 4); r = 4.2 + .7 * i; pylon(m, s * (X + r * .7), -d, top, r, a, b, i * 3 + (s > 0), 5 + 3 * i)
            q = h.road(d) - 13; rib(m, [(s * (X + 2), -d, max(q - 20, 3)), (s * 35, -d, q - 9), (s * 20, -d, q - 2.5), (0, -d, q)], 2.0, 'white', 7, 5, (1.4, 1.15, .9, .85)); s > 0 and gem(m, (0, -d, q + .5), (0, 0, -1), 6.5, 2.7, 'white', neck=.5, foot=.2, cut=True, spin=i)      # поперечные рёбра держат полотно
        # стрельчатые арки вдоль бока
        D = [14] + [p[0] for p in PIER] + [134]
        for i, (a, b) in enumerate(zip(D, D[1:])):
            u, v = (a + b) / 2, h.road; top = v(u) - 8; za, zb = max(-2, v(a) * .42 - 3), max(0, v(b) * .42 - 3); pal = ('pink', 'teal', 'pink', 'teal')[i] if s > 0 else ('teal', 'pink', 'teal', 'pink')[i]; x = s * (X + .5)
            if i: rib(m, [(x, -a - 2, za), (x, -a - (u - a) * .3, za + (top - za) * .62), (x, -a - (u - a) * .66, za + (top - za) * .9), (x, -u, top)], 1.9, pal, 7, 5, (1.35, 1, .9, .95))
            rib(m, [(x, -b + 2, zb), (x, -b + (b - u) * .3, zb + (top - zb) * .62), (x, -b + (b - u) * .66, zb + (top - zb) * .9), (x, -u, top)], 1.9, pal, 7, 5, (1.35, 1, .9, .95))
            gem(m, (x, -u, top - 4.5), (0, 0, 1), 11, 2.4, 'white', neck=.6, foot=.35, cut=True, spin=i); gem(m, (x, -u, top - 5.5), (0, 0, -1), 5 + i, 1.1, 'glow', sides=5, neck=.4, spin=i)      # замок и подвеска
    # торец: стена с витражом-розой между двумя друзами
    C = A(0, 0, 34); y0 = -133.0; rnd = np.random.default_rng(3)
    P = [(-31, -4), (31, -4), (31, 48), (21, 58), (0, 64), (-21, 58), (-31, 48)]; S = [(rnd.uniform(-29, 29), rnd.uniform(-3, 62)) for _ in range(40)]; S = [q for q in S if math.hypot(q[0], q[1] - C[2]) > 17][:23] + [(0, 34)]
    for i, q in enumerate(cells(P, S)):
        if len(q) > 2 and i < len(S) - 1: pane(m, q, 6 + 2.2 * (i % 3), ('Rock', 'RockL', 'Plum', 'Rock', 'TealD', 'PinkD')[i % 6], 'RockD', ('RockL', 'Rock', 'RockL')[i % 3], 1.0, y=y0 + 3, swell=.8)
    disc = lambda r, y, n=24: [A(C[0] + r * math.sin(TAU * j / n), y, C[2] + r * math.cos(TAU * j / n)) for j in range(n)]
    m.net([disc(23.0, y0 + 2), disc(23.4, y0 - 3), disc(21.8, y0 - 5.4), disc(20.0, y0 - 5.0), disc(19.4, y0 - 2.6)], lambda i, j, c, n: ('RockL', 'White', 'PinkL', 'AmbM')[i] if i != 1 else ('White', 'TealL', 'PinkL')[j % 3], 'rose', loop=True); b = disc(20, y0 - 2.4); [W.tri(m, 'Glow', (A(0, y0 - 2.4, C[2]), b[j], b[(j + 1) % 24]), (0, -1, 0), 'rose') for j in range(24)]; [W.tri(m, 'Plum', (A(0, y0 - 1, C[2]), b[j] + A(0, 1.4, 0), b[(j + 1) % 24] + A(0, 1.4, 0)), (0, 1, 0), 'rose') for j in range(24)]
    rot = lambda a, q: [(C[0] + u * math.cos(a) + v * math.sin(a), C[2] - u * math.sin(a) + v * math.cos(a)) for u, v in q]
    for i in range(8):
        a = TAU * i / 8; c = PAL_[i % 2]; pane(m, rot(a, [(0, 7.0), (2.8, 10.2), (3.4, 14.2), (0, 18.9), (-3.4, 14.2), (-2.8, 10.2)]), 2.6, c[1], c[3], c[0], .7, y=y0 - 3, swell=.9, inner=c[0])
        a += TAU / 16; c = PAL_[(i + 1) % 2]; pane(m, rot(a, [(0, 11.6), (2.0, 14.6), (3.0, 18.4), (0, 19.2), (-3.0, 18.4), (-2.0, 14.6)]), 2.0, c[2], c[3], c[1], .5, y=y0 - 2.8, swell=.5); pane(m, rot(a, [(0, 6.4), (1.3, 8.4), (0, 10.8), (-1.3, 8.4)]), 2.0, 'White', 'PinkL', 'White', .4, y=y0 - 2.8, swell=.5)
    for i in range(8): a = TAU * i / 8 + .39; gem(m, (0, y0 - 3.4, C[2]), (math.sin(a), -.12, math.cos(a)), 7.4 if i % 2 else 6.0, 1.7, 'amb', sides=4, neck=.45, spin=.78)
    orb(m, (0, y0 - 4.2, C[2]), (3.6, 3.0, 3.6), 'GlowGold', 2)
    for s in (1, -1):      # друзы по бокам торца, растут наружу
        a, b = ('pink', 'teal') if s > 0 else ('teal', 'pink')
        for i, (x, y, dx, dy, l, w, pal) in enumerate(((33.5, -131, .02, -.02, 73, 6.6, a), (41, -127, .09, .0, 60, 5.6, b), (31, -139, .05, -.09, 47, 4.8, b), (46, -134, .2, -.08, 44, 5.0, a), (38, -140, .16, -.16, 30, 4.2, a), (51, -124, .26, .05, 31, 4.4, b), (27, -141, -.06, -.18, 21, 3.2, a), (55, -132, .42, -.1, 20, 3.6, a), (44, -141, .3, -.3, 17, 3.0, b))):
            if s < 0: l, w = l * (.94 if i % 2 else 1.0), w * (1.08 if i % 2 else .94)
            gem(m, (s * x, y, 0), (s * dx, dy, 1), l, w, pal, neck=.8 if i < 3 else .7, base=.82, cut=i < 4, spin=i * .8 + s)
        for i, (x, y, H, r) in enumerate(((35, -146, 8.5, 6.2), (47, -144, 4.5, 4.6), (57, -133, 9, 6.6), (27, -148, 3.4, 4), (57, -120, 12, 6), (19, -142, 6.4, 5.6), (9.5, -144, 2.6, 4.2), (4 * s, -141, 4.6, 5))[:8 if s > 0 else 7]): W.crag(m, (s * x + 1.5 * (s < 0), y + (s < 0) * (i % 3), -4), H + 4 + (s < 0) * (i % 2) * 1.6, r, i + 4 + (s > 0), sides=6)
        for i, (x, y, l, w, t) in enumerate(((23.5, -145, 13, 2.2, -.1), (26, -148, 6.5, 1.5, .3), (21, -148, 5, 1.2, -.45), (12 + 3 * s, -146, 7.5, 1.7, -.15))): gem(m, (s * x, y + .4, -2), (s * t, -.2, 1), l + 3, w, ('glow', 'glowp')[(i // 3 + (s > 0)) % 2], sides=5, neck=.6, spin=i)
        # начало моста: уступы породы со мхом и мелкая друза
        for i, (x, d, H, r) in enumerate(((39, 6, 2, 5), (41, 17, 5, 6), (47, 27, 4, 5.5), (52, 48, 6, 6), (50, 86, 7, 6), (56, 72, 4, 5))): W.crag(m, (s * x, -d, -4), H + 4, r, i + 11 + (s > 0), sides=6)
        for i, (x, d, l, w, t) in enumerate(((38.5, 8, 7, 1.7, .2), (42, 18, 13, 2.4, .12), (46, 14, 7, 1.7, .5), (48, 28, 10, 2.1, .35), (53, 47, 13, 2.4, .3), (51, 88, 15, 2.8, .3), (57, 73, 9, 2, .5))): gem(m, (s * x, -d, 1), (s * t, .1 * (-1) ** i, 1), l, w, ('teal', 'pink')[(i + (s > 0)) % 2], cut=i in (1, 5), spin=i)
    floor(m, -5)
PAL_ = (('PinkL', 'Pink', 'PinkM', 'PinkD'), ('TealL', 'Teal', 'TealM', 'TealD'))

@K.prop
def hill_crystal_seg(m):
    # полотно на рёбрах: свод между боками, по краям гранёный бортик с остриями, снизу светящиеся подвески
    Y = [-9.9, -5, 0, 5, 9.9]; prof = [(-37, -2.2), (-36, -7.5), (-28, -8.2), (-14, -6.0), (0, -4.8), (14, -6.0), (28, -8.2), (36, -7.5), (37, -2.2)]
    G = [[A(x, y, z - (1.0 if i % 2 == 0 and 0 < j < 8 else 0)) for j, (x, z) in enumerate(prof)] for i, y in enumerate(Y)]
    m.net(G, lambda i, j, c, n: ('PinkM', 'TealM')[int(c[0] < 0)] if j in (0, 7) else ('TealD', 'Rock', 'TealM', 'PinkD', 'Rock', 'PinkM')[(j + 2 * i) % 6], 'deck')
    # на перегибе вторая плита уходит вниз, поэтому дальний край секции ниже, но внутри плиты
    T = [[A(x, y, z - (0 if y > -9 or abs(x) == 37 else 1.4 if abs(x) > 33 else 2.1)) for x, z in ((37, -2.2), (36.2, .5), (33.2, .8), (32.4, -1.4), (0, -1.6), (-32.4, -1.4), (-33.2, .8), (-36.2, .5), (-37, -2.2))] for y in (-9.9, 0, 9.9)]; m.net([g[::-1] for g in T[::-1]], lambda i, j, c, n: ('PinkM', 'PinkL', 'PinkM', 'RockL', 'RockL', 'TealM', 'TealL', 'TealM')[j], 'deck')
    for y, s in ((-9.9, -1), (9.9, 1)):
        q = [A(x, y, z - (1.0 if 0 < j < 8 else 0)) for j, (x, z) in enumerate(prof)]; t = [A(p[0], y, (.5 if s > 0 else -.9) if abs(p[0]) > 35 else -1.5 if s > 0 else -3.6) for p in q]; [W.quad(m, 'White' if j in (0, 7) else ('Rock', 'RockL')[j % 2], q[j], q[j + 1], t[j + 1], t[j], (0, s, 0), 'deck') for j in range(8)]
        for x, w, c in ((-24, 5.4, 'TealM'), (-14, 4.4, 'Teal'), (-5, 3.6, 'TealL'), (5, 3.6, 'PinkL'), (14, 4.4, 'Pink'), (24, 5.4, 'PinkM')):      # гранёные вставки на торце
            e = A(0, s * .5, 0); u = [A(x + w * a, y, z) for a, z in (((-.8, -3.6), (0, -2.0), (.8, -3.6), (0, -5.4 - .5 * (w - 3.6))) if s > 0 else ((-.8, -4.9), (0, -3.9), (.8, -4.9), (0, -5.8 - .5 * (w - 3.6))))]; k = (u[0] + u[2]) / 2 + e; [W.tri(m, c if g in (0, 3) else {'TealM': 'TealD', 'Teal': 'TealM', 'TealL': 'Teal', 'PinkL': 'Pink', 'Pink': 'PinkM', 'PinkM': 'PinkD'}[c], (k, u[g], u[(g + 1) % 4]), (0, s, 0), 'deck') for g in range(4)]
    for s in (1, -1):
        rib(m, [(s * 37, 0, -9.5), (s * 26, 0, -9.6), (s * 12, 0, -7.2), (0, 0, -6.2)], 1.5, 'white', 5, 5, (1.2, 1, .9, .9)); a, b = ('pink', 'teal') if s > 0 else ('teal', 'pink')
        for i, (y, l, w, d, p) in enumerate(((-6.8, 5.4, 1.35, .3, a), (-1.2, 8.2, 1.9, .16, a), (4.6, 6.2, 1.5, .34, b), (8.2, 3.8, 1.1, .1, a))): gem(m, (s * 35, y, -1.6), (s * d, .1 * (-1) ** i, 1), l, w, p, sides=6 if i == 1 else 5, neck=.62, spin=i + s, cut=i == 1)
        for x, y, l, w, c in ((20, 0, 5.4, 1.5, 'glow' if s < 0 else 'glowp'), (36, -5, 4.4, 1.5, b), (35.6, 5, 6, 1.7, a)): gem(m, (s * x, y, -6.2), (0, 0, -1), l, w, c, sides=5, neck=.45, spin=x)
    gem(m, (0, 0, -5.0), (0, 0, -1), 7.5, 1.9, 'glow', neck=.4, spin=.4)

def slab(m, o, rot, w, l, seed, pal):
    """Обломок полотна: плита треснула на куски, на ней штрих полосы, с бока уцелел бортик, снизу гранёные вставки."""
    n0 = len(m.t); r = np.random.default_rng(seed); R = ragged(w, l, 12, .16, seed, 7.0); S = [(-w * .22, l * .2), (w * .2, l * .26), (w * .02, -l * .24), (-w * .36, -l * .3)]
    for i, q in enumerate(cells(R, S, .5)): plate(m, q, -3.4, .5 - .25 * (i % 3), ('White', 'PinkL')[i % 2], ('RockL', 'Rock')[i % 2], 'White', .5, tuple(r.uniform(-.05, .05, 2)))
    plate(m, [(x * .95, y * .95) for x, y in R], -3.2, -.4, 'RockD', 'Rock', bevel=.1, bottom=False)      # держит куски вместе
    for y in (-l * .3, l * .22): m.box((-w * .06, y, .3), (1.0, l * .26, .9), 'RockL', bevel=0)
    m.beam((w * .46, -l * .42, 1.0), (w * .46, l * .16, 1.0), 2.4, 2.8, ('PinkM', 'TealM')[pal == 'teal'], bevel=.3); gem(m, (w * .47, -l * .12, 1.6), (.2, .2, 1), 6.4, 1.7, pal, cut=True, spin=seed); gem(m, (w * .44, l * .02, 1.6), (.4, -.1, 1), 4, 1.2, pal, sides=5, spin=seed); gem(m, (0, 0, -2.4), (.1, .1, -1), 6, 2.4, pal, sides=6); m.turn(n0, rot, o)

@K.prop
def hill_crystal_pit(m):
    # обломки прошлых секций среди друз, посередине провал со светящейся лужей
    n = 16; P = [((13 + 2.4 * math.sin(3 * TAU * i / n) + 1.5 * math.cos(5 * TAU * i / n)) * math.cos(TAU * i / n) * 1.15 + 2, (17 + 2 * math.cos(2 * TAU * i / n)) * math.sin(TAU * i / n)) for i in range(n)]; ring = lambda k, z: [A(2 + (x - 2) * k, y * k, z + (.5 if j % 2 and k > 1 else 0)) for j, (x, y) in enumerate(P)]
    G = [ring(1.34, -4), ring(1.2, -.4), ring(1.08, -.6), ring(.98, -2.2)]; m.net(G[::-1], ['RockD', 'Mint', 'Rock'], 'crag', loop=True); q = ring(.99, -2.1); u = ring(.62, -2.05); m.net([u, q], 'TealL', 'pool', loop=True); [W.tri(m, 'Glow', (A(2, 0, -2.0), u[j], u[(j + 1) % n]), (0, 0, 1), 'pool') for j in range(n)]
    slab(m, (-19, 25, 2.6), (16, -14, 24), 26, 19, 3, 'pink'); slab(m, (22, -20, 2.8), (-13, 20, -32), 24, 20, 6, 'teal'); slab(m, (17, 34, 1.6), (-20, -8, 60), 17, 14, 8, 'teal'); slab(m, (-24, -31, 1.8), (10, 18, 10), 18, 16, 11, 'pink')
    for i, (x, y, l, w, dx, dy, c) in enumerate(((-30, 4, 13, 2.6, -.2, .1, 'pink'), (-26, -1, 9, 2.0, .3, -.3, 'teal'), (-34, -2, 7, 1.8, -.6, 0, 'pink'), (31, 8, 13.5, 2.7, .15, .1, 'teal'), (27, 13, 8.5, 2.0, -.35, .3, 'pink'), (35, 3, 7, 1.7, .6, -.2, 'teal'), (-4, -30, 11, 2.2, .1, -.2, 'teal'), (2, -34, 8, 1.9, .4, -.4, 'pink'), (-1, 30, 9.5, 2.2, -.2, .25, 'pink'), (5, 41, 6.5, 1.7, .3, .4, 'teal'), (-9, 45, 9, 2, -.3, .3, 'teal'), (14, -45, 9, 2.1, .2, -.3, 'pink'), (5, 5, 10, 2.0, .3, .1, 'pink'), (1, 2, 13, 2.6, -.12, 0, 'teal'), (-2, 6, 7, 1.7, -.4, .2, 'pink'))): gem(m, (x, y, -3.6), (dx, dy, 1), l + 1, w, c, cut=i in (0, 3, 6), spin=i)
    for i, (x, y, H, r) in enumerate(((-33, 10, 4, 5), (33, -4, 5, 5.4), (-8, -37, 3, 5), (10, 48, 3.4, 5), (-36, -20, 3, 4.6), (35, 22, 3.4, 5), (-32, 42, 3, 5), (30, -42, 4, 5))): W.crag(m, (x, y, -5), H + 3, r, i + 2)
    for t in m.t:
        for q in t[1]: q[2] *= .92 if q[2] > 0 else 1      # не выше 12

@K.prop
def hill_crystal_land(m):
    # уцелевший устой: порода в уступах, спереди расколотая жеода с друзой, по углам короткие пилоны
    E = 32.6; r = np.random.default_rng(4); side = [(A(-E, -s, 0), A(-1, 0, 0), s, 0) for s in (42, 35, 28, 21, 14, 8, 3)] + [(A(-E + 1.4, -.4, 0), A(-.72, .7, 0), 0, .5)] + [(A(x, 0, 0), A(0, 1, 0), 0, 1) for x in (-28, -22, -16, -10.5, -5)]; B = side + [(A(0, 0, 0), A(0, 1, 0), 0, 1)] + [(p * A(-1, 1, 1), n * A(-1, 1, 1), s, t) for p, n, s, t in reversed(side)]; G = [[] for _ in range(8)]
    for j, (p, n, s, t) in enumerate(B):
        H = h.ramp(s); q = H / h.low; e = 5 + 14 * q; w = math.sin(j * 1.7); z = 1.0 if j % 2 else -1.0; cave = max(0, 1 - (abs(p[0]) / 12) ** 2) ** .5 if t == 1 else 0
        a = [(-3, H - 3), (.1, H - .5), (2.6, H + 1.4 + .8 * w), (4.8 + z * .5, H * .8 + .4), (e * .55 + z, H * .5), (e * .66 + z, H * .44), (e * .85 + z, H * .1), (e + z, -5)]; f = [(-3, H - 3.6), (0, H - 2.4), (3.0, H - 2.2), (3.8, H - 4.4 + cave), (3 + z * .4 - 7 * cave, H * .62 + 2 * cave), (3.4 + z * .4 - 8 * cave, H * .4), (5 + z * .5 - 6 * cave, H * .1), (6.6 - cave, -5)]
        for i in range(8): o, zz = [x * (1 - t) + y * t for x, y in zip(a[i], f[i])]; v = p + n * (o + r.uniform(-.3, .3) * (i > 1)); G[i].append(A(v[0], v[1], zz))
    m.net([g[::-1] for g in G], lambda i, j, c, n: ('PinkD', 'PinkM', 'Plum')[(i + j) % 3] if abs(c[0]) < 11 and i in (3, 4, 5, 6) and c[1] < 5 and c[1] > -8 else 'MintD' if i == 2 and j % 2 else 'Mint' if i < 3 or n[2] > .6 else W.rocky(c, n), 'crag')
    L = [[A(x, -s, h.ramp(s) - 3) for x in (31, 0, -31)] for s in np.linspace(0, 42, 9)]; m.net([g[::-1] for g in L], 'RockL', 'lid')
    for i, (x, z, l, w, dx, dz, c) in enumerate(((0, 6, 9.5, 2.4, .05, .2, 'pink'), (-4.5, 5, 7.5, 1.9, -.4, .15, 'teal'), (4.5, 4.6, 8, 2, .4, .1, 'teal'), (-2.4, 10, 6.5, 1.6, -.2, -.35, 'pink'), (3, 9.6, 6, 1.5, .25, -.3, 'pink'), (-7.6, 8, 5, 1.4, -.35, -.2, 'pink'), (7.8, 7.6, 5, 1.4, .4, -.2, 'pink'), (.4, 2.4, 6, 1.6, .1, -.1, 'glow'), (-6.4, 2.4, 5, 1.3, -.2, 0, 'glowp'), (6.6, 2.2, 5, 1.3, .2, 0, 'glowp'))): gem(m, (x, -3.6, z), (dx, 1, dz), l, w, c, sides=5, neck=.6, spin=i)
    for s in (1, -1):
        a, b = ('pink', 'teal') if s > 0 else ('teal', 'pink')
        for i, (x, y, l, w, dx, dy, c) in enumerate(((36.5, 3, 20, 2.9, .04, .05, a), (41, -1, 15, 2.5, .2, .05, b), (33, 8, 11.5, 2.2, .05, .3, b), (43, 5, 9, 2.0, .45, .3, a), (45, -11, 13, 2.4, .3, -.1, a), (48, -17, 8, 1.8, .5, 0, b), (40.5, -27, 8.5, 2, .3, -.1, b), (19, 7, 11, 2.3, -.1, .3, a), (24.5, 7, 14, 2.6, .12, .22, b), (28, 9, 7, 1.8, .4, .5, a), (15, 8, 6, 1.5, -.35, .5, b))): gem(m, (s * x, y, -3), (s * dx, dy, 1), l + 3, w * (1 if s > 0 else .92), c, cut=i in (0, 4), spin=i + s)
        for i, (x, y, H, r_) in enumerate(((36, 8, 4, 5), (49, -4, 5, 5.4), (44, -22, 4, 5), (17, 9.5, 2.4, 4.4), (38, -35, 1.6, 4))): W.crag(m, (s * x, y, -5), H + 4, r_, i + 3 + s)
K.done()
