"""Препятствия мира 5 «сладости».
ob_jelly батут 12 x 12: желе на своём узле Jelly (сжимать по высоте от подставки, z = 1,2), ягоды внутри на узле Fruit с той же осью; ob_waffle вафельная стена, секция 18 x 11, стыкуется в ряд; ob_carousel карусель: торт-основание стоит,
узел Turn крутит столб, шатёр и две карамельные лапы до 26 от оси (низ 1,5, верх 4,5); ob_candy_beam балка из трости между двумя тростями-крюками, проём 7,5; ob_ammo_cake кусок торта."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('candy'); K = W.K; circ, rings, whip, stripes, swirl, sprinkle = W.circ, W.rings, W.whip, W.stripes, W.swirl, W.sprinkle
K.clear = {'ob_jelly': {'Jelly': .28}}
def box_ring(r, z, n=24, sq=5.0, wav=0.0):      # скруглённый квадрат с полуразмером r
    out = []
    for i in range(n): a = TAU * (i + .5) / n; c, s = math.cos(a), math.sin(a); k = (abs(c) ** sq + abs(s) ** sq) ** (-1 / sq) * (1 - (wav if i % 2 else 0)); out.append(A(r * c * k, r * s * k, z))
    return out
def cherry(m, at, r=.9, col='Red', stem=True):
    m.stone(at, (r, r, r * .95), col, 4, 18, flat=-9); m.stone((at[0] - r * .35, at[1] + r * .4, at[2] + r * .62), (r * .26, r * .26, r * .2), 'Cream', 2, 6, flat=-9)
    if stem: m.cyl((at[0], at[1], at[2] + r * .8), (at[0] + r * .5, at[1], at[2] + r * 2.0), r * .11, r * .09, 'LimeD', 4)
def berry(m, at, r, rot=(0, 0, 0)):      # клубника: остриём вверх, семечки, хвостик снизу спрятан в креме
    n0 = len(m.t); rings(m, [circ(r * .75, 0, 8), circ(r, r * .55, 8, .5), circ(r * .72, r * 1.25, 8), circ(r * .3, r * 1.75, 8, .5), [A(0, 0, r * 1.95)]], lambda i, j: 'RedD' if i == 0 else 'Red', 'berry', (False, False))
    for i in range(7): a = TAU * i / 7 * 2 + .3; z = (.55, 1.0, 1.4)[i % 3] * r; q = (1.0, .84, .58)[i % 3] * r; m.stone((q * math.cos(a), q * math.sin(a), z), (r * .1,) * 3, 'Yel', i, 6, flat=-9)
    m.turn(n0, rot, at)

@K.prop(nodes={'Jelly': (0, 0, 1.2), 'Fruit': (0, 0, 1.2)})
def ob_jelly(m):
    # подставка: печенье с кремовой оборкой, посыпка
    rings(m, [box_ring(6.0, 0, 28, 5, .05), box_ring(6.3, .5, 28, 5, .05), box_ring(6.1, .95, 28, 5, .05), box_ring(5.6, 1.15, 28, 5)], lambda i, j: ('Cake', 'CakeL', 'Waffle')[i], 'cookie', (False, True))
    for i in range(20):
        p = box_ring(5.55, .85, 20, 5)[i]; whip(m, p, 1.05, 1.15, 'Cream' if i % 2 else 'Pink', 4, .6, (0, 0, 40 * i), prof=((.9, 0), (1, .25), (.62, .65), (0, 1)))
    n0 = len(m.t); n = 28      # желе: волнистый кекс из формочки, две ступени
    P = [(4.9, 1.1, .1), (5.05, 2.2, .1), (4.75, 3.2, .1), (4.1, 3.75, .09), (3.7, 3.8, .08), (3.6, 4.5, .08), (3.1, 5.0, .06), (1.6, 5.15, .0)]; rings(m, [box_ring(r, z, n, 4.2, w) for r, z, w in P] + [[A(0, 0, 5.1)]], lambda i, j: 'BlueD' if i < 2 or (i in (2, 5) and j % 2) else 'Blue', 'jelly', (False, False))
    for q in range(4):      # стрелки «вверх» по бокам, светятся
        a = TAU * q / 4; d = A(math.cos(a), math.sin(a), 0); x = A(-math.sin(a), math.cos(a), 0)
        for zz, k in ((2.0, 1.25), (3.0, .95)): f = lambda u, v: d * (float(np.interp(zz + v * k * .62, [1.1, 2.2, 3.2, 3.75], [5.1, 5.25, 4.95, 4.4])) + .12) + x * u * k + A(0, 0, zz + v * k * .62); W_t = [(f(-1.2, -.35), f(0, .5), f(0, 1.15)), (f(-1.2, -.35), f(0, 1.15), f(-1.2, .3)), (f(1.2, -.35), f(1.2, .3), f(0, 1.15)), (f(1.2, -.35), f(0, 1.15), f(0, .5))]; [m.t.append(['Glow', (lambda t: t if np.cross(t[1] - t[0], t[2] - t[0]) @ d > 0 else t[[0, 2, 1]])(np.array(t)), [{'Body': 1.0}] * 3, 'arrow']) for t in W_t]
    m.on(n0, 'Jelly'); n0 = len(m.t)
    for x, y, z, r, c in ((-2.2, 1.6, 2.4, .95, 'Red'), (1.9, 2.2, 2.2, .85, 'Vio'), (2.4, -1.5, 2.6, .95, 'Red'), (-1.7, -2.2, 2.2, .9, 'Vio'), (.2, .1, 3.2, 1.0, 'Yel')): m.stone((x, y, z), (r, r, r), c, 5, 14, flat=-9)
    rings(m, [circ(2.6, 5.0, 12), circ(2.5, 5.3, 12), circ(1.7, 5.35, 12), circ(1.6, 5.1, 12)], 'Cream', 'cream', (False, False)); rings(m, [circ(1.62, 5.05, 12), circ(1.5, 5.28, 12), [A(0, 0, 5.3)]], 'GlowMint', 'cream', (False, False))
    m.on(n0, 'Fruit')
    for sx in (1, -1):
        for sy in (1, -1): cherry(m, (sx * 5.0, sy * 5.0, 1.75), .95, stem=False)
    floor(m)

@K.prop
def ob_waffle(m):
    # клетка: 6 x 4 ячеек с каждой стороны, рёбра толстые, на дне ячеек сироп
    X = np.linspace(-9, 9, 7); Z = np.linspace(.9, 9.9, 5); T, D = 1.35, .55; rnd = np.random.default_rng(2); b = .42
    for sy in (1, -1):
        def q(c, *P):
            P = [A(x, sy * y, z) for x, y, z in P]; P = P if sy < 0 else P[::-1]; m.t += [[c, np.array((P[0], P[1], P[2])), [{'Body': 1.0}] * 3, 'waffle'], [c, np.array((P[0], P[2], P[3])), [{'Body': 1.0}] * 3, 'waffle']]
        for i in range(6):
            for k in range(4):
                x0, x1, z0, z1 = X[i], X[i + 1], Z[k], Z[k + 1]; e = .3; O = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]; I = [(x0 + b, z0 + b), (x1 - b, z0 + b), (x1 - b, z1 - b), (x0 + b, z1 - b)]; J = [(x0 + b + e, z0 + b + e), (x1 - b - e, z0 + b + e), (x1 - b - e, z1 - b - e), (x0 + b + e, z1 - b - e)]; syr = (i * 7 + k * 5 + (sy > 0)) % 4 == 0
                for s in range(4): t = (s + 1) % 4; q('Waffle', (O[s][0], T, O[s][1]), (O[t][0], T, O[t][1]), (I[t][0], T, I[t][1]), (I[s][0], T, I[s][1])); q('CakeL' if s in (0, 1) else 'Cake', (I[s][0], T, I[s][1]), (I[t][0], T, I[t][1]), (J[t][0], D, J[t][1]), (J[s][0], D, J[s][1]))
                dd = D + (.3 if syr else 0); f = .17 if syr else 0; q('Red' if syr else 'Cake', *[(x + (-f if x < (x0 + x1) / 2 else f), dd, z + (-f if z < (z0 + z1) / 2 else f)) for x, z in J])
        q('CakeL', (-9, T, 0), (9, T, 0), (9, T, .9), (-9, T, .9))
    for s in (1, -1): p = [A(s * 9, -T, 0), A(s * 9, T, 0), A(s * 9, T, 10.6), A(s * 9, -T, 10.6)]; p = p if s > 0 else p[::-1]; m.t += [['Cake', np.array(t), [{'Body': 1.0}] * 3, 'waffle'] for t in ((p[0], p[1], p[2]), (p[0], p[2], p[3]))]
    # шоколад сверху с потёками на обе стороны, на стыке секций сходится
    n = 24; XX = np.linspace(-9, 9, n + 1); L = [(0 if i in (0, n) else (.6, 2.3, 2.9, 1.0)[i % 4] * rnd.uniform(.7, 1.25)) for i in range(n + 1)]; rows = [[A(x, -T - .28, 9.5 - L[i]) for i, x in enumerate(XX)], [A(x, -T - .42, 9.7 - L[i] * .7) for i, x in enumerate(XX)], [A(x, -T - .3, 10.3) for x in XX], [A(x, -.8, 10.85) for x in XX], [A(x, .8, 10.85) for x in XX], [A(x, T + .3, 10.3) for x in XX], [A(x, T + .42, 9.7 - L[n - i] * .7) for i, x in enumerate(XX)], [A(x, T + .28, 9.5 - L[n - i]) for i, x in enumerate(XX)]]
    m.net(rows[::-1], lambda i, j, c, nn: 'ChocD' if i in (0, 6) else 'Choc', 'choc')
    for s in (1, -1): c = A(s * 9, 0, 10); R = [r[-1 if s > 0 else 0] for r in rows]; m.t += [['Choc', (lambda t: t if np.cross(t[1] - t[0], t[2] - t[0])[0] * s > 0 else t[[0, 2, 1]])(np.array((c, R[i], R[i + 1]))), [{'Body': 1.0}] * 3, 'choc'] for i in range(7)]
    for i in (0, 7):
        for j in range(n): a, c = rows[i][j], rows[i][j + 1]; y = A(0, 1 if i else -1, 0); a2, c2 = a * A(1, 0, 1) + y * (T - .05), c * A(1, 0, 1) + y * (T - .05); [m.t.append(['ChocD', (lambda t: t if np.cross(t[1] - t[0], t[2] - t[0])[2] < 0 else t[[0, 2, 1]])(np.array(t)), [{'Body': 1.0}] * 3, 'choc']) for t in ((a, c, c2), (a, c2, a2))]
    for i, x in enumerate(np.linspace(-7.5, 7.5, 6)): whip(m, (x, 0, 10.6), 1.35, 1.5, 'Cream' if i % 2 else 'Pink', 5, .6, (0, 0, 30 * i), prof=((.9, 0), (1, .2), (.66, .6), (0, 1)))
    for i in range(22): x = rnd.uniform(-8.4, 8.4); s = 1 if i % 2 else -1; z = rnd.uniform(9.6, 10.2); sprinkle(m, (x, s * (T + .36), z), (0, s, .1), rnd.uniform(0, 3), .8, .16, W.SPR[i % 6], 4)
    for x in (-6, 0, 6): cherry(m, (x, 0, 11.7), .8, stem=False)      # вишня на креме
    floor(m)

@K.prop(nodes={'Turn': (0, 0, 0)})
def ob_carousel(m):
    # торт стоит: ярус бисквита с кремом по кругу, радиус 6
    rings(m, [circ(5.7, 0, 24), circ(5.9, .3, 24), circ(5.9, .85, 24), circ(5.5, 1.1, 24)], lambda i, j: ('PinkD', 'Pink', 'Cream')[i], 'cake', (False, True))
    for i in range(16): a = TAU * i / 16; m.stone((5.75 * math.cos(a), 5.75 * math.sin(a), .95), (.62, .62, .52), 'Cream' if i % 2 else 'Yel', i, 8, flat=-.6)
    n0 = len(m.t)
    stripes(m, [(0, 0, 1.0), (0, 0, 7), (0, 0, 14.4)], 1.15, ('Red', 'Cream'), 2, 8, .8); rings(m, [circ(3.9, 1.1, 16), circ(4.1, 2.0, 16), circ(3.8, 4.0, 16), circ(2.4, 4.7, 16), circ(1.3, 5.2, 16)], lambda i, j: ('Mint' if (j // 2) % 2 else 'Cream', 'MintD' if (j // 2) % 2 else 'Pink', 'Cream', 'Cream')[i], 'drum', (False, False))
    for s in (1, -1):      # лапа: толстая трость вдоль X, на конце лежит леденец-вертушка
        stripes(m, [(s * 3.2, 0, 3.0), (s * 13, 0, 3.0), (s * 21.8, 0, 3.0)], 1.08, ('Red', 'Cream'), 2, 8, .55, up=(0, 0, 1)); swirl(m, (s * 23.3, 0, 3.0), (0, .001, 1), 2.7, 1.35, ('Pink', 'Cream'), 2, 16, (.4, .78, 1.0), 1.3, core='Yel')
        m.cyl((s * 21.4, 0, 3.0), (s * 20.4, 0, 3.0), 1.45, 1.45, 'Yel', 10); m.cyl((s * 4.1, 0, 3.0), (s * 5.2, 0, 3.0), 1.45, 1.45, 'Yel', 10)
        for x in (9.4, 15.6): m.cyl((s * x, 0, 3.0), (s * (x + .7), 0, 3.0), 1.36, 1.36, 'GlowPink', 10)
        W.bear(m, (0, s * 2.7, 4.3), .52, ('Lime', 'Or')[s > 0], ('LimeD', 'RedD')[s > 0], (0, 0, 0 if s < 0 else 180))
    # шатёр: клинья через один, фестоны, крем и вишня
    N = 16; col = lambda j: ('Pink', 'Cream')[(j // 2) % 2]; rings(m, [circ(8.4, 12.4, N), circ(8.7, 13.4, N), circ(5.2, 15.4, N), circ(1.7, 17.0, N)], lambda i, j: col(j), 'tent', (False, True)); rings(m, [circ(8.4, 12.4, N), circ(4, 13.6, N), circ(1.0, 14.2, N)][::-1], lambda i, j: 'PinkD', 'tentin', (False, False)); n1 = len(m.t)
    for t in m.t:
        if t[3] == 'tentin' and np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] > 0: t[1] = t[1][[0, 2, 1]]
    for j in range(8): a = TAU * (j + .5) / 8; m.stone((8.45 * math.cos(a), 8.45 * math.sin(a), 12.2), (.75, .75, .75), ('Glow', 'GlowMint')[j % 2], 2, 10, flat=-9)
    whip(m, (0, 0, 16.7), 2.3, 2.4, 'Cream', 6, .6); cherry(m, (0, 0, 19.4), 1.15); m.on(n0, 'Turn'); floor(m)

def bow(m, at, k=1.0, face=1):
    x, y, z = at; f = lambda a, b, c: (x + a * k, y + b * k * face, z + c * k)
    for s in (1, -1):
        m.lock([f(0, .3, 0), f(s * 1.8, .7, 1.0), f(s * 3.1, .5, .3)], 1.35 * k, .55 * k, (0, face, 0), ['Pink'], 'Body', 'bow', n=3, sides=6, w0=.35, peak=.75, mirror=False)
        m.lock([f(0, .25, 0), f(s * .9, .5, -.7), f(s * 1.7, .35, -1.3)], .7 * k, .3 * k, (0, face, 0), ['PinkD'], 'Body', 'bow', n=2, sides=5, w0=.6, peak=.8, mirror=False)
    m.stone(f(0, .5, 0), (.72 * k, .6 * k, .72 * k), 'Yel', 3, 12, flat=-9)
@K.prop
def ob_candy_beam(m):
    for s in (1, -1):      # трость-крюк растёт из пирожного, загиб держит балку
        stripes(m, [(s * 35.2, 0, -.5), (s * 35.2, 0, 8), (s * 34.9, 0, 13.4), (s * 32.6, 0, 16.2), (s * 29.8, 0, 14.6), (s * 29.4, 0, 11.6)], 1.55, ('Mint', 'Cream'), 2, 8, .55, tip=False, most=34)
        n0 = len(m.t); rings(m, [circ(4.6, 0, 16), circ(4.9, .5, 16), circ(4.7, 1.9, 16), circ(4.2, 2.3, 16)], lambda i, j: ('Cake', 'CakeL', 'Pink')[i], 'cake', (False, True)); m.turn(n0, at=(s * 35.2, 0, 0))
        for i in range(9): a = TAU * i / 9; whip(m, (s * 35.2 + 3.7 * math.cos(a), 3.7 * math.sin(a), 2.1), 1.15, 1.5, ('Cream', 'Yel')[i % 2], 4, .6, prof=((.9, 0), (1, .25), (.62, .65), (0, 1)))
        W.gumdrop(m, (s * 38.8, 4.6, 0), 1.9, 2.3, 'Lime', 'LimeD'); W.gumdrop(m, (s * 32.0, 5.0, 0), 1.6, 1.9, 'Or', 'Yel'); swirl(m, (s * 38.2, -4.0, 5.4), (0, 1, .1), 2.4, .8, ('Blue', 'Cream'), 2, 12, core='Yel'); m.cyl((s * 38.2, -4.0, 0), (s * 38.2, -4.0, 3.4), .25, .25, 'Cream', 5)
        for f in (1, -1): bow(m, (s * 29.5, f * 1.3, 10.6), 1.05, f)
    stripes(m, [(-32.6, 0, 9.15), (-12, 0, 9.15), (12, 0, 9.15), (32.6, 0, 9.15)], 1.62, ('Red', 'Cream'), 2, 8, .24, up=(0, 0, 1), most=48)
    for s in (1, -1): m.stone((s * 32.9, 0, 9.15), (1.0, 1.75, 1.75), 'Yel', 3, 14, flat=-9)
    for x in (-18, 0, 18):      # над каждой полосой вертушка с двух сторон
        for f in (1, -1): swirl(m, (x, f * 1.95, 9.25), (0, f, 0), 1.75, .6, ('Blue', 'Cream'), 2, 12, (.45, .85, 1.0), 1.1, core='Glow')
    floor(m)

@K.prop
def ob_ammo_cake(m):
    # клин торта лежит на боку-основании: два бисквита, крем, глазурь с потёками, клубника
    L, w = 1.75, .72; T = [A(-L * .45, 0, 0), A(L * .55, w, 0), A(L * .55 + .14, 0, 0), A(L * .55, -w, 0)]; lay = [(0, .34, 'CakeL', 0), (.34, .46, 'Cream', .05), (.46, .8, 'CakeL', 0), (.8, .98, 'Pink', .07)]
    for z0, z1, c, o in lay: q = [p * (1 + o) for p in T]; rings(m, [[p + A(0, 0, z0) for p in q], [p + A(0, 0, z1) for p in q]], c, 'cake')
    for t, l in ((.12, .34), (.38, .5), (.66, .3), (.9, .46)):
        for s in (1, -1): p = T[0] + (T[1] - T[0]) * t; m.lock([(p[0], s * (p[1] + .04), .95), (p[0], s * (p[1] + .09), .95 - l * .6), (p[0], s * (p[1] + .05), .95 - l)], .15, .08, (-.3, s, 0), ['Pink'], 'Body', 'drip', n=2, sides=5, w0=.9, peak=.75, mirror=False)
    for i in range(3): whip(m, (L * .5, (i - 1) * .48, .95), .27, .34, 'Cream', 4, .5, prof=((.9, 0), (1, .25), (.62, .65), (0, 1)))
    whip(m, (.12, 0, .95), .42, .2, 'Cream', 5, .5, prof=((.9, 0), (1, .4), (.7, 1))); berry(m, (.12, 0, 1.08), .36); sprinkle(m, (-.35, .06, .98), (0, 0, 1), .5, .22, .045, 'Yel', 4); sprinkle(m, (.55, .28, .98), (0, 0, 1), 1.9, .22, .045, 'Blue', 4); sprinkle(m, (.5, -.25, .98), (0, 0, 1), .9, .22, .045, 'Lime', 4)
K.done()
