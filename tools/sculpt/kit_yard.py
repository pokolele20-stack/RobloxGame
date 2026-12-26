"""Двор питомцев за площадкой игрока. Главная мысль: логово это спящий снежный зверь, вход в него пасть с тёплым светом, над входом нос и закрытые глаза.
Остальное вокруг пухлое и низкое, чтобы питомцев было видно отовсюду: лежанка-корзина, кормушка из бревна, ограда с лапами на столбиках, горка, мяч.
Перед в -Y, пол z = 0. Высота горки считается той же формулой, что в src/shared/Yard.luau (Yard.high): по ней ходят лапы."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('yard', {'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Snow3': '#A3C6F2', 'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#4A2A20', 'Red': '#E8414F', 'Red2': '#A3264A', 'Gold': '#FFC53A', 'Rope': '#E6CB92', 'Rope2': '#C79E5E',
    'Cream': '#FFF0D2', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Nose': '#2B3460', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Fish': '#6FC4F2', 'Fish2': '#E9F7FF', 'Berry': '#F2356C', 'Leaf': '#36A468', 'Night': '#31204A', 'Glow': '#FFB347', 'GlowWarm': '#FFD98A'})
def drift(m, x, y, a, b, c, seed=1, rot=0): m.puff((x, y, 0), (a, b, c), lambda i, j, p, v: 'Snow' if v[2] > .45 else 'Snow2', 9, (0, 0, rot), low=-.12, n=3, wob=.13, seed=seed)
def log(m, a, b, r, c='Log2', sides=8):
    a, b = A(*a), A(*b); d = unit(b - a); m.cyl(a, b, r, r * .96, c, sides, bevel=r * .16); m.cyl(b - d * .02, b + d * .06, r * .74, r * .7, 'End', sides); m.cyl(a + d * .02, a - d * .06, r * .74, r * .7, 'End', sides)

@K.prop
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

@K.prop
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

@K.prop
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

@K.prop
def yard_rail(m):
    """Секция ограды двора, 10 вдоль X: низкая, чтобы питомцев было видно. Столбики с подушечками лап, жерди провисли, на них снег."""
    for s in (-1, 1):
        m.cyl((s * 2.9, 0, 0), (s * 2.9, 0, 2.7), .62, .54, ('Log', 'Log2')[s > 0], 8, bevel=.1); m.puff((s * 2.9, 0, 2.75), (.95, .8, .62), ['Cream'], 9, low=-.4, n=3); m.box((s * 2.9, 0, 2.3), (1.34, 1.34, .34), 'Red', bevel=.05)
        for y in (-1, 1): m.puff((s * 2.9, y * .72, 2.85), (.3, .14, .22), ['Red'], 6, low=-.9, n=2); [m.ball((s * 2.9 + x, y * .7, 3.18 + (.1 if x == 0 else 0)), (.12, .08, .13), 'Red') for x in (-.3, 0, .3)]
        drift(m, s * 3.1, .2, 1.5, 1.2, .8, 4 + s)
    for z, c in ((1.0, 'Log'), (2.0, 'Log2')): [m.cyl((-5 + 2.5 * i, 0, z + (0, -.12, 0, .1, 0)[i]), (-2.5 + 2.5 * i, 0, z + (0, -.12, 0, .1, 0)[i + 1]), .29, .29, c, 6) for i in range(4)]
    m.puff((.2, 0, 2.2), (1.9, .42, .34), ['Snow'], 8, low=-.2, n=2)

HILL = (11.5, 2.8, 5.0)     # радиус, высота и ровный верх горки, как в Yard.luau
@K.prop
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

K.done()
