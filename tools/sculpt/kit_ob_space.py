"""Препятствия мира 8 «космос».
ob_portal_good (мятный, белая обшивка, звезда) и ob_portal_bad (красный, рваная скала, кристаллы): проём 14 x 11, узел Swirl вихрь вокруг оси дороги; ob_cliff обрыв дороги шириной 54, край дороги y = 0, рваные плиты
уходят к -Y, верх 0, для дальнего края повернуть на PI; ob_float1..3 парящие камни, начало координат в середине; ob_space_beam станция между двумя астероидами, проём 7,5; ob_ammo_star мягкая звезда."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('space'); K = W.K; K.colors.update({'GlowMint': '#4DFFB4', 'GlowRed': '#FF3D55'})      # в конце, номера красок мира не сдвигаются; оба только светятся
shape, gem, bead, star, boulder, crater, ball, island, hoop, tone, rocky = W.shape, W.gem, W.bead, W.star, W.boulder, W.crater, W.ball, W.island, W.hoop, W.tone, W.rocky
RED = ('Coral', 'PinkL', 'FireD', 'GlowRed')

# ---------- порталы ----------
def arc(t, a):
    """Точка арки: t наружу от кромки проёма, a угол. Проём 14 в ширину, 11 в высоту, ноги почти отвесные."""
    c, s = math.cos(a), math.sin(a); e = 2 / 2.5; x, z = 7 * math.copysign(abs(c) ** e, c), 8 * math.copysign(abs(s) ** e, s); n = unit(A(x / 49, 0, z / 64)); return A(x, 0, 3 + z) + n * t
def vortex(m, glow, skin, turn, stars):
    n0 = len(m.t); C, R, n = A(0, 0, 5.3), 7.6, 30; P = lambda r, a, y: C + A(r * math.cos(a), y, r * math.sin(a))
    shape(m, [[P(0, 0, .07)], [P(R, TAU * j / n, 0) for j in range(n)], [P(0, 0, -.07)]], lambda i, j, c, q: skin[int((math.atan2(c[2] - C[2], c[0]) * 5 / TAU + 5) * 2) % 2], 'disc')
    for k in range(5):      # рукава: к середине тоньше, видны с обеих сторон
        b = [(.7 + (R - .8) * i / 7, TAU * k / 5 + turn * 2.5 * (1 - (i / 7) ** .8), .10 + .20 * (i / 7) ** .6) for i in range(8)]
        for f in (1, -1): shape(m, [[P(r, a - w, .16 * f), P(r, a, .42 * f), P(r, a + w, .16 * f)] for r, a, w in b], glow, f'arm{k}', ends=(False, False), face=(0, f, 0))
        for f in (1, -1) if stars else (): a = b[4][1] + .62; W.star(m, P(4.6, a, .3 * f), .55, .22, 'GlowWarm', (0, 40 * k, 0))
    bead(m, C, .95, glow, 1.0); m.on(n0, 'Swirl')

SWIRL = {'Swirl': (0, 0, 5.3)}
@K.prop(nodes=SWIRL)
def ob_portal_good(m):
    m.lit = lambda v: .62 if v[2] > 13.4 else .5 if v[2] > 2 else 0
    N = 26; SEC = ((0, -.8), (0, .8), (.55, 1.35), (1.55, 1.35), (2.05, .7), (2.05, -.7), (1.55, -1.35), (.55, -1.35)); a0 = -math.asin((3 / 8) ** 1.25) - .02
    G = [[arc(t * (1 if i % 2 else 1.0), a) + A(0, y, 0) for t, y in SEC] for i in range(N + 1) for a in [a0 + (math.pi - 2 * a0) * i / N]]
    shape(m, G, lambda i, j, c, q: 'GlowMint' if j == 0 else 'Hull' if j in (1, 7) else ('Steel' if i % 4 == 3 else 'Hull') if j in (2, 6) else 'Hull2' if j in (3, 5) else ('Cry' if i % 4 == 3 else 'Hull2'), 'frame')
    for k in range(5):      # сигнальные огни и накладки на обшивке
        a = a0 + (math.pi - 2 * a0) * (3.5 + 4 * k) / N
        for f in (1, -1): p = arc(1.05, a) + A(0, 1.35 * f, 0); shape(m, [[p + A(.5 * math.cos(TAU * j / 8), -.1 * f, .5 * math.sin(TAU * j / 8)) for j in range(8)], [p + A(.36 * math.cos(TAU * j / 8), .28 * f, .36 * math.sin(TAU * j / 8)) for j in range(8)]], 'GlowMint', 'lamp', ends=(False, True))
    for s in (1, -1):      # ступени-опоры и крылья
        m.box((s * 8.3, 0, .55), (3.3, 4.2, 1.3), 'Steel', bevel=.3, taper=(.88, .84)); m.box((s * 8.2, 0, 1.5), (2.8, 3.3, .9), 'Hull', bevel=.25, taper=(.9, .9))
        for f in (1, -1): m.box((s * 8.3, 2.0 * f, .72), (2.0, .3, .35), 'GlowMint')
        for z, l in ((9.4, 2.6), (7.2, 1.9)):      # усики с огоньками
            p = arc(1.7, math.asin(min(.99, ((z - 3) / 8) ** 1.25))); p = A(p[0] * s, 0, p[2]); d = A(s * .8, 0, .75); W.rope(m, [p, p + d * l * .55, p + d * l * .9 + A(0, 0, l * .35)], [.34, .22, .18], 'Hull2', 3, 5); orb(m, p + d * l * .9 + A(0, 0, l * .35 + .3), .62, 'GlowMint', 1)
    m.box((0, 0, 13.0), (4.2, 2.9, 1.1), 'Hull', bevel=.3, taper=(.7, .8)); star(m, (0, 0, 14.6), 2.1, .85, 'Gold'); star(m, (0, 0, 14.6), 1.15, 1.0, 'GlowWarm')
    vortex(m, 'GlowMint', ('CryL', 'Hull'), 1, True)
    for t in m.t:
        if next(iter(t[2][0])) == 'Body': t[1][:, 2] = np.maximum(t[1][:, 2], 0)

@K.prop(nodes=SWIRL)
def ob_portal_bad(m):
    r = np.random.default_rng(5); N = 17; a0 = -math.asin((3 / 8) ** 1.25) - .02; G = []
    for i in range(N + 1):      # скала с проёмом той же формы, снаружи рваная
        a = a0 + (math.pi - 2 * a0) * i / N; k = r.uniform(.75, 1.15) if 0 < i < N else 1; w = r.uniform(.8, 1.2)
        G.append([arc(t, a) + A(0, y, 0) for t, y in ((0, -.7), (0, .7), (.6 * k, 1.5 * w), (1.7 * k, 1.2 * w), (2.5 * k, .2), (1.9 * k, -1.2 * w), (.6 * k, -1.5 * w))])
    shape(m, G, lambda i, j, c, q: 'GlowRed' if j == 0 else 'Navy' if j in (1, 6) else 'RockD' if q[2] < .1 or (i + j) % 3 == 0 else 'Plum' if q[2] < .6 else 'Rock', 'frame')
    for s in (1, -1):
        boulder(m, (s * 8.5, .2, .4), (1.9, 2.6, 1.8), 3 + s, 12, ('RockD', 'Plum', 'Navy')); boulder(m, (s * 8.9, -2.2, .1), (1.2, 1.2, 1.0), 8 + s, 9, ('Rock', 'RockL', 'RockD'))
        for x, y, d, l, w in ((8.9, 1.5, (.12, .4, 1), 3.4, .75), (9.1, -1.3, (.22, -.45, 1), 2.8, .62)): gem(m, (s * x, y, 1.0), (d[0] * s, d[1], d[2]), l, w, RED)
    for a, l, w in ((.55, 2.9, .75), (.95, 3.8, .95), (1.3, 2.6, .7), (1.9, 3.4, .85), (2.25, 2.7, .7), (2.65, 3.2, .8)): p = arc(1.3, a); q = arc(2.3, a) - p; gem(m, p, unit(q) + A(.25 * math.sin(9 * a), .25 * math.cos(7 * a), .15), l, w, RED)
    for k in range(6):      # трещины светятся красным
        a = .1 + .55 * k; p, q = arc(.7, a), arc(1.75, a + .07)
        for f in (1, -1): shape(m, [[p + A(0, 1.62 * f, .0), p + A(.32, 1.45 * f, .25), p + A(-.32, 1.45 * f, -.25)], [(p + q) / 2 + A(.22, 1.75 * f, 0), (p + q) / 2 + A(.4, 1.4 * f, .2), (p + q) / 2 + A(-.2, 1.4 * f, -.2)], [q + A(0, 1.35 * f, 0)]], 'GlowRed', 'crack')
    vortex(m, 'GlowRed', ('FireD', 'Plum'), -1, False)
    for t in m.t:
        if next(iter(t[2][0])) == 'Body': t[1][:, 2] = np.maximum(t[1][:, 2], 0)
K.clear = {'ob_portal_good': {'Swirl': .45}, 'ob_portal_bad': {'Swirl': .4}}

# ---------- обрыв ----------
def slab(m, q, top, t, seed, main='Steel', tilt=(0, 0, 0), group='slab'):
    n0 = len(m.t); plate(m, q, -t, 0, main, 'RockD', 'Dust', .28, group=group); c = np.mean(np.array(q), 0); P = A(c[0], c[1], 0)
    for x in m.t[n0:]: x[1] = (rotm(*tilt) @ (x[1] - P).T).T + P + A(0, 0, top)

@K.prop
def ob_cliff(m):
    m.lit = lambda v: .55 if v[2] > -.6 else 0; r = np.random.default_rng(11); X = [-27, -22.4, -17.5, -11.6, -6.6, -.8, 5.2, 10.4, 16.3, 21.6, 27]; L = [3.4, 5.8, 3.6, 6.6, 4.4, 3.6, 6.2, 3.8, 7.0, 4.2, 5.2]
    for i in range(10):      # рваные плиты: первый ряд вровень с дорогой, второй просел и накренился
        a, b = X[i], X[i + 1]; la, lb = L[i], L[i + 1]; mid = (a + b) / 2 + r.uniform(-.8, .8); lm = min(la, lb) - r.uniform(.2, 1.0) if i % 2 else max(la, lb) + r.uniform(.3, 1.2)
        slab(m, [(a + .1, 0), (a + .1, -la), (mid, -lm), (b - .1, -lb), (b - .1, 0)], 0, 1.5, i, ('Rock', 'RockL')[i % 2])
        o = A((a + b) / 2, -min(la, lb) * .45, 0); d = (5.5, 8.6, 6.4, 10.4, 7.2, 5.6, 9.6, 6.6, 11.0, 7.4)[i]      # под плитой висит скала
        ring = lambda k, z, s: [o + A((b - a) * .52 * k * math.cos(TAU * (j + s) / 7) * r.uniform(.88, 1.1), min(la, lb) * .62 * k * math.sin(TAU * (j + s) / 7) * r.uniform(.9, 1.1), z) for j in range(7)]
        shape(m, [ring(.98, -1.2, 0), ring(1.0, -2.4, .5), ring(.66, -d * .62, 0), [o + A(r.uniform(-1, 1), r.uniform(-.6, .6), -d)]], lambda ii, j, c, q: 'RockD' if q[2] < -.35 else 'Rock' if (ii + j) % 3 else 'RockL', f'root{i}', ends=(True, False))
        if i in (1, 3, 6, 8): gem(m, o + A(1.2, -min(la, lb) * .35, -2.6), (.25, -.8, -.75), 3.2, .7, W.CY if i % 2 else W.PK); gem(m, o + A(-.6, -min(la, lb) * .35, -3.2), (-.3, -.7, -.9), 2.3, .55, W.CY if i % 2 else W.PK)
        P, Q, Z = A(a + .3, -la + .12, 0), A(mid, -lm + .12, 0), A(b - .3, -lb + .12, 0)      # светящаяся кромка излома: видно издалека и с обеих сторон
        for u, v in ((P, Q), (Q, Z)):
            n = unit(A(v[1] - u[1], -(v[0] - u[0]), 0)); n = n if n[1] < 0 else -n
            shape(m, [[e - n * .5 + A(0, 0, .05), e + n * .06 + A(0, 0, .05), e + n * .14 + A(0, 0, -.5), e - n * .3 + A(0, 0, -.5)] for e in (u, v)], 'GlowPink', 'lip')
    for x, y, z, k, t in ((-20, -8.4, -.9, 1.25, (14, -12, 20)), (-9.0, -9.6, -1.6, 1.0, (-10, 16, 50)), (2.4, -7.6, -.7, 1.1, (12, 9, 10)), (13.6, -10.2, -1.4, 1.35, (-14, -9, 70)), (24.4, -8.2, -.8, 1.0, (10, 14, 33))):      # осколки, что ещё не упали: парят у самого края
        slab(m, [(x + k * p * 1.35, y + k * q * 1.35) for p, q in ((-1, -.5), (-.2, -1), (.9, -.6), (1, .5), (.1, .95), (-.8, .7))], z, .9, 1, 'Steel', t); gem(m, (x, y, z - .8), (.1, .1, -1), 1.5, .5, W.PK)
    for x in (-18, 0, 18):      # стрелки «прыгай» на трёх полосах
        for y in (-.2, -1.35):
            q = [A(x - 3, y, .1), A(x, y - 1.1, .1), A(x + 3, y, .1), A(x + 3, y - .62, .1), A(x, y - 1.72, .1), A(x - 3, y - .62, .1)]
            for t in ((0, 1, 4), (0, 4, 5), (1, 2, 3), (1, 3, 4)): t = np.array([q[k] for k in t]); m.t.append(['GlowWarm', t if np.cross(t[1] - t[0], t[2] - t[0])[2] > 0 else t[[0, 2, 1]], [{'Body': 1.0}] * 3, 'arrow'])
    for s in (1, -1):      # маяки по краям
        m.box((s * 28.2, -1.4, .3), (2.6, 2.8, 2.4), 'Hull2', bevel=.35, taper=(.8, .8)); m.box((s * 28.2, -1.4, 3.0), (1.1, 1.1, 3.4), 'Hull', bevel=.2, taper=(.75, .75)); m.box((s * 28.2, -1.4, 3.1), (1.35, 1.35, .6), 'Fire'); bead(m, (s * 28.2, -1.4, 5.6), 1.1, 'GlowWarm', 1.0); m.box((s * 28.2, -1.4, 4.6), (1.7, 1.7, .4), 'Steel', bevel=.12); boulder(m, (s * 28.2, -1.6, -2.0), (2.3, 2.5, 2.2), 4 + s, 12)

# ---------- парящие камни ----------
@K.prop
def ob_float1(m):
    island(m, (0, 0, .9), 4.6, 1.3, 5.6, 4, 9, .86, (.5, -.3))
    for x, y, d, l, w, c in ((.6, .4, (.1, .1, 1), 4.0, .95, W.CY), (-1.0, -.4, (-.45, -.1, 1), 2.7, .7, W.CY), (1.7, -.9, (.6, -.3, 1), 2.2, .6, W.PK), (.1, 1.7, (.1, .6, 1), 1.9, .5, W.PK)): gem(m, (x, y, 1.8), d, l, w, c)
    for x, y, z, k in ((3.6, 1.6, -2.6, .7), (-3.4, -1.8, -2.4, .85), (1.2, -3.2, -3.6, .55)): boulder(m, (x, y, z), (k, k * .8, k * .9), int(k * 20), 9)
@K.prop
def ob_float2(m):      # кусок дороги с разметкой и бортом
    q = [(-4.6, -2.4), (-2.2, -3.6), (1.6, -3.0), (4.4, -3.3), (4.7, .8), (3.4, 3.4), (.4, 2.7), (-2.4, 3.5), (-4.4, 1.6)]; slab(m, q, 1.2, 1.4, 1); o = A(0, 0, 0); r = np.random.default_rng(2)
    ring = lambda k, z, s: [A(4.4 * k * math.cos(TAU * (j + s) / 8) * r.uniform(.9, 1.1), 3.1 * k * math.sin(TAU * (j + s) / 8) * r.uniform(.9, 1.1), z) for j in range(8)]; shape(m, [ring(.98, 0, 0), ring(.95, -1.1, .5), ring(.55, -2.9, 0), [A(.6, -.2, -4.6)]], lambda i, j, c, q: 'RockD' if q[2] < -.35 else 'Rock' if (i + j) % 3 else 'RockL', 'root', ends=(False, False))
    m.box((-.4, .2, 1.26), (.8, 3.2, .16), 'GlowPink'); m.box((3.7, -1.1, 1.75), (1.1, 3.6, 1.3), 'Hull', bevel=.22); m.box((3.7, -1.1, 2.0), (1.2, 1.1, 1.0), 'Pink', bevel=.12); gem(m, (-3.0, -1.2, 1.0), (-.4, -.1, 1), 2.4, .62, W.PK); gem(m, (-3.4, .3, 1.0), (-.5, .4, 1), 1.6, .5, W.CY); gem(m, (-1.0, 1.0, -2.6), (-.4, .4, -1), 2.0, .55, W.CY)
@K.prop
def ob_float3(m):      # лунка с кратерами и спутниковым колечком
    from mathutils.bvhtree import BVHTree
    orb(m, (0, 0, 0), 3.0, lambda d, n: 'MoonL' if n[2] > .45 else 'MoonD' if n[2] < -.45 else 'Moon', 3, lambda v: 1 + .05 * math.sin(5 * v[0] + 3 * v[2]) + .04 * math.cos(6 * v[1])); V = [p.tolist() for t in m.t for p in t[1]]; H = BVHTree.FromPolygons(V, [(i, i + 1, i + 2) for i in range(0, len(V), 3)])
    for d, k in (((.25, .85, .45), 1.05), ((-.75, .45, .3), .7), ((.6, -.7, .35), .95), ((-.4, -.85, -.1), .75), ((.1, .1, 1), .8), ((.9, .2, -.3), .7), ((-.2, .6, -.75), .7)): d = unit(A(*d)); crater(m, d * 3.0, d, k, hill=H, seed=int(9 * k), wob=.08)
    W.belt(m, (0, 0, 0), (4.0, 4.5, 5.1), .22, (16, -10, 0), ('Pink', 'PinkL'), 26, rim='GlowPink'); boulder(m, (4.6, -1.0, .2), (.8, .7, .7), 3, 10, ('Cry', 'CryL', 'CryD'))

# ---------- балка: станция ----------
def tube(m, R, cols, z=9.3, y=0, n=8, group='tube', flat_=1.0):
    """Труба вдоль X. R: (x, радиус). cols(отрезок, грань) или имя."""
    shape(m, [[A(x, y + r * math.cos(TAU * (j + .5) / n), z + r * flat_ * math.sin(TAU * (j + .5) / n)) for j in range(n)] for x, r in R], (lambda i, j, c, q: cols(i, j, q)) if callable(cols) else cols, group)
@K.prop
def ob_space_beam(m):
    M = [(-30, -23.4, 'hab'), (-21.8, -14.6, 'gold'), (-13.0, -4.4, 'lab'), (-2.8, 3.6, 'hab'), (5.2, 12.2, 'gold'), (13.8, 22.0, 'lab'), (23.6, 30, 'hab')]; tube(m, [(-33.5, 1.0), (33.5, 1.0)], 'Steel', n=8, group='core')
    for a, b, k in M:
        c = (a + b) / 2; r = 1.78; body = {'hab': ('Hull', 'Hull2'), 'gold': ('Gold', 'GoldD'), 'lab': ('Hull', 'Hull2')}[k]; band = {'hab': 'Fire', 'gold': 'Hull', 'lab': 'Cry'}[k]
        tube(m, [(a, 1.25), (a + .5, r), (a + 1.3, r), (a + 1.75, r), (b - 1.75, r), (b - 1.3, r), (b - .5, r), (b, 1.25)], lambda i, j, q: 'Steel' if i in (0, 6) else band if i in (2, 4) else body[1] if q[2] < -.3 else body[0], group='mod%d' % (a * 10))
        for f in (1, -1):      # круглые окна на обе стороны
            for x in ((c - 1.15, c + 1.15) if k != 'gold' else (c,)):
                e = 1.0 if k == 'gold' else .82; p = A(x, 1.62 * f, 9.35); R = lambda s, d: [p + A(e * s * math.cos(TAU * j / 7), d * f, e * s * math.sin(TAU * j / 7)) for j in range(7)]
                shape(m, [R(1.0, -.15), R(.95, .3), R(.7, .3)], 'Steel' if k != 'gold' else 'Navy', 'rim', ends=(False, False)); shape(m, [R(.72, .16), R(.68, .3)], 'GlowWarm' if k != 'lab' else 'Glow', 'glass', ends=(False, True))
        if k == 'lab': m.box((c, 0, 11.0), (2.6, 1.0, .35), 'Navy', bevel=.08)
    for a, b in zip(M, M[1:]): x = (a[1] + b[0]) / 2; tube(m, [(x - .32, 1.42), (x + .32, 1.42)], 'GlowPink', group='ring')
    for s in (1, -1):      # опоры: астероиды с кристаллами, наверху тарелка и солнечные крылья
        r = np.random.default_rng(6 + s)
        boulder(m, (s * 36.2, 0, 2.6), (4.9, 4.7, 3.9), 5 + s, 13, dust='Dust'); boulder(m, (s * 35.4, .3, 7.4), (3.5, 3.5, 3.7), 12 + s, 12, dust='Dust'); boulder(m, (s * 39.8, 2.6, 1.2), (2.2, 2.0, 1.7), 21 + s, 11); boulder(m, (s * 33.4, -3.2, .6), (1.6, 1.5, 1.2), 31 + s, 10)
        tube(m, [(s * 31.2, 1.2), (s * 31.4, 2.15), (s * 32.9, 2.15), (s * 33.2, 1.6)], lambda i, j, q: 'Fire' if j % 2 else 'Hull', group='dock%d' % s)
        for x, y, z, d, l, w, c in ((38.6, 2.2, 5.0, (.7, .5, 1), 3.8, .95, W.CY), (39.4, -.6, 4.6, (1, -.2, .8), 3.0, .8, W.PK), (36.0, 3.6, 3.4, (.2, 1, .7), 2.6, .7, W.PK), (36.6, -3.9, 3.0, (.2, -1, .8), 3.0, .8, W.CY), (33.6, 2.8, 9.0, (-.3, .9, .6), 1.8, .5, W.CY)): gem(m, (s * x, y, z), (d[0] * s, d[1], d[2]), l, w, c)
        m.box((s * 35.4, 0, 11.6), (1.0, 1.0, 2.6), 'Steel', bevel=.15)
        if s > 0:      # тарелка смотрит навстречу саням
            Mx, o = rotm(-62, 0, 14), A(35.4, .2, 14.2); R = lambda q, z: [Mx @ A(q * math.cos(TAU * j / 10), q * math.sin(TAU * j / 10), z) + o for j in range(10)]; shape(m, [[o + Mx @ A(0, 0, -.5)], R(1.6, -.1), R(2.9, .9), R(2.55, .9), R(1.3, .15), [o + Mx @ A(0, 0, 0)]], lambda i, j, c, q: ('Hull2', 'Hull2', 'Fire', 'Hull', 'Hull')[i], 'dish'); W.rope(m, [o, o + Mx @ A(0, 0, 2.0)], .16, 'Steel', 1, 4); bead(m, o + Mx @ A(0, 0, 2.2), .5, 'GlowPink', 1.0)
        else:
            for f in (1, -1): m.box((-35.4 + f * 3.3, 0, 13.4), (4.6, .3, 2.7), 'Hull2'); [m.box((-35.4 + f * (1.95 + .92 * k), 0, 13.4 + .62 * g), (.76, .44, 1.06), 'Cry' if (k + (g > 0)) % 2 else 'CryD') for k in range(4) for g in (1, -1)]
            m.box((-35.4, 0, 13.4), (1.3, 1.1, 1.5), 'Hull', bevel=.2); bead(m, (-35.4, 0, 14.8), .55, 'GlowPink', 1.0)
    for t in m.t:
        if abs(t[1][:, 0]).max() < 31: t[1][:, 2] = np.clip(t[1][:, 2], 7.5, 11.2)
    floor(m)

@K.prop
def ob_ammo_star(m):      # плюшевая звезда: пухлая, с личиком на обе стороны
    m.lit = lambda v: .56; C = A(0, 0, .86); n = 20
    def ring(k, y): return [C + A(k * q * math.sin(a), y, k * q * math.cos(a)) for j in range(n) for a in [TAU * j / n] for q in [.68 + .2 * math.cos(5 * a) + .05 * math.cos(10 * a)]]
    shape(m, [[C + A(0, .46, 0)], ring(.5, .4), ring(.86, .24), ring(1, 0), ring(.86, -.24), ring(.5, -.4), [C + A(0, -.46, 0)]], lambda i, j, c, q: 'Moon' if i in (0, 5) else 'Gold' if i in (1, 4) else ('Gold' if q[2] > 0 else 'GoldD'), 'star')
    for f in (1, -1):
        for s in (1, -1): shape(m, [[A(s * .19 + .085 * math.cos(TAU * j / 6), .40 * f, .97 + .13 * math.sin(TAU * j / 6)) for j in range(6)], [A(s * .19 + .06 * math.cos(TAU * j / 6), .49 * f, .97 + .1 * math.sin(TAU * j / 6)) for j in range(6)]], 'Navy', 'eye', ends=(False, True)); shape(m, [[A(s * .36 + .085 * math.cos(TAU * j / 6), .34 * f, .79 + .06 * math.sin(TAU * j / 6)) for j in range(6)], [A(s * .36, .44 * f, .79)]], 'Pink', 'cheek', ends=(False, False))
        shape(m, [[A(x, .40 * f, z), A(x, .49 * f, z), A(x, .46 * f, z - .06)] for x, z in ((-.1, .82), (-.04, .775), (.04, .775), (.1, .82))], 'Navy', 'smile')
    for a, r in ((.6, .98), (2.0, .95), (4.3, .97), (5.6, .98)): bead(m, C + A(r * math.sin(a), .1, r * math.cos(a)) * A(.92, 1, .86), .09, 'GlowWarm', 1.3)
K.done()
