"""Препятствия мира 3 «кристаллы».
ob_ray излучатель у края дороги: два цветка-линзы смотрят на дорогу, розовый на высоте 3 (луч перепрыгнуть), мятный на 8,5 (пригнуться), узлы Low и High крутятся вокруг X; ob_glass глухая стеклянная секция на полосу 18 x 9,
ob_glass_crack та же секция, но розовая, с пробоиной и светящимися трещинами: осколки на узлах Bit1..Bit14; ob_glass_bits осколки на разлёт; ob_crystal_beam два кристалла растут навстречу и держат звезду, проём 7,5; ob_ammo_geode расколотая жеода."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('crystal'); K = W.K; gem = W.gem
def bloom(m, h, core, pal, r, node, out):
    # линза лицом к +X: светящийся огранённый шар торчит вперёд, его держит золотая чаша, сзади раструб лепестков; видна и сбоку, с саней
    o = A(out, 0, h); gem(m, (out - 5.0, 0, h - .2), (1, 0, .02), 4.6, r * .8, 'rock', sides=7, neck=.9, base=1.25); n0 = len(m.t)
    for i in range(8): a = TAU * i / 8; u = A(0, math.cos(a), math.sin(a)); gem(m, o + u * r * .5 - A(1.6, 0, 0), A(.8, 0, 0) + u * .75, r * (1.45 if i % 2 else 1.75), r * .4, pal, sides=5, neck=.5, base=.8, spin=a)
    for t0, t1, c, x0, x1 in ((1.0, 1.12, 'AmbM', -1.5, -.4), (1.12, .98, 'AmbL', -.4, -.1), (.98, .7, 'Amb', -.1, -.35)):
        for i in range(12): a, b = TAU * i / 12, TAU * (i + 1) / 12; q = lambda t, k, x: o + A(x, math.cos(t) * r * k, math.sin(t) * r * k); W.quad(m, c, q(a, t0, x0), q(b, t0, x0), q(b, t1, x1), q(a, t1, x1), (1, 0, 0) if c != 'AmbM' else q((a + b) / 2, 1, 0) - o)
    orb(m, o + A(.5, 0, 0), (r * 1.0, r * .86, r * .86), core, 2); m.on(n0, node)

@K.prop(nodes={'Low': (4, 0, 3), 'High': (4, 0, 8.5)})
def ob_ray(m):
    W.boulder(m, (-1.0, 0, 0), (5.0, 5.4, 1.5), 6, 20, .35); W.crag(m, (-2.4, 4.0, 0), 3.2, 1.9, 4); W.crag(m, (-2.0, -4.2, 0), 2.4, 1.7, 8)
    gem(m, (-2.2, 0, .2), (0, 0, 1), 14.6, 3.1, 'rock', sides=7, neck=.8, cut=True, spin=.3)      # тёмный маяк с золотым венцом: среди мятных друз виден сразу
    for i in range(7): a = TAU * i / 7 + .3; gem(m, (-2.2 + 2.2 * math.cos(a), 2.2 * math.sin(a), 11.4), (.42 * math.cos(a), .42 * math.sin(a), 1), (4.4, 3.4)[i % 2], .95, 'amb', sides=5, neck=.55, spin=a)
    gem(m, (-2.2, 0, 13.4), (0, 0, 1), 4.6, 1.5, 'glowg', neck=.5, base=.8)
    for z in (5.6, 11.2):
        for i in range(14): a, b = TAU * i / 14, TAU * (i + 1) / 14; q = lambda t, rr, zz: A(-2.2 + math.cos(t) * rr, math.sin(t) * rr, zz); [W.quad(m, c, q(a, r0, z0), q(b, r0, z0), q(b, r1, z1), q(a, r1, z1), A(math.cos(a + .2), math.sin(a + .2), e)) for c, r0, z0, r1, z1, e in (('AmbM', 2.9, z - .1, 3.35, z + .15, -.5), ('Amb', 3.35, z + .15, 3.35, z + .65, 0), ('AmbL', 3.35, z + .65, 2.9, z + .85, 1))]
    for y, l, w, dy, pal in ((2.9, 9.6, 1.35, .2, 'pink'), (-2.9, 8.4, 1.3, -.2, 'teal')): gem(m, (-3.0, y, .4), (-.1, dy, 1), l, w, pal, cut=True, spin=y)
    gem(m, (.8, 3.9, .3), (.2, .4, 1), 3.2, .8, 'teal', sides=5, spin=.4); gem(m, (.6, -4.0, .3), (.2, -.4, 1), 2.8, .75, 'pink', sides=5, spin=.9)
    bloom(m, 3.0, 'GlowPink', 'pink', 2.2, 'Low', 4); bloom(m, 8.5, 'Glow', 'teal', 2.2, 'High', 4)
    floor(m)

def sill(m, seed, low=False):       # каменный порог с мхом, в нём стоит стекло
    r = np.random.default_rng(seed); X = np.linspace(-9, 9, 9)
    for s in (1, -1): m.net([[A(x, s * yy, z * (1 + .16 * (1 if j % 2 else -1) * (0 < j < 8))) for j, x in enumerate(X)] for yy, z in ((1.75, 0), (1.35, 1.05), (.4, 1.25))][::s], lambda i, j, c, n: ('RockD' if j % 2 else 'Rock') if abs(c[1]) > 1.3 else 'Mint', 'crag')
    W.tri(m, 'RockD', ((9, 1.75, 0), (9, -1.75, 0), (9, 0, 1.3)), (1, 0, 0)); W.tri(m, 'RockD', ((-9, 1.75, 0), (-9, -1.75, 0), (-9, 0, 1.3)), (-1, 0, 0))
OUT = [(-8.9, .7), (8.9, .7), (8.9, 7.6), (6.0, 8.6), (2.9, 7.9), (0, 9.0), (-3.1, 7.9), (-6.1, 8.6), (-8.9, 7.6)]
BOX = [(-8.9, .7), (8.9, .7), (8.9, 9.0), (-8.9, 9.0)]
def crown(q):       # верх стены зубцами
    top = lambda x: float(np.interp(x, [p[0] for p in OUT[2:]][::-1], [p[1] for p in OUT[2:]][::-1])); return [(x, min(z, top(x))) for x, z in q]
@K.prop
def ob_glass(m):
    # витраж: огранённые ромбы в толстых переплётах, густой синий, просвета нет
    sill(m, 1); XS = (-8.9, -3.0, 3.0, 8.9)
    for i in range(3):
        a, b = XS[i], XS[i + 1]; c = (a + b) / 2; mid = 4.6; tp = 9.0 if i == 1 else 8.4
        Q = [([(a + .3, .9), (c, .9), (a + .3, mid - .3)], 'TealD', 'TealM'), ([(c, .9), (b - .3, .9), (b - .3, mid - .3)], 'TealM', 'Teal'), ([(c, 1.35), (b - .55, mid), (c, 7.85), (a + .55, mid)], ('Teal', 'TealM', 'Teal')[i], ('TealL', 'Teal', 'TealL')[i]), ([(a + .3, mid + .3), (c - .1, tp - .5), (a + .3, 7.3)], 'TealM', 'Teal'), ([(b - .3, mid + .3), (b - .3, 7.3), (c + .1, tp - .5)], 'TealD', 'TealM')]
        for q, f, n in Q: pane(m, q, .9 if len(q) == 4 else .6, f, 'TealD', 'TealL', .28, swell=.28 if len(q) == 4 else .1, inner=n)
        pane(m, [(c - 1.0, 4.6), (c, 3.2), (c + 1.0, 4.6), (c, 6.0)], 1.9, 'Pink', 'PinkM', 'PinkL', .3, swell=.25)
    for p, q in [((x, .8), (x, 7.6)) for x in XS] + [((XS[i] + (XS[i + 1] - XS[i]) * u, 4.6 + v), (XS[i] + (XS[i + 1] - XS[i]) * u2, 4.6 + v2)) for i in range(3) for u, v, u2, v2 in ((0, 0, .5, -3.6), (.5, -3.6, 1, 0), (0, 0, .5, 3.7), (.5, 3.7, 1, 0))]: m.cyl((p[0], 0, p[1]), (q[0], 0, q[1]), .34, .34, 'Rock', 5)
    for x, l, w in ((-8.5, 9.0, .95), (-3.0, 8.9, .9), (3.0, 8.9, .9), (8.5, 9.0, .95)): gem(m, (x, 0, .2), (0, 0, 1), l, w, 'rock', sides=6, neck=.86, spin=.5, tip='pink')
    floor(m)

HOLE = (1.0, 4.9)
SEED = [(HOLE[0] + rr * math.cos(a), HOLE[1] + rr * .72 * math.sin(a)) for rr, n, p in ((3.5, 7, .2), (8.2, 9, .5)) for a in (TAU * (i + p) / n for i in range(n))]
SEED = [HOLE] + [s for s in SEED if -8.8 < s[0] < 8.8 and .4 < s[1] < 9.4]
def crack(m):
    r_ = np.random.default_rng(8); sill(m, 2); C = [crown(q) for q in cells(BOX, SEED, .34)]; k = 0; piv = {}
    for i, q in enumerate(C):
        if i == 0 or area(q) < 1.2: continue
        k += 1; c = np.mean(q, 0); d = np.linalg.norm(c - HOLE); near = d < 5; q = [tuple(HOLE + (np.array(p) - HOLE) * (1 + (.12 * r_.uniform(0, 1) if near and np.linalg.norm(np.array(p) - HOLE) < 2.6 else 0))) for p in q]; n0 = len(m.t)
        pane(m, q, .6, 'Pink', 'GlowPink', 'White', .3, swell=.1, inner=('PinkL', 'PinkM', 'PinkL')[k % 3])
        ang = r_.uniform(-1, 1, 3) * ((9, 4, 9) if near else (3, 2, 3)); o = A(c[0], 0, c[1])
        for t in m.t[n0:]: t[1] = (t[1] - o) @ rotm(ang[0], ang[1], ang[2]).T + o + A(0, (.35 if near else .12) * (1 if k % 2 else -1), 0)
        m.on(n0, f'Bit{k}'); piv[f'Bit{k}'] = (c[0], 0, c[1])
    for x, l, w in ((-8.5, 9.0, .95), (8.5, 9.0, .95)): gem(m, (x, 0, .2), (0, 0, 1), l, w, 'rock', sides=6, neck=.86, spin=.5, tip='pink')
    for x, y, s in ((.2, 2.2, .8), (2.4, 2.0, .6), (-1.6, -2.1, .7), (1.8, -2.2, .85)): gem(m, (x, y, .15), (.8 * s, .4, .5), 1.7 * s, .45, 'pink', sides=4)
    floor(m); crack.piv = piv
# оси осколков считаются один раз, на пробной сборке
_m = K.make('t', crack, {f'Bit{i}': (0, 0, 0) for i in range(1, 20)}); PIV = crack.piv
K.list.append(('ob_glass_crack', crack, PIV))

BITS = ((0, 0, 3.4, 5, 1), (4.2, 1.6, 2.6, 4, 2), (-4.0, 1.4, 2.9, 5, 3), (2.6, -2.6, 2.2, 4, 4), (-2.4, -2.4, 2.4, 5, 5), (6.6, -.8, 1.8, 3, 6), (-6.6, -.8, 1.9, 4, 7))
@K.prop(nodes={f'Bit{i + 1}': (x, y, .9) for i, (x, y, *_) in enumerate(BITS)})
def ob_glass_bits(m):
    for i, (x, y, r, n, s) in enumerate(BITS):
        rr = np.random.default_rng(s); q = [(r * .5 * rr.uniform(.75, 1.25) * math.cos(TAU * (j + .2 * s) / n), r * .5 * rr.uniform(.75, 1.25) * math.sin(TAU * (j + .2 * s) / n)) for j in range(n)]; n0 = len(m.t)
        pane(m, q, .5, 'Pink', 'GlowPink', 'White', .22, swell=.08, inner='PinkL'); m.turn(n0, (50 + 14 * i, 20 * (-1) ** i, 47 * i)); lo = min(t[1][:, 2].min() for t in m.t[n0:]); m.turn(n0, at=(x, y, -lo)); m.on(n0, f'Bit{i + 1}')

@K.prop(nodes={'Turn': (0, 0, 9.3)})
def ob_crystal_beam(m):
    for s, pal, o2 in ((1, 'pink', 'teal'), (-1, 'teal', 'pink')):
        # балка нарастает к середине: каждый следующий кристалл выходит из-под предыдущего, острия видны
        for i, (x, l, w, dz, dy) in enumerate(((33.6, 11.6, 1.62, .012, .03), (26.8, 11.0, 1.55, -.03, -.05), (20.0, 10.4, 1.48, .03, .05), (13.4, 9.8, 1.4, -.02, -.05), (7.4, 6.4, 1.3, .01, .03))): gem(m, (s * x, 0, 9.25 - dz * l * .5), (-s, dy, dz), l, w, pal, neck=.62, base=.72, cut=True, spin=.52, lean=.1)
        n0 = len(m.t)
        for x, w in ((27.4, .95), (20.8, .9), (14.2, .85), (8.2, .8)):      # на стыках воротник из мелких кристаллов другого цвета
            for a in (.5, 1.6, 2.7, 3.7, 5.7): u = A(0, math.cos(a), math.sin(a)); gem(m, A(s * x, 0, 9.25) + u * .5, A(-s * 1.15, 0, 0) + u * A(1, 1, .5), 3.3 if a < 3 else 2.7, w, o2, sides=5, spin=x + a)
        for x, w in ((25.6, .6), (18.8, .6), (12.2, .55), (6.0, .5)): gem(m, (s * x, 0, 9.0), (0, 0, -1), 1.5, w, 'glow', sides=5, neck=.35, spin=x)
        W.boulder(m, (s * 34, 0, 0), (5.0, 5.4, 2.4), 6 if s > 0 else 9, 20, .35); W.crag(m, (s * 33.6, 0, 0), 7.6, 2.9, 3, sides=7); W.crag(m, (s * 36.4, 3.4, 0), 4.6, 2.0, 5); W.crag(m, (s * 35.6, -3.6, 0), 3.4, 1.9, 7)
        gem(m, (s * 34.6, .3, 7.0), (s * .1, .04, 1), 9.6, 1.9, pal, cut=True, spin=1); gem(m, (s * 35.8, 1.8, 5.0), (s * .4, .3, 1), 7.6, 1.2, o2, spin=2, cut=True); gem(m, (s * 35.4, -1.8, 4.6), (s * .34, -.35, 1), 7.0, 1.1, o2, spin=.4)
    n0 = len(m.t); orb(m, (0, 0, 9.3), (1.2, 1.5, 1.2), 'GlowGold', 2)
    for i in range(8): a = TAU * i / 8; gem(m, (0, 0, 9.3), (math.cos(a), 0, math.sin(a)), 2.3 if i % 4 == 0 else 1.75, .62, 'amb', sides=4, neck=.5, spin=.78)
    m.on(n0, 'Turn'); floor(m)

@K.prop
def ob_ammo_geode(m):
    # половинка каменного яйца, внутри кольца агата и друза
    n = 12; r = np.random.default_rng(3); k = [1 + .07 * r.uniform(-1, 1) for _ in range(n)]; R = lambda q, z: [A(q * k[j] * math.cos(TAU * j / n), q * k[j] * math.sin(TAU * j / n), z) for j in range(n)]
    L = [(.0, 0), (.42, .02), (.72, .28), (.86, .62), (.82, .98), (.7, 1.0), (.6, .98), (.5, .8), (0, .62)]; C = ['RockD', 'RockD', 'Rock', 'RockL', 'White', 'Pink', 'PinkM', 'PinkD']
    for i, c in enumerate(C):
        a, b = R(*L[i]), R(*L[i + 1])
        for j in range(n):
            q = (j + 1) % n; mid = (a[j] + b[q]) / 2; out = A(mid[0], mid[1], (mid[2] - .6) * 1.2) if i < 4 else A(-mid[0], -mid[1], 1.5); col = c if i > 3 else 'RockD' if i < 1 or (i < 3 and j % 5 == 2) else 'RockL' if i == 3 or j % 5 == 0 else 'Rock'
            for P in ((a[j], a[q], b[q]), (a[j], b[q], b[j])):
                if np.linalg.norm(np.cross(P[1] - P[0], P[2] - P[0])) > 1e-5: W.tri(m, col, P, out, 'shell')
    gem(m, (0, 0, .55), (.05, .02, 1), 1.12, .24, 'glow', neck=.6, spin=.3)
    for i in range(7): a = TAU * i / 7 + .3; gem(m, (.28 * math.cos(a), .28 * math.sin(a), .6), (.5 * math.cos(a), .5 * math.sin(a), 1), (.72, .56, .8)[i % 3], .15, ('teal', 'pink', 'teal')[i % 3], sides=5, spin=i)
    m.turn(0, (-32, 0, 20)); lo = min(t[1][:, 2].min() for t in m.t); m.turn(0, at=(0, 0, -lo))
K.done()
