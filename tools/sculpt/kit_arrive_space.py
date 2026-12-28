"""Астероиды въезда в космос (src/client/arrives/space.luau). Рост настоящий, в studs, начало в середине камня.
Цвета те же, что у спящего тараска (palette.py, GUISE): среди таких камней он ничем не выделяется, пока не откроет глаза."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
TAU = 2 * math.pi

K = Kit('arrive_space', {'Obs': '#3A3266', 'ObsL': '#574D88', 'ObsT': '#7A70AA', 'Fur': '#4C4478', 'FurL': '#625A92', 'FurD': '#352E5C', 'Dark': '#1C1738', 'Dust': '#B7A6F2', 'DustL': '#E3DBFF', 'GlowC': '#7DF3FF'})

def rock(m, size, seed, shards, n=30):
    """Гранёная глыба с кратерами и гребнем осколков по одной стороне."""
    rnd = np.random.default_rng(seed); S = A(*size)
    m.stone((0, 0, 0), size, lambda c, q: 'FurL' if q[2] > .45 else 'FurD' if q[2] < -.35 else 'Fur', seed, n, flat=-9)
    m.stone(tuple(S * A(.5, -.35, -.3)), tuple(S * .62), lambda c, q: 'ObsL' if q[2] > .3 else 'Obs', seed + 1, 18, flat=-9)
    m.stone(tuple(S * A(-.55, .3, .1)), tuple(S * .55), lambda c, q: 'FurL' if q[2] > .3 else 'FurD', seed + 2, 18, flat=-9)
    for i in range(shards):
        a = rnd.uniform(-1.1, 1.1); b = rnd.uniform(-.7, .7); d = unit(A(math.sin(b), math.sin(a) * .9, math.cos(a))); p = d * S * .72; l = rnd.uniform(.5, .95) * size[2]; w = l * .24; q = unit(d + rnd.normal(0, .16, 3))
        m.cyl(p, p + q * l * .62, w * .8, w, 'Obs', 5); m.cyl(p + q * l * .62, p + q * l * 1.05, w, 0, 'ObsT', 5)
    for i in range(3):
        d = unit(rnd.normal(0, 1, 3)); d[2] = -abs(d[2]) * .4; p = d * S * 1.0; m.cyl(p - d * 1.6, p + d * .5, size[0] * .2, size[0] * .24, 'Dark', 7)

@K.prop
def arrive_rock1(m): rock(m, (17, 21, 14), 4, 9)

@K.prop
def arrive_rock2(m): rock(m, (11, 9, 8.5), 11, 6)

@K.prop
def arrive_rock3(m): rock(m, (7, 8, 6), 23, 4, 22)

@K.prop
def arrive_crater(m):
    """Земля под ударом: плиты встают венком наружу, между ними светятся трещины. Начало в середине, плоскость земли на нуле."""
    rnd = np.random.default_rng(7); n = 11
    for i in range(n):
        a = TAU * i / n + rnd.uniform(-.09, .09); d, s = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0); r0, w, h, o = rnd.uniform(15.5, 17.5), rnd.uniform(4.2, 5.6), rnd.uniform(7, 12.5), rnd.uniform(5, 8)
        top = [r0 * d + s * w * .55 * u + A(0, 0, -1) for u in (-1, 1)] + [d * (r0 + o) + s * w * .8 + A(0, 0, h * .72), d * (r0 + o * 1.2) + s * rnd.uniform(-1, 1) + A(0, 0, h), d * (r0 + o) - s * w * .8 + A(0, 0, h * rnd.uniform(.55, .8))]
        low = [p + d * 3.4 - A(0, 0, 2.2) for p in top]; m.faces(top + low, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, (k + 1) % 5, (k + 1) % 5 + 5, k + 5) for k in range(5)], lambda c, q, d=d: 'DustL' if q @ d < -.25 else 'Fur' if q[2] < 0 else 'Dust')
        if i % 2: m.stone(tuple(d * (r0 + o + rnd.uniform(5, 9)) + s * rnd.uniform(-3, 3)), (2.4, 2.0, 1.8), lambda c, q: 'Dust' if q[2] > .4 else 'Fur', i + 20, 12, flat=-.3)
        b = a + TAU / n / 2; e, f = A(math.cos(b), math.sin(b), 0), A(-math.sin(b), math.cos(b), 0); L = rnd.uniform(24, 34); k = rnd.uniform(-2, 2)
        P = [(5, 0, .5), (12, k, 1.0), (19, -k * .6, .8), (L, k, .05)]; m.net([[e * r + f * (x - v) + A(0, 0, .25), e * r + f * (x + v) + A(0, 0, .25)] for r, x, v in P], 'GlowC', 'crack')

K.done()
