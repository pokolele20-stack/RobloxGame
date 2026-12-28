"""Двор питомцев у дороги. Главная мысль: логово это спящий снежный зверь, вход в него пасть с тёплым светом, над входом нос и закрытые глаза.
Остальное вокруг пухлое и низкое, чтобы питомцев было видно отовсюду: лежанка-корзина, кормушка из бревна, ограда с лапами на столбиках, горка, мяч.
Перед в -Y, пол z = 0. Высота горки считается той же формулой, что в src/shared/Yard.luau (Yard.high): по ней ходят лапы."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('yard', {'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Snow3': '#A3C6F2', 'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#4A2A20', 'Red': '#E8414F', 'Red2': '#A3264A', 'Gold': '#FFC53A', 'Rope': '#E6CB92', 'Rope2': '#C79E5E',
    'Cream': '#FFF0D2', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Nose': '#2B3460', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Fish': '#6FC4F2', 'Fish2': '#E9F7FF', 'Berry': '#F2356C', 'Leaf': '#36A468', 'Night': '#31204A', 'Path': '#C3D8F2', 'Path2': '#AEC8EA', 'Straw': '#EDC468', 'Straw2': '#C8903E', 'Ice': '#A6E6FF', 'Ice2': '#5FB8EE', 'Glow': '#FFB347', 'GlowWarm': '#FFD98A', 'GlowIce': '#7FF1FF'})
def drift(m, x, y, a, b, c, seed=1, rot=0): m.puff((x, y, 0), (a, b, c), lambda i, j, p, v: 'Snow' if v[2] > .45 else 'Snow2', 9, (0, 0, rot), low=-.12, n=3, wob=.13, seed=seed)
def log(m, a, b, r, c='Log2', sides=8):
    a, b = A(*a), A(*b); d = unit(b - a); m.cyl(a, b, r, r * .96, c, sides, bevel=r * .16); m.cyl(b - d * .02, b + d * .06, r * .74, r * .7, 'End', sides); m.cyl(a + d * .02, a - d * .06, r * .74, r * .7, 'End', sides)

def yard_den(m):
    """Логово: спит большой снежный зверь, положил морду на лапы. Пасть это вход, изнутри тёплый свет. Уши торчком, на носу снежинка."""
    white = lambda i, j, p, v: 'Snow' if v[2] > .3 else 'Snow2' if v[2] > -.1 or p[2] > 2.4 else 'Snow3'
    m.puff((0, 4.2, 0), (11.6, 9.6, 11.4), white, 14, low=-.06, n=5, wob=.05, seed=3)                         # туловище
    m.puff((0, -3.2, 5.2), (8.4, 6.2, 6.6), white, 14, low=-.8, n=6, wob=.03, seed=5)                          # голова
    for s in (1, -1):
        m.puff((s * 6.2, -1.4, 10.6), (2.5, 1.5, 3.3), white, 9, (0, s * 20, 0), low=-.6, n=4, seed=6)         # уши
        m.puff((s * 6.35, -2.5, 10.7), (1.45, .7, 2.1), ['Red'], 8, (0, s * 20, 0), low=-.5, n=3, seed=6)
        m.puff((s * 7.6, -8.2, 0), (3.1, 4.3, 2.9), white, 10, (0, 0, s * -14), low=-.1, n=4, wob=.05, seed=8)  # лапы
        for i in (-1, 0, 1): m.ball((s * 7.0 + i * 1.25, -11.9 + abs(i) * .5, .9), (.62, .7, .7), 'Snow2')
        for k in range(6):                                                                                      # закрытый глаз: дуга ресниц
            a = math.radians(-75 + 30 * k); p = A(s * 4.3 + 1.35 * math.sin(a), -8.6 + .34 * abs(s * 4.3 + 1.35 * math.sin(a) - s * 3.6), 7.7 - .75 * math.cos(a)); q = A(s * 4.3 + 1.35 * math.sin(a + .53), -8.6 + .34 * abs(s * 4.3 + 1.35 * math.sin(a + .53) - s * 3.6), 7.7 - .75 * math.cos(a + .53))
            if k < 5: m.beam(p, q, .5, .46, 'Nose', up=(0, -1, 0), bevel=.1)
        m.ball((s * 5.9, -7.4, 5.6), (1.0, .5, .62), 'Red')                                                   # щёки
    m.puff((0, -9.0, 8.3), (1.75, 1.15, 1.15), ['Nose'], 9, low=-.8, n=4); m.ball((-.5, -9.95, 8.9), (.4, .2, .22), 'Snow')
    # вход: бревенчатая арка, за ней темнота и огонёк
    R = 3.7; N = 9; P = [A(R * math.cos(math.pi * i / (N - 1)), 0, 2.4 + R * math.sin(math.pi * i / (N - 1))) for i in range(N)]
    m.lathe([(0, 0), (R, 0)], ['Night'], (0, -9.35, 2.4), (90, 0, 0), 16); m.box((0, -9.2, 1.2), (2 * R, .3, 2.4), 'Night', bevel=0)
    m.lathe([(0, 0), (2.5, 0)], ['Glow'], (0, -9.45, 2.0), (90, 0, 0), 12); m.lathe([(0, 0), (1.45, 0)], ['GlowWarm'], (0, -9.52, 1.7), (90, 0, 0), 10)
    for i, (a, b) in enumerate(zip([A(R, 0, 0)] + P, P + [A(-R, 0, 0)])): d = unit(b - a); m.beam(a - d * .15 + A(0, -9.0, 0), b + d * .15 + A(0, -9.0, 0), 2.2, 1.25, ('Log2', 'Log')[i % 2], up=unit((a + b) / 2 - A(0, 0, 1.8)), bevel=.2)
    for i in range(1, N, 2): p = P[i] * 1.0 + A(0, -10.1, 0); m.ball(p, .42, 'Gold')
    m.box((0, -10.6, .28), (7.6, 3.6, .56), 'Log', bevel=.12); [m.box((x, -10.6, .62), (1.7, 3.7, .16), ('Red', 'Cream', 'Red', 'Cream')[i], bevel=0) for i, x in enumerate((-2.7, -.9, .9, 2.7))]
    # табличка-лапа на верёвке сбоку, хвост клубком
    m.puff((8.6, 9.0, 0), (4.6, 3.4, 4.0), white, 10, (0, 0, 28), low=-.1, n=4, wob=.06, seed=11); m.puff((-9.0, 7.0, 0), (4.4, 4.4, 5.4), white, 10, low=-.1, n=4, wob=.06, seed=12)

def yard_bed(m):
    """Лежанка: плетёная корзина с пухлой подушкой. Снаружи 9 в поперечнике, борт низкий, спереди вырез."""
    n = 14
    for ring, z, r in ((0, .5, 4.3), (1, 1.15, 4.5), (2, 1.75, 4.45)):
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            if ring == 2 and abs(math.sin((a + b) / 2) + 1) < .16: continue
            p, q = (A(r * math.cos(t), r * math.sin(t), z + .12 * math.sin(7 * t + ring * 3)) for t in (a, b)); d = unit(q - p) * .12; m.cyl(p - d, q + d, .47, .47, ('Rope', 'Rope2')[(i + ring) % 2], 6, bevel=.08, group='round')
    m.puff((0, 0, .5), (4.15, 4.15, 1.0), lambda i, j, p, v: 'Red2' if v[2] < .5 else 'Red', 12, low=-.2, n=4); m.puff((0, 0, 1.36), (1.0, 1.0, .3), ['Gold'], 8, low=0, n=2)
    for i in range(6): a = i * math.pi / 3 + .3; m.puff((2.5 * math.cos(a), 2.5 * math.sin(a), 1.16), (.42, .42, .2), ['Cream'], 6, low=0, n=2)

def yard_bowl(m):
    """Кормушка: половина бревна на двух чурбаках, в ней ягоды и рыбины хвостами вверх."""
    P = [[A(x, 1.75 * math.cos(t), 2.5 - 1.5 * math.sin(t)) for t in np.linspace(0, math.pi, 8)] for x in (-5, -1.7, 1.7, 5)]; m.net(P, lambda i, j, c, v: ('Log', 'Log2')[(i + j) % 2], 'log')
    Q = [[A(x, 1.35 * math.cos(t), 2.5 - .9 * math.sin(t)) for t in np.linspace(0, math.pi, 6)] for x in (-4.7, 4.7)]; m.net([r[::-1] for r in Q], "Dark", "log")
    for x in (-5, 5): m.cyl((x - .22, 0, 2.1), (x + .22, 0, 2.1), 1.7, 1.7, 'End', 10, bevel=.1)
    for y in (-1, 1): m.box((0, y * 1.56, 2.52), (9.9, .5, .28), 'End', bevel=.05)
    for x in (-3.4, 3.4): log(m, (x, -1.7, .6), (x, 1.7, .6), .85, 'Log')
    for i, (x, y, r) in enumerate(((-3.7, .2, .7), (-2.7, -.5, .62), (-2.5, .5, .66), (-3.2, -.1, .6), (3.6, -.3, .66), (2.9, .4, .7))): m.ball((x, y, 2.6 + .18 * (i % 3)), r, 'Berry'); m.ball((x, y, 3.2 + .18 * (i % 3)), (.2, .2, .1), 'Leaf')
    for x, t, c in ((-.9, 16, 'Fish'), (.35, -10, 'Fish2'), (1.5, 22, 'Fish')):
        n0 = len(m.t); m.puff((0, 0, 1.4), (.72, .42, 1.8), lambda i, j, p, v, c=c: 'Fish2' if v[1] < -.4 else c, 8, low=-.98, n=5); m.box((0, 0, 3.35), (1.7, .26, .9), 'Blue', bevel=.05, taper=(1.35, 1)); m.turn(n0, (0, t, 0), (x, .1, 1.7))

def yard_rail(m):
    """Секция ограды двора, 10 вдоль X: низкая, чтобы питомцев было видно. Столбики с подушечками лап, жерди провисли, на них снег."""
    for s in (-1, 1):
        m.cyl((s * 2.9, 0, 0), (s * 2.9, 0, 2.7), .62, .54, ('Log', 'Log2')[s > 0], 8, bevel=.1); m.puff((s * 2.9, 0, 2.75), (.95, .8, .62), ['Cream'], 9, low=-.4, n=3); m.box((s * 2.9, 0, 2.3), (1.34, 1.34, .34), 'Red', bevel=.05)
        for y in (-1, 1): m.puff((s * 2.9, y * .72, 2.85), (.3, .14, .22), ['Red'], 6, low=-.9, n=2); [m.ball((s * 2.9 + x, y * .7, 3.18 + (.1 if x == 0 else 0)), (.12, .08, .13), 'Red') for x in (-.3, 0, .3)]
        drift(m, s * 3.1, .2, 1.5, 1.2, .8, 4 + s)
    for z, c in ((1.0, 'Log'), (2.0, 'Log2')): [m.cyl((-5 + 2.5 * i, 0, z + (0, -.12, 0, .1, 0)[i]), (-2.5 + 2.5 * i, 0, z + (0, -.12, 0, .1, 0)[i + 1]), .29, .29, c, 6) for i in range(4)]
    m.puff((.2, 0, 2.2), (1.9, .42, .34), ['Snow'], 8, low=-.2, n=2)

HILL = (11.5, 2.8, 5.0)     # радиус, высота и ровный верх горки, как в Yard.luau
def yard_mound(m):
    """Горка: гладкий снежный холм, с него осматривают двор. Колеи от лапаний и две полосы наката."""
    R, H, P = HILL; prof = [(R - (R - P) * u, H * (.5 - .5 * math.cos(math.pi * u))) for u in np.linspace(0, 1, 8)] + [(P * .5, H + .03), (0, H + .05)]; n0 = len(m.t); m.lathe(prof, ['Snow2'] + ['Snow'] * 8, sides=24, group='round')
    for t in m.t[n0:]:
        c = t[1].mean(0); a = math.atan2(c[1], c[0])
        if abs(a + 1.57) < .2 and 2 < math.hypot(c[0], c[1]) < 10: t[0] = 'Snow3'
    for i in range(5): a = 1.3 * i + .5; m.puff((10.4 * math.cos(a), 10.4 * math.sin(a), 0), (1.6, 1.1, .7), ['Snow'], 8, (0, 0, math.degrees(a) + 90), low=-.1, n=3, wob=.1, seed=i)

@K.prop
def yard_ball(m):
    """Мяч из шерсти: дольки двух цветов и заплатка. Центр в нуле, радиус 1.5."""
    R = 1.5; n = 12; G = [[A(R * math.cos(e) * math.cos(-2 * math.pi * j / n), R * math.cos(e) * math.sin(-2 * math.pi * j / n), R * math.sin(e)) for j in range(n)] for e in np.linspace(-1.5, 1.5, 9)]
    m.net(G, lambda i, j, c, v: 'Gold' if i in (3, 4) else ('Red', 'Red', 'Cream')[j % 3], 'round', loop=True)
    for s in (-1, 1): m.cyl((0, 0, s * 1.46), (0, 0, s * 1.56), .3, .22, 'Gold', 8)

STUFF = {'Stuff': (0, 49, 0)}     # второй узел: сетка не больше двадцати тысяч треугольников
# ---------------------------------------------------------------- двор целиком, одной сеткой на ступень: новичок, обжитой, богатый
# Земля лепится по дорогам самих питомцев (Yard.LIFE): где ходят, утоптано до ровного, где нет, лежит пухлый снег. Числа в осях двора (Plots.yard): x вправо, z от дороги вглубь, 63 на 98.
FLOOR = .45
def at(x, z, y=0.0): return A(-x, z, y)     # точка площадки в осях лепки
RING = [(-4 + 17.5 * math.cos(a), 40 + 20.5 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 25)]
WAYS = [(RING, 1.7), ([(8, 38.5), (9.5, 60.5), (15, 73)], 1.4), ([(12, 26.5), (-3, 22.5), (-15, 37.5), (-11, 50.5), (5, 46.5), (8, 38.5)], 1.3), ([(-4, 40), (-4, 44), (-8.5, 60.5), (-18, 68)], 1.4),
    ([(-13, 19), (-8, 21.5), (13.5, 26)], 1.0), ([(-3.4, 25.5), (-17, 32), (-17.5, 36)], 1.0), ([(-8.6, 46), (-15, 41), (-24.5, 26), (-16, 19), (-13, 19)], 1.0), ([(2, 0), (0, 5), (-3, 25), (-4, 40)], 1.8), ([(8, 38.5), (18, 36.5)], 1.6), ([(-24.5, 27), (-25, 36)], 1.2),
    ([(0, 98), (0, 84), (3, 72), (9.5, 60.5)], 3.0), ([(-31.5, 7), (-8, 8), (5, 14.5), (20, 15.5), (31.5, 7)], 2.0)]     # от калитки к горке, вход с прохода
SPOTS = [((8, 38.5), 4.8), ((-8.5, 60.5), 3.2), ((-4, 40), 3.2), ((-13, 19), 3.0), ((22.5, 36), 5.4), ((-19.3, 76), 11), ((19, 82), 12), ((-28.5, 38.5), 4.8), ((-18, 33), 1.8)]
def seg(p, a, b): d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - d * t)
def away(x, z, more=()):
    """Сколько до края тропы, внутри меньше нуля."""
    p = np.array((x, z), float); return min([min(seg(p, np.array(a, float), np.array(b, float)) for a, b in zip(w, w[1:])) - r for w, r in WAYS] + [np.linalg.norm(p - np.array(c, float)) - r for c, r in SPOTS + list(more)]) + .35 * math.sin(x * 1.1 + 1.7 * math.sin(z * .8))
EDGE = (.35, 2.3)     # край тропы и верх снежного борта
def ground(m, more=(), deep=.5, bank=1.9):
    """Снег двора. Узлы сетки у края тропы сдвинуты на сам край: борт тропы идёт плавной линией, а не ступеньками."""
    X = np.linspace(-31.5, 31.5, 50); Z = np.linspace(0, 98, 77); G = []; D = {}; cell = 1.29; f = lambda x, z: away(x, z, more)
    for i, z0 in enumerate(Z):
        row = []
        for j, x0 in enumerate(X):
            x, z = x0, z0; d = f(x, z)
            for e in EDGE:
                if abs(d - e) < cell * .5 and 0 < i < len(Z) - 1 and 0 < j < len(X) - 1:
                    g = np.array((f(x + .1, z) - f(x - .1, z), f(x, z + .1) - f(x, z - .1))) / .2; k = (e - d) / max(g @ g, .3); x, z = x + np.clip(g[0] * k, -.62, .62), z + np.clip(g[1] * k, -.62, .62); d = f(x, z); break
            D[i, j] = d; u = min(1, max(0, (d - EDGE[0]) / (EDGE[1] - EDGE[0]))); w = u * u * (3 - 2 * u); wave = .5 + .5 * math.sin(x * .33 + 1.3 * math.sin(z * .21)) * math.cos(z * .29 + x * .1); side = min(1, max((abs(x) - 26.7) * min(1, max(0, (z - 13) / 5)), (z - 93.4) * min(1, max(0, (abs(x) - 8) / 4)), 0) / 4.6); side = side * side * (3 - 2 * side) * (.75 + .25 * math.sin(x * .5 + z * .44))
            row.append(at(x, z, FLOOR + w * (.2 + deep * wave) + w * bank * side))
        G.append(row)
    def color(i, j, c, n):
        d = f(-c[0], c[1]); g = math.sin(c[0] * .5 + 1.4 * math.sin(c[1] * .33)) + math.sin(c[1] * .62 + c[0] * .2); return ('Path2' if g > .75 else 'Path') if d < EDGE[0] else 'Snow2' if d < EDGE[1] or n[2] < .84 else 'Snow'
    m.net(G, color, 'round')
    rim = G[0] + [r[-1] for r in G[1:]] + G[-1][-2::-1] + [r[0] for r in G[-2::-1]]; m.net([[p, A(p[0], p[1], -.4)][::-1] for p in rim], 'Snow2', 'edge')     # борт по кругу: снаружи двор не пустой
def put(m, f, x, z, yaw=0.0, k=1.0, y=FLOOR): n0 = len(m.t); f(m); m.turn(n0, (0, 0, yaw), at(x, z, y), k)     # yaw в градусах, 0: лицом к дороге
def nest(m):
    """Соломенная лежанка: примятый круг и валик из жгутов."""
    m.puff((0, 0, 0), (4.4, 4.4, .34), lambda i, j, p, v: 'Straw' if (i + j) % 3 else 'Straw2', 16, low=0, n=4)
    for i in range(14):
        a, b = 2 * math.pi * i / 14, 2 * math.pi * (i + 1.25) / 14; r = 4.25 + .18 * math.sin(i * 2.1); m.cyl((r * math.cos(a), r * math.sin(a), .24), (r * math.cos(b), r * math.sin(b), .3 + .08 * (i % 2)), .36, .3, ('Straw2', 'Straw')[i % 2], 6, group='round')
    for i in range(16): a = i * 2.4; r = 1 + 3 * ((i * .618) % 1); m.beam((r * math.cos(a), r * math.sin(a), .33), (r * math.cos(a) + 1.1 * math.cos(a * 3), r * math.sin(a) + 1.1 * math.sin(a * 3), .4), .16, .1, 'Straw2', bevel=0)
def rug(m, r=5.2, warm=True):
    for i, (q, c) in enumerate(((1, 'Red2'), (.88, 'Red'), (.62, 'Cream'), (.5, 'Red'), (.2, 'Gold'))): m.cyl((0, 0, 0), (0, 0, .1 + .035 * i), r * q, r * q, c, 20)
    for i in range(20): a = 2 * math.pi * i / 20; m.beam((r * .98 * math.cos(a), r * .98 * math.sin(a), .05), (r * 1.1 * math.cos(a), r * 1.1 * math.sin(a), .05), .3, .1, 'Cream', bevel=0)
def burrow(m):
    """Яма, которую роет непоседа: тёмное дно, комья по краю."""
    m.cyl((0, 0, -.05), (0, 0, .04), 2.0, 2.0, 'Snow3', 14); m.cyl((0, 0, 0), (0, 0, .07), 1.25, 1.25, 'Ice2', 12)
    for i in range(9): a = .2 + i * .52; m.stone((3.7 * math.cos(a) * (1 + .1 * (i % 3)), 3.7 * math.sin(a) * (1 + .1 * (i % 2)), .15), (.7 + .22 * (i % 3), .6, .5 + .16 * (i % 2)), 'Snow' if i % 3 else 'Snow2', seed=i, n=12)
def stool(m):
    """Чурбак у костра с вязаной подушкой."""
    m.cyl((0, 0, 0), (0, 0, 1.25), 1.0, .95, 'Log', 9, bevel=.1); m.puff((0, 0, 1.2), (1.0, 1.0, .42), ['Blue'], 9, low=-.2, n=3); m.ball((0, 0, 1.62), .16, 'Gold')
def seat_log(m): log(m, (-3, 0, .8), (3, 0, .8), .85); [m.box((x, 0, .3), (.7, 2, .6), 'Log', bevel=.08) for x in (-2, 2)]; m.puff((-1.4, .1, 1.55), (1.1, .6, .3), ['Snow'], 8, low=-.2, n=2)
def scratch(m):
    """Когтеточка: столб в канате, сверху площадка с кисточкой."""
    m.cyl((0, 0, 0), (0, 0, .5), 2.0, 1.8, 'Log', 10, bevel=.1)
    for i in range(9): m.cyl((0, 0, .5 + .55 * i), (0, 0, 1.0 + .55 * i), .72, .72, ('Rope', 'Rope2')[i % 2], 9, bevel=.12, group='round')
    m.cyl((0, 0, 5.4), (0, 0, 5.9), 1.7, 1.7, 'Red', 12, bevel=.12); m.puff((0, 0, 5.9), (1.4, 1.4, .4), ['Cream'], 10, low=0, n=2); m.cyl((1.5, 0, 5.4), (1.9, 0, 3.6), .1, .1, 'Rope2', 5); m.ball((1.95, 0, 3.3), .5, 'Gold')
def hoop(m):
    """Обруч для прыжков на двух столбах."""
    N = 16; P = [A(2.6 * math.cos(2 * math.pi * i / N), 0, 4.4 + 2.6 * math.sin(2 * math.pi * i / N)) for i in range(N)]
    for i in range(N): m.cyl(P[i], P[(i + 1) % N], .34, .34, ('Red', 'Cream')[i // 2 % 2], 7, group='round')
    for s in (-1, 1): m.cyl((s * 3.1, 0, 0), (s * 3.1, 0, 5.4), .42, .34, 'Log2', 8, bevel=.06); m.cyl((s * 3.1, 0, 4.4), (s * 2.5, 0, 4.4), .16, .16, 'Rope2', 6); m.ball((s * 3.1, 0, 5.6), .45, 'Gold'); drift(m, s * 3.1, .1, 1.3, 1.0, .5, 3 + s)
def bone(m):
    m.cyl((-1.6, 0, .55), (1.6, 0, .55), .42, .42, 'Cream', 8, group='round')
    for s in (-1, 1): [m.ball((s * 1.75, y, .58), .56, 'Cream') for y in (-.42, .42)]
def tug(m):
    """Канат с узлами, брошен дугой."""
    P = [A(-4 + 8 * u, 1.1 * math.sin(u * 7), .34) for u in np.linspace(0, 1, 15)]; [m.cyl(a, b, .3, .3, ('Rope', 'Rope2')[i % 2], 6, group='round') for i, (a, b) in enumerate(zip(P, P[1:]))]
    for p in (P[1], P[7], P[13]): m.ball(p + A(0, 0, .1), .58, 'Red')
def stick(m, x, z, h, lean, seed):
    p = at(x, z, 0); q = p + A(.3 * math.sin(seed * 2.1), lean, h); m.cyl(p, q, .34, .24, ('Log', 'Log2')[seed % 2], 6); m.puff(tuple(q), (.42, .4, .3), ['Snow'], 7, low=-.3, n=2); return q * A(1, 1, .62) + A(0, 0, .1)
def twigs(m, a, b, n):
    """Ограда новичка: палки вразнобой и верёвка с лоскутами."""
    P = [stick(m, a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, 2.5 + .7 * math.sin(i * 1.9), .25 * math.sin(i * 2.7), i) for i in range(n + 1)]
    for i, (p, q) in enumerate(zip(P, P[1:])):
        c = (p + q) / 2 - A(0, 0, .32); m.cyl(p, c, .11, .11, 'Rope2', 5); m.cyl(c, q, .11, .11, 'Rope2', 5)
        if i % 3 == 1: d = unit(q - p) * .5; m.net([[c - d, c + d], [c - d * .7 - A(0, 0, 1), c + d * .7 - A(0, 0, 1)]], ('Red', 'Blue', 'Gold')[i % 9 // 3], 'rag'); m.net([[c + d, c - d], [c + d * .7 - A(0, 0, 1), c - d * .7 - A(0, 0, 1)]], ('Red', 'Blue', 'Gold')[i % 9 // 3], 'rag')
def rail(m):
    """Секция ограды полегче отдельной: столбики с красной лапой, две жерди."""
    for s in (-1, 1):
        m.cyl((s * 2.6, 0, 0), (s * 2.6, 0, 3.1), .6, .52, ('Log', 'Log2')[s > 0], 7); m.puff((s * 2.6, 0, 3.0), (.92, .82, .66), ['Snow'], 7, low=-.2, n=2)
        for y in (-1, 1): m.box((s * 2.6, y * .56, 2.1), (.52, .16, .5), 'Red', bevel=0); [m.box((s * 2.6 + x, y * .56, 2.56), (.2, .16, .22), 'Red', bevel=0) for x in (-.27, 0, .27)]
    for z, c in ((1.1, 'Log'), (2.15, 'Log2')): m.cyl((-5, 0, z), (0, 0, z - .16), .27, .27, c, 5); m.cyl((0, 0, z - .16), (5, 0, z), .27, .27, c, 5)
def bush(m, seed=0, k=1.0):
    n0 = len(m.t)
    for i in range(3): a = 2.1 * i + seed; m.puff((1.0 * math.cos(a), 1.0 * math.sin(a), 0), (1.25, 1.2, 1.5 - .25 * i), lambda i, j, p, v: 'Snow' if v[2] > .55 else 'Leaf', 7, low=0, n=3, wob=.15, seed=seed + i)
    for i in range(6): a = 1.05 * i + seed; m.ball((1.85 * math.cos(a), 1.85 * math.sin(a), .75 + .3 * (i % 2)), .2, 'Berry')
    for t in m.t[n0:]: t[1] = t[1] * k
def shards(m):
    """Друза льда, сердце светится."""
    for i, (x, y, h, r, tx, ty) in enumerate(((0, 0, 4.6, .8, .1, 0), (.9, .3, 3.2, .6, .5, .2), (-.9, .2, 3.4, .62, -.45, .15), (.1, -.9, 2.4, .5, 0, -.5), (-.4, .9, 2.6, .5, -.2, .5))): p = A(x, y, 0); q = p + A(tx, ty, 1) * h; m.cyl(p, q * .78 + p * .22, r, r * .82, ('Ice', 'GlowIce', 'Ice2')[i % 3], 6, group='ice%d' % i); m.cyl(q * .78 + p * .22, q, r * .82, .04, ('Ice2', 'GlowIce', 'Ice')[i % 3], 6, group='ice%d' % i)
def shrubs(m, rich=0):
    for i, (x, z, k) in enumerate(((-29, 70.5, .8), (29.3, 69.5, .7), (-29.6, 45, .6), (29.6, 27.5, .6), (11.5, 94.6, .7), (-10.5, 94.6, .7), (23, 94.8, .8), (-29.3, 94, .6))): put(m, lambda q, i=i, k=k: bush(q, i, k), x, z)
    for x, z, k in ((29.3, 17.5, .7), (-24, 95, .6), (29.4, 73, .6))[:rich]: put(m, shards, x, z, 40 * x, k)
def rails(m, gold=False):
    """Бока начинаются в 14 от дороги: оттуда заходят с прохода. Посередине дальнего края калитка на настил."""
    for s in (-1, 1): [put(m, rail, s * 31.1, 18.9 + i * 9.3, 90, y=0) for i in range(9)]; [put(m, rail, s * x, 97.4, y=0) for x in (13.6, 23.5)]
    if gold:
        for s in (-1, 1):
            for i in range(9):
                for d in (-2.6, 2.6): m.ball(at(s * 31.1, 18.9 + i * 9.3 + d, 3.95), .42, 'Gold')
def bulbs(m, a, b, sag, n, cols=('GlowWarm', 'Glow', 'GlowIce')):
    """Нить лампочек от столба к столбу."""
    a, b = A(*a), A(*b); P = [a + (b - a) * u - A(0, 0, 4 * sag * u * (1 - u)) for u in np.linspace(0, 1, n + 1)]
    for i, (p, q) in enumerate(zip(P, P[1:])): m.cyl(p, q, .09, .09, 'Dark', 4); (i and m.ball(p - A(0, 0, .45), .4, cols[i % len(cols)])) or None
def pole(m, x, z, h): m.cyl(at(x, z, 0), at(x, z, h), .5, .38, 'Log', 8, bevel=.06); m.puff(tuple(at(x, z, h)), (.7, .7, .5), ['Snow'], 8, low=-.2, n=2); m.box(tuple(at(x, z, h - 1)), (.95, .95, .3), 'Red', bevel=.05)
def crown(m):
    """Корона на логово: зубцы с каменьями."""
    m.lathe([(2.5, 0), (2.7, .3), (2.6, .9)], ['Gold'], sides=12, group='round'); m.puff((0, 0, .3), (2.5, 2.5, 1.5), ['Red'], 12, low=0, n=3)
    for i in range(6): a = 2 * math.pi * i / 6; p = A(2.6 * math.cos(a), 2.6 * math.sin(a), .8); m.cyl(p, p * A(1.08, 1.08, 1) + A(0, 0, 1.7), .62, .06, 'Gold', 4); m.ball(p * A(1.1, 1.1, 1) + A(0, 0, 1.95), .3, ('Berry', 'GlowIce')[i % 2])
def fountain(m):
    """Ледяной фонтан: струи замёрзли на лету, наверху волчонок изо льда."""
    m.cyl((0, 0, 0), (0, 0, 1.1), 4.4, 4.1, 'Stone', 14, bevel=.18); m.cyl((0, 0, 1.0), (0, 0, 1.16), 3.7, 3.7, 'Ice2', 14); m.cyl((0, 0, 1.0), (0, 0, 4.2), 1.0, .7, 'Stone2', 9, bevel=.1); m.cyl((0, 0, 4.1), (0, 0, 4.8), 1.5, 2.5, 'Stone', 12, bevel=.12); m.cyl((0, 0, 4.75), (0, 0, 4.92), 2.2, 2.2, 'Ice', 12)
    for i in range(9):
        a = 2 * math.pi * i / 9 + .2; d = A(math.cos(a), math.sin(a), 0); P = [d * (2.2 + 1.3 * u) + A(0, 0, 4.9 + 1.2 * u - 5.1 * u * u) for u in np.linspace(0, 1, 6)]
        for k, (p, q) in enumerate(zip(P, P[1:])): m.cyl(p, q, .26 + .03 * k, .29 + .03 * k, ('Ice', 'GlowIce')[k == 2], 5, group='ice')
    # волчонок сидит и воет
    m.puff((0, .3, 5.6), (.95, 1.15, 1.5), ['Ice'], 9, low=-.6, n=4); m.puff((0, -.55, 6.6), (.7, .8, 1.3), ['Ice'], 9, (22, 0, 0), low=-.6, n=4); m.cyl((0, -.75, 7.5), (0, -1.55, 8.5), .55, .26, 'Ice', 7)
    for s in (-1, 1): m.cyl((s * .42, -.35, 7.7), (s * .62, .25, 8.4), .3, .04, 'Ice2', 4); m.cyl((s * .45, -1.1, 4.8), (s * .4, -.9, 6.2), .3, .34, 'Ice2', 6)
    m.cyl((0, 1.2, 5.0), (.9, 2.1, 5.6), .4, .15, 'Ice2', 6)
def woodpile(m):
    for y, n in ((0, 4), (1, 3), (2, 2)):
        for i in range(n): x = (i - (n - 1) / 2) * 1.5; log(m, (x, -2.1, .75 + 1.25 * y), (x, 2.1 + .2 * (i % 2), .75 + 1.25 * y), .74, ('Log2', 'Log')[(i + y) % 2], 7)
    m.puff((0, 0, 3.7), (1.9, 1.9, .5), ['Snow'], 9, low=-.1, n=2)
def rack(m):
    """Сушилка с рыбой."""
    for s in (-1, 1): m.cyl((s * 3.4 - .5, -1, 0), (s * 3.4 + .1, .1, 5.2), .26, .22, 'Log', 6); m.cyl((s * 3.4 + .5, 1, 0), (s * 3.4 - .1, -.1, 5.2), .26, .22, 'Log2', 6)
    m.cyl((-4.2, 0, 4.7), (4.2, 0, 4.7), .2, .2, 'Log2', 6)
    for i in range(5): x = -2.4 + 1.2 * i; m.cyl((x, 0, 4.6), (x, 0, 4.1), .07, .07, 'Rope2', 4); m.puff((x, 0, 3.1), (.42, .24, 1.0), lambda a, b, p, v, c=('Fish', 'Berry', 'Fish2')[i % 3]: c, 7, low=-.98, n=4); m.box((x, 0, 1.95), (.95, .16, .55), 'Blue', bevel=0, taper=(.4, 1))
def snowpet(m):
    """Снежный щенок, которого слепили сами: уши из палок, нос морковкой, шарф."""
    m.puff((0, .6, 1.4), (2.0, 2.3, 1.9), ['Snow'], 11, low=-.75, n=5, wob=.05); m.puff((0, -.9, 3.9), (1.5, 1.4, 1.35), ['Snow'], 11, low=-.8, n=5, wob=.04, seed=4); m.cyl((0, -2.0, 3.8), (0, -3.3, 3.65), .3, .05, 'Gold', 7)
    for s in (-1, 1): m.ball((s * .55, -2.12, 4.35), .2, 'Nose'); m.cyl((s * .7, -.7, 4.9), (s * 1.3, -.6, 6.1), .5, .1, 'Log2', 4); m.puff((s * 1.1, -1.6, 0), (.75, 1.2, .8), ['Snow'], 8, low=-.1, n=3)
    m.cyl((0, -.5, 2.65), (0, -.65, 3.1), 1.42, 1.35, 'Red', 12, bevel=.12); m.box((.7, -1.85, 2.1), (.62, .3, 1.5), 'Red', (8, 0, 6), bevel=.06); m.box((.72, -1.95, 1.4), (.66, .32, .3), 'Cream', (8, 0, 6), bevel=.03); m.cyl((.3, 2.6, 1.6), (1.1, 3.9, 2.9), .55, .2, 'Snow2', 7)
def line(m):
    """Столбы и верёвка гирлянды: сами флажки живые, их вешает Yard.luau."""
    P = [at(-30.3 + 60.6 * u, 97, 17 - 16.8 * u * (1 - u)) for u in np.linspace(0, 1, 15)]
    for p in (P[0], P[-1]): m.cyl(p * A(1, 1, 0), p + A(0, 0, 1.4), .75, .55, 'Log', 8, bevel=.08); m.puff(tuple(p + A(0, 0, 1.3)), (.95, .95, .7), ['Snow'], 8, low=-.2, n=2); [m.cyl(p * A(1, 1, 0) + A(0, 0, 3 + 4 * i), p * A(1, 1, 0) + A(0, 0, 4.4 + 4 * i), .84, .82, ('Red', 'Cream')[i % 2], 8, bevel=.05) for i in range(3)]
    for a, b in zip(P, P[1:]): m.cyl(a, b, .12, .12, 'Rope2', 5)
def mast(m): m.cyl((0, 0, 0), (0, 0, 8.6), .42, .3, 'Log2', 8, bevel=.05); m.ball((0, 0, 8.8), .5, 'Gold'); drift(m, .2, 0, 1.4, 1.1, .5, 3)
def carpet(m, pts, w=2.4):
    """Красная дорожка по снегу с золотой каймой."""
    P = [at(x, z, 0) for x, z in pts]
    for k, (a, c, y) in enumerate(((1.0, 'Gold', .05), (.84, 'Red', .1))):
        L, R = [], []
        for i, p in enumerate(P): d = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]); n = A(-d[1], d[0], 0) * w * a; L.append(p + n + A(0, 0, FLOOR + y)); R.append(p - n + A(0, 0, FLOOR + y))
        m.net([L, R], c, 'carpet%d' % k)
def tent(m):
    """Лежанка под балдахином: четыре столбика, полосатый полог."""
    yard_bed(m)
    for x in (-3.9, 3.9): [m.cyl((x, y, 0), (x, y, 6.2), .3, .26, 'Log2', 7) for y in (-3.9, 3.9)]
    n = 16; T = [(4.6 * (1 if i % 4 == 2 else .92) * math.cos(2 * math.pi * (i + 2) / n) * 1.32, 4.6 * math.sin(2 * math.pi * (i + 2) / n) * 1.32) for i in range(n)]
    m.net([[A(x * .0, y * .0, 8.8) if q == 0 else A(x * q, y * q, 8.8 - 2.7 * q ** .7) for x, y in T] for q in (1, .6, .25, 0)][::-1], lambda i, j, c, v: ('Red', 'Cream')[j // 2 % 2], 'tent', loop=True); m.net([[A(0, 0, 8.7) if q == 0 else A(x * q, y * q, 8.7 - 2.7 * q ** .7) for x, y in T[::-1]] for q in (1, .6, .25, 0)][::-1], 'Red2', 'tent2', loop=True)
    m.net([[A(x, y, 6.1) for x, y in T[::-1]], [A(x * 1.02, y * 1.02, 5.2 if i % 2 else 5.55) for i, (x, y) in enumerate(T[::-1])]], lambda i, j, c, v: ('Gold', 'Red2')[j // 2 % 2], 'tent', loop=True); m.ball((0, 0, 9.1), .5, 'Gold')

@K.prop(nodes=STUFF)
def court_1(m):
    """Новичок: маленькая снежная нора, палки с верёвкой, солома у костра. Просто, но обжито."""
    ground(m); put(m, yard_mound, 19, 82); line(m); shrubs(m)
    for s in (-1, 1): twigs(m, (s * 30.9, 14.5), (s * 30.9, 97.3), 16); twigs(m, (s * 8.4, 97.3), (s * 30.9, 97.3), 5)
    n0 = len(m.t)
    put(m, yard_den, -20, 78, k=.62); put(m, yard_bowl, -28.5, 38.5, -90, .8); put(m, nest, 8, 38.5, k=1.05, y=FLOOR - .1); put(m, burrow, -13, 19); put(m, bone, -1, 54, 35); put(m, stool, 27, 41); put(m, woodpile, 27, 22.5, 60, .8); put(m, snowpet, -27, 64, -30, .8)
    m.on(n0, 'Stuff')

@K.prop(nodes=STUFF)
def court_2(m):
    """Обжитой: большое логово, расписная ограда, лежанки, игрушки, нить лампочек."""
    ground(m, [((-26.5, 56), 5.4), ((27.5, 49), 4.4)]); put(m, yard_mound, 19, 82); line(m); rails(m); shrubs(m, 1)
    n0 = len(m.t); put(m, mast, -29.8, 22)
    put(m, yard_den, -19.3, 83); toys(m)
    pole(m, -30.5, 49.5, 10); bulbs(m, at(-30.5, 49.5, 9.4), at(-29.8, 22, 8.6), 1.6, 10)
    m.on(n0, 'Stuff')

def toys(m):
    """Общее у обжитого и богатого двора."""
    put(m, yard_bowl, -28.5, 38.5, -90); put(m, rug, 8, 38.5); put(m, burrow, -13, 19); put(m, yard_bed, -26.5, 56, -70, 1.05); put(m, nest, -8.5, 60.5, k=.72, y=FLOOR - .12); put(m, scratch, 27.5, 49); put(m, hoop, -26.5, 14.5, 60); put(m, bone, -1, 54, 35); put(m, tug, 14, 52.5, 40, .8)
    put(m, seat_log, 22.5, 45.5); put(m, stool, 26.8, 31); put(m, stool, 27.6, 41); put(m, woodpile, 27, 22.5, 70, .85); put(m, rack, 29.6, 35.5, 90, .9); put(m, snowpet, -28.3, 66.5, -30, .9)

@K.prop(nodes=STUFF)
def court_3(m):
    """Богатый: логово в короне, ледяной фонтан, красная дорожка, шатры, лампочки над всем двором."""
    ground(m, [((14, 7.5), 6.0), ((-26.5, 56), 5.4), ((27.5, 49), 4.4), ((26, 62), 4)], .36, 1.4); carpet(m, [(1.5, .3), (.5, 8), (-2.5, 20), (-4, 32), (-6, 44), (-10, 56), (-15, 66), (-18.8, 71.5)]); put(m, yard_mound, 19, 82); line(m); rails(m, True); shrubs(m, 3)
    n0 = len(m.t); put(m, mast, -29.8, 22)
    put(m, yard_den, -19.3, 83); put(m, crown, -19.3, 78.5, y=11.6, k=1.15); toys(m); put(m, fountain, 14, 7.5); put(m, tent, 26, 62, 90, .8)
    for x in (-30.5, 30.5): pole(m, x, 49.5 if x < 0 else 54.5, 14)
    bulbs(m, at(-30.5, 49.5, 13.4), at(-30.3, 96, 16), 2.8, 17); bulbs(m, at(30.5, 54.5, 13.4), at(30.3, 96, 16), 2.6, 16); bulbs(m, at(-30.5, 49.5, 13.4), at(-29.5, 3.5, 8.8), 2.4, 17); bulbs(m, at(30.5, 54.5, 13.4), at(29.5, 3.5, 8.8), 2.6, 18); bulbs(m, at(-30.5, 49.5, 13.4), at(30.5, 54.5, 13.4), 2.4, 23)
    m.on(n0, 'Stuff')

@K.prop
def yard_wheel(m):
    """Вертушка на мачте: шесть лепестков, крутится вокруг оси вперёд."""
    m.cyl((0, .5, 0), (0, -.5, 0), .45, .45, 'Gold', 8, bevel=.08)
    for i in range(6):
        n0 = len(m.t); m.net([[A(-.05, 0, .3), A(1.05, -.55, 1.6)], [A(-.05, .1, 1.5), A(.6, -.3, 2.3)], [A(-.02, .1, 2.9), A(.25, .1, 2.9)]], ('Red', 'Cream', 'Blue')[i % 3], 'leaf%d' % i); m.net([[A(1.05, -.5, 1.6), A(-.05, .06, .3)], [A(.6, -.24, 2.3), A(-.05, .16, 1.5)], [A(.25, .16, 2.9), A(-.02, .16, 2.9)]], ('Red2', 'Gold', 'Blue')[i % 3], 'leafb%d' % i); m.turn(n0, (0, 60 * i, 0))
@K.prop
def print_paw(m):
    """След: подушка и четыре пальца, плоские."""
    m.cyl((0, .1, 0), (0, .1, .05), .5, .5, 'Snow3', 9); [m.cyl((x, y, 0), (x, y, .05), .2, .2, 'Snow3', 7) for x, y in ((-.55, -.35), (-.2, -.68), (.2, -.68), (.55, -.35))]
@K.prop
def print_claw(m):
    """След птицы: три пальца вперёд, один назад."""
    [m.beam((0, 0, .02), (math.sin(a) * l, -math.cos(a) * l, .02), .16, .05, 'Snow3', bevel=0) for a, l in ((0, 1.0), (.65, .9), (-.65, .9), (math.pi, .5))]

K.done()
