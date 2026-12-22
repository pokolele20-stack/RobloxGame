"""Мир «лес»: 12 предметов одного набора. Замысел: старый великаний бор на закате лета. Рыжие гнутые стволы, тёмная сине-зелёная хвоя облаками, лаймовый верх крон и мох, красные мухоморы, тёплые фонари.
Земля ярко-зелёная, поэтому кроны темнее и холоднее земли, а стволы оранжевые: силуэт держится на них. Кроны собраны из ярусов-звёзд (layer), края растрёпаны и свисают.
a сосна на ветру: ствол дугой, крона пятью облаками в одну сторону; b папоротник выше саней с двумя улитками-побегами; c замшелый валун с шапкой и лесенкой мухоморов;
side вал: травяной откос, кусты, валуны; bit1 колокольчики; bit2 мухоморчики; o1 пень с корнями, в дупле светятся глаза; o2 берёзовый бурелом: белый с чёрными полосами, один ствол стоймя; r толстый чурбак, катится торцом к игроку, на торце кольца;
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
    """Ярус кроны: звезда из n свисающих лап, над ней купол другого цвета, снизу тень."""
    rnd = np.random.default_rng(seed + 3); R = rotm(tilt[0], tilt[1], 0); o = A(*at); ph = rnd.uniform(0, 6.28); k = [(1 + .14 * rnd.uniform(-1, 1)) if j % 2 else .72 for j in range(2 * n)]; an = [ph + math.pi * (j + .22 * rnd.uniform(-1, 1)) / n for j in range(2 * n)]
    a = [o + R @ A(rx * q * math.cos(t), ry * q * math.sin(t), -droop * h * (1 if j % 2 else 0)) for j, (q, t) in enumerate(zip(k, an))]; b = [o + R @ A(rx * mid * (.9 + .12 * (j % 2)) * math.cos(t), ry * mid * (.9 + .12 * (j % 2)) * math.sin(t), h * .62) for j, t in enumerate(an)]
    n0 = len(m.t); m.loft([a, b, [o + R @ A(rnd.uniform(-.1, .1) * rx, rnd.uniform(-.1, .1) * ry, h)]], list(cols), [{'Body': 1.0}] * 3, 'leaf%d' % seed, mirror=False)
    for t in m.t[-2 * n:]: t[0] = low; t[1][0] = t[1][0] + R @ A(0, 0, h * .12)

def cloud(m, at, rx, ry, h, n=7, seed=0, tilt=(0, 0), top=.62):
    """Облако хвои: нижний тёмный ярус и верхний светлый."""
    layer(m, at, rx, ry, h, n, seed, .34, ('Pine', 'PineL'), tilt=tilt); o = A(*at) + rotm(tilt[0], tilt[1], 0) @ A(0, 0, h * .55); layer(m, o, rx * top, ry * top, h * .72, max(5, n - 2), seed + 50, .3, ('PineL', 'Lime'), 'Pine', tilt)

def disc(m, at, n, r0, r1, h, col, sides=8, sy=1.0):
    """Выпуклый кружок без задней стенки: глаз, крапина, торец. sy сплющивает по высоте."""
    o, d = A(*at), unit(A(*n)); x = unit(np.cross((0, 0, 1) if abs(d[2]) < .95 else (0, 1, 0), d)); u = np.cross(d, x); R = lambda r, k: [o + d * k + (x * math.cos(2 * math.pi * j / sides) + u * math.sin(2 * math.pi * j / sides) * sy) * r for j in range(sides)]; a, b = R(r0, 0), R(r1, h)
    for j in range(sides): k = (j + 1) % sides; c = a[j] - o + d * .01; tri(m, col, (a[j], a[k], b[k]), c, 'disc'); tri(m, col, (a[j], b[k], b[j]), c, 'disc'); (tri(m, col, (b[0], b[j], b[k]), d, 'disc') if 0 < j < sides - 1 else None)

def shroom(m, at, h, r, tilt=(0, 0), cap=('Cap2', 'Cap', 'Cap'), sides=8, dots=5, bend=0.0, spot='Cream'):
    """Мухомор: толстая ножка, шляпка колоколом, крапины."""
    n0 = len(m.t); m.lathe([(r * .46, 0), (r * .3, h * .45), (r * .34, h)], ['Cream', 'Cream'], sides=6); m.lathe([(r * .35, h - r * .1), (r, h - r * .16), (r * .92, h + r * .26), (r * .55, h + r * .66), (0, h + r * .8)], ['Wood', *cap], sides=sides, wob=.03)
    for i in range(dots): a = 2.4 * i + .5; e = (.95, .6)[i % 2] if i else .15; z = r * (.8 - .62 * e ** 2); disc(m, (r * .84 * e * math.cos(a), r * .84 * e * math.sin(a), h + z - .02 * r), (e * math.cos(a), e * math.sin(a), .75), r * .2, r * .14, r * .09, spot, 5)
    m.turn(n0, (*tilt, 0), at)

def root(m, p, yaw, l, w, h, col='Bark', dz=0.0):
    a = math.radians(yaw); d = A(math.cos(a), math.sin(a), 0); p = A(*p); m.lock([p + A(0, 0, h), p + d * l * .45 + A(0, 0, h * .5), p + d * l + A(0, 0, dz)], w, w * .95, (0, 0, 1), [col], 'Body', 'root', n=3, sides=5, w0=1, peak=.05, mirror=False)

def grass(m, at, n, l, w, col=('Leaf',), seed=0):
    rnd = np.random.default_rng(seed)
    for i in range(n): a = 2 * math.pi * i / n + rnd.uniform(-.3, .3); d = A(math.cos(a), math.sin(a), 0); p = A(*at); q = l * rnd.uniform(.75, 1.15); m.lock([p, p + d * q * .3 + A(0, 0, q * .7), p + d * q * .75 + A(0, 0, q * .75)], w, w * .4, tuple(d), [col[i % len(col)]], 'Body', 'grass', n=2, sides=3, w0=.8, mirror=False)

def lamp(m, at, k=1.0, rope=0.0):
    """Фонарь на верёвке: свет, крышка, донце."""
    x, y, z = at; m.lathe([(0, 1.5 * k), (1.15 * k, .75 * k), (.9 * k, .6 * k)], ['BarkD'], at, sides=6); m.lathe([(.6 * k, -.7 * k), (.85 * k, 0), (.7 * k, .65 * k)], ['Glow'], at, sides=6); m.lathe([(.5 * k, -1.05 * k), (.8 * k, -.65 * k)], ['BarkD'], at, sides=6)
    if rope: m.cyl((x, y, z + 1.3 * k), (x, y, z + rope), .16 * k, .16 * k, 'Rope', 4)

@K.prop
def pine_a(m):
    T = spline([(-1.6, 0, -.6), (.6, 0, 5), (.2, .3, 11), (2.4, 0, 16.4), (5.8, 0, 20.6)]); m.pipe(T, steps([2.5, 1.7, 1.4, 1.1, .6]), ['BarkD', 'Bark', 'BarkL'], 'Body', 'trunk', n=8, sides=7, border=(.25, .62), zig=.5, tip=False)
    for s, e, r in ((.52, (-5.4, 1.2, 16.4), .75), (.66, (9.4, -2.4, 15.2), .7), (.78, (1.4, 4.6, 19.0), .55), (.4, (-3.2, -3.4, 11.4), .55)): p = T(s); m.lock([p, (p + A(*e)) / 2 + A(0, 0, -.9), e], r, r, (0, .2, 1), ['Bark'], 'Body', 'trunk', n=2, w0=1, peak=.05, sides=5, mirror=False)
    for i, (at, rx, ry, h, n, t) in enumerate((((5.8, 0, 20.0), 7.4, 6.4, 4.0, 8, (0, 10)), ((-5.6, 1.2, 15.8), 5.0, 4.6, 3.0, 7, (0, -8)), ((9.8, -2.6, 14.6), 4.6, 4.2, 2.7, 6, (4, 14)), ((1.2, 4.8, 18.4), 4.4, 4.2, 2.8, 6, (-10, 0)), ((-3.4, -3.6, 11.0), 3.2, 3.0, 2.1, 6, (8, -8)))): cloud(m, at, rx, ry, h, n, i, t)
    for yaw, l in ((10, 4.4), (85, 3.6), (165, 4.6), (235, 3.8), (305, 4.2)): root(m, (-1.4, 0, 0), yaw, l, 1.1, 2.0, 'BarkD')
    m.stone((2.6, -2.4, .3), (2.2, 1.7, 1.7), 'Rock', 5, 14, flat=-.2, top='Moss', topn=.4); ground(m)

@K.prop
def pine_b(m):
    def frond(yaw, l, h, w, k=7, c=('Pine', 'PineL', 'Lime')):
        a = math.radians(yaw); d, x = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0); S = [_q((0, 0, .2), d * l * .18 + A(0, 0, h * 1.15), d * l + A(0, 0, h * .55), (i / k) ** .9) for i in range(k + 1)]; W = lambda s: w * math.sin(math.pi * min(1, .12 + .88 * s) ** .8) + .12
        for i in range(k):
            s0, s1 = i / k, (i + 1) / k; p, q = S[i], S[i + 1]; f = unit(q - p); up = unit(np.cross(f, x)); up = up if up[2] > 0 else -up; th = .42 * (1 - .6 * s0)
            for sg in (1, -1):
                tip = q + x * sg * W(s1 * .92) + f * .55 * w * (1 - .5 * s1) - up * W(s1) * .42; A_, B_ = p + up * th, q + up * th * .8; a_, b_ = p - up * th, q - up * th * .8; col = c[0] if s0 < .3 else c[1] if s0 < .72 else c[2]
                tri(m, col, (A_, B_, tip), up, 'fr'); tri(m, 'PineD', (a_, b_, tip), -up, 'fr'); tri(m, col, (A_, a_, tip), -f, 'fr'); tri(m, col, (B_, b_, tip), f, 'fr')
    _q = lambda a, b, c, t: A(*a) * (1 - t) ** 2 + A(*b) * 2 * t * (1 - t) + A(*c) * t * t
    for i, (yaw, l, h) in enumerate(((10, 9.5, 13), (62, 8.2, 16), (118, 9.2, 13.6), (170, 8.4, 16.4), (222, 9.4, 12.6), (275, 8.4, 15.6), (328, 9.2, 13.8))): frond(yaw, l, h, 2.5)
    for x, y, h, r, sg in ((-1.0, -2.8, 9.5, 2.3, -1), (1.6, 2.2, 13.4, 2.6, 1)):
        def P(s, x=x, y=y, h=h, r=r, sg=sg):
            if s < .4: u = s / .4; return A(x + sg * 1.2 * math.sin(3.1 * u) * .6, y, h * u)
            u = (s - .4) / .6; q = r * (1 - .8 * u); return A(x + sg * (r - q * math.cos(8.6 * u)), y, h + q * math.sin(8.6 * u))
        m.pipe(P, lambda s: .85 - .4 * s, ['PineL', 'Lime'], 'Body', 'curl', n=17, sides=5, border=(.45,), tip=False)
    shroom(m, (3.4, -3.2, 0), 2.0, 1.7, (8, 10)); m.stone((0, 0, 0), (3.6, 3.4, 1.2), 'Moss', 3, 16, flat=-.05, top='Lime', topn=.6); ground(m)

@K.prop
def pine_c(m):
    rk = lambda c, n: 'RockD' if n[0] < -.3 or n[2] < -.3 else 'Rock'
    m.stone((0, 0, 3.4), (5.0, 4.2, 5.2), rk, 21, 22, (0, 8, 0), flat=-.62, top='Moss', topn=.55); m.stone((1.6, .3, 8.6), (3.9, 3.4, 2.5), rk, 8, 20, (0, 14, 20), flat=-.6, top='Moss', topn=.35); m.stone((-4.4, -1.6, 1.2), (2.4, 2.1, 2.0), rk, 4, 16, flat=-.5, top='Moss', topn=.45)
    for x, y, z, l, w, o in ((-1.2, -3.4, 7.2, 3.2, 1.1, (0, -1)), (3.2, -3.0, 7.8, 2.6, 1.0, (.3, -1)), (1.0, 3.6, 7.8, 3.4, 1.2, (0, 1)), (-2.8, 2.6, 6.8, 2.6, 1.0, (-.5, 1)), (5.2, .4, 8.0, 3.4, 1.0, (1, 0)), (4.2, 2.4, 7.6, 2.2, .9, (1, .6))): d = A(*o, 0); m.lock([A(x, y, z + .8) - d * 1.2, A(x, y, z + .5) + d * .5, A(x, y, z - l) + d * .1], w, .4, tuple(d), ['Moss'], 'Body', 'moss', n=2, w0=.9, mirror=False)
    shroom(m, (2.2, .4, 10.0), 1.6, 2.1, (4, 12)); shroom(m, (-2.9, -1.4, 6.0), 2.2, 1.9, (10, -16)); shroom(m, (-5.2, -2.6, 2.2), 1.7, 1.5, (12, -10), dots=4); shroom(m, (4.6, 2.6, 0), 2.6, 1.8, (-8, 14), dots=4)
    grass(m, (4.4, -2.8, 0), 6, 2.8, .5, ('PineL', 'Lime')); ground(m)

@K.prop
def pine_side(m):
    X = (-4.5, -3.0, -.6, 1.8, 4.5); P0 = (0, 2.4, 3.6, 2.8, 0); Y = np.linspace(-10.3, 10.3, 7); w = 2 * math.pi / 20.6; g = lambda i, y: A(X[i], y, P0[i] * (1 + .2 * math.sin(w * y + 1.3 * i)))
    for a, b in zip(Y, Y[1:]):
        for i in range(4): p, q, r, s = g(i, a), g(i + 1, a), g(i + 1, b), g(i, b); c = ('PineL', 'Moss', 'Moss', 'PineL')[i]; tri(m, c, (p, q, r), (0, 0, 1), 'bank'); tri(m, c, (p, r, s), (0, 0, 1), 'bank')
    for y, s in ((-10.3, -1), (10.3, 1)):
        for i in (1, 2): tri(m, 'Pine', (g(0, y), g(i, y), g(i + 1, y)), (0, s, 0), 'cap')
    for i, (x, y, r, h, z) in enumerate(((.6, -6.4, 3.7, 3.3, 3.4), (-.7, .2, 4.0, 3.8, 3.4), (.5, 6.6, 3.5, 3.1, 3.4))): layer(m, (x, y, z), r, r * 1.05, h, 6, i, .45, ('Pine', ('PineL', 'Lime', 'PineL')[i]))
    for x, y, s, sd in ((3.1, -2.6, 1.7, 1), (-3.2, -4.0, 1.6, 2), (3.0, 3.4, 1.4, 3), (-3.3, 4.2, 1.8, 4)): m.stone((x, y, 1.0), (s, s * 1.1, s), 'Rock', sd, 10, flat=-.5, top='Moss', topn=.5)
    ground(m)

@K.prop
def pine_bit1(m):
    grass(m, (0, 0, 0), 6, 2.1, .4, ('PineL', 'Pine'))
    for x, y, h, c in ((.5, .3, 2.7, 'Vio'), (-.8, .2, 2.1, 'VioL'), (.1, -.9, 1.8, 'Vio')): m.cyl((x * .3, y * .3, 0), (x, y, h), .13, .13, 'Pine', 3); m.lathe([(.2, .5), (.6, .1), (.75, -.55)], [c], (x, y, h - .1), (10 * y, 12 * x, 0), 5)

@K.prop
def pine_bit2(m):
    shroom(m, (0, 0, 0), 1.7, 1.25, (6, 8), sides=7, dots=3); shroom(m, (-1.2, -.7, 0), .9, .8, (10, -14), sides=6, dots=0); grass(m, (.4, .5, 0), 4, 1.7, .36, ('PineL', 'Lime'), 2)

@K.prop
def pine_o1(m): m.cyl((0, 0, 0), (0, 0, 9), 4, 4, 'Bark')
@K.prop
def pine_o2(m): m.cyl((0, 0, 0), (0, 0, 9), 4, 4, 'Birch')
@K.prop
def pine_r(m): m.cyl((0, -4.5, 5), (0, 4.5, 5), 5, 5, 'Bark', 12)
@K.prop
def pine_s(m): m.cyl((0, 0, 0), (0, 0, 9), 4, 4, 'Honey')
@K.prop
def pine_gate(m): m.box((0, 0, 30), (90, 6, 6), 'Bark')
@K.prop
def pine_big(m): m.box((0, 0, 60), (60, 60, 120), 'Bark')

K.done()
