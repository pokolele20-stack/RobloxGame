"""Сковорода, которой друг в санях отбивает то, что кидает хранитель, и вмятина от каждого отбитого.
Хват в нуле, сковорода стоит вверх, лицо к хранителю (-Y)."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('mate', {'Iron': '#4A5170', 'Iron2': '#343A58', 'Iron3': '#6C7698', 'Rim': '#8C97B8', 'Wood': '#D08C4A', 'Red': '#EE3B4C'})

def grip(m, a, b, r, cols, n=4):
    """Ручка с намоткой: витки чуть толще древка."""
    a, b = A(*a), A(*b); m.cyl(a, b, r, r * .94, cols[0], 8, bevel=.04, group='round')
    for i in range(n): p = a + (b - a) * (.16 + .68 * i / max(1, n - 1)); d = unit(b - a) * .13; m.cyl(p - d, p + d, r * 1.2, r * 1.2, cols[1], 8, bevel=.05, group='round')

@K.prop
def mate_pan(m):
    """Чугунная сковорода почти с него ростом: дно к хранителю."""
    grip(m, (0, 0, -1.15), (0, 0, 1.05), .24, ('Wood', 'Red'), 4); m.cyl((0, 0, -1.42), (0, 0, -1.1), .3, .33, 'Iron2', 8, bevel=.07, group='round')
    n0 = len(m.t); m.lathe([(.15, -.07), (.24, -.07), (.24, .07), (.15, .07), (.15, -.07)], ['Rim'], (0, 0, 0), (90, 0, 0), 10); m.turn(n0, at=(0, 0, -1.6))
    m.beam((0, 0, .95), (0, -.05, 2.15), .46, .34, 'Iron2', up=(0, 1, 0), bevel=.09); m.beam((0, -.03, 1.75), (0, -.1, 2.5), .92, .3, 'Iron2', up=(0, 1, 0), bevel=.1)
    n0 = len(m.t)
    m.lathe([(0, 0), (.6, 0), (.7, -.08), (.8, 0), (1.16, 0), (1.28, -.08), (1.4, 0), (1.55, 0), (1.78, .06), (2.12, .62), (2.2, .74), (2.1, .82), (1.96, .72), (1.62, .2), (.8, .18), (0, .17)],
        ['Iron3', 'Rim', 'Rim', 'Iron3', 'Rim', 'Rim', 'Iron3', 'Iron', 'Iron', 'Rim', 'Rim', 'Iron2', 'Iron2', 'Iron2', 'Iron2'], (0, 0, 0), (0, 0, 0), 20, group='round')
    for x in (-1, 1): m.box((x * 2.2, 0, .66), (.44, .62, .2), 'Rim', (0, 0, 0), .07)
    m.turn(n0, (-90, 0, 0), (0, -.32, 4.35))     # дно смотрит в -Y

@K.prop
def mate_dent(m):
    """Вмятина на дне: мятая, не круглая. Дно ушло внутрь, край с одной стороны вспучен и ловит свет. Лежит лицом в -Y."""
    n0 = len(m.t); m.lathe([(.86, 0), (.7, .05), (.6, .085), (.46, .05), (.2, .022), (0, .014)], ['Iron3', 'Rim', 'Iron', 'Iron2', 'Iron2'], (0, 0, 0), (0, 0, 0), 13, group='round')
    for t in m.t[n0:]:
        c = t[1].mean(0); lit = math.cos(math.atan2(c[1], c[0]) - 2.2); r = math.hypot(c[0], c[1])
        if t[0] == 'Rim' and lit < .1: t[0] = 'Iron3'
        elif t[0] == 'Iron' and lit < -.2: t[0] = 'Iron3'       # дальний склон освещён, ближний в тени
        elif t[0] == 'Iron2' and lit < -.45 and r > .2: t[0] = 'Iron'
        for v in t[1]:
            a, k = math.atan2(v[1], v[0]), math.hypot(v[0], v[1]) / .86
            v[:2] *= 1 + .15 * math.cos(2 * a + .6) + .12 * math.cos(3 * a + 1.9) + .05 * math.cos(5 * a)
            v[:2] += A(.1, -.06) * (1 - k)
    m.turn(n0, (90, 0, 0), (0, 0, 0))

K.done()
