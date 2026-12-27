"""Выброс из жерла во въезде в лаву (src/client/arrives/lava.luau). Начало координат в жерле: сцена растит предметы от него за десятую секунды.
arrive_blast белая сердцевина и языки огня веером, arrive_puffs клубы вокруг, как облако над вулканом, arrive_gob1 и arrive_gob2 капли, на которые он распадается."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('arrive_lava', {'GlowW': '#FFF9E2', 'GlowY': '#FFD02E', 'GlowO': '#FF7A1C', 'Cream': '#FFE9A8', 'Yel': '#FFC21F', 'Or': '#F7611A', 'Red': '#D92F1B', 'Slate': '#5F5F92', 'SlateD': '#38355F'})
FIRE = ['GlowW', 'GlowW', 'GlowY', 'GlowY', 'GlowO', 'GlowO', 'Red']
DIM = {'GlowW': 'Cream', 'GlowY': 'Yel', 'GlowO': 'Or', 'Red': 'Red'}

def tongue(m, deg, L, w, bend, y=0, z0=2):
    """Язык: гранёный, у корня белый, к острию красный, загнут. Грани с теневой стороны без свечения, поэтому форма читается."""
    a = math.radians(deg); d, s = A(math.sin(a), 0, math.cos(a)), A(math.cos(a), 0, -math.sin(a)); R = []; n = 7
    for i, (u, k) in enumerate(((0, .75), (.18, 1.0), (.36, .92), (.54, .74), (.7, .5), (.86, .26), (1, .02))):
        c = d * L * u + s * bend * (u ** 1.6 + .22 * math.sin(u * 5.5)) + A(0, y * u, z0); r = w * k * (1.0 + .1 * (-1) ** i)
        R.append([c + s * r * math.cos(t) + A(0, r * .62 * math.sin(t), 0) for t in (-math.pi * 2 * (j + .25 * (i % 2)) / 6 for j in range(6))])
    def col(i, j, c, q): return DIM[FIRE[i]] if q[2] < -.12 or q @ s > .72 else FIRE[i]
    m.net(R, col, 'hard', loop=True)

@K.prop
def arrive_blast(m):
    for i, (deg, L, w, b) in enumerate(((-84, 47, 7.5, -13), (-63, 62, 9.5, -12), (-43, 58, 9, 9), (-26, 74, 11, -10), (-8, 66, 10, 9), (10, 80, 11.5, 11), (29, 62, 10, -9), (45, 71, 10.5, 12), (64, 54, 9, -8), (83, 50, 8, 13))):
        tongue(m, deg, L, w, b, y=(-9, 7, -4, 10, -11, 4, 9, -7, 6, -5)[i])
    hot = lambda c, q: 'GlowW' if q[2] > -.1 and q[0] < .6 else 'GlowY' if q[2] > -.5 else 'GlowO'
    for (x, z, r), sd in zip(((0, 20, 19), (-17, 13, 13), (18, 14, 14), (-9, 36, 13), (11, 38, 12)), range(5)): m.stone((x, 0, z), (r, r * .6, r), hot, sd + 3, 22, flat=-9)

@K.prop
def arrive_puffs(m):
    cloud = lambda c, q: 'GlowO' if q[2] < -.45 else 'Or' if q[2] < -.1 else 'Red' if q[2] < .22 else 'Slate' if q[0] < .3 else 'SlateD'
    for i, (x, z, r) in enumerate(((-47, 16, 9), (-50, 34, 11), (-38, 52, 11), (-20, 68, 12), (3, 76, 13), (26, 68, 12), (43, 51, 12), (53, 32, 10), (48, 14, 8.5), (-31, 62, 7), (15, 82, 8), (55, 42, 6))): m.stone((x, 6 * (-1) ** i, z), (r, r * .8, r * .86), cloud, i + 11, 18, flat=-9)

def gob(m, r, L, seed, a, b):
    m.stone((0, 0, 0), (r, r, r * 1.1), lambda c, q: a if q[2] > -.2 else b, seed, 14, flat=-9)
    m.cyl((0, 0, r * .5), (.15 * r, 0, r * .5 + L), r * .72, 0, b, 5)

@K.prop
def arrive_gob1(m): gob(m, 2.6, 6.5, 3, 'GlowW', 'GlowY')

@K.prop
def arrive_gob2(m): gob(m, 2.0, 5.0, 8, 'GlowY', 'GlowO')

K.done()
