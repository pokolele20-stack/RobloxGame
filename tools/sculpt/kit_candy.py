"""Мир «сладости»: 12 предметов одного набора. Замысел: всё испечено и облито глазурью. Земля, небо и кромка здесь розовые, поэтому декор держится на мяте, шоколаде и сливках, а розовым почти не пользуется.
Общее для всех: сверху густая глазурь с потёками или взбитая шапка, снизу тёмная шоколадная подошва, полосы идут винтом. Красно-белая полоса только у того, во что можно врезаться.
Идущий по трассе видит сторону +Y, поэтому у препятствий, ворот и торта обе стороны лицевые."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from curls import Curl, cane

K = Kit('candy', {'Cream': '#FFF6E4', 'Choc': '#7B4030', 'ChocD': '#4B2430', 'Cake': '#C67A3E', 'CakeL': '#F0AE5E', 'Waffle': '#FFCB6B', 'Mint': '#5CE5C6', 'MintD': '#1BA69E', 'Red': '#F52C4C', 'RedD': '#AE113F',
    'Blue': '#4DB5FF', 'BlueD': '#2B68DC', 'Vio': '#9C66F7', 'VioD': '#5A34B8', 'Yel': '#FFDA3A', 'Or': '#FF8F2B', 'Pink': '#FF62B4', 'PinkD': '#CF2F88', 'Lime': '#A4EA4C', 'LimeD': '#4DA836',
    'Glow': '#FFF08A', 'GlowMint': '#86FFE6', 'GlowPink': '#FF3E9D'})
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

def glaze(m, prof, drips, color, th=.4, at=(0, 0, 0), rot=(0, 0, 0), rows=(.6,), group='glaze', seg=3, a0=0.0, edge=1, gap=.45, hollow=False):
    """Глазурь с потёками на теле вращения. prof [(r, z)...] линия поверхности от макушки вниз, edge номер точки перегиба: от неё считаются длины потёков drips, между потёками доля gap."""
    P = [A(*p) for p in prof]; d = np.r_[0, np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])]; T = d[-1]; n = len(drips); c = d[edge]
    def on(s, off):
        s = min(s, T); i = min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2); e = unit(P[i + 1] - P[i]); nr = A(-e[1], e[0]) * (1 if e[0] >= 0 or e[1] < 0 else -1); return P[i] + e * (s - d[i]) + nr * off
    shape = {3: ((-.25, 1), (.25, 1), (.5, 0)), 4: ((-.2, 1), (.2, 1), (.36, 0), (.64, 0)), 5: ((-.3, .6), (-.15, 1), (.15, 1), (.3, .6), (.5, 0))}[seg]; col = [(TAU * (i + f + a0) / n, c + drips[i] * (gap + (1 - gap) * g)) for i in range(n) for f, g in shape]
    pt = lambda a, q: A(q[0] * math.cos(a), q[0] * math.sin(a), q[1]); lip = unit(unit(P[edge] - P[edge - 1]) + unit(P[edge + 1] - P[edge])); lip = P[edge] + A(-lip[1], lip[0]) * th * 1.1
    G = [[pt(a, on(0, th)) for a, _ in col]] + [[pt(a, lip) for a, _ in col]] + [[pt(a, on(c + (L - c) * k, th * (1.15 if k == 1 else 1))) for a, L in col] for k in rows + (1,)] + [[pt(a, on(L + th * .4, -.15)) for a, L in col]]
    n0 = len(m.t); rings(m, G, color, group, (not hollow, False)); m.turn(n0, rot, at)

def sprinkle(m, p, n, a, l=1.0, r=.2, col='Yel', sides=5):
    """Посыпка: палочка лежит на поверхности с нормалью n, повёрнута на угол a."""
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, .2, 1) if abs(n[2]) < .8 else A(1, 0, 0))); y = np.cross(n, x); d = x * math.cos(a) + y * math.sin(a); p = A(*p) + n * r * .5; m.cyl(p - d * l / 2, p + d * l / 2, r, r, col, sides, group='spr')

def gumdrop(m, at, r, h, col, top, sides=7, rot=(0, 0, 0)):
    """Мармеладка: усечённый купол, верх светлее."""
    n0 = len(m.t); rings(m, [circ(r, -.1, sides), circ(r * .97, h * .3, sides), circ(r * .74, h * .84, sides), circ(r * .4, h, sides)], lambda i, j: top if i > 1 else col, 'gum', (False, True)); m.turn(n0, rot, at)

def eclair(m, L, r, col, line=None, seed=1, rot=(0, 0, 0), at=(0, 0, 0)):
    """Лежачий эклер вдоль X: глазурь сверху стекает по обоим бокам потёками. line: зигзаг кремом."""
    n0 = len(m.t); rnd = np.random.default_rng(seed); X = (0, .06, .24, .5, .76, .94, 1); Rr = (.5, .86, 1.03, .97, 1.05, .86, .5); f = lambda x: float(np.interp(x, X, Rr)) * r
    rings(m, [[A((x - .5) * L, p[1] * 1.05, p[0]) for p in circ(r * k, 0, 8, .5)] for x, k in zip(X, Rr)], lambda i, j: 'Cake' if j in (3, 4) else 'CakeL', 'bun'); m.t[n0:] = [t for t in m.t[n0:] if t[1][:, 2].min() < r * .3]
    U = [(i + g) / 4 for i in range(4) for g in (.06, .22, .62, .78)] + [.985]; G = [[A((x - .5) * L, 0, r * .3)] for x in (.0, 1)]; Q = []
    for i, x in enumerate(U):
        k = f(x); q = lambda a, o: A((x - .5) * L, (k * 1.05 + o) * math.sin(a), (k + o) * math.cos(a)); w = lambda c: math.radians((106 if c else 70) + 13 * rnd.uniform(-1, 1)); a, b = w(i % 4 in (1, 2)), w((i + 2) % 4 in (1, 2)); Q.append([q(-a, -.2), q(-a, .38), q(-a * .45, .36), q(b * .45, .36), q(b, .38), q(b, -.2)])
    rings(m, G[:1] + Q + G[1:], col, 'glaze', closed=False)
    if line:
        P = [A((x - .5) * L, s * r * .5, (f(x) + .36) * .88 + .1) for x, s in zip(np.linspace(.18, .82, 6), (1, -1) * 3)]
        for a, b in zip(P, P[1:]): m.beam(a, b, .5, .5, line, bevel=0, group='line')
    m.turn(n0, rot, at)

def pane(m, q, o, d, h, color):
    """Плоская накладка без задней стенки: контур q [(вправо, вверх)...] стоит на поверхности в точке o, нормаль d, выступ h."""
    d = unit(A(*d)); x = unit(np.cross(A(0, 0, 1), d)); y = np.cross(d, x); a, b = [[A(*o) + x * u + y * v + d * k for u, v in q] for k in (-1, h)]; n = len(q); T = [(a[i], a[(i + 1) % n], b[(i + 1) % n]) for i in range(n)] + [(a[i], b[(i + 1) % n], b[i]) for i in range(n)] + [(b[0], b[i], b[i + 1]) for i in range(1, n - 1)]; m.t += [[color, np.array(t), [{'Body': 1.0}] * 3, 'pane'] for t in T]

def floor(m):
    for t in m.t: t[1][:, 2] = np.maximum(t[1][:, 2], 0)

def puddle(m, R, h, col, n=7, seed=1, at=(0, 0, 0), sq=1.0, top=None, inner=0):
    """Лужа глазури: круглые языки, валик по краю."""
    rnd = np.random.default_rng(seed); C = [((i + g + .1 * rnd.uniform(-1, 1)) * TAU / n, k) for i in range(n) for g, k in zip((-.26, .26, .5), [1.05 + .1 * rnd.uniform(-1, 1)] * 2 + [.93])]; f = lambda s, z: [A(R * s * k * math.cos(a), R * s * k * math.sin(a) * sq, z) + A(*at) for a, k in C]
    rings(m, [f(1, -.05), f(.98, h * .65), f(.86, h), [A(0, 0, h * 1.3) + A(*at)]], lambda i, j: top if top and i > 1 else col, 'puddle', (False, False))

def bear(m, at, k, col, dark, rot=(0, 0, 0)):
    """Мармеладный мишка сидит и смотрит в -Y, лапы держат кусок перед грудью. Рост 10 при k = 1."""
    n0 = len(m.t); b = lambda b: (b.ball('Body', (0, 0, 2.7), (2.5, 2.1, 2.8)), b.ball('Body', (0, -.15, 6.9), (2.25, 1.9, 2.0), k=.5), b.ball('Body', (1.75, .1, 8.7), (.95, .6, .95), k=.3), b.ball('Body', (0, -1.75, 6.3), (1.05, .95, .8), k=.3), b.limb('Body', (1.9, -.6, 4.4), (1.5, -3.0, 4.2), .95, .85, k=.4), b.limb('Body', (1.5, -.6, 1.1), (2.2, -3.6, 1.0), 1.15, 1.05, k=.4))
    m.blob(b, col, (-1, -5.5, -1), (4.4, 3, 10.4), .24, 420, group='bear')
    for s in (1, -1): m.stone((s * .95, -1.95, 7.35), (.46, .32, .56), 'ChocD', 3, 10, flat=-9); m.stone((s * 2.2, -4.5, 1.05), (.72, .35, .78), dark, 4, 10, flat=-9)
    m.stone((0, -2.75, 6.6), (.42, .3, .3), 'ChocD', 5, 10, flat=-9); m.turn(n0, rot, at, k)

@K.prop(nodes={'Sway': (1.0, 0, 8.4)})
def candy_a(m):
    """Дерево-леденец: толстый ствол-трость согнут ветром, крона из плоского леденца и двух шаров на ветках, под ним лужа сливок на шоколаде."""
    stripes(m, [(-1.9, 0, .5), (.5, 0, 4.6), (1.2, 0, 9), (-.8, 0, 13.6), (-.9, 0, 18.5)], lambda s: 1.7 - .6 * s, ('MintD', 'Cream'), 3, 6, 1.35)
    # верх ствола качается вместе с кроной, иначе при наклоне он протыкал леденец; низ заходит в него тонким концом, чтобы на изгибе не открылась щель
    low = [t for t in m.t if t[1][:, 2].min() < 8.6]; top = [[t[0], t[1].copy(), *t[2:]] for t in m.t if t[1][:, 2].max() > 8.6]; m.t = low + top; n0 = len(low)
    for t in low:
        for p in t[1]: q = 1 - .1 * min(1, max(0, p[2] - 8.6)); p[0] = 1.15 + (p[0] - 1.15) * q; p[1] *= q
    swirl(m, (0, 0, 20.1), (.35, -1, .1), 5.8, 1.9, ('Mint', 'Cream', 'Red', 'Cream'), 1, 16, (.32, .6, .84, 1.0), 1.25)
    tube(m, [(1.0, 0, 7), (3.6, -.5, 7.9), (5.2, -.7, 10)], lambda s: .85 - .25 * s, 'Choc', 4, 6); swirl(m, (5.7, -.8, 12.0), (.35, -.3, 1), 2.7, 2.7, ('Yel', 'Or'), 1, 10, (.55, 1), .7, ball=True)
    tube(m, [(-.4, 0, 11.5), (-3.2, .6, 11.0), (-4.9, 1.0, 12.6)], lambda s: .75 - .2 * s, 'Choc', 4, 6); swirl(m, (-5.4, 1.1, 14.3), (-.4, .3, 1), 2.2, 2.2, ('Vio', 'Cream'), 1, 10, (.55, 1), -.7, ball=True); m.on(n0)
    puddle(m, 4.6, 1.1, 'Choc', 6, 3, (-.8, 0, 0)); puddle(m, 3.3, .7, 'Cream', 5, 4, (-1.2, 0, .9)); gumdrop(m, (3.4, -2.0, .3), 1.4, 2.1, 'Red', 'Pink'); gumdrop(m, (-4.6, 1.6, .3), 1.2, 1.7, 'Or', 'Yel', 6)

@K.prop
def candy_b(m):
    """Капкейк: гофрированная юбка, мятный крем одним толстым жгутом в три витка, вишня, вафельная трубочка."""
    n = 28; pl = lambda r, z: [p * A(1 - .1 * (j % 2), 1 - .1 * (j % 2), 1) for j, p in enumerate(circ(r, z, n))]; rings(m, [pl(4.4, 0), pl(6.0, 5.6), pl(5.1, 5.2)], lambda i, j: 'Choc' if i else ('Choc', 'Waffle')[(j // 2) % 2], 'wrap', (False, False))
    f = lambda s: A((4.3 * (1 - s) ** .8 + .05) * math.cos(TAU * 2.8 * s + 1), (4.3 * (1 - s) ** .8 + .05) * math.sin(TAU * 2.8 * s + 1), 6.5 + 5.6 * s ** .92); R = lambda s: 2.15 - 1.2 * s; m.pipe(f, R, ['Mint'], 'Body', 'cream', n=28, sides=6, tip=False); m.lathe([(5.1, 5.3), (4.9, 6.6), (3.4, 8.5), (1.4, 11)], ['Mint', 'MintD'], sides=9)
    m.lathe([(.7, -1.5), (1.65, -.8), (1.75, .2), (1.1, 1.1), (.2, .95)], ['RedD', 'Red', 'Red', 'Red'], (-.2, 0, 12.8), (0, 8, 0), 8); tube(m, [(0, 0, 13.6), (.2, 0, 14.9), (1.4, 0, 15.8)], .22, 'LimeD', 3, 4)
    stripes(m, [(2.4, 2.0, 7), (4.9, 4.0, 14.2)], 1.0, ('CakeL', 'Choc'), 3, 6, 1.3); d = unit(A(2.5, 2, 7.2)); m.cyl(A(4.9, 4.0, 14.2) - d * .1, A(4.9, 4.0, 14.2) + d * .12, .68, .68, 'Cream', 6)
    rnd = np.random.default_rng(5)
    for i in range(10): s = .02 + .86 * i / 10; a = TAU * 2.8 * s + 1; o = unit(A(math.cos(a), math.sin(a), .5 + .5 * rnd.uniform(-1, 1))); sprinkle(m, f(s) + o * R(s) * .9, o, rnd.uniform(0, 3), 1.15, .24, SPR[i % 6], 4)
    puddle(m, 5.4, .8, 'Cream', 7, 4)

@K.prop
def candy_c(m):
    """Эклеровый дольмен: два эклера окунули макушкой в шоколад и поставили, третий лёг сверху, из стыков лезет крем. Каменный круг, который кто-то испёк."""
    for x, h, r, a, sd in ((-3.9, 8.0, 2.15, 4, 1), (3.9, 7.7, 2.2, -5, 2)):
        P = [(r * k, h * z) for k, z in ((.7, 1.0), (1.0, .86), (1.0, .6), (.96, .34), (1.04, .14), (.8, -.03))]; n0 = len(m.t); rings(m, [circ(*q, 8) for q in P[:0:-1]], lambda i, j: 'Cake' if i == 0 else 'CakeL', 'bun', (False, False)); glaze(m, P, [h * k for k in ((.62, .36, .54, .3) if sd == 1 else (.34, .6, .3, .5))], 'Choc', .34, a0=sd * .3, seg=4, hollow=True); m.turn(n0, (0, a, 0), (x, 0, .2))
        whip(m, (x * .97, 0, h - .5), 2.6, 1.5, 'Cream', 5, .3, prof=((.8, 0), (1, .55), (.75, 1)))
    eclair(m, 14.0, 2.05, 'Mint', 'Cream', 3, (0, 2.5, 6), (0, 0, 10.0)); puddle(m, 6.2, .8, 'Cream', 5, 5, sq=.62); gumdrop(m, (.6, -1.9, .7), 1.3, 1.9, 'Red', 'Pink')

def braid(m):
    """Коса из трёх жгутов зефира лежит в шоколадной глазури. Полный оборот на 20,6, поэтому концы совпадают."""
    n, S, L = 9, 10, 20.6; prof = [(.74, 0), (1.06, .3), (1.06, .7)]; col = ('Cream', 'Mint', 'Waffle'); G = []; d = {'Body': 1.0}
    for i in range(S + 1): t = TAU * i / S; G.append([A(3.3 * prof[j % 3][0] * math.cos(t + TAU * (j // 3 + prof[j % 3][1]) / 3), -L / 2 + L * i / S, 2.6 + 3.1 * prof[j % 3][0] * math.sin(t + TAU * (j // 3 + prof[j % 3][1]) / 3)) for j in range(n)])
    rings(m, G, lambda i, j: col[j // 3], 'braid'); m.t = [t for t in m.t if t[1][:, 2].max() > 1.1]
    for t in m.t: t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    X = lambda i, s: s * (4.0 + (.5 if i % 4 in (1, 2) else -.35 if i % 4 == 3 else 0) * (1 if i % 12 else 0)); Y = np.linspace(-L / 2, L / 2, 9)
    for s in (1, -1):
        for i in range(8):
            a, b = [[A(X(k, s), Y[k], 0), A(X(k, s) * .92, Y[k], 1.15), A(s * 1.4, Y[k], 1.9)] for k in (i, i + 1)]
            for q in ((a[0], b[0], b[1]), (a[0], b[1], a[1]), (a[1], b[1], b[2]), (a[1], b[2], a[2])): P = np.array(q); P = P if np.cross(P[1] - P[0], P[2] - P[0]) @ A(s * .3, 0, 1) > 0 else P[[0, 2, 1]]; m.t.append(['Choc', P, [d] * 3, 'base'])
        for e in (0, 8):
            q = [A(X(e, s), Y[e], 0), A(X(e, s) * .92, Y[e], 1.15), A(s * 1.4, Y[e], 1.9), A(s * 1.4, Y[e], 0)]
            for P in (np.array(q[:3]), np.array([q[0], q[2], q[3]])): m.t.append(['Choc', P if np.cross(P[1] - P[0], P[2] - P[0])[1] * Y[e] > 0 else P[[0, 2, 1]], [d] * 3, 'base'])

@K.prop
def candy_side(m):
    """Вал: зефирная коса."""
    braid(m)

@K.prop
def candy_side2(m):
    """Вал: та же коса, в глазурь вдавлены мармеладки."""
    braid(m); gumdrop(m, (-3.1, 2.4, 1.0), 1.25, 2.3, 'Red', 'Pink', 6, (0, -6, 0)); gumdrop(m, (-3.2, -.2, 1.0), 1.0, 1.7, 'Or', 'Yel', 6, (4, -6, 0))

@K.prop
def candy_bit1(m):
    """Конфета в фантике привалилась к мармеладке."""
    n0 = len(m.t)
    m.turned([(0, -1.3), (1.15, -2.3, .12, .3), (.36, -1.15), (1.2, -.55), (1.2, .55), (.36, 1.15), (1.15, 2.3, .12, .3), (0, 1.3)], lambda i, j, c, v: ('VioD', 'VioD', 'Vio', 'Vio', 'Vio', 'VioD', 'VioD')[i] if i in (1, 5) and j % 2 or i in (2, 3, 4) and j // 2 % 2 else ('Vio' if i in (1, 5) else 'Cream' if i in (2, 3, 4) else 'VioD'), 8)
    m.turn(n0, (0, 80, 24), (.15, -.75, 1.0)); m.puff((-.3, 1.3, -.2), (1.3, 1.3, 2.3), ['LimeD', 'Lime'], 7, zig=.06, border=(1,), low=.08, n=2); floor(m)

@K.prop
def candy_bit2(m):
    """Цветок из драже на полосатой палочке."""
    n0 = len(m.t); m.ball((0, -.12, 0), (.6, .52, .6), 'Yel')
    for i in range(5): a = TAU * i / 5 + .3; m.ball((.9 * math.sin(a), 0, .9 * math.cos(a)), (.68, .42, .68), 'Blue')
    m.turn(n0, (-24, 8, 14), (0, 0, 2.0)); m.turned([(.2, 0), (.17, 2.0)], lambda i, j, c, v: ('Cream', 'Red')[j % 2], 4)
    m.leaf((0, 0, .2), 200, 1.7, .55, .9, ('Lime', 'LimeD', 'LimeD'), .95); del m.t[-5:]; floor(m)

@K.prop
def candy_o1(m):
    """Препятствие: две толстые трости крест-накрест вросли в плитку шоколада, на перекрестье светящаяся конфета в мятном фантике."""
    for s, y in ((1, .7), (-1, -.7)): stripes(m, [(-3.2 * s, y, .8), (-.2 * s, y, 4.8), (2.0 * s, y, 7.8), (3.0 * s, y, 9.0), (4.05 * s, y, 8.9), (4.4 * s, y, 7.7), (4.2 * s, y, 6.5)], 1.15, ('Red', 'Cream'), 3, 6, .92)
    for i in range(3): m.box((-3.55 + 3.55 * i, 0, 1.1), (3.5, 4.8, 2.2), 'Choc', bevel=.4, taper=(.84, .86))
    n = 10
    for s in (1, -1): rings(m, [[A(s * (x + d * (j % 2)), r * 1.15 * math.cos(TAU * j / n), 4.8 + r * math.sin(TAU * j / n)) for j in range(n)] for x, r, d in ((.9, .7, 0), (2.3, .95, .1), (4.0, 1.75, .45), (3.4, .8, 0))], lambda i, j: 'MintD' if i > 1 else ('Mint', 'MintD')[j % 2], 'fan', (False, True))
    swirl(m, (0, 0, 4.8), (0, -1, 0), 1.6, 2.8, ('Glow', 'Or'), 1, 10, (.6, 1.0), .7)
    for x in (-4.0, 4.0): whip(m, (x, 0, 1.9), 1.7, 2.4, lobes=5)

@K.prop
def candy_o2(m):
    """Препятствие: пряничный домик-глыба. Полосатые углы, светящиеся сердца с двух сторон, крыша придавлена глазурью."""
    m.box((0, 0, .55), (10.6, 8.2, 1.1), 'ChocD', bevel=.3); W, D, H, T = 4.1, 2.9, 5.2, 8.9
    m.faces([(x, y, z) for y in (-D, D) for x, z in ((-W, .8), (W, .8), (W, H), (0, T), (-W, H))], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)], 'Waffle'); m.faces([(x, y, z) for y in (-D - .12, D + .12) for x, z in ((-W, .8), (W, .8), (W, 1.9), (-W, 1.9))], [(0, 1, 2, 3), (4, 5, 6, 7), (2, 3, 7, 6)], 'Cream')
    for s in (1, -1):
        d = unit(A(W * s, 0, H - T)); u = A(-d[2], 0, d[0]) * s; o = A(0, 0, T + .3); L = 6.5; m.beam(o + d * L / 2 - A(0, 3.75, 0), o + d * L / 2 + A(0, 3.75, 0), L, .7, 'Choc', up=tuple(u), bevel=.12)
        Y = [-3.95, -3.3, -2.3, -1.9, -.7, .9, 2.0, 2.4, 3.3, 3.95]; R = [L * k for k in (.95, .98, .95, .62, .8, .62, 1.02, 1.0, .7, .66)]; g = lambda y, k, h: o + d * k + u * h + A(0, y, 0); rings(m, [[g(y, -.2 if s > 0 else 0, .3), g(y, -.2 if s > 0 else 0, 1.05), g(y, r - .35, 1.0), g(y, r, .7), g(y, r, .3)] for y, r in zip(Y, R)], 'Cream', 'glaze')
        for q in (1, -1): stripes(m, [(W * s, D * q, .8), (W * s, D * q, H + .7)], .72, ('Red', 'Cream'), 3, 6, 1.75)
        m.cyl((W * s, 0, 3.4), ((W + .3) * s, 0, 3.4), 1.25, 1.15, 'Cream', 8); m.cyl((W * s, 0, 3.4), ((W + .5) * s, 0, 3.4), .82, .8, 'Glow', 8)
    for q in (1, -1): pane(m, [(-W + 1.0, 2.1), (W - 1.0, 2.1), (W - 1.0, H - .5), (0, T - 1.7), (-W + 1.0, H - .5)], (0, D * q, 0), (0, q, 0), .22, 'Waffle')
    heart = [[(0, -1.1), (.95, .05), (.9, .62), (.45, .85), (0, .5)], [(0, -1.1), (0, .5), (-.45, .85), (-.9, .62), (-.95, .05)]]
    for q in (1, -1): m.badge('Red', [[(x * 2.0, z * 2.0 - .1) for x, z in p] for p in heart], (0, (D + .2) * q, 4.7), (0, q, 0), thick=.6, bone='Body'); m.badge('Glow', [[(x * 1.45, z * 1.45) for x, z in p] for p in heart], (0, (D + .44) * q, 4.7), (0, q, 0), thick=.6, bone='Body')
    for i, y in enumerate((-2, 2)): gumdrop(m, (0, y, T + .7), 1.1, 1.3, ('LimeD', 'BlueD')[i], ('Lime', 'Blue')[i], 6)

@K.prop
def candy_r(m):
    """Катится: мятный диск с выпуклыми лопастями и светящейся серединой. Ось Y, центр (0, 0, 5)."""
    swirl(m, (0, 0, 5), (0, -1, 0), 5.02, 2.6, ('Red', 'Cream'), 2, 24, (.26, .46, .66, .85, 1.0), 1.15, group='round', core='GlowMint')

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
    """Въезд сквозь пончик. Огромный пончик врыт в землю стоймя, глазурь стекает внутрь проёма. Сверху его надкусили, и виновник сидит прямо в укусе: мармеладный мишка с отломанным куском. Опоры тонут во взбитых сливках.
    Обе стороны лицевые: глазурь облегает и перед, и зад, мишка смотрит навстречу саням (+Y)."""
    def arc(a, b, n, q=481):
        T = np.linspace(0, math.pi, 6001); P = np.stack([a * np.sign(np.cos(T)) * np.abs(np.cos(T)) ** (2 / n), 0 * T, b * np.abs(np.sin(T)) ** (2 / n)], 1); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; u = np.linspace(0, d[-1], q); return np.stack([np.interp(u, d, P[:, i]) for i in range(3)], 1)
    I, O = arc(34.4, 31.2, 5), arc(42.9, 41.2, 2.8); at = lambda u, k: (lambda i: (I[i] + O[i]) / 2 + (O[i] - I[i]) / 2 * k)(int(round(u * 480))); D = 8.2; rnd = np.random.default_rng(4); J = 10
    B = [(.385, .3), (.398, -.2), (.42, -.26), (.435, .15), (.45, -.24), (.475, -.3), (.49, .1), (.505, -.22), (.527, -.15), (.54, .35)]; U = [(u, 9) for u in np.linspace(0, .383, 11)] + B + [(u, 9) for u in np.linspace(.542, 1, 14)]; n = len(U) - 1; bite = range(10, 21)
    n0 = len(m.t); rings(m, [[at(u, min(l, math.cos(TAU * j / J)) if l < 9 else math.cos(TAU * j / J)) + A(0, D * math.sin(TAU * j / J), 0) for j in range(J)] for u, l in U], lambda i, j: 'Waffle' if i in bite and j in (0, 1, 2, 7, 8, 9) else 'CakeL' if j in (2, 3, 6, 7) else 'Cake', 'dough')
    m.t[n0:] = [t for k, t in enumerate(m.t[n0:]) if k < 2 * n * J and ((k // 2) // J in bite or (k // 2) % J in (1, 2, 3, 4, 5, 6, 7, 8))]
    skin = lambda u, a, h: at(u, (1 + h / 5) * math.cos(a)) + A(0, (D + h) * math.sin(a), 0)
    for lo, hi, k, sd in ((0, .381, 11, 0), (.544, 1, 13, 1)):
        G = []
        for i in range(k + 1):
            u = lo + (hi - lo) * i / k; e = [math.radians((136 if (i + o) % 3 else 98) + 7 * rnd.uniform(-1, 1)) for o in (sd, sd + 1)]; e = [math.radians(92)] * 2 if i in ((k,) if not sd else (0,)) else e; G.append([skin(u, -e[0], -.5)] + [skin(u, a, 1.1) for a in (-e[0], -e[0] * .66, -e[0] * .3, e[1] * .3, e[1] * .66, e[1])] + [skin(u, e[1], -.5)])
        rings(m, G, 'Pink', 'glaze')
        N = (15, 19)[sd]
        for i in range(N): u = lo + .03 + (hi - lo - .06) * (i + .5) / N; a = math.radians((-74, 38, 78, -36)[i % 4] + 8 * rnd.uniform(-1, 1)); q = skin(u, a, 1.25); sprinkle(m, q, q - at(u, 0), rnd.uniform(0, 3), 3.8, .74, ('Mint', 'Yel', 'Cream', 'Blue', 'Vio', 'Lime')[i % 6], 4)
    bear(m, (8.4, .6, 34.5), 1.18, 'Lime', 'LimeD', (0, 0, 172)); n0 = len(m.t); rings(m, [circ(1.6, -1.6, 6), circ(2.5, -.6, 6, .3), circ(2.4, .6, 6), circ(1.5, 1.4, 6)], lambda i, j: 'Pink' if i > 1 else 'Waffle', 'chunk'); m.turn(n0, (-35, 0, 20), (7.7, 6.2, 38.8), 1.1)
    for s in (1, -1):
        for y in (9.4, -9.4): whip(m, (s * 38.6, y, -.2), 6.4, 9.5, 'Cream', 6, .4, prof=((.88, 0), (1, .12), (.93, .36), (.68, .62), (.36, .84), (0, 1)), dent=.74); m.stone((s * 38.6, y, 9.4), (2.2, 2.2, 2.1), 'Red', 3, 14, flat=-9)
        gumdrop(m, (s * 34.4, 14.5, 0), 2.4, 3.6, 'BlueD', 'Blue', 6); gumdrop(m, (s * 34.6, -14.3, 0), 2.4, 3.6, 'Or', 'Yel', 6)

@K.prop
def candy_big(m):
    """Торт-замок в пять ярусов: ярусы съехали друг с друга, как в цирке. По ним по спирали бежит густой малиновый сироп: по уступу, через край, на следующий уступ и в лужу у подножия. На уступах башни из вафельных рожков, окна горят, на верхушке крем, вишня и свечи."""
    T = [(39, 3, 30, 0, 0, 0, ('Choc',), 'Cream', 12), (30, 32.5, 27, 2.5, -1, 4, ('Mint',), 'Cream', 10), (21.5, 58.5, 24, -1.5, 1, -6, ('Waffle', 'CakeL'), 'Choc', 8), (14.8, 81, 21, 1.5, 0, 6, ('Vio', 'Cream'), 'Cream', 6), (9.2, 100.5, 15, 1.5, 0, -7, ('Red',), 'Cream', 5)]
    rnd = np.random.default_rng(6); q = 18; rings(m, [circ(r, z, q) for r, z in ((45, 0), (48, 1.5), (46.5, 4), (36, 4.2))], 'Waffle', caps=(False, False)); frame = []
    for k, (r, z, h, x, y, a, c, g, n) in enumerate(T):
        q = 20 - 2 * k; n0 = len(m.t); rings(m, [circ(r * .99, 3.6, q), circ(r, h * .5, q), circ(r * .97, h, q)], lambda i, j: c[j % len(c)], 'tier', (False, False)); rings(m, [circ(r, -1, q), circ(r * 1.05, 1.4, q), circ(r * .98, 3.8, q)], 'Waffle' if k % 2 else 'Cream', 'skirt', (False, False))
        glaze(m, [(r * .45, h), (r * .97, h), (r, h * .5), (r * .97, 0)], [h * (.6 if i % 2 else .36) * rnd.uniform(.85, 1.15) for i in range(n)], g, 1.3, a0=k * .37, gap=.3, hollow=True); m.turn(n0, (0, a, 0), (x, y, z)); frame.append((rotm(0, a, 0), A(x, y, z)))
    on = lambda k, a, r, z: frame[k][0] @ A(r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z) + frame[k][1]
    # сироп: на каждом ярусе водопад со стены и река по уступу к следующему
    F = [-20, 10, 52, 96, 140]; W = [15, 14, 13, 13, 13]
    for k in range(5):
        r, h, a = T[k][0], T[k][2], F[k]; lw = T[k - 1][0] * .97 - r - 1.5 if k else 7; w = math.degrees(W[k] * .5 / r); Z = [(r * .97 - 3, h + 1.6), (r * .97 + 1.4, h + 1.5), (r + 2.3, h - 3), (r + 2.2, h * .4), (r + min(3.6, lw * .5), 1.5), (r + min(5.5, lw * .85), 1.0)]
        G = [[on(k, a - w * f, rr - 1.5, zz), on(k, a - w * f, rr, zz), on(k, a, rr + 1.1, zz + .3), on(k, a + w * f, rr, zz), on(k, a + w * f, rr - 1.5, zz)] for (rr, zz), f in zip(Z, (1, 1.05, .9, .8, 1.0, 1.25))]; rings(m, G, lambda i, j: 'Pink' if j in (1, 2) else 'PinkD', 'syrup', (False, False), closed=False)
        if k: R = T[k][0] + 2, T[k - 1][0] * .97 - 1; b0, b1 = F[k - 1] - 6, a + 14; S = 7; rings(m, [[on(k - 1, b0 + (b1 - b0) * i / S, rr, T[k - 1][2] + zz) for rr, zz in ((R[0] - 2, 1.0), (R[0], 2.2), (R[1] - .6, 2.2), (R[1], .9))] for i in range(S + 1)], lambda i, j: 'Pink' if j == 1 else 'PinkD', 'syrup', (False, False), closed=False)
    puddle(m, 13, 2.4, 'PinkD', 6, 3, (43 * math.cos(math.radians(-20)), 43 * math.sin(math.radians(-20)), 0), top='Pink')
    # окна и ворота
    arch = lambda w, h: [(-w, 0), (w, 0), (w, h * .6), (w * .55, h * .92), (0, h), (-w * .55, h * .92), (-w, h * .6)]
    for k, a, z, w, h in ((0, 90, 3, 5.5, 14), (0, 270, 3, 5.5, 14), (0, 50, 8, 3, 8.5), (0, 130, 8, 3, 8.5), (0, 205, 8, 3, 8.5), (0, 310, 8, 3, 8.5), (1, 110, 7, 3, 9), (1, 180, 7, 3, 9), (1, 250, 7, 3, 9), (1, 300, 7, 3, 9), (2, 160, 6, 2.6, 8), (2, 270, 6, 2.6, 8)):
        r = T[k][0]; o = on(k, a, r + .3, z); d = frame[k][0] @ A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); pane(m, [(x * 1.35, y * 1.16 - .6) for x, y in arch(w, h)], o, d, 1.0, 'Red' if w > 5 else 'PinkD'); pane(m, arch(w, h), o, d, 1.5, 'Glow')
    # башни-рожки на уступах
    for k, a, rr, r, h, c in ((0, 78, 35, 6.0, 15, 'Vio'), (0, 165, 35, 6.8, 21, 'Blue'), (0, 285, 35, 6.4, 17, 'Or'), (1, 215, 26, 5.4, 16, 'Lime'), (2, 330, 18.5, 4.4, 13, 'Blue')):
        o = on(k, a, rr, T[k][2]); stripes(m, [tuple(o), tuple(o + A(0, 0, h))], r * .82, (c, 'Cream'), 3, 6, 2.0); n0 = len(m.t); rings(m, [circ(r * 1.25, -.5, 8), circ(r * 1.35, .8, 8), circ(r * .7, h * .5, 8), circ(0, h * 1.05, 1)], lambda i, j: 'Cream' if i == 0 else ('Waffle', 'CakeL')[(i + j) % 2], 'cone', (True, False)); m.turn(n0, (0, 0, 0), tuple(o + A(0, 0, h))); m.stone(tuple(o + A(0, 0, h * 2.05)), (r * .42,) * 3, 'Red', 3, 10, flat=-9)
    # верхушка
    o = on(4, 0, 0, T[4][2] + .8); whip(m, tuple(o), 8.4, 13, 'Cream', 6, .5, prof=((.85, 0), (1, .14), (.84, .38), (.5, .7), (.22, .95)), dent=.72); m.lathe([(2.2, -3.6), (4.6, -1.6), (4.8, .8), (3.0, 3.2), (.6, 2.8)], ['RedD', 'Red', 'Red', 'Red'], tuple(o + A(0, 0, 14.5)), (0, 8, 0), 9); tube(m, [tuple(o + A(0, 0, 17)), tuple(o + A(.6, 0, 21)), tuple(o + A(4, 0, 24))], .7, 'LimeD', 3, 5)
    for k, a, rr, h in ((3, 300, 12.6, 11), (2, 185, 18.5, 11)):
        o = on(k, a, rr, T[k][2]); m.cyl(o, o + A(0, 0, h), 1.3, 1.3, 'Mint', 6); m.lathe([(.2, 0), (1.5, 1.8), (.9, 3.6), (0, 6)], ['Glow'], tuple(o + A(0, 0, h + .3)), sides=5)
    o = on(1, 35, 27, T[1][2]); m.cyl(o, o + A(0, 0, 13), .9, .9, 'Cream', 5); swirl(m, tuple(o + A(0, 0, 18)), (.55, .8, .1), 7.4, 2.2, ('Mint', 'Cream'), 1, 10, (.5, 1.0), .7)

K.done()
