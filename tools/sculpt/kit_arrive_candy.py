"""Въезд в мир сладостей (src/client/arrives/candy.luau). Рост настоящий, в studs.
cake торт без верхушки, top верхний ярус с кремом (под кракеном проваливается), squash то, во что он сплющен, cherry сама вишня (кракен её снимает), lake карамельное озеро перед тортом.
Жизнь озера, пока камера летит над гладью: drop капля с торта, ring круг, splash всплеск, bubble пузырь, ten1..ten7 звенья щупальца снизу вверх: сцена гнёт их цепочкой."""
import sys, pathlib, re; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane

# Торт тот же, что в kit_candy: берём его описание оттуда, вишня идёт отдельным предметом.
SRC = (pathlib.Path(__file__).resolve().parent / 'kit_candy.py').read_text()
CANDY = eval(re.search(r"Kit\('candy', (\{.*?\})\)", SRC, re.S).group(1))
K = Kit('arrive_candy', {**CANDY, 'Cara': '#E8862A', 'CaraL': '#FFAE4A', 'CaraD': '#B85A14', 'Ten': '#C21E56', 'TenD': '#7E1244', 'TenL': '#FFD3DA'})
HEAD = SRC[SRC.index('SPR = '):SRC.index('@K.prop')]; BIG = SRC[SRC.index('def candy_big'):SRC.index('K.done()')]
CHERRY = re.search(r"; (m\.lathe\(\[\(2\.2, -3\.6\).*?)\n", BIG).group(1); exec(HEAD + BIG.replace('; ' + CHERRY, ''))

def upper(t): c = t[1].mean(0); r = math.hypot(c[0] - 1.5, c[1]); return t[1][:, 2].min() > 101.2 and t[1][:, 2].max() > 104.6 and (r < 12.6 and t[0] not in ('Mint', 'Glow', 'Waffle', 'CakeL') and (t[0] != 'Red' or r < 10.2) or t[0][:4] == 'Pink' and r < 18)
def part(m, keep):
    candy_big(m); m.t[:] = [t for t in m.t if keep(t)]

@K.prop
def arrive_cake(m): part(m, lambda t: not upper(t))

@K.prop
def arrive_top(m): part(m, upper); m.puff((1.5, 0, 121.6), (3.4, 3.4, 2.4), ['Cream'], 7)

@K.prop
def arrive_squash(m):
    """Верхний ярус под весом: лепёшка, крем выдавило валом, он свисает через край."""
    m.cyl((1.5, 0, 101), (1.5, 0, 105.5), 13.5, 14.5, 'Red', 12, bevel=1)
    rnd = np.random.default_rng(4)
    for i in range(11):
        a = TAU * i / 11 + rnd.uniform(-.1, .1); s = rnd.uniform(4.6, 6.6); r = 14.2 + rnd.uniform(-.5, 1.4); x, y = 1.5 + r * math.cos(a), r * math.sin(a); m.puff((x, y, 105.5), (s, s, s * .85), ['Cream'], 9, low=-.92, n=5, wob=.08, seed=i)
        if i % 2 == 0: h = rnd.uniform(6, 12); m.stone((x + 2.6 * math.cos(a), y + 2.6 * math.sin(a), 104 - h * .5), (2.5, 2.5, h * .6), 'Cream', i + 20, 26, flat=-9)
        elif i % 4 == 1: m.stone((x + 4 * math.cos(a), y + 4 * math.sin(a), 103), (2.4, 2.4, 2), 'Red', i + 30, 12, flat=-9)

@K.prop
def arrive_cherry(m):
    m.lathe([(2.2, -3.6), (4.6, -1.6), (4.8, .8), (3.0, 3.2), (.6, 2.8)], ['RedD', 'Red', 'Red', 'Red'], (0, 0, 3.6), (0, 8, 0), 9); tube(m, [(0, 0, 6.1), (.6, 0, 10.1), (4, 0, 13.1)], .7, 'LimeD', 3, 5)

@K.prop
def arrive_lake(m):
    """Карамельное озеро 164 на 68, края почти прямые: в нём целиком помещается отражение. Гладь на высоте 1, по краю пенка из сливок и вафельная крошка."""
    q = 30; rnd = np.random.default_rng(5); R = lambda a: 1 + .035 * math.sin(3 * a + 1) + .025 * math.sin(5 * a); S = lambda v: math.copysign(abs(v) ** .62, v); O = [(32 * S(math.sin(TAU * i / q)) * R(TAU * i / q), 78 * S(math.cos(TAU * i / q)) * R(TAU * i / q)) for i in range(q)]
    ring = lambda k, z: [A(x * (1 + (k - 1) * 2), y * k, z) for x, y in O]
    rings(m, [ring(1.06, 0), ring(1.045, 1.7), ring(1.01, 2.1), ring(.99, .9)], lambda i, j: ('Cream', 'Cream', 'CakeL')[i], 'shore', (False, False))
    rings(m, [ring(1.0, 1.0), ring(.86, 1.0), [A(0, 0, 1.0)] * q], lambda i, j: 'Cara' if i else 'CaraL', 'pool', (False, False))
    for i in range(0, q, 2):
        x, y = O[i]; s = rnd.uniform(3.0, 5.2)
        if y > -60: m.stone((x * 1.13, y * 1.06, .4), (s, s * .8, s * .8), ('Waffle', 'Cream', 'Choc', 'Waffle', 'Mint')[i // 2 % 5], int(i) + 3, 12, flat=0)

@K.prop
def arrive_drop(m):
    m.stone((0, 0, 0), (2.6, 2.6, 2.9), lambda c, q: 'CaraL' if q[2] > -.2 else 'Cara', 3, 16, flat=-9); m.cyl((0, 0, 1.4), (.3, 0, 8.5), 1.9, 0, 'CaraL', 6)

@K.prop
def arrive_ring(m):
    q = 18; w = lambda j: 1 + .035 * math.sin(j * 2.3)
    rings(m, [[A(r * w(j) * math.sin(TAU * j / q), r * w(j) * math.cos(TAU * j / q), z) for j in range(q)] for r, z in ((11, 0), (10.2, 1.0), (9.3, .9), (8.2, 0))], lambda i, j: ('Cara', 'Cream' if j % 6 == 1 else 'CaraL', 'CaraD')[i], 'ring', (False, False))

@K.prop
def arrive_splash(m):
    """Корона всплеска: языки карамели наружу, на концах оторвавшиеся капли."""
    rnd = np.random.default_rng(6)
    for i in range(9):
        a = TAU * i / 9 + rnd.uniform(-.12, .12); h = rnd.uniform(6, 11); d, s = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0); R = []
        for u, k in ((0, 1.0), (.4, .8), (.75, .45), (1, .03)): c = d * (4.2 + 4.6 * u * u) + A(0, 0, h * u - .5); R.append([c + s * 2.0 * k * math.cos(b) + d * 1.0 * k * math.sin(b) for b in (TAU * j / 5 for j in range(5))])
        m.net(R, lambda i, j, c, q, d=d: 'CaraL' if q @ d < .2 else 'Cara', 'hard', loop=True)
        if i % 2 == 0: m.stone(tuple(d * 10.5 + A(0, 0, h + 1.5)), (1.1, 1.1, 1.3), 'CaraL', i + 4, 10, flat=-9)

@K.prop
def arrive_bubble(m):
    """Пузырь: купол, на светлом боку белый блик, у подножия валик."""
    sun_ = unit(A(-.5, -.6, .65)); m.puff((0, 0, 0), (10, 10, 11), lambda i, j, c, q: 'Cream' if q @ sun_ > .93 else 'CaraL' if q[2] > .25 or q @ sun_ > .5 else 'Cara', 14, low=0, n=5)
    q = 14; rings(m, [[A(r * math.sin(TAU * j / q), r * math.cos(TAU * j / q), z) for j in range(q)] for r, z in ((12.4, -.2), (11.2, 1.3), (9.6, 1.2))], lambda i, j: ('Cara', 'CaraL')[i], 'ring', (False, False))

# Щупальце: звено i растёт из начала координат вверх на TEN_L, присоски на стороне -Y.
TEN_L, TEN_R = 6.2, [4.6, 4.2, 3.7, 3.15, 2.55, 1.9, 1.2, .35]
def ten(m, i):
    a, b = TEN_R[i], TEN_R[i + 1]; n = 10; R = []
    R.append([A(a * .7 * math.cos(-TAU * j / n), a * .7 * math.sin(-TAU * j / n), -a * .62) for j in range(n)])
    for k in range(4): u = k / 3; r = a + (b - a) * u; R.append([A(r * math.cos(-TAU * (j + .5 * k) / n), r * math.sin(-TAU * (j + .5 * k) / n), TEN_L * u) for j in range(n)])
    if i == 6: R.append([A(0, 0, TEN_L + .5)] * n)
    def col(k, j, c, q): return 'TenL' if (j * 2 + k + i * 3) % 10 in (0, 1, 2) else 'TenD' if q[1] > .5 else 'Ten'
    m.net(R, col, 'round', loop=True)
    for z in (1.6, 4.6):
        r = a + (b - a) * z / TEN_L
        if r > .8: m.cyl((0, -r * .82, z), (0, -r * 1.16, z), r * .5, r * .36, 'TenL', 7); m.cyl((0, -r * 1.05, z), (0, -r * 1.2, z), r * .2, r * .2, 'TenD', 6)
for i_ in range(7):
    f_ = lambda m, i=i_: ten(m, i); f_.__name__ = f'arrive_ten{i_ + 1}'; K.prop(f_)

K.done()
