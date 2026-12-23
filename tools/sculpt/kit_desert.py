"""Мир «пустыня»: 12 предметов одного набора. Замысел: песок съел город зверей, и город понемногу просыпается. Красный песчаник, белёный известняк и расписные пояса: лазурит, золото, бирюза.
Земля, небо и туман здесь золотистые, поэтому декор держится на терракоте, густой зелени и белом камне. Синий с бирюзовыми и золотыми полосами есть только у того, во что можно врезаться.
Сверху на всём лежит светлый песок. Идущий по трассе видит сторону +Y, поэтому обе стороны лицевые; вал лицом к дороге стороной −X.
a пальма, которую гнёт ветер: ствол из чешуй, крона из толстых резаных листьев, гроздья фиников; b кактус-великан в цвету, руки подняты для объятий, в дупле кто-то живёт; c каменная кошка в полосатом платке, колонна под ней утонула в песке по самую шею;
side бархан слоями: красный песчаник, белая жила, сверху песок, на нём расписная тумба и цветущий кактус; bit1 кактусы-ежата в цвету; bit2 расписной кувшин в песке; o1 синий кактус-букет с золотыми иглами; o2 барабаны расписной колонны, съехали набок, знаки светятся; r перекати-поле: клубок веток с полосатой лентой, из середины кто-то смотрит;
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
            u, v = i / K_, (i + 1) / K_; p, q = S(u), S(v); n0, n1 = e(u, .5, sg), e(v, .5, sg) if i < K_ - 1 else S(1) + d * .01; t = e(min(1, v + .02), 1.0, sg) if i < K_ - 1 else None; N = unit(np.cross(q - p, x)); h = -N * th * (1 - .7 * u); h1 = -N * th * (1 - .7 * v)     # толщина и лицо грани по самому листу: у свисшего отвесно лист "вверх" смотрит вбок, и зубья пропадали
            tri(m, cols[0], (p, q, n0), N, 'leaf')
            if t is None: tri(m, cols[2], (p + h, q, n0), -N, 'leaf'); continue
            tri(m, cols[1], (n0, t, n1), N, 'leaf'); tri(m, cols[0], (q, n0, n1), N, 'leaf'); tri(m, cols[2], (p + h, q + h1, n0), -N, 'leaf'); tri(m, cols[2], (q + h1, n0, n1), -N, 'leaf'); tri(m, cols[2], (n0 - N * .06, t - N * .06, n1 - N * .06), -N, 'leaf')

EAR = lambda s: .78 + .22 * s / .3 if s < .3 else 1.02 - (s - .3) / .7     # ухо треугольником

def flower(m, at, n, r, petals=5, cols=('Flower', 'FlowerL'), core='Gold'):
    """Цветок: лепестки чашей, согнутые по жилке, и сердцевина."""
    o, d = A(*at), unit(A(*n)); x = unit(np.cross(d, A(.2, 1, .1))); u = np.cross(d, x)
    for i in range(petals):
        a = TAU * i / petals; R = x * math.cos(a) + u * math.sin(a); S = np.cross(d, R); T = o + R * r + d * r * .6; Q = o + R * r * .5 + d * r * .3; w = r * 1.5 / petals ** .6
        for s in (1, -1): E = Q + S * w * s + d * r * .12; tri(m, cols[i % len(cols)], (o, E, T), d - R * .3, 'petal'); tri(m, 'Flower', (o - d * .16 * r, E, T), R * .5 - d, 'petal')
    m.stone(tuple(o + d * r * .26), (r * .32, r * .32, r * .36), core, 3, 7 if r > .9 else 5, flat=-9)

def heap(m, at, size, seed=1, n=16): m.stone(at, size, shade('dry'), seed, n, flat=-.05, top='Sand', topn=.42)

def mirror(m, n0):
    """Зеркальная копия через плоскость x = 0 всего, что добавлено после n0."""
    m.t += [[t[0], (t[1] * A(-1, 1, 1))[[0, 2, 1]], t[2], t[3]] for t in m.t[n0:]]

def ground(m, z=0.0):
    """Всё, что ушло под пол, прижимается к полу; лежащее на полу дно и вырожденные грани выбрасываются."""
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)
    m.t[:] = [t for t in m.t if t[1][:, 2].max() > z + 1e-3 and np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) > 1e-5]

PAW = [[(-.45, -.98), (.45, -.98), (.92, -.52), (.55, .1), (0, .28), (-.55, .1), (-.92, -.52)]] + [[(x - .13, y - .36), (x + .13, y - .36), (x + .28, y), (x + .13, y + .36), (x - .13, y + .36), (x - .28, y)] for x, y in ((-1.02, .28), (-.4, .78), (.4, .78), (1.02, .28))]     # знак лапы

def sign(m, polys, o, n, k, color='Glow', off=.14, group='sign'):
    """Знак на поверхности: только лицевые грани, чуть приподняты над o вдоль нормали n."""
    N = unit(A(*n)); X = unit(np.cross(A(0, 0, 1) if abs(N[2]) < .9 else A(0, 1, 0), N)); Y = np.cross(N, X)
    for q in polys: r = [A(*o) + N * off + (X * x + Y * y) * k for x, y in q]; [tri(m, color, (r[0], r[i], r[i + 1]), N, group) for i in range(1, len(r) - 1)]

@K.prop(nodes={'Sway': (3.0, 0, 22.4)})
def desert_a(m):
    T = spline([(-3.6, 0, -.4), (-3.2, 0, 5.2), (-1.0, .2, 11.6), (1.8, .1, 17.6), (3.0, 0, 23.0)]); N = 9; tube(m, T, steps([2.2, 1.55, 1.3, 1.15, 1.3]), np.linspace(0, 1, 2 * N + 1), ['TrunkD', 'trunk'], 6, wave=.14, tip=False)
    c = T(1) + A(0, 0, .2); n0 = len(m.t)
    for i in range(7): a = 360 * i / 7 + 12; frond(m, c, a, 10.4 * (1 + .1 * math.cos(math.radians(a)) + .05 * (-1) ** i), 3.1, .42, 1.12, ('GreenL', 'Green', 'GreenD') if i % 2 else ('Green', 'GreenM', 'GreenD'), 5, sweep=.12, th=.9)
    for i in range(4): frond(m, c + A(0, 0, .5), 90 * i + 50, 7.6, 2.6, .95, .95, ('GreenL', 'Green', 'GreenM'), 4, sweep=.12)
    for a in (40, 165, 285): q = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); [m.stone(tuple(c + q * (1.7 + .3 * j) + A(.35 * (j % 2), 0, -1.3 - 1.1 * j)), (.95, .95, 1.0), ('Gold', 'GoldD')[j], j + 1, 7, flat=-9) for j in range(2)]
    m.on(n0); heap(m, (-3.4, 0, 0), (5.0, 4.4, 1.8), 3, 16)
    for a in (150, 260): frond(m, (-3.4, 0, .9), a, 4.8, 1.5, .8, .85, ('GreenL', 'Green', 'GreenD'), 2, th=.5)
    m.turn(0, at=(-.2, 0, 0)); ground(m)

@K.prop
def desert_b(m):
    def R(P, r, n, sides=12):
        S, f = spline(P), steps(r); tube(m, S, f, np.linspace(0, 1, n), [('green', 'green')], sides, star=.13)
        for i in range(2 * n - 3):     # светлые колючки пучками по рёбрам
            s, a = .14 + .74 * i / (2 * n - 4), TAU * (2 * (i * {6: 5, 5: 2, 4: 3}[sides // 2] % (sides // 2)) + 1.5) / sides; d = unit(S(s + .01) - S(s - .01)); x = unit(A(1, 0, 0) - d * d[0]); q = x * math.cos(a) + np.cross(x, d) * math.sin(a); p = S(s) + q * f(s) * .92; t = np.cross(q, d); [tri(m, 'Cream', (p + d * u[0] * .32 + t * u[1] * .32, p + d * w[0] * .32 + t * w[1] * .32, p + q * 1.05), q + d * (u[0] + w[0]) + t * (u[1] + w[1]), 'thorn') for u, w in (((-.6, -1), (1, 0)), ((1, 0), (-.6, 1)), ((-.6, 1), (-.6, -1)))]
    R([(0, 0, -.3), (-.2, 0, 5), (.2, 0, 10), (.5, 0, 14.0)], [2.3, 2.7, 2.75, 2.5, 1.5], 6)
    R([(1.6, 0, 5.0), (4.6, 0, 4.9), (6.4, 0, 6.8), (6.5, .2, 9.6), (6.0, .3, 11.6)], [1.5, 1.6, 1.65, 1.5, .9], 7, 10); R([(-1.6, 0, 6.8), (-4.4, 0, 6.6), (-5.9, 0, 8.2), (-6.0, -.2, 10.4), (-5.4, -.2, 13.2)], [1.4, 1.5, 1.5, 1.4, .8], 7, 10); R([(0, -1.8, 3.4), (0, -4.0, 3.4), (.2, -4.9, 4.8), (.2, -4.9, 6.6)], [1.1, 1.2, 1.15, .7], 4, 8)
    flower(m, (.6, 0, 14.5), (.1, 0, 1), 2.4, 7); flower(m, (5.9, .3, 12.0), (.2, .2, 1), 1.8, 6); flower(m, (-5.3, -.2, 13.5), (-.1, -.2, 1), 1.7, 6); flower(m, (.2, -4.9, 6.9), (0, -.4, 1), 1.5, 5, ('FlowerL', 'Flower')); flower(m, (1.5, 1.75, 11.4), (.7, 1, .5), 1.5); flower(m, (-1.6, -1.45, 11.8), (-.8, -.8, .6), 1.4, 5, ('FlowerL', 'Flower')); flower(m, (-1.8, 2.3, 4.6), (-.6, 1, .4), 1.3, 5, ('FlowerL', 'Flower'))
    for sy in (1, -1): m.cyl((.3, sy * 2.3, 8.2), (.3, sy * 2.95, 8.25), 1.4, 1.4, 'GreenD', 7); sign(m, [[(1.05 * math.cos(TAU * i / 7), 1.05 * math.sin(TAU * i / 7)) for i in range(7)]], (.3, sy * 2.95, 8.25), (0, sy, 0), 1, 'Ink', .06); sign(m, [[(x + .33 * math.cos(TAU * i / 6), .1 + .42 * math.sin(TAU * i / 6)) for i in range(6)] for x in (-.42, .42)], (.3, sy * 2.95, 8.25), (0, sy, 0), 1, 'GlowGold', .14)
    heap(m, (.2, 0, 0), (4.8, 4.4, 1.3), 5, 16); m.stone((-3.2, 2.6, 0), (1.7, 1.5, 1.7), shade('terra'), 8, 10, flat=-.05); m.turn(0, k=.98); ground(m)

@K.prop
def desert_c(m):
    m.lathe([(3.1, -1.2), (2.7, 1.6), (3.15, 1.6), (3.15, 2.5), (2.7, 2.5), (2.6, 3.4), (3.4, 3.4), (3.5, 4.4)], ['Cream', 'Gold', 'Lapis', 'Lapis', 'CreamD', 'Turq', 'Gold'], (0, 0, 0), sides=9); del m.t[-18:]
    n0 = len(m.t); m.box((0, 0, 7.0), (6.6, 6.4, 5.8), 'Cream', bevel=.9, taper=(1.1, .94)); recol(m, n0, lambda c, n, o: tone('cream', n, 1))
    for sx in (1, -1):     # платок в полоску по бокам, уши
        L = [[A(sx * x, y, zz) for x, y in ((3.0, w), (X - .8, w), (X, w - 1.0), (X, 1.0 - w), (X - .8, -w), (3.0, -w))] for zz, X, w in ((10.0, 4.1, 2.5), (8.9, 4.7, 2.7), (7.7, 5.1, 2.8), (6.4, 5.45, 2.95), (5.1, 5.75, 3.1), (3.7, 5.9, 3.2), (2.3, 5.5, 3.0))]
        for i in range(6): [quad(m, ('Gold', 'Lapis')[i % 2], L[i][k], L[i][k + 1], L[i + 1][k + 1], L[i + 1][k], L[i][k] + L[i][k + 1] - A(sx * 5, 0, 2 * L[i][k][2]), 'cloth') for k in range(5)]
        [tri(m, 'Gold', (L[0][0], L[0][k], L[0][k + 1]), (0, 0, 1), 'cloth') for k in range(1, 5)]; [quad(m, 'LapisD', L[i][5], L[i][0], L[i + 1][0], L[i + 1][5], (-sx, 0, 0), 'cloth') for i in range(6)]
        n1 = len(m.t); m.lock([(sx * 2.5, 0, 9.0), (sx * 4.2, 0, 11.4), (sx * 5.0, 0, 14.0)], 2.2, 1.1, (0, 1, 0), ['Cream'], 'Body', 'ear', n=3, w0=.95, peak=.2, mirror=False); recol(m, n1, lambda c, n, o: tone('cream', n, 1))
        for sy in (1, -1): m.lock([(sx * 2.8, sy * .6, 9.4), (sx * 4.2, sy * .8, 11.2), (sx * 4.75, sy * .62, 12.9)], 1.3, .6, (0, 1, 0), ['Turq'], 'Body', 'ear', n=2, w0=.9, peak=.3, mirror=False)
    for sy in (1, -1):
        Y = sy * 3.02; n1 = len(m.t); m.stone((0, sy * 3.4, 5.35), (1.9, 1.5, 1.35), 'Cream', 5, 16, flat=-9); recol(m, n1, lambda c, n, o: tone('cream', n, 1)); m.stone((0, sy * 4.7, 6.05), (.8, .5, .55), 'Flower', 3, 7, flat=-9)
        for sx in (1, -1):     # глаз: чёрная обводка со стрелкой вниз, бирюза, щёлка зрачка
            e = lambda P: [[(x * sx * sy * -1, z) for x, z in P]]; sign(m, e([(-1.35, -.35), (-.2, -.95), (1.0, -.7), (1.5, .35), (.7, 1.05), (-.6, .85)]), (sx * 1.62, Y, 7.95), (0, sy, 0), 1, 'Ink', .1); sign(m, e([(-.6, -.6), (-.85, -2.0), (-.45, -2.1), (.1, -.8)]), (sx * 1.62, Y, 7.95), (0, sy, 0), 1, 'Ink', .1)
            sign(m, e([(-.9, -.2), (-.1, -.62), (.8, -.42), (1.05, .25), (.5, .72), (-.4, .55)]), (sx * 1.62, Y, 7.95), (0, sy, 0), 1, 'Glow', .2); sign(m, e([(-.12, -.6), (.3, -.55), (.4, .65), (-.02, .65)]), (sx * 1.62, Y, 7.95), (0, sy, 0), 1, 'Ink', .28)
        m.badge('Gold', [[(-.7, 0), (0, -1.1), (.7, 0), (0, .8)]], (0, Y, 9.2), (0, sy, 0), thick=.7, bone='Body')
    m.box((0, 0, 10.1), (6.4, 6.6, .9), 'Gold', bevel=0); m.stone((-.2, .1, 10.4), (2.6, 2.6, 1.3), 'Sand', 5, 14, flat=-.05)
    m.turn(0, (-5, 11, 0), (-.8, 0, -.7), about=(0, 0, 0)); heap(m, (0, 0, 0), (5.6, 5.0, 2.0), 6, 20); heap(m, (3.8, -2.4, 0), (2.8, 2.4, 1.0), 9, 10)
    m.box((-4.8, -2.6, .7), (2.4, 2.0, 1.8), 'TerraM', (14, 10, 30), 0); m.box((4.8, 2.6, .5), (1.9, 1.7, 1.5), 'Turq', (-12, 8, 60), 0); m.turn(0, k=.9); ground(m)

def cliff(m, one):
    """Слоистый песчаник обрывом к дороге, сверху на него наползла дюна. one: горб посередине, иначе два горба по краям; торцы у обоих одинаковы."""
    Y = np.linspace(-10.3, 10.3, 10); w = TAU / 20.6; a, b = (.17, -.05) if one else (.02, -.2); Q = [(-4.5, 0, .0), (-4.1, 1.9, .35), (-4.5, 2.3, .35), (-4.2, 3.3, .35), (-3.7, 3.55, .3), (-3.1, 4.7, .25), (-.8, 5.8, 0), (4.5, 0, 0)]
    m.net([[A(x + ((j % 3 - 1) * dx if 0 < j < 9 else 0) + (.5 * (math.cos(w * y) if one else -math.cos(2 * w * y)) if 0 < i < 7 else 0), y, z * (1 + (a * math.cos(w * y) + b * math.cos(2 * w * y)) * (i / 6) ** .7)) for j, y in enumerate(Y)] for i, (x, z, dx) in enumerate(Q)], ['TerraM', 'TerraD', 'TerraL', 'Cream', 'Terra', 'Sand', 'SandM'], 'cliff', ends='TerraM')

@K.prop
def desert_side(m):
    # из обрыва торчит резной камень с лазурной полосой, рядом цветёт кактус
    cliff(m, True); n0 = len(m.t); [m.box((0, 0, z), (q, q, h), c, (0, 0, 0), 0, (k, k)) for z, q, h, c, k in ((1.6, 2.7, 3.2, 'Cream', .86), (2.5, 2.75, .9, 'Lapis', .96), (3.45, 3.0, .7, 'Gold', .9), (4.2, 1.9, .9, 'Cream', .3))]; m.turn(n0, (7, -13, 24), (-3.6, 5.2, 1.7))
    n0 = len(m.t); tube(m, spline([(0, 0, 0), (0, 0, 1.8), (0, 0, 3.4)]), steps([1.1, 1.45, .9]), (0, .5, 1), [('green', 'green')], 8, star=.12); flower(m, (0, 0, 3.75), (-.2, 0, 1), 1.35, 5); m.turn(n0, (0, -8, 0), (-3.5, -4.4, 1.9))
    ground(m)

@K.prop
def desert_side2(m):
    # в седловине между двумя горбами песок отдал большой кувшин, поодаль низкий кактус
    cliff(m, False); n0 = len(m.t); m.turned([(1.6, -1.2), (2.2, .4, 0, .2), (2.0, 1.3, 0, .2), (.9, 2.6), (1.35, 3.2), (0, 2.8)], ('Terra', 'Lapis', 'Cream', 'Gold', 'Ink'), 8); m.turn(n0, (24, -10, 0), (-2.0, .3, 3.6))
    n0 = len(m.t); m.turned([(.9, 0), (1.3, 1.0, .12), (.9, 2.0, .1), (0, 2.5)], lambda i, j, c, v: ('GreenL', 'Green')[j % 2], 8); m.turned([(0, 2.3), (1.0, 3.0, .28, .16), (0, 2.6)], ('FlowerD', 'Flower'), 8, 'petal'); m.turned([(.36, 2.5), (0, 3.2)], ['Gold'], 5); m.turn(n0, (0, -6, 0), (-2.2, 7.4, 4.3)); ground(m)

@K.prop
def desert_bit1(m):
    # шары-кактусы: рёбра через одно светлые, наверху цветок
    for x, y, r, h, n in ((-.5, .1, 1.35, 2.1, 10), (1.25, -.5, .85, 1.3, 8)):
        n0 = len(m.t); m.turned([(r * .7, 0), (r, h * .42, r * .08), (r * .72, h * .84, r * .06), (0, h)], lambda i, j, c, v: (('GreenL', 'Green') if n > 8 else ('Green', 'GreenM'))[j % 2], n)
        q = r * .7; m.turned([(0, h - .12), (q * .85, h + q * .4, q * .25, q * .16), (0, h + .02)], ('FlowerD', 'Flower') if n > 8 else ('Flower', 'FlowerL'), n, 'petal'); m.turned([(q * .34, h), (0, h + q * .48)], ['Gold'], 5); m.turn(n0, (4, -4 if n > 8 else 10, 0), (x, y, 0))     # чашечка снаружи тёмная, лепестки внутри яркие: сверху видно их
    ground(m)

@K.prop
def desert_bit2(m):
    # расписной кувшин лежит в песке, из горла блестит золото
    n0 = len(m.t); m.turned([(.45, -.2), (1.12, .55), (1.24, 1.25, 0, .16), (.62, 2.1), (.55, 2.4), (.86, 2.75)], ('Terra', 'Cream', 'Lapis', 'Terra', 'Gold'), 8); m.turned([(.86, 2.75), (.52, 2.55), (0, 2.5)], ('GoldL', 'Ink'), 8, 'mouth')
    m.turn(n0, (34, 14, 0), (0, .45, .35)); m.puff((0, .4, -.35), (1.8, 1.6, 1.15), ['Sand'], 8, low=.2, n=2, wob=.08); ground(m)

@K.prop
def desert_o1(m):
    P = [('lapis', 'turq')]; R = lambda pts, r, n, sides=12: tube(m, spline(pts), steps(r), np.linspace(0, 1, n), P, sides, star=.13)
    B = (([(0, 0, -.3), (0, 0, 3.4), (.2, 0, 7.0)], [2.6, 3.3, 3.0, 1.9], 5), ([(2.4, .4, 0), (4.2, .3, 3.0), (4.4, 0, 6.2), (3.9, 0, 9.0)], [1.2, 1.7, 1.7, 1.5, .9], 6), ([(-2.4, -.4, 0), (-4.1, -.3, 2.6), (-4.3, 0, 5.2), (-3.9, 0, 7.4)], [1.2, 1.7, 1.7, 1.5, .9], 6), ([(.9, -2.4, 0), (1.3, -3.2, 1.6), (1.2, -3.1, 3.2)], [1.2, 1.5, .9], 4), ([(-1.0, 2.4, 0), (-1.4, 3.2, 1.8), (-1.3, 3.1, 3.8)], [1.2, 1.5, .9], 4))
    for i, (pts, r, n) in enumerate(B):
        R(pts, r, n, 12 if i == 0 else 10 if i < 3 else 8); S, f = spline(pts), steps(r); k = 12 if i == 0 else 10 if i < 3 else 8
        for j in range(k // 2):     # золотые иглы по рёбрам
            for s in ((.36, .66, .92) if i == 0 else (.45, .8) if i < 3 else (.6,)): a = TAU * (2 * j + 1.5) / k; q = A(math.cos(a), -math.sin(a), 0); p = S(s) + q * f(s) * 1.02; m.cyl(p, p + (q + A(0, 0, .5)) * (1.5 if i == 0 else 1.2), .5, 0, 'Gold', 3); del m.t[-7:-6]
    flower(m, (.2, 0, 7.8), (0, 0, 1), 2.3, 6, core='GlowGold'); flower(m, (3.9, 0, 9.4), (0, 0, 1), 1.4, 5, core='GlowGold'); flower(m, (-3.9, 0, 7.8), (0, 0, 1), 1.5, 5, core='GlowGold')
    heap(m, (0, 0, 0), (5.3, 4.2, 1.2), 7, 18); m.turn(0, k=.84); ground(m)

@K.prop
def desert_o2(m):
    def drum(r, h, cols, k, rot, at, sides=10, top='CreamD', cut=0.0):     # барабан колонны: пояс со знаками, верх ровный или сколот наискось
        n0 = len(m.t); C = [(A(math.cos(TAU * (j + .5) / sides), math.sin(TAU * (j + .5) / sides), 0)) for j in range(sides)]; R = [[p * q + A(0, 0, z + (cut * p[0] * r if i == 5 else 0)) for p in C] for i, (q, z) in enumerate(((r, 0), (r, h * .24), (r * 1.07, h * .27), (r * 1.07, h * .73), (r, h * .76), (r, h)))]
        for i in range(5): [quad(m, (cols[0], 'Gold', cols[1], 'Gold', cols[0])[i], R[i][j], R[i][(j + 1) % sides], R[i + 1][(j + 1) % sides], R[i + 1][j], C[j] + C[(j + 1) % sides] + A(0, 0, (0, -2, 0, 2, 0)[i])) for j in range(sides)]
        for q, s, c in ((R[0], -1, 'CreamD'), (R[5], 1, top)): [tri(m, c, (sum(q) / sides, q[j], q[(j + 1) % sides]), (0, 0, s)) for j in range(sides)]
        for sy in (1, -1): sign(m, PAW, (0, sy * r * 1.07 * math.cos(math.pi / sides), h * .5), (0, sy, 0), k, off=.2)
        m.turn(n0, rot, at)
    drum(3.8, 3.5, ('Lapis', 'LapisD'), .86, (3, 0, 0), (-.9, 0, .1)); drum(3.6, 3.4, ('Cream', 'Lapis'), .84, (0, 9, 0), (-.1, .2, 3.6)); drum(3.4, 3.2, ('Lapis', 'LapisD'), .8, (0, -13, 0), (1.0, 0, 6.7), top='Glow', cut=.26)
    n0 = len(m.t); drum(2.5, 2.6, ('Cream', 'Lapis'), .5, (0, 0, 0), (0, 0, 0)); [sign(m, PAW, (0, 0, z), (0, 0, s), 1.2, 'Lapis') for z, s in ((2.6, 1), (0, -1))]; m.turn(n0, (84, 0, 24), (3.5, -1.5, 2.3))
    m.box((-4.3, 2.2, .9), (2.2, 2.0, 2.2), 'Gold', (10, 12, 30), 0); m.box((-4.0, -2.9, .7), (1.8, 1.7, 1.9), 'Turq', (-10, 14, 60), 0); m.box((3.7, 2.6, .8), (2.0, 2.2, 1.9), 'Lapis', (8, -12, 20), 0); heap(m, (0, 0, 0), (5.5, 4.4, 1.0), 11, 18); m.turn(0, k=.92); ground(m)

@K.prop
def desert_r(m):
    rnd = np.random.default_rng(4); c = A(0, 0, 5); n0 = len(m.t); m.stone(tuple(c), (3.6, 3.3, 3.6), 'TrunkD', 5, 20, flat=-9); recol(m, n0, lambda q, n, o: ('TrunkD', 'Trunk', 'TerraD')[int(q[0] * 7 + q[2] * 11 + 90) % 3]); H = lambda x, z, a, b: [(x + a * math.cos(TAU * i / 6), z + b * math.sin(TAU * i / 6)) for i in range(6)]
    for sy in (1, -1): sign(m, [H(0, 0, 2.3, 1.7)], (0, sy * 3.5, 5.1), (0, sy, 0), 1, 'Ink', 0); sign(m, [H(-1.02, 0, .82, .95), H(1.02, 0, .82, .95)], (0, sy * 3.5, 5.1), (0, sy, 0), 1, 'Glow', .15); sign(m, [H(-.9, 0, .22, .7), H(.9, 0, .22, .7)], (0, sy * 3.5, 5.1), (0, sy, 0), 1, 'Ink', .3)     # в клубке кто-то сидит и смотрит
    for i in range(8):     # ветки-кольца вокруг сердцевины, у каждой свой наклон
        a, b = TAU * i / 8 * 2.62 + .3, math.radians((16, 44, 58, 30, 52, 22, 60, 38)[i]); ax = A(math.sin(b) * math.cos(a), math.cos(b), math.sin(b) * math.sin(a)); x = unit(np.cross(ax, A(.3, .2, 1))); u = np.cross(ax, x); r = 4.1 + .3 * (i % 3); ph = rnd.uniform(0, TAU); off = ax * ((1.7, -1.3, .8, -1.9, 1.2, -.6, .4, -1.0)[i])
        at = lambda s: c + off + (x * math.cos(TAU * s + ph) + u * math.sin(TAU * s + ph)) * math.sqrt(max(4, r * r - off @ off)) * (1 + .05 * math.sin(3 * TAU * s + i)); m.pipe(at, lambda s: .5 + .14 * math.sin(TAU * s), [('TerraL', 'TerraM', 'Terra', 'TerraD')[i % 4]], 'Body', 'twig' + str(i), n=9, sides=3, tip=False); del m.t[-6:]
        if i % 2 == 0: p = at(.3); q = unit(p - c); t = unit(at(.32) - at(.3)); m.cyl(p, p + (q * .35 + t) * 1.5, .42, 0, 'TerraD', 3)
    for i in range(14):     # полосатая лента, намоталась по дороге
        a, b = (TAU * (i + s) / 14 for s in (0, 1)); q = [[A(4.72 * math.cos(t) * (k and .93 or 1), y, 5 + 4.72 * math.sin(t) * (k and .93 or 1)) for y, k in ((-.95 + .5 * math.sin(t), 0), (.95 + .5 * math.sin(t), 0))] for t in (a, b)]; o = (q[0][0] + q[1][1]) / 2 - c; o[1] = 0; h = [[p - unit((p - c) * A(1, 0, 1)) * .35 for p in r_] for r_ in q]; col = ('Lapis', 'Gold')[i % 2]
        quad(m, col, q[0][0], q[0][1], q[1][1], q[1][0], o, 'band'); quad(m, 'LapisD', q[0][0], q[1][0], h[1][0], h[0][0], (0, -1, 0), 'band'); quad(m, 'LapisD', q[0][1], q[1][1], h[1][1], h[0][1], (0, 1, 0), 'band'); quad(m, 'LapisD', h[0][0], h[0][1], h[1][1], h[1][0], -o, 'band')
    for d in ((.75, .75, .3), (-.6, -.8, .6), (.4, -.6, -.8)): d = unit(A(*d)); flower(m, tuple(c + d * 4.1), tuple(d), 1.5, 5)
    P = np.concatenate([t[1] for t in m.t]); k = 5.15 / np.linalg.norm((P - c) * A(1, 0, 1), axis=1).max(); m.turn(0, k=k, about=(0, 0, 5))

@K.prop
def desert_s(m):
    N = 24; R = (6.0, 5.4, 4.5, 3.6, 2.8, 2.05, 1.4); Z = (0, .74, .5, .66, .42, .5, .22); tw = (0, .06, .42, .9, 1.45, 2.1, 2.9); M = len(R)     # четыре гряды винтом сбегают к тёмной дыре
    G = [[A(R[i] * (1 + (0, .035, 0, -.03)[j % 4]) * math.cos(TAU * j / N + tw[i]), R[i] * (1 + (0, .035, 0, -.03)[j % 4]) * math.sin(TAU * j / N + tw[i]), Z[i] + (0 if i == 0 else (.05, -.02, -.2, -.02)[j % 4] * (1 if i < 6 else .4))) for j in range(N)] for i in range(M)]
    for i in range(M - 1):
        for j in range(N): k = (j + 1) % N; c = ('SandD', 'SandD', 'TerraM', 'TerraM')[j % 4] if i == 0 else ('Sand', 'SandM', 'TerraD', 'TerraM')[j % 4] if i < 4 else ('SandM', 'SandD', 'Ink', 'TerraD')[j % 4]; m.t += [[c, np.array(P), [{'Body': 1.0}] * 3, 'swirl'] for P in ((G[i][j], G[i][k], G[i + 1][k]), (G[i][j], G[i + 1][k], G[i + 1][j]))]     # гребни нависают, поэтому лицо грани по обходу, а не "вверх"
    for j in range(N): tri(m, 'Ink', (A(0, 0, .06), G[-1][j], G[-1][(j + 1) % N]), (0, 0, 1), 'swirl')
    ground(m)

@K.prop
def desert_gate(m):
    from mathutils.bvhtree import BVHTree
    B = 'Body'
    # фенёк лепится мордой в -Y у нуля, потом встаёт на правый пьедестал мордой наружу (+X); левый зеркалом
    n0 = len(m.t); ang = [math.radians(72 - 36 * k) for k in range(10)]; T_ = lambda n: tone('terra', A(-n[1], n[0], n[2]), 1)
    def rings(R, col):     # чистая оболочка по кольцам из 10 точек
        for i in range(len(R) - 1): [quad(m, col(i, k), R[i][k], R[i][(k + 1) % 10], R[i + 1][(k + 1) % 10], R[i + 1][k], R[i][k] + R[i][(k + 1) % 10] + R[i + 1][k] + R[i + 1][(k + 1) % 10] - 2 * (sum(R[i]) + sum(R[i + 1])) / 10, 'fox') for k in range(10)]
    rings([[A(w * math.cos(a), y, (zt + zb) / 2 + (zt - zb) / 2 * math.sin(a) * 1.05) for a in ang] for y, w, zt, zb in ((4.6, 2.6, 20.6, 15.6), (2.8, 4.5, 22.6, 13.8), (-.3, 5.3, 23.0, 13.2), (-3.1, 4.2, 21.3, 13.4), (-4.2, 2.3, 18.5, 13.9), (-6.0, 1.5, 17.3, 14.4), (-6.7, .8, 16.7, 15.2))], lambda i, k: 'Cream' if k in (2, 3, 4, 5, 6) and i > 1 or k in (3, 4, 5) and i > 0 else 'fox')
    z_ = [A(2.6 * math.cos(a), 4.6, 18.1 + 2.6 * math.sin(a)) for a in ang]; [tri(m, 'fox', (z_[0], z_[k], z_[k + 1]), (0, 1, 0), 'fox') for k in range(1, 9)]
    P = np.concatenate([t[1] for t in m.t[n0:]]); bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)])
    rings([[A(w * math.cos(a), c + d * math.sin(a), z) for a in ang] for z, c, w, d in ((0, 1.2, 4.6, 4.4), (2.6, 1.3, 5.2, 4.9), (6.8, .8, 4.3, 4.1), (11.2, -.3, 3.2, 3.1), (15.0, .3, 3.0, 2.8))], lambda i, k: 'Cream' if k in (3, 4, 5) and i > 1 or k == 4 and i == 1 else 'fox')
    n1 = len(m.t); m.stone((3.9, .5, 3.9), (2.6, 4.3, 4.4), 'fox', 3, 14, flat=-9); m.pipe(spline([(1.6, -2.2, 10.0), (1.9, -3.7, 5.0), (1.9, -4.3, .4)]), steps([1.5, 1.4, 1.15]), ['fox'], B, 'leg', n=3, sides=5, tip=False); del m.t[-10:]; m.stone((1.9, -4.7, .8), (1.7, 2.2, 1.3), 'TrunkD', 4, 12, flat=-9); m.stone((4.3, -3.0, .8), (1.7, 2.4, 1.3), 'TrunkD', 6, 12, flat=-9); mirror(m, n1); recol(m, n0, lambda c, n, o: T_(n) if o == 'fox' else 'CreamD' if n[2] < -.45 else o)
    m.lathe([(3.6, 0), (4.3, .3), (3.9, 1.4)], ['Lapis', 'Turq'], (0, -.1, 10.6), (14, 0, 0), 8); del m.t[-16:]; m.lathe([(3.3, 0), (3.9, .3), (3.4, 1.2)], ['Gold'], (0, 0, 12.2), (14, 0, 0), 8); del m.t[-16:]     # ожерелье
    n1 = len(m.t); m.lock([(2.2, .6, 19.6), (4.6, 1.2, 25.4), (6.0, 4.0, 32.2)], 4.7, 1.2, (1, 0, .2), ['Terra'], B, 'ear', n=4, prof=EAR); recol(m, n1, lambda c, n, o: tone('terra', A(-n[1], n[0], n[2]), 1)); m.lock([(3.3, .5, 20.6), (5.6, 1.0, 25.2), (6.7, 3.4, 30.2)], 3.2, .9, (1, 0, .2), ['Turq', 'Gold'], B, 'ear', n=3, prof=EAR, border=.66)
    q, qn = (A(*v) for v in bvh.ray_cast((14, -1.8, 18.7), (-1, 0, 0))[:2]); n1 = len(m.t); sign(m, [[(-1.9, -.1), (-.4, -.95), (1.3, -.5), (1.9, .5), (.5, 1.0), (-1.0, .8)], [(1.0, -.4), (2.6, -2.0), (3.1, -1.6), (1.8, .2)]], tuple(q), qn, 1.05, 'Ink', .3); sign(m, [[(-1.1, -.05), (-.2, -.6), (.9, -.3), (1.2, .35), (.3, .62), (-.6, .5)]], tuple(q), qn, 1.15, 'Glow', .45); sign(m, [[(-.1, -.5), (.35, -.45), (.4, .35), (-.05, .5)]], tuple(q), qn, 1.25, 'Ink', .6); mirror(m, n1)
    m.stone((0, -6.7, 16.4), (1.1, .8, .85), 'Ink', 3, 9, flat=-9); m.crystal((0, -3.2, 20.6), (0, -.5, 1), 2.6, .9, ('GlowGold', 'GlowGold'), B, sides=4, neck=.4, mirror=False)
    n1 = len(m.t); m.lathe([(1.85, 0), (2.05, .3), (1.9, 1.2)], ['Gold'], (1.9, -3.6, 3.2), (-8, 0, 0), 6); del m.t[-12:]; mirror(m, n1)
    m.turn(n0, (0, 0, 90), (38.6, 0, 14))
    # хвост: вверх вдоль спины, дугой над дорогой, кончик ложится под солнце
    T = spline([(35.4, 0, 16.5), (34.9, 0, 21.5), (32.2, 0, 28.0), (26.2, 0, 33.2), (18.8, 0, 34.0), (12.2, 0, 30.8), (6.6, 0, 27.4), (-.4, 0, 27.6)]); tube(m, T, steps([1.7, 2.1, 2.9, 3.9, 4.3, 3.6, 2.4, 1.0]), [0, .1, .2, .28, .36, .44, .47, .56, .59, .68, .72, .8, .9, 1], ['terra', 'terra', 'terra', 'terra', 'terra', 'gold', 'terra', 'gold', 'terra', 'gold', 'cream', 'cream', 'cream'], 8, x=(0, 1, 0), up=1)
    # пьедестал-пилон
    m.box((38.6, 0, .9), (13.0, 19, 1.8), 'CreamD', bevel=0); n1 = len(m.t); m.box((38.6, 0, 6.2), (12.4, 17.4, 9.2), 'Terra', bevel=0, taper=(.9, .9)); recol(m, n1, lambda c, n, o: 'Terra' if abs(n[1]) > .7 else 'TerraM'); m.box((38.6, 0, 11.3), (11.9, 16.6, 1.0), 'Lapis', bevel=0); m.box((38.6, 0, 12.1), (11.7, 16.2, .8), 'Gold', bevel=0); m.box((38.6, 0, 13.25), (12.9, 18.6, 1.6), 'Cream', bevel=.4)
    for sy in (1, -1): sign(m, PAW, (38.6, sy * 8.32, 6.0), (0, sy * 1.0, .1), 2.4, off=.3); [m.box((38.6 + dx, sy * 8.2, 6.0), (1.3, 1.4, 8.2), 'CreamD', bevel=0) for dx in (-4.9, 4.9)]
    for x, y, r, h in ((42.6, -9.4, 2.2, 3.0), (35.4, 9.6, 2.6, 2.4), (41.8, 9.2, 3.0, 2.0)): heap(m, (x, y, 0), (min(r, 44.8 - x if x > 40 else x - 32.2), r * 1.3, h), int(r * 10), 10)
    mirror(m, 0)
    # солнце
    N = 12; C = A(0, 0, 35.8)
    for sy in (1, -1):
        v = [A(math.cos(TAU * j / N), 0, math.sin(TAU * j / N)) for j in range(N)]; R = [[C + p * r + A(0, sy * y, 0) for p in v] for r, y in ((7.2, 0), (6.9, 1.7), (5.6, 2.0), (5.2, 1.5))]
        for i, c in enumerate(('GoldD', 'Gold', 'GoldD')): [quad(m, c, R[i][j], R[i][(j + 1) % N], R[i + 1][(j + 1) % N], R[i + 1][j], v[j] * (1 if i == 0 else -.3) + A(0, sy, 0), 'sun') for j in range(N)]
        [tri(m, 'GlowGold', (C + A(0, sy * 1.7, 0), R[3][j], R[3][(j + 1) % N]), (0, sy, 0), 'sun') for j in range(N)]; sign(m, PAW, tuple(C + A(0, sy * 1.8, -.3)), (0, sy, 0), 3.0, 'GoldD', .2)
    for i in range(9): a = math.radians(-14 + 208 * i / 8); d = A(math.cos(a), 0, math.sin(a)); p = C + d * 6.7; x = np.cross(d, A(0, 1, 0)); L = 3.3 if i % 2 == 0 else 2.0; m.faces([p + x * 1.45 + A(0, .7, 0), p - x * 1.45 + A(0, .7, 0), p - x * 1.45 - A(0, .7, 0), p + x * 1.45 - A(0, .7, 0), p + d * L], [(0, 1, 2, 3), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], 'Gold')
    ground(m)

@K.prop
def desert_big(m):
    from mathutils.bvhtree import BVHTree
    B = 'Body'; wall = lambda c, n, o: 'Terra' if abs(n[1]) > .7 else 'TerraL' if n[0] < 0 else 'TerraM'
    # ступени храма: стена с пилястрами и поясом, белый карниз, песок на уступах
    z = 0; T = ((100, 76, 21), (80, 60, 20), (60, 45, 19), (43, 31, 17))
    for i, (w, d, h) in enumerate(T):
        n0 = len(m.t); m.box((0, 0, z + h / 2), (w, d, h), 'Terra', bevel=0, taper=(.94, .94)); recol(m, n0, wall); m.box((0, 0, z + h * .68), (w * .968, d * .968, h * .15), ('Turq', 'Lapis')[i % 2], bevel=0); m.box((0, 0, z + h - 1), (w * .99, d * .99, 3.6), 'Cream', bevel=0, taper=(1.02, 1.02))
        for sy in (1, -1):
            for s in (1, -1):
                for k in range(2 if i < 2 else 1): x = s * (w * (.44 - .15 * k)); m.box((x, sy * d * .487, z + h * .3), (w * .045 + 1, 3.0, h * .62), 'CreamD', bevel=0) if k == 0 else None; x2 = s * w * (.365 - .13 * k); (sign(m, [[(-1.9, -4.2), (1.9, -4.2), (1.9, 1.6), (0, 4.2), (-1.9, 1.6)]], (x2, sy * d * .487, z + h * .3), (0, sy, 0), h / 21, 'GlowGold', .6) if i < 3 else None)
        if i < 2: [sign(m, [[(-2.4, -4.6), (2.4, -4.6), (2.4, 1.8), (0, 4.8), (-2.4, 1.8)]], (s * w * .487, y, z + h * .3), (s, 0, 0), h / 21, 'GlowGold', .6) for s in (1, -1) for y in ((-26, -13, 13, 26) if i == 0 else (-22, 22))]
        z += h
    for x, y, zz, r, sd in ((-40, 33, 21, 9, 3), (41, -32, 21, 8, 4), (31, 25, 41, 7, 5), (-32, -24, 41, 7, 6), (-46, -36, 0, 14, 7), (47, 37, 0, 13, 8)): heap(m, (x, y, zz), (r * 1.2, r, r * .62), sd, 10)
    # святилище с двумя входами, солнце в полумесяце
    n0 = len(m.t); m.box((0, 0, z + 11), (29, 21, 22), 'Terra', bevel=0, taper=(.86, .86)); recol(m, n0, wall); m.box((0, 0, z + 20), (27, 20, 3), 'Lapis', bevel=0); m.box((0, 0, z + 23.6), (31, 24, 4.4), 'Cream', bevel=1.2, taper=(1.06, 1.06)); top = z + 25.6
    for sy in (1, -1): m.box((0, sy * 10.4, z + 8), (13, 3, 16.4), 'Gold', bevel=0, taper=(.84, 1)); m.box((0, sy * 11.2, z + 7), (8.6, 3, 13.4), 'Glow', bevel=0, taper=(.84, 1)); [m.cyl((x, sy * 12.6, z), (x, sy * 12.6, z + 19), 2.0, 1.7, 'Cream', 6) for x in (-10.4, 10.4)]
    C = A(0, 0, top + 22); N = 14
    for sy in (1, -1):
        v = [A(math.cos(TAU * j / N), 0, math.sin(TAU * j / N)) for j in range(N)]; R = [[C + p * r + A(0, sy * y, 0) for p in v] for r, y in ((13.5, 0), (13, 3.2), (10.8, 3.6), (10.4, 2.8))]
        for i, c in enumerate(('GoldD', 'Gold', 'GoldD')): [quad(m, c, R[i][j], R[i][(j + 1) % N], R[i + 1][(j + 1) % N], R[i + 1][j], v[j] * (1 if i == 0 else -.3) + A(0, sy, 0), 'sun') for j in range(N)]
        [tri(m, 'GlowGold', (C + A(0, sy * 3.2, 0), R[3][j], R[3][(j + 1) % N]), (0, sy, 0), 'sun') for j in range(N)]; sign(m, PAW, tuple(C + A(0, sy * 3.3, -.4)), (0, sy, 0), 5.4, 'GoldD', .5)
    n0 = len(m.t); m.pipe(spline([(0, 0, top + 3.0), (11, 0, top + 5.5), (19.4, 0, top + 14.5), (21, 0, top + 26), (16.5, 0, top + 37)]), steps([4.8, 4.8, 4.0, 2.7, .4]), ['Cream'], B, 'horn', n=7, sides=6); recol(m, n0, lambda c, n, o: tone('cream', n, 1)); mirror(m, n0)
    # баран: морда в -Y у нуля, потом разворот наружу
    n0 = len(m.t); ST = ((14, 10, 8, -14), (5, 13.6, 12.6, -15), (-5, 14.2, 13.4, -15.6), (-12.5, 12.6, 9.6, -15.6), (-19.5, 9.6, 3.6, -16.6), (-26, 8.6, -1.2, -18.4), (-31.6, 8.0, -4.6, -18.4), (-35, 4.6, -8.2, -15.4))
    R = [[A(w * math.cos(a), y, (zt + zb) / 2 + (zt - zb) / 2 * math.sin(a) * 1.05) for a in (math.radians(72 - 36 * k) for k in range(10))] for y, w, zt, zb in ST]
    for i in range(7): [quad(m, 'Gold' if k == 9 and i > 2 else 'CreamD' if k in (3, 4, 5) else 'Cream', R[i][k], R[i][(k + 1) % 10], R[i + 1][(k + 1) % 10], R[i + 1][k], R[i][k] + R[i][(k + 1) % 10] - 2 * A(0, R[i][k][1], (ST[i][2] + ST[i][3]) / 2), 'ram') for k in range(10)]
    [tri(m, 'Cream', (R[7][0], R[7][k], R[7][k + 1]), (0, -1, 0), 'ram') for k in range(1, 9)]
    P = np.concatenate([t[1] for t in m.t[n0:]]); bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); on = lambda y, z: bvh.ray_cast((60, y, z), (-1, 0, 0))[0]
    m.lathe([(23, 0), (22, 4), (20.5, 5), (20.2, 22), (18, 34)], ['Cream', 'Cream', 'Terra', 'CreamD'], (0, 9, -60), sides=8); del m.t[-16:]
    for x, y, zz, r in ((0, -9.0, 12.4, 5.4), (4.6, -5.5, 13.4, 5.2), (-4.6, -5.5, 13.4, 5.2), (0, -3, 15.6, 5.6)): m.stone((x, y, zz), (r, r, r * .8), 'CreamD', 5, 10, flat=-9, top='Cream', topn=.3)     # завитки шерсти между рогами
    for i, (zz, r) in enumerate(((-15.5, 18.0), (-21.5, 19.6), (-27.5, 20.8))): m.lathe([(r * 1.02, 0), (r * 1.08, .8), (r * 1.0, 6.4)], [('Gold', 'Lapis', 'Turq')[i]], (0, 6.4 + 1.4 * i, zz - 3), (6, 0, 0), 8); del m.t[-16:]     # ожерелье закрывает шею
    m.stone((0, -34.6, -8.2), (3.9, 1.9, 2.5), 'Flower', 3, 9, flat=-9); sign(m, [[(x - .5, -.5), (x + .5, -.5), (x + .35, .55), (x - .35, .55)] for x in (-1.5, 1.5)], (0, -35.85, -8.9), (0, -1, 0), 1, 'Ink', .35)
    H = spline([(4.5, -1, 7), (15, 6, 17.5), (21, 14, 13), (23, 16, 0), (24, 8, -10.5), (25, -4, -11), (26.5, -10, -2), (27, -5, 5.5), (27.5, 2, 3)]); n1 = len(m.t); tube(m, H, steps([7.6, 8.0, 7.6, 7.0, 6.2, 5.2, 4.2, 3.0, 1.4]), np.linspace(0, 1, 13), ['gold', 'terra'], 6, wave=.05, up=1, x=(0, 1, 0))
    q, qn = (A(*v) for v in bvh.ray_cast((60, -15.2, -.4), (-1, 0, 0))[:2]); qn = tuple(unit(qn + A(0, -.15, .1))); sign(m, [[(-5, -.8), (-1.2, -3), (3.6, -1.8), (5.2, 1.4), (1.2, 3), (-3, 2.4)]], tuple(q), qn, 1.3, 'Ink', .9); sign(m, [[(-3.2, -.4), (-.8, -1.9), (2.6, -1.1), (3.6, 1.0), (.8, 2.0), (-1.8, 1.5)]], tuple(q), qn, 1.4, 'Glow', 1.4); sign(m, [[(-.4, -1.6), (1.1, -1.4), (1.3, 1.3), (-.1, 1.7)]], tuple(q), qn, 1.4, 'Ink', 1.8)
    S = [A(*on(y, zz)) for y, zz in ((-34.0, -13.0), (-30.5, -14.2), (-26.0, -14.4), (-22.0, -12.8), (-19.5, -10.2))]; [quad(m, 'Ink', a + A(.6, -.3, w), a + A(.6, -.3, -w), b2 + A(.6, -.3, -v), b2 + A(.6, -.3, v), (1, -.2, 0), 'mouth') for a, b2, w, v in zip(S, S[1:], (.8, .8, .8, .7), (.8, .8, .7, .2))]; mirror(m, n1)
    m.badge('Gold', [[(-5, 0), (0, -7.4), (5, 0), (0, 7.4)]], (0, -15.4, 7.2), (0, -.72, .7), thick=2, bone=B); sign(m, [[(-3.2, 0), (0, -5.0), (3.2, 0), (0, 5.0)]], (0, -15.4, 7.2), (0, -.72, .7), 1, 'Turq', 1.6)
    m.lock([(0, -28, -17), (0, -29, -25), (0, -25, -32)], 3.8, 3.2, (0, -1, 0), ['Gold', 'Lapis'], B, 'beard', n=3, border=.66, w0=.9, mirror=False)
    m.turn(n0, (0, 0, 90), (45, 0, 60)); m.copy(n0, (0, 0, 180))
    # лестница, вода, обелиски, пальмы
    n0 = len(m.t)
    for i in range(9):
        h, y, w = 77 * (i + 1) / 9, 48 - 4.0 * i, 14 - .35 * i; c = ('Cream', 'CreamD')[i % 2]; P = lambda x, dy, zz: A(x * w, y - dy, max(0, zz)); quad(m, c, P(-1, 0, h - 9), P(1, 0, h - 9), P(1, 0, h), P(-1, 0, h), (0, 1, 0)); quad(m, 'Cream', P(-1, 0, h), P(1, 0, h), P(1, 5, h), P(-1, 5, h), (0, 0, 1)); [quad(m, 'CreamD', P(s, 0, 0), P(s, 0, h), P(s, 5, h), P(s, 5, 0), (s, 0, 0)) for s in (1, -1)]
    for dx, c, r in ((0, 'Glow', 2.7), (-3.7, 'Turq', 2.0), (3.7, 'TurqL', 2.0)): m.pipe(spline([(dx, 13, 78.5), (dx, 17, 77), (dx, 31, 50), (dx * 1.1, 44, 22), (dx * 1.5, 53, 1.0)]), steps([r, r, r, r, r * 1.6]), [c], B, 'fall', n=5, sides=4, squash=.8, tip=False); del m.t[-8:]
    m.stone((0, 57, 0), (19, 10, 1.8), 'TurqD', 3, 14, flat=-.05, top='Turq', topn=.4)
    for x in (-23, 23): m.box((x, 50, 2), (10, 10, 4), 'CreamD', bevel=0); m.box((x, 50, 17), (6.4, 6.4, 27), 'Terra', bevel=0, taper=(.72, .72)); m.box((x, 50, 21), (6.0, 6.0, 3), 'Lapis', bevel=0); m.cyl((x, 50, 30.4), (x, 50, 36), 3.4, 0, 'GlowGold', 4, spin=.5)
    for x, y, h, sd in ((-37, 47, 26, 1), (38, 49, 31, 2)):
        T_ = spline([(x, y, 0), (x + 1, y, h * .5), (x + 3.5 * (-1) ** sd, y, h)]); m.pipe(T_, steps([1.7, 1.2, 1.1]), ['Trunk'], B, 'palm', n=3, sides=4, tip=False); del m.t[-8:]; o = T_(1)
        for i in range(7): a = TAU * i / 7 + sd; d = A(math.cos(a), math.sin(a), 0); s = A(-d[1], d[0], 0); L = h * .46; M = o + d * L * .5 + A(0, 0, L * .22); E = o + d * L - A(0, 0, L * .42); [(tri(m, ('GreenL', 'Green')[i % 2], (o, M + s * L * .2 * k - A(0, 0, L * .12), M), (0, 0, 1), 'palm'), tri(m, ('GreenL', 'Green')[i % 2], (M, M + s * L * .2 * k - A(0, 0, L * .12), E), (0, 0, 1), 'palm'), tri(m, 'GreenD', (o, M + s * L * .2 * k - A(0, 0, L * .12), E), (0, 0, -1), 'palm')) for k in (1, -1)]
    m.copy(n0, (0, 0, 180)); ground(m)

K.done()
