"""Мир «пустыня»: 12 предметов одного набора. Замысел: песок съел город зверей, и город понемногу просыпается. Красный песчаник, белёный известняк и расписные пояса: лазурит, золото, бирюза.
Земля, небо и туман здесь золотистые, поэтому декор держится на терракоте, густой зелени и белом камне. Синий с бирюзовыми и золотыми полосами есть только у того, во что можно врезаться.
Сверху на всём лежит светлый песок. Идущий по трассе видит сторону +Y, поэтому обе стороны лицевые; вал лицом к дороге стороной −X.
a пальма, которую гнёт ветер: ствол из чешуй, крона из толстых резаных листьев, гроздья фиников; b кактус-великан в цвету, руки подняты для объятий, в дупле кто-то живёт; c колонна с кошачьей мордой, утонула в песке по самую шею;
side бархан с острым гребнем и рябью; bit1 кактусы-ежата в цвету; bit2 расписной кувшин в песке; o1 синий кактус-букет с золотыми иглами; o2 барабаны расписной колонны, съехали набок, знаки светятся; r перекати-поле: клубок веток вокруг тёмной сердцевины;
s воронка зыбучего песка: спираль тянет к тёмной дыре; gate два фенька-изваяния спина к спине, хвосты сошлись над дорогой и качают солнце; big ступенчатый храм, по бокам две бараньи головы с закрученными рогами, по лестницам бежит вода, наверху солнце в полумесяце."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('desert', {'Sand': '#FFE7AE', 'SandM': '#EBA24A', 'SandD': '#C46A30', 'TerraL': '#FFA268', 'Terra': '#E2653B', 'TerraM': '#B94431', 'TerraD': '#7B2A35', 'Cream': '#FFF7E2', 'CreamD': '#E8C598',
    'GreenL': '#A4EA58', 'Green': '#37B963', 'GreenM': '#168A62', 'GreenD': '#0D5956', 'Trunk': '#B56C3E', 'TrunkD': '#6A3331', 'LapisL': '#77A8FF', 'Lapis': '#2F63EA', 'LapisD': '#1D2E94', 'TurqL': '#A4FFEA', 'Turq': '#24CFBD', 'TurqD': '#107F90',
    'GoldL': '#FFF1A0', 'Gold': '#FFC72C', 'GoldD': '#E07F1A', 'FlowerL': '#FFC4DB', 'Flower': '#FF4A8C', 'FlowerD': '#B2205E', 'Ink': '#2A1630', 'Glow': '#7DFFE9', 'GlowGold': '#FFEA70'})
TAU = 2 * math.pi
PAL = {'terra': ('TerraL', 'Terra', 'TerraM', 'TerraD'), 'cream': ('Cream', 'Cream', 'CreamD', 'CreamD'), 'green': ('GreenL', 'Green', 'GreenM', 'GreenD'), 'lapis': ('LapisL', 'Lapis', 'Lapis', 'LapisD'), 'turq': ('TurqL', 'Turq', 'Turq', 'TurqD'), 'gold': ('GoldL', 'Gold', 'Gold', 'GoldD'),
    'trunk': ('Trunk', 'Trunk', 'Trunk', 'TrunkD'), 'sand': ('Sand', 'Sand', 'SandM', 'SandD'), 'flower': ('FlowerL', 'Flower', 'Flower', 'FlowerD'), 'dark': ('TerraD', 'TerraD', 'Ink', 'Ink'), 'dry': ('Sand', 'SandM', 'SandD', 'TrunkD')}

def tri(m, c, P, out, group='hard'):
    P = np.array(P, float); P = P[[0, 2, 1]] if np.cross(P[1] - P[0], P[2] - P[0]) @ A(*out) < 0 else P; m.t.append([c, P, [{'Body': 1.0}] * 3, group])

def quad(m, c, a, b, d, e, out, group='hard'): tri(m, c, (a, b, d), out, group); tri(m, c, (a, d, e), out, group)

def recol(m, n0, f):
    """Перекрашивает грани после n0: f(центр, нормаль, цвет) -> цвет."""
    for t in m.t[n0:]: P = t[1]; t[0] = f(P.mean(0), unit(np.cross(P[1] - P[0], P[2] - P[0])), t[0])

def spline(P):
    """Плавная кривая через точки: at(s), s от 0 до 1."""
    P = [A(*p) for p in P]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; N = len(P) - 1
    def at(s):
        i = max(0, min(int(s * N), N - 1)); t = s * N - i; a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def steps(V): return lambda s: float(np.interp(s, np.linspace(0, 1, len(V)), V))

def tone(pal, n, up=0):
    """Тон грани: свет слева и сверху. up сдвигает на ступень светлее."""
    v = -.7 * n[0] + .55 * n[2]; i = 0 if n[2] > .7 else 1 if v > .1 else 2 if v > -.45 else 3; return PAL[pal][max(0, i - up)]

def shade(pal, up=0): return lambda c, n: tone(pal, n, up)

def tube(m, at, r, cuts, cols, sides=8, wave=0.0, star=0.0, group='tube', tip=True, up=0, x=(1, 0, 0), flat=1.0):
    """Труба по кривой at(s): cuts доли колец, cols палитра каждого пояса (по кругу). wave кольца толще через одно (чешуя ствола), star рёбра кактуса, tip закругляет конец точкой."""
    G, C = [], []; x = A(*x)
    for i, s in enumerate(cuts):
        c = at(s); d = unit(at(min(1, s + .01)) - at(max(0, s - .01))); x = unit(x - d * (x @ d)); u = np.cross(x, d); k = r(s) * (1 + (wave if i % 2 else -wave)); C.append(c)
        G.append([c + (x * math.cos(TAU * (j + .5) / sides) + u * flat * math.sin(TAU * (j + .5) / sides)) * k * (1 + (star if j % 2 else -star)) for j in range(sides)])
    end = C[-1] + unit(C[-1] - C[-2]) * r(cuts[-1]) * .5
    for i in range(len(G) - 1 + tip):
        for j in range(sides):
            k = (j + 1) % sides; a = G[i]; b = G[i + 1] if i + 1 < len(G) else None; o = (a[j] + a[k]) / 2 - C[i]; o = o - (C[min(i + 1, len(C) - 1)] - C[i]) * .0 if b else o + (end - C[i]) * .6; q = cols[i % len(cols)]
            for P in ([(a[j], a[k], b[k]), (a[j], b[k], b[j])] if b else [(a[j], a[k], end)]):
                n = unit(np.cross(P[1] - P[0], P[2] - P[0])); n = n if n @ o > 0 else -n; col = q[j % len(q)] if isinstance(q, tuple) else q; tri(m, tone(col, n, up) if col in PAL else col, P, o, group)

def frond(m, at, yaw, L, W, rise, drop, cols=('GreenL', 'Green', 'GreenD'), K_=5, th=.7, sweep=0.0):
    """Пальмовый лист: дуга вниз, края крупными зубьями, сверху светлая полоса вдоль жилы, снизу тень. sweep: ветер сносит кончик вбок."""
    a = math.radians(yaw); d, x, o = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0), A(*at); U = A(0, 0, 1)
    S = lambda u: o + d * L * (u - .12 * u * u) + U * L * (rise * u - drop * u ** 2.2) + x * sweep * L * u * u; w = lambda u: W * (.35 + .65 * math.sin(math.pi * min(1, .16 + u * .86)) ** .8) * (1 - .35 * u)
    e = lambda u, k, sg: S(u) + x * sg * w(u) * k - U * w(u) * k * .42 + d * L * .07 * k
    for sg in (1, -1):
        for i in range(K_):
            u, v = i / K_, (i + 1) / K_; p, q = S(u), S(v); n0, n1 = e(u, .5, sg), e(v, .5, sg) if i < K_ - 1 else S(1) + d * .01; t = e(min(1, v + .02), 1.0, sg) if i < K_ - 1 else None; h = A(0, 0, -th) * (1 - .7 * u); h1 = A(0, 0, -th) * (1 - .7 * v)
            tri(m, cols[0], (p, q, n0), U, 'leaf')
            if t is None: tri(m, cols[2], (p + h, q, n0), -U, 'leaf'); continue
            tri(m, cols[1], (n0, t, n1), U, 'leaf'); tri(m, cols[0], (q, n0, n1), U, 'leaf'); tri(m, cols[2], (p + h, q + h1, n0), -U, 'leaf'); tri(m, cols[2], (q + h1, n0, t), -U, 'leaf'); tri(m, cols[2], (q + h1, t, n1), -U, 'leaf')

def flower(m, at, n, r, petals=5, cols=('Flower', 'FlowerL'), core='Gold'):
    """Цветок: толстые лепестки чашей и сердцевина."""
    o, d = A(*at), unit(A(*n)); x = unit(np.cross(d, A(.2, 1, .1))); u = np.cross(d, x)
    for i in range(petals): a = TAU * i / petals; R = x * math.cos(a) + u * math.sin(a); m.lock([o, o + R * r * .6 + d * r * .25, o + R * r + d * r * .62], r * .42, r * .16, tuple(d - R * .3), [cols[i % len(cols)]], 'Body', 'petal', n=2, w0=.5, peak=.55, mirror=False); del m.t[-4:]
    m.stone(tuple(o + d * r * .28), (r * .3, r * .3, r * .34), core, 3, 8, flat=-9)

def heap(m, at, size, seed=1, n=16): m.stone(at, size, shade('dry'), seed, n, flat=-.05, top='Sand', topn=.42)

def ground(m, z=0.0):
    """Всё, что ушло под пол, прижимается к полу."""
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)

PAW = [[(-.62, -.95), (.62, -.95), (.95, -.35), (.5, .18), (-.5, .18), (-.95, -.35)]] + [[(x - .24, y - .32), (x + .24, y - .32), (x + .26, y + .2), (x, y + .42), (x - .26, y + .2)] for x, y in ((-.98, .42), (-.36, .82), (.36, .82), (.98, .42))]     # знак лапы

def sign(m, polys, o, n, k, color='Glow', thick=.3): m.badge(color, [[(x * k, y * k) for x, y in q] for q in polys], o, n, thick=thick, bone='Body')

@K.prop
def desert_a(m):
    T = spline([(-3.2, 0, -.4), (-2.6, 0, 4.6), (-.4, .2, 10), (2.0, .1, 15.2), (3.0, 0, 20.4)]); N = 12; tube(m, T, steps([1.95, 1.4, 1.15, 1.05, 1.2]), np.linspace(0, 1, 2 * N + 1), ['TrunkD', 'trunk'], 7, wave=.13)
    c = T(1) + A(0, 0, .2)
    for i in range(7): frond(m, c, 360 * i / 7 + 12, 10.4 * (1 + .1 * math.cos(math.radians(360 * i / 7 + 12)) + .05 * (-1) ** i), 2.7, .42, 1.12, ('GreenL', 'Green', 'GreenD') if i % 2 else ('Green', 'GreenM', 'GreenD'), 5, sweep=.12)
    for i in range(4): frond(m, c + A(0, 0, .5), 90 * i + 50, 7.6, 2.3, .95, .95, ('GreenL', 'Green', 'GreenM'), 4, sweep=.12)
    for a, l in ((40, 2.2), (165, 2.8), (285, 2.4)):
        q = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); [m.stone(tuple(c + q * (1.5 + .3 * j) + A(.35 * (j % 2), 0, -1.2 - .8 * j)), (.75, .75, .8), ('Gold', 'GoldD', 'Gold')[j], j + 1, 8, flat=-9) for j in range(3)]
    heap(m, (-3.0, 0, 0), (4.8, 4.2, 1.7), 3, 18)
    for a in (150, 250, 20): frond(m, (-3.2, 0, .8), a, 4.4, 1.2, .75, .85, ('GreenL', 'Green', 'GreenD'), 3, th=.4)
    m.turn(0, at=(-.4, 0, 0)); ground(m)

@K.prop
def desert_b(m):
    R = lambda *a, n=7, **k: tube(m, *a[:2], np.linspace(0, 1, n), [('green', 'green')], 12, star=.13, **k)
    R(spline([(0, 0, -.3), (-.2, 0, 5), (.2, 0, 10), (.5, 0, 14.0)]), steps([2.3, 2.7, 2.75, 2.5, 1.5]), n=7)
    R(spline([(1.6, 0, 5.0), (4.6, 0, 4.9), (6.4, 0, 6.8), (6.5, .2, 9.6), (6.0, .3, 11.6)]), steps([1.5, 1.6, 1.65, 1.5, .9]), n=7); R(spline([(-1.6, 0, 6.8), (-4.4, 0, 6.6), (-5.9, 0, 8.2), (-6.0, -.2, 10.4), (-5.4, -.2, 13.2)]), steps([1.4, 1.5, 1.5, 1.4, .8]), n=7); R(spline([(0, -1.8, 3.4), (0, -4.0, 3.4), (.2, -4.9, 4.8), (.2, -4.9, 6.6)]), steps([1.1, 1.2, 1.15, .7]), n=5)
    flower(m, (.6, 0, 14.5), (.1, 0, 1), 2.3, 6); flower(m, (5.9, .3, 12.0), (.2, .2, 1), 1.7); flower(m, (-5.3, -.2, 13.5), (.1, -.3, 1), 1.6); flower(m, (.2, -4.9, 6.9), (0, -.4, 1), 1.4, cols=('FlowerL', 'Flower')); flower(m, (1.7, 2.2, 10.6), (.5, 1, .5), 1.3); flower(m, (-2.2, -1.7, 11.8), (-.8, -.8, .6), 1.2, cols=('FlowerL', 'Flower'))
    for sy in (1, -1): m.cyl((.3, sy * 2.3, 8.2), (.3, sy * 2.95, 8.25), 1.35, 1.35, 'GreenD', 7); m.cyl((.3, sy * 2.6, 8.2), (.3, sy * 3.05, 8.25), 1.05, 1.05, 'Ink', 7); [m.cyl((x, sy * 2.9, 8.35), (x, sy * 3.15, 8.36), .3, .3, 'GlowGold', 5) for x in (-.15, .75)]
    heap(m, (.2, 0, 0), (4.8, 4.4, 1.3), 5, 18); m.stone((-3.2, 2.6, 0), (1.7, 1.5, 1.7), shade('terra'), 8, 12, flat=-.05); m.turn(0, k=.98); ground(m)

@K.prop
def desert_c(m):
    m.lathe([(3.1, -1.2), (2.7, 1.6), (3.1, 1.6), (3.1, 2.4), (2.65, 2.4), (2.6, 3.4), (3.3, 3.4), (3.4, 4.3)], ['Cream', 'Gold', 'Lapis', 'Lapis', 'CreamD', 'Turq', 'Gold'], (0, 0, 0), sides=10)
    n0 = len(m.t); m.box((0, 0, 7.0), (6.6, 5.0, 5.6), 'Cream', bevel=1.0, taper=(1.12, 1.0)); recol(m, n0, lambda c, n, o: tone('cream', n))
    for sx in (1, -1):     # платок в полоску по бокам, уши
        for i in range(4): m.box((sx * 3.85, 0, 4.9 + 1.25 * i), (1.3, 5.4 - .3 * i, 1.25), ('Lapis', 'Gold')[i % 2], (0, 0, 0), .15)
        n1 = len(m.t); m.lock([(sx * 2.7, 0, 9.0), (sx * 4.2, 0, 11.4), (sx * 4.6, 0, 13.6)], 1.9, 1.0, (0, 1, 0), ['Cream'], 'Body', 'ear', n=3, w0=.95, peak=.2, mirror=False); recol(m, n1, lambda c, n, o: tone('cream', n))
        for sy in (1, -1): m.lock([(sx * 2.9, sy * .55, 9.4), (sx * 4.1, sy * .75, 11.2), (sx * 4.4, sy * .3, 12.8)], 1.15, .55, (0, 1, 0), ['Turq'], 'Body', 'ear', n=2, w0=.9, peak=.3, mirror=False)
    for sy in (1, -1):
        Y = sy * 2.6; m.box((0, sy * 2.9, 5.9), (3.2, 1.9, 2.0), 'Cream', (0, 0, 0), .5, (.8, .75)); m.stone((0, sy * 3.9, 6.75), (.65, .4, .45), 'Flower', 3, 8, flat=-9)
        for sx in (1, -1):
            m.badge('Ink', [[(-1.15, -.5), (.1, -.75), (1.3, .1), (.4, .75), (-.8, .5)], [(.9, -.2), (2.4, .1), (2.3, .5), (1.0, .4)]] if sx * sy < 0 else [[(1.15, -.5), (.8, .5), (-.4, .75), (-1.3, .1), (-.1, -.75)], [(-.9, -.2), (-1.0, .4), (-2.3, .5), (-2.4, .1)]], (sx * 1.65, Y, 8.0), (0, sy, 0), thick=.35, bone='Body'); m.badge('Turq', [[(-.7, -.3), (.1, -.45), (.7, .1), (.2, .45), (-.5, .3)]], (sx * 1.6, Y + sy * .1, 8.02), (0, sy, 0), thick=.4, bone='Body')
        m.badge('Gold', [[(-.7, .0), (0, -1.0), (.7, .0), (0, 1.0)]], (0, Y, 9.3), (0, sy, 0), thick=.5, bone='Body')
    m.box((.2, 0, 10.2), (5.4, 4.6, 1.0), 'TerraM', (0, 4, 0), .2); m.stone((-.4, .1, 10.6), (2.3, 2.0, 1.1), 'Sand', 5, 14, flat=-.1)
    m.turn(0, (-4, 10, 0), (-.6, 0, -.6), about=(0, 0, 0)); heap(m, (0, 0, 0), (5.6, 5.0, 2.0), 6, 22); heap(m, (3.6, -2.4, 0), (2.8, 2.4, 1.0), 9, 12)
    m.box((-4.6, -2.6, .7), (2.4, 2.0, 1.8), 'TerraM', (14, 10, 30), .3); m.box((4.8, 2.4, .5), (1.9, 1.7, 1.5), 'CreamD', (-12, 8, 60), .25); ground(m)

@K.prop
def desert_side(m):
    X = (-4.5, -3.7, -2.7, -1.6, 1.2, 4.5); Z0 = (0, 1.7, 3.4, 5.2, 3.4, 0); Y = np.linspace(-10.3, 10.3, 11); w = TAU / 20.6     # крутой склон к дороге рябью, гребень острый и вьётся
    g = lambda i, y, q=0: A(X[i] + (0 if i in (0, 5) else (.9 * math.sin(w * y + .6) + .3 * q * (i < 3))), y, Z0[i] * (1 + .26 * math.sin(w * y + 2.2) + .07 * math.sin(3 * w * y)))
    for n, (a, b) in enumerate(zip(Y, Y[1:])):
        for i in range(5): p, q, r, s = g(i, a, n % 2), g(i + 1, a, n % 2), g(i + 1, b, (n + 1) % 2), g(i, b, (n + 1) % 2); U = (.7 * (i - 2.2), 0, 1); c = ('SandD', 'SandM', 'SandD', 'Sand', 'SandM')[i]; tri(m, c, (p, q, r), U, 'dune' + str(i > 2)); tri(m, c, (p, r, s), U, 'dune' + str(i > 2))
    for y, s in ((-10.3, -1), (10.3, 1)): [tri(m, 'SandD', (g(0, y), g(i, y), g(i + 1, y)), (0, s, 0), 'cap') for i in (1, 2, 3, 4)]
    m.box((-3.6, 5.6, 1.2), (2.6, 3.0, 2.8), 'TerraM', (12, -14, 24), 0, (.94, .94)); m.box((-3.75, 5.5, 1.9), (2.8, 3.2, .7), 'Turq', (12, -14, 24), 0); m.box((-3.9, 2.6, .5), (1.6, 1.7, 1.6), 'Cream', (-16, 10, 50), 0)
    for y, h, r in ((-4.6, 3.6, 1.1), (-6.4, 2.2, .85)): tube(m, spline([(-4.0, y, 0), (-4.1, y, h * .5), (-4.0, y, h)]), steps([r * .8, r, r * .7]), (0, .5, 1), [('green', 'green')], 8, star=.12); flower(m, (-4.0, y, h + r * .35), (-.3, 0, 1), r * .8, 3)
    ground(m)

@K.prop
def desert_bit1(m):
    for x, y, r, h in ((-.5, 0, 1.15, 1.9), (1.1, -.4, .75, 1.2)): tube(m, spline([(x, y, 0), (x, y, h * .5), (x, y, h)]), steps([r * .85, r * 1.1, r * .6]), (0, .5, 1), [('green', 'green')], 10, star=.12)
    flower(m, (-.5, 0, 2.3), (0, 0, 1), .95, 4); m.stone((1.1, -.4, 1.6), (.4, .4, .4), 'Flower', 2, 8, flat=-9); m.stone((.1, 1.2, 0), (1.0, .8, .7), shade('terra'), 5, 9, flat=-.05); ground(m)

@K.prop
def desert_bit2(m):
    m.lathe([(.55, 0), (1.15, .8), (1.2, 1.5), (.6, 2.3), (.55, 2.6), (.9, 2.9)], ['Terra', 'Cream', 'Lapis', 'Terra', 'Gold'], (0, 0, .1), (0, 24, 0), 8); m.lathe([(.78, 0), (.76, .06)], ['Ink'], (1.15, 0, 2.72), (0, 24, 0), 7)
    for sy in (1, -1): m.pipe([(.55, sy * 1.05, 1.5), (1.0, sy * 1.75, 2.1), (.98, sy * .5, 2.5)], lambda s: .2, ['TerraM'], 'Body', 'handle', n=2, sides=3, tip=False)
    m.stone((0, .1, 0), (2.0, 1.7, .75), 'SandM', 4, 12, flat=-.05, top='Sand', topn=.4); ground(m)

@K.prop
def desert_o1(m):
    P = [('lapis', 'turq')]; R = lambda pts, r, n, sides=12: tube(m, spline(pts), steps(r), np.linspace(0, 1, n), P, sides, star=.13)
    B = (([(0, 0, -.3), (0, 0, 3.4), (.2, 0, 7.0)], [2.6, 3.3, 3.0, 1.9], 5), ([(2.4, .4, 0), (4.2, .3, 3.0), (4.4, 0, 6.2), (3.9, 0, 9.0)], [1.2, 1.7, 1.7, 1.5, .9], 6), ([(-2.4, -.4, 0), (-4.1, -.3, 2.6), (-4.3, 0, 5.2), (-3.9, 0, 7.4)], [1.2, 1.7, 1.7, 1.5, .9], 6), ([(.9, -2.4, 0), (1.3, -3.2, 1.6), (1.2, -3.1, 3.2)], [1.2, 1.5, .9], 4), ([(-1.0, 2.4, 0), (-1.4, 3.2, 1.8), (-1.3, 3.1, 3.8)], [1.2, 1.5, .9], 4))
    for i, (pts, r, n) in enumerate(B):
        R(pts, r, n, 12 if i == 0 else 10 if i < 3 else 8); S, f = spline(pts), steps(r); k = 12 if i == 0 else 10 if i < 3 else 8
        for j in range(k // 2):     # золотые иглы по рёбрам
            for s in ((.36, .66, .92) if i == 0 else (.45, .8) if i < 3 else (.6,)): a = TAU * (2 * j + 1.5) / k; q = A(math.cos(a), -math.sin(a) if False else math.sin(a), 0); p = S(s) + q * f(s) * 1.05; m.cyl(p, p + (q + A(0, 0, .5)) * (1.5 if i == 0 else 1.1), .34, 0, 'Gold', 3); del m.t[-6:-3]
    flower(m, (.2, 0, 7.8), (0, 0, 1), 2.3, 6, core='GlowGold'); flower(m, (3.9, 0, 9.4), (0, 0, 1), 1.4, 5, core='GlowGold'); flower(m, (-3.9, 0, 7.8), (0, 0, 1), 1.5, 5, core='GlowGold')
    heap(m, (0, 0, 0), (5.3, 4.2, 1.2), 7, 18); ground(m)

@K.prop
def desert_o2(m):
    def drum(r, h, cols, sides=12, top='CreamD'): m.lathe([(r * .94, 0), (r, .3), (r, h * .3), (r * 1.05, h * .3), (r * 1.05, h * .7), (r, h * .7), (r, h - .3), (r * .94, h)], [cols[0], cols[0], 'Gold', cols[1], 'Gold', cols[0], cols[0]], sides=sides); del m.t[-sides:]; [tri(m, top, (A(0, 0, h), A(r * .94 * math.cos(TAU * j / sides), r * .94 * math.sin(TAU * j / sides), h), A(r * .94 * math.cos(TAU * (j + 1) / sides), r * .94 * math.sin(TAU * (j + 1) / sides), h)), (0, 0, 1)) for j in range(sides)]
    def marks(r, h, k): [sign(m, PAW, (0, sy * r * 1.03, h * .5 - .1), (0, sy, 0), k) for sy in (1, -1)]
    n0 = len(m.t); drum(3.7, 3.4, ('Lapis', 'LapisD')); marks(3.7, 3.4, .62); m.turn(n0, (4, 0, 8), (-1.0, 0, .2))
    n0 = len(m.t); drum(3.5, 3.4, ('Cream', 'Lapis')); marks(3.5, 3.4, .62); m.turn(n0, (0, 9, -6), (-.2, .2, 3.6))
    n0 = len(m.t); drum(3.3, 3.0, ('Lapis', 'LapisD'), top='Cream'); marks(3.3, 3.0, .55); m.turn(n0, (0, -14, 10), (.9, 0, 6.8))
    n0 = len(m.t); drum(2.5, 2.6, ('Cream', 'Lapis')); [sign(m, PAW, (0, 0, z), (0, 0, s), .7) for z, s in ((2.6, 1), (0, -1))]; m.turn(n0, (84, 0, 28), (3.2, -1.6, 2.2))
    m.box((-4.3, 2.0, .9), (2.2, 2.0, 2.0), 'Gold', (10, 12, 30), .3); m.box((-3.9, -2.9, .7), (1.8, 1.7, 1.6), 'Lapis', (-10, 14, 60), .3); heap(m, (0, 0, 0), (5.5, 4.4, 1.0), 11, 20); ground(m)

@K.prop
def desert_r(m):
    rnd = np.random.default_rng(4); c = A(0, 0, 5); n0 = len(m.t); m.stone(tuple(c), (3.2, 3.0, 3.2), 'TrunkD', 5, 20, flat=-9); recol(m, n0, lambda q, n, o: 'Ink' if (q[0] + q[2]) % 2 < 1 else 'TrunkD')
    for i in range(11):     # ветки-кольца вокруг сердцевины, у каждой свой наклон
        a, b = TAU * i / 11 + rnd.uniform(-.2, .2), math.radians((20, 55, 80, 35, 68)[i % 5]) * (-1) ** i; ax = A(math.sin(b) * math.cos(a), math.cos(b), math.sin(b) * math.sin(a)); x = unit(np.cross(ax, A(.3, .2, 1))); u = np.cross(ax, x); r = 4.0 + .75 * (i % 3) / 2; ph = rnd.uniform(0, TAU); off = ax * rnd.uniform(-1.2, 1.2)
        at = lambda s: c + off + (x * math.cos(TAU * s + ph) + u * math.sin(TAU * s + ph)) * math.sqrt(max(4, r * r - off @ off)) * (1 + .05 * math.sin(3 * TAU * s + i)); m.pipe(at, lambda s: .36 + .1 * math.sin(TAU * s), [('Gold', 'SandM', 'GoldD', 'SandD')[i % 4]], 'Body', 'twig' + str(i), n=11, sides=3, tip=False)
        for s in (.15, .6): p = at(s); q = unit(p - c); t = unit(at(s + .02) - at(s)); m.cyl(p, p + (q * .35 + t) * 1.3, .3, 0, 'Trunk', 3)
    for d in ((.7, .55, .4), (-.6, -.5, .6), (.1, .7, -.7), (-.3, -.75, -.5)): d = unit(A(*d)); flower(m, tuple(c + d * 4.3), tuple(d), 1.3, 4)
    P = np.concatenate([t[1] for t in m.t]); k = 5 / np.linalg.norm((P - c) * A(1, 0, 1), axis=1).max(); m.turn(0, k=k, about=(0, 0, 5))

@K.prop
def desert_s(m):
    N, M = 18, 6; R = (6.0, 5.0, 3.9, 2.9, 1.95, 1.1); Z = (0, .72, .5, .62, .36, .3); tw = (0, .1, .55, 1.1, 1.75, 2.5)     # спиральные гряды сбегают к тёмной дыре
    G = [[A(R[i] * (1 + (.04 if j % 3 else -.03)) * math.cos(TAU * j / N + tw[i]), R[i] * (1 + (.04 if j % 3 else -.03)) * math.sin(TAU * j / N + tw[i]), Z[i] + (0 if i == 0 else (.08, -.16, .0)[j % 3])) for j in range(N)] for i in range(M)]
    for i in range(M - 1):
        for j in range(N): k = (j + 1) % N; c = 'SandD' if i == 0 else ('Sand', 'SandM', 'TerraD')[j % 3] if i < 4 else ('SandM', 'SandD', 'Ink')[j % 3]; quad(m, c, G[i][j], G[i][k], G[i + 1][k], G[i + 1][j], (0, 0, 1), 'swirl')
    for j in range(N): tri(m, 'Ink', (A(0, 0, .12), G[-1][j], G[-1][(j + 1) % N]), (0, 0, 1), 'swirl')
    ground(m)

K.done()
