"""Препятствия мира 4 «пустыня».
ob_pit песчаная воронка: вал радиусом 20 с костями и обломками, внутри закрученный песок (узел Spin крутится вокруг вертикали) и тёмное горло радиусом 9; ob_column резная колонна поперёк полосы, длина 13, радиус 3,5, узел Roll вокруг X;
ob_column_bits она же разбитая: узлы Bit1..Bit5; ob_desert_beam притолока ворот на двух пилонах-кошках, проём 7,5; ob_ammo_cactus плод кактуса."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('desert'); K = W.K; tone, tri, quad, sign, PAW = W.tone, W.tri, W.quad, W.sign, W.PAW
def polar(r, a, z=0.0): return A(r * math.cos(a), r * math.sin(a), z)

def bone(m, a, b, r, z=None):      # косточка с двумя парами головок
    a, b = A(*a), A(*b); d = unit(b - a); s = unit(np.cross(d, (0, 0, 1))); m.cyl(a, b, r, r, 'Cream', 6)
    for p, e in ((a, -1), (b, 1)): [m.ball(tuple(p + d * e * r * .5 + s * q * r * .85), (r * 1.15,) * 3, 'Cream' if q > 0 else 'CreamD') for q in (1, -1)]
@K.prop(nodes={'Spin': (0, 0, .2)})
def ob_pit(m):
    n = 40; r_ = np.random.default_rng(4); w = [1 + .035 * math.sin(3 * TAU * j / n + 1) + .03 * r_.uniform(-1, 1) for j in range(n)]
    # вал: снаружи полого, гребень рваный, внутрь круче; в палитре песка мира
    L = [(20.0, 0), (18.7, 1.1), (17.4, 2.35), (16.2, 2.9), (15.0, 2.0), (14.0, 1.3)]; G = [[polar(r * (w[j] if i < 5 else 1), TAU * (j + .5 * (i % 2)) / n, z * (1 + .22 * math.sin(5 * TAU * j / n + .8) * (0 < i < 5)) if i < 5 else z) for j in range(n)] for i, (r, z) in enumerate(L)]
    for i in range(5):
        for j in range(n):
            k = (j + 1) % n; c = [('SandM', 'SandM'), ('SandM', 'Sand'), ('Sand', 'Sand'), ('SandD', 'SandM'), ('SandD', 'SandD')][i]
            for q, P in enumerate(((G[i][j], G[i][k], G[i + 1][j]), (G[i][k], G[i + 1][k], G[i + 1][j])) if i % 2 == 0 else ((G[i][j], G[i][k], G[i + 1][k]), (G[i][j], G[i + 1][k], G[i + 1][j]))): tri(m, c[q], P, (0, 0, 1), 'dune')
    # закрученный песок: восемь рукавов, к горлу темнеют
    n0 = len(m.t); M = 32; RR = [(14.4, 1.3), (12.4, 1.0), (10.6, .76), (9.0, .55), (6.6, .36), (4.6, .26), (2.4, .2)]; col = [('Sand', 'SandD'), ('Sand', 'SandD'), ('SandM', 'TrunkD'), ('TrunkD', 'Ink'), ('TerraD', 'Ink'), ('Ink', 'Ink')]
    H = [[polar(r, TAU * j / M + .24 * i, z + (.16 if (j // 2) % 2 else 0) * (0 < i < 6)) for j in range(M)] for i, (r, z) in enumerate(RR)]
    for i in range(6):
        for j in range(M): k = (j + 1) % M; quad(m, col[i][(j // 2) % 2], H[i][j], H[i][k], H[i + 1][k], H[i + 1][j], (0, 0, 1), 'dune')
    for j in range(M): tri(m, 'Ink', ((0, 0, .18), H[6][j], H[6][(j + 1) % M]), (0, 0, 1), 'dune')
    bone(m, polar(11.4, 1.0, 1.0), polar(9.2, 1.45, .7), .42); bone(m, polar(8.0, 4.1, .8), polar(6.0, 4.6, .55), .36); m.box(polar(10.6, 2.9, .9), (2.2, 1.3, 1.0), 'Turq', (14, 20, 40), .15); m.box(polar(7.2, .1, .7), (1.5, 1.2, .8), 'TerraL', (-14, 10, 70), 0); m.box(polar(12.0, 5.3, 1.0), (1.9, 1.5, 1.0), 'Lapis', (10, -16, 20), .12); m.box(polar(4.6, 2.1, .5), (1.1, .8, .6), 'Cream', (24, 8, 10), 0)
    m.on(n0, 'Spin')
    # рёбра древнего зверя торчат из вала, рядом череп
    for i, a in enumerate((2.0, 2.24, 2.48, 2.72, 2.96)):
        h = (6.4, 8.2, 9.0, 7.6, 5.6)[i]; m.lock([polar(17.6, a, -.2), polar(18.2, a, h * .55), polar(15.8, a + .03, h * .95), polar(13.0, a + .06, h * .9)], .85, .85, (0, 0, 1), ['Cream', 'CreamD'], 'Body', 'bone', n=5, sides=6, w0=1, peak=.05, mirror=False)
    n1 = len(m.t); m.stone((0, 0, 1.5), (2.3, 1.9, 1.6), 'Cream', 7, 18, flat=-.6); m.lock([(1.2, 0, 1.4), (2.8, 0, 1.2), (4.0, 0, .7)], 1.25, .95, (0, 0, 1), ['Cream'], 'Body', 'bone', n=2, sides=6, w0=1, peak=.1, mirror=False)
    for s in (1, -1): W.sign(m, [[(.62 * math.cos(TAU * i / 7), .62 * math.sin(TAU * i / 7)) for i in range(7)]], (1.0, s * 1.55, 1.95), (.5, s, .3), 1, 'Ink', .16); m.lock([(-.4, s * 1.2, 2.5), (-1.4, s * 3.0, 3.6), (-.2, s * 4.0, 5.0)], .6, .55, (0, 0, 1), ['CreamD', 'Cream'], 'Body', 'bone', n=4, sides=5, w0=1, mirror=False)
    m.turn(n1, (0, 8, -150), tuple(polar(16.6, .55, 1.6)), 1.35)
    # разбитый кувшин, капитель, доска с лапой
    n1 = len(m.t); m.lathe([(0, -1.6), (1.1, -1.5), (1.9, -.4), (1.9, .5), (1.1, 1.5), (.8, 1.9), (1.2, 2.4), (.9, 2.45), (.5, 1.6)], ['TerraM', 'Terra', 'Turq', 'Terra', 'TerraL', 'Terra', 'TerraL', 'TerraD'], sides=10, group='round'); m.turn(n1, (0, 74, 20), tuple(polar(16.6, 5.2, 3.0)))
    m.cyl(polar(16.8, 3.9, .2), polar(16.4, 3.95, 3.6), 1.7, 1.5, 'CreamD', 10); m.cyl(polar(16.4, 3.95, 3.5), polar(16.3, 3.95, 4.3), 2.1, 2.2, 'Gold', 10); m.cyl(polar(16.3, 3.95, 4.3), polar(16.25, 3.95, 4.5), 1.8, 1.6, 'Lapis', 10)
    for a, r, s, c in ((.1, 18.0, 1.3, 'terra'), (1.4, 18.2, 1.1, 'sand'), (3.4, 18.2, 1.2, 'terra'), (4.6, 17.6, 1.3, 'sand'), (5.8, 18.2, 1.0, 'terra')): m.stone(polar(r, a, .5), (s * 1.2, s, s), W.shade(c), int(10 * a) + 2, 11, flat=-.4)
    bone(m, polar(17.6, 1.55, 2.6), polar(15.6, 1.75, 2.5), .4); bone(m, polar(17.4, 4.95, 2.8), polar(18.8, 4.75, .9), .36); floor(m)

def drum(m, x0, x1, seed, n=16, caps=True, broken=(False, False)):
    """Барабан колонны вдоль X, радиус не больше 3,5: пояса, каннелюры, знаки лап."""
    R = lambda x, r, a: A(x, r * math.cos(a), r * math.sin(a)); rnd = np.random.default_rng(seed); L = x1 - x0; bands = [(x0, 3.2, None), (x0 + .35, 3.5, 'GoldL'), (x0 + 1.25, 3.5, 'Gold'), (x0 + 1.3, 3.2, 'GoldD'), (x0 + 2.0, 3.2, 'Lapis')]; B = bands + [(x1 - (b[0] - x0), b[1], None) for b in bands[::-1]]; cols = ['GoldL', 'Gold', 'GoldD', 'Lapis', 'FLUTE', 'Lapis', 'GoldD', 'Gold', 'GoldL']
    jag = [[rnd.uniform(0, .7) for _ in range(n)], [rnd.uniform(0, .7) for _ in range(n)]]
    def pt(i, j):
        x, r, _ = B[i]; a = TAU * (j % n + .5) / n
        if broken[0] and i < 5: x, r = x0 + jag[0][j % n] + .02 * i, 3.1
        if broken[1] and i > 4: x, r = x1 - jag[1][j % n] - .02 * (9 - i), 3.1
        return R(x, r, a)
    for i in range(9):
        if (broken[0] and i < 4) or (broken[1] and i > 4): continue
        for j in range(n):
            a = TAU * (j + 1) / n; o = R(0, 1, a); c = cols[i]
            if c == 'FLUTE':      # каннелюры: желобок в каждой второй грани
                p, q, r, s = pt(i, j), pt(i, j + 1), pt(i + 1, j + 1), pt(i + 1, j)
                if j % 2: k = .82; mi, mo = [A(v[0], v[1] * k, v[2] * k) for v in ((p + q) / 2, (s + r) / 2)]; quad(m, 'CreamD', p, mi, mo, s, o); quad(m, 'Terra', mi, q, r, mo, o); broken[0] or tri(m, 'LapisD', (p, q, mi), (1, 0, 0)); broken[1] or tri(m, 'LapisD', (s, r, mo), (-1, 0, 0))
                else: quad(m, 'Cream', p, q, r, s, o)
            else: quad(m, c, pt(i, j), pt(i, j + 1), pt(i + 1, j + 1), pt(i + 1, j), o + A((-1 if i in (0, 6) else 1 if i in (2, 8) else 0) * .8, 0, 0))
    for e, xx, i in ((-1, x0, 0), (1, x1, 9)):
        br = broken[0 if e < 0 else 1]; ring = [pt(4 if br and e < 0 else 5 if br else i, j) for j in range(n)]
        if br: ring = [v for j in range(n) for v in ([ring[j]] + ([(ring[j] + ring[(j + 1) % n]) / 2 * A(1, .82, .82)] if j % 2 else []))]; nn = len(ring); c = A(xx - e * .5, 0, 0); [tri(m, ('TerraL', 'Terra', 'SandM')[j % 3], (c, ring[j], ring[(j + 1) % nn]), (e, 0, 0)) for j in range(nn)]; continue
        for r0, r1, c, d0, d1 in ((3.2, 2.5, 'Cream', 0, 0), (2.5, 2.3, 'CreamD', 0, -.3), (2.3, 1.4, 'Turq', -.3, -.3), (1.4, 1.2, 'Gold', -.3, 0), (1.2, 0, 'Gold', 0, .1)):
            for j in range(n): a, b = TAU * (j + .5) / n, TAU * (j + 1.5) / n; quad(m, c, R(xx + e * d0, r0, a), R(xx + e * d0, r0, b), R(xx + e * d1, r1, b), R(xx + e * d1, r1, a), (e, 0, 0)) if r1 else tri(m, c, (R(xx + e * d0, r0, a), R(xx + e * d0, r0, b), A(xx + e * d1, 0, 0)), (e, 0, 0))
@K.prop(nodes={'Roll': (0, 0, 3.5)})
def ob_column(m):
    drum(m, -6.5, 6.5, 1)
    for i in range(4):      # светящиеся лапы по кругу: катится, видно вращение
        a = TAU * (i + .5) / 4; d = A(0, math.cos(a), math.sin(a)); m.box((0, 3.05 * d[1], 3.05 * d[2]), (3.6, .72, 3.4), 'Lapis', (math.degrees(a) - 0, 0, 0), .2); sign(m, PAW, d * 3.42, d, 1.02, 'GlowGold', .04)
    m.turn(0, at=(0, 0, 3.5)); m.on(0, 'Roll')

@K.prop(nodes={'Bit1': (-4, 0, 3.2), 'Bit2': (4.4, 1.4, 3.1), 'Bit3': (.6, 4.4, 1.2), 'Bit4': (-1.2, -4.2, 1.2), 'Bit5': (8.6, -2.6, 1.0)})
def ob_column_bits(m):
    drum(m, -3.2, 3.2, 3, broken=(False, True)); m.turn(0, (24, 0, 14), (-4, 0, 3.2)); m.on(0, 'Bit1'); n0 = len(m.t)
    drum(m, -2.6, 2.6, 5, broken=(True, False)); m.turn(n0, (70, 0, -26), (4.4, 1.4, 3.1)); m.on(n0, 'Bit2')
    for i, (at, r, c, s) in enumerate((((.6, 4.4, 1.0), 1.7, 'cream', 3), ((-1.2, -4.2, .9), 1.5, 'terra', 6), ((8.6, -2.6, .8), 1.3, 'gold', 9))): n0 = len(m.t); m.stone(at, (r * 1.2, r, r * .9), W.shade(c), s, 12, flat=-.75); m.on(n0, f'Bit{i + 3}')
    for b in ('Bit1', 'Bit2', 'Bit3', 'Bit4', 'Bit5'):
        T = [t for t in m.t if b in t[2][0]]; lo = min(t[1][:, 2].min() for t in T)
        for t in T: t[1] = t[1] - A(0, 0, lo)

@K.prop
def ob_desert_beam(m):
    for s in (1, -1):      # пилоны с кошачьими ушами
        x = s * 34; m.box((x, 0, .9), (9.0, 9.0, 1.8), 'CreamD', bevel=.4); n0 = len(m.t); m.box((x, 0, 6.6), (6.6, 6.4, 10.4), 'Cream', bevel=.5, taper=(.86, .86)); W.recol(m, n0, lambda c, n, o: tone('cream', n, 1))
        for z, h, c, w in ((2.6, .9, 'Lapis', 7.0), (3.5, .5, 'Gold', 7.05), (11.0, .6, 'Gold', 6.4), (11.7, .9, 'Lapis', 6.5)): m.box((x, 0, z), (w, w, h), c, bevel=.12)
        n0 = len(m.t); m.box((x, 0, 14.2), (5.9, 5.4, 4.2), 'Cream', bevel=.8, taper=(1.05, .9)); W.recol(m, n0, lambda c, n, o: tone('cream', n, 1)); m.box((x, 0, 16.3), (5.4, 5.0, .7), 'Gold', bevel=.1)
        for e in (1, -1): m.lock([(x + e * 1.9, 0, 15.8), (x + e * 2.7, 0, 18.0), (x + e * 3.1, 0, 20.0)], 1.7, .9, (0, 1, 0), ['Cream'], 'Body', 'ear', n=2, w0=.95, peak=.2, mirror=False); [m.lock([(x + e * 2.05, q * .55, 16.6), (x + e * 2.65, q * .62, 17.9), (x + e * 2.95, q * .5, 19.0)], .95, .4, (0, 1, 0), ['Turq'], 'Body', 'ear', n=2, w0=.9, peak=.3, mirror=False) for q in (1, -1)]
        for q in (1, -1):
            for e in (1, -1): sign(m, [[(-1.0 * e, -.15), (0, -.6), (.95 * e, .1), (.6 * e, .62), (-.5 * e, .5)][::e]], (x + e * 1.35, q * 2.62, 14.5), (0, q, 0), 1.0, 'Ink', .14); sign(m, [[(-.5, 0), (0, -.36), (.5, 0), (0, .36)]], (x + e * 1.35, q * 2.62, 14.5), (0, q, 0), 1.0, 'Glow', .24)
            m.stone((x, q * 2.75, 13.2), (.7, .45, .45), 'Flower', 3, 7, flat=-9); sign(m, PAW, (x, q * 3.0, 7.2), (0, q, .02), 1.35, 'Lapis', .16)
        W.heap(m, (x + s * 2.0, 3.6, 0), (5.2, 3.4, 1.9), 4 if s > 0 else 7, 14); W.heap(m, (x + s * 1.4, -3.8, 0), (4.6, 3.0, 1.6), 9, 12)
    # притолока из трёх плит на полосу, сверху карниз раструбом, снизу золотая кромка на 7,5
    n0 = len(m.t); prof = [(-1.5, 7.5), (-1.75, 7.5), (-1.75, 8.15), (-1.45, 8.2), (-1.45, 9.9), (-1.75, 10.0), (-2.3, 10.9), (-2.1, 11.2), (2.1, 11.2), (2.3, 10.9), (1.75, 10.0), (1.45, 9.9), (1.45, 8.2), (1.75, 8.15), (1.75, 7.5), (1.5, 7.5)]; col = ['GoldD', 'Gold', 'GoldL', 'Terra', 'GoldL', 'STR', 'Cream', 'TOP', 'Cream', 'STR', 'GoldL', 'Terra', 'GoldL', 'Gold', 'GoldD', 'GoldD']
    X = np.linspace(-31, 31, 32)
    for i in range(16):
        a, b = prof[i], prof[(i + 1) % 16]; o = A(0, a[1] - b[1], b[0] - a[0])
        if col[i] == 'STR': [quad(m, ('Lapis', 'Cream', 'Turq', 'Cream')[j % 4], A(X[j], *a), A(X[j + 1], *a), A(X[j + 1], *b), A(X[j], *b), o) for j in range(31)]
        elif col[i] == 'TOP': [quad(m, ('Terra', 'Sand', 'TerraL', 'Sand')[j % 4], A(X[j], *a), A(X[j + 1], *a), A(X[j + 1], *b), A(X[j], *b), o) for j in range(31)]
        else: XX = (-31, -27, -9, 9, 27, 31); [quad(m, col[i], A(XX[j], *a), A(XX[j + 1], *a), A(XX[j + 1], *b), A(XX[j], *b), o) for j in range(5)]
    for q in (1, -1):
        for x in (-27, -9, 9, 27): m.box((x, q * 1.6, 9.05), (1.5, .5, 1.75), 'TerraD', bevel=0); m.box((x, q * 1.7, 9.05), (.9, .6, 1.2), 'Turq', bevel=.1)
        for x in (-18, 18): sign(m, [[(-2.4, .5), (-1.4, .5), (0, -.35), (1.4, .5), (2.4, .5), (0, -.95)]], (x, q * 1.45, 9.25), (0, q, 0), 1, 'Glow', .12); [sign(m, [[(-.45, 0), (0, -.45), (.45, 0), (0, .45)]], (x + e, q * 1.45, 9.05), (0, q, 0), 1.2, 'GoldL', .1) for e in (-4.4, 4.4)]
        # крылатый диск посередине: стрелка «вниз»
        sign(m, [[(1.15 * math.cos(TAU * i / 10), 1.15 * math.sin(TAU * i / 10)) for i in range(10)]], (0, q * 1.45, 9.15), (0, q, 0), 1, 'GlowGold', .4); m.cyl((0, q * 1.4, 9.15), (0, q * 1.8, 9.15), 1.45, 1.35, 'GoldD', 10)
        for e in (1, -1):
            for i in range(3): W.tri(m, ('Turq', 'Lapis', 'TurqL')[i], ((e * 1.3, q * (1.62 + .06 * i), 9.7 - .4 * i), (e * (6.4 - 1.1 * i), q * (1.62 + .06 * i), 9.75 - .55 * i), (e * 1.3, q * (1.62 + .06 * i), 9.2 - .4 * i)), (0, q, 0))
    for x, d in ((-22, 1), (6, -1), (24, 1)): m.stone((x, d * .4, 11.15), (2.6, 1.4, .32), 'Sand', 5, 10, flat=-.05)
    floor(m)

@K.prop
def ob_ammo_cactus(m):
    n0 = len(m.t); m.turned([(0, .02), (.34, 0), (.6, .16), (.76, .5), (.8, .84), (.66, 1.16), (.42, 1.34), (0, 1.3)], lambda i, j, c, n: ('FlowerD', 'FlowerD', 'FlowerD', 'Flower', 'Flower', 'FlowerL', 'Gold')[i], 10, 'round')
    for i in range(5): a = TAU * i / 5; m.lock([(.34 * math.cos(a), .34 * math.sin(a), 1.24), (.52 * math.cos(a), .52 * math.sin(a), 1.5), (.62 * math.cos(a), .62 * math.sin(a), 1.62)], .22, .07, (-math.cos(a), -math.sin(a), .6), ['GreenL', 'Green'], 'Body', 'leaf', n=2, w0=.8, mirror=False)
    m.stone((0, 0, 1.32), (.26, .26, .22), 'GlowGold', 3, 8, flat=-9)
    for z, r, k, ph in ((.36, .69, 5, 0), (.72, .79, 6, .5), (1.06, .7, 5, .2)):      # подушечки с пушком: мягко, не колет
        for i in range(k):
            a = TAU * (i + ph) / k; d = A(math.cos(a), math.sin(a), (.9 - 1.2 * (z < .5)) * (z != .72)); o = A(math.cos(a) * r, math.sin(a) * r, z); m.stone(tuple(o), (.11, .11, .11), 'Cream', i + 1, 6, flat=-9)
    m.leaf((.1, 0, .06), 25, .8, .26, .34, ('GreenL', 'Green', 'GreenD'), .4, 0); m.leaf((-.1, 0, .06), 200, .7, .24, .34, ('GreenL', 'Green', 'GreenD'), .4, 0); m.turn(n0, (12, 0, 0)); lo = min(t[1][:, 2].min() for t in m.t); m.turn(0, at=(0, 0, -lo))
K.done()
