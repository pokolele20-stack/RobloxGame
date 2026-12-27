"""Астероиды въезда в космос (src/client/arrives/space.luau). Рост настоящий, в studs, начало в середине камня.
Цвета те же, что у спящего тараска (palette.py, GUISE): среди таких камней он ничем не выделяется, пока не откроет глаза."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('arrive_space', {'Obs': '#3A3266', 'ObsL': '#574D88', 'ObsT': '#7A70AA', 'Fur': '#4C4478', 'FurL': '#625A92', 'FurD': '#352E5C', 'Dark': '#1C1738'})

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

K.done()
