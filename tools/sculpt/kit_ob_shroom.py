"""Препятствия мира 7 «грибы».
ob_cap секция верхней дороги 20 x 24, верх 8, стыкуется в ряд: узел Cap шляпка (ось на ножке, z = 5,2), ножка стоит; ob_cap_ramp въезд длиной 14, от 0 у +Y до 8 у -Y;
ob_vine плети из норы на полосе: узлы V1..V6, ось каждой у земли, верх 4; ob_shroom_beam лиана с трутовиками между двумя грибами, проём 7,5; ob_ammo_shroom гриб со спорами."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('shroom'); K = W.K; shape, rope, stem, cap, skirt, shroom, mini, bead, drop, disc, leaf, fern, wart, tone = W.shape, W.rope, W.stem, W.cap, W.skirt, W.shroom, W.mini, W.bead, W.drop, W.disc, W.leaf, W.fern, W.wart, W.tone
# сечение шляпки-дороги: (x, z от верха), слева направо по верху, потом испод гармошкой
TOP = [(-9.55, -2.35), (-10, -1.7), (-9.75, -.85), (-8.9, -.2), (-7.8, 0), (-2.6, 0), (2.6, 0), (7.8, 0), (8.9, -.2), (9.75, -.85), (10, -1.7), (9.55, -2.35)]
LOW = [(x, -2.35 - .8 * (i % 2) - .7 * (1 - (x / 9.55) ** 2)) for i, x in enumerate(np.linspace(9.55, -9.55, 14)) if 0 < i < 13]
def road(m, Y, top, flatten=False, ends=(True, True)):
    """Шляпка, вытянутая вдоль дороги. Y сечения, top(y) высота верха; на концах сечения одинаковые, поэтому соседние секции сходятся."""
    n = len(Y); P = TOP + LOW; G = []; N = len(P); a = len(TOP)
    for i, y in enumerate(Y):
        k = 1 if i in (0, n - 1) else (1.028 if i % 2 else .988); s = min(1, (top(y) + .02) / 2.6) if flatten else 1; e = .42 if not flatten and i in (0, n - 1) else 1; G.append([A(x * (k if abs(x) > 8 else 1), y, max(top(y) + z * s * (e if z < -1 else 1) - (.35 if e < 1 and z < -1 else 0), 0)) for x, z in P])      # у торцов кромка тонкая: снаружи видно светящийся испод
    def col(i, j, c, q):
        if a - 1 <= j < N: return 'Glow' if j % 2 else 'Gill'
        return 'PinkL' if j in (0, a - 2) else 'PinkD' if j in (1, a - 3) else 'Pink'
    shape(m, G, col, 'cap', ends=(False, False))
    for e, q, d in ((ends[0], G[0], G[0][0] - G[1][0]), (ends[1], G[-1], G[-1][0] - G[-2][0])):
        if not e: continue
        c = sum(q) / N
        for j in range(N): t = np.array([c, q[j], q[(j + 1) % N]]); t = t if np.cross(t[1] - t[0], t[2] - t[0])[1] * d[1] > 0 else t[[0, 2, 1]]; m.t.append(['Stem2' if j < a - 1 else 'Gill', t, [{'Body': 1.0}] * 3, 'cut'])
def spot(m, x, y, r, f, k=7, seed=0):      # плоская крапина: ехать не мешает. f(y) высота верха
    rr = np.random.default_rng(seed); q = [(x + r * rr.uniform(.85, 1.1) * math.cos(TAU * i / k), y + r * rr.uniform(.85, 1.1) * math.sin(TAU * i / k)) for i in range(k)]; n0 = len(m.t); plate(m, q, -.1, .12, 'Spot', 'Stem2', 'Spot', .14, group='spot', bottom=False)
    for t in m.t[n0:]: t[1][:, 2] += np.array([float(f(v)) for v in t[1][:, 1]])

@K.prop(nodes={'Cap': (0, 0, 5.2)})
def ob_cap(m):
    m.lit = lambda v: .54 if v[2] > 7.7 else 0; top = lambda y: 8.0; road(m, [-12, -10.2, -6.8, -3.4, 0, 3.4, 6.8, 10.2, 12], top)
    for i, (x, y, r) in enumerate(((-6.0, -8.2, 1.5), (5.4, -9.0, 1.0), (6.4, -2.6, 1.7), (-3.4, -1.8, .9), (-6.8, 3.4, 1.2), (2.6, 4.6, 1.4), (-2.8, 8.6, 1.6), (6.6, 9.0, 1.1), (1.0, -6.0, .8))): spot(m, x, y, r, top, 7, i)
    for s in (1, -1):
        for i, y in enumerate((-9.6, -4.4, .8, 5.6, 10.2)): drop(m, (s * 9.3, y, 5.75), (1.5, 2.6, 1.9)[i % 3], .55)
        for y in (-7, 0, 7): wart(m, (s * 9.65, y, 7.0), (s, 0, .5), .75, .4, 'Spot', 6)
    m.on(0, 'Cap')
    n0 = len(m.t); stem(m, [(-.4, 0, -.2), (.3, 0, 2.4), (0, 0, 5.4)], [4.4, 3.0, 3.6], 4, 10); skirt(m, (0, 0, 4.6), (0, 0, 0), 3.0, 4.8, 1.5, 9)
    for yaw, l in ((20, 6.4), (100, 6.0), (190, 6.6), (275, 6.0)): a = math.radians(yaw); rope(m, [(2.2 * math.cos(a), 2.2 * math.sin(a), 1.6), (4.2 * math.cos(a), 4.2 * math.sin(a), .7), (l * math.cos(a + .2), l * math.sin(a + .2), -.2)], [1.1, .8, .5], tone('Root', 'RootL', 'RootD', .4), 3, 5, ends=(False, False))
    shroom(m, (4.8, 4.2, 0), 1.9, 1.7, 1.4, ('Blue', 'BlueL', 'BlueD'), (-10, 14), 7, 5, warts=2, seed=4, stemn=2, pleats=5); mini(m, (-4.8, 3.6, 0), 1.3, 1.1, ('Vio', 'VioL'), (-8, -10)); mini(m, (-4.4, -4.6, 0), 1.7, 1.3, ('Blue', 'BlueL'), (10, -8)); fern(m, (4.6, -4.6, 0), -40, 3.4, .22, leaves=4, n=12)
    floor(m, 0, n0)

@K.prop
def ob_cap_ramp(m):
    # въезд: язык шляпки поднимается от дороги, под ним толстая ножка-подпорка с волокнами
    m.lit = lambda v: .54 if v[1] > -6.8 and v[2] > f(v[1]) - .3 else 0; f = lambda y: 8 * float(np.interp((7 - y) / 14, [0, .12, .85, 1], [.0, .09, .9, 1])); road(m, np.linspace(-7, 7, 9), f, True, (True, False)); FIB = ('Stem', 'Stem2', 'Stem', 'Stem3')
    def wall(X, H, d):
        for i in range(len(X) - 1):
            a, b = X[i], X[i + 1]
            for t in ((a, b, b + A(0, 0, H(b))), (a, b + A(0, 0, H(b)), a + A(0, 0, H(a)))):
                t = np.array(t); n = np.cross(t[1] - t[0], t[2] - t[0])
                if np.linalg.norm(n) > 1e-6: m.t.append([FIB[i % 4], t if n @ d > 0 else t[[0, 2, 1]], [{'Body': 1.0}] * 3, 'stem'])
    for s in (1, -1): wall([A(s * (8.6 - .4 * (i % 2)), y, 0) for i, y in enumerate(np.linspace(-6.9, 4.6, 13))], lambda p: max(0, f(p[1]) - 2.3), A(s, 0, 0))
    wall([A(x, -6.9 + .4 * (i % 2), 0) for i, x in enumerate(np.linspace(-8.6, 8.6, 13))], lambda p: 5.6, A(0, -1, 0))
    for i, (x, y, r) in enumerate(((-6.8, -4.4, 1.1), (6.6, -2.8, 1.3), (-6.2, 1.6, .9), (6.9, 3.0, .7))): spot(m, x, y, r, f, 7, i)
    for y in (3.4, .2, -3.0):      # светящиеся клинья «вверх»
        g = lambda x, yy: A(x, yy, f(yy) + .16); q = [g(-3.4, y + 1.5), g(0, y - .3), g(3.4, y + 1.5), g(3.4, y + .4), g(0, y - 1.5), g(-3.4, y + .4)]
        for t in ((q[0], q[1], q[4]), (q[0], q[4], q[5]), (q[1], q[2], q[3]), (q[1], q[3], q[4])): t = np.array(t); m.t.append(['GlowWarm', t if np.cross(t[1] - t[0], t[2] - t[0])[2] > 0 else t[[0, 2, 1]], [{'Body': 1.0}] * 3, 'mark'])
    for s in (1, -1): mini(m, (s * 9.6, 1.0, 0), 1.2, 1.0, ('Blue', 'BlueL'), (-6, 8 * s)); shroom(m, (s * 10.2, -3.4, 0), 2.4, 1.7, 1.5, ('Vio', 'VioL', 'Pink'), (0, 12 * s), 7, 5, warts=2, seed=3, stemn=2, pleats=5); drop(m, (s * 9.2, -5.6, 5.4), 1.8, .5)
    floor(m)

ROOT = [(-6.4, 2.6), (-2.6, 3.6), (3.2, 3.4), (6.6, .8), (2.0, -3.4), (-4.6, -2.8)]; AIM = (100, 78, 60, 20, -80, 215)
@K.prop(nodes={f'V{i + 1}': (x, y, 0) for i, (x, y) in enumerate(ROOT)})
def ob_vine(m):
    # нора: моховая кочка, посередине сидит бутон с огоньком
    m.puff((0, 0, -.2), (8.0, 5.2, 1.5), ['MossD', 'Moss'], 14, border=(1,), low=.15, n=2, wob=.1, seed=3)
    for i in range(6): a = TAU * i / 6 + .3; p = A(math.cos(a), math.sin(a) * .8, 0); leaf(m, p * 1.0 + A(0, 0, 1.0), p * .55 + A(0, 0, 1), p, 2.7, 1.05, ('PinkD', 'Pink') if i % 2 else ('Pink', 'PinkD'), .3, .25)
    bead(m, (0, 0, 2.0), 1.0, 'GlowPink', 1.3)
    for x, y, r in ((-4.0, .4, .9), (4.4, -1.6, 1.0)): mini(m, (x, y, 1.0), .9, r, ('Blue', 'BlueL'))
    for i, ((x, y), yaw) in enumerate(zip(ROOT, AIM)):
        n0 = len(m.t); m.puff((x, y, -.1), (1.7, 1.6, .9), ['MossD', 'MossL'], 7, border=(1,), low=.15, n=2, seed=i)
        a = math.radians(yaw); d = A(math.cos(a), math.sin(a), 0); o = A(x, y, 0); L = (4.6, 5.4, 5.0, 4.8, 5.0, 4.6)[i]; sd = A(-d[1], d[0], 0) * (1, -1)[i % 2]
        # плеть: дугой вверх до 4 и вниз, кончик завит улиткой
        S = W.spline([o, o + d * .6 + A(0, 0, 2.0), o + d * L * .42 + A(0, 0, 3.1), o + d * L * .8 + A(0, 0, 2.4), o + d * L * 1.05 + A(0, 0, 1.15) + sd * .5, o + d * L * 1.02 + A(0, 0, .5) + sd * 1.7, o + d * L * .78 + A(0, 0, .75) + sd * 2.0, o + d * L * .74 + A(0, 0, 1.3) + sd * 1.45]); rr = lambda s: .92 * (1 - s) ** .75 + .2
        rope(m, S, rr, lambda ii, j, c, q: ('PinkL' if ii % 3 == 0 else 'VioL') if q[2] > .5 else 'VioD' if q[2] < -.35 else 'Vio' if ii % 3 else 'PinkD', 13, 7, tip=True, group='vine')
        for k in range(5):      # присоски снизу и листики по спине
            s = .22 + .15 * k; p = S(s); t = unit(S(s + .02) - S(s - .02)); u = unit(A(0, 0, 1) - t * t[2]); w = np.cross(t, u); wart(m, p + w * rr(s) * .8, w, .36 - .035 * k, .22, 'PinkL', 6, 'GlowPink'); wart(m, p - w * rr(s) * .8, -w, .36 - .035 * k, .22, 'PinkL', 6, 'GlowPink')
            if k % 2 == 0: leaf(m, p + u * rr(s) * .7, t * .8 + u * .55, u, 1.35, .42, ('MossL', 'MossD'), .14)
        m.on(n0, f'V{i + 1}')
    for t in m.t: t[1][:, 2] = np.clip(t[1][:, 2], 0, 4.1)

@K.prop
def ob_shroom_beam(m):
    T = W.spline([(-34, 0, 9.6), (-23, -.5, 9.3), (-12, .5, 9.55), (0, -.5, 9.2), (12, .5, 9.55), (23, -.5, 9.25), (34, 0, 9.6)]); U = W.spline([(-34, 1.2, 8.6), (-26, .8, 9.6), (-17, -1.0, 9.0), (-8, 1.0, 9.4), (0, .9, 9.8), (8, -1.0, 9.0), (17, 1.0, 9.5), (26, -.9, 9.0), (34, 1.2, 9.6)])
    cord(m, T, lambda s: 1.62 + .12 * math.sin(20 * s), lambda s, c, n: 'MossL' if n[2] > .8 else 'Root' if n[2] < -.4 else 'Stem2' if n[2] > .25 else 'RootL', 30, 7, .12, 1.2); cord(m, U, lambda s: .75, lambda s, c, n: 'Moss' if n[2] < 0 else 'MossL', 30, 5, .08, 1)
    for i, x in enumerate((-24.5, -18, -11.5, -4.5, 2.5, 9, 18, 25)):      # трутовики на обе стороны: снизу свет, сверху яркие
        for f in (1, -1):
            q = i + (f > 0)
            if q % 4 == 3: continue
            r = (2.9, 3.3, 2.5)[q % 4]; p = T((x + 34) / 68); disc(m, (x + .8 * f, p[1] + f * 1.9, p[2] - .3), r, 1.35, ('Glow', *(('Pink', 'PinkL'), ('Vio', 'VioL'))[q % 2]), 8, .3, (-7 * f, 0, 0))
            for k in range(2): a = 1.0 + 1.6 * k; wart(m, A(x + .8 * f + r * .5 * math.cos(a), p[1] + f * (1.9 + r * .5 * math.sin(a)), p[2] + .75), (0, 0, 1), .34, .2, 'Spot', 5)
    for i, x in enumerate((-21.5, -14.5, -8, -1, 6, 13.5, 21.5)): p = T((x + 34) / 68); drop(m, (x, p[1] + (.7 if i % 2 else -.7), 8.6), (.42, .55)[i % 2], .55)
    for x in (-21.2, -14.8, 0, 6, 13.6, 21.8):      # фонарики-споры на обеих сторонах
        for f in (1, -1): p = T((x + 34) / 68); bead(m, (x + f, p[1] + f * 2.1, 9.3), 1.0, 'GlowWarm', 1.2)
    for i, x in enumerate((-22, -6.8, 5.4, 14.5)): p = T((x + 34) / 68); a = 1.57 * i; leaf(m, (x, p[1], p[2] + .9), (math.cos(a), math.sin(a), .25), (0, 0, 1), 2.2, .7, ('MossL', 'MossD'), .2); leaf(m, (x, p[1], p[2] + .9), (-math.cos(a), .4, .2), (0, 0, 1), 1.9, .6, ('Moss', 'MossD'), .2)
    for s in (1, -1):      # большие грибы по краям держат лиану
        stem(m, [(s * 35.5, 0, -.2), (s * 34.6, 0, 5), (s * 35.2, 0, 12.5)], [3.7, 2.3, 2.1], 5, 9); on = cap(m, (s * 35.2, 0, 11.8), 7.0, 6.2, ('Vio', 'VioL', 'Pink') if s > 0 else ('Pink', 'PinkL', 'PinkD'), (0, 6 * s, 0), W.BELL if s > 0 else W.FLAT, 13, (5, .06), hole=.26, sag=.18, pleats=8, warts=7, spot=('Spot', .17, .45), seed=2 if s > 0 else 5, crown=3 if s > 0 else 2)
        skirt(m, (s * 34.9, 0, 9.4), (0, 0, 0), 2.1, 4.2, 1.7, 7)
        for a in (60, 200, 320): p, q = on(0, a); drop(m, p + A(0, 0, .1), 2.2 + (a % 3), .7)
        shroom(m, (s * 38.4, 3.6, 0), 4.6, 3.0, 2.7, ('Blue', 'BlueL', 'BlueD'), (-10, 16 * s), 8, 6, warts=3, seed=3); mini(m, (s * 32.2, 3.8, 0), 1.7, 1.4, ('Pink', 'PinkL'), (-8, -8 * s)); mini(m, (s * 33.0, -4.2, 0), 2.1, 1.6, ('Blue', 'BlueL'), (8, -6 * s)); fern(m, (s * 38.0, -4.2, 0), -60, 5.0, .3, leaves=5, n=14)
    for t in m.t:
        if abs(t[1][:, 0]).max() < 27.5: t[1][:, 2] = np.clip(t[1][:, 2], 7.5, 11.2)
    W.ground(m)

@K.prop
def ob_ammo_shroom(m):
    stem(m, [(0, 0, 0), (.03, 0, .3), (0, 0, .66)], [.42, .3, .32], 3, 8, ends=(True, False)); cap(m, (0, 0, .62), .8, .84, ('Blue', 'BlueL', 'BlueD'), (0, 6, 0), W.DOME, 12, hole=.36, sag=.17, pleats=7, warts=7, spot=('Spot', .19, .4), seed=3, crown=3)
    for i in range(7): a = 2.4 * i; z = (.35, .9, 1.5)[i % 3]; r = (.72, .98, .6)[i % 3]; bead(m, (r * math.cos(a), r * math.sin(a), z), .075 + .02 * (i % 2), ('GlowWarm', 'Glow')[i % 2], 1.0)      # споры
K.done()
