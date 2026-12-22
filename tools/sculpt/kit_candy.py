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
    G = [circ(r * R, z, sectors, twist * r * sectors / TAU) for r, z in up]; H = [circ(r * R, -z, sectors, twist * r * sectors / TAU) for r, z in up[::-1]]; G = G + (H[1:] if ball else H); q = len(up)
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
    col = [(TAU * (i + f + a0) / n, drips[i] * g) for i in range(n) for f, g in (((-wide, 1), (wide, 1), (.5, .5)) if seg == 3 else ((-wide * 1.3, .72), (-wide * .6, 1), (wide * .6, 1), (wide * 1.3, .72), (.5, .5)))]
    pt = lambda a, q: A(q[0] * math.cos(a), q[0] * math.sin(a), q[1]); fix = [x for x in d[1:-1] if x < min(drips) * .5]; G = [[pt(0, on(0, th))]] if P[0][0] < 1e-6 else [[pt(a, on(0, th)) for a, _ in col]]
    for x in fix: G.append([pt(a, on(x, th)) for a, _ in col])
    lo = fix[-1] if fix else 0
    for k in rows + (1,): G.append([pt(a, on(lo + (L - lo) * k, th * (1.15 if k == 1 else 1))) for a, L in col])
    G.append([pt(a, on(L + th * .4, -.15)) for a, L in col]); n0 = len(m.t); rings(m, G, lambda i, j: rim if rim and i >= len(G) - 2 else color, group, (False, False)); m.turn(n0, rot, at)

def sprinkle(m, p, n, a, l=1.0, r=.2, col='Yel', sides=5):
    """Посыпка: палочка лежит на поверхности с нормалью n, повёрнута на угол a."""
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, .2, 1) if abs(n[2]) < .8 else A(1, 0, 0))); y = np.cross(n, x); d = x * math.cos(a) + y * math.sin(a); p = A(*p) + n * r * .5; m.cyl(p - d * l / 2, p + d * l / 2, r, r, col, sides, group='spr')

def gumdrop(m, at, r, h, col, top='Cream', sides=7, rot=(0, 0, 0)):
    """Мармеладка-купол, макушка в сахаре."""
    n0 = len(m.t); rings(m, [circ(r * .92, -.1, sides), circ(r, h * .2, sides), circ(r * .82, h * .66, sides, .2), circ(r * .4, h * .95, sides, .3), circ(0, h, 1)], lambda i, j: top if i > 1 else col, 'gum', (False, False)); m.turn(n0, rot, at)

def bow(m, at, k, cols=('Mint', 'MintD'), rot=(0, 0, 0)):
    """Пухлый бант: две петли, два хвоста, узел."""
    n0 = len(m.t)
    m.lock([(.2, 0, 0), (1.6, 0, 1.3), (3.0, 0, .5)], 1.0, .7, (0, 1, 0), [cols[0]], 'Body', 'bow', n=4, sides=6, w0=.35, peak=.62); m.lock([(.2, .05, -.1), (1.0, .1, -1.0), (2.1, .15, -2.4)], .62, .3, (0, 1, 0), [cols[1]], 'Body', 'bow', n=2, w0=.6, peak=.9); m.stone((0, 0, 0), (.62, .85, .66), cols[1], 3, 12, flat=-9)
    m.turn(n0, rot, at, k)

def eclair(m, L, r, col, line=None, seed=1, rot=(0, 0, 0), at=(0, 0, 0), wave=.22):
    """Эклер стоймя вдоль Z, глазурь на стороне -Y. line: зигзаг кремом поверх."""
    n0 = len(m.t); rnd = np.random.default_rng(seed); Z = (0, .07, .26, .5, .74, .93, 1); Rr = (.5, .86, 1.04, .96, 1.05, .84, .46)
    rings(m, [[p * A(1, .9, 1) for p in circ(r * k * (1 + .03 * rnd.uniform(-1, 1)), z * L, 9)] for z, k in zip(Z, Rr)], lambda i, j: 'CakeL' if j in (3, 4, 5, 6, 7) else 'Cake', 'bun')
    zz = np.linspace(.03, .97, 9); f = lambda z: float(np.interp(z, Z, Rr)); G = []
    for i, z in enumerate(zz):
        e = math.radians(78 + (16 if i % 2 else -8)); k = f(z) * r; pt = lambda a, o: A((k + o) * math.sin(a), -(k * .9 + o) * math.cos(a), z * L); G.append([pt(-e, -.2)] + [pt(a, .34) for a in (-e * .96, -e * .5, 0, e * .5, e * .96)] + [pt(e, -.2)])
    rings(m, [[sum(G[0]) / 7 + A(0, .2, -.12 * r)]] + G + [[sum(G[-1]) / 7 + A(0, .2, .12 * r)]], col, 'glaze')
    if line:
        for i in range(7): a, b = [A(sx * r * .52, -(f(z) * r * .9 + .34) * .93, z * L) for sx, z in ((-1 if i % 2 else 1, .14 + .1 * i), (1 if i % 2 else -1, .14 + .1 * (i + 1)))]; m.beam(a, b, .36, .5, line, up=(0, -1, 0), bevel=0, group='line')
    m.turn(n0, rot, at)

def puddle(m, R, h, col, n=12, seed=1, at=(0, 0, 0), sq=1.0, top=None):
    """Лужа глазури: волнистый край, пологий верх."""
    rnd = np.random.default_rng(seed); k = [(1 + .13 * (1 if j % 2 else -1)) * rnd.uniform(.94, 1.08) for j in range(n)]; f = lambda s, z: [A(p[0] * s * k[j], p[1] * s * k[j] * sq, z) + A(*at) for j, p in enumerate(circ(R, 0, n))]
    rings(m, [f(1, -.05), f(.97, h * .6), f(.8, h), [A(0, 0, h * 1.25) + A(*at)]], lambda i, j: top if top and i > 1 else col, 'puddle', (False, False))

@K.prop
def candy_a(m):
    """Дерево-леденец: ствол трость гнётся от ветра, крона три леденца разной формы. Плоский глядит на дорогу, шары круглы с любой стороны."""
    stripes(m, [(-1.2, 0, 0), (1.0, 0, 5), (.6, 0, 10), (-1.3, 0, 14.5), (-.4, 0, 18.5)], lambda s: 1.3 - .45 * s, ('MintD', 'Cream'), 2, 8, 1.25)
    swirl(m, (.6, 0, 20.0), (.3, -1, .12), 5.8, 1.7, ('Mint', 'Cream', 'Red', 'Cream'), 1, 16, (.3, .66, .9, 1.0), 1.5)
    stripes(m, [(.7, 0, 8), (3.4, -.6, 9.0), (5.0, -.8, 11.4)], lambda s: .62, ('Choc', 'CakeL'), 3, 6, 1.4); swirl(m, (5.6, -.9, 13.4), (.3, -.4, 1), 2.7, 2.7, ('Yel', 'Or'), 1, 10, (.5, .87, 1), .9, ball=True)
    stripes(m, [(-.4, 0, 11.5), (-3.2, .8, 11.4), (-5.2, 1.2, 13.2)], lambda s: .58, ('Choc', 'CakeL'), 3, 6, 1.4); swirl(m, (-5.8, 1.3, 15.0), (-.4, .3, 1), 2.3, 2.3, ('Vio', 'Cream'), 1, 10, (.5, .87, 1), -.9, ball=True)
    bow(m, (-.4, -.4, 14.6), 1.0, ('Red', 'RedD'), (0, 6, 0)); puddle(m, 5.2, 1.3, 'Choc', 12, 3, top='Cream'); gumdrop(m, (3.4, -2.2, .3), 1.3, 1.9, 'Red'); gumdrop(m, (-3.2, 1.8, .3), 1.1, 1.5, 'Yel')

@K.prop
def candy_b(m):
    """Капкейк: гофрированная юбка, мятный крем одним толстым жгутом в три витка, вишня, вафельная трубочка."""
    n = 32; G = [[p * A(1 - .1 * (j % 2), 1 - .1 * (j % 2), 1) for j, p in enumerate(circ(r, z, n))] for r, z in ((4.3, 0), (6.1, 6.4))]; rings(m, G, lambda i, j: ('Choc', 'Waffle')[(j // 2) % 2], 'wrap', (False, True))
    f = lambda s: A((4.5 * (1 - s) ** .8 + .05) * math.cos(TAU * 2.9 * s + 1), (4.5 * (1 - s) ** .8 + .05) * math.sin(TAU * 2.9 * s + 1), 7.2 + 6.4 * s); m.pipe(f, lambda s: 2.05 - 1.15 * s, ['Mint'], 'Body', 'cream', n=34, sides=6, tip=False); m.lathe([(4.6, 6.2), (3.6, 9), (1.5, 12.6)], ['MintD'], sides=8)
    m.lathe([(.9, -1.5), (1.65, -.7), (1.7, .2), (1.0, 1.1), (.2, 1.0)], ['RedD', 'Red', 'Red', 'Red'], (-.2, 0, 14.4), (0, 8, 0), 9); tube(m, [(0, 0, 15.3), (.3, 0, 16.4), (1.3, 0, 17.2)], .2, 'LimeD', 3, 5)
    stripes(m, [(2.2, 1.8, 8), (4.6, 3.6, 15.2)], .95, ('CakeL', 'Choc'), 3, 6, 1.2)
    rnd = np.random.default_rng(5)
    for i in range(14): s = .04 + .8 * i / 14; a = TAU * 2.9 * s + 1; o = A(math.cos(a), math.sin(a), .55 + .5 * rnd.uniform(-1, 1)); sprinkle(m, f(s) + unit(o) * (2.05 - 1.15 * s) * .92, o, rnd.uniform(0, 3), 1.0, .2, SPR[i % 6])
    puddle(m, 5.6, .7, 'Cream', 10, 4)

@K.prop
def candy_c(m):
    """Эклеровый дольмен: два эклера стоят, третий лежит сверху, из стыков лезет крем. Каменный круг, который кто-то испёк."""
    eclair(m, 9.4, 2.2, 'Choc', 'Cream', 1, (0, 5, 20), (-4.0, 0, -.6)); eclair(m, 8.8, 2.1, 'Choc', 'Cream', 2, (0, -6, -24), (4.0, .2, -.6)); eclair(m, 13.4, 2.0, 'Mint', None, 3, (-90, 0, 90), (6.7, 0, 9.9))
    for x in (-3.4, 3.4): whip(m, (x, 0, 7.4), 2.5, 1.9, 'Cream', 6, .3, prof=((.7, 0), (1, .5), (.7, 1)))
    puddle(m, 6.6, .8, 'Cream', 14, 5, sq=.62)

@K.prop
def candy_side(m):
    """Вал: коса из трёх жгутов зефира лежит в шоколадной луже. Полный оборот на 20,6, поэтому концы совпадают."""
    n, S, L = 9, 12, 20.6; prof = (1.0, 1.42, 1.0); prof = [(.72, 0), (1.06, .3), (1.06, .7)]; col = ('Cream', 'Mint', 'Yel'); G = []
    for i in range(S + 1): y = -L / 2 + L * i / S; t = TAU * i / S; G.append([A(3.1 * prof[j % 3][0] * math.cos(t + TAU * (j // 3 + prof[j % 3][1]) / 3), y, 2.7 + 3.0 * prof[j % 3][0] * math.sin(t + TAU * (j // 3 + prof[j % 3][1]) / 3)) for j in range(n)])
    n0 = len(m.t); rings(m, G, lambda i, j: col[j // 3], 'braid')
    m.t = [t for t in m.t if t[1][:, 2].max() > .15]
    for t in m.t: t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    X = lambda i, s: s * (4.0 + .5 * math.cos(TAU * i / 6)); Y = np.linspace(-L / 2, L / 2, 13)
    for s in (1, -1):
        for i in range(12):
            a, b = [[A(X(k, s), Y[k], 0), A(X(k, s) * .93, Y[k], .75), A(s * 1.6, Y[k], 1.0)] for k in (i, i + 1)]
            for q in ((a[0], b[0], b[1]), (a[0], b[1], a[1]), (a[1], b[1], b[2]), (a[1], b[2], a[2])): P = np.array(q); P = P if np.cross(P[1] - P[0], P[2] - P[0]) @ A(s * .3, 0, 1) > 0 else P[[0, 2, 1]]; m.t.append(['Choc', P, [{'Body': 1.0}] * 3, 'base'])

@K.prop
def candy_bit1(m):
    """Три мармеладки в сахаре."""
    gumdrop(m, (-.3, 0, 0), 1.45, 2.6, 'Lime', rot=(0, -6, 0)); gumdrop(m, (1.45, -.7, 0), 1.0, 1.6, 'Or', rot=(0, 10, 0), sides=6); gumdrop(m, (.5, 1.4, 0), .85, 1.2, 'Vio', rot=(-10, 0, 0), sides=6)

@K.prop
def candy_bit2(m):
    """Цветок-леденец с двумя лакричными листьями."""
    tube(m, [(0, 0, 0), (.25, 0, 1.0), (0, 0, 1.9)], .2, 'LimeD', 2, 4); swirl(m, (0, -.1, 2.3), (.2, -1, .5), 1.15, .42, ('Yel', 'Red'), 1, 10, (.62, 1.0), .8)
    m.lock([(.1, 0, 0), (1.0, -.2, 1.5), (2.1, -.3, .5)], .5, .2, (0, 0, 1), ['Lime'], 'Body', 'leaf', n=3, w0=.6, mirror=False); m.lock([(-.1, 0, 0), (-.9, .4, 1.3), (-1.9, .7, .3)], .46, .2, (0, 0, 1), ['LimeD'], 'Body', 'leaf', n=3, w0=.6, mirror=False)

@K.prop
def candy_o1(m):
    """Препятствие: две трости крест-накрест вросли в плитку шоколада, на перекрестье бант и светящаяся карамель."""
    for s, y in ((1, .55), (-1, -.55)): stripes(m, [(-3.6 * s, y, .6), (-.2 * s, y, 4.6), (2.6 * s, y, 8.0), (3.7 * s, y, 9.6), (5.0 * s, y, 9.7), (5.5 * s, y, 8.3), (5.2 * s, y, 7.2)], 1.05, ('Red', 'Cream'), 2, 8, 1.1)
    for i in range(4): m.box((-4.05 + 2.7 * i, 0, 1.1), (2.6, 4.6, 2.2), 'Choc', bevel=.35, taper=(.86, .9)); m.box((-4.05 + 2.7 * i, 0, 2.2), (1.6, 3.2, .4), 'ChocD', bevel=.12)
    for q in (1, -1): swirl(m, (0, 1.75 * q, 4.7), (0, q, 0), 1.5, .6, ('Glow',), 1, 8, (.6, 1), 0); bow(m, (0, 1.35 * q, 4.7), 1.25, ('Mint', 'MintD'), (0, 0, 0 if q < 0 else 180))
    for x in (-4.6, 4.6): whip(m, (x, 0, 2.0), 1.7, 2.3)

@K.prop
def candy_o2(m):
    """Препятствие: пряничный домик-глыба, полосатые углы, светящееся окно-сердце, крыша под тяжёлой глазурью."""
    m.box((0, 0, .5), (10.6, 8, 1.0), 'ChocD', bevel=.3); W, D, H, T = 4.2, 2.9, 5.4, 9.4
    m.faces([(x, y, z) for y in (-D, D) for x, z in ((-W, .8), (W, .8), (W, H), (0, T), (-W, H))], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)], 'Cake')
    for s in (1, -1):
        d = unit(A(W * s, 0, H - T)); u = A(-d[2], 0, d[0]) * s; o = A(0, 0, T + .35); L = 6.7; e = o + d * L
        m.beam(o + d * L / 2 - A(0, 3.9, 0), o + d * L / 2 + A(0, 3.9, 0), L, .7, 'Choc', up=tuple(u), bevel=.15)
        Y = np.linspace(-4.0, 4.0, 9); g = lambda y, k, h: o + d * k + u * h + A(0, y, 0); R = [L * (.62 + (.26 if i % 2 else 0)) for i in range(9)]; rings(m, [[g(y, -.1, 1.0) for y in Y] + [g(y, -.1, .3) for y in Y[::-1]], [g(y, r * .8, 1.0) for y, r in zip(Y, R)] + [g(y, r * .8, .3) for y, r in zip(Y[::-1], R[::-1])], [g(y, r, .8) for y, r in zip(Y, R)] + [g(y, r, .3) for y, r in zip(Y[::-1], R[::-1])]], 'Cream', 'glaze')
        for q in (1, -1): stripes(m, [(W * s, D * q, .6), (W * s, D * q, H + .5)], .62, ('Red', 'Cream'), 3, 6, 1.1)
    hs = 1.5; heart = [[(0, -1.1), (.95, .05), (.9, .62), (.45, .85), (0, .5)], [(0, -1.1), (0, .5), (-.45, .85), (-.9, .62), (-.95, .05)]]
    for q in (1, -1): m.badge('Cream', [[(x * 1.95, z * 1.95 - .1) for x, z in p] for p in heart], (0, D * q, 4.7), (0, q, 0), thick=.5, bone='Body'); m.badge('Glow', [[(x * hs, z * hs) for x, z in p] for p in heart], (0, (D + .2) * q, 4.7), (0, q, 0), thick=.5, bone='Body')
    for i, y in enumerate((-2.9, 0, 2.9)): gumdrop(m, (0, y, T + .9), .8, 1.1, ('Lime', 'Yel', 'Blue')[i], sides=6)

@K.prop
def candy_r(m):
    """Катится: мятный диск. Ось Y, центр (0, 0, 5)."""
    swirl(m, (0, 0, 5), (0, -1, 0), 5, 2.5, ('Red', 'Cream'), 2, 24, (.24, .56, .84, 1.0), 1.7, core='GlowMint')

@K.prop
def candy_s(m):
    """Мармелад-батут: вафельное дно, сжатая пружина из трости, гладкий купол мармелада со светящимся кольцом."""
    m.lathe([(5.8, 0), (6.0, .3), (5.6, .7), (0, .7)], ['Choc', 'Waffle', 'Waffle'], sides=16); f = [(4.7 * math.cos(TAU * i / 12), 4.7 * math.sin(TAU * i / 12), .9 + .7 * i / 24) for i in range(25)]; stripes(m, f, .42, ('Red', 'Cream'), 3, 6, 2.2, up=(0, 0, 1))
    m.lathe([(5.2, 1.5), (5.8, 1.8), (5.7, 2.2), (4.9, 2.45)], ['MintD', 'GlowMint', 'Mint'], sides=20); m.lathe([(4.9, 2.4), (3.4, 2.8), (1.8, 2.97), (0, 3.0)], ['Mint', 'Cream', 'Mint'], sides=20)

@K.prop
def candy_gate(m): m.box((0, 0, 30), (90, 6, 6), 'Mint')

@K.prop
def candy_big(m): m.box((0, 0, 60), (60, 60, 120), 'Choc')

K.done()
