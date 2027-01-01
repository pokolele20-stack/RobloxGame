"""Весна под копытами лесного оленя (верхом, src/client/mounts/SpiritStag.luau): полянка, папоротник и два цветка вырастают из снега на трюке. Краски мира «лес», своей палитры нет.
Замысел: на белом снегу читается яркая зелень и фиолетовые лепестки с медовой серединой. Полянка с рваным краем, чтобы не было круглого блина; цветок стоит на гнутом стебле и смотрит чуть вбок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lib
from props import *
keep, lib.kit_export = getattr(lib, 'kit_export', None), lambda k: None
from kit_pine import K as PINE
lib.kit_export = keep
K = Kit('bloom', PINE.colors); K.look = 'kit_pine'

def stem(m, P, r, c='PineL'):
    for a, b in zip(P, P[1:]): m.cyl(a, b, r, r * .86, c, 6, group='stem'); r *= .86

def flower(m, o, tip, L, W, cols, n=6, cup=.55, heart=.2):
    """Лепестки вокруг o: каждый лист домиком поднимается и отгибается наружу."""
    n0 = len(m.t)
    for k in range(n): m.leaf((0, 0, 0), 360 / n * k + 8, L, W, 1.0 * cup, (cols[0], cols[1], cols[2]), bend=cup * .75, fold=.35, group='petal')
    for k in range(n): m.leaf((0, 0, .05), 360 / n * (k + .5), L * .72, W * .8, 1.9 * cup, (cols[1], cols[0], cols[2]), bend=cup * .9, fold=.35, group='petal2')
    m.ball((0, 0, .16), (heart, heart, heart * .8), 'Honey', group='heart'); m.turn(n0, tip, o)

@K.prop
def bloom_star(m):
    """Высокий цветок: гнутый стебель, два листа, звезда в два ряда лепестков."""
    P = [(0, 0, -.25), (.06, -.05, .5), (-.02, -.16, 1.15), (-.16, -.34, 1.7)]; stem(m, P, .11)
    m.leaf((.03, -.02, .2), 25, 1.0, .26, .95, ('Moss', 'PineL', 'PineD'), bend=.55); m.leaf((.03, -.03, .32), 200, .85, .23, 1.1, ('PineL', 'Moss', 'PineD'), bend=.6)
    flower(m, P[-1], (38, -14, 0), .78, .27, ('VioL', 'Vio', 'Vio'))

@K.prop
def bloom_low(m):
    """Низкий белый цветок парой: один раскрыт, второй бутон."""
    P = [(0, 0, -.2), (-.05, .02, .35), (-.14, -.08, .78)]; stem(m, P, .09); flower(m, P[-1], (24, 20, 0), .56, .2, ('Cream', 'Birch', 'VioL'), n=5, heart=.17)
    Q = [(.1, .05, -.2), (.25, .1, .25), (.42, .05, .56)]; stem(m, Q, .07); n0 = len(m.t); m.turned([(.0, -.02), (.17, .12, .02), (.2, .3, .03), (.0, .56)], ['PineL', 'Cream', 'VioL'], 6, group='bud'); m.turn(n0, (0, -18, 0), Q[-1])
    for a, l in ((70, .7), (-60, .62), (165, .66)): m.leaf((.04, .02, 0), a, l, .2, .8, ('Moss', 'PineL', 'PineD'), bend=.6)

@K.prop
def bloom_fern(m):
    """Папоротник: семь зубчатых листьев розеткой, три молодых торчком."""
    for k in range(7): m.leaf((0, 0, -.05), 51.4 * k + (9 if k % 2 else 0), 1.25 + .2 * (k % 3), .27, 1.05 + .15 * (k % 2), ('Moss' if k % 2 else 'PineL', 'PineL' if k % 2 else 'Pine', 'PineD'), bend=.85, lobes=3, fold=.3)
    for k in range(3): m.leaf((0, 0, 0), 120 * k + 30, .8, .18, 1.9, ('Lime', 'Moss', 'PineL'), bend=.9, lobes=2, fold=.3)

@K.prop
def bloom_glade(m):
    """Полянка радиусом 1: плоский мох с рваным краем, по нему светлые пятна. Тянут в ширину, высота своя."""
    rnd = np.random.default_rng(4); n = 26
    rim = [(.9 + (.14 if j % 2 else -.1) * rnd.uniform(.5, 1)) for j in range(n)]; an = [-2 * math.pi * j / n for j in range(n)]
    ring = lambda k, z, w=1.0: [A(math.cos(a) * k * (1 + (r - .9) * w), math.sin(a) * k * (1 + (r - .9) * w), z) for a, r in zip(an, rim)]
    m.net([ring(1.0, 0), ring(.9, .05), ring(.62, .085, .6), ring(.3, .1, .3), [A(0, 0, .11)] * n], lambda i, j, c, v: 'PineL' if i == 0 else 'Lime' if (i * 7 + j * 5) % 9 == 0 else 'Moss' if (j // 2 + i) % 3 else 'PineL', 'moss', loop=True)
K.done()
