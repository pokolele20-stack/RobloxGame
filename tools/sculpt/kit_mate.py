"""Чем друг в санях отбивает то, что кидает хранитель: сковорода, снежная лопата, матрас, дорожный знак.
Хват в нуле, предмет стоит вверх, лицо к хранителю (-Y). Бока, которые мнутся от ударов, отдельным предметом не лепятся: вмятину показывает код."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('mate', {'Iron': '#4A5170', 'Iron2': '#343A58', 'Iron3': '#6C7698', 'Rim': '#8C97B8', 'Wood': '#D08C4A', 'Wood2': '#9A5C32', 'Wood3': '#E9B06C', 'Red': '#EE3B4C', 'Red2': '#AE2145', 'Tin': '#B9C6E0', 'Tin2': '#7F8DB4',
    'Tin3': '#E4ECFA', 'Blue': '#2F86FF', 'Blue2': '#1D5AC4', 'Cloth': '#FFF3DC', 'Cloth2': '#E5CFA8', 'Dot': '#5FB8FF', 'Dot2': '#3C92E0', 'Gold': '#FFC23A', 'Gold2': '#DE9522', 'Ink': '#2B2E48', 'Snow': '#F6FAFF', 'SnowB': '#C2DCF8'})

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
def mate_shovel(m):
    """Снежная лопата: широкий ковш, в него глыба ложится."""
    grip(m, (0, 0, -1.6), (0, 0, 2.5), .19, ('Wood', 'Wood2'), 3); m.cyl((0, 0, 2.3), (0, 0, 3.1), .27, .3, 'Tin2', 8, bevel=.05, group='round')
    m.beam((-.62, 0, -2.2), (.62, 0, -2.2), .3, .3, 'Red', bevel=.09); [m.beam((s * .56, 0, -2.2), (s * .12, 0, -1.5), .22, .22, 'Red2', bevel=.05) for s in (1, -1)]
    P = []
    for i, z in enumerate((2.85, 3.3, 4.2, 5.2, 6.1)):
        w = (1.25, 1.95, 2.15, 2.1, 2.0)[i]; y0 = (.1, .22, .3, .18, -.18)[i]; P.append([A(x * w, y0 - abs(x) ** 2.4 * (.55, .95, .9, .7, .35)[i], z) for x in (1, .72, .35, 0, -.35, -.72, -1)])
    m.net(P, 'Blue', 'round'); Q = [[p + A(0, .16, 0) for p in r][::-1] for r in P]; m.net(Q, 'Blue2', 'back')
    for e in (P[0], [r[0] for r in P], [r[-1] for r in P]):
        for p, q in zip(e, e[1:]): m.cyl(p + A(0, .08, 0), q + A(0, .08, 0), .13, .13, 'Blue2', 6, group='round')     # край ковша
    top = P[-1]
    for p, q in zip(top, top[1:]): m.beam(p + A(0, .06, .05), q + A(0, .06, .05), .3, .5, 'Tin3', up=(0, 0, 1), bevel=.05)
    for x in (-.35, .35): m.pipe([P[k][3 + (-1 if x > 0 else 1)] + A(0, -.05, 0) for k in range(1, 4)], lambda t: .1, ['Dot'], 'Body', 'rib', n=4, sides=5)

@K.prop
def mate_quilt(m):
    """Пружинный матрас: глыба вминается и вылетает обратно. Держат за петли по бокам."""
    U, V = np.linspace(0, 1, 13), np.linspace(0, 1, 17); W, H = 4.6, 6.2
    def sheet(s):
        G = []
        for v in V:
            r = []
            for u in U:
                e = min(1, 9 * min(u, 1 - u, v, 1 - v)) ** .5; q = abs(math.sin(3 * math.pi * u) * math.sin(4 * math.pi * v)) ** .45; r.append(A((u - .5) * W, -s * (.42 * e + .24 * q * e), (v - .5) * H + 1.2))
            G.append(r[::-1] if s > 0 else r)
        return G
    def paint(i, j, c, n): return 'Dot' if ((i // 4) + (j // 4)) % 2 else 'Cloth'
    m.net(sheet(1), paint, 'round'); m.net(sheet(-1), lambda i, j, c, n: 'Cloth2' if ((i // 4) + (j // 4)) % 2 else 'Dot2', 'round')
    x, a, b = W / 2, -H / 2 + 1.2, H / 2 + 1.2; ring = [(-x, 0, a), (x, 0, a), (x, 0, b), (-x, 0, b)]
    for p, q in zip(ring, ring[1:] + ring[:1]): m.cyl(p, q, .17, .17, 'Red', 7, group='round')
    for p in ring: m.ball(p, .22, 'Red')
    for i in (1, 2):
        for j in (1, 2, 3): m.stone(((i / 3 - .5) * W, -.42, (j / 4 - .5) * H + 1.2), (.17, .12, .17), 'Gold', 3, 10, flat=-9)
    for s in (1, -1): m.pipe([(s * (x - .05), .3, .5), (s * (x + .1), .85, .75), (s * (x + .1), .85, 1.6), (s * (x - .05), .3, 1.85)], lambda t: .13, ['Red2'], 'Body', 'loop', n=8, sides=5)

@K.prop
def mate_sign(m):
    """Дорожный знак, вырванный с обочины вместе с комом земли: ромб с лапой."""
    m.beam((0, 0, -2.3), (0, 0, 5.2), .36, .3, 'Tin2', up=(0, 1, 0), bevel=.06)
    for i in range(6): m.box((0, -.17, -1.6 + i * 1.0), (.12, .04, .2), 'Ink', bevel=0)
    m.stone((0, 0, -2.7), (.75, .7, .62), 'Wood2', 5, 22, flat=-9); m.puff((.05, 0, -2.4), (.72, .66, .3), ['Snow'], 8, low=.0, wob=.15)
    n0 = len(m.t)
    for r, y0, y1, c in ((2.25, .12, -.02, 'Tin2'), (2.25, -.02, -.12, 'Ink'), (2.02, -.12, -.18, 'Gold')): m.cyl((0, y0, 0), (0, y1, 0), r, r, c, 4, bevel=0, spin=0)
    m.turn(n0, (0, 0, 0), (0, 0, 0))
    b = np.concatenate([t[1] for t in m.t[n0:]]); top = b[b[:, 2].argmax()]
    if abs(top[0]) > .3: m.turn(n0, (0, 45, 0))
    m.turn(n0, (0, 0, 0), (0, -.26, 4.3)); F = lambda x, z: (x, -.47, 4.3 + z)
    m.cyl(F(0, -.42), (0, -.42, 3.88), .62, .62, 'Ink', 9)
    for x, z in ((-.78, .22), (-.3, .68), (.3, .68), (.78, .22)):
        m.stone(F(x, z), (.23, .06, .3), 'Ink', 4, 12, (0, -x * 22, 0), flat=-9); m.lathe([(.12, 0), (0, .32)], ['Ink'], F(x * 1.12, z + .24), (0, x * 24, 0), 4)
    for z in (-1.55, 1.55): m.stone((0, -.47, 4.3 + z), (.12, .06, .12), 'Tin3', 3, 8, flat=-9)

K.done()
