"""Развилка на три дороги и дорога с вопросом, мир snow. Двигает всё src/client/AskView.luau.
ask_gate ворота над развилкой: пролёт 100, доски висят отдельно. ask_way, ask_coin, ask_what доски 20 на 11: середина в 0, лицо в +Y, к саням.
ask1_cloud_* комья тучи, что стоит поперёк дороги с вопросом: радиус около 9, середина в 0.
ask1_head, ask1_body, ask1_nose снеговик поверх человека: голова радиусом 1,2, тело 1,75, середины в 0, лицо в -Y.
ask1_tuft_* клок пуха, которым завалило дорогу: 13 на 13, верх на 5,6, под дорогу уходит на 3. ask1_gold_* куча монет того же размера, верх на 7.
Ходят комья целиком: клок не сжимается, а уходит под дорогу."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
K = Kit('ask_snow', {'Snow': '#F6FAFF', 'SnowB': '#C2DCF8', 'SnowD': '#8FB4E6', 'Lil': '#CBB9FF', 'LilD': '#9A7FEA', 'Bark': '#7A4B36', 'BarkD': '#4E2F2E', 'Red': '#EE3B4C', 'Red2': '#AE2145', 'Gold': '#FFC23A', 'GoldL': '#FFE27A', 'GoldD': '#E08A1E',
    'Rope': '#D9B27C', 'Way': '#35C95A', 'WayD': '#1C8A45', 'Rich': '#FFA51F', 'RichD': '#C2600F', 'Vio': '#8A45F2', 'VioD': '#5423B0', 'Coal': '#2B2E48', 'Tin': '#8CA0BE', 'Tin2': '#5E7196', 'Carrot': '#FF7F2E'})

@K.prop
def ask_gate(m):
    for s in (1, -1):
        x = s * 50; m.lathe([(2.3, -3), (1.9, 1.5), (1.6, 30.5), (1.9, 31.1), (1.5, 32.9), (0, 33.9)], ['Bark', 'BarkD', 'Red', 'Red', 'Red2'], (x, 0, 0), (0, 0, 0), 8)
        for z in (9.5, 21.5): m.cyl((x, 0, z), (x, 0, z + 1.3), 2.05, 2.05, 'Gold', 8)
        m.puff((x, 0, 0), (5.4, 5, 2.6), ['SnowB', 'Snow'], 10, border=(1,), low=0, n=3, wob=.12, seed=3 + s); m.puff((x, 0, 33.1), (2.5, 2.4, 1.6), ['Snow'], 9, low=-.1, n=2, wob=.08)
        m.beam((x - s * 1, 0, 21), (x - s * 8, 0, 27.9), 1.2, 1.2, 'BarkD', bevel=.1)
    m.beam((-52, 0, 28.7), (52, 0, 28.7), 2.2, 2.2, 'Bark', bevel=.25)
    for x, l, h in ((-33, 13, 1.5), (-10, 9, 1.2), (9, 12, 1.6), (36, 12, 1.4)): m.puff((x, 0, 29.6), (l, 1.6, h), ['SnowB', 'Snow'], 12, border=(1,), low=0, n=3, wob=.08, seed=int(x) + 50)
    for x in (-31, 0, 31):
        for d in (-7, 7): m.cyl((x + d, 0, 25.8), (x + d, 0, 30), .34, .34, 'Rope', 6); m.cyl((x + d, 0, 28.4), (x + d, 0, 29), 1.62, 1.62, 'Rope', 8)

def board(m, face, rim):
    m.box((0, 0, 0), (20.4, 1.5, 11.6), 'Snow', bevel=.4); m.box((0, .62, 0), (18, 1.0, 9.2), face, bevel=.3); m.box((0, -.62, 0), (18, 1.0, 9.2), rim, bevel=.3)
    m.puff((1.2, 0, 5.4), (7.2, 1.4, 1.5), ['Snow'], 10, low=0, n=2, wob=.1, seed=4); m.puff((-6.6, 0, 5.5), (3.2, 1.2, .9), ['Snow'], 8, low=0, n=2, wob=.1, seed=6)
def bar(m, a, b, w, col='Snow', y=1.35): m.beam((-a[0], y, a[1]), (-b[0], y, b[1]), w, .7, col, up=(0, 1, 0), bevel=.12)     # x как видит игрок: вправо плюс
@K.prop
def ask_way(m): board(m, 'Way', 'WayD'); bar(m, (0, -3.4), (0, 2.2), 1.9); bar(m, (-3.1, .1), (.35, 3.55), 1.9, y=1.46); bar(m, (3.1, .1), (-.35, 3.55), 1.9, y=1.54)
@K.prop
def ask_coin(m):
    board(m, 'Rich', 'RichD')
    for x, z, r, y in ((4.7, -.9, 2.7, 1.2), (-4.7, -.9, 2.7, 1.2), (0, .35, 3.4, 1.7)):
        m.cyl((x, y - .5, z), (x, y + .3, z), r, r, 'Snow', 14, .1); m.cyl((x, y, z), (x, y + .55, z), r * .84, r * .84, 'Gold', 14, .15); m.cyl((x, y + .5, z), (x, y + .62, z), r * .56, r * .56, 'GoldL', 12)
        for dx, dz, q in ((0, -.16, .24), (-.3, .14, .12), (-.1, .32, .12), (.14, .32, .12), (.32, .12, .12)): m.cyl((x + dx * r, y + .6, z + dz * r), (x + dx * r, y + .74, z + dz * r), q * r, q * r, 'GoldD', 7)
@K.prop
def ask_what(m):
    board(m, 'Vio', 'VioD'); P = [(-2.5, 1.5), (-2.0, 3.0), (-.5, 3.85), (1.2, 3.6), (2.4, 2.3), (2.0, .9), (.8, .25), (.1, -.35), (.05, -.95)]
    def at(s): i = min(int(s * 8), 7); t = s * 8 - i; a, b = P[i], P[i + 1]; return A(-(a[0] + (b[0] - a[0]) * t), 1.5, a[1] + (b[1] - a[1]) * t)
    m.pipe(at, lambda s: .98, ['Snow'], 'Body', 'round', n=16, sides=7, tip=False); m.ball((2.5, 1.5, 1.5), .98, 'Snow'); m.ball((-.05, 1.5, -1.0), .98, 'Snow'); m.ball((-.05, 1.6, -3.5), 1.12, 'Snow')

lump = lambda c, v, i: 'Snow' if v[2] > .28 else 'SnowB' if v[2] > -.25 else 'Lil'
lump3 = lambda d, n: 'Snow' if n[2] > -.05 else 'SnowB' if n[2] > -.7 else 'SnowD'
def cloud(m, P, seed):
    for i, (x, y, z, r) in enumerate(P):
        rnd = np.random.default_rng(seed + i); q = rnd.uniform(0, 6, 3); orb(m, (x, y, z), r, lambda d, n: 'Snow' if n[2] > .2 else 'SnowB' if n[2] > -.3 else 'Lil' if n[2] > -.75 else 'LilD', 2, lambda v: 1 + .07 * math.sin(3 * v[0] + q[0]) + .07 * math.sin(4 * v[1] + q[1]) + .05 * math.sin(5 * v[2] + q[2]))
@K.prop
def ask1_cloud_a(m): cloud(m, ((0, 0, 0, 6.4), (5.6, -1, 1.6, 4.4), (-5.4, 1.2, -1.2, 4.6), (1.4, .8, 5.2, 4.2), (-1.8, -2, -4.6, 4.0)), 3)
@K.prop
def ask1_cloud_b(m): cloud(m, ((0, 0, 0, 5.8), (4.6, 1.4, -2.4, 4.6), (-4.4, -1.4, 2.4, 4.8), (3.2, -1, 4.2, 3.6), (-5.2, 1.4, -3.0, 3.2)), 11)

def tuft(m, P, seed):
    white = lambda i, j, c, n: 'SnowB' if c[2] < .9 or n[2] < .12 else 'Snow'
    for i, (x, y, r, h) in enumerate(P): m.puff((x, y, -3), (r, r * .94, h + 3), white, 9, rot=(0, 0, 23 * i + seed), low=0, n=5, wob=.09, seed=seed + i)
@K.prop
def ask1_tuft_a(m): tuft(m, ((-.6, .4, 5.6, 5.6), (4.0, -2.6, 3.4, 4.3), (-4.2, -3.2, 3.0, 4.0), (2.4, 4.2, 3.0, 3.6)), 2)
@K.prop
def ask1_tuft_b(m): tuft(m, ((1.4, -.8, 5.2, 5.0), (-3.6, 2.2, 3.9, 5.3), (-3.0, -4.0, 2.8, 3.4), (4.2, 3.8, 2.9, 4.1)), 7)
@K.prop
def ask1_tuft_c(m): tuft(m, ((0, 1.2, 5.8, 4.6), (-3.4, -3.0, 3.6, 5.2), (4.0, -3.0, 3.2, 3.6)), 13)

@K.prop
def ask1_head(m):
    orb(m, (0, 0, 0), 1.2, lump3, 2, lambda v: 1 + .03 * math.sin(4 * v[0] + 3 * v[2]))
    for s in (1, -1): m.ball((.4 * s, -1.12, .3), .17, 'Coal')
    for x, z in ((-.52, -.32), (-.27, -.5), (0, -.56), (.27, -.5), (.52, -.32)): m.ball((x, -math.sqrt(1.32 - x * x - z * z), z), .1, 'Coal')
    m.lathe([(.86, 0), (.92, .1), (.86, .18), (.7, 1.02), (.76, 1.1), (.7, 1.16)], ['Tin2', 'Tin2', 'Tin', 'Tin2', 'Tin2'], (.1, .1, .82), (6, 9, 0), 10); m.puff((.27, .22, 1.92), (.62, .62, .3), ['Snow'], 8, low=0, n=2)
@K.prop
def ask1_body(m):
    orb(m, (0, 0, 0), 1.75, lump3, 2, lambda v: 1 + .035 * math.sin(3 * v[1] + 4 * v[2]))
    for z in (.75, .1, -.55): m.ball((0, -math.sqrt(3.05 - z * z), z), .17, 'Coal')
    m.pipe(lambda s: A(1.0 * math.cos(TAU * s), 1.0 * math.sin(TAU * s), 1.42 + .08 * math.sin(TAU * s)), lambda s: .32, ['Red'], 'Body', 'scarf', n=10, sides=5, tip=False)
    for i in range(3): m.box((.55 + .05 * i, (1.35, 1.75, 1.98)[i], (1.2, .68, .08)[i]), (.66, .26, .66), ('Red', 'Snow', 'Red')[i], ((42, 26, 8)[i], 0, 6), .05)
@K.prop
def ask1_nose(m): m.lathe([(.26, 0), (.19, .5), (.0, 1.25)], ['Carrot'], (0, 0, 0), (90, 0, 0), 7)

def gold(m, P, seed, n):
    rnd = np.random.default_rng(seed); H = lambda x, y: max(h * max(0, 1 - ((x - a) ** 2 + (y - b) ** 2) / (r * r)) for a, b, r, h in P); X = np.linspace(-6.8, 6.8, 9); q = rnd.uniform(-.35, .35, (9, 9, 3))
    G = [[A(x + q[i, j, 0], y + q[i, j, 1], (H(x, y) + abs(q[i, j, 2]) if 0 < i < 8 and 0 < j < 8 else -3)) for j, x in enumerate(X)] for i, y in enumerate(X)]
    m.net(G, lambda i, j, c, v: 'GoldD' if v[2] < .4 or (i * 3 + j) % 7 == 0 else 'Gold', 'rock')
    for t in m.t:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
    for k in range(n):       # монеты лежат по склону вразнобой, часть торчит ребром
        a, r = k * 2.4 + rnd.uniform(-.3, .3), 6.3 * (k + .5) ** .5 / n ** .5; x, y = r * math.cos(a), r * math.sin(a); e = .3; d = unit(A(H(x - e, y) - H(x + e, y), H(x, y - e) - H(x, y + e), 2 * e) + rnd.normal(0, .38, 3)); o = A(x, y, H(x, y) + .28); q = rnd.uniform(1.05, 1.4)
        m.cyl(o - d * .22, o + d * .22, q, q, 'GoldD' if k % 6 == 5 else 'Gold', 9); m.cyl(o + d * .2, o + d * .3, q * .68, q * .68, 'GoldL', 8)
@K.prop
def ask1_gold_a(m): gold(m, ((-.6, .3, 7.4, 6.4), (3.4, -2.6, 4.4, 4.6)), 3, 26)
@K.prop
def ask1_gold_b(m): gold(m, ((1.6, -.8, 7.0, 5.4), (-3.2, 2.4, 5.0, 5.8)), 8, 26)
K.done()
