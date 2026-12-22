"""Мир «сладости»: 12 предметов одного набора. Замысел: всё испечено и облито глазурью. Земля, небо и кромка здесь розовые, поэтому декор держится на мяте, шоколаде и сливках, а розовым почти не пользуется.
Общее для всех: сверху густая глазурь с потёками или взбитая шапка, снизу тёмная шоколадная подошва, полосы идут винтом. Красно-белая полоса только у того, во что можно врезаться.
Идущий по трассе видит сторону +Y, поэтому у препятствий, ворот и торта обе стороны лицевые."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane

K = Kit('candy', {'Cream': '#FFF6E4', 'CreamD': '#F2CFC0', 'Choc': '#7B4030', 'ChocD': '#4B2430', 'Cake': '#C67A3E', 'CakeL': '#F0AE5E', 'Waffle': '#FFCB6B', 'Mint': '#5CE5C6', 'MintD': '#1BA69E', 'Red': '#F52C4C', 'RedD': '#AE113F',
    'Blue': '#4DB5FF', 'BlueD': '#2B68DC', 'Vio': '#9C66F7', 'VioD': '#5A34B8', 'Yel': '#FFDA3A', 'Or': '#FF8F2B', 'Pink': '#FF74BC', 'PinkD': '#CF2F88', 'Lime': '#A4EA4C', 'LimeD': '#4DA836',
    'Glow': '#FFF08A', 'GlowMint': '#86FFE6', 'GlowPink': '#FF9AE6'})
SPR = ('Yel', 'Blue', 'Red', 'Cream', 'Lime', 'Vio')          # посыпка
TAU = 2 * math.pi

def spline(pts):
    """Гладкая кривая ровно через точки: функция доли длины 0..1."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

class Spl(Curl):
    """Кривая через точки для полосатых труб: рамка без перекрута, вертикаль не ломается."""
    def __init__(self, pts, up=(0, 1, 0), n=240):
        f = spline(pts); self.S = np.linspace(0, 1, n); self.P = np.array([f(s) for s in self.S]); self.L = np.linalg.norm(np.diff(self.P, axis=0), axis=1).sum(); d = np.gradient(self.P, axis=0); self.D = d / np.linalg.norm(d, axis=1)[:, None]; u = A(*up); U = []
        for t in self.D: u = unit(u - t * (u @ t)); U.append(u)
        self.U = np.array(U)

def tube(m, pts, r, color, n=10, sides=6, tip=False, group='hard', **k): m.pipe(spline(pts), r if callable(r) else (lambda s: r), [color], 'Body', group, n=n, sides=sides, tip=tip, **k)

def stripes(m, pts, r, cols=('Red', 'Cream'), w=2, sides=8, pitch=1.0, group='cane', tip=False, up=(0, 1, 0), most=60):
    """Карамельная трость: винтовые полосы шириной w граней."""
    cane(m, Spl(pts, up), r if callable(r) else (lambda s: r), lambda ph, j, s: cols[(ph // w) % len(cols)], 'Body', group, sides, pitch, flat=1.0, tip=tip, mirror=False, most=most)

def rings(m, G, color, group='hard', caps=(True, True), closed=True):
    """Оболочка по кольцам точек (кольцо из одной точки: макушка). color: имя или функция(i пояс, j грань). Развёрнута наружу по объёму."""
    f = color if callable(color) else (lambda i, j: color); tr = []
    for i in range(len(G) - 1):
        a, b = G[i], G[i + 1]; n = max(len(a), len(b))
        for j in range(n if closed else n - 1):
            k = (j + 1) % n; c = f(i, j)
            if len(b) == 1: tr.append((c, (a[j], a[k], b[0])))
            elif len(a) == 1: tr.append((c, (a[0], b[k], b[j])))
            elif np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-9: tr += [(c, (a[j], a[k], b[k])), (c, (a[j], b[k], b[j]))]
            else: tr += [(c, (a[j], a[k], b[j])), (c, (a[k], b[k], b[j]))]
    for q, i, fl in ((G[0], 0, True), (G[-1], len(G) - 2, False)):
        if len(q) > 2 and caps[0 if fl else 1]: o = sum(q) / len(q); tr += [(f(i, j), (o, q[(j + 1) % len(q)], q[j]) if fl else (o, q[j], q[(j + 1) % len(q)])) for j in range(len(q))]
    o = sum(sum(q) for q in G) / sum(len(q) for q in G); vol = sum(np.dot(p[0] - o, np.cross(p[1] - o, p[2] - o)) for _, p in tr)
    for c, p in tr: m.t.append([c, np.array(p if vol > 0 else (p[0], p[2], p[1]), float), [{'Body': 1.0}] * 3, group])

def circ(r, z, n, a0=0.0): return [A(r * math.cos(TAU * (j + a0) / n), r * math.sin(TAU * (j + a0) / n), z) for j in range(n)] if r > 1e-6 else [A(0, 0, z)]

def swirl(m, at, face, R, t, cols, w=2, sectors=12, rows=(.42, .8, 1.0), twist=1.1, group='swirl', ball=False, core=None):
    """Леденец-вертушка: пухлая линза, изогнутые лепестки. face куда смотрит лицо, t полутолщина, ball: шар."""
    n0 = len(m.t); prof = [(k, t * math.sqrt(max(0, 1 - (k * (.999 if ball else .86)) ** 2)) if ball or k < 1 else t * .5) for k in rows]; up = [(0, t)] + prof
    if ball: up = up[:-1] + [(1, 0)]
    a = lambda r: twist * (r ** 1.35) * sectors / TAU; G = [circ(r * R, z, sectors, a(r)) for r, z in up]; H = [circ(r * R, -z, sectors, a(r)) for r, z in up[::-1]]; G = G + (H[1:] if ball else H)
    rings(m, G, lambda i, j: core if core and i in (0, len(G) - 2) else cols[(j // w) % len(cols)], group); f = unit(A(*face)); m.turn(n0, (math.degrees(math.acos(max(-1, min(1, f[2])))), 0, math.degrees(math.atan2(f[0], -f[1]))), at)

def whip(m, at, r, h, color='Cream', lobes=6, twist=.5, rot=(0, 0, 0), lean=(0, 0), prof=((.8, 0), (1, .14), (.86, .36), (.58, .6), (.28, .82), (0, 1)), group='cream', dent=.76):
    """Взбитые сливки из кондитерского мешка: звёздчатый винт с кончиком."""
    n0 = len(m.t); n = lobes * 2; G = []
    for i, (k, z) in enumerate(prof): q = circ(1, 0, n, i * twist); G.append([A(p[0] * r * k * (1 if j % 2 else dent) + lean[0] * z * z, p[1] * r * k * (1 if j % 2 else dent) + lean[1] * z * z, h * z) for j, p in enumerate(q)] if k else [A(lean[0], lean[1], h)])
    rings(m, G, color, group, (False, False)); m.turn(n0, rot, at)

def glaze(m, prof, drips, color, th=.4, at=(0, 0, 0), rot=(0, 0, 0), wide=.24, rows=(.45, .8), group='glaze', seg=3, a0=0.0, rim=None):
    """Глазурь с потёками на теле вращения. prof [(r, z)...] линия поверхности от макушки вниз, drips длина потёков вдоль неё; между ними край на 45% выше."""
    P = [A(*p) for p in prof]; d = np.r_[0, np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])]; T = d[-1]; n = len(drips)
    def on(s, off):
        s = min(s, T); i = min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2); e = unit(P[i + 1] - P[i]); nr = A(-e[1], e[0]) * (1 if e[0] >= 0 or e[1] < 0 else -1); return P[i] + e * (s - d[i]) + nr * off
    col = [(TAU * (i + f + a0) / n, drips[i] * g) for i in range(n) for f, g in {3: ((-wide, 1), (wide, 1), (.5, .55)), 4: ((-.2, 1), (.2, 1), (.36, .55), (.64, .55)), 5: ((-.3, .74), (-.15, 1), (.15, 1), (.3, .74), (.5, .5))}[seg]]
    pt = lambda a, q: A(q[0] * math.cos(a), q[0] * math.sin(a), q[1]); fix = [x for x in d[1:-1] if x < min(drips) * .5]; G = [[pt(0, on(0, th))]] if P[0][0] < 1e-6 else [[pt(a, on(0, th)) for a, _ in col]]
    for x in fix: G.append([pt(a, on(x, th)) for a, _ in col])
    lo = fix[-1] if fix else 0
    for k in rows + (1,): G.append([pt(a, on(lo + (L - lo) * k, th * (1.15 if k == 1 else 1))) for a, L in col])
    G.append([pt(a, on(L + th * .4, -.15)) for a, L in col]); n0 = len(m.t); rings(m, G, lambda i, j: rim if rim and i >= len(G) - 2 else color, group, (False, False)); m.turn(n0, rot, at)

def sprinkle(m, p, n, a, l=1.0, r=.2, col='Yel', sides=5):
    """Посыпка: палочка лежит на поверхности с нормалью n, повёрнута на угол a."""
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, .2, 1) if abs(n[2]) < .8 else A(1, 0, 0))); y = np.cross(n, x); d = x * math.cos(a) + y * math.sin(a); p = A(*p) + n * r * .5; m.cyl(p - d * l / 2, p + d * l / 2, r, r, col, sides, group='spr')

def gumdrop(m, at, r, h, col, top, sides=7, rot=(0, 0, 0)):
    """Мармеладка: усечённый купол, верх светлее."""
    n0 = len(m.t); rings(m, [circ(r, -.1, sides), circ(r * .97, h * .3, sides), circ(r * .74, h * .84, sides), circ(r * .4, h, sides)], lambda i, j: top if i > 1 else col, 'gum', (False, True)); m.turn(n0, rot, at)

def bow(m, at, k, cols=('Mint', 'MintD'), rot=(0, 0, 0), knot=True, tails=True):
    """Пухлый бант: две петли с тёмной серединой, хвосты под ними."""
    n0 = len(m.t)
    for s in (1, -1):
        rings(m, [[A(s * x, y * w * .62, z0 + z * w) for y, z in ((-1, -.55), (-1, .55), (0, 1), (1, .55), (1, -.55), (0, -1))] for x, w, z0 in ((.3, .4, 0), (1.6, 1.0, .25), (3.0, 1.35, .6), (3.25, 1.0, .62), (2.5, .7, .5))], lambda i, j: cols[1] if i > 2 else cols[0], 'bow')
        if tails: m.lock([(s * .2, .1, -.2), (s * 1.0, .2, -1.2), (s * 1.9, .1, -2.7)], .7, .34, (0, 1, 0), [cols[1]], 'Body', 'bow', n=2, w0=.6, peak=.9, mirror=False)
    if knot: m.stone((0, 0, 0), (.66, .85, .7), cols[1], 3, 12, flat=-9)
    m.turn(n0, rot, at, k)

def eclair(m, L, r, col, line=None, seed=1, rot=(0, 0, 0), at=(0, 0, 0)):
    """Лежачий эклер вдоль X: глазурь сверху стекает по обоим бокам потёками. line: зигзаг кремом."""
    n0 = len(m.t); rnd = np.random.default_rng(seed); X = (0, .06, .24, .5, .76, .94, 1); Rr = (.5, .86, 1.03, .97, 1.05, .86, .5); f = lambda x: float(np.interp(x, X, Rr)) * r
    rings(m, [[A((x - .5) * L, p[1] * 1.05, p[0]) for p in circ(r * k, 0, 8, .5)] for x, k in zip(X, Rr)], lambda i, j: 'Cake' if j in (3, 4) else 'CakeL', 'bun'); m.t[n0:] = [t for t in m.t[n0:] if t[1][:, 2].min() < r * .3]
    U = [(i + g) / 4 for i in range(4) for g in (.06, .22, .62, .78)] + [.985]; G = [[A((x - .5) * L, 0, r * .3)] for x in (.0, 1)]; Q = []
    for i, x in enumerate(U):
        k = f(x); q = lambda a, o: A((x - .5) * L, (k * 1.05 + o) * math.sin(a), (k + o) * math.cos(a)); w = lambda c: math.radians((106 if c else 70) + 13 * rnd.uniform(-1, 1)); a, b = w(i % 4 in (1, 2)), w((i + 2) % 4 in (1, 2)); Q.append([q(-a, -.2), q(-a, .38), q(-a * .45, .36), q(b * .45, .36), q(b, .38), q(b, -.2)])
    rings(m, G[:1] + Q + G[1:], col, 'glaze', closed=False)
    if line:
        P = [A((x - .5) * L, s * r * .5, (f(x) + .36) * .88 + .1) for x, s in zip(np.linspace(.16, .84, 7), (1, -1) * 5)]
        for a, b in zip(P, P[1:]): m.beam(a, b, .5, .5, line, bevel=0, group='line')
    m.turn(n0, rot, at)

def puddle(m, R, h, col, n=7, seed=1, at=(0, 0, 0), sq=1.0, top=None, inner=0):
    """Лужа глазури: круглые языки, валик по краю."""
    rnd = np.random.default_rng(seed); C = [((i + g + .1 * rnd.uniform(-1, 1)) * TAU / n, k) for i in range(n) for g, k in zip((-.26, .26, .5), [1.05 + .1 * rnd.uniform(-1, 1)] * 2 + [.93])]; f = lambda s, z: [A(R * s * k * math.cos(a), R * s * k * math.sin(a) * sq, z) + A(*at) for a, k in C]
    rings(m, [f(1, -.05), f(.98, h * .65), f(.86, h), [A(0, 0, h * 1.3) + A(*at)]], lambda i, j: top if top and i > 1 else col, 'puddle', (False, False))

@K.prop
def candy_a(m):
    """Дерево-леденец: толстый ствол-трость согнут ветром, крона из плоского леденца и двух шаров на ветках, под ним лужа сливок на шоколаде."""
    stripes(m, [(-2.2, 0, -.2), (.6, 0, 4.4), (1.2, 0, 9), (-.8, 0, 13.6), (-.9, 0, 18.5)], lambda s: 1.7 - .6 * s, ('MintD', 'Cream'), 3, 6, 1.35)
    swirl(m, (0, 0, 20.1), (.35, -1, .1), 5.8, 1.9, ('Mint', 'Cream', 'Red', 'Cream'), 1, 16, (.32, .6, .84, 1.0), 1.25)
    tube(m, [(1.0, 0, 7), (3.6, -.5, 7.9), (5.2, -.7, 10)], lambda s: .85 - .25 * s, 'Choc', 4, 6); swirl(m, (5.7, -.8, 12.0), (.35, -.3, 1), 2.7, 2.7, ('Yel', 'Or'), 1, 10, (.55, 1), .7, ball=True)
    tube(m, [(-.4, 0, 11.5), (-3.2, .6, 11.0), (-4.9, 1.0, 12.6)], lambda s: .75 - .2 * s, 'Choc', 4, 6); swirl(m, (-5.4, 1.1, 14.3), (-.4, .3, 1), 2.2, 2.2, ('Vio', 'Cream'), 1, 10, (.55, 1), -.7, ball=True)
    puddle(m, 4.6, 1.1, 'Choc', 6, 3, (-.8, 0, 0)); puddle(m, 3.3, .7, 'Cream', 5, 4, (-1.2, 0, .9)); gumdrop(m, (3.4, -2.0, .3), 1.4, 2.1, 'Red', 'Pink'); gumdrop(m, (-4.6, 1.6, .3), 1.2, 1.7, 'Or', 'Yel', 6)

@K.prop
def candy_b(m):
    """Капкейк: гофрированная юбка, мятный крем одним толстым жгутом в три витка, вишня, вафельная трубочка."""
    n = 28; pl = lambda r, z: [p * A(1 - .1 * (j % 2), 1 - .1 * (j % 2), 1) for j, p in enumerate(circ(r, z, n))]; rings(m, [pl(4.4, 0), pl(6.0, 5.6)], lambda i, j: ('Choc', 'Waffle')[(j // 2) % 2], 'wrap', (False, False))
    f = lambda s: A((4.3 * (1 - s) ** .8 + .05) * math.cos(TAU * 2.8 * s + 1), (4.3 * (1 - s) ** .8 + .05) * math.sin(TAU * 2.8 * s + 1), 6.5 + 5.6 * s ** .92); R = lambda s: 2.15 - 1.2 * s; m.pipe(f, R, ['Mint'], 'Body', 'cream', n=28, sides=6, tip=False); m.lathe([(5.2, 5.2), (4.9, 6.6), (3.4, 8.5), (1.4, 11)], ['Mint', 'MintD'], sides=14)
    m.lathe([(.7, -1.5), (1.65, -.8), (1.75, .2), (1.1, 1.1), (.2, .95)], ['RedD', 'Red', 'Red', 'Red'], (-.2, 0, 12.8), (0, 8, 0), 8); tube(m, [(0, 0, 13.6), (.2, 0, 14.9), (1.4, 0, 15.8)], .22, 'LimeD', 3, 4)
    stripes(m, [(2.4, 2.0, 7), (4.9, 4.0, 14.2)], 1.0, ('CakeL', 'Choc'), 3, 6, 1.3); d = unit(A(2.5, 2, 7.2)); m.cyl(A(4.9, 4.0, 14.2) - d * .1, A(4.9, 4.0, 14.2) + d * .12, .68, .68, 'Cream', 6)
    rnd = np.random.default_rng(5)
    for i in range(15): s = .02 + .86 * i / 15; a = TAU * 2.8 * s + 1; o = unit(A(math.cos(a), math.sin(a), .5 + .5 * rnd.uniform(-1, 1))); sprinkle(m, f(s) + o * R(s) * .9, o, rnd.uniform(0, 3), 1.15, .24, SPR[i % 6], 4)
    puddle(m, 5.4, .8, 'Cream', 7, 4)

@K.prop
def candy_c(m):
    """Эклеровый дольмен: два эклера окунули макушкой в шоколад и поставили, третий лёг сверху, из стыков лезет крем. Каменный круг, который кто-то испёк."""
    for x, h, r, a, sd in ((-3.9, 8.0, 2.15, 4, 1), (3.9, 7.7, 2.2, -5, 2)):
        P = [(r * k, h * z) for k, z in ((.7, 1.0), (1.0, .86), (1.0, .6), (.96, .34), (1.04, .14), (.8, -.03))]; n0 = len(m.t); m.lathe(P[:0:-1], ['Cake', 'CakeL', 'CakeL', 'CakeL'], sides=8); glaze(m, P, [h * k for k in ((.8, .52, .7, .45) if sd == 1 else (.5, .76, .46, .68))], 'Choc', .34, rows=(.5,), a0=sd * .3, seg=4); m.turn(n0, (0, a, 0), (x, 0, .2))
        whip(m, (x * .97, 0, h - .5), 2.6, 1.5, 'Cream', 5, .3, prof=((.8, 0), (1, .55), (.75, 1)))
    eclair(m, 14.0, 2.05, 'Mint', 'Cream', 3, (0, 2.5, 6), (0, 0, 10.0)); puddle(m, 6.2, .8, 'Cream', 6, 5, sq=.62); gumdrop(m, (.6, -1.9, .7), 1.3, 1.9, 'Red', 'Pink')

@K.prop
def candy_side(m):
    """Вал: коса из трёх жгутов зефира лежит в шоколадной глазури. Полный оборот на 20,6, поэтому концы совпадают."""
    n, S, L = 9, 10, 20.6; prof = [(.74, 0), (1.06, .3), (1.06, .7)]; col = ('Cream', 'Mint', 'Waffle'); G = []; d = {'Body': 1.0}
    for i in range(S + 1): t = TAU * i / S; G.append([A(3.3 * prof[j % 3][0] * math.cos(t + TAU * (j // 3 + prof[j % 3][1]) / 3), -L / 2 + L * i / S, 2.6 + 3.1 * prof[j % 3][0] * math.sin(t + TAU * (j // 3 + prof[j % 3][1]) / 3)) for j in range(n)])
    rings(m, G, lambda i, j: col[j // 3], 'braid'); m.t = [t for t in m.t if t[1][:, 2].max() > 1.1]
    for t in m.t: t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    X = lambda i, s: s * (4.0 + (.5 if i % 4 in (1, 2) else -.35 if i % 4 == 3 else 0) * (1 if i % 12 else 0)); Y = np.linspace(-L / 2, L / 2, 9)
    for s in (1, -1):
        for i in range(8):
            a, b = [[A(X(k, s), Y[k], 0), A(X(k, s) * .92, Y[k], 1.15), A(s * 1.4, Y[k], 1.9)] for k in (i, i + 1)]
            for q in ((a[0], b[0], b[1]), (a[0], b[1], a[1]), (a[1], b[1], b[2]), (a[1], b[2], a[2])): P = np.array(q); P = P if np.cross(P[1] - P[0], P[2] - P[0]) @ A(s * .3, 0, 1) > 0 else P[[0, 2, 1]]; m.t.append(['Choc', P, [d] * 3, 'base'])

@K.prop
def candy_bit1(m):
    """Конфета в фантике привалилась к мармеладке."""
    n0 = len(m.t); G = [circ(r, z, 8, .5 * k) for k, (r, z) in enumerate(((.3, -1.45), (1.0, -.95), (1.25, 0), (1.0, .95), (.3, 1.45)))]; rings(m, G, lambda i, j: ('Vio', 'Cream')[(j // 2) % 2], 'wrap', (False, False))
    for s in (1, -1): rings(m, [[p * A(1, 1, s) for p in circ(.28, 1.35, 6)], [A(p[0], p[1], s * (2.4 + .25 * (j % 2))) for j, p in enumerate(circ(1.05, 0, 6))]], 'Vio', 'wrap', (False, True))
    m.turn(n0, (0, 74, 28), (.2, -.5, 1.1)); gumdrop(m, (-.5, 1.1, 0), 1.3, 2.1, 'LimeD', 'Lime', 7, (0, -5, 0)); gumdrop(m, (1.6, 1.0, 0), .85, 1.25, 'Or', 'Yel', 6)

@K.prop
def candy_bit2(m):
    """Цветок-леденец с двумя лакричными листьями."""
    tube(m, [(0, 0, 0), (.25, 0, 1.0), (0, 0, 1.9)], .22, 'LimeD', 2, 4); swirl(m, (0, -.1, 2.2), (.2, -1, .5), 1.2, .5, ('Yel', 'Red'), 1, 8, (.6, 1.0), .6)
    m.lock([(.1, 0, 0), (1.0, -.2, 1.6), (2.1, -.3, .5)], .55, .24, (0, 0, 1), ['Lime'], 'Body', 'leaf', n=3, w0=.6, mirror=False); m.lock([(-.1, 0, 0), (-.9, .4, 1.4), (-1.9, .7, .3)], .52, .24, (0, 0, 1), ['LimeD'], 'Body', 'leaf', n=3, w0=.6, mirror=False)

@K.prop
def candy_o1(m):
    """Препятствие: две толстые трости крест-накрест вросли в плитку шоколада, на перекрестье мятный бант со светящейся карамелью."""
    for s, y in ((1, .7), (-1, -.7)): stripes(m, [(-3.2 * s, y, .8), (-.2 * s, y, 4.8), (2.0 * s, y, 7.8), (3.0 * s, y, 9.0), (4.05 * s, y, 8.9), (4.4 * s, y, 7.7), (4.2 * s, y, 6.5)], 1.15, ('Red', 'Cream'), 3, 6, .92)
    for i in range(3): m.box((-3.55 + 3.55 * i, 0, 1.1), (3.5, 4.8, 2.2), 'Choc', bevel=.4, taper=(.84, .86)); m.box((-3.55 + 3.55 * i, 0, 2.25), (1.9, 2.9, .4), 'ChocD', bevel=0, taper=(.8, .8))
    bow(m, (0, 0, 4.7), 1.2, ('Mint', 'MintD'), knot=False); swirl(m, (0, 0, 4.8), (0, -1, 0), 1.5, 2.75, ('Glow', 'Or'), 1, 10, (.6, 1.0), .7)
    for x in (-4.0, 4.0): whip(m, (x, 0, 1.9), 1.7, 2.4, lobes=5)

@K.prop
def candy_o2(m):
    """Препятствие: пряничный домик-глыба. Полосатые углы, светящиеся сердца с двух сторон, крыша придавлена глазурью."""
    m.box((0, 0, .55), (10.6, 8.2, 1.1), 'ChocD', bevel=.3); W, D, H, T = 4.1, 2.9, 5.2, 8.9
    m.faces([(x, y, z) for y in (-D, D) for x, z in ((-W, .8), (W, .8), (W, H), (0, T), (-W, H))], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)], 'Waffle'); m.faces([(x, y, z) for y in (-D - .12, D + .12) for x, z in ((-W, .8), (W, .8), (W, 1.9), (-W, 1.9))], [(0, 1, 2, 3), (4, 5, 6, 7), (2, 3, 7, 6)], 'Cream')
    for s in (1, -1):
        d = unit(A(W * s, 0, H - T)); u = A(-d[2], 0, d[0]) * s; o = A(0, 0, T + .3); L = 6.5; m.beam(o + d * L / 2 - A(0, 3.75, 0), o + d * L / 2 + A(0, 3.75, 0), L, .7, 'Choc', up=tuple(u), bevel=.12)
        Y = [-3.95, -3.3, -2.3, -1.9, -.7, .4, .9, 2.0, 2.4, 3.3, 3.95]; R = [L * k for k in (.95, .98, .95, .62, .8, .8, .62, 1.02, 1.0, .7, .66)]; g = lambda y, k, h: o + d * k + u * h + A(0, y, 0); rings(m, [[g(y, -.2 if s > 0 else 0, .3), g(y, -.2 if s > 0 else 0, 1.05), g(y, r - .35, 1.0), g(y, r, .7), g(y, r, .3)] for y, r in zip(Y, R)], 'Cream', 'glaze')
        for q in (1, -1): stripes(m, [(W * s, D * q, .8), (W * s, D * q, H + .7)], .72, ('Red', 'Cream'), 3, 6, 1.15)
        m.cyl((W * s, 0, 3.4), ((W + .3) * s, 0, 3.4), 1.25, 1.15, 'Cream', 8); m.cyl((W * s, 0, 3.4), ((W + .5) * s, 0, 3.4), .82, .8, 'Glow', 8)
    heart = [[(0, -1.1), (.95, .05), (.9, .62), (.45, .85), (0, .5)], [(0, -1.1), (0, .5), (-.45, .85), (-.9, .62), (-.95, .05)]]
    for q in (1, -1): m.badge('Red', [[(x * 2.0, z * 2.0 - .1) for x, z in p] for p in heart], (0, D * q, 4.7), (0, q, 0), thick=.6, bone='Body'); m.badge('Glow', [[(x * 1.45, z * 1.45) for x, z in p] for p in heart], (0, (D + .24) * q, 4.7), (0, q, 0), thick=.6, bone='Body')
    for i, y in enumerate((-2.8, 0, 2.8)): gumdrop(m, (0, y, T + .7), .95, 1.2, ('LimeD', 'Vio', 'BlueD')[i], ('Lime', 'Pink', 'Blue')[i], 6)

@K.prop
def candy_r(m):
    """Катится: мятный диск с выпуклыми лопастями и светящейся серединой. Ось Y, центр (0, 0, 5)."""
    swirl(m, (0, 0, 5), (0, -1, 0), 5.02, 2.6, ('Red', 'Cream'), 2, 24, (.26, .46, .66, .85, 1.0), 1.15, core='GlowMint')

@K.prop
def candy_s(m):
    """Мармелад-батут: гармошка-пружина на вафельном круге, пухлый валик из сегментов, внутри тугой купол мармелада со светящейся каймой и звездой."""
    n = 24; m.lathe([(5.6, 0), (5.8, .25), (5.4, .5)], ['Waffle'], sides=16); m.lathe([(5.2, .3), (4.3, .62), (5.2, .94), (4.3, 1.26), (5.2, 1.58)], ['VioD', 'Vio'], sides=16)
    rings(m, [circ(r, z, n) for r, z in ((4.7, 1.45), (5.6, 1.4), (6.0, 1.8), (5.6, 2.2), (4.7, 2.2))], lambda i, j: ('Blue', 'Cream')[(j // 3) % 2], 'pad', (True, False))
    H = lambda r: 2.96 - .9 * (r / 4.85) ** 2.6; rings(m, [circ(r, H(r), n) for r in (4.85, 4.25)] + [circ(r, H(r), n) for r in (3.3, 1.9)] + [circ(0, 2.96, 1)], lambda i, j: 'GlowMint' if i == 0 else 'BlueD', 'skin', (False, False))
    star = [((2.6 if i % 2 == 0 else 1.2) * math.sin(TAU * i / 10), (2.6 if i % 2 == 0 else 1.2) * math.cos(TAU * i / 10)) for i in range(10)]
    for i in range(10): P = np.array([(0, 0, 3.0)] + [(*q, H(math.hypot(*q)) + .06) for q in (star[i], star[(i + 1) % 10])]); m.t.append(['Yel', P if np.cross(P[1] - P[0], P[2] - P[0])[2] > 0 else P[[0, 2, 1]], [{'Body': 1.0}] * 3, 'star'])

@K.prop
def candy_gate(m):
    """Въезд сквозь пончик. Огромный надкушенный пончик врыт в землю, глазурь стекает внутрь проёма, наверху рядом с укусом сидит мармеладный мишка с отломанным куском. Опоры тонут во взбитых сливках.
    Обе стороны лицевые: глазурь облегает и перед, и зад."""
    def arc(a, b, n, q=241):
        T = np.linspace(0, math.pi, 4001); P = np.stack([a * np.sign(np.cos(T)) * np.abs(np.cos(T)) ** (2 / n), 0 * T, b * np.abs(np.sin(T)) ** (2 / n)], 1); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; u = np.linspace(0, d[-1], q); return np.stack([np.interp(u, d, P[:, i]) for i in range(3)], 1)
    I, O = arc(34.4, 27.6, 5), arc(44.6, 37.4, 3.6); at = lambda u, k: (lambda i: (I[i] + O[i]) / 2 + (O[i] - I[i]) / 2 * k)(int(round(u * 240))); D = 7.0
    rnd = np.random.default_rng(4); N = 40; U = np.linspace(0, 1, N + 1); bite = range(9, 14); J = 10; dough = []
    for i, u in enumerate(U):
        lim = {9: .1, 10: -.32, 11: -.05, 12: -.36, 13: -.02, 14: .1}.get(i, 9); dough.append([at(u, min(lim, math.cos(TAU * j / J)) if i in range(9, 15) else math.cos(TAU * j / J)) + A(0, D * math.sin(TAU * j / J), 0) for j in range(J)])
    n0 = len(m.t); rings(m, dough, lambda i, j: 'Waffle' if i in range(8, 15) and j in (0, 1, 2, 7, 8, 9) else 'CakeL' if j in (3, 6) else 'Cake', 'dough'); keep = []
    for k, t in enumerate(m.t[n0:]):
        i, j = (k // 2) // J, (k // 2) % J
        if k >= 2 * N * J or i in range(8, 15) or j in (2, 3, 4, 5, 6, 7): keep.append(t)
    m.t[n0:] = keep
    for r, sd in ((range(0, 10), 1), (range(14, 41), 2)):
        G = []
        for q, i in enumerate(r):
            row = [[at(U[i], .98 * math.cos(math.radians(70))) + A(0, -D * .9, 0)] * 0]; e = [math.radians((128 if (i + o) % 4 in (1, 2) else 98) + 9 * rnd.uniform(-1, 1)) for o in (0, 2)]
            if q in (0, len(r) - 1): e = [math.radians(96)] * 2
            f = lambda a, h: at(U[i], (1 + h / 5) * math.cos(a)) + A(0, (D + h) * math.sin(a), 0); G.append([f(-e[0], -.4)] + [f(a, 1.0) for a in (-e[0], -e[0] * .72, -e[0] * .36, e[1] * .36, e[1] * .72, e[1])] + [f(e[1], -.4)])
        rings(m, G, 'Pink', 'glaze', closed=True)

@K.prop
def candy_big(m): m.box((0, 0, 60), (60, 60, 120), 'Choc')

K.done()
