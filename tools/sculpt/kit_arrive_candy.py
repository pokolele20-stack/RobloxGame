"""Въезд в мир сладостей (src/client/arrives/candy.luau). Рост настоящий, в studs.
cake торт без верхушки, top верхний ярус с кремом (под кракеном проваливается), squash то, во что он сплющен, cherry сама вишня (кракен её снимает), lake карамельное озеро перед тортом.
mirror и mirror_cherry: отражение торта в озере, уже вверх ногами относительно глади. Сцена ставит его уменьшенным у самой камеры: на экране оно ровно там, где отражение, и не тонет в земле."""
import sys, pathlib, re; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane

# Торт тот же, что в kit_candy: берём его описание оттуда, вишня идёт отдельным предметом.
SRC = (pathlib.Path(__file__).resolve().parent / 'kit_candy.py').read_text()
CANDY = eval(re.search(r"Kit\('candy', (\{.*?\})\)", SRC, re.S).group(1))
MIX = lambda h, k=.34: '#' + ''.join(f'{round(int(h[i:i + 2], 16) * (1 - k) + int("E8862A"[i - 1:i + 1], 16) * k):02X}' for i in (1, 3, 5))
MIR = {'M' + n: MIX(CANDY[n]) for n in ('Cream', 'Choc', 'Mint', 'Pink', 'Waffle', 'Vio', 'Red')}     # отражение под цвет карамели
LIKE = dict(ChocD='Choc', Cake='Choc', CakeL='Waffle', MintD='Mint', RedD='Red', Blue='Mint', BlueD='Vio', VioD='Vio', Yel='Waffle', Or='Waffle', PinkD='Pink', Lime='Mint', LimeD='Mint', Glow='Waffle', GlowMint='Mint', GlowPink='Pink')
WATER = 3.4     # гладь озера над полом торта
K = Kit('arrive_candy', {**CANDY, 'Cara': '#E8862A', 'CaraL': '#FFAE4A', **MIR})
HEAD = SRC[SRC.index('SPR = '):SRC.index('@K.prop')]; BIG = SRC[SRC.index('def candy_big'):SRC.index('K.done()')]
CHERRY = re.search(r"; (m\.lathe\(\[\(2\.2, -3\.6\).*?)\n", BIG).group(1); exec(HEAD + BIG.replace('; ' + CHERRY, ''))

def upper(t): c = t[1].mean(0); r = math.hypot(c[0] - 1.5, c[1]); return t[1][:, 2].min() > 101.2 and t[1][:, 2].max() > 104.6 and (r < 12.6 and t[0] not in ('Mint', 'Glow', 'Waffle', 'CakeL') and (t[0] != 'Red' or r < 10.2) or t[0][:4] == 'Pink' and r < 18)
def part(m, keep):
    candy_big(m); m.t[:] = [t for t in m.t if keep(t)]
def flip(m):
    m.t[:] = [['M' + LIKE.get(t[0], t[0]), (t[1] * A(1, 1, -1) + A(0, 0, 2 * WATER))[[0, 2, 1]], *t[2:]] for t in m.t]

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
def arrive_mirror(m): part(m, lambda t: t[1][:, 2].max() > WATER + 1); flip(m)

@K.prop
def arrive_mirror_cherry(m): arrive_cherry(m); m.turn(0, at=(1.5, 0, 122.3)); flip(m)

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

K.done()
