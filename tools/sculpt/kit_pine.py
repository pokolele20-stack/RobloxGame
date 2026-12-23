"""Мир «лес»: 12 предметов одного набора. Замысел: старый великаний бор на закате лета. Рыжие гнутые стволы, тёмная сине-зелёная хвоя облаками, лаймовый верх крон и мох, красные мухоморы, тёплые фонари.
Земля ярко-зелёная, поэтому кроны темнее и холоднее земли, а стволы оранжевые: силуэт держится на них. Кроны собраны из ярусов-звёзд (layer), края растрёпаны и свисают.
a сосна на ветру: ствол дугой, крона пятью облаками в одну сторону; b папоротник: широкие зубчатые листья и два побега-улитки; c замшелый валун с шапкой и лесенкой мухоморов;
side вал: стриженые кусты в две краски на травяном откосе, под ними мухомор; bit1 колокольчики; bit2 мухоморчики; o1 пень с корнями, в дупле светятся глаза; o2 берёзовый бурелом: белый с чёрными полосами, один ствол стоймя; r толстый чурбак, катится торцом к игроку, на торце кольца;
s улей-качели: соломенные кольца, мёд течёт, вокруг пчёлы, наверху петля; gate две сосны сплелись аркой, в середине резной олень с двумя лицами, рога-ветви; big дерево-исполин с домиками, лестницей вокруг ствола и огнями."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('pine', {'Pine': '#1E7F5A', 'PineD': '#0E4748', 'PineL': '#46A84A', 'Lime': '#BCE64A', 'Moss': '#86C93A', 'Bark': '#C4652F', 'BarkD': '#74382B', 'BarkL': '#EE9A52', 'Wood': '#F0BE7C', 'Wood2': '#C98343', 'Rock': '#8390AE', 'RockD': '#515C80',
    'Cap': '#F2453F', 'Cap2': '#B4263F', 'Cream': '#FFF4DC', 'Birch': '#F3EFE9', 'Coal': '#352D40', 'Honey': '#FFB422', 'Honey2': '#DE7414', 'Vio': '#7A5AF0', 'VioL': '#B8A0FF', 'Rope': '#E9D09A', 'Glow': '#FFE27A', 'GlowG': '#7DFFB8'})

def tri(m, c, P, out, group='leaf'):
    P = np.array(P, float); P = P[[0, 2, 1]] if np.cross(P[1] - P[0], P[2] - P[0]) @ A(*out) < 0 else P; m.t.append([c, P, [{'Body': 1.0}] * 3, group])

def recol(m, n0, f):
    """Перекрашивает грани после n0: f(центр, нормаль, цвет) -> цвет."""
    for t in m.t[n0:]: P = t[1]; t[0] = f(P.mean(0), unit(np.cross(P[1] - P[0], P[2] - P[0])), t[0])

def spline(P):
    """Плавная ломаная через точки: at(s), s от 0 до 1."""
    P = [A(*p) for p in P]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; N = len(P) - 1
    def at(s):
        i = min(int(s * N), N - 1); t = s * N - i; a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def steps(V): return lambda s: float(np.interp(s, np.linspace(0, 1, len(V)), V))

def ground(m, z=0.0):
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)

def layer(m, at, rx, ry, h, n=7, seed=0, droop=.3, cols=('Pine', 'PineL'), low='PineD', tilt=(0, 0), mid=.66):
    """Ярус кроны: звезда из n свисающих лап, над ней купол другого цвета, снизу тень (low=None: низ закрыт соседним ярусом и не лепится)."""
    rnd = np.random.default_rng(seed + 3); R = rotm(tilt[0], tilt[1], 0); o = A(*at); ph = rnd.uniform(0, 6.28); k = [(1 + .15 * rnd.uniform(-1, 1)) if j % 2 else .7 for j in range(2 * n)]; an = [ph + math.pi * (j + .25 * rnd.uniform(-1, 1)) / n for j in range(2 * n)]
    a = [o + R @ A(rx * q * math.cos(t), ry * q * math.sin(t), -droop * h * (1 if j % 2 else -.35)) for j, (q, t) in enumerate(zip(k, an))]; b = [o + R @ A(rx * mid * (1.04 if j % 2 else .84) * math.cos(t), ry * mid * (1.04 if j % 2 else .84) * math.sin(t), h * (.5 if j % 2 else .64)) for j, t in enumerate(an)]
    m.loft([a, b, [o + R @ A(rnd.uniform(-.1, .1) * rx, rnd.uniform(-.1, .1) * ry, h)]], list(cols), [{'Body': 1.0}] * 3, 'leaf%d' % seed, mirror=False)
    if low is None: del m.t[-2 * n:]
    else:
        for t in m.t[-2 * n:]: t[0] = low; t[1][0] = t[1][0] + R @ A(0, 0, h * .15)

def cloud(m, at, rx, ry, h, n=7, seed=0, tilt=(0, 0), k=3):
    """Облако хвои: k ярусов, снизу тёмный, сверху лаймовый, каждый меньше и сдвинут; верх пологий, не колпаком."""
    R = rotm(tilt[0], tilt[1], 0); Q = ((0, 1, .6, ('Pine', 'Pine')), (.34, .8, .52, ('PineL', 'PineL')), (.66, .56, .38, ('Lime', 'Lime'))) if k > 2 else ((0, 1, .7, ('Pine', 'PineL')), (.42, .68, .56, ('PineL', 'Lime')))
    for i, (z, q, t, c) in enumerate(Q): layer(m, A(*at) + R @ A(.05 * rx * i, 0, h * z), rx * q, ry * q, h * t, max(5, n - i), seed + 20 * i, .42 if i < 2 else .3, c, 'PineD' if i == 0 else None, tilt, .72)

def disc(m, at, n, r0, r1, h, col, sides=8, sy=1.0):
    """Выпуклый кружок без задней стенки: глаз, крапина, торец. sy сплющивает по высоте."""
    o, d = A(*at), unit(A(*n)); x = unit(np.cross((0, 0, 1) if abs(d[2]) < .95 else (0, 1, 0), d)); u = np.cross(d, x); R = lambda r, k: [o + d * k + (x * math.cos(2 * math.pi * j / sides) + u * math.sin(2 * math.pi * j / sides) * sy) * r for j in range(sides)]; a, b = R(r0, 0), R(r1, h)
    for j in range(sides): k = (j + 1) % sides; c = a[j] - o + d * .01; tri(m, col, (a[j], a[k], b[k]), c, 'disc'); tri(m, col, (a[j], b[k], b[j]), c, 'disc'); (tri(m, col, (b[0], b[j], b[k]), d, 'disc') if 0 < j < sides - 1 else None)

def shroom(m, at, h, r, tilt=(0, 0), sides=8, dots=5, lo=False):
    """Мухомор: толстая ножка, шляпка колоколом, крапины. lo: дешёвый, для мелочи."""
    n0 = len(m.t); m.lathe([(r * .5, 0), (r * .32, h * .6), (r * .36, h)] if not lo else [(r * .5, 0), (r * .34, h)], ['Cream'], sides=5); del m.t[-10:]
    m.lathe([(r * .35, h), (r, h - r * .14), (r * .92, h + r * .28), (r * .55, h + r * .66), (0, h + r * .8)] if not lo else [(r * .4, h), (r, h - r * .1), (r * .72, h + r * .5), (0, h + r * .76)], ['Wood', 'Cap2', 'Cap', 'Cap'] if not lo else ['Wood', 'Cap', 'Cap'], sides=sides, wob=.03)
    for i in range(dots): a = 2.4 * i + .5; e, z, u = (0, .7, 1) if i == 0 else (.68, .47, .7) if i % 2 else (.9, .08, .15); e, z = (e, z) if not lo or i == 0 else (.8, .14); disc(m, (r * e * math.cos(a), r * e * math.sin(a), h + z * r), (math.cos(a) * (1 - u), math.sin(a) * (1 - u), u), r * .24, r * .16, r * .1, 'Cream', 5 if not lo else 4)
    m.turn(n0, (*tilt, 0), at)

def root(m, p, yaw, l, w, h, col='Bark', dz=0.0):
    a = math.radians(yaw); d = A(math.cos(a), math.sin(a), 0); p = A(*p); m.lock([p + A(0, 0, h), p + d * l * .45 + A(0, 0, h * .5), p + d * l + A(0, 0, dz)], w, w * .95, (0, 0, 1), [col], 'Body', 'root', n=3, sides=5, w0=1, peak=.05, mirror=False)

def grass(m, at, n, l, w, col=('Leaf',), seed=0):
    rnd = np.random.default_rng(seed)
    for i in range(n): a = 2 * math.pi * i / n + rnd.uniform(-.3, .3); d = A(math.cos(a), math.sin(a), 0); p = A(*at); q = l * rnd.uniform(.75, 1.15); m.lock([p, p + d * q * .3 + A(0, 0, q * .7), p + d * q * .75 + A(0, 0, q * .75)], w, max(.2, w * .4), tuple(d), [col[i % len(col)]], 'Body', 'grass', n=2, sides=3, w0=.8, mirror=False); del m.t[-3:]

def lamp(m, at, k=1.0, rope=0.0):
    """Фонарь на верёвке: свет, крышка, донце."""
    x, y, z = at; m.lathe([(0, -1.2 * k), (.85 * k, -.7 * k), (.9 * k, 0), (.75 * k, .65 * k), (1.3 * k, .7 * k), (0, 1.6 * k)], ['BarkD', 'Glow', 'Glow', 'BarkD', 'Cap2'], at, sides=6)
    if rope: m.cyl((x, y, z + 1.3 * k), (x, y, z + rope), .16 * k, .16 * k, 'Rope', 3); del m.t[-6:]

@K.prop(nodes={'Sway': (0, .3, 10.6)})
def pine_a(m):
    T = spline([(-1.8, 0, -.6), (.6, 0, 5), (.0, .3, 10.6), (2.2, 0, 16), (5.6, 0, 20.4)]); m.pipe(T, steps([2.6, 1.8, 1.5, 1.15, .6]), ['BarkD', 'Bark', 'BarkL'], 'Body', 'trunk', n=8, sides=7, border=(.25, .62), zig=.5, tip=False); n0 = len(m.t)
    for s, e, r in ((.5, (-6.0, 1.2, 15.6), .8), (.64, (9.6, -2.4, 14.2), .75), (.76, (1.4, 4.8, 18.4), .55), (.36, (-3.8, -3.6, 10.6), .6)): p = T(s); m.lock([p, (p + A(*e)) / 2 + A(0, 0, -.9), e], r, r, (0, .2, 1), ['Bark'], 'Body', 'trunk', n=2, w0=1, peak=.05, sides=5, mirror=False); del m.t[-5:]
    for i, (at, rx, ry, h, n, t, k) in enumerate((((5.4, 0, 19.6), 8.4, 7.4, 6.2, 8, (0, 9), 3), ((-6.0, 1.2, 15.0), 5.4, 4.8, 3.6, 7, (0, -8), 2), ((10.0, -2.6, 13.8), 4.9, 4.4, 3.2, 7, (4, 14), 2), ((1.0, 5.2, 17.6), 4.6, 4.2, 3.0, 6, (-10, 0), 2), ((-4.0, -3.8, 10.2), 3.5, 3.2, 2.5, 6, (8, -8), 2))): cloud(m, at, rx, ry, h, n, i, t, k)
    m.on(n0)
    for yaw, l in ((10, 4.6), (85, 3.6), (165, 4.6), (235, 3.8), (305, 4.4)): root(m, (-1.5, 0, 0), yaw, l, 1.2, 2.2, 'BarkD'); del m.t[-5:]
    m.stone((2.8, -2.6, .3), (2.2, 1.7, 1.7), 'Rock', 5, 12, flat=-.2, top='Moss', topn=.4); ground(m)

@K.prop(nodes={'Sway': (0, 0, .8)})
def pine_b(m):
    def frond(yaw, l, h, w, z0=.4, k=6, light=0):
        """Лист папоротника: одна широкая гнутая пластина с крупными зубцами вперёд, жилка выше краёв, к концу светлеет."""
        a = math.radians(yaw); d, x = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0); N = 2 * k; q = lambda t: d * l * (1.2 * t - .2 * t * t) + A(0, 0, z0 + h * (2.3 * t - 1.75 * t * t)); T = np.linspace(.08, 1, N + 1); M = [q(t) for t in T[:-1]] + [q(1.09)]
        W = [.3] + [w * float(np.interp(t, (0, .34, 1), (.45, 1, .22))) * (1.12 if i % 2 else .62) for i, t in enumerate(T)][1:-1] + [0]; E = {s: [q(min(1, t + (.05 * (1 - .6 * t) if i % 2 else -.015))) + x * s * W[i] - A(0, 0, .5 * W[i]) for i, t in enumerate(T)] for s in (1, -1)}
        for s in (1, -1): m.net([E[1], M] if s > 0 else [M, E[-1]], lambda i, j, *_: 'Lime' if j > N - 4 - 2 * light else 'PineL' if s > 0 or j > N - 7 else 'Pine', 'fr')
        m.net([E[-1], E[1]], 'PineD', 'frb')
    for i, (yaw, l, h, w) in enumerate(((20, 10.6, 9.5, 2.7), (92, 10.2, 10.6, 2.6), (165, 10.8, 9.0, 2.8), (235, 10.4, 10.2, 2.7), (305, 10.8, 8.6, 2.8))): frond(yaw, l, h, w, light=i % 2)
    for i, (yaw, l, h, w) in enumerate(((58, 6.6, 14.6, 2.1), (190, 6.8, 13.6, 2.2), (285, 6.4, 15.0, 2.1))): frond(yaw, l, h, w, 1.0, 5, 1)
    for x, y, h, r, sg, bx in ((-1.4, -2.6, 8.6, 2.0, -1, -1.4), (1.2, 1.6, 12.6, 2.3, 1, 1.6)):
        def P(s, x=x, y=y, h=h, r=r, sg=sg, bx=bx):
            if s < .4: u = s / .4; return A(x + bx * u * u, y, h * u)
            u = (s - .4) / .6; q = r * (1 - .8 * u); return A(x + bx + sg * (r - q * math.cos(8.4 * u)), y, h + q * math.sin(8.4 * u))
        m.pipe(P, lambda s: .5 + .36 * math.exp(-((s - .52) / .2) ** 2) - .16 * s, ['PineL', 'Lime'], 'Body', 'curl', n=12, sides=5, border=(.42,), tip=False)
    m.on(0); m.puff((0, 0, -.2), (3.4, 3.2, 1.6), ['Moss'], 8, low=.1, n=2, wob=.08); ground(m)

@K.prop
def pine_c(m):
    rk = lambda c, n: 'RockD' if n[0] < -.3 or n[2] < -.3 else 'Rock'
    m.stone((.2, 0, 0), (6.0, 5.2, 1.6), 'PineL', 6, 14, flat=-.05, top='Moss', topn=.6); m.stone((0, 0, 3.4), (5.0, 4.2, 5.2), rk, 21, 22, (0, 8, 0), flat=-.62, top='Moss', topn=.55); m.stone((1.6, .3, 8.6), (3.9, 3.4, 2.5), rk, 8, 20, (0, 14, 20), flat=-.6, top='Moss', topn=.35); m.stone((-4.4, -1.6, 1.2), (2.4, 2.1, 2.0), rk, 4, 16, flat=-.5, top='Moss', topn=.45)
    for x, y, z, l, w, o in ((-1.2, -3.4, 7.2, 3.2, 1.1, (0, -1)), (3.2, -3.0, 7.8, 2.6, 1.0, (.3, -1)), (1.0, 3.6, 7.8, 3.4, 1.2, (0, 1)), (-2.8, 2.6, 6.8, 2.6, 1.0, (-.5, 1)), (5.2, .4, 8.0, 3.4, 1.0, (1, 0)), (4.2, 2.4, 7.6, 2.2, .9, (1, .6))): d = A(*o, 0); m.lock([A(x, y, z + .8) - d * 1.2, A(x, y, z + .5) + d * .5, A(x, y, z - l) + d * .1], w, .4, tuple(d), ['Moss'], 'Body', 'moss', n=2, w0=.9, mirror=False)
    shroom(m, (2.2, .4, 10.0), 1.6, 2.1, (4, 12)); shroom(m, (-2.9, -1.4, 6.0), 2.2, 1.9, (10, -16)); shroom(m, (-5.2, -2.6, 2.2), 1.7, 1.5, (12, -10), dots=3); shroom(m, (4.6, 2.6, 0), 2.6, 1.8, (-8, 14), dots=4)
    grass(m, (4.4, -2.8, 0), 6, 2.8, .5, ('PineL', 'Lime')); ground(m); m.turn(0, k=.9)

def hedge(m, bushes, cap):
    """Живая изгородь на моховой гряде: каждый куст это три яруса листвы, верхний нависает над нижним рваным краем, снизу темно, сверху светло. cap: где мухомор."""
    m.bank((-10.3, 10.3), [(-4.5, 0), (-4.0, 1.9), (-.6, 2.9), (4.5, 0)], (1.05,), ['Moss', 'Moss', 'PineL'], .8)
    for i, (x, y, z, rx, ry, h, light) in enumerate(bushes):
        n0 = len(m.t)
        for q, (rows, c) in enumerate(zip((((.93, .06, .12, -.1), (.66, .52)), ((.86, .4, .16, -.11), (.42, .82)), ((.6, .7, .14, -.1), (0, 1))), ('Pine', 'PineL', 'Lime') if light else ('PineD', 'Pine', 'PineL'))): m.turned(rows, [c], 10, 'leaf' + c, spin=q % 2 + .3 * i)
        m.turn(n0, (4, -6, 0)); m.t[n0:] = [[t[0], t[1] * A(rx, ry, h) + A(x, y, z), *t[2:]] for t in m.t[n0:]]
    shroom(m, cap, 1.9, 1.5, (6, -6), 6, 4, True)

@K.prop
def pine_side(m):
    hedge(m, ((-.4, -6.6, 1.5, 3.9, 4.1, 5.0, 1), (.5, .6, 1.5, 4.0, 4.1, 5.6, 0), (-.6, 7.1, 1.6, 3.6, 3.5, 4.3, 1)), (-3.3, -3.2, 1.6)); m.stone((-3.4, 4.4, 1.1), (1.3, 1.5, 1.4), 'Rock', 2, 10, flat=-.5, top='Moss', topn=.5); ground(m)

@K.prop
def pine_side2(m):
    # здесь кусты расступились, между ними замшелый валун
    hedge(m, ((.2, -5.4, 1.5, 4.1, 4.4, 5.4, 0), (-.5, 6.9, 1.6, 3.7, 3.7, 4.6, 0)), (-3.0, 3.0, 1.6)); m.stone((-.2, 1.2, 1.6), (2.9, 2.6, 3.0), 'Rock', 4, 14, flat=-.4, top='Moss', topn=.5); ground(m)

@K.prop
def pine_bit1(m):
    for yaw, l, w in ((40, 1.9, .55), (165, 2.0, .6), (290, 1.8, .55)): m.leaf((0, 0, .1), yaw, l, w, .8, ('Lime', 'PineL', 'Pine'), .7); del m.t[-5:]     # испод лежит на земле
    for x, y, h, c in ((.6, .4, 2.6, 'Vio'), (-.85, .3, 2.1, 'VioL'), (.0, -.9, 1.7, 'Vio')): m.cyl((x * .2, y * .2, 0), (x, y, h), .19, .15, 'PineL', 3); del m.t[-8:-6]; n0 = len(m.t); m.turned([(0, -.4), (.88, -.74), (.58, -.46), (.4, .22), (0, .4)], ('Cream', {'Vio': 'VioL', 'VioL': 'Vio'}[c], c, 'PineL'), 5); m.turn(n0, (-20 * y, 22 * x, 0), (x, y, h - .1))
    ground(m)

@K.prop
def pine_bit2(m):
    def toad(at, h, r, tilt, n, dots):
        n0 = len(m.t); m.turned([(r * .34, 0), (r * .27, h)], ['Cream'], 4); m.turned([(r * .25, h), (r, h - r * .14)], ['Wood'], n, 'gill'); m.turned([(r, h - r * .14), (r * .84, h + r * .4), (r * .42, h + r * .74), (0, h + r * .82)][:4 if dots else 3] if dots else [(r, h - r * .14), (r * .74, h + r * .5), (0, h + r * .78)], ['Cap'], n)
        for a, e in ((.4, .72), (2.5, .78), (4.6, .7), (0, 0))[:dots]: z = h + r * float(np.interp(e, (0, .42, .84), (.8, .72, .38))); d = unit(A(e * math.cos(a), e * math.sin(a), .45 + (e == 0))); p = A(r * e * math.cos(a), r * e * math.sin(a), z); x = unit(np.cross(d, (0, 1, .1))); u = np.cross(d, x); m.net([[p + (x * math.cos(t) - u * math.sin(t)) * r * .22 for t in 1.2566 * np.arange(5)], [p + d * r * .12] * 5], 'Cream', 'round', loop=True)
        m.turn(n0, (*tilt, 0), at)
    toad((.25, 0, 0), 1.55, 1.4, (6, 8), 8, 4); toad((-1.3, -.8, 0), .85, .95, (10, -16), 6, 0); m.leaf((.5, .8, 0), 60, 1.7, .5, .9, ('Lime', 'PineL', 'Pine'), .7); ground(m)

@K.prop
def pine_o1(m):
    # ствол с рёбрами коры, верх разорван: сзади-справа высокий обломок
    n = 12; rnd = np.random.default_rng(3); ph = [2 * math.pi * j / n for j in range(n)]; q = [1.08 if j % 2 else .9 for j in range(n)]; top = [7.0 + 1.6 * math.cos(t - .7) + (.9 if j % 2 else -.3) + (1.6 if j in (1, 2) else 0) for j, t in enumerate(ph)]
    ring = lambda r, z: [A(r * q[j] * math.cos(t), r * q[j] * math.sin(t) * .92, z if not hasattr(z, '__len__') else z[j]) for j, t in enumerate(ph)]
    m.loft([ring(4.9, 0), ring(3.9, 2.0), ring(3.5, 5.0), ring(3.8, top), ring(3.0, [z - .7 for z in top]), ring(2.7, 6.0)], ['BarkD', 'Bark', 'Bark', 'Wood2', 'Wood'], [{'Body': 1.0}] * 6, 'stump', mirror=False)
    for t in m.t[-2 * n:-n]: t[0] = 'BarkD'
    for r, c, z in ((2.75, 'Wood2', 6.05), (2.1, 'Wood', 6.2), (1.4, 'Wood2', 6.35), (.75, 'Wood', 6.5)): disc(m, (0, 0, z), (0, 0, 1), r, r * .92, .16, c, 8)
    for yaw, l, w, h in ((8, 5.6, 1.5, 2.8), (52, 4.6, 1.2, 2.2), (128, 4.8, 1.3, 2.4), (172, 5.6, 1.5, 2.8), (222, 4.7, 1.2, 2.2), (318, 4.7, 1.3, 2.4)): root(m, (2.3 * math.cos(math.radians(yaw)), 1.7 * math.sin(math.radians(yaw)), 0), yaw, l - 2.0, w, h); del m.t[-5:]
    for sy in (1, -1):     # дупло с двумя глазами на каждой стороне
        disc(m, (0, sy * 3.05, 3.7), (0, sy, .06), 2.15, 1.75, .55, 'Wood2', 9, 1.0); disc(m, (0, sy * 3.5, 3.7), (0, sy, .06), 1.7, 1.6, .16, 'Coal', 9, 1.0)
        for v in (1, -1): m.badge('Glow', [[(v * .62, .5), (v * .6, -.1), (v * .1, -.42), (-v * .62, -.3)]], (-sy * v * .78, sy * 3.72, 3.8), (0, sy, 0), thick=.3, bone='Body')
    for x, y, z, r in ((3.2, -1.6, 5.0, 1.5), (3.7, -.6, 3.4, 1.15), (-3.3, 1.5, 5.4, 1.5), (-3.7, .5, 3.8, 1.1)): o = unit(A(x, y, 0)); n0 = len(m.t); m.lathe([(r, 0), (r * .95, r * .28), (r * .3, r * .5)], ['GlowG', 'Cap'], tuple(A(x, y, z) + o * .2), sides=6)
    shroom(m, (-3.9, -2.9, 0), 2.4, 1.7, (8, -12), 7, dots=3); m.stone((2.6, 2.2, 8.4), (1.7, 1.5, .7), 'Moss', 5, 12, flat=-.4, top='Lime', topn=.6); ground(m); m.turn(0, k=.93)

@K.prop
def pine_o2(m):
    def log(a, b, r, bands, sd, jag=True, sd2=6):
        """Берёзовый ствол: белый, чёрные полосы разной ширины, рваный конец щепой."""
        T = spline([a, (A(*a) + A(*b)) / 2 + A(.15 * sd % .4, .1, 0), b]); s = [0]; [s.extend((c - .022, c + .028)) for c in bands]; s.append(1); d = unit(A(*b) - A(*a)); x = unit(np.cross(d, A(.2, 1, .1))); u = np.cross(d, x); rnd = np.random.default_rng(sd)
        m.loft([[T(t) + (x * math.cos(2 * math.pi * j / sd2) + u * math.sin(2 * math.pi * j / sd2)) * r * (1.05 - .1 * t) + d * .3 * rnd.uniform(-1, 1) * (0 < t < 1) for j in range(sd2)] for t in s], [('Birch', 'Coal')[i % 2] for i in range(len(s) - 1)], [{'Body': 1.0}] * len(s), 'log%d' % sd, mirror=False)
        for t in m.t[-2 * sd2:]: t[0] = 'Honey'
        if jag:
            for j in range(5): t = 2 * math.pi * j / 5 + sd; p = T(1) + (x * math.cos(t) + u * math.sin(t)) * r * .62 - d * .4; m.lock([p, p + d * .8, p + d * (1.5 + 1.3 * (j % 2))], r * .4, r * .3, tuple(x * math.cos(t) + u * math.sin(t)), ['Wood' if j % 2 else 'Honey2'], 'Body', 'chip', n=2, w0=.9, mirror=False); del m.t[-4:]
        else:
            for k, c in ((.74, 'Honey2'), (.4, 'Cream')): disc(m, tuple(T(1) + d * .06), tuple(d), r * k, r * k * .92, .12 + .1 * (1 - k), c, 7)
    log((-1.2, .4, -.5), (.3, .3, 8.8), 2.5, (.22, .4, .6, .8), 1, sd2=8); log((-5.3, -2.0, 1.75), (5.2, -2.7, 1.8), 1.8, (.18, .4, .6, .82), 2, False, 7); log((4.9, 2.0, -.3), (-3.8, 2.3, 7.4), 1.6, (.24, .5, .74), 3, sd2=7)
    for x, y, z, r in ((1.7, -1.4, 6.6, 1.4), (2.0, -.9, 4.9, 1.15), (-2.9, 1.4, 4.4, 1.2)): m.lathe([(r, 0), (r * .95, r * .3), (r * .3, r * .55)], ['GlowG', 'Cap'], (x, y, z), sides=6)
    m.stone((-1.6, -2.6, 3.4), (1.9, 1.5, .5), 'Moss', 5, 12, flat=-.5, top='Lime', topn=.7); grass(m, (3.4, -4.0, 0), 4, 2.4, .5, ('PineL', 'Lime')); m.turn(0, at=(0, .5, 0), k=.91); ground(m)

@K.prop
def pine_r(m):
    n = 16; q = [1.0 if j % 2 else .9 for j in range(n)]; ring = lambda r, y, k=1.0: [A(r * (1 + (q[j] - 1) * k) * math.cos(2 * math.pi * j / n), y, 5 + r * (1 + (q[j] - 1) * k) * math.sin(2 * math.pi * j / n)) for j in range(n)]
    m.loft([ring(4.45, -4.6), ring(5, -3.9), ring(4.75, 0), ring(5, 3.9), ring(4.45, 4.6)], ['Bark', 'BarkD', 'BarkD', 'Bark'], [{'Body': 1.0}] * 5, 'log', mirror=False)
    for t in m.t[-2 * n:]: t[0] = 'BarkL'
    for t in m.t[2 * n:-4 * n]: c = t[1].mean(0) - A(0, 0, 5); t[0] = 'Bark' if int((math.atan2(c[2], c[0]) / math.pi + 1) * n / 2) % 4 == 1 else 'BarkD'
    for sy in (1, -1):     # торец: годовые кольца, светлая сердцевина, трещина, красная метка лесника
        for i, (r, c) in enumerate(((3.95, 'Wood'), (3.15, 'Wood2'), (2.45, 'Wood'), (1.65, 'Wood2'), (.95, 'Wood'))): disc(m, (.15 * i, sy * (4.6 + .13 * i), 5 + .1 * i), (0, sy, 0), r, r * .95, .15, c, 11 - i)
        m.badge('BarkD', [[(.5, .1), (3.3, -.55), (3.3, .5)], [(-.3, .3), (-2.5, 1.7), (-2.0, 2.3)]], (0, sy * 5.05, 5), (0, sy, 0), thick=.3, bone='Body')
        for a in (100, 220, 340): a = math.radians(a) * sy; c, s = math.cos(a), math.sin(a); m.badge('Cap', [[(2.7 * c - .55 * s, 2.7 * s + .55 * c), (2.7 * c + .55 * s, 2.7 * s - .55 * c), (3.8 * c + .8 * s, 3.8 * s - .8 * c), (3.8 * c - .8 * s, 3.8 * s + .8 * c)]], (0, sy * 4.95, 5), (0, sy, 0), thick=.24, bone='Body')
    for a, y, l in ((40, -1.2, .85), (165, 1.6, .8), (285, .2, .85)): a = math.radians(a); d = A(math.cos(a), .25, math.sin(a)); p = A(4.4 * math.cos(a), y, 5 + 4.4 * math.sin(a)); m.cyl(p, p + d * l, 1.1, .85, 'Bark', 6); disc(m, tuple(p + d * l), tuple(d), .6, .55, .06, 'Wood', 6)
    for a, y, s in ((80, 1.4, 1), (215, -1.6, 2), (330, 2.0, 3)): a = math.radians(a); m.stone((4.7 * math.cos(a), y, 5 + 4.7 * math.sin(a)), (1.6, 1.9, .5), 'Moss', s, 12, (0, 90 - math.degrees(a), 0), flat=-.5)
    m.turn(0, k=.98, about=(0, 0, 5))

@K.prop
def pine_s(m):
    R = [(1.6, 0), (3.1, .5), (3.0, 1.5), (4.1, 2.0), (3.9, 3.2), (4.6, 3.8), (4.3, 5.0), (4.45, 5.6), (3.8, 6.8), (3.7, 7.4), (2.3, 8.8), (.6, 10.0)]; m.lathe(R, ['Honey2', 'Honey'] * 6, sides=9)
    [(disc(m, (0, s * 3.9, 4.5), (0, s, .05), 1.8, 1.5, .85, 'Honey2', 7), disc(m, (0, s * 4.65, 4.5), (0, s, .05), 1.3, 1.2, .2, 'Coal', 7)) for s in (1, -1)]
    for a, z, l, w in ((-1.95, 3.1, 2.3, .62), (-1.2, 3.1, 3.0, .7), (.5, 3.6, 2.4, .6), (1.3, 3.1, 2.6, .66), (2.7, 3.6, 2.8, .62)): c, s = math.cos(a), math.sin(a); m.lock([(3.9 * c, 3.9 * s, z + 1.7), (4.7 * c, 4.7 * s, z + .4), (4.1 * c, 4.1 * s, z - l)], w * 1.25, w * .8, (c, s, 0), ['Glow'], 'Body', 'honey', n=3, w0=.7, peak=.7, mirror=False); del m.t[-4:]
    # листья-шапка и петля верёвки
    layer(m, (0, 0, 8.5), 3.6, 3.6, 1.7, 6, 4, .5, ('PineL', 'Lime'), 'Pine'); m.cyl((0, 0, 9.6), (0, 0, 10.9), .7, .55, 'Rope', 6)
    m.pipe(lambda s: A(1.05 * math.sin(6.283 * s), 0, 11.7 - 1.1 * math.cos(6.283 * s)), lambda s: .4, ['Rope'], 'Body', 'rope', n=6, sides=4, tip=False); del m.t[-8:]
    for (x, y, z), yaw in (((4.9, -2.8, 6.8), 30), ((-5.0, -1.8, 2.4), 200), ((-3.4, 3.8, 7.2), 120)):
        n0 = len(m.t); m.lathe([(0, -1.4), (.62, -.85), (.86, -.3), (.86, .25), (.6, .8), (0, 1.2)], ['Coal', 'Honey', 'Coal', 'Honey', 'Coal'], rot=(90, 0, 0), sides=5)
        for s in (1, -1): m.lock([(s * .2, -.1, .5), (s * .8, .2, 1.2), (s * 1.3, .5, 1.5)], .6, .2, (0, -.5, 1), ['Cream'], 'Body', 'wing', n=2, mirror=False); del m.t[-4:]
        m.turn(n0, (0, 0, yaw), (x, y, z), 1.0)

@K.prop
def pine_gate(m):
    # половина: сосна, крона, корни, олень лицом в -Y; вторая половина поворотом на 180, поэтому стволы переплетаются
    T = spline([(39.6, 0, -1), (40.8, .8, 10), (38.9, -.8, 20.5), (31.6, 0, 30.4), (20, 1.7, 34.4), (8, -2.0, 33), (-4, 2.0, 32.8), (-15, .4, 37.4)]); m.pipe(T, steps([5.4, 4.6, 4.1, 3.6, 3.0, 2.4, 1.8, .6]), ['BarkD', 'Bark', 'BarkL'], 'Body', 'trunk', n=11, sides=7, border=(.17, .52), zig=.9)
    for at, rx, ry, h, n, t in (((36.0, 0, 33.4), 9.0, 9.6, 9.6, 7, (0, 7)), ((25.4, .6, 35.4), 8.4, 8.0, 7.8, 7, (0, -3))): cloud(m, at, rx, ry, h, n, int(at[0]), t, 3)
    for yaw, l in ((20, 4.8), (85, 9.0), (128, 7.5), (232, 7.5), (280, 9.5)): root(m, (39.6, 0, 0), yaw, l, 2.4, 6.4, 'BarkD'); del m.t[-5:]
    rk = lambda c, n: 'RockD' if n[0] < -.3 or n[2] < -.3 else 'Rock'; m.stone((40.8, -7.6, 1.2), (4.0, 3.6, 4.8), rk, 6, 14, flat=-.4, top='Moss', topn=.45); shroom(m, (36.6, -8.6, 0), 5.0, 3.6, (6, -4), 7, 3)
    for i in range(7):     # плющ обвивает ствол
        s = .06 + .062 * i; a = 1.1 + 1.25 * i; p = T(s); r = 5.0 - .22 * i; o = A(math.cos(a), math.sin(a), 0); m.lock([p + o * r * .8 + A(0, 0, 1.6), p + o * (r + 1.1), p + o * (r + .2) - A(0, 0, 3.0)], 1.7, .5, tuple(o), [('PineL', 'Lime')[i % 2]], 'Body', 'ivy', n=2, w0=.7, mirror=False); del m.t[-4:]
    lamp(m, (27.6, 0, 26.9), 2.0, 5.4); lamp(m, (15.6, 0, 26.9), 2.0, 6.4)
    for x, l, y in ((31.8, 2.2, 1.8), (21.6, 4.4, -1.5)): m.lock([(x, y, 32.6), (x + .4, y, 31.4 - l * .4), (x, y, 31 - l)], 1.7, .5, (0, 1, 0), [('PineL', 'Lime')[int(x) % 2]], 'Body', 'vine', n=2, w0=.7, mirror=False); del m.t[-4:]
    # резной олень
    n0 = len(m.t); m.head([(0, [(0, 5.2), (2.7, 4.3), (3.7, 1.0), (2.7, -2.4), (0, -3.2)]), (3.0, [(0, 5.0), (2.5, 4.2), (3.3, 1.4), (2.2, -2.0), (0, -2.8)]), (5.4, [(0, 3.3), (1.5, 2.8), (2.1, .6), (1.5, -2.2), (0, -2.8)]), (8.6, [(0, .6), (1.1, .3), (1.6, -1.2), (1.2, -3.2), (0, -3.6)]), (9.9, [(0, -.1), (.8, -.4), (.95, -1.2), (.5, -1.8), (0, -1.9)])], 'Wood', 'Body', 'stag'); cap = m.t[-8:]; del m.t[-16:-8]
    recol(m, n0, lambda c, n, o: 'Cream' if c[2] < -2.0 and c[1] < -4 else 'Wood' if n[2] > .3 or n[1] < -.8 else 'Bark' if c[1] > -3 else 'Wood2'); [t.__setitem__(0, 'Coal') for t in cap]
    m.badge('Glow', [[(-.85, .3), (-.2, -.42), (.75, -.3), (.35, .35)]], (2.62, -4.2, 2.0), (1, -.72, .25), thick=.34, bone='Body', group='eyes', mirror=True); m.lock([(1.2, -5.6, 3.0), (2.6, -4.4, 3.5), (3.6, -2.6, 3.6)], .5, .4, (0, -.4, 1), ['BarkD'], 'Body', 'stag', n=2, w0=.9)
    m.lock([(2.9, -1.2, 3.6), (5.4, -1.8, 4.6), (7.4, -1.4, 3.6)], 1.15, .5, (0, -1, .3), ['Wood2'], 'Body', 'stag', n=3, w0=.6)
    for i, (a, l) in enumerate(((-128, 3.9), (-90, 3.5), (-52, 3.9), (-22, 6.2), (202, 6.2), (8, 7.4), (172, 7.4))):     # грива из листьев отделяет морду от стволов
        a = math.radians(a); o = A(math.cos(a), 0, math.sin(a)); m.lock([o * 1.8 + A(0, -.9 - .7 * (i < 3), .3), o * l * .75 + A(0, -2.8, .3), o * l + A(0, -1.6, 0)], 1.9, .6, (0, -1, 0), [('Pine', 'Lime', 'Pine', 'PineL', 'PineL', 'Pine', 'Pine')[i]], 'Body', 'ruff', n=2, w0=.8, mirror=False); del m.t[-4:]
    m.badge('GlowG', [[(0, -1.1), (.7, 0), (0, 1.3), (-.7, 0)]], (0, -4.6, 4.3), (0, -.6, 1), up=(0, 1, 0), thick=.5, bone='Body', group='gem')
    for t in m.t[n0:]: t[1] = t[1] * A(1.9, 1.4, 1.75) + A(0, .2, 30.9)
    m.copy(0, (0, 0, 180))
    # рога-ветви общие для обоих лиц
    m.pipe([(2.8, 0, 38.4), (9.0, 0, 40.0), (18.5, 0, 38.4), (15.6, 0, 46)], steps([1.9, 1.7, 1.45, 1.1, .35]), ['Wood', 'Cream'], 'Body', 'antler', n=5, sides=5, border=(.6,), mirror=True)
    for a, b, c, w in (((6.2, 0, 39.2), (5.0, 0, 42.2), (7.0, 0, 45.8), 1.15), ((11.0, 0, 39.8), (9.8, 0, 42.6), (11.4, 0, 46), 1.05), ((15.2, 0, 41.2), (19.0, 0, 41.2), (20.2, 0, 44.6), .95)): m.lock([a, b, c], w, w, (0, 1, 0), ['Cream'], 'Body', 'antler', n=2, sides=5, w0=.95, peak=.1); del m.t[-5:]
    ground(m)

@K.prop
def pine_big(m):
    C = spline([(0, 0, -2), (4, 0, 20), (-3, 3, 44), (3, -2, 68), (0, 0, 90)]); rad = steps([19, 13, 11, 10.4, 7.5]); n = 14
    m.loft([[C(s) + A(math.cos(2 * math.pi * j / n + 1.5 * s), math.sin(2 * math.pi * j / n + 1.5 * s), 0) * rad(s) * (1.09 if j % 2 else .9) for j in range(n)] for s in np.linspace(0, 1, 8)], ['BarkD', 'Bark', 'Bark', 'Bark', 'BarkL', 'BarkL', 'Bark'], [{'Body': 1.0}] * 8, 'trunk', mirror=False)
    for i in range(8): root(m, (9 * math.cos(i * .785 + .3), 9 * math.sin(i * .785 + .3), 0), math.degrees(i * .785 + .3), (27, 21, 30, 22)[i % 4], 6.4, (20, 14, 18, 15)[i % 4], 'BarkD' if i % 2 else 'Bark'); del m.t[-5:]
    cr = (((1, 0, 104), 34, 32, 38, 9, (0, 5), 3), ((-40, 6, 82), 27, 25, 25, 8, (0, -8), 3), ((40, -10, 87), 26, 24, 25, 8, (3, 9), 3), ((13, 36, 86), 25, 23, 23, 7, (-9, 0), 3), ((-10, -37, 80), 25, 22, 22, 7, (9, 0), 3), ((-30, -23, 57), 13, 12, 12, 6, (8, -8), 2), ((32, 21, 57), 14, 13, 13, 6, (-6, 8), 2), ((-24, 26, 100), 20, 19, 19, 7, (-6, -8), 2), ((27, -27, 100), 20, 19, 19, 7, (8, 6), 2))
    for i, (at, rx, ry, h, k, t, q) in enumerate(cr): cloud(m, at, rx, ry, h, k, 31 + i, t, q)
    for i, s in ((0, .92), (1, .74), (2, .8), (3, .78), (4, .72), (5, .56), (6, .58)): e = A(*cr[i][0]) + A(0, 0, 2); p = C(s); w = 4.6 if i < 5 else 2.8; m.lock([p, (p + e) / 2 - A(0, 0, 5), e], w, w, (0, .2, 1), ['Bark'], 'Body', 'limb', n=2, w0=1, peak=.05, sides=6, mirror=False); del m.t[-6:]
    def pane(at, a, w, h, col='Glow'):
        nn = A(math.cos(a), math.sin(a), 0); x = A(-math.sin(a), math.cos(a), 0); o = A(*at)
        for k, c, e in ((1.5, 'BarkD', .1), (1, col, .35)): P = [o + nn * e + x * w * k * u + A(0, 0, h * v * (k if v > .5 else 1)) for u, v in ((-.5, 0), (.5, 0), (.5, .7), (0, 1.1), (-.5, .7))]; [tri(m, c, (P[0], P[i], P[i + 1]), nn, c) for i in (1, 2, 3)]
    def house(at, r, roof, lean):
        """Домик-гриб: помост, круглая изба, крыша колпаком набок, окна вокруг."""
        x, y, z = at; m.lathe([(r * .5, -r * .5), (r * 1.55, 0), (r * 1.5, r * .22)], ['Bark', 'Wood2', 'Wood'], at, sides=8); m.lathe([(r * .9, r * .2), (r * 1.02, r * 1.7)], ['Honey'], at, sides=7); del m.t[-14:]
        G = [[A(x + lean[0] * u ** 2 + q * math.cos(2 * math.pi * j / 8), y + lean[1] * u ** 2 + q * math.sin(2 * math.pi * j / 8), z + r * v) for j in range(8)] for q, v, u in ((r * 1.65, 1.45, 0), (r * 1.2, 2.2, .3), (r * .55, 3.3, .65))] + [[A(x + lean[0], y + lean[1], z + r * 4.4)]]; m.loft(G, roof, [{'Body': 1.0}] * 4, 'roof%d' % int(z), mirror=False)
        for i in range(5): a = 2 * math.pi * (i + .5) / 5; pane((x + r * .96 * math.cos(a), y + r * .96 * math.sin(a), z + r * .55), a, r * .46, r * .75)
    house((15.5, -11, 28), 6.6, ['Cap2', 'Cap', 'Cap'], (3, -3)); house((-18, -3, 46), 6.2, ['Vio', 'Vio', 'VioL'], (-4, 1)); house((12, 14, 56), 5.6, ['Honey2', 'Honey', 'Honey'], (2, 4)); house((40, -14, 62), 4.8, ['Cap2', 'Cap', 'Cap'], (2, -2)); m.cyl((41, -15, 82), (40.4, -14.5, 88), .8, .8, 'Rope', 4)
    for i in range(24): u = i / 23; a = math.radians(-190 + 560 * u); z = 4 + 52 * u; s = (z + 2) / 92; p = C(s); r = rad(s) + 3.4; m.box((p[0] + r * math.cos(a), p[1] + r * math.sin(a), z), (7.4, 4.0, 1.3), ('Wood', 'Wood2')[i % 2], (0, 0, math.degrees(a)), 0)
    for a in (84.5, 264.5): a = math.radians(a); pane((C(.06)[0] + 18.6 * math.cos(a), 18.6 * math.sin(a), 0), a, 8.4, 12)     # двери ровно между корнями
    for i in range(6): s = .26 + .085 * i; a = 2.5 - 1.05 * i; p = C(s) + A(math.cos(a), math.sin(a), 0) * rad(s) * 1.18; m.stone(tuple(p), (6.0 - .4 * i, 6.0 - .4 * i, 2.1), 'Cream', i, 12, flat=-.3, top=('Cap', 'Honey')[i % 2], topn=.2)     # трутовики лесенкой навстречу ступеням
    rnd = np.random.default_rng(5)
    for i in range(15):     # огни под кроной
        k = cr[(1, 2, 3, 4, 0)[i % 5]]; a = 2.4 * i; q = .45 + .3 * rnd.random(); p = A(k[0][0] + k[1] * q * math.cos(a), k[0][1] + k[2] * q * math.sin(a), k[0][2] - 4 - 7 * rnd.random()); c = 'Glow' if i % 3 else 'GlowG'; m.lathe([(0, -3.4), (2.5, 0), (0, 4.2)], [c], tuple(p), sides=5); m.cyl(p + A(0, 0, 4), A(p[0], p[1], k[0][2] + 2), .4, .4, 'Rope', 3); del m.t[-6:]
    rk = lambda c, n: 'RockD' if n[0] < -.3 or n[2] < -.3 else 'Rock'
    for x, y, s, sd in ((31, -20, 9, 1), (-33, 14, 10, 2), (-22, -30, 7, 3), (24, 30, 8, 4)): m.stone((x, y, 1), (s, s * .9, s * 1.05), rk, sd, 14, flat=-.3, top='Moss', topn=.45)
    for x, y, h, r, t in ((-34, -20, 13, 8.5, (6, -8)), (36, 6, 10, 6.5, (0, 10)), (-19, 33, 12, 7.5, (-8, 0)), (19, -34, 8, 5.5, (8, 4))): shroom(m, (x, y, 0), h, r, t, 8, 4)
    ground(m)

@K.prop
def pine_arch(m):
    # перекладина маятника: два наклонных ствола по обочинам, между ними гнутая ветвь на высоте 43, верёвка пчелиного улья привязана в середине
    for sx, sd in ((-1, 0), (1, 1)):
        T = spline([(sx * 44, 0, -1), (sx * 41, 0, 14), (sx * 39.5, sx, 28), (sx * 36, 0, 42), (sx * 37, 0, 52)]); m.pipe(T, steps([4.2, 2.9, 2.5, 2.3, 1.2]), ['BarkD', 'Bark', 'BarkL'], 'Body', 'trunk%d' % sd, n=8, sides=7, border=(.22, .66), zig=.5, tip=False)
        for i, (at, rx, ry, h, n, t, k) in enumerate((((sx * 38, 0, 49), 14, 12, 10, 8, (0, sx * 6), 3), ((sx * 49, -3, 39), 8, 7, 5.4, 7, (3, sx * 12), 2), ((sx * 27, 3, 46), 7.5, 7, 5, 7, (-3, -sx * 6), 2))): cloud(m, at, rx, ry, h, n, 50 + 10 * i + sd, t, k)
        m.lock([T(.6), A(sx * 44, -1.5, 33), A(sx * 49, -3, 40)], 1.5, 1.4, (0, .2, 1), ['Bark'], 'Body', 'limb', n=2, w0=1, peak=.05, sides=5, mirror=False); del m.t[-5:]
        for yaw, l in ((10, 7), (100, 6), (190, 7), (280, 6)): root(m, (sx * 44, 0, 0), yaw, l, 1.9, 3.6, 'BarkD'); del m.t[-5:]
    B = spline([(-37, 0, 38), (-20, .8, 45), (0, 0, 43), (20, -.8, 45.5), (37, 0, 39)]); m.pipe(B, steps([2.2, 1.7, 1.5, 1.7, 2.2]), ['Bark', 'BarkL', 'Bark'], 'Body', 'beam', n=11, sides=6, border=(.3, .7), zig=.4, tip=False)
    m.pipe(lambda s: A(2.1 * math.cos(6.283 * s), .3, 43 + 2.1 * math.sin(6.283 * s)), lambda s: .5, ['Rope'], 'Body', 'knot', n=8, sides=4, tip=False); m.cyl((0, .2, 41.4), (0, 0, 38.6), .45, .45, 'Rope', 4)
    for x, r in ((-27, 4.0), (-11, 6.5), (13, 5.0), (25, 3.4)): lamp(m, (x, 0, 43.6 - r), 1.4); m.cyl((x, 0, 45.2 - r), (x, 0, 44.6), .4, .4, 'Rope', 4)
    ground(m)

K.done()
