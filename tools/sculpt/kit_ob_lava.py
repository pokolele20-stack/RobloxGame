"""Препятствия мира 6 «лава».
ob_slab плита базальта на полосу, 18 x 20, верх на уровне дороги (z = 0), низ на -2,4, центр в середине, стыкуется без щели во все стороны; ob_slab_crack она же треснула: осколки Bit1..Bit12 поверх светящейся лавы; ob_slab_bits глыбы на разлёт, узлы Bit1..Bit6;
ob_vent жерло на полосу радиусом 7, спит; ob_vent_hot оно же раскалилось; ob_flame столб огня: языки F1..F4 один в другом, оси у земли, высота 26; ob_lava_beam застывшая лава между двумя столбами сот, проём 7,5."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('lava'); K = W.K; circ, rings, hexcol, boulder, wisp, glass, basalt = W.circ, W.rings, W.hexcol, W.boulder, W.wisp, W.glass, W.basalt
BOX = [(-9, -10), (9, -10), (9, 10), (-9, 10)]; COL = ('Slate', 'SlateL', 'Slate', 'SlateD', 'SlateL', 'Slate')
SEED = [(-5.2, -8.6), (2.6, -9.4), (7.2, -5.0), (-1.4, -4.0), (-6.6, -1.8), (3.6, .2), (-2.6, 2.6), (7.4, 4.4), (-6.8, 6.4), (1.6, 6.4), (-3.0, 10.4), (5.6, 10.2)]; SEED = [(x, y / 1.2) for x, y in SEED]
def quad(m, c, *P, group='side'): P = [A(p[0] * .994, p[1] * .995, p[2]) for p in P]; m.t += [[c, np.array((P[0], P[1], P[2])), [{'Body': 1.0}] * 3, group], [c, np.array((P[0], P[2], P[3])), [{'Body': 1.0}] * 3, group]]
def ash(m, q, z): c = np.mean(q, 0); flat(m, [(c[0] + (p[0] - c[0]) * .42, c[1] + (p[1] - c[1]) * .42) for p in q], 'Ash', z, 'ash')
@K.prop
def ob_slab(m):
    flat(m, BOX, 'GlowRed', -.42, 'lava')      # тонкие тёплые швы между плитами панциря
    for a, b in zip(BOX, BOX[1:] + BOX[:1]):
        for c, z0, z1 in (('Obs', -2.4, -1.7), ('SlateD', -1.7, -.75), ('GlowRed', -.75, -.42)): quad(m, c, (*a, z0), (*b, z0), (*b, z1), (*a, z1))
    for i, q in enumerate(cells(BOX, SEED, .34)):
        plate(m, q, -.8, 0, COL[i % 6], 'SlateD', 'SlateL' if COL[i % 6] != 'SlateL' else 'Ash', .28, (0, 0), 'plate', bottom=False)
        if i in (3, 6, 9): ash(m, q, .03)
CR = cells(BOX, SEED, 1.5); PIV = {f'Bit{i + 1}': (*np.mean(q, 0), -1.0) for i, q in enumerate(CR)}
@K.prop(nodes=PIV)
def ob_slab_crack(m):
    m.lit = lambda v: .6; r = np.random.default_rng(3); S = [(r.uniform(-9, 9), r.uniform(-10, 10)) for _ in range(12)]
    for i, q in enumerate(cells(BOX, S)): flat(m, q, ('Glow', 'GlowRed', 'GlowHot', 'GlowRed')[i % 4], -1.5, 'pool')
    for a, b in zip(BOX, BOX[1:] + BOX[:1]): quad(m, 'RedD', (*a, -2.4), (*b, -2.4), (*b, -1.5), (*a, -1.5))
    for i, q in enumerate(CR):      # осколки просели и наклонились, края раскалены
        n0 = len(m.t); t = r.uniform(-.075, .075, 2); d = (0, .25, .5, .12)[i % 4]; plate(m, q, -1.9 - d, -.12 - d, COL[i % 6], 'Red', 'GlowRed' if i % 3 == 1 else 'SlateL', .34, tuple(t), 'plate', bottom=False)
        m.on(n0, f'Bit{i + 1}')
    for t in m.t: t[1][:, 2] = np.minimum(t[1][:, 2], .25)

BITS = ((0, 0, 3.0, 5, 1), (5.0, 2.2, 2.3, 4, 2), (-4.8, 1.8, 2.5, 5, 3), (3.2, -3.6, 2.0, 5, 4), (-3.0, -3.4, 1.8, 4, 5), (7.4, -1.8, 1.4, 4, 6))
@K.prop(nodes={f'Bit{i + 1}': (x, y, 1.0) for i, (x, y, *_) in enumerate(BITS)})
def ob_slab_bits(m):
    for i, (x, y, r, n, s) in enumerate(BITS):
        rr = np.random.default_rng(s); q = [(r * rr.uniform(.8, 1.15) * math.cos(TAU * (j + .2 * s) / n), r * rr.uniform(.8, 1.15) * math.sin(TAU * (j + .2 * s) / n)) for j in range(n)]; n0 = len(m.t)
        plate(m, q, 0, .55, 'Red', 'RedD', group='plate'); plate(m, [(a * .97, b * .97) for a, b in q], .55, 1.5, COL[i], 'SlateD', 'SlateL' if COL[i] != 'SlateL' else 'Ash', .3); flat(m, [(a * 1.02, b * 1.02) for a, b in q][::-1], 'GlowRed', 0, 'lava')
        for t in m.t[n0:]:
            if t[3] == 'lava': t[1] = t[1][[0, 2, 1]] - A(0, 0, .04)
        m.turn(n0, ((14, -22, 30, -34, 24, 48)[i], (-10, 26, -18, 14, -30, 20)[i], 57 * i)); lo = min(t[1][:, 2].min() for t in m.t[n0:]); m.turn(n0, at=(x, y, -lo)); m.on(n0, f'Bit{i + 1}')

def crater(m, hot):
    n = 14
    for i in range(n):      # венец: соты разной высоты, скошены наружу
        a = TAU * i / n; h = (2.5, 1.7, 2.9, 1.5, 2.2)[i % 5]; hexcol(m, 5.5 * math.cos(a), 5.5 * math.sin(a), 1.3, h, ('Ash', 'SlateL')[i % 2] if not hot else ('SlateL', 'Red')[i % 2], ('Slate', 'SlateD', 'SlateL') if not hot else ('Char', 'RedD', 'CharL'), spin=a / TAU * 6, slope=(-.22 * math.cos(a), -.22 * math.sin(a)), lean=(.35 * math.cos(a), .35 * math.sin(a)))
        a += TAU / n / 2; hexcol(m, 6.55 * math.cos(a), 6.55 * math.sin(a), .85, (1.0, .6, 1.3)[i % 3], ('Slate', 'Ash')[i % 3 == 2], spin=.3)
        if hot: c, s = math.cos(a), math.sin(a); m.box((5.6 * c, 5.6 * s, .8), (2.3, .5, 1.6), ('Glow', 'GlowRed')[i % 2], (0, 0, math.degrees(a)), 0)      # щели между столбами раскалены
    n0 = len(m.t); rings(m, [circ(5.0, 1.25, 18), circ(3.9, .75, 18), circ(3.4, .3, 18)], lambda i, j: (('Char', 'SlateD')[i] if j % 3 else 'CharL') if not hot else ('Red', 'GlowRed')[i], 'bowl', (False, False))
    for t in m.t[n0:]:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
@K.prop
def ob_vent(m):
    crater(m, False); r = np.random.default_rng(6); C = [(0, 0)] + [(2.3 * math.cos(TAU * i / 6 + .3), 2.3 * math.sin(TAU * i / 6 + .3)) for i in range(6)]      # корка-пробка: жар едва тлеет в щелях
    ring = [(3.75 * math.cos(TAU * i / 14), 3.75 * math.sin(TAU * i / 14)) for i in range(14)]; flat(m, ring, 'RedD', .5, 'pool')
    for i, q in enumerate(cells(ring, C, .3)): plate(m, q, .4, 1.0 if i else 1.25, ('SlateD', 'Slate', 'Char')[i % 3], 'Obs', 'Slate', .25, tuple(r.uniform(-.07, .07, 2)), 'crust', bottom=False)
    floor(m)
@K.prop
def ob_vent_hot(m):
    crater(m, True); rings(m, [circ(3.95, .55, 14), circ(3.3, .95, 14, .5), circ(2.0, 1.15, 14), [A(0, 0, 1.45)]], lambda i, j: ('GlowRed', 'Glow', 'GlowHot')[i], 'pool', (False, False))
    for i in range(7):      # язычки лезут между сотами: видно сбоку, с саней
        a = TAU * (i + .5) / 7; c, s = math.cos(a), math.sin(a); wisp(m, [(3.3 * c, 3.3 * s, .7), (4.0 * c, 4.0 * s, 2.3), (3.3 * c - .6 * s, 3.3 * s + .6 * c, 4.0 + 1.0 * (i % 2))], .85, .55, ('GlowRed', 'Glow')[i % 2], 3, 5, 'fire')
    for i in range(5): a = TAU * i / 5 + .5; m.stone((2.6 * math.cos(a), 2.6 * math.sin(a), 1.0), (.85, .75, .4), 'RedD', i + 2, 9, flat=-.3)
    floor(m)

@K.prop(nodes={f'F{i}': (0, 0, 0) for i in range(1, 5)})
def ob_flame(m):
    # закрученный столб: F1 красные наружные языки, F2 оранжевые между ними, F3 жёлтое ядро, F4 оторвавшиеся клочья и искры. Кадр мерцания: качать и тянуть F1..F4 вразнобой
    def ring(k, r0, r1, H, w, col, turn, a0, belly=.3):
        for i in range(k):
            a = TAU * i / k + a0; h = H[i % len(H)]; p = lambda r, da, z: (r * math.cos(a + da), r * math.sin(a + da), z); wisp(m, [p(r0, 0, 0), p(r1, turn * .28, h * .26), p(r1 * .92, turn * .58, h * .54), p(r1 * .55 + .4 * (i % 2), turn * .82, h * .8), p(r1 * (.62, .2, .75, .35, .5)[i % 5], turn, h)], w, w * .72, col, 9, 6, 'fire', .72, belly)
    ring(5, 3.0, 4.1, (26, 16, 21, 13, 23), 1.95, 'GlowRed', 1.15, 0); m.on(0, 'F1'); n0 = len(m.t)
    ring(5, 2.6, 3.6, (14, 20, 11, 18, 12.5), 1.7, 'Glow', 1.05, .62); m.on(n0, 'F2'); n0 = len(m.t)
    wisp(m, [(0, 0, 0), (.5, .2, 5), (-.4, .1, 10), (.5, 0, 16), (-.3, 0, 22.5)], 3.1, 3.1, 'GlowHot', 8, 8, 'fire', .8, .3); m.on(n0, 'F3'); n0 = len(m.t)
    for i in range(9):
        a = 2.4 * i; z = 9 + 1.75 * i; r = 4.4 - .24 * i; s = .85 - .045 * i; o = A(r * math.cos(a), r * math.sin(a), z); m.faces([o + A(0, 0, 1.7 * s), o - A(0, 0, 1.2 * s)] + [o + A(.62 * s * math.cos(a + TAU * j / 4), .62 * s * math.sin(a + TAU * j / 4), 0) for j in range(4)], [(0, 2 + j, 2 + (j + 1) % 4) for j in range(4)] + [(1, 2 + (j + 1) % 4, 2 + j) for j in range(4)], ('GlowHot', 'Glow', 'GlowRed')[i % 3], group='fire')
    m.on(n0, 'F4')

@K.prop
def ob_lava_beam(m):
    r = np.random.default_rng(5); T = W.spline([(-33, 0, 8.9), (-22, .3, 9.35), (-11, -.3, 9.1), (0, .2, 9.4), (11, -.3, 9.1), (22, .3, 9.35), (33, 0, 8.9)])
    cord(m, T, lambda s: 1.12, 'GlowRed', 24, 6, .02, 0, False, 'lava')      # жар внутри
    X = [0, .075, .16, .235, .315, .39, .47, .545, .62, .70, .775, .855, .925, 1.0]
    for i in range(13):      # глыбы нанизаны на жар, в стыках светится
        a, b = X[i] + .006, X[i + 1] - .006; N = 8; G = []; col = basalt if i % 3 else glass
        for s, k in ((a, .8), (a + (b - a) * .22, 1.0), (a + (b - a) * .76, .98), (b, .78)):
            c = T(s); G.append([c + A(0, math.cos(TAU * (j + .5) / N), math.sin(TAU * (j + .5) / N) * .97) * k * 1.72 * r.uniform(.93, 1.03) for j in range(N)])
        n0 = len(m.t); rings(m, G, 'x', 'rock')
        for t in m.t[n0:]: t[0] = col(t[1].mean(0), unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])))
    for i, s in enumerate(np.linspace(.09, .91, 15)):      # застывшие капли до 7,5; каждая третья ещё горит
        p = T(s) + A(0, (.9, -.9, .2)[i % 3], -.9); z = 7.5 + (.0, .35, .15, .5)[i % 4]; m.lock([tuple(p + A(0, 0, .5)), (p[0], p[1], (p[2] + z) / 2), (p[0], p[1], z)], .62, .56, (0, 1, 0), [('Obs', 'Glow', 'ObsL')[i % 3]], 'Body', 'drip', n=3, sides=5, w0=.95, peak=.1, mirror=False)
    for x in (-18, 0, 18):      # над каждой полосой раскалённый клин: «ниже»
        for f in (1, -1): p = T((x + 33) / 66); on = [(-1.25, .45), (0, -.55), (1.25, .45), (1.25, 1.05), (0, .1), (-1.25, 1.05)]; [m.t.append(['GlowHot', (lambda t: t if (np.cross(t[1] - t[0], t[2] - t[0])[1] > 0) == (f > 0) else t[[0, 2, 1]])(np.array([A(x + u, p[1] + f * 1.86, p[2] + v - .2) for u, v in q])), [{'Body': 1.0}] * 3, 'mark']) for q in ((on[0], on[1], on[4]), (on[0], on[4], on[5]), (on[1], on[2], on[3]), (on[1], on[3], on[4]))]
    for s in (1, -1):
        g = [(0, 0, 10.4), (1, 0, 8.0), (0, 1, 7.0), (-1, 1, 8.6), (-1, 0, 6.6), (0, -1, 6.2), (1, -1, 8.4), (2, -1, 4.4), (1, 1, 4.0), (-1, 2, 3.2), (1, -2, 3.4), (2, 0, 2.6), (0, -2, 2.4)]
        for i, (a, b, h) in enumerate(g): x = s * (35.6 + 1.9 * 1.74 * (a + b * .5)); hexcol(m, x, 1.9 * 1.51 * b, 1.9, h, 'Ash', spin=.5, slope=(.1 * ((i * 7) % 3 - 1), .1 * ((i * 5) % 3 - 1)), bev=.16)
        for f in (1, -1): W.flow(m, [(s * 33.6, f * 2.6, 8.7), (s * 32.0, f * 3.6, 7.6), (s * 31.6, f * 4.0, 4.0), (s * 31.4, f * 4.4, 1.0), (s * 31.2, f * 5.6, .3)], 1.5, .4, out=(0, f, .4)); W.pool(m, 1.9, .45, (s * 31.4, f * 5.8, 0), 8, 3, .8)
        wisp(m, [(s * 36, 0, 9.6), (s * 37.4, .2, 12.5), (s * 35.6, 0, 15.4), (s * 34.2, 0, 17.6)], 1.7, 1.5, n=6); wisp(m, [(s * 37.6, .8, 8.0), (s * 39.4, 1.0, 10.4), (s * 38.6, .8, 13)], 1.2, 1.0, n=5, sides=5); wisp(m, [(s * 35, -1.0, 9.6), (s * 34.0, -1.2, 11.6), (s * 34.8, -1.0, 13.4)], .8, .7, 'Glow', 4, 5, 'fire')
    floor(m)
K.done()
