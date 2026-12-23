"""Мир «снег»: 12 предметов одного набора. Замысел: зима тяжёлая и тёплая одновременно. Снег лежит пухлыми подушками и всё гнёт к земле, под ним глубокая бирюза хвои и синий гранёный лёд.
Земля почти белая, поэтому декор держится на тёмной хвое, синем льде и редком красном (шапка, варежки, рябина). Верх у всего снежный.
a старая ель, согнулась, лапы-ладони под подушками снега; b скала, с которой в два уступа сошёл и замёрз водопад; c снеговик, шапка съехала до самого шарфа, лица нет;
side пухлые сугробы с гранёными льдинами между ними; bit1 льдинки в снегу; bit2 красные ягоды на зелёных листьях; o1 торосы веером, светящиеся трещины и две полосатые вехи; o2 глыба льда, рыба вмёрзла и торчит с двух сторон; r ком, который был снеговиком: полосатый шарф, спираль наката;
s полосатая сосулька остриём вниз, сверху снежная шапка; gate полярная сова из снега: крылья на 90 studs, перья-сосульки свисают на ледяные утёсы, лица с двух сторон; big ледяной замок на витой скале с замёрзшим водопадом."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('snow', {'Snow': '#F6FAFF', 'SnowB': '#B3D4F6', 'SnowD': '#7FA9E0', 'Fir': '#23877F', 'FirD': '#12525C', 'FirL': '#49B79A', 'Bark': '#7A4B36', 'BarkD': '#4E2F2E',
    'Pale': '#BCEBFF', 'Ice': '#58BFF6', 'Ice2': '#2B83E0', 'IceD': '#2450B4', 'Rock': '#56688F', 'RockD': '#38456F', 'Red': '#EE3B4C', 'Red2': '#AE2145', 'Gold': '#FFC23A', 'Fish': '#FF7F2E', 'Fish2': '#D94A22', 'Coal': '#2B2E48',
    'Glow': '#8FF6FF', 'GlowWarm': '#FFD767'})

def tri(m, c, P, out, group='leaf'):
    P = np.array(P, float); P = P[[0, 2, 1]] if np.cross(P[1] - P[0], P[2] - P[0]) @ A(*out) < 0 else P; m.t.append([c, P, [{'Body': 1.0}] * 3, group])

def recol(m, n0, f):
    """Перекрашивает грани после n0: f(центр, нормаль, цвет) -> цвет."""
    for t in m.t[n0:]: P = t[1]; t[0] = f(P.mean(0), unit(np.cross(P[1] - P[0], P[2] - P[0])), t[0])

def icy(c, n, old=None): return 'Snow' if n[2] > .72 else 'Pale' if n[2] > .42 else 'Ice' if n[0] > .3 else 'IceD' if n[0] < -.45 or n[2] < -.5 else 'Ice2'
def deep(c, n, old=None): return 'Pale' if n[2] > .5 else 'Ice2' if n[0] > .2 else 'IceD'

def spline(P):
    """Плавная ломаная через точки: at(s), s от 0 до 1."""
    P = [A(*p) for p in P]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; N = len(P) - 1
    def at(s):
        i = min(int(s * N), N - 1); t = s * N - i; a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def steps(V): return lambda s: float(np.interp(s, np.linspace(0, 1, len(V)), V))

def bough(m, at, yaw, L, W, rise, drop, th, cols=('Snow', 'Fir', 'FirD'), curl=.3, sn=1.0):
    """Еловая лапа-ладонь: три толстых пальца хвои, сверху подушка снега, снизу тень. rise подъём у корня, drop провис к концу."""
    a = math.radians(yaw); d, x, o = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0), A(*at)
    f = lambda u, v, h=0: o + d * L * u + x * W * v + A(0, 0, L * (rise * u - drop * u ** 2.4) - curl * W * abs(v) * (.3 + u) + h)
    O = [f(*p) for p in ((0, -.4), (.56, -1), (.72, -.52), (1, 0), (.72, .52), (.56, 1), (0, .4))]; I = [f(u * sn, v * sn, th) for u, v in ((0, -.36), (.5, -.86), (.64, -.46), (.88, 0), (.64, .46), (.5, .86), (0, .36))]
    c, b = f(.42 * sn, 0, th * 1.7), f(.42, 0, -th * .7); U = (0, 0, 1)
    for i in range(6): tri(m, cols[1], (O[i], O[i + 1], I[i + 1]), U); tri(m, cols[1], (O[i], I[i + 1], I[i]), U); tri(m, cols[0], (I[i], I[i + 1], c), U, 'snow'); tri(m, cols[2], (O[i], O[i + 1], b), (0, 0, -1))

def slab(m, ring, t, at, rot, cap='Ice2', edge='Pale', rim='IceD', bev=.72):
    """Плита льда: контур ring [(x, z)...], полутолщина t по y, светлая фаска по краю."""
    R = rotm(*rot); c = A(*(sum(np.array(p, float) for p in ring) / len(ring))); q = [[A(c[0] + (x - c[0]) * k, y, c[1] + (z - c[1]) * k) for x, z in ring] for k, y in ((bev, -t), (1, -t * .55), (1, t * .55), (bev, t))]
    m.loft([[R @ p + A(*at) for p in r] for r in q], [edge, rim, edge], [{'Body': 1.0}] * 4, 'slab', mirror=False)
    for u in m.t[-2 * len(ring):]: u[0] = cap

def pole(m, a, b, r, n=5, cols=('Red', 'Snow')):
    """Полосатая веха с круглой макушкой."""
    a, b = A(*a), A(*b); d = unit(b - a); l = np.linalg.norm(b - a); n0 = len(m.t); m.lathe([(r, l * i / n) for i in range(n + 1)], [cols[i % 2] for i in range(n)], sides=6); del m.t[-12:]; m.stone((0, 0, l), (r * 1.5, r * 1.5, r * 1.4), 'Gold', n=10, flat=-9)
    m.turn(n0, (0, math.degrees(math.acos(d[2])), math.degrees(math.atan2(d[1], d[0]))), tuple(a))

def icicle(m, p, l, w, col='Pale', lean=(0, 0), sides=5): p = A(*p); m.lock([p + A(0, 0, w * .5), p + A(lean[0] * .4, lean[1] * .4, -l * .5), p + A(lean[0], lean[1], -l)], w, w, (0, 1, 0), [col], 'Body', 'ice', n=2, sides=sides, w0=1, peak=.05, mirror=False)

def ground(m, z=0.0):
    """Всё, что ушло под пол, прижимается к полу."""
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)

def mantle(m, at, r, a, b, n, up=.62, w=1.05, sides=6, group='snow', squash=1.0, c=(0, 0)):
    """Снег пухлой колбасой по внешней стороне дуги at(s) от доли a до b; c = (x, z) середина дуги."""
    def f(s): t = a + (b - a) * s; p = at(t); return p + unit(A(p[0] - c[0], 0, p[2] - c[1])) * r(t) * (up if 0 < s < 1 else up * .3)
    m.pipe(f, lambda s: r(a + (b - a) * s) * w * max(.06, math.sin(math.pi * min(1, max(0, s)))) ** .4, ['Snow'], 'Body', group, n=n, sides=sides, squash=squash, tip=False)

def disc(m, at, n, r0, r1, h, col, sides=8):
    """Выпуклый кружок без задней стенки: глаз, медальон."""
    o, d = A(*at), unit(A(*n)); x = unit(np.cross((0, 0, 1), d)); u = np.cross(d, x); R = lambda r, k: [o + d * k + (x * math.cos(2 * math.pi * j / sides) + u * math.sin(2 * math.pi * j / sides)) * r for j in range(sides)]; a, b = R(r0, 0), R(r1, h)
    for j in range(sides): k = (j + 1) % sides; c = a[j] - o; tri(m, col, (a[j], a[k], b[k]), c, 'disc'); tri(m, col, (a[j], b[k], b[j]), c, 'disc'); (tri(m, col, (b[0], b[j], b[k]), d, 'disc') if 0 < j < sides - 1 else None)

def feather(m, p, d, l, w, cols, up, b=.62, bow=(0, 0, 0), t=.3):
    """Перо: гранёный лист от p по d, кончик другого цвета; корень спрятан и не закрыт."""
    p, d = A(*p), A(*d); m.lock([p, p + d * l * .5 + A(*bow), p + d * l], w, w * t, up, cols, 'Body', 'feather', n=2, border=b, w0=.8, peak=.4, mirror=False); del m.t[-4:]

def minifir(m, at, h, r, tiers=2, n=4, seed=0):
    """Дальняя ёлка: ярусы звездой, верх каждого в снегу."""
    for i in range(tiers):
        z, k = h * (.12 + .74 * i / tiers), 1 - .62 * i / tiers; top = h * (1 if i == tiers - 1 else .12 + .74 * i / tiers + .62 * .74); R = lambda q, dz, s=0: [A(*at) + A(r * k * q * (1 if j % 2 else .62) * math.cos(math.pi * j / n + seed + i * .4), r * k * q * (1 if j % 2 else .62) * math.sin(math.pi * j / n + seed + i * .4), z + dz - (0 if j % 2 == 0 else s)) for j in range(2 * n)]
        m.loft([R(1, 0, h * .06), R(.62, (top - z) * .42, h * .03), [A(*at) + A(0, 0, top)]], ['Fir', 'Snow'], [{'Body': 1.0}] * 3, 'leaf', mirror=False)

@K.prop(nodes={'Sway': (.6, 0, 5)})
def snow_a(m):
    T = spline([(-1.2, 0, -.4), (.6, 0, 5), (-.2, .2, 11), (1.6, 0, 17), (4.6, 0, 21.6), (8.0, 0, 21.2)]); G = np.linspace(0, 1, 90); H = lambda z: min(G[:76], key=lambda s: abs(T(s)[2] - z))
    m.pipe(T, steps([1.8, 1.2, .95, .7, .5, .2]), ['Bark'], 'Body', 'hard', n=6, sides=6); n0 = len(m.t); m.pipe(lambda s: T(H(5) + s * (.8 - H(5))), steps([1.5, 3.3, 2.7, 2.0, 1.2, .5]), ['FirD'], 'Body', 'core', n=5, sides=6)
    rnd = np.random.default_rng(4); N = 27
    for i in range(N):
        if i < 7: t, yaw, c, L = 0, i * 360 / 7 + 26, T(H(6.4 + .7 * (i % 2))), 8.9
        else: t = (i - 7) / (N - 8); yaw, c, L = 137.5 * i + 20, T(H(9.0 + 12.0 * t)), 7.7 - 4.7 * t
        bough(m, c, yaw, L * (1 + .13 * math.cos(math.radians(yaw)) + .08 * rnd.uniform(-1, 1)), 3.9 - 2.1 * t, .28, .86 - .1 * t, 1.15 - .45 * t, ('Snow', ('Fir', 'Fir', 'FirL')[i % 3], 'FirD'))
    m.lock([(3.2, 0, 20.6), (6.0, 0, 26.6), (9.8, 0, 21.2)], 2.0, 1.9, (0, 1, 0), ['Snow'], 'Body', 'snow', n=5, sides=6, w0=.75, peak=.3, mirror=False); m.on(n0)
    m.puff((-.9, 0, -.3), (4.6, 4.0, 1.9), ['Snow'], 9, low=.15, wob=.08); ground(m)

@K.prop
def snow_b(m):
    # скала, с неё двумя уступами сорвался ручей и замёрз на лету: струи столбами, по краям сосульки, внизу каток с сугробами
    rk = lambda c, n: 'Snow' if n[2] > .66 else 'RockD' if n[0] < -.35 or n[2] < -.2 else 'Rock'
    for at, size, sd, n, rot in (((1.0, 3.2, 0), (6.4, 5.4, 12.6), 5, 22, (0, 4, 10)), ((-5.6, 2.6, 0), (4.6, 5.0, 8.4), 9, 16, (0, -6, 0)), ((6.8, 1.6, 0), (4.0, 5.2, 6.6), 3, 16, (0, 8, 0)), ((0, -2.0, 0), (5.6, 4.0, 5.2), 12, 14, (0, 0, 0))): m.stone(at, size, rk, sd, n, rot, flat=-.05)
    X = (-1, -.72, -.45, -.2, .08, .34, .6, .82, 1); Q = ((0, 1.2, 12.7, 2.2), (0, -2.0, 12.5, 2.5), (0, -3.0, 11.2, 2.9), (.2, -3.4, 5.6, 3.3), (0, -5.6, 5.0, 3.7), (0, -6.8, 3.8, 4.3), (0, -7.4, 0, 4.8))
    P = [[A(x + u * w, y - (.75 if j % 2 else -.05) * (i > 0) + .9 * u * u, z + (.35 * (j % 3) if i in (2, 5) else 0)) for j, u in enumerate(X)] for i, (x, y, z, w) in enumerate(Q)]; P = [[A(r[0][0] * .8, 2.4, r[0][2]), *r, A(r[-1][0] * .8, 2.4, r[-1][2])] for r in P]     # крайние столбцы уходят в скалу: сбоку лёд толстый
    m.net(P, lambda i, j, c, n: 'Snow' if n[2] > .86 else ('Ice2', 'Ice', 'Pale', 'Ice', 'Ice2', 'Pale', 'Ice', 'Pale', 'Ice', 'Ice2')[j], 'fall')
    for x, y, z, l, w in ((-2.7, .6, 11.4, 4.4, .9), (-3.3, 2.6, 11.4, 3.0, .75), (4.7, .5, 11.4, 5.0, .95), (5.6, 2.2, 11.4, 3.2, .8), (-4.4, -1.0, 7.5, 3.4, .8), (-6.3, -1.0, 7.5, 2.4, .7), (6.3, -1.9, 5.8, 3.0, .8), (8.3, -1.6, 5.8, 2.2, .7)): icicle(m, (x, y, z), l, w, 'Pale' if l > 3.3 else 'Ice')
    m.puff((0, -8.0, -.35), (7.4, 3.2, .8), ['Ice', 'Pale'], 9, border=(1,), low=.4, n=2)
    for x, y, z, rx, ry, h in ((1.2, 3.4, 11.6, 4.6, 3.9, 2.6), (-5.8, 2.6, 7.6, 3.6, 3.8, 1.9), (7.2, 1.6, 5.8, 3.2, 3.9, 1.7), (-6.8, -5.6, -.2, 3.0, 2.8, 2.4), (6.6, -5.8, -.2, 3.3, 2.7, 2.9), (9.4, -2.0, -.2, 2.2, 2.6, 1.8), (-9.6, -.8, -.2, 2.2, 2.8, 1.9)): m.puff((x, y, z), (rx, ry, h), ['SnowB', 'Snow'] if z > 1 else ['Snow'], 8, zig=.08 if z > 1 else 0, border=(1,), low=-.2 if z > 1 else .12, wob=.08, seed=int(9 * rx))
    minifir(m, (-6.2, 3.0, 9.0), 5.4, 2.4, 3, 5, 1); m.turn(0, at=(0, 1.6, 0), k=.96); ground(m)

@K.prop
def snow_c(m):
    ball = lambda at, r, s: m.lathe([(r * .6, -r * .84), (r * .98, -r * .3), (r * .94, r * .35), (r * .6, r * .8), (0, r * .98)], ['SnowB', 'Snow'], at, (0, s * 6, 0), 10, group='round', wob=.03, seed=s + 5)
    ball((0, 0, 3.0), 3.9, 1); ball((.35, 0, 7.0), 2.95, 1); n0 = len(m.t)
    m.lathe([(1.7, -1.6), (2.2, -.6), (2.0, .4)], ['Snow'], (0, 0, 0), sides=8); m.lathe([(2.3, -.8), (2.6, -.1), (2.3, .6)], ['Gold'], (0, 0, 0), sides=9); m.lathe([(2.2, .4), (2.2, 1.4), (1.6, 2.7), (.5, 3.4)], ['Red', 'Red2', 'Red'], (0, 0, 0), sides=9); m.stone((.2, 0, 3.9), (1.1, 1.1, 1.0), 'Gold', 3, 14, flat=-9)
    m.turn(n0, (0, 16, 0), (.75, 0, 9.9))
    m.pipe(lambda s: A(.6 + 2.35 * math.cos(6.283 * s), 2.35 * math.sin(6.283 * s), 9.1 - .4 * math.cos(6.283 * s)), lambda s: .72, ['Red'], 'Body', 'scarf', n=9, sides=5, tip=False)
    for i in range(3): m.box((1.2 + .4 * i, -2.75 - .22 * i, 8.4 - 1.35 * i), (1.7, .55, 1.4), ('Red', 'Snow', 'Red')[i], (10, -16, 0), 0); m.box((-.4 - .3 * i, 2.75 + .22 * i, 8.4 - 1.35 * i), (1.7, .55, 1.4), ('Red', 'Snow', 'Red')[i], (-10, 14, 0), 0)
    for s, a, b, r in ((1, (2.6, 0, 7.4), (6.0, 0, 10.2), 32), (-1, (-2.2, 0, 7.4), (-5.6, 0, 5.6), -118)):
        a, b = A(*a), A(*b); d = unit(b - a); m.pipe([a, (a + b) / 2 - A(0, 0, .5), b], lambda t: .4, ['Bark'], 'Body', 'hard', n=2, sides=4); m.cyl(b - d * .2, b + d * .7, .95, 1.0, 'Gold', 7)
        n0 = len(m.t); m.lathe([(.85, 0), (1.2, .8), (1.15, 1.9), (.5, 2.7)], ['Red'], sides=7); m.stone((-.95 * s, 0, .9), (.55, .55, .95), 'Red2', 6, 10, (0, -28 * s, 0), flat=-9); recol(m, n0, lambda c, n, o: o); m.turn(n0, (0, r, 0), tuple(b + d * .5), .95)
    for z, r in ((7.9, 2.7), (6.5, 2.85)):
        for sy in (1, -1): m.stone((.1 - .3 * sy, sy * r, z), (.5, .36, .5), 'Coal', 3, 8, flat=-9)
    m.puff((0, 0, -.3), (6.0, 5.2, 2.0), ['SnowB', 'Snow'], 10, border=(1,), low=.15, wob=.06); m.turn(0, k=.86); ground(m)

def shard(m, at, d, l, r, sides=5, neck=.62): n0 = len(m.t); m.crystal(at, d, l, r, ('Ice2', 'Pale'), 'Body', sides=sides, neck=neck, mirror=False); del m.t[-sides:]; recol(m, n0, icy)

def bank(m, B, k, ice, lump):
    """Сугробы вдоль дороги. B границы подушек, k их высота, ice льдинки (x, y, длина, радиус, наклон), lump комок у края."""
    m.bank(B, [(-4.5, 0), (-4.4, 2.2), (-3.4, 4.3), (-1.2, 5.6), (1.6, 5.0), (4.5, 0)], k, ['SnowB', 'Snow', 'Snow', 'Snow', 'SnowB'])
    for x, y, l, r, d in ice: shard(m, (x, y, .8), d, l, r)
    m.ball(lump, (1.3, 1.3, 1.2), 'Snow'); ground(m)

@K.prop
def snow_side(m): bank(m, (-10.3, -3.6, 1.2, 10.3), (1.02, .8, 1.16), ((-2.4, -3.7, 6.4, 1.4, (-.2, -.12, 1)), (-2.9, -2.0, 4.4, 1.05, (-.32, .4, 1)), (-2.9, -5.4, 3.8, .9, (-.34, -.4, 1)), (2.2, 1.4, 6.2, 1.4, (.3, .1, 1)), (-3.2, 9.1, 4.0, 1.0, (-.2, -.3, 1))), (-3.6, .9, 1.7))

@K.prop
def snow_side2(m): bank(m, (-10.3, -5.4, 3.4, 10.3), (.84, 1.2, .94), ((-2.7, 3.6, 5.2, 1.25, (-.3, .1, 1)), (-3.0, 5.2, 3.6, .9, (-.4, .5, 1)), (2.0, -5.6, 5.4, 1.3, (.3, -.1, 1))), (-3.7, -5.2, 1.6))

@K.prop
def snow_bit1(m):
    shard(m, (.1, .1, 0), (.12, .1, 1), 3.5, .85, 6); shard(m, (.8, -.3, 0), (.7, -.3, 1), 2.5, .62, 6); shard(m, (-.7, .3, 0), (-.7, .3, 1), 2.1, .58, 6)
    m.puff((.1, .3, -.3), (2.1, 1.8, 1.2), ['Snow'], 9, low=.2); m.ball((-1.2, -1.0, .2), (.9, .8, .7), 'Snow'); m.ball((1.3, -1.2, .1), (.55, .55, .5), 'Snow'); ground(m); m.turn(0, k=.9)

@K.prop
def snow_bit2(m):
    m.puff((0, 0, -.3), (1.9, 1.7, 1.4), ['Snow'], 8, low=.2, n=2)
    for yaw, l, c in ((25, 2.4, ('FirL', 'Fir')), (150, 2.4, ('FirL', 'Fir')), (268, 2.3, ('FirL', 'Fir'))): m.leaf((0, 0, 1.05), yaw, l, .85, .5, (*c, 'FirD'), .55, 1)     # остролист и три ягоды на снегу
    for x, y, z, r in ((.42, .12, 1.7, .58), (-.45, .2, 1.65, .52), (0, -.55, 1.55, .54)): m.ball((x, y, z), r, 'Red')
    ground(m)

@K.prop
def snow_o1(m):
    R = [(-1.7, -1), (1.7, -1), (1.9, 5), (.9, 9.2), (-.6, 8.2), (-1.8, 4.6)]
    for x, y, rz, ry, k, c in ((.2, .3, 8, 4, 1.16, 'Ice2'), (2.2, -.6, -18, 22, .92, 'IceD'), (-2.4, .5, 24, -20, .98, 'IceD'), (1.5, 1.9, 30, 14, .76, 'Ice'), (-1.3, 2.3, -26, -12, .7, 'Ice2'), (-.5, -2.4, 6, -7, .62, 'Ice'), (2.9, -2.3, -34, 26, .55, 'Ice2'), (-3.0, -1.9, 38, -30, .52, 'Ice')):
        n0 = len(m.t); slab(m, [(a * k, b * k) for a, b in R], .95 * k, (x, y, 0), (0, ry, rz), c)
        if k > .9:     # светлая трещина на обеих сторонах плиты
            for sy in (1, -1): q = rotm(0, ry, rz); m.badge('Glow', [[(-.1, -2.7), (.55, -.5), (.1, -.1)], [(.1, -.6), (.55, -.5), (-.2, 2.9)]], tuple(q @ A(0, sy * .97 * k, 4.6 * k) + A(x, y, 0)), tuple(q @ A(0, sy, 0)), thick=.22, bone='Body')
    m.stone((0, 0, 0), (5.4, 4.4, 1.9), 'SnowB', 9, 24, flat=-.05, top='Snow', topn=.4); pole(m, (-3.6, -2.6, 0), (-5.0, -3.2, 8.4), .5); pole(m, (3.9, 2.8, 0), (5.0, 3.4, 6.6), .5); ground(m); m.turn(0, k=.94)

@K.prop
def snow_o2(m):
    n0 = len(m.t); m.box((.3, 0, 4.5), (7.4, 4.6, 9.0), 'Ice2', (0, 3, 4), 1.0, (.88, .9)); m.box((3.0, .6, 1.8), (3.0, 5.2, 3.6), 'Ice2', (0, -8, 24), .5, (.8, .8)); m.box((-2.6, -.7, 1.4), (2.8, 5.0, 2.8), 'Ice2', (0, 9, -20), .5, (.8, .8)); recol(m, n0, icy)
    # рыба целиком: туловище толще глыбы, поэтому полосатые бока проступают с двух сторон, морда и хвост наружу
    S = lambda s: A(-5.2 + 10 * s, 0, 5.3 + .5 * math.sin(3 * s)); r = steps([1.1, 2.1, 2.5, 2.6, 2.4, 1.8, 1.0]); q = [0, .11, .22, .33, .45, .57, .69, .84, 1]
    G = [[S(s) + A(0, (r(s) + .7 * math.sin(math.pi * s ** .8)) * math.cos(2 * math.pi * j / 10), r(s) * math.sin(2 * math.pi * j / 10)) for j in range(10)] for s in q]; m.loft(G, ['Fish', 'Fish', 'Snow', 'Fish', 'Snow', 'Fish', 'Snow', 'Fish'], [{'Body': 1.0}] * 9, 'fish', mirror=False)
    for dz, l in ((2.9, 2.6), (-2.6, 2.2)): m.lock([(4.0, 0, 5.4), (5.2, 0, 5.4 + dz * .5), (6.0, 0, 5.4 + dz)], 1.15, .55, (0, 1, 0), ['Fish2'], 'Body', 'fish', n=2, w0=.6, mirror=False)
    m.pipe([(-5.2, -1.1, 4.9), (-6.0, 0, 5.2), (-5.2, 1.1, 4.9)], lambda s: .36, ['Fish2'], 'Body', 'hard', n=2, sides=5, tip=False)
    for sy in (1, -1):
        m.cyl((-4.1, sy * 1.3, 6.1), (-4.3, sy * 2.35, 6.35), .85, .75, 'Snow', 8); m.cyl((-4.3, sy * 2.2, 6.3), (-4.4, sy * 2.6, 6.4), .45, .42, 'Coal', 6)
        m.lock([(-1.0, sy * 2.9, 5.0), (.4, sy * 3.7, 4.4), (1.6, sy * 3.7, 3.4)], .95, .3, (0, 0, 1), ['Gold'], 'Body', 'fish', n=2, w0=.6, mirror=False)
        for x, z, a in ((2.7, 2.3, -55), (-1.5, 2.0, -110)): c_, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); m.badge('Glow', [[(-.22 * s_ - .8 * c_, .22 * c_ - .8 * s_), (.22 * s_ - .8 * c_, -.22 * c_ - .8 * s_), (1.2 * c_, 1.2 * s_)]], (x, sy * 2.22, z), (0, sy, 0), thick=.3, bone='Body')
    m.stone((.4, 0, 9.0), (4.1, 2.9, 1.5), 'Snow', 4, 18, flat=-.25)
    for x, sy, l in ((-1.6, -1, 2.0), (1.2, -1, 1.4), (-.6, 1, 1.5), (2.2, 1, 2.1)): m.lock([(x, sy * 1.8, 9.3), (x, sy * 2.6, 8.8), (x + .1, sy * 2.45, 8.6 - l)], .8, .4, (0, sy, 0), ['Snow'], 'Body', 'snow', n=2, w0=.9, mirror=False)
    m.stone((.3, 0, 0), (5.4, 4.2, 1.4), 'SnowB', 9, 20, flat=-.05, top='Snow', topn=.4); ground(m); m.turn(0, k=.92)

@K.prop
def snow_r(m):
    prof = [(2.6, -4.5), (3.9, -3.7), (4.75, -2.0), (4.75, 2.0), (3.9, 3.7), (2.6, 4.5)]; m.lathe(prof, ['SnowB', 'Snow', 'Snow', 'Snow', 'SnowB'], (0, 0, 5), (90, 0, 0), 12, group='round', wob=.03)
    for sy in (1, -1):     # спираль наката на торцах
        rr = lambda t: 4.3 - 3.7 * t; yy = lambda r: sy * float(np.interp(r, [0, 2.6, 3.9, 4.75], [4.5, 4.5, 3.7, 2.0])); n = 20; an = lambda t: sy * 2 * math.pi * 1.75 * t; pt = lambda t, w, h: A((rr(t) + w) * math.cos(an(t)), yy(rr(t) + w) + sy * h, 5 + (rr(t) + w) * math.sin(an(t)))
        for i in range(n):
            a, b = i / n, (i + 1) / n; w = .42; o = (0, sy, 0)
            for u, v in (((w, .02), (0, .5)), ((0, .5), (-w, .02))): tri(m, 'Ice2', (pt(a, *u), pt(b, *u), pt(b, *v)), o, 'sp'); tri(m, 'Ice2', (pt(a, *u), pt(b, *v), pt(a, *v)), o, 'sp')
    for i in range(14):     # полосатый шарф намотан по окружности
        q = [[A(r * math.cos(a), y, 5 + r * math.sin(a)) for y, r in ((-1.1, 4.7), (-.95, 5.4), (1.05, 5.4), (1.2, 4.7))] for a in (2 * math.pi * i / 14, 2 * math.pi * (i + 1) / 14)]; o = (q[0][1] + q[1][2]) / 2 - A(0, 0, 5)
        for k in range(3):
            for P in ((q[0][k], q[1][k], q[1][k + 1]), (q[0][k], q[1][k + 1], q[0][k + 1])): tri(m, ('Red', 'Gold')[i % 2], P, o + A(0, (k - 1) * 40, 0), 'scarf')
    n0 = len(m.t); m.crystal((3.6, 2.6, 6.6), (.8, .45, .5), 1.7, 1.0, ('IceD', 'Pale'), 'Body', sides=5, neck=.5, mirror=False); m.crystal((-3.3, -2.8, 3.4), (-.75, -.5, -.4), 1.8, 1.05, ('IceD', 'Pale'), 'Body', sides=5, neck=.5, mirror=False); m.crystal((-3.4, 2.7, 6.8), (-.7, .5, .5), 1.6, .85, ('Ice2', 'Pale'), 'Body', sides=5, neck=.5, mirror=False); recol(m, n0, deep)
    m.pipe([(2.4, -3.4, 7.0), (3.4, -4.4, 8.0), (3.4, -4.9, 8.8)], lambda s: .3, ['Bark'], 'Body', 'hard', n=2, sides=4); m.stone((3.2, -3.4, 3.2), (.9, .8, 1.2), 'Red', 5, 14, (30, 60, 0), flat=-9); m.stone((-1.0, 4.4, 8.0), (.7, .5, .7), 'Coal', 5, 10, flat=-9); m.stone((-2.6, 3.9, 2.6), (.7, .5, .7), 'Coal', 8, 10, flat=-9)
    m.turn(0, k=.94, about=(0, 0, 5))

@K.prop
def snow_s(m):
    def spike(x, y, z, h, r, sd, big=False):
        Q = [(.1, 0), (.3, .15), (.42, .27), (.6, .42), (.74, .6), (.9, .8), (1, 1)] if big else [(.05, 0), (.45, .3), (.75, .62), (1, 1)]; m.lathe([(r * a, h * b) for a, b in Q], ['Glow', 'Pale', 'Ice2', 'Pale', 'Ice2', 'IceD'] if big else ['Pale', 'Ice', 'Ice2'], (x, y, z), sides=8 if big else 5, wob=.09, seed=sd)
    spike(0, 0, 0, 14.0, 4.5, 3, True)
    for i, (h, r) in enumerate(((5.6, 1.7), (3.8, 1.5), (6.6, 1.8), (3.6, 1.4), (4.8, 1.7))): a = i * 1.257 + .3; spike(3.7 * math.cos(a), 3.7 * math.sin(a), 13.6 - h, h, r, i)
    n0 = len(m.t); m.stone((0, 0, 14.4), (6.0, 5.8, 2.4), 'IceD', 5, 22, flat=-.5); recol(m, n0, icy); m.stone((.2, .1, 15.0), (5.3, 5.1, 2.7), 'SnowB', 12, 26, flat=-.1, top='Snow', topn=.1)
    for a, l in ((.9, 2.4), (2.6, 1.7), (4.1, 2.6), (5.5, 1.8)): c, s = math.cos(a), math.sin(a); m.lock([(3.4 * c, 3.4 * s, 16.0), (5.4 * c, 5.4 * s, 15.6), (5.5 * c, 5.5 * s, 15.0 - l)], 1.1, .5, (c, s, 0), ['Snow'], 'Body', 'snow', n=2, w0=.9, mirror=False)

@K.prop
def snow_gate(m):
    def ell(at, r, cols, prof, sides=9): n0 = len(m.t); m.lathe(prof, cols, sides=sides, wob=.03); [t.__setitem__(1, t[1] * A(*r) + A(*at)) for t in m.t[n0:]]
    PR = [(.45, -.9), (.88, -.5), (1, 0), (.86, .52), (.46, .9), (0, 1)]; fe = lambda *a, **k: feather(m, *a, **k)
    # крыло: снежный хребет от плеча к утёсу, перья-сосульки вниз
    W = spline([(4, 0, 33.0), (11, 0, 39.0), (19, 0, 42.2), (27.5, 0, 41.4), (34, 0, 37.2), (37, 0, 31.5)]); wr = steps([3.8, 3.7, 3.5, 3.2, 2.6, 1.3]); n0 = len(m.t)
    m.pipe(W, wr, ['Snow'], 'Body', 'wing', n=8, sides=6, squash=.95); del m.t[-12:]
    for i in range(9): s = .1 + .079 * i; p = W(s) - A(0, 0, 1); l = p[2] - 24.4 - 1.7 * (i % 2); fe(p + A(0, .5 * (i % 2), 0), (.05, 0, -1), l, 2.5, [('Pale', 'Snow')[i % 2], ('Ice2', 'IceD')[i % 2]], (0, 1, 0), .66)
    for i in range(5):
        p = W(.8 + .045 * i); a = math.radians((5, 13, 22, 31, 41)[i]); d = A(math.sin(a), 0, -math.cos(a))
        for sy in ((1, -1) if i < 3 else (0,)): fe(p + A(0, sy * 3.0, -.5), unit(d + A(0, sy * (.24 - .06 * i), 0)), min((13.5, 18.5, 20, 17.5, 13)[i], (44.2 - p[0]) / max(.02, d[0])), 2.7, [('Snow', 'Pale')[i % 2], ('IceD', 'Ice2')[i % 2]], (0, 1, 0), .6)
    for i in range(8):
        s = .06 + .118 * i; p = W(s); r = wr(s)
        for sy in (1, -1): fe(p + A(-.4, sy * r * .5, r * .5), unit(A(.32, sy * .36, -1)), 7.2 + 1.6 * math.sin(3 * s), 2.7, ['Snow', 'SnowB'], (0, sy, .5), .6, bow=(0, sy * 1.5, .5))
    # утёс под крылом: колонны скалы, снег на уступах, лёд и свет
    for x, y, r, h, sd in ((38.8, 0, 4.2, 30, 1), (37.6, -4.4, 3.9, 20, 2), (38.0, 4.4, 4.0, 22, 3), (41.3, -5.6, 3.1, 11, 4)): n1 = len(m.t); m.lathe([(r * 1.2, 0), (r, h * .76), (r * .5, h)], ['Rock'], (x, y, 0), (3 * (-1) ** sd, -2, 0), 6, wob=.13, seed=sd); del m.t[-12:-6]; recol(m, n1, lambda c, n, o: 'Snow' if n[2] > .2 else 'RockD' if n[0] < -.3 else 'Rock')
    for x, y, l, r, d in ((38.6, -9.0, 14, 2.2, (.03, -.1, 1)), (35.4, -8.0, 9, 1.7, (-.05, -.15, 1)), (41.2, 7.6, 14, 2.2, (.05, .1, 1)), (37.0, 8.8, 10, 1.8, (-.02, .15, 1))): n1 = len(m.t); m.crystal((x, y, 0), d, l, r, ('Ice2', 'Pale'), 'Body', sides=5, neck=.68, mirror=False); del m.t[-5:]; recol(m, n1, icy)
    for x, y in ((41.8, -9.0), (34.6, 7.4)): m.crystal((x, y, 0), (.04, y * .015, 1), 7.0, 1.5, ('Glow', 'Glow'), 'Body', sides=5, neck=.6, mirror=False); del m.t[-5:]
    m.stone((38.6, 0, 0), (6.4, 10.6, 3.4), 'SnowB', 9, 16, flat=-.05, top='Snow', topn=.4)
    # грудь и лицо: одна сторона, вторая поворотом
    for z, n, dx in ((33.8, 4, 3.9), (31.0, 5, 3.4), (28.6, 3, 4.2)):
        for i in range(n): x = (i - (n - 1) / 2) * dx; fe((x, -5.0 + .055 * x * x, z), unit(A(x * .02, -.12, -1)), 4.1, 2.1 if n > 3 else 2.6, ['Snow', 'SnowB' if z > 30 else 'Ice'], (0, -1, .3), .55, bow=(0, -.8, 0))
    for s in (1, -1):
        disc(m, (s * 3.35, -4.6, 39.5), (s * .1, -1, -.05), 3.7, 3.1, 1.9, 'SnowB', 8); disc(m, (s * 3.5, -6.3, 39.35), (s * .06, -1, -.05), 2.6, 2.4, .6, 'GlowWarm', 8); disc(m, (s * 3.4, -6.8, 39.3), (s * .06, -1, -.05), 1.2, 1.0, .5, 'Coal', 6)
        m.lock([(s * .4, -6.6, 40.6), (s * 3.6, -7.2, 42.9), (s * 7.4, -4.0, 43.6)], 1.5, 1.2, (0, -1, .6), ['Ice2'], 'Body', 'brow', n=3, w0=.8, mirror=False)
        for a in (205, 250, 300): a = math.radians(a); fe((s * 3.9 - s * 2.2 * math.cos(a), -5.0, 39 + 2.4 * math.sin(a)), unit(A(-s * math.cos(a), -.05, math.sin(a) * .9)), 3.6, 1.6, ['Snow', 'SnowB'], (0, -1, 0), .55)
    m.lock([(0, -6.0, 39.8), (0, -8.8, 38.6), (0, -7.4, 35.2)], 1.25, 1.3, (0, -1, .4), ['Gold'], 'Body', 'beak', n=3, w0=.8, mirror=False); m.crystal((0, -6.0, 42.4), (0, -.35, 1), 3.2, 1.0, ('Glow', 'Glow'), 'Body', sides=5, neck=.45, mirror=False)
    m.copy(n0, (0, 0, 180)); ell((0, 0, 31), (8.2, 5.6, 6.9), ['SnowB', 'Snow'], PR); ell((0, 0, 39.2), (7.6, 5.8, 5.9), ['SnowB', 'Snow'], PR)
    for a, b in ((2.0, 1.5), (0, 0)):     # уши общие для обоих лиц
        if a: m.lock([(4.4, 0, 42.6), (6.8, 0, 44.6), (9.2, 0, 46)], a, b + .9, (0, -1, 0), ['Snow', 'Ice2'], 'Body', 'ear', n=3, border=.55, w0=.9)
    ground(m); m.turn(0, k=.99)

@K.prop
def snow_big(m):
    def pane(at, a, w, h, col='GlowWarm'):
        n = A(math.cos(a), math.sin(a), 0); x = A(-math.sin(a), math.cos(a), 0); o = A(*at)
        for k, c, e in ((1.6, 'Pale', .12), (1, col, .35)): P = [o + n * e + x * w * k * u + A(0, 0, h * v * (k if v > .5 else 1)) for u, v in ((-.5, 0), (.5, 0), (.5, .7), (0, 1.15), (-.5, .7))]; [tri(m, c, (P[0], P[i], P[i + 1]), n, c) for i in (1, 2, 3)]
    def tower(x, y, z, r, h, roof, win=1, sides=8, flag=False):
        m.lathe([(r * 1.35, 0), (r, h * .12), (r * .9, h * .74), (r * 1.32, h * .84), (r * 1.32, h * .95), (r * .9, h)], ['Ice2', 'Ice', 'Ice2', 'Pale', 'Snow'], (x, y, z), sides=sides, spin=.5)
        m.lathe([(r * 1.55, -h * .03), (r * 1.12, roof * .15), (r * .62, roof * .46), (r * .2, roof * .84), (0, roof)], ['Snow', 'IceD', 'IceD', 'Snow'], (x, y, z + h * .97), sides=sides, spin=.5)
        for k in range(win):
            for i in range(4): a = math.radians(90 * i + 45 * (k % 2)); pane((x + r * .9 * math.cos(a), y + r * .9 * math.sin(a), z + h * (.26 + .22 * k)), a, r * .5, h * .14)
        o = A(x, y, z + h * .97 + roof); m.stone(tuple(o), (r * .24, r * .24, r * .36), 'Gold', 3, 8, flat=-9)
        if flag: m.faces([o + A(0, -.5, r * .2), o + A(0, .5, r * .2), o + A(0, 0, r * 1.5), o + A(r * 2.4, r * .5, r * .7), o + A(r * .2, 0, r * .8)], [(0, 1, 2), (0, 2, 3), (1, 2, 3), (0, 1, 3)], 'Red')
    def column(x, y, r, h, sd, z=0): n1 = len(m.t); m.lathe([(r * 1.2, 0), (r * 1.02, h * .45), (r * .9, h * .8), (r * .62, h)], ['Rock'], (x, y, z), (0, 0, 40 * sd), 6, wob=.13, seed=sd); del m.t[-12:-6]; recol(m, n1, lambda c, n, o: 'Snow' if n[2] > .42 else 'RockD' if n[0] < -.35 else 'Rock')
    # скала: уступы закручены вокруг ядра и поднимаются к замку
    m.lathe([(37, 0), (29, 22), (23, 42), (19, 52)], ['RockD', 'Rock', 'Snow'], sides=10, wob=.08, seed=4)
    for i in range(19):
        a = .35 + i * .66; q = math.degrees(a) % 180
        if abs(q - 90) < 17: continue
        R = 39 - 1.15 * i; column(R * math.cos(a) * 1.08, R * math.sin(a), 10.5 - .12 * i + 1.6 * math.sin(3.1 * i), 13 + 2.2 * i + 3.5 * math.sin(2.3 * i), i)
    # замок
    tower(0, 0, 50, 11, 54, 44, 3)
    for x, y, z, r, h, f, w in ((17, -8, 47, 6.4, 40, 30, 2), (-17, 7, 47, 6.8, 50, 34, 2), (10, 15, 48, 5.2, 32, 26, 1), (-11, -14, 48, 5.6, 34, 27, 1), (-26, -5, 40, 4.6, 28, 22, 1), (27, 5, 38, 4.8, 32, 23, 1)): tower(x, y, z, r, h, f, w, flag=r > 5.4)
    for (x, y, r), (u, v, q) in (((17, -8, 6.4), (-11, -14, 5.6)), ((-17, 7, 6.8), (10, 15, 5.2)), ((-26, -5, 4.6), (-11, -14, 5.6)), ((27, 5, 4.8), (10, 15, 5.2))):     # стены от башни до башни, зубцы и снег
        a, b = A(x, y, 0), A(u, v, 0); d = unit(b - a); a, b = a + d * r * 1.02, b - d * q * 1.02; z = A(0, 0, 1); m.beam(a + z * 57, b + z * 57, 4, 24, 'Pale', bevel=0); m.beam(a + z * 70, b + z * 70, 6, 3, 'Snow', bevel=0)
    for sy in (1, -1): pane((-1.5 * sy + 1.5, sy * 13.6, 46), sy * math.pi / 2, 7, 13)
    for x, y, d, l, r in ((-24, 15, (-.3, .16, 1), 66, 7.4), (-31, 9, (-.55, .1, 1), 40, 5.0), (26, 13, (.28, .12, 1), 58, 6.8), (32, -3, (.5, -.1, 1), 40, 5.0)): n1 = len(m.t); m.crystal((x, y, 34), d, l, r, ('Ice2', 'Pale'), 'Body', sides=6, neck=.76, mirror=False); recol(m, n1, icy)
    m.crystal((0, 0, 143), (0, 0, 1), 14, 3.0, ('Glow', 'Glow'), 'Body', sides=6, neck=.4, mirror=False)
    # замёрзший водопад с двух сторон
    n0 = len(m.t)
    for dx, r, c, dz in ((0, 3.4, 'Glow', 0), (-4.2, 3.0, 'Pale', -3), (4.4, 2.8, 'Ice', -5), (-7.4, 2.0, 'Ice', -12), (7.6, 1.9, 'Pale', -14)): m.pipe(spline([(dx * .6, -17, 50 + dz), (dx * .8, -26, 46 + dz), (dx, -31, 30 + dz * .6), (dx * 1.2, -36, 14), (dx * 1.4, -42, 0)]), steps([r * .7, r, r, r * 1.1, r * 1.5]), [c], 'Body', 'fall', n=6, sides=4, squash=.8, tip=False)
    m.stone((0, -44, 0), (17, 9, 2.6), 'SnowB', 3, 16, flat=-.05, top='Pale', topn=.5); m.copy(n0, (0, 0, 180))
    # лес у подножия и на уступах
    for i, (x, y, z, h) in enumerate(((-24, -40, 0, 20), (-33, -37, 0, 15), (25, -41, 0, 17), (47, -16, 0, 19), (51, -5, 0, 14), (-48, 14, 0, 20), (-45, 25, 0, 15), (30, 37, 0, 18), (-26, 40, 0, 16))): minifir(m, (x, y, z), h, h * .42, seed=i)
    ground(m)

K.done()
