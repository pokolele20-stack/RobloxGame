"""Въезд в мир сладостей (src/client/arrives/candy.luau). Рост настоящий, в studs.
cake торт без вишни, cherry сама вишня (кракен её снимает), lake карамельное озеро перед тортом."""
import sys, pathlib, re; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane

# Торт тот же, что в kit_candy: берём его описание оттуда, вишня идёт отдельным предметом.
SRC = (pathlib.Path(__file__).resolve().parent / 'kit_candy.py').read_text()
CANDY = eval(re.search(r"Kit\('candy', (\{.*?\})\)", SRC, re.S).group(1))
K = Kit('arrive_candy', {**CANDY, 'Cara': '#E8862A', 'CaraL': '#FFAE4A'})
HEAD = SRC[SRC.index('SPR = '):SRC.index('@K.prop')]; BIG = SRC[SRC.index('def candy_big'):SRC.index('K.done()')]
CHERRY = re.search(r"; (m\.lathe\(\[\(2\.2, -3\.6\).*?)\n", BIG).group(1); exec(HEAD + BIG.replace('; ' + CHERRY, ''))

@K.prop
def arrive_cake(m): candy_big(m)

@K.prop
def arrive_cherry(m):
    m.lathe([(2.2, -3.6), (4.6, -1.6), (4.8, .8), (3.0, 3.2), (.6, 2.8)], ['RedD', 'Red', 'Red', 'Red'], (0, 0, 3.6), (0, 8, 0), 9); tube(m, [(0, 0, 6.1), (.6, 0, 10.1), (4, 0, 13.1)], .7, 'LimeD', 3, 5)

@K.prop
def arrive_lake(m):
    """Карамельное озеро 132 на 58: гладь на высоте 1, по краю пенка из сливок и вафельная крошка, на глади два зефирных острова."""
    q = 26; rnd = np.random.default_rng(5); R = lambda a: 1 + .07 * math.sin(3 * a + 1) + .05 * math.sin(5 * a); O = [(28 * math.sin(TAU * i / q) * R(TAU * i / q), 66 * math.cos(TAU * i / q) * R(TAU * i / q)) for i in range(q)]
    ring = lambda k, z: [A(x * k, y * k, z) for x, y in O]
    rings(m, [ring(1.10, 0), ring(1.07, 1.7), ring(1.015, 2.1), ring(.985, .9)], lambda i, j: ('Cream', 'Cream', 'CakeL')[i], 'shore', (False, False))
    rings(m, [ring(1.0, 1.0), ring(.8, 1.0), [A(0, 0, 1.0)] * q], lambda i, j: 'Cara' if i else 'CaraL', 'pool', (False, False))
    for i in range(0, q, 2):
        x, y = O[i]; k = 1.1 + rnd.uniform(-.02, .04); s = rnd.uniform(3.2, 5.6); m.stone((x * k, y * k, .4), (s, s * .8, s * .8), ('Waffle', 'Cream', 'Choc', 'Waffle', 'Mint')[i // 2 % 5], int(i) + 3, 12, flat=0)
    for x, y, r, c in ((-11, 24, 4.6, 'Pink'), (13, -8, 3.6, 'Cream')): m.cyl((x, y, .4), (x, y, 3.6), r, r * .94, c, 9)

K.done()
