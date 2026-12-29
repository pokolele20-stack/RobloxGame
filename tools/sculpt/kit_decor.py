"""Вещи для стройки во дворе, 36 штук (src/shared/Decor.luau). Главная мысль: каждая вещь немного живая. Барабан лежит кверху пузом, пианино это длинный кот, чулок показывает язык, гнездо само спит калачиком.
Модель decor_<id> влезает в свой след (клетки по 3,5) с зазором 0,2 от края, ноль в середине следа на снегу, перед в -Y. Подвижные узлы и их оси стоят в nodes у каждой вещи.
Просмотр: python3 -I tools/decor/kit.py [вещь,вещь], затем node tools/decor/look.mjs лист.jpg decor_вещь,..."""
import sys, re, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
src = (pathlib.Path(__file__).resolve().parent / 'kit_camp.py').read_text().rsplit('K.done()', 1)[0]
camp = {'__file__': str(pathlib.Path(__file__).resolve().parent / 'kit_camp.py'), '__name__': 'camp'}
exec(compile(src, 'kit_camp.py', 'exec'), camp)
from props import *
from mathutils.bvhtree import BVHTree
face, tube, log, hoop, cone, icicles, plate, drift, ngon, star, flat, hidden, PAW, Rt = (camp[k] for k in 'face tube log hoop cone icicles plate drift ngon star flat hidden PAW Rt'.split())
pi, sin, cos = math.pi, math.sin, math.cos

K = Kit('decor', {'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Snow3': '#9DBFF0', 'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#5E3626', 'Red': '#E8414F', 'Red2': '#A3264A', 'Gold': '#FFC53A', 'Gold2': '#E08A20',
    'Cream': '#FFF0D2', 'Rope': '#E6CB92', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Ice': '#A6E6FF', 'Ice2': '#4FA9F0', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Night': '#2C2458', 'Vio': '#8E5CF6', 'Vio2': '#5B35B0', 'Pink': '#FF7DB8', 'Pink2': '#FFC9DF',
    'Pine': '#36A468', 'Leaf': '#86CF55', 'Clay': '#E98752', 'Teal': '#27BFA8', 'Straw': '#EDC468', 'Glow': '#FFC45A', 'GlowIce': '#84F6F6', 'GlowFire': '#FF8F30'})
make, ROLL, UP = K.make, {'decor_snowball', 'decor_ball'}, {}
FOOT = {'decor_' + i: (int(w), int(d)) for i, w, d in re.findall(r'\t(\w+) = \{ n = .*? w = (\d+), d = (\d+)', (pathlib.Path(__file__).resolve().parents[2] / 'src/shared/Decor.luau').read_text())}
def ready(name, f, nodes):
    """Прижимает к снегу и убирает невидимые грани. У катящихся низ остаётся. UP: узел сидит на другом узле."""
    m = make(name, f, nodes)
    for n, p in UP.get(name, {}).items(): m.bones[n] = (p, *m.bones[n][1:])
    P = np.concatenate([t[1] for t in m.t]); lo, hi = P.min(0), P.max(0); lim = np.array(FOOT[name]) * 1.75 - .21
    if (np.maximum(-lo, hi)[:2] > lim).any():     # вылезла из следа: сдвинуть на середину и, если мало, чуть уменьшить
        c, k = (lo + hi) / 2 * A(1, 1, 0) * (name not in ROLL), min(1, *(2 * lim / (hi - lo)[:2])); fit = lambda q: (q - c) * k
        for t in m.t: t[1] = fit(t[1])
        m.bones.update({n: (b[0], fit(b[1]), fit(b[2])) for n, b in m.bones.items() if n != 'Body'})
    for t in m.t: t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    return m if name in ROLL else hidden(m)
K.make = ready

# ---------- лица: всё рисуется в плоскости взгляда и ложится на то, что под ним ----------
class Face:
    """Лист, приложенный к вещи. o точка, d куда смотрим (в вещь), up верх листа, only: с какого треугольника начинается своя часть. Точки (вправо, вверх) глазами смотрящего ложатся на поверхность."""
    def __init__(s, m, o, d=(0, 1, 0), up=(0, 0, 1), node='Body', far=6, k=1.0, only=0):
        s.m, s.o, s.d, s.node, s.far, s.k, s.n0 = m, A(*o), unit(A(*d)), node, far, k, only; s.r = unit(np.cross(s.d, A(*up))); s.u = np.cross(s.r, s.d); s.fix()
    def fix(s): P = np.concatenate([t[1] for t in s.m.t[s.n0:]]); s.b = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)])
    def at(s, u, v):
        p = s.o + (s.r * u + s.u * v) * s.k - s.d * s.far; q, n, _, _ = s.b.ray_cast(p.tolist(), s.d.tolist())
        if q is None: return p + s.d * s.far, -s.d
        n = A(*n); return A(*q), n if n @ s.d < 0 else -n
    def line(s, pts, w=.16, color='Night', sides=4, lift=.25):
        """Черта по точкам: рот, закрытый глаз, бровь, шов."""
        P = [(lambda q: q[0] + q[1] * w * lift * s.k)(s.at(*p)) for p in pts]; r = [w * s.k * (.72 if i in (0, len(P) - 1) else 1) for i in range(len(P))]; tube(s.m, P, r, color, sides, color, s.node, 'round_line')
    def dot(s, u, v, a, b=None, color='Night', h=.3, n=9, turn=0.0):
        """Пухлая накладка: щека, глаз, нос, подушка лапы. a, b полуоси, h высота."""
        b = b or a; k = s.k; c, nn = s.at(u, v); x = unit(np.cross(s.u, nn)); y = np.cross(nn, x); ct, st = cos(turn), sin(turn); G = []
        for q, z in ((1.0, -.35), (.86, .5)): G.append([c + (x * (a * q * cos(t) * ct - b * q * sin(t) * st) + y * (a * q * cos(t) * st + b * q * sin(t) * ct)) * k + nn * h * z * k for t in (-2 * pi * j / n for j in range(n))])
        G.append([c + nn * h * k] * n); s.m.net(G, color, 'round_dot', s.node, loop=True); s.fix()
    def eye(s, u, v, r, kind='o', color='Night', turn=0.0):
        """o открыт с бликом, z спит, ^ радуется, > жмурится, - прищурен, @ голова кругом."""
        L = 1 if u > 0 else -1
        if kind == 'o': s.dot(u, v, r, r * 1.18, color, r * .35); s.dot(u - r * .3, v + r * .42, r * .33, None, 'Snow', r * .2, 6); s.dot(u + r * .3, v - r * .45, r * .17, None, 'Snow', r * .16, 5)
        elif kind == 'z': s.line([(u + r * .92 * cos(t), v + r * .25 - r * .7 * sin(t)) for t in np.linspace(.1, pi - .1, 5)], r * .16, color)
        elif kind == '^': s.line([(u + r * .92 * cos(t), v - r * .35 + r * .9 * sin(t)) for t in np.linspace(0, pi, 5)], r * .18, color)
        elif kind == '>': s.line([(u + L * r * .8, v + r * .62), (u - L * r * .6, v), (u + L * r * .8, v - r * .62)], r * .22, color)
        elif kind == '@': s.line([(u + r * (1 - i / 12) * cos(i * 1.05), v + r * (1 - i / 12) * sin(i * 1.05)) for i in range(11)], r * .13, color, 3)
        elif kind == '-': s.dot(u, v - r * .12, r, r * .72, color, r * .3); s.dot(u - r * .3, v - r * .02, r * .28, None, 'Snow', r * .2, 6); s.line([(u - r * 1.25, v + r * (.5 + .35 * L)), (u, v + r * .62), (u + r * 1.25, v + r * (.5 - .35 * L))], r * .24, color)
    def smile(s, u, v, w, h=None, r=.12, color='Night'): h = w * .45 if h is None else h; s.line([(u + w * x, v + h * (x * x - 1)) for x in (-1, -.6, 0, .6, 1)], r, color)
    def cat(s, u, v, w, r=.1, color='Night'): [s.line([(u + L * w * x, v - w * .5 * sin(pi * x)) for x in (0, .3, .65, 1)], r, color) for L in (1, -1)]     # рот «ω»
    def blush(s, u, v, a=.34, color='Pink'): [s.dot(L * u, v, a, a * .7, color, a * .22, 8) for L in (1, -1)]
    def paw(s, u, v, k=1.0, color='Red', h=.2, n=8): s.dot(u, v - .22 * k, .62 * k, .48 * k, color, h, n + 1); [s.dot(u + x * k, v + y * k, .22 * k, .28 * k, color, h, n - 1) for x, y in ((-.68, .28), (-.25, .62), (.25, .62), (.68, .28))]
def ico(m, at, r, color, sub=1, wob=0.0, seed=1, group='ico', node='Body'):
    """Шар из ровных треугольников, 80 или 320 граней. wob: помятость."""
    g = (1 + 5 ** .5) / 2; V = [unit(A(*v)) for v in [(a, b * g, 0) for a in (-1, 1) for b in (-1, 1)] + [(0, a, b * g) for a in (-1, 1) for b in (-1, 1)] + [(b * g, 0, a) for a in (-1, 1) for b in (-1, 1)]]; T = [[V[i] for i in f] for f in ConvexHull(np.array(V)).simplices]
    for _ in range(sub): T = [q for a, b, c in T for ab, bc, ca in ((unit(a + b), unit(b + c), unit(c + a)),) for q in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))]
    k = lambda v: 1 + wob * sin(seed + 91.7 * v[0] + 47.3 * v[1] + 63.1 * v[2]); R = A(*r) if hasattr(r, '__len__') else A(r, r, r)
    for q in T: P = [A(*at) + v * k(np.round(v, 3)) * R for v in q]; c = sum(q) / 3; face(m, color(c * R, unit(c)) if callable(color) else color, P, c, group, node)
def rope(m, P, R, cols, lobes=3, turn=24, node='Body', group='rope', ends=None):
    """Витой жгут: пряди идут винтом, cols цвет каждой пряди."""
    n = len(P); P = [A(*p) for p in P]; x = None; G = []; q = lobes * 2
    for i in range(n):
        d = unit(P[min(n - 1, i + 1)] - P[max(0, i - 1)]); x = np.cross(d, A(0, 0, 1) if abs(d[2]) < .95 else A(0, 1, 0)) if x is None else x - d * (x @ d); x = unit(x); u = np.cross(x, d)
        G.append([P[i] + (x * cos(t) + u * sin(t)) * R[i] * (1.1 if j % 2 else .8) for j in range(q) for t in (2 * pi * j / q + Rt(turn) * i,)])
    for i in range(n - 1):
        for j in range(q): k = (j + 1) % q; f = [G[i][j], G[i][k], G[i + 1][k], G[i + 1][j]]; o = sum(f) / 4 - (P[i] + P[i + 1]) / 2; c = cols[(j + 1) // 2 % lobes % len(cols)]; face(m, c, f[:3], o, group, node); face(m, c, [f[0], f[2], f[3]], o, group, node)
    if ends: face(m, ends, G[-1], P[-1] - P[-2], group, node)
def ringp(r, a, z=0.0): return (r * cos(a), r * sin(a), z)
def ear(m, at, size, rot, c='Snow', inner='Red', node='Body', n=8):
    """Круглое ухо: купол и подкладка."""
    n0 = len(m.t); a, b, h = size; m.puff((0, 0, 0), size, [c], n, low=-.3, n=3); m.puff((0, -b * .55, h * .06), (a * .6, b * .66, h * .62), [inner], n - 1, low=-.2, n=2); m.turn(n0, rot, at); m.on(n0, node)
def bow(m, at, k=1.0, c='Gold', c2='Gold2', rot=(0, 0, 0), node='Body'):
    """Бант: две пухлые петли, узел, два хвоста."""
    n0 = len(m.t)
    for s in (1, -1):
        G = [[A(s * (.1 + 1.5 * u), (.12 + .42 * sin(pi * min(1, u * .9))) * cos(t), .25 + .35 * u + (.16 + .62 * sin(pi * min(1, u * .82 + .06))) * sin(t)) for t in (-s * 2 * pi * j / 8 for j in range(8))] for u in (0, .3, .65, .9, 1.0)]; m.net(G, lambda i, j, p, v: c2 if i == 3 or v[2] < -.55 else c, 'round', loop=True)
        m.net([[A(s * .1, y, .1) , A(s * .75, y, -.42)][::s * (1 if y < 0 else -1)] for y in (0,)] * 1 + [], c, 'x') if 0 else None
        m.box((s * .62, -.05, -.02), (1.1, .5, .16), c2, rot=(0, s * 24, 0), bevel=0)
    m.ball((0, 0, .28), (.36, .4, .36), c2); m.turn(n0, rot, at, k); m.on(n0, node)
def cap(m, at, r, h=1.6, bands=('Red', 'Cream', 'Red'), brim='Snow', pom='Snow', rot=(0, 0, 0), node='Body', n=12, flop=0.0):
    """Вязаная шапка: рубчатый отворот, полосы, помпон. flop: верхушка завалилась набок."""
    n0 = len(m.t); m.turned([(r * .96, 0), (r * 1.14, h * .1, r * .04), (r * 1.14, h * .3, r * .04), (r * .98, h * .38)], brim, n * 2 if n < 9 else n, 'hard')
    R = [(1.0, .36), (.95, .58), (.76, .82), (.4, 1.0), (.14, 1.06)]; G = [[A(r * q * cos(t) + flop * r * max(0, z - .5) ** 1.5 * 1.6, r * q * sin(t), h * z - abs(flop) * h * .3 * max(0, z - .7)) for t in (-2 * pi * j / n for j in range(n))] for q, z in R]; m.net(G, lambda i, j, p, v: bands[min(i, len(bands) - 1)], 'round', loop=True)
    m.stone((flop * r * .75, 0, h * (1.14 - abs(flop) * .18)), (r * .4, r * .4, r * .38), pom, 3, 20, flat=-9); m.turn(n0, rot, at); m.on(n0, node)
def feet(m, pts, size, color, toes=None, node='Body'):
    for x, y, a in pts:
        n0 = len(m.t); m.puff((0, 0, 0), size, [color], 8, low=0, n=3)
        if toes: [m.ball((q * size[0] * .52, -size[1] * (.86 - .12 * abs(q)), size[2] * .3), (size[0] * .27, size[0] * .3, size[2] * .32), toes) for q in (-1, 0, 1)]
        m.turn(n0, (0, 0, a), (x, y, 0)); m.on(n0, node)

# ================================================================ 1–12
@K.prop(nodes={'Ball': (0, 0, 1.5)})
def decor_snowball(m):
    """Ком проглотил чью-то варежку: она торчит и машет. Красная лапа с двух сторон, веточки прилипли. Катится вокруг Ball."""
    ico(m, (0, 0, 1.46), 1.42, lambda c, n: 'Snow2' if sin(31 * n[0] + 17 * n[1] + 23 * n[2]) > .72 else 'Snow', 1, .03, 3)
    F = Face(m, (0, 0, 1.45)); F.paw(-.05, -.05, 1.0, h=.16); F = Face(m, (0, 0, 1.45), (0, -1, 0)); F.paw(0, 0, 1.0, h=.16)
    n0 = len(m.t); m.lathe([(.34, 0), (.46, .1), (.46, .34), (.36, .4)], ['Cream'], sides=9); m.puff((0, 0, .72), (.46, .27, .58), ['Blue'], 9, low=-.75, n=4); m.puff((.42, 0, .62), (.17, .17, .32), ['Blue'], 7, (0, 38, 0), low=-.8, n=3); m.turn(n0, (10, 24, 0), (.55, .1, 2.62))
    tube(m, [(-1.1, .5, 2.2), (-1.33, .55, 2.7), (-1.32, .5, 3.05)], [.09, .07, .05], 'Log', 4); m.puff((-1.34, .52, 2.72), (.2, .1, .3), ['Leaf'], 6, (0, -40, 0), low=-.6, n=2)
    m.on(0, 'Ball')

def fur(m, rows, col, sides, k=(1, 1), at=(0, 0, 0), node='Body'):
    """Ярусы шерсти юбками с зубчатым низом, как у йети. rows: (радиус низа, z низа, радиус верха, z верха)."""
    n0 = len(m.t)
    for i, (r, z, r2, z2) in enumerate(rows): m.turned([(r, z, r * .07, -r * .09), (r * .98, z + (z2 - z) * .4), (r2, z2)], col if callable(col) else [col[(i) % len(col)]] * 2, sides, spin=.5 * (i % 2))
    for t in m.t[n0:]: t[1] = t[1] * A(k[0], k[1], 1) + A(*at)
    m.on(n0, node)

@K.prop(nodes={'Top': (0, 0, 2.3)})
def decor_drum(m):
    """Барабан кверху пузом: на шкуре спящая морда, сзади уши, из-под бочки лапы. Top прогибается под прыгуном."""
    R = 4.5; n = 24; m.turned([(3.7, .35), (R - .1, .95), (R - .1, 1.5), (4.15, 2.0)], lambda i, j, p, v: ('Red2' if i == 0 else ('Red', 'Blue')[j // 2 % 2]) if i < 2 else 'Red', n)
    m.turned([(4.25, 1.72), (4.6, 1.78), (4.62, 2.2), (4.25, 2.36), (4.0, 2.2)], lambda i, j, p, v: 'Gold' if i != 3 else 'Gold2', n); m.turned([(4.35, .72), (4.62, .76), (4.62, 1.0), (4.35, 1.04)], ['Gold2', 'Gold'], 16)
    P = [A(*ringp(4.5, 2 * pi * i / 24, (1.72, 1.04)[i % 2])) for i in range(24)]; [m.cyl(p, q, .1, .1, 'Rope', 3) for p, q in zip(P, P[1:] + P[:1])]
    feet(m, [(s * 2.3, -3.5, s * 14) for s in (1, -1)] + [(s * 3.1, 2.7, s * 130) for s in (1, -1)], (1.05, 1.4, .95), 'Log2', 'Cream')
    for s in (1, -1): ear(m, (s * 2.75, 3.35, 1.9), (1.25, .62, 1.75), (0, s * 18, s * -12), 'Log2', 'Pink')
    n0 = len(m.t); m.turned([(4.12, 2.26), (3.2, 2.4), (1.6, 2.48), (0, 2.5)], ['Cream'], 20); m.on(n0, 'Top')
    F = Face(m, (0, 0, 2.4), (0, 0, -1), (0, 1, 0), 'Top'); F.eye(1.75, .55, .78, '^'); F.eye(-1.75, .55, .78, '^'); F.dot(0, -.35, .62, .44, 'Dark', .3); F.cat(0, -.75, .95, .13); F.blush(2.75, -.6, .55); [F.line([(L * 2.0, 2.0), (L * 1.5, 2.25), (L * .95, 2.2)], .15, 'Log2') for L in (1, -1)]

@K.prop(nodes={'Tongue': (0, .2, 5.3)})
def decor_slide(m):
    """Йетёнок распахнул пасть до самого неба и показал язык из ягодного льда: по языку едут. Сзади снежные ступени на макушку."""
    white = lambda i, j, p, v: 'Snow2' if i == 0 else 'Snow'
    fur(m, [(4.75, .3, 4.3, 2.9), (4.75, 2.2, 3.5, 5.3)], white, 16, (1.02, .86), (0, 2.6, 0)); m.lathe([(4.6, 0), (4.5, 1.2)], ['Snow2'], (0, 2.6, 0), sides=10); [m.puff((s * 4.3, .9, 2.9), (.85, 1.15, 2.1), ['Snow'], 8, (24, s * -8, 0), low=-.9, n=4) for s in (1, -1)]
    m.lathe([(3.6, 5.1), (3.5, 5.45), (3.1, 5.6), (0, 5.6)], ['Snow'], (0, 2.6, 0), sides=13)
    # пасть: тёмный мешок под площадкой, нижняя губа и клыки
    m.puff((0, -.3, 4.25), (2.9, 1.25, 1.35), ['Night'], 11, low=-.95, n=5); m.puff((0, -.75, 2.7), (3.0, 1.0, .75), ['Snow3'], 10, low=-.9, n=3); m.puff((0, .1, 5.3), (1.9, .75, .42), ['Snow'], 10, low=0, n=2)
    for s in (1, -1):
        cone(m, (s * 2.15, -1.55, 3.45), (s * 2.25, -1.75, 4.75), .42, 'Cream', 6)
        m.puff((s * 2.75, -.1, 5.6), (1.5, 1.35, 1.55), ['Snow'], 11, low=-.8, n=5); F = Face(m, (s * 2.75, -1, 5.9), (0, 1, -.22)); F.dot(0, 0, 1.0, 1.05, 'Cream', .3, 11); F.eye(-s * .22, .02, .56)
        m.puff((s * 4.0, .6, 6.1), (.42, .42, 1.2), ['Gold2', 'Gold'], 7, (0, s * 38, 0), low=-.5, n=3, border=(2,))
        feet(m, [(s * 3.35, -1.6, s * 10)], (1.25, 1.7, 1.1), 'Snow', 'Ice2'); m.ball((s * 3.5, -1.05, 4.4), (.6, .35, .42), 'Pink')
    for i in range(5): m.box((0, 8.0 - .82 * i, .5 + .5 * i), (3.4, .95, 1.0 + 1.0 * i), 'Snow2', bevel=.12); m.box((0, 7.95 - .82 * i, 1.03 + 1.0 * i), (3.0, .8, .18), ('Log2', 'Log')[i % 2], bevel=0)
    n0 = len(m.t); U = np.linspace(0, 1, 12); P = [(.2 - 8.5 * u, .42 + 5.0 * (1 - u) ** 1.75 + (.75 * ((u - .8) / .2) ** 2 if u > .8 else 0)) for u in U]; W = lambda u: 1.75 * (1 if u < .84 else max(.3, 1 - ((u - .84) / .16) ** 2 * .62)); S = [(-1, .5), (-.72, .3), (-.1, 0), (.1, 0), (.72, .3), (1, .5)]
    top = [[A(x * W(u), y, z + h) for x, h in S] for u, (y, z) in zip(U, P)]; bot = [[A(x * W(u) * .86, y, z - .42) for x, h in S] for u, (y, z) in zip(U, P)]
    m.net(top, lambda i, j, c, v: 'Red2' if j == 2 else 'Pink2' if j == 3 and i in (3, 4, 6) else 'Pink', 'round'); m.net([r[::-1] for r in bot], 'Red', 'roundb'); [m.net([[t[j], b[j]][::1 if j else -1] for t, b in zip(top, bot)], 'Red', 'rounds%d' % j) for j in (0, -1)]; m.net([bot[-1][::-1], top[-1][::-1]], 'Red', 'rounde'); m.on(n0, 'Tongue')
    m.puff((0, -3.3, 0), (1.4, 1.5, 1.8), ['Snow'], 8, low=0, n=2, wob=.08); m.puff((0, -6.2, 0), (2.3, 1.6, .5), ['Snow'], 9, low=0, n=2, wob=.08)

@K.prop(nodes={'Head': (0, -4.4, 2.6)})
def decor_tunnel(m):
    """Чулок-кукла: отворот это пасть, над ним разные пуговицы вместо глаз, язык ковриком. Сзади пятка с заплаткой и убежавшая нитка."""
    n = 14; sec = lambda y, r, k=1.0, dz=0.0: [A(r * cos(pi * (1.13 - 1.26 * j / n)), y, dz + 2.35 + r * k * sin(pi * (1.13 - 1.26 * j / n))) for j in range(n + 1)]
    Y = np.linspace(-4.6, 6.3, 13); R = [2.55 + (.13 if i % 2 else 0) - .35 * max(0, (y - 3.6) / 2.7) ** 2 for i, y in enumerate(Y)]; G = [sec(y, r) for y, r in zip(Y, R)]; I = [sec(y, r - .22) for y, r in zip(Y[::2], R[::2])]
    m.net([r[::-1] for r in G], lambda i, j, c, v: ('Teal', 'Cream')[i // 2 % 2] if i < 10 else 'Red', 'round'); m.net(I, lambda i, j, c, v: 'Night' if i in (2, 3) else 'Red2', 'roundi'); m.net([I[-1][::-1], G[-1][::-1]], 'Red2', 'e')
    for y in (.1, 6.2): q = sec(y, 2.72 if y < 1 else 2.42); [m.cyl(a, b, .2, .2, 'Log2', 5, group='round') for a, b in zip(q[::2], q[2::2])]
    m.puff((0, 4.2, 4.3), (1.7, 1.5, 1.0), ['Gold'], 10, low=-.5, n=3); F = Face(m, (0, 3.6, 5), (0, .2, -1), (0, 1, 0)); [F.line([(x, .75 - .1 * abs(x)), (x, .35 - .1 * abs(x))], .08, 'Dark') for x in (-1.1, -.55, 0, .55, 1.1)]
    ico(m, (2.35, 5.75, .62), .62, lambda c, n: 'Red' if int(abs(n[0] + n[2]) * 5) % 2 else 'Red2', 1); tube(m, [(1.9, 5.4, .2), (1.4, 5.9, .1), (.6, 5.6, .1), (.5, 6.35, .1)], .1, 'Red', 4)
    n0 = len(m.t); rib = lambda g, d: [p + unit(p - A(0, p[1], 2.35)) * d * (1 if j % 2 else -1) for j, p in enumerate(g)]; C = [rib(sec(y, r), .1) for y, r in ((-4.5, 2.5), (-4.75, 2.88), (-5.0, 3.0), (-5.9, 2.95), (-6.15, 2.7), (-6.05, 2.25), (-4.5, 2.2))]
    m.net(C, lambda i, j, c, v: 'Night' if i == 5 else 'Red2' if i in (0, 4) else 'Red', 'hard')
    for s, r, z, c in ((1, 1.12, 5.75, 'Gold'), (-1, .86, 5.6, 'Blue')):
        o = A(s * 1.3, -5.55, z); d = unit(A(s * .1, -1, .55)); m.cyl(o - d * .15, o + d * .2, r, r, c, 12, bevel=.06); m.cyl(o + d * .12, o + d * .24, r * .72, r * .72, 'Night', 10); q = Face(m, o, -d); [q.line([(-r * .3 * t, -r * .3), (r * .3 * t, r * .3)], .09, 'Snow') for t in (1, -1)]
    m.on(n0, 'Head'); tongue = [[A(x * w, y, z) for x in (-1, -.08, .08, 1)] for y, z, w in ((-3.2, .1, 1.5), (-4.6, .12, 1.5), (-5.7, .14, 1.4), (-6.3, .12, 1.05), (-6.55, .07, .5))]; m.net(tongue, lambda i, j, p, v: 'Red' if j == 1 and i < 3 else 'Pink', 'round_t')

@K.prop(nodes={'Lid': (0, 2.35, 2.55)})
def decor_box(m):
    """Подарок, который подглядывает: крышка сдвинута, в щели светятся глаза, на борт легли лапки. Lid откидывается назад."""
    W = 2.5; H = 2.55
    for s in (1, -1): m.box((s * (W - .15), 0, H / 2), (.3, 2 * W, H), 'Vio', bevel=.06); m.box((0, s * (W - .15), H / 2), (2 * W, .3, H), 'Vio', bevel=.06); m.box((s * W, 0, H / 2), (.16, 1.05, H), 'Gold', bevel=0); m.box((0, s * W, H / 2), (1.05, .16, H), 'Gold', bevel=0)
    m.box((0, 0, .1), (4.6, 4.6, .2), 'Vio2', bevel=0); m.box((0, 1.2, 1.35), (4.3, .1, 2.3), 'Night', bevel=0)
    for s in (1, -1): F = Face(m, (s * .8, 0, 2.2)); m.puff((s * .82, .95, 2.45), (.5, .3, .62), ['Glow'], 9, low=-.95, n=4); m.puff((s * .82, .68, 2.45), (.17, .12, .42), ['Night'], 7, low=-.95, n=3); m.puff((s * 1.55, -W - .05, H - .05), (.46, .34, .32), ['Teal'], 8, low=-.95, n=3); [m.ball((s * 1.55 + q * .27, -W - .3, H - .2), (.14, .12, .2), 'Cream') for q in (-1, 0, 1)]
    n0 = len(m.t); m.box((0, 0, .38), (5.5, 5.5, .76), 'Vio', bevel=.1); m.box((0, 0, .39), (5.6, 1.1, .82), 'Gold', bevel=0); m.box((0, 0, .4), (1.1, 5.6, .84), 'Gold', bevel=0); bow(m, (0, 0, .75), 1.15, 'Gold', 'Gold2'); m.turn(n0, (-19, 0, 5), (0, .1, 3.42)); m.on(n0, 'Lid')

@K.prop(nodes={'Post': (0, 0, .5), 'Hat': (0, 0, 7.1)})
def decor_post(m):
    """Мохнатый столб, которому чешут бока: жмурится от счастья. Посередине протёртая плешь в канате. Post гнётся от снега, Hat подскакивает."""
    m.lathe([(1.5, 0), (1.5, .35), (1.2, .55), (0, .55)], ['Log', 'Log2'], sides=10); n0 = len(m.t); c = lambda i, j, p, v: 'Blue' if i == 0 else 'Ice2'
    for z in (.45, 1.25): fur(m, [(1.22, z, .86, z + 1.35)], c, 12)
    for i in range(3): m.cyl((0, 0, 2.55 + .42 * i), (0, 0, 2.95 + .42 * i), .98, .98, ('Rope', 'Straw')[i % 2], 10, bevel=.12, group='round')
    for z in (3.75, 4.5): fur(m, [(1.28, z, .9, z + 1.35)], c, 12)
    m.puff((0, 0, 6.2), (1.32, 1.25, 1.6), ['Ice2'], 13, low=-.75, n=5); F = Face(m, (0, 0, 6.2)); F.dot(0, -.1, 1.05, .85, 'Cream', .22, 12); F.eye(.52, .22, .3, '^'); F.eye(-.52, .22, .3, '^'); F.dot(0, -.06, .2, .15, 'Night', .16, 7); F.cat(0, -.26, .36, .065); F.blush(.8, -.28, .2)
    for s in (1, -1): m.puff((s * 1.08, -.05, 6.1), (.42, .32, .9), ['Blue'], 7, (0, s * 160, 0), low=-.6, n=3)
    m.on(n0, 'Post'); n0 = len(m.t); cap(m, (0, 0, 7.05), 1.16, 1.75, ('Red', 'Cream', 'Red', 'Cream'), 'Cream', 'Gold', (0, 7, 0), 'Hat')
UP['decor_post'] = {'Hat': 'Post'}

TOES = ('Red', 'Clay', 'Gold', 'Leaf', 'Teal', 'Ice2', 'Vio', 'Pink')
@K.prop(nodes={f'Key{i + 1}': (-4.95 + 1.18 * i, 2.0, .3) for i in range(8)})
def decor_piano(m):
    """Длинный кот, у которого спина из клавиш: голова справа, хвост слева, восемь цветных клавиш с подушечками. Key1–Key8 слева направо для того, кто стоит спереди, ось у задней кромки."""
    n0 = len(m.t); rnd = lambda x0, x1, y0, y1, c, z0, z1, k: m._rings([[A(x, y, z) for x, y in ((x1 - i, y0 + c), (x1 - i, y1 - c), (x1 - c, y1 - i), (x0 + c, y1 - i), (x0 + i, y1 - c), (x0 + i, y0 + c), (x0 + c, y0 + i), (x1 - c, y0 + i))] for z, i in ((z0, 0), (z1 - .1, 0), (z1, .12))], k, 'Body', 'hard', False)
    rnd(-5.95, 4.3, -2.75, 2.85, .9, 0, .5, 'Night'); rnd(-5.7, 4.05, 2.0, 2.75, .3, .4, .78, 'Vio2')
    feet(m, [(x, -2.7, 0) for x in (-5.0, -3.9, 2.4, 3.5)], (.55, .5, .5), 'Vio2', None)
    m.puff((4.85, -.1, .1), (1.75, 2.1, 1.25), ['Vio'], 14, low=0, n=4)
    for s in (1, -1): n1 = len(m.t); m.puff((0, 0, 0), (.62, .4, 1.15), ['Vio'], 6, low=-.2, n=2); m.puff((0, -.2, .08), (.36, .26, .72), ['Pink'], 6, low=-.2, n=2); m.turn(n1, (-28, s * 12, 0), (4.85 + s * 1.0, .85, .85))
    F = Face(m, (4.85, -.9, 1.1), (0, .75, -1), (0, 1, .75)); F.eye(.72, .2, .42); F.eye(-.72, .2, .42); F.dot(0, -.2, .2, .15, 'Pink', .14, 6); F.cat(0, -.35, .36, .07); F.blush(1.15, -.35, .27)
    tube(m, [(-5.2, 2.6, .4), (-6.0, 2.5, .5), (-6.25, 1.6, .6), (-6.25, .4, .85), (-6.3, -.4, 1.35)], [.34, .34, .32, .3, .2], lambda i, j: 'Vio2' if i < 3 else 'Pink', 7, 'Pink', group='round')
    for i, c in enumerate(TOES):
        n0 = len(m.t); x = -4.95 + 1.18 * i; m.box((x, -.3, .58), (1.06, 4.4, .5), c, bevel=.12); m.puff((x, -2.45, .36), (.53, .42, .46), [c], 7, low=0, n=2); flat(m, 'Cream', PAW, (x, -1.7, .83), (0, 0, 1), .03, (0, 1, 0), .56); m.on(n0, f'Key{i + 1}')

@K.prop(nodes={'Head': (-1.2, -3.5, .9)})
def decor_nest(m):
    """Гнездо само свернулось калачиком и спит: толстый соломенный жгут, на конце ушастая голова, хвост под носом."""
    n = 26; P, R = [], []
    for i in range(n + 1): u = i / n; a = -pi * .62 - 2 * pi * .97 * u; r = 3.95 - .1 * u; P.append(ringp(r, a, .78 - .1 * u)); R.append(.86 * (1 - .75 * max(0, (u - .8) / .2) ** 1.5) * (1.04 if i % 2 else .96))
    rope(m, P, R, ('Straw', 'Gold2', 'Rope'), 3, 26, ends='Straw')
    m.puff((0, 0, 0), (3.6, 3.6, .7), lambda i, j, p, v: ('Straw', 'Rope', 'Gold')[(i * 2 + j) % 3], 14, low=0, n=3); rnd = np.random.default_rng(4)
    for i in range(16): a = 2 * pi * i / 16 + rnd.uniform(-.1, .1); r = rnd.uniform(4.2, 4.75) ; m.beam(ringp(3.7, a, 1.15), ringp(r, a + rnd.uniform(-.25, .25), rnd.uniform(1.1, 1.75)), .16, .12, ('Rope', 'Straw')[i % 2], bevel=0)
    n0 = len(m.t); m.puff((-1.25, -3.55, .95), (1.45, 1.2, 1.05), ['Straw'], 12, low=-.85, n=5)
    for s in (1, -1):
        for q in (0, 1): cone(m, (-1.25 + s * (.75 + .25 * q), -3.25, 1.5), (-1.25 + s * (1.25 + .45 * q), -2.95, 2.65 - .5 * q), .36 - .08 * q, ('Straw', 'Rope')[q], 5)
    F = Face(m, (-1.25, -3.6, 1.0), (0, 1, -.35)); F.eye(.66, .12, .34, 'z'); F.eye(-.66, .12, .34, 'z'); F.dot(0, -.15, .26, .19, 'Dark', .2, 7); F.blush(1.0, -.3, .24); m.on(n0, 'Head')

@K.prop
def decor_puff(m):
    """Зефирина, на которой уже сидели: ямочка сверху, подрумяненная корочка потекла, морда блаженная."""
    m.turned([(2.7, 0), (3.12, .5, .05), (3.16, 1.25, .05), (3.0, 2.0, .05), (2.5, 2.5)], lambda i, j, p, v: 'Cream' if i == 0 else 'Snow', 20)
    drip = [2.0, 1.55, 2.1, 1.7, 1.35, 1.9, 1.6, 2.1, 1.4, 1.75, 1.95, 2.2, 2.32, 2.2, 1.95, 1.65]; prof = [(3.24, None), (3.0, 2.4), (2.45, 2.8), (1.65, 2.9), (.85, 2.52), (0, 2.32)]
    m.net([[A(r * cos(t) * (.95 if z is None and 9 < j < 15 else 1), r * sin(t) * (.95 if z is None and 9 < j < 15 else 1), drip[(16 - j) % 16] if z is None else z) for j, t in enumerate(-2 * pi * j / 16 for j in range(16))] for r, z in prof], lambda i, j, p, v: 'Red' if i == 4 else 'Pink', 'round_c', loop=True)
    F = Face(m, (0, 0, 1.3), (0, 1, -.15)); F.eye(1.0, .02, .5, 'z'); F.eye(-1.0, .02, .5, 'z'); F.cat(0, -.2, .5, .1); F.blush(1.75, -.35, .4)
    for i in range(9): a = 2.4 * i + .4; r = 1.2 + .9 * (i % 2); m.box(ringp(r, a, 2.84 - .02 * r), (.5, .18, .16), ('Gold', 'Teal', 'Snow', 'Blue')[i % 4], (0, 0, 70 * i), bevel=0)

@K.prop
def decor_bowl(m):
    """Большая миска: кто-то не дождался и откусил край. Из похлёбки торчат рыбий хвост и косточка. Стоит на лапах."""
    n = 26; bite = lambda a: max(0, 1 - (abs((a - 2.1 + pi) % (2 * pi) - pi) / .42) ** 4); wav = lambda j: .13 * (j % 2)
    ring_ = lambda r, z, k=1.0: [A(r * cos(t), r * sin(t), z - (z - .75) * k * (.92 - wav(j)) * bite(t % (2 * pi))) for j, t in enumerate(-2 * pi * j / n for j in range(n))]
    m.net([ring_(2.0, .15, 0), ring_(2.75, .5, 0), ring_(3.0, 1.2), ring_(3.0, 1.45), ring_(3.12, 1.5), ring_(3.12, 1.82), ring_(2.7, 1.88), ring_(2.5, 1.1, 0)], lambda i, j, p, v: ('Blue2', 'Blue', 'Blue', 'Gold2', 'Gold', 'Gold', 'Blue2')[i], 'round', loop=True)
    m.puff((0, 0, 1.05), (2.62, 2.62, .5), lambda i, j, p, v: 'Clay' if (i * 3 + j) % 5 else 'Gold2', 14, low=0, n=3)
    F = Face(m, (0, 0, .95)); F.paw(0, -.02, .82, 'Red', .2)
    n0 = len(m.t); m.puff((0, 0, 0), (.55, .4, 1.5), ['Ice2'], 9, low=-.3, n=3); [m.puff((L * .5, 0, 1.5), (.42, .2, .8), ['Blue'], 7, (0, L * 38, 0), low=-.7, n=3) for L in (1, -1)]; m.turn(n0, (8, 16, 20), (.95, .55, 1.4))
    n0 = len(m.t); m.cyl((0, 0, -.6), (0, 0, 1.1), .24, .24, 'Cream', 7, group='round'); [m.ball((L * .27, 0, 1.25), .36, 'Cream') for L in (1, -1)]; m.turn(n0, (-14, -26, 10), (-1.0, .75, 1.5))
    for x, y, r, c in ((-.6, -1.2, .5, 'Red'), (.5, -1.35, .42, 'Dark'), (1.55, -.65, .5, 'Dark'), (-1.65, -.4, .42, 'Dark')): m.ball((x, y, 1.5), r, c)
    feet(m, [(s * 1.5, y, s * a) for s in (1, -1) for y, a in ((-1.7, 18), (1.5, 150))], (.62, .85, .5), 'Blue2', 'Cream')

@K.prop(nodes={'Duck': (2.2, 1.7, .45), 'Water': (0, 0, .42)})
def decor_pond(m):
    """Лужа по щиколотку, а утка всё равно надела спасательный круг. Утка изо льда, на дне две рыбы."""
    n = 26; w = lambda t: 1 + .045 * sin(3 * t + 1) + .03 * sin(5 * t); ring_ = lambda r, z, b=0: [A(r * w(t) * cos(t), r * w(t) * sin(t), z + b * (.5 + .5 * sin(7 * t))) for t in (-2 * pi * j / n for j in range(n))]
    m.net([ring_(6.25, 0), ring_(6.1, .45, .25), ring_(5.6, .7, .35), ring_(5.15, .6, .15), ring_(4.85, .1)], lambda i, j, p, v: 'Snow2' if i == 3 else 'Snow', 'round', loop=True); m.net([ring_(4.9, .1), ring_(3.2, .06), [A(0, 0, .05)] * n], lambda i, j, p, v: 'Ice2' if i == 0 else 'Blue', 'round_d', loop=True)
    for i, (a, r) in enumerate(((.4, .75), (1.9, .95), (2.35, .6), (3.6, .8), (4.45, .6), (5.5, .85))): m.stone(ringp(5.5 * w(a), a, .55), (r * 1.05, r * .85, r * 1.15), ('Stone', 'Stone2')[i % 2], i, 13, (0, 0, 50 * i), flat=-.5, top='Snow' if i % 2 else None)
    for x, y, a in ((-1.6, -1.0, 25), (1.2, .4, 160)): n0 = len(m.t); face(m, 'Blue2', [A(*p, 0) for p in ((-1.0, 0), (-.4, .42), (.5, .34), (.9, 0), (.5, -.34), (-.4, -.42))], A(0, 0, 1)); face(m, 'Blue2', [A(*p, 0) for p in ((.75, 0), (1.45, .5), (1.2, 0), (1.45, -.5))], A(0, 0, 1)); m.turn(n0, (0, 0, a), (x, y, .13))
    n0 = len(m.t); m.puff((0, 0, .4), (4.92, 4.92, .06), ['Ice'], 14, low=0, n=1); m.on(n0, 'Water')
    n0 = len(m.t); m.puff((0, 0, .75), (1.05, 1.4, .85), ['Ice'], 11, low=-.8, n=5); m.puff((0, 1.25, 1.2), (.5, .8, .4), ['Ice'], 8, (38, 0, 0), low=-.8, n=3); m.puff((0, -.75, 2.05), (.82, .8, .8), ['Ice'], 11, low=-.85, n=5)
    N = 14; G = [[A((1.28 + .4 * cos(b)) * cos(a), (1.5 + .4 * cos(b)) * sin(a), .85 + .4 * sin(b)) for b in (2 * pi * k / 6 for k in range(6))] for a in (2 * pi * i / N for i in range(N + 1))]; m.net(G, lambda i, j, p, v: ('Red', 'Snow')[i // 2 % 2], 'round_r', loop=True)
    m.puff((0, -1.5, 1.95), (.46, .5, .2), ['Gold'], 8, low=-.9, n=3); F = Face(m, (0, -.7, 2.25)); F.eye(.4, .02, .15); F.eye(-.4, .02, .15); F.blush(.56, -.24, .13); [m.puff((L * 1.0, .25, 1.35), (.22, .7, .4), ['Ice2'], 7, (15, 0, 0), low=-.8, n=3) for L in (1, -1)]
    m.turn(n0, (0, 0, 24), (2.2, 1.7, .05), 1.25); m.on(n0, 'Duck')

@K.prop(nodes={'Trunk': (0, -1.45, 3.7)})
def decor_shower(m):
    """Мамонтёнок-душ: сидит на каменном поддоне в купальной шапочке в горошек, хобот поднят лейкой."""
    m.cyl((0, 0, 0), (0, 0, .4), 3.1, 2.95, 'Stone', 12, bevel=.12); [m.box((x, -2.3, .42), (.22, .7, .06), 'Stone2', bevel=0) for x in (-.5, 0, .5)]
    m.puff((0, .65, 1.9), (2.0, 1.85, 2.1), lambda i, j, p, v: 'Blue' if i == 0 else 'Ice2', 14, low=-.8, n=6); F = Face(m, (0, 0, 1.6)); F.dot(0, 0, 1.05, 1.0, 'Ice', .15, 11)
    for s in (1, -1):
        m.puff((s * 1.45, -1.05, .4), (.85, 1.15, .75), ['Ice2'], 9, (0, 0, s * 16), low=-.2, n=3); [m.ball((s * 1.45 + s * .32 + q * .42, -2.05 + .12 * abs(q), .62), (.22, .18, .24), 'Cream') for q in (-.6, .6)]
        m.puff((s * 1.75, -.35, 2.2), (.5, .55, 1.15), ['Ice2'], 8, (30, s * -28, 0), low=-.9, n=4)
        n0 = len(m.t); m.puff((0, 0, 0), (1.25, .34, 1.45), ['Ice2'], 10, low=-.95, n=4); m.puff((0, -.16, -.05), (.85, .28, 1.05), ['Pink'], 9, low=-.95, n=3); m.turn(n0, (0, s * 18, s * -24), (s * 2.0, .35, 3.75))
        tube(m, [(s * .62, -1.35, 3.1), (s * .85, -2.1, 2.75), (s * .8, -2.65, 3.1)], [.27, .22, .08], 'Cream', 6, None, group='round')
    m.puff((0, -.1, 3.95), (1.7, 1.6, 1.55), ['Ice2'], 14, low=-.8, n=6)
    m.turned([(1.78, 4.3, .1), (1.86, 4.52, .1), (1.62, 4.62)], ['Red', 'Red'], 18, 'round_f'); m.puff((0, 0, 4.55), (1.72, 1.7, 1.45), ['Pink2'], 14, low=0, n=4); [t.__setitem__(1, t[1] + A(0, -.05, 0)) for t in m.t[-1:]]
    F = Face(m, (0, 0, 4.6)); [F.dot(u, v, .24, None, 'Pink', .06, 7) for u, v in ((-1.05, .35), (-.35, .7), (.45, .45), (1.15, .6), (0, 1.2))]; F = Face(m, (0, 0, 5.4), (0, -1, 0)); [F.dot(u, v, .24, None, 'Pink', .06, 7) for u, v in ((-.9, -.3), (0, -.45), (.9, -.3))]
    F = Face(m, (0, 0, 3.85)); F.eye(.85, .1, .3); F.eye(-.85, .1, .3); F.blush(1.22, -.3, .22)
    n0 = len(m.t); P = [(0, -1.2, 3.5), (0, -1.9, 3.3), (0, -2.15, 4.0), (0, -1.9, 4.9), (0, -1.65, 5.7), (0, -1.95, 6.35), (0, -2.45, 6.25)]; tube(m, P, [.62, .55, .48, .42, .38, .38, .52], lambda i, j: 'Ice2' if i % 2 else 'Blue' if i < 5 else 'Ice2', 8, 'Night', group='round'); [cone(m, (x, -2.92, z), (x, -2.9, z + .55), .15, 'GlowIce', 5) for x, z in ((0, 5.3), (.34, 4.85), (-.32, 4.6), (.05, 4.0))]; m.on(n0, 'Trunk')

@K.prop(nodes={'Whisker1': (-.35, -2.75, 3.95), 'Whisker2': (.35, -2.75, 3.95)})
def decor_stove(m):
    """Печка-дедушка: топка это рот, над ней пышные усы, на трубу нанизаны бублики. Whisker1 и Whisker2 дёргают за кончик."""
    m.lathe([(2.95, 0), (3.0, .5), (2.75, .7)], ['Stone2', 'Stone'], sides=14); m.turned([(2.55, .6), (2.8, 1.6), (2.75, 2.9), (2.75, 3.3), (2.5, 4.6), (1.75, 5.55), (.9, 5.9)], lambda i, j, p, v: ('Red', 'Cream')[j % 2] if i == 2 else 'Red' if i == 5 else 'Cream', 16)
    P = [A(1.15 * x, -2.8, 1.0) for x in (-1, 1)]; arc = [A(1.15 * cos(pi - pi * i / 8), -2.82, 1.95 + 1.15 * sin(pi - pi * i / 8)) for i in range(9)]; Q = [P[0]] + arc + [P[1]]; face(m, 'Night', Q, A(0, -1, 0)); c = A(0, -2.82, 1.75)
    face(m, 'GlowFire', [c + (q - c) * A(.8, 1, .8) + A(0, -.04, -.1) for q in Q], A(0, -1, 0)); m.box((0, -2.6, .85), (3.0, .9, .35), 'Stone', bevel=.08)
    for i in range(9): a = pi - pi * (i + .5) / 9; m.box((1.32 * cos(a), -2.72, 1.95 + 1.32 * sin(a)), (.36, .5, .44), ('Clay', 'Red2')[i % 2], (0, -math.degrees(a), 0), bevel=0)
    for s in (1, -1): m.box((s * 1.32, -2.72, 1.45), (.36, .5, .9), 'Clay', bevel=0); log(m, (s * .55, -2.9, 1.15), (-s * .5, -2.85, 1.5), .15, 'Dark', 0, sides=5)
    F = Face(m, (0, 0, 4.45)); F.eye(.8, .1, .3); F.eye(-.8, .1, .3); F.dot(0, -.2, .42, .36, 'Clay', .45); F.blush(1.4, -.35, .28); [F.line([(s * .35, .78), (s * .85, .95), (s * 1.3, .72)], .17, 'Snow') for s in (1, -1)]
    for s in (1, -1):
        n0 = len(m.t); tube(m, [(s * .1, -2.95, 3.85), (s * .8, -3.12, 3.8), (s * 1.55, -2.95, 3.5), (s * 2.25, -2.6, 3.55), (s * 2.6, -2.35, 4.05), (s * 2.35, -2.35, 4.35)], [.26, .42, .4, .3, .2, .06], 'Snow', 8, 'Snow', group='round'); m.on(n0, 'Whisker1' if s < 0 else 'Whisker2')
    tube(m, [(0, .3, 5.6), (0, .3, 6.9), (.15, .3, 8.0)], [.62, .56, .6], 'Stone2', 9, 'Night'); m.lathe([(0, .1), (.95, .1), (.3, .62), (0, .7)], ['Stone', 'Red'], (.15, .3, 8.2), sides=9); [m.beam((.15 + .4 * x, .3, 7.9), (.15 + .4 * x, .3, 8.4), .1, .1, 'Stone2', up=(0, 1, 0), bevel=0) for x in (1, -1)]
    for i, (z, r, t) in enumerate(((6.1, .98, 6), (6.65, .88, -9), (7.2, .92, 12))):
        n0 = len(m.t); G = [[A((r + .3 * cos(b)) * cos(a), (r + .3 * cos(b)) * sin(a), .3 * sin(b)) for b in (2 * pi * k / 6 for k in range(6))] for a in (2 * pi * q / 11 for q in range(12))]; m.net(G, lambda i, j, p, v: 'Clay' if v[2] < -.3 else 'Gold2' if v[2] < .6 else 'Straw', 'round', loop=True); m.turn(n0, (t, t * .5, 0), (0, .3, z))

@K.prop(nodes={'Lamp': (0, -.2, 10.2)})
def decor_lantern(m):
    """Фонарь-кот: гнутый столб с хвостом-крючком, на нём качается светящаяся морда с ушами на крыше."""
    tube(m, [(0, .75, 0), (0, .85, 2.6), (0, .7, 5.0), (0, .95, 7.4), (0, 1.0, 9.4), (0, .55, 10.7), (0, -.25, 11.1), (0, -.75, 10.75), (0, -.6, 10.35)], [.5, .44, .42, .38, .36, .32, .28, .22, .1], lambda i, j: 'Log2' if i < 5 else 'Red', 8, 'Red', group='round')
    for z in (1.9, 5.2): hoop(m, (0, .8, z), (0, 0, 1), .58, .5, 'Red', 9)
    drift(m, (0, .55, 0), (1.45, 1.0, .9), 4); drift(m, (0, .35, 11.3), (.36, .62, .3), 2, 7); m.stone((-.95, -.35, .25), (.55, .5, .5), 'Stone', 5, 12, flat=-.4)
    n0 = len(m.t); hoop(m, (0, -.2, 10.1), (1, 0, 0), .26, .14, 'Gold', 8); m.lathe([(.25, 9.95), (1.35, 9.15), (1.42, 8.95), (1.1, 8.85)], ['Blue', 'Gold', 'Gold2'], (0, -.2, 0), sides=10); m.lathe([(1.12, 6.75), (1.3, 6.6), (1.1, 6.25), (.3, 6.0), (0, 5.95)][::-1], ['Gold2', 'Blue', 'Gold', 'Gold'], (0, -.2, 0), sides=10)
    m.lathe([(1.02, 6.7), (1.24, 7.3), (1.24, 8.3), (1.08, 8.9)], ['Glow'], (0, -.2, 0), sides=10)
    for i in range(5): a = 2 * pi * (i + .75) / 5; m.beam((1.2 * cos(a), -.2 + 1.2 * sin(a), 6.7), (1.2 * cos(a), -.2 + 1.2 * sin(a), 8.9), .16, .16, 'Blue2', up=(cos(a), sin(a), 0), bevel=0) if sin(a) > -.5 else None
    for s in (1, -1): cone(m, (s * .75, -.25, 9.3), (s * 1.05, -.3, 10.25), .46, 'Blue', 5)
    F = Face(m, (0, -.4, 7.85)); F.eye(.5, .12, .26, color='Blue2'); F.eye(-.5, .12, .26, color='Blue2'); F.dot(0, -.12, .15, .11, 'Red', .1, 6); F.cat(0, -.25, .3, .06, 'Blue2'); [F.line([(s * .8, -.2 - .16 * q), (s * 1.25, -.1 - .26 * q)], .035, 'Blue2', 3) for s in (1, -1) for q in (0, 1)]; m.on(n0, 'Lamp')

def lick(m, at, h, r, sway, color, node, sides=8, n=7, turn=0.0, bend=.5):
    """Пухлый язык пламени."""
    o = A(*at); s = A(*sway, 0); G = []
    for i in range(n + 1):
        t = i / n; w = r * ((.72 + .28 * sin(pi / 2 * min(1, t / .28))) if t < .28 else max(0, 1 - ((t - .28) / .72) ** 1.35) ** 1.05); c = o + A(0, 0, h * t) + s * (t ** 2 - bend * sin(pi * min(1, t / .75)))
        G.append([c] if i == n else [c + A(cos(a), sin(a), 0) * w for a in (2 * pi * j / sides + turn for j in range(sides))])
    m.loft(G, [color], [{node: 1.0}] * (n + 1), 'round_fire', mirror=False)
@K.prop(nodes={'Flame': (0, 0, .6)})
def decor_fire(m):
    """Костёр сам жарит себе зефир: пухлый огонёк с довольной мордой, к нему наклонена палочка с зефирками."""
    for i in range(10): a = 2 * pi * i / 10; m.stone(ringp(3.75, a, .4), (.95, .8, .8), ('Stone', 'Stone2')[i % 2], i + 2, 12, rot=(0, 0, math.degrees(a)), flat=-.5, top='Snow' if i % 3 == 0 else None, topn=.6)
    m.cyl((0, 0, 0), (0, 0, .25), 3.3, 3.1, 'Dark', 10)
    for i in range(6): a = 2 * pi * (i + .25) / 6; d = A(cos(a), sin(a), 0); log(m, d * 2.9 + A(0, 0, .45), d * .5 + A(0, 0, 1.7), .5, ('Log', 'Log2')[i % 2], 0, sides=7)
    n0 = len(m.t); lick(m, (0, .15, .8), 6.7, 1.85, (.9, .2), 'GlowFire', 'Flame', 10, 9)
    for i, (a, r, h, w, c) in enumerate(((.15, 1.75, 4.0, .85, 'Red'), (.95, 1.85, 2.9, .85, 'Glow'), (1.75, 1.75, 4.5, .85, 'Red'), (2.4, 1.8, 3.0, .8, 'Glow'), (3.1, 1.75, 4.2, .85, 'Red'), (3.85, 1.95, 2.3, .65, 'Red'), (5.55, 1.95, 2.5, .65, 'Red'))): lick(m, (r * cos(a), r * sin(a) + .1, .8), h, w, (.8 * cos(a + .5), .8 * sin(a + .5)), c, 'Flame', 7, 6, i)
    lick(m, (0, -.8, .8), 4.0, 1.7, (.35, .1), 'Glow', 'Flame', 10, 8)
    F = Face(m, (0, -1, 2.45), node='Flame'); F.eye(.62, .1, .34); F.eye(-.62, .1, .34); F.smile(0, -.38, .4, .26, .1); F.blush(1.05, -.32, .24, 'Red'); m.on(n0, 'Flame')
    tube(m, [(4.1, -2.0, .1), (2.6, -2.35, 1.7), (1.5, -2.4, 2.9)], [.13, .12, .1], 'Log', 5); d = unit(A(-1.1, -.05, 1.2))
    for i, q in enumerate((.1, .75)): p = A(2.3, -2.36, 2.0) + d * q; m.cyl(p, p + d * .55, .42, .42, ('Snow', 'Pink2')[i], 9, bevel=.1, group='round')

@K.prop(nodes={'Snow1': (0, 0, 9.6), 'Snow2': (0, 0, 6.6), 'Snow3': (0, 0, 3.6)})
def decor_fir(m):
    """Ёлка-недотрога: из-под снежной чёлки смотрят глаза, внизу две босые лапы. Snow1–Snow3 сверху вниз, снег падает, если тряхнуть."""
    m.cyl((0, 0, 0), (0, 0, 2.4), .85, .7, 'Log', 8); feet(m, [(s * .95, -.7, s * 14) for s in (1, -1)], (.85, 1.25, .75), 'Log2', 'End')
    T = ((3.05, 1.7, 4.6), (2.65, 4.4, 4.2), (2.05, 7.0, 3.9), (1.35, 9.4, 3.2))
    for k, (r, z, h) in enumerate(T): m.turned([(r * .6, z + .25), (r, z, r * .1, -.32), (r * .62, z + h * .42, r * .05), (0 if k == 3 else r * .2, z + h)], lambda i, j, p, v: 'Teal' if i == 0 else 'Pine', 14, spin=.5 * (k % 2))
    for q, (k, a, b) in enumerate(((3, .74, 1.0), (1, .7, .62), (0, .72, .5))):
        r, z, h = T[k]; n0 = len(m.t); f = lambda u: (r + (r * .62 - r) * u / .42 if u < .42 else r * .62 + ((0 if k == 3 else r * .2) - r * .62) * (u - .42) / .58, z + h * u); lo, mid = (.2, .5) if k == 3 else (.12, .36); r0, z0 = f(lo); r1, z1 = f(mid); r2, z2 = f(1.0 if k == 3 else .62)
        m.turned([(r0 + .02, z0 - .12, .12, -.3), (r0 + .34, z0 + .12, .16, -.22), (r1 + .3, z1 + .16, .08), (r2 * (0 if k == 3 else 1) + (0 if k == 3 else .05), z2 + (.35 if k == 3 else .1))], lambda i, j, p, v: 'Snow2' if i == 0 else 'Snow', 14, 'round_s', spin=.5 * (k % 2)); m.on(n0, f'Snow{q + 1}')
    F = Face(m, (0, 0, 7.5)); [F.dot(s * .62, 0, .5, .56, 'Snow', .3, 10) for s in (1, -1)]; [F.eye(s * .56, -.04, .27) for s in (1, -1)]; F.dot(0, -.5, .3, .24, 'Red', .4, 8)

# ================================================================ 17–24
@K.prop(nodes={'Hat': (.35, .6, 3.0)})
def decor_drift(m):
    """Кто-то нырнул в сугроб и думает, что его не видно: спереди глаза и лапы, сзади хвост, сверху лыжная шапка. Hat подскакивает."""
    c = lambda i, j, p, v: 'Snow2' if (i * 3 + j) % 7 == 0 else 'Snow'
    m.puff((0, .3, 0), (4.6, 4.4, 3.15), c, 16, low=0, n=5, wob=.05, seed=3); m.puff((-3.2, -2.2, 0), (1.7, 1.6, 1.3), ['Snow'], 9, low=0, n=3); m.puff((3.4, -1.6, 0), (1.45, 1.6, 1.6), ['Snow'], 9, low=0, n=3); m.puff((2.6, 3.1, 0), (2.0, 1.6, 1.5), ['Snow'], 9, low=0, n=3)
    m.puff((0, -3.0, 1.35), (1.75, 1.15, 1.4), ['Night'], 12, low=-.95, n=4); m.puff((0, -3.2, 1.25), (1.5, 1.45, 1.25), ['Teal'], 12, low=-.95, n=5); [m.puff((s * .95, -3.3, 2.15), (.42, .3, .5), ['Teal'], 7, (0, s * 25, 0), low=-.3, n=2) for s in (1, -1)]
    F = Face(m, (0, -3.6, 1.3), (0, 1, -.3)); F.dot(0, .08, 1.12, .78, 'Cream', .16, 13); F.eye(.55, .2, .32); F.eye(-.55, .2, .32); F.dot(0, -.08, .2, .15, 'Night', .16, 7); F.blush(.88, -.2, .2)
    for s in (1, -1): m.puff((s * 1.75, -4.0, .35), (.7, .75, .55), ['Teal'], 9, low=-.5, n=3); [m.ball((s * 1.75 + q * .36, -4.68 + abs(q) * .12, .32), (.16, .16, .2), 'Cream') for q in (-1, 0, 1)]
    tube(m, [(-.8, 3.9, 1.0), (-1.0, 4.4, 1.9), (-.5, 4.5, 2.9), (.15, 4.35, 3.3)], [.55, .6, .55, .28], lambda i, j: 'Teal' if i < 2 else 'Cream', 8, 'Cream', group='round')
    n0 = len(m.t); cap(m, (.35, .4, 2.75), 1.55, 2.1, ('Red', 'Gold', 'Red', 'Gold'), 'Cream', 'Snow', (10, 13, 0), 'Hat', 14)

@K.prop
def decor_fence(m):
    """Забор из двух друзей: столбики держат жерди, один бодрый, другой уже спит. Посередине красная лапа с двух сторон."""
    for s, c, c2, e in ((1, 'Ice2', 'Blue', 'o'), (-1, 'Gold', 'Gold2', 'z')):
        x = s * 3.95; m.puff((x, .1, 0), (1.08, 1.35, .75), ['Snow'], 9, low=0, n=2); m.puff((x, 0, 1.35), (.86, .8, 1.65), [c], 11, low=-.8, n=5)
        for q in (1, -1): m.puff((x + q * .52, .05, 2.7), (.3, .22, .48), [c2], 7, (0, q * 22, 0), low=-.4, n=2)
        F = Face(m, (x, 0, 1.95)); [F.eye(q * .36, .1, .2, e) for q in (1, -1)]; F.dot(0, -.1, .13, .1, 'Night', .1, 6); F.blush(.58, -.17, .14)
        m.puff((x - s * .7, -.62, 1.15), (.5, .3, .28), [c2], 7, low=-.9, n=2)
    for z, w in ((.95, .16), (2.05, -.14)): tube(m, [(x, 0, z + w * sin(x * 1.3)) for x in np.linspace(-3.5, 3.5, 7)], .3, 'Log2', 6, 'End', group='round')
    for x, w in ((-2.1, .7), (2.0, .6)): m.puff((x, 0, 2.28 - .14 * sin(x * 1.3)), (w, .34, .26), ['Snow'], 8, low=0, n=2)
    m.cyl((0, -.5, 1.62), (0, .5, 1.62), 1.42, 1.42, 'Cream', 14, bevel=.12); [Face(m, (0, 0, 1.6), (0, d, 0)).paw(0, -.02, 1.12, 'Red', .24, 9) for d in (1, -1)]; m.puff((0, 0, 2.85), (.8, .55, .3), ['Snow'], 8, low=0, n=2)
def slab(m, w, d, z, c, side=None, k=.3, bone='Body', y=0.0):
    """Тонкая плита со скошенными углами. w, d полуразмеры."""
    P = [A(x, y + v, 0) for x, v in ((w, -d + k), (w, d - k), (w - k, d), (-w + k, d), (-w, d - k), (-w, -d + k), (-w + k, -d), (w - k, -d))]; U = A(0, 0, z); face(m, c, [p + U for p in P], A(0, 0, 1), node_ := 'hard', bone); [face(m, side or c, [a, b, b + U, a + U], a + b - A(0, 2 * y, 0), 'hard', bone) for a, b in zip(P, P[1:] + P[:1])]
def print_(m, c, at, k, a, z=(0, 0, 1), bone='Body'):
    t = Rt(a); flat(m, c, PAW, at, z, .02, (-sin(t), cos(t), 0), k)

@K.prop
def decor_carpet(m):
    """Ковёр для торжественного выхода. Кто-то важно прошёл до середины, покрутился вокруг себя три раза и лёг."""
    slab(m, 3.2, 6.35, .07, 'Gold', 'Gold2', .1); slab(m, 2.75, 5.9, .1, 'Red2', None, .1); slab(m, 2.5, 5.65, .12, 'Red', None, .1)
    for s in (1, -1):
        for i in range(8): x = -2.95 + 5.9 * i / 7; m.beam((x, s * 6.3, .05), (x + .06 * (-1) ** i, s * 6.72, .04), .42, .07, ('Cream', 'Gold')[i % 2], bevel=0)
        for i in range(8): flat(m, 'Gold', [[(-.3, -.3), (.3, -.3), (0, .3)]], (s * 2.63, -4.9 + 1.4 * i, .1), (0, 0, 1), .02, (-s, 0, 0), .5)
    for i in range(5): print_(m, 'Gold', ((.62, -.62)[i % 2], -4.9 + 1.12 * i, .12), .68, (-6, 6)[i % 2])
    for i in range(7): a = 2 * pi * i / 7 - 1.1; print_(m, 'Gold', (1.7 * cos(a), 2.4 + 1.95 * sin(a), .12), .66, math.degrees(a))
    face(m, 'Cream', [A(.85 * cos(t), 2.3 + .7 * sin(t), .14) for t in (2 * pi * i / 12 for i in range(12))], A(0, 0, 1)); [face(m, 'Cream', [A(q * .62 + dx, 2.95 + dy, .14) for dx, dy in ((-.32, -.2), (.32, -.2), (q * .12, .5))], A(0, 0, 1)) for q in (1, -1)]
    for q in (1, -1): m.t += []; tube(m, [(q * .32 + .18 * cos(t), 2.4 - .12 * sin(t), .15) for t in np.linspace(0, pi, 4)], .05, 'Night', 3, None)

@K.prop
def decor_slip(m):
    """Ледяная полоса: четыре лапы, длинный след торможения и отпечаток того, кто не затормозил."""
    n = 22; w = [3.05 + .16 * sin(i * 2.3) for i in range(n)]; P = [A(w[i] * (1 if c > 0 else -1) * min(1, abs(c) ** .35 * 1.0), 6.4 * (1 if q > 0 else -1) * min(1, abs(q) ** .5), 0) for i in range(n) for t in (2 * pi * (i + .5) / n,) for c, q in ((cos(t), sin(t)),)]
    face(m, 'Snow', [p * A(1.03, 1.03, 1) + A(0, 0, .05) for p in P], A(0, 0, 1)); face(m, 'Ice', [p * A(.94, .965, 1) + A(0, 0, .1) for p in P], A(0, 0, 1)); [face(m, 'Snow2', [a * A(1.03, 1.03, 1), b * A(1.03, 1.03, 1), b * A(1.03, 1.03, 1) + A(0, 0, .05), a * A(1.03, 1.03, 1) + A(0, 0, .05)], a + b) for a, b in zip(P, P[1:] + P[:1])]
    q = lambda c, pts, z=.115: face(m, c, [A(x, y, z) for x, y in pts], A(0, 0, 1))
    for x, y, l in ((-2.1, -4.6, 1.5), (-1.75, -4.9, .7), (2.1, 3.2, 1.8), (1.75, 3.0, .9)): q('Snow', ((x - .1, y), (x + .1, y), (x + .1 + l * .35, y + l), (x - .1 + l * .35, y + l)))
    for i, (x, y) in enumerate(((-.75, -5.3), (.75, -5.0))): print_(m, 'Blue', (x, y, .115), 1.15, 0)
    for s in (1, -1): q('Ice2', ((s * .75 - .3, -3.9), (s * .75 + .3, -3.7), (s * .85 + .24, 1.1), (s * .85 - .24, 1.1))); q('Snow', ((s * .78 + .06, -3.0), (s * .78 + .16, -2.9), (s * .8 + .14, .1), (s * .8 + .05, .2)), .13)
    c = A(0, 3.0, 0); q('Ice2', [(1.35 * cos(t), 2.7 + 1.45 * sin(t)) for t in (2 * pi * i / 14 for i in range(14))], .12); q('Ice2', [(.95 * cos(t), 4.45 + .85 * sin(t)) for t in (2 * pi * i / 12 for i in range(12))], .125)
    for s in (1, -1): q('Ice2', [(s * .7 + s * x, 5.0 + y) for x, y in ((-.35, -.1), (.35, -.35), (.4, .55))], .122); [q('Ice2', [(s * x + .5 * cos(t) * k, y + .5 * sin(t) * k) for t in (2 * pi * i / 9 for i in range(9))], .118) for x, y, k in ((1.2, 3.5, .9), (1.75, 3.95, 1), (1.05, 1.75, .9), (1.6, 1.35, 1))]
    for s in (1, -1): F = [(s * .36 + a * .17, 4.5 + b * .17) for a, b in ((-1, -1), (1, 1), (-1, 1), (1, -1))]; [m.beam((*F[i], .13), (*F[i + 1], .13), .09, .03, 'Blue', bevel=0) for i in (0, 2)]
    for x, y, r_ in ((-2.2, 5.4, .5), (2.3, 5.3, .6), (.2, 6.0, .55)): m.puff((x, y, 0), (r_ * 1.2, r_ * .8, r_ * .28), ['Snow'], 7, low=0, n=2)

@K.prop(nodes={'Ear1': (-2.5, 1.1, 9.6), 'Ear2': (2.5, 1.1, 9.6)})
def decor_den(m):
    """Домик-зверь спит с открытой пастью: зайди, внутри тепло, язык вместо коврика. Ear1 и Ear2 дёргаются во сне."""
    c = lambda i, j, p, v: 'Snow2' if i == 0 else 'Snow'; Y = 1.0
    fur(m, [(5.65, .2, 5.0, 3.6), (5.55, 2.7, 4.75, 6.2), (5.15, 5.2, 3.9, 8.6)], c, 20, (1.06, 1), (0, Y, 0)); m.puff((0, Y, 7.4), (4.6, 4.35, 3.3), ['Snow'], 16, low=0, n=4)
    m.t = [t for t in m.t if not (lambda q: q[1] < 0 and abs(q[0]) < 2.6 and q[2] < 4.9 - .12 * q[0] ** 2)(t[1].mean(0))]
    arc = lambda r, y, h=1.0: [A(r * cos(t), y, 1.9 + (r * h) * sin(t)) if 0 <= t <= pi else A(r * cos(t), y, 0) for t in np.linspace(0, pi, 9)]; ring_ = lambda r, y: [A(r, y, 0)] + arc(r, y, 1.2) + [A(-r, y, 0)]
    G = [ring_(2.75, -4.0), ring_(2.6, -1.0), ring_(2.0, 2.2)]; m.net([g[::-1] for g in G], lambda i, j, p, v: ('Red2', 'Clay')[i], 'round_i'); face(m, 'Glow', G[-1], A(0, -1, 0)); face(m, 'Dark', [A(2.75, -4.4, .06), A(2.75, 2.2, .06), A(-2.75, 2.2, .06), A(-2.75, -4.4, .06)], A(0, 0, 1))
    m.puff((0, 1.7, .1), (1.7, .8, .55), ['Red'], 9, low=0, n=2)
    m.net([[p * A(1, 0, 1) + A(0, y, 0) for p in ring_(q, 0)] for y, q in ((-1.5, 4.3), (-3.6, 3.75), (-4.5, 3.2))][::-1], 'Snow', 'round_m'); L = ring_(2.95, -4.5); tube(m, L, [.8, .85, .8, .8, .82, .85, .85, .85, .82, .8, .8, .85, .8][:len(L)], 'Snow', 7, 'Snow', group='round')
    for s in (1, -1): cone(m, (s * 1.35, -4.8, 4.5), (s * 1.3, -4.9, 3.1), .42, 'Cream', 6)
    T = [[A(x * w, y, z) for x in (-1, -.34, .34, 1)] for y, z, w in ((-3.2, .14, 1.45), (-4.6, .16, 1.55), (-5.6, .16, 1.5), (-6.3, .14, 1.2), (-6.55, .06, .7))]; m.net(T, lambda i, j, p, v: ('Pink', 'Red')[i % 2], 'hard_t')
    F = Face(m, (0, 0, 7.6), (0, 1, -.2)); F.eye(1.75, .1, 1.0, 'z'); F.eye(-1.75, .1, 1.0, 'z'); F.dot(0, -.75, .75, .55, 'Ice2', .6, 10); F.blush(2.9, -.8, .62); [F.line([(s * 1.1, 1.35), (s * 1.75, 1.6), (s * 2.35, 1.4)], .2, 'Snow3') for s in (1, -1)]
    for s, b in ((-1, 'Ear1'), (1, 'Ear2')): ear(m, (s * 2.75, 1.1, 9.4), (1.5, .75, 2.3), (0, s * 24, s * -10), 'Snow', 'Ice2', b, 10)
    feet(m, [(s * 4.35, -4.3, s * 12) for s in (1, -1)], (1.55, 1.95, 1.35), 'Snow', 'Ice2')
    m.puff((5.2, 4.7, 0), (1.3, 1.6, 1.4), ['Snow'], 9, (0, 0, -30), low=0, n=3); m.puff((-5.4, 4.2, 0), (1.1, 1.7, 1.0), ['Snow'], 9, low=0, n=2)

@K.prop(nodes={'Pipe': (0, 1.3, 4.9), 'Stalk1': (-.45, -2.1, 3.3), 'Stalk2': (.45, -2.1, 3.3)})
def decor_snail(m):
    """Улитка с пластинкой вместо ракушки и трубой патефона. Подпевает. Рожки Stalk1 и Stalk2 тянутся, Pipe качается в такт."""
    m.puff((0, .4, 0), (1.65, 2.85, .85), ['Gold'], 14, low=0, n=3); m.puff((0, .4, 0), (1.85, 2.9, .28), ['Gold2'], 14, low=0, n=1)
    tube(m, [(0, -1.0, .5), (0, -1.9, 1.2), (0, -2.05, 2.1), (0, -1.95, 2.8)], [1.0, 1.0, .95, .9], 'Gold', 10, None, group='round'); m.puff((0, -1.95, 2.75), (1.15, 1.05, .95), ['Gold'], 12, low=-.8, n=5)
    F = Face(m, (0, -2.4, 2.75)); F.eye(.5, .12, .24, '^'); F.eye(-.5, .12, .24, '^'); F.dot(0, -.32, .26, .3, 'Red2', .1, 9); F.blush(.82, -.2, .18)
    for s, b in ((-1, 'Stalk1'), (1, 'Stalk2')): n0 = len(m.t); tube(m, [(s * .42, -1.95, 3.4), (s * .62, -2.1, 4.2), (s * .95, -2.2, 4.75)], [.2, .15, .13], 'Gold', 6, 'Gold', group='round'); m.puff((s * 1.0, -2.2, 4.9), (.34, .34, .34), ['Red'], 8, low=-.9, n=3); m.on(n0, b)
    o, n0 = A(0, 0, 0), len(m.t)
    m.net([[o + A(x, r * cos(t), r * sin(t)) for t in (-2 * pi * j / 20 for j in range(20))] for x, r in ((-.35, .001), (-.95, .85), (-.9, .9), (-.8, 1.65), (-.62, 1.72), (-.55, 2.3), (0, 2.42), (.55, 2.3), (.62, 1.72), (.8, 1.65), (.9, .9), (.95, .85), (.95, .001))], lambda i, j, p, v: 'Red' if i in (0, 11) else 'Gold' if i in (1, 10) else 'Vio2' if i in (3, 8) or (j + 1) % 10 < 2 else 'Night', 'hard', loop=True)
    for s in (1, -1): m.ball(o + A(s * 1.0, 0, 0), (.16, .22, .22), 'Cream')
    m.turn(n0, (0, 14, -24), (0, .95, 2.95))
    n0 = len(m.t); tube(m, [(0, 1.7, 4.8), (0, 1.75, 5.4), (0, 1.3, 5.75), (0, .5, 5.65)], [.3, .28, .32, .42], 'Gold2', 8, None, group='round'); k = 10
    G = [[A(0, y, z) + A(cos(t), .18 * sin(t), sin(t)) * r * (1.07 if q > 2 and j % 2 else 1) for j, t in enumerate(2 * pi * j / k for j in range(k))] for q, (y, z, r) in enumerate(((.6, 5.66, .42), (-.2, 5.55, .62), (-.95, 5.45, 1.0), (-1.5, 5.4, 1.42)))]
    m.net([r[::-1] for r in G], lambda i, j, p, v: ('Pink', 'Red')[j % 2], 'round', loop=True); m.net([G[-1][::-1], [p + A(0, .75, 0) + (A(0, -1.5, 5.4) - p) * .55 for p in G[-1]][::-1], [A(0, .1, 5.5)] * k], lambda i, j, p, v: 'Gold' if i == 0 else 'Night', 'round_i', loop=True); m.on(n0, 'Pipe')

@K.prop(nodes={'Gong': (0, 0, 7.55), 'Tongue': (0, .45, 4.2)})
def decor_gong(m):
    """Солнце на верёвочках: спереди ворчит, что разбудили, а сзади хихикает и показывает язык. Gong качается, Tongue на обороте."""
    for s in (1, -1):
        m.puff((s * 4.2, 0, 0), (.85, 1.45, .8), ['Stone'], 8, low=0, n=2); tube(m, [(s * 4.2, 0, .4), (s * 4.05, 0, 4.0), (s * 3.95, 0, 8.0)], [.46, .42, .4], 'Red', 8, 'Red', group='round'); [hoop(m, (s * x, 0, z), (0, 0, 1), .47, .42, 'Gold', 9) for x, z in ((4.15, 1.6), (4.0, 6.6))]
    tube(m, [(-4.95, 0, 8.35), (-3.9, 0, 7.85), (0, 0, 7.7), (3.9, 0, 7.85), (4.95, 0, 8.35)], [.3, .44, .44, .44, .3], 'Red', 8, 'Gold', group='round'); [m.puff((x, 0, 8.08), (w, .42, .34), ['Snow'], 9, low=0, n=2, wob=.05) for x, w in ((-2.4, 1.4), (.9, 1.3), (3.4, .7))]
    n0 = len(m.t); c = A(0, 0, 4.25); [m.cyl((s * 1.35, 0, 6.3), (s * 1.5, 0, 7.7), .1, .1, 'Cream', 5) for s in (1, -1)]
    for i in range(12): a = 2 * pi * (i + .5) / 12; k = 2.95 if i % 2 else 3.2; d = A(cos(a), 0, sin(a)); u = A(-sin(a), 0, cos(a)); T = [c + d * 2.2 + u * .5, c + d * 2.2 - u * .5, c + d * k]; f = [q + A(0, -.16, 0) for q in T[:2]] + [T[2]]; b = [q + A(0, .16, 0) for q in T[:2]] + [T[2]]; col = ('Gold2', 'Clay')[i % 2]; face(m, col, f, A(0, -1, 0)); face(m, col, b, A(0, 1, 0)); face(m, col, [f[0], b[0], T[2]], u); face(m, col, [f[1], b[1], T[2]], -u)
    m.net([[c + A(r * cos(t), y, r * sin(t)) for t in (2 * pi * j / 20 for j in range(20))] for y, r in ((.55, .001), (.5, 1.5), (.3, 2.05), (.32, 2.35), (0, 2.5), (-.32, 2.35), (-.3, 2.05), (-.5, 1.5), (-.55, .001))][::-1], lambda i, j, p, v: 'Gold2' if i in (2, 5) else 'Gold', 'round', loop=True); m.on(n0, 'Gong')
    F = Face(m, c, (0, 1, 0), node='Gong'); F.eye(.85, .3, .42, '-'); F.eye(-.85, .3, .42, '-'); F.dot(0, -.1, .3, .24, 'Gold2', .3, 8); F.line([(-.6, -1.0), (-.3, -.72), (0, -.64), (.3, -.72), (.6, -1.0)], .12); F.blush(1.45, -.35, .3, 'Clay')
    F = Face(m, c, (0, -1, 0), node='Gong'); F.eye(.85, .35, .42, '^'); F.eye(-.85, .35, .42, '^'); F.dot(0, -.05, .3, .24, 'Gold2', .3, 8); F.smile(0, -.35, .8, .35, .12); F.blush(1.5, -.2, .32, 'Pink')
    n0 = len(m.t); m.puff((0, .62, 3.35), (.4, .2, .72), ['Red'], 9, low=-.95, n=4); m.on(n0, 'Tongue')
UP['decor_gong'] = {'Tongue': 'Gong'}

@K.prop(nodes={'Cap': (0, .3, 2.7), 'Cheek1': (-1.35, -1.35, 1.6), 'Cheek2': (1.35, -1.35, 1.6)})
def decor_puffer(m):
    """Гриб держит дыхание из последних сил: щёки раздуты, глаза зажмурены, из макушки свистит парок. Cheek1, Cheek2 растут, Cap подпрыгивает."""
    m.puff((0, 0, 1.5), (2.2, 2.0, 2.0), ['Cream'], 14, low=-.75, n=5); feet(m, [(s * 1.15, -1.55, s * 12) for s in (1, -1)], (.75, .95, .5), 'Clay')
    for s, b in ((-1, 'Cheek1'), (1, 'Cheek2')): n0 = len(m.t); m.puff((s * 1.42, -1.35, 1.55), (1.02, .98, .92), ['Pink2'], 11, low=-.9, n=5); m.puff((s * 1.62, -2.1, 1.5), (.48, .26, .36), ['Pink'], 8, (0, 0, s * 20), low=-.9, n=2); m.on(n0, b)
    F = Face(m, (0, -1.5, 1.55)); F.eye(.68, .8, .42, '>'); F.eye(-.68, .8, .42, '>'); F.dot(0, .02, .24, .2, 'Red2', .2, 8); [F.line([(s * .35, 1.3), (s * 1.05, 1.45)], .13, 'Dark') for s in (1, -1)]
    n0 = len(m.t); m.puff((0, 0, 0), (3.1, 3.0, 2.0), lambda i, j, p, v: 'Vio', 16, low=0, n=5); m.lathe([(2.0, .1), (3.1, 0)][::-1], ['Pink2'], sides=16); F = Face(m, (0, 0, 1), (0, 0, -1), (0, 1, 0), 'Cap', 6, only=n0)
    for a, r, k in ((-1.57, 1.75, .62), (-.45, 2.0, .5), (.7, 1.8, .6), (1.9, 1.95, .5), (3.0, 1.9, .62), (-2.65, 2.1, .4)): F.dot(r * cos(a), r * sin(a), k, None, 'Cream', .16, 9)
    m.cyl((0, 0, 1.8), (0, 0, 2.2), .55, .42, 'Vio2', 9, bevel=.06); [m.puff((x, y, z), (q, q, q * .9), ['Snow'], 8, low=-.9, n=3) for x, y, z, q in ((.1, 0, 2.35, .3), (.35, .1, 2.75, .2))]; m.turn(n0, (-17, 0, 0), (0, .5, 2.95), .95); m.on(n0, 'Cap')

# ================================================================ 25–36
@K.prop(nodes={'Ring': (0, 0, .5)})
def decor_hoop(m):
    """Обруч-ротик: ждёт, кто прыгнет ему в рот. Стоит на лапах, сверху глаза и уши. Ring тянется и пружинит от нижней точки."""
    for s in (1, -1): feet(m, [(s * 2.1, -.35, s * 20)], (1.05, 1.15, .85), 'Teal', 'Cream'); m.puff((s * 1.9, .55, 0), (1.5, .95, .9), ['Snow'], 9, low=0, n=2)
    n0 = len(m.t); k = 24; o = A(0, 0, 3.85); G = [[o + A((3.05 + .62 * cos(b)) * cos(a), .7 * sin(b), (3.05 + .62 * cos(b)) * sin(a)) for b in (2 * pi * q / 8 for q in range(8))] for a in (2 * pi * i / k for i in range(k + 1))]; m.net([g[::-1] for g in G], lambda i, j, p, v: ('Teal', 'Cream')[i // 2 % 2], 'round', loop=True); m.on(n0, 'Ring')
    for s in (1, -1):
        n0 = len(m.t); m.puff((s * .95, -.2, 7.15), (.85, .75, .85), ['Teal'], 10, low=-.8, n=4); F = Face(m, (s * .95, -.5, 7.2), node='Ring'); F.dot(0, 0, .6, .64, 'Snow', .2, 10); F.eye(-s * .1, -.02, .36)
        m.puff((s * 2.2, .1, 6.75), (.42, .32, .85), ['Gold'], 7, (0, s * 45, 0), low=-.3, n=3); cone(m, (s * .75, -.25, 6.45), (s * .75, -.3, 5.6), .32, 'Snow', 6); m.on(n0, 'Ring')

@K.prop(nodes={'Ball': (0, 0, 3.25)})
def decor_ball(m):
    """Мяч-великан, которого укачало: с одной стороны улыбается, с другой глаза спиралью. Катится вокруг Ball."""
    n, C = 18, ('Red', 'Snow', 'Blue', 'Snow', 'Gold', 'Snow'); a0 = pi / 18
    G = [[A(3.2 * sin(q) * cos(t), 3.2 * sin(q) * sin(t), 3.25 + 3.2 * cos(q)) for t in (a0 - pi / 2 + pi / 6 - 2 * pi * j / n for j in range(n))] for q in np.linspace(0, pi, 10)]; m.net(G[::-1], lambda i, j, p, v: 'Red' if i in (0, 8) else C[(j // 3 + 1) % 6], 'round', loop=True)
    F = Face(m, (0, 0, 3.4)); F.eye(.85, .3, .46); F.eye(-.85, .3, .46); F.smile(0, -.5, .7, .5, .12); F.blush(1.55, -.35, .36)
    F = Face(m, (0, 0, 3.4), (0, -1, 0)); F.eye(.95, .3, .62, '@'); F.eye(-.95, .3, .62, '@'); F.line([(-.7, -.75), (-.35, -.55), (0, -.8), (.35, -.6), (.7, -.8)], .12); m.on(0, 'Ball')

@K.prop(nodes={'Flap': (3.6, -3.75, 5.3)})
def decor_tent(m):
    """Шатёр важной персоны: полосатый купол в короне набекрень, под ним подушка с вмятиной. Flap это занавеска справа."""
    m.cyl((0, 0, 0), (0, 0, .3), 4.95, 4.85, 'Red2', 12); m.puff((0, 0, .33 - .04), (3.9, 3.9, .04), ['Red'], 12, low=0, n=1); Q = 4.1
    for x, y in ((1, 1), (1, -1), (-1, 1), (-1, -1)): m.cyl((x * 3.35, y * 3.35, .2), (x * 3.35, y * 3.35, 5.6), .3, .3, 'Gold', 8); m.ball((x * 3.35, y * 3.35, .5), .5, 'Gold2')
    n = 16; prof = ((4.95, 4.5, 1), (4.75, 5.4, 0), (3.6, 6.9, 0), (1.7, 7.85, 0), (.5, 8.25, 0)); G = [[A(r * cos(t), r * sin(t), z - (.55 if e and j % 2 else 0)) for j, t in enumerate(-2 * pi * (j + .0) / (2 * n) for j in range(2 * n))] for r, z, e in prof]; col = lambda i, j, p, v: ('Vio', 'Cream')[j // 2 % 2]
    m.net(G, col, 'round', loop=True); m.net([[A(p[0] * .97, p[1] * .97, p[2]) for p in G[0]][::2], [A(4.5 * cos(t), 4.5 * sin(t), 5.3) for t in (-2 * pi * j / n for j in range(n))], [A(0, 0, 6.6)] * n][::-1], 'Red2', 'round_u', loop=True)
    m.turned([(4.84, 5.12), (4.98, 5.25), (4.8, 5.5)], ['Gold', 'Gold'], 16)
    n0 = len(m.t); w = lambda r, a, z: A(r * cos(a), r * sin(a), z)
    for i in range(10):
        a, b = 2 * pi * i / 10, 2 * pi * (i + 1) / 10; h = (1.75, .85) if i % 2 else (.85, 1.75); q = [w(.95, a, 0), w(.95, b, 0), w(1.05 + .12 * h[1], b, h[1]), w(1.05 + .12 * h[0], a, h[0])]; o = q[0] + q[1]; face(m, 'Gold', q, A(o[0], o[1], 0)); face(m, 'Gold2', q, -A(o[0], o[1], 0))
        if h[0] > 1: m.ball(q[3] + A(0, 0, .1), .2, ('Red', 'Ice', 'Pink')[i // 2 % 3])
    m.puff((0, 0, .5 - .04), (.95, .95, .04), ['Red'], 10, low=0, n=1); m.turned([(1.0, -.05), (1.16, .08), (1.12, .32), (1.0, .36)], ['Gold2'], 10); m.turn(n0, (6, 14, 0), (.15, 0, 8.15), 1.0)
    m.puff((0, .4, .3), (2.6, 2.3, 1.15), ['Pink'], 12, low=0, n=3); m.puff((0, .3, 1.32), (1.35, 1.1, .16), ['Pink2'], 10, low=0, n=1); [m.ball((x * 2.35, .4 + y * 2.05, .55), .3, 'Gold') for x, y in ((1, .6), (1, -.6), (-1, .6), (-1, -.6))]
    for s, b in ((-1, 'Body'), (1, 'Flap')): n0 = len(m.t); m.net([[A(s * (x0 + dx * k), y + .12 * (i % 2), z) for i, (dx, y) in enumerate(((0, -3.6), (.45, -3.75), (.9, -3.7), (1.35, -3.85)))] for z, x0, k in ((5.35, 2.25, 1.0), (3.9, 2.7, .75), (2.7, 3.15, .4), (1.6, 2.95, .65), (.45, 2.85, .8))][::s], lambda i, j, p, v: ('Red', 'Red2')[j % 2], 'hard_c'); m.net([[A(s * (x0 + dx * k), y + .12 * (i % 2) + .02, z) for i, (dx, y) in enumerate(((0, -3.6), (.45, -3.75), (.9, -3.7), (1.35, -3.85)))] for z, x0, k in ((5.35, 2.25, 1.0), (3.9, 2.7, .75), (2.7, 3.15, .4), (1.6, 2.95, .65), (.45, 2.85, .8))][::-s], 'Red2', 'hard_d'); m.ball((s * 3.35, -3.85, 2.7), (.38, .3, .24), 'Gold'); m.on(n0, b)

def fishy(m, c, c2, node, x, mood):
    n0 = len(m.t); z0 = 6.05
    if mood == 'bone':
        m.cyl((x, 0, 3.0), (x, 0, 5.3), .13, .13, 'Snow', 6); [tube(m, [(x - w, -.05, z + .28), (x, 0, z), (x + w, -.05, z + .28)], [.07, .13, .07], 'Snow', 5, 'Snow', group='round') for z, w in ((3.55, .72), (4.15, .62), (4.75, .45))]
        m.puff((x, 0, 2.45), (.72, .42, .85), ['Snow'], 10, low=-.9, n=4)
    else: m.puff((x, 0, 3.4), (.98, .55, 1.75), lambda i, j, p, v: c2 if i == 0 else c, 11, low=-.95, n=5); [m.puff((x + s * .95, 0, 3.7), (.5, .16, .6), [c2], 7, (0, s * 125, 0), low=-.6, n=2) for s in (1, -1)]
    for s in (1, -1): m.puff((x + s * .42, 0, 5.75), (.42, .17, .78), [c2], 6, (0, s * 32, 0), low=-.7, n=2)
    m.box((x, 0, 6.15), (.3, .55, .8), 'Log2', bevel=.05); F = Face(m, (x, 0, 2.75), node=node)
    if mood == 'zz': F.eye(.42, .15, .3, 'z'); F.eye(-.42, .15, .3, 'z'); F.smile(0, -.28, .22, .1, .06); F.blush(.68, -.18, .16)
    elif mood == 'bone': F.k = 1; F.eye(.3, -.2, .2); F.eye(-.3, -.2, .2); F.smile(0, -.55, .25, .12, .05)
    else: [F.dot(s * .42, .25, .4, .46, 'Snow', .16, 10) for s in (1, -1)]; [F.dot(s * .42 + .14, .25, .16, .18, 'Night', .1, 7) for s in (1, -1)]; F.dot(0, -.42, .2, .28, 'Night', .1, 8)
    m.on(n0, node)
@K.prop(nodes={'Fish1': (-2.6, 0, 6.35), 'Fish2': (0, 0, 6.2), 'Fish3': (2.6, 0, 6.35)})
def decor_fish(m):
    """Бельевая верёвка с рыбой: первая дремлет, вторую кто-то уже съел, третья это увидела. Fish1–Fish3 качаются на прищепках."""
    for s in (1, -1): tube(m, [(s * 4.3, 0, 0), (s * 4.45, 0, 3.5), (s * 4.35, 0, 7.2)], [.42, .38, .34], 'Log', 7, 'End'); m.puff((s * 4.15, 0, 0), (.9, 1.35, .75), ['Snow'], 9, low=0, n=2); m.puff((s * 4.35, 0, 7.15), (.46, .46, .35), ['Snow'], 8, low=0, n=2); hoop(m, (s * 4.37, 0, 6.6), (0, 0, 1), .39, .4, 'Red', 8)
    tube(m, [(-4.3, 0, 6.7), (-2.6, 0, 6.4), (0, 0, 6.25), (2.6, 0, 6.4), (4.3, 0, 6.7)], .1, 'Cream', 5, None)
    fishy(m, 'Ice2', 'Blue', 'Fish1', -2.6, 'zz'); fishy(m, 'Snow', 'Snow', 'Fish2', 0, 'bone'); fishy(m, 'Clay', 'Red', 'Fish3', 2.6, 'oh')

@K.prop(nodes={'Water': (0, 0, 1.35)})
def decor_fountain(m):
    """Фонтан замёрз на полуслове: струи стоят ледяными дугами, а наверху волчонок всё равно поёт."""
    m.turned([(4.6, 0), (4.85, .5, .05), (4.75, 1.5, .05), (4.95, 1.65), (4.8, 1.95), (4.2, 1.95), (4.1, 1.1)], lambda i, j, p, v: 'Snow' if i in (3, 4) else 'Stone2' if i == 5 else ('Stone', 'Snow3')[j // 2 % 2], 20)
    n0 = len(m.t); m.puff((0, 0, 1.33), (4.2, 4.2, .06), ['Ice'], 14, low=0, n=1); m.on(n0, 'Water'); m.puff((0, 0, .9 - .04), (4.2, 4.2, .04), ['Blue'], 10, low=0, n=1)
    m.lathe([(1.3, .8), (.85, 1.6), (.75, 2.9), (1.2, 3.75)], ['Stone', 'Ice2', 'Ice2'], sides=10)
    for j in range(8):      # струи застыли дугами, на концах корона брызг, под дугой сосулька
        t = 2 * pi * (j + .5) / 8; g = lambda r, z: (r * cos(t), r * sin(t), z); c = ('Ice', 'Snow2')[j % 2]; tube(m, [g(.5, 3.5), g(1.1, 4.7), g(1.95, 4.95), g(2.75, 4.1), g(3.2, 2.7), g(3.4, 1.2)], [.42, .4, .4, .46, .5, .62], c, 6, None, group='round'); cone(m, g(2.05, 4.75), g(2.05, 3.3 - .3 * (j % 2)), .27, 'Snow', 4)
        m.puff(g(3.4, 1.3), (.72, .72, .3), ['Snow'], 6, low=0, n=1)
    m.puff((0, .25, 4.9), (1.05, 1.1, 1.25), ['Ice'], 11, low=-.8, n=4); m.puff((0, -.5, 4.9), (.62, .45, .8), ['Snow'], 9, low=-.9, n=3); tube(m, [(0, 1.1, 4.4), (.3, 1.7, 4.8), (.5, 1.75, 5.5)], [.3, .38, .1], 'Ice2', 6, None, group='round'); [m.puff((s * .45, -.85, 4.15), (.32, .42, .28), ['Snow'], 7, low=-.4, n=2) for s in (1, -1)]
    n0 = len(m.t); m.puff((0, 0, 0), (1.05, 1.0, .95), ['Ice'], 11, low=-.9, n=5); m.puff((0, -.95, -.12), (.5, .62, .42), ['Snow'], 9, low=-.95, n=4); m.ball((0, -1.55, .05), (.2, .16, .16), 'Night'); [cone(m, (s * .62, .15, .6), (s * .85, .25, 1.6), .4, 'Ice2', 5) for s in (1, -1)]; F = Face(m, (0, -.5, .1), only=n0); F.eye(.52, .22, .26, 'z'); F.eye(-.52, .22, .26, 'z'); F.dot(0, -.48, .2, .18, 'Red2', .1, 7); m.turn(n0, (-38, 0, 0), (0, -.1, 6.55))

@K.prop(nodes={'Tail': (1.6, 3.2, 1.6)})
def decor_leaves(m):
    """Куча листьев смотрит на тебя. Уши торчат, хвост тоже, но листья молчат."""
    C = ('Clay', 'Gold', 'Red', 'Gold2', 'Clay', 'Gold2'); m.puff((0, 0, 0), (4.45, 4.45, 2.9), lambda i, j, p, v: C[(i * 5 + j * 3 + i * j) % 6], 14, low=0, n=5, wob=.06, seed=2); rnd = np.random.default_rng(5); top = Face(m, (0, 0, 2), (0, 0, -1), (0, 1, 0))
    for i in range(34):
        u = (i + .5) / 34; a = 2.4 * i; r = 4.55 * u ** .6; z = 2.95 * max(0, 1 - (r / 4.75) ** 2) ** .5
        if abs(a % (2 * pi) - 4.71) < .5 and 1.6 < r < 4.3: continue
        c, n = top.at(r * cos(a) * .93, r * sin(a) * .93); n = unit(n + A(*rnd.uniform(-.22, .22, 3))); t = unit(np.cross(n, A(sin(3 * i), cos(3 * i), .2))); b = np.cross(n, t); c = c + n * .04; k = 1.05 + .25 * sin(i); col = ('Gold', 'Red', 'Clay', 'Leaf', 'Gold2')[i % 5]; P = [c + (t * x + b * y) * k + n * h for x, y, h in ((-.75, 0, .05), (-.15, .5, .3), (.8, 0, .1), (-.15, -.5, .3))]; m2 = c + n * .1
        for q in ((P[0], m2 + t * .05, P[1]), (P[1], m2 + t * .05, P[2]), (P[2], m2 + t * .05, P[3]), (P[3], m2 + t * .05, P[0])): face(m, col, list(q), n)
    m.puff((0, -2.75, 1.45), (1.7, 1.2, 1.0), ['Night'], 12, low=-.95, n=4); F = Face(m, (0, -3, 1.5), (0, 1, -.3))
    for s in (1, -1): F.dot(s * .68, .05, .56, .6, 'Glow', .2, 11); F.dot(s * .6, .03, .15, .3, 'Night', .12, 7); F.dot(s * .6 - .1, .2, .1, None, 'Snow', .16, 5); m.puff((s * 1.35, -1.55, 2.5), (.62, .4, 1.25), ['Night'], 7, (-12, s * 20, 0), low=-.4, n=3); m.puff((s * 1.36, -1.8, 2.55), (.34, .3, .8), ['Pink'], 7, (-12, s * 20, 0), low=-.4, n=2)
    n0 = len(m.t); tube(m, [(1.4, 3.0, 1.4), (1.9, 3.9, 2.2), (2.6, 3.9, 3.2), (2.5, 3.6, 4.0)], [.5, .55, .5, .2], lambda i, j: 'Night' if i < 2 else 'Snow', 8, 'Snow', group='round'); m.on(n0, 'Tail')

@K.prop(nodes={'Berry': (1.8, -1.2, 3.6)})
def decor_bush(m):
    """Куст набил щёки собственными ягодами и делает вид, что так и было. Berry висит спереди и падает."""
    def clump(x, y, z, k, n):
        n0 = len(m.t); m.turned([(k * .5, -k * .55), (k, -k * .35, k * .08, -k * .2), (k * .97, k * .25), (k * .62, k * .72), (0, k * .92)], lambda i, j, p, v: 'Pine' if i == 0 or (i == 1 and j % 2) else 'Leaf', n); [t.__setitem__(1, t[1] + A(x, y, z)) for t in m.t[n0:]]
    m.puff((0, .2, 1.9), (2.45, 2.3, 2.1), ['Leaf'], 13, low=-.85, n=5)
    for q in ((1.7, .95, 2.9, 1.35), (-1.7, .8, 3.1, 1.35), (0, .75, 3.9, 1.5), (1.4, 1.35, 1.3, 1.45), (-1.45, 1.4, 1.3, 1.45), (-1.95, -.6, 1.3, 1.2), (1.95, -.6, 1.3, 1.2)): clump(*q, 12)
    F = Face(m, (0, -1.5, 2.2)); F.eye(.68, .3, .38, 'o'); F.eye(-.68, .3, .38, 'o'); F.line([(-.22, -.42), (0, -.34), (.22, -.42)], .1); [m.puff((s * 1.15, -2.05, 1.65), (.75, .6, .62), ['Leaf'], 9, low=-.9, n=4) for s in (1, -1)]; F.fix(); F.blush(1.25, -.5, .34)
    B = ((-1.35, -.75, 3.95), (.3, -.75, 4.45), (2.55, -1.3, 2.05), (-2.5, -1.2, 2.2), (.75, .9, 5.1), (2.6, .9, 3.6), (0, 2.45, 3.0), (-1.9, 2.1, 2.7))
    for i, q in enumerate(B): m.puff(q, (.46, .46, .46), ['Red'], 7, low=-.95, n=3); m.box(A(*q) + A(-.12, -.32, .28), (.16, .08, .16), 'Snow', bevel=0)
    n0 = len(m.t); tube(m, [(1.75, -1.0, 3.75), (1.85, -1.5, 3.4)], .07, 'Dark', 4, None); m.puff((1.85, -1.6, 2.95), (.56, .56, .56), ['Red'], 9, low=-.95, n=4); m.box((1.7, -2.02, 3.25), (.2, .1, .2), 'Snow', bevel=0); m.puff((1.85, -1.55, 3.45), (.36, .36, .14), ['Pine'], 6, low=0, n=1); m.on(n0, 'Berry')
    feet(m, [(s * .85, -1.85, s * 12) for s in (1, -1)], (.6, .85, .5), 'Log2'); m.puff((0, 1.0, 4.95), (.75, .6, .3), ['Snow'], 8, low=0, n=2)

@K.prop(nodes={'Nose': (.1, -1.35, 3.2)})
def decor_pup(m):
    """Снежный щенок, которого лепили впопыхах: уши из веток, нос из шишки съехал набок, один глаз больше другого."""
    m.puff((0, .1, 0), (1.42, 1.4, 2.15), lambda i, j, p, v: 'Snow', 12, low=0, n=5, wob=.03); m.puff((0, -.1, 3.15), (1.18, 1.12, 1.08), ['Snow'], 12, low=-.9, n=6)
    for s in (1, -1): m.puff((s * .72, -1.0, 0), (.45, .52, .42), ['Snow2'], 8, low=0, n=2)
    for s, a, h in ((1, 28, .95), (-1, 100, .85)): m.puff((s * .78, .05, 3.95), (.45, .2, h), lambda i, j, p, v: 'Log', 7, (0, s * a, 0), low=-.2, n=3)
    m.puff((0, -.95, 2.98), (.68, .62, .46), ['Snow'], 10, low=-.9, n=4)
    m.turned([(1.0, 2.0), (1.22, 2.15), (1.2, 2.5), (.95, 2.6)], ['Red', 'Red', 'Red2'], 12); m.beam((.45, -1.1, 2.3), (.75, -1.4, 1.2), .5, .16, 'Red', bevel=0); m.beam((.73, -1.39, 1.3), (.78, -1.44, 1.05), .5, .17, 'Gold', bevel=0)
    F = Face(m, (0, -.1, 3.25)); F.eye(.5, .3, .28); F.eye(-.5, .3, .19); F.cat(.06, -.32, .28, .06); F.blush(.84, -.12, .18); tube(m, [(0, 1.2, .9), (.2, 1.42, 1.5), (.45, 1.35, 2.0)], [.13, .1, .06], 'Log', 5)
    n0 = len(m.t); m.turned([(0, -.05), (.3, .1, .05), (.27, .32, .05), (0, .5)], ['Dark', 'Log', 'Log'], 10); m.turn(n0, (62, 0, 16), (.14, -1.32, 3.2)); m.on(n0, 'Nose')

def palm(m, s, c, c2, node):
    """Ладонь йети, плоскостью к середине арки. Подушечки видны с дороги."""
    n0 = len(m.t); m.puff((s * 1.05, 0, 14.9), (1.0, 1.42, 1.7), [c], 11, low=-.9, n=5); m.puff((s * .42, 0, 14.6), (.5, .85, .8), ['Pink'], 8, low=-.9, n=3)
    for y, z, h in ((-.95, 16.3, 1.15), (0, 16.75, 1.35), (.95, 16.3, 1.15)): m.puff((s * .95, y, z), (.62, .5, h), [c], 8, (y * 6, s * 5, 0), low=-.5, n=3)
    m.puff((s * 1.6, -1.0, 15.0), (.55, .46, 1.0), [c], 7, (0, s * 48, 0), low=-.5, n=3); m.on(n0, node)
@K.prop(nodes={'Hand1': (-3.2, 0, 14.6), 'Hand2': (3.2, 0, 14.6)})
def decor_arch(m):
    """Две мохнатые руки торчат из сугробов и дают пять над теми, кто проходит. Hand1 и Hand2 хлопают."""
    for s, c, c2, b in ((-1, 'Snow', 'Snow2', 'Hand1'), (1, 'Ice2', 'Blue', 'Hand2')):
        P = [(5.6, 0), (5.7, 1.8), (5.75, 3.6), (5.75, 5.4), (5.75, 7.2), (5.75, 9.0), (5.7, 10.8), (5.45, 12.4), (4.8, 13.6), (3.6, 14.2), (2.2, 14.3)]; R = [1.0, .92, .8, .82, .78, .8, .76, .78, .72, .66, .6]; k = 10
        for i in range(len(P) - 1):     # манжеты шерсти: каждая расширяется вниз и накрывает следующую
            p, q = A(s * P[i][0], 0, P[i][1]), A(s * P[i + 1][0], 0, P[i + 1][1]); d = unit(q - p); x = A(0, 1, 0); u = np.cross(d, x); rg = lambda o, r, z=0.0: [o + (x * cos(t) * 1.25 + u * sin(t)) * r - d * z * (j % 2) for j, t in enumerate(2 * pi * (j + .5 * (i % 2)) / k for j in range(k))]; n0 = len(m.t)
            m.net([g[::-1] for g in (rg(p - d * .25, R[i] * 1.12, .38), rg(p + d * .7, R[i]), rg(q + d * .25, R[i + 1] * .82))], lambda a, j, v, w: c2 if a == 0 else c, 'round', loop=True)
            if i > 7: m.on(n0, b)
        palm(m, s, c, c2, b); m.puff((s * 5.75, 0, 0), (1.0, 1.52, 1.3), ['Snow'], 10, low=0, n=2, wob=.05); hoop(m, (s * 5.8, 0, 4.5), (0, 0, 1), 1.08, .5, ('Red', 'Gold')[s > 0], 10)
    star_ = [(math.sin(i * pi / 6) * (1.2 if i % 2 else 2.75), math.cos(i * pi / 6) * (1.2 if i % 2 else 2.75)) for i in range(12)]; [face(m, 'Glow', [A(x * 1.05, y, 15.7 + z * .85) for x, z in star_], A(0, -1 if y < 0 else 1, 0)) for y in (.02, -.02)]

@K.prop(nodes={'Print': (0, 0, .17)})
def decor_tile(m):
    """Плитка со следом: камешек улыбается, если наступить. Print загорается и звенит."""
    n = 12; ring_ = lambda r, z: [A(r * (1 + .045 * sin(i * 2.6 + 1)) * cos(t), r * (1 + .045 * sin(i * 2.6 + 1)) * sin(t), z) for i, t in enumerate(-2 * pi * i / n for i in range(n))]
    m.net([ring_(1.47, 0), ring_(1.45, .1), ring_(1.3, .16), [A(0, 0, .16)] * n], lambda i, j, p, v: 'Stone' if i == 0 else 'Snow2' if i == 1 else 'Blue', 'hard', loop=True)
    n0 = len(m.t); F = Face(m, (0, 0, .1), (0, 0, -1), (0, 1, 0), 'Print', 3); F.paw(0, -.08, 1.12, 'GlowIce', .07, 9); m.on(n0, 'Print')

@K.prop(nodes={'Arm1': (-4.1, .9, 2.4), 'Arm2': (4.1, .9, 2.4)})
def decor_bench(m):
    """Скамейка обнимает того, кто сел: спинка мохнатая и довольная, подлокотники это лапы Arm1 и Arm2."""
    m.puff((0, .85, 1.9), (4.35, .68, 2.05), lambda i, j, p, v: 'Clay', 16, low=-.8, n=5); 
    for z, r_ in ((2.95, 3.3), (2.2, 3.95), (1.45, 4.0)):
        X = np.linspace(-r_, r_, 23); Yf = lambda x, h: .85 - .7 * max(0, 1 - (x / 4.4) ** 2 - ((h - 1.9) / 2.2) ** 2) ** .5; m.net([[A(x, Yf(x, z + .7) + .04, z + .7) for x in X], [A(x, Yf(x, z) - .14, z - (.32 if i % 2 else 0)) for i, x in enumerate(X)]], 'Clay', 'round_f'); m.net([[A(x, Yf(x, z) - .13, z - (.32 if i % 2 else 0)) for i, x in enumerate(X)], [A(x, Yf(x, z) + .1, z + .1) for x in X]], 'Clay', 'round_g')
    for s in (1, -1): m.puff((s * 2.7, .95, 3.45), (.62, .42, .75), ['Clay'], 8, (0, s * 16, 0), low=-.3, n=3); m.puff((s * 2.7, .72, 3.45), (.36, .3, .46), ['Pink'], 7, (0, s * 16, 0), low=-.3, n=2)
    m.puff((0, .25, 2.55), (1.35, .4, 1.05), ['Cream'], 12, low=-.95, n=4); F = Face(m, (0, -.1, 2.6)); F.eye(.62, .22, .3, '^'); F.eye(-.62, .22, .3, '^'); F.dot(0, -.02, .24, .18, 'Dark', .2, 7); F.cat(0, -.24, .38, .075); F.blush(1.0, -.25, .22)
    for y in (-.95, -.25): m.box((0, y, 1.45), (8.0, .62, .28), 'Log2' if y < -.5 else 'Log', bevel=.07)
    feet(m, [(s * 3.2, -.75, s * 8) for s in (1, -1)], (.6, .75, 1.3), 'Clay', 'Cream'); m.box((0, .5, .7), (7.2, .4, .4), 'Dark', bevel=0)
    for s, b in ((-1, 'Arm1'), (1, 'Arm2')): n0 = len(m.t); tube(m, [(s * 3.9, 1.0, 2.7), (s * 4.45, .3, 2.6), (s * 4.45, -.55, 2.3)], [.55, .56, .5], 'Clay', 8, 'Clay', group='round'); m.puff((s * 4.42, -.85, 2.2), (.6, .62, .55), ['Clay'], 9, low=-.9, n=4); [m.ball((s * 4.42 + q * .32, -1.38, 2.15), (.15, .14, .19), 'Cream') for q in (-1, 0, 1)]; m.on(n0, b)

@K.prop(nodes={'Arm1': (-1.2, 0, 3.4), 'Arm2': (1.2, 0, 4.1)})
def decor_cactus(m):
    """Плюшевый кактус раскинул руки: иголки это мягкие стежки, колоться он не умеет. Arm1 и Arm2 обнимают."""
    n = 16; prof = ((1.05, .7), (1.35, 1.6), (1.42, 3.2), (1.4, 5.0), (1.2, 6.4), (.75, 7.2), (0, 7.45)); m.net([[A(r * k * cos(t), r * k * sin(t), z) for j, t in enumerate(-2 * pi * j / n for j in range(n)) for k in (1.0 if j % 2 else .84,)] for r, z in prof], lambda i, j, p, v: 'Pine' if (j // 1) % 2 else 'Leaf', 'round', loop=True)
    m.turned([(1.1, 0), (1.5, 1.05), (1.52, 1.35), (1.2, 1.35), (1.1, 1.05), (0, 1.05)], ['Clay', 'Gold', 'Gold', 'Dark', 'Dark'], 12); F = Face(m, (0, 0, .6)); F.paw(0, -.03, .5, 'Red', .1, 7)
    for s, b, z, h in ((-1, 'Arm1', 3.3, 2.0), (1, 'Arm2', 4.0, 1.9)): n0 = len(m.t); tube(m, [(s * .9, 0, z), (s * 2.0, 0, z - .1), (s * 2.5, -.1, z + .7), (s * 2.5, -.15, z + h)], [.62, .68, .7, .66], lambda i, j: 'Pine' if j % 4 == 0 else 'Leaf', 8, None, group='round'); m.puff((s * 2.5, -.15, z + h), (.66, .66, .6), ['Leaf'], 8, low=0, n=2); [m.box((s * 2.5 + dx, -.78, z + dz), (.26, .08, .08), 'Cream', (0, 45 * (-1) ** q, 0), bevel=0) for q, (dx, dz) in enumerate(((-.2, .8), (.2, 1.3), (-.15, 1.8)))]; m.on(n0, b)
    m.puff((0, -.98, 5.25), (1.1, .55, .95), ['Cream'], 12, low=-.95, n=4); F = Face(m, (0, 0, 5.3)); F.eye(.5, .15, .32, '^'); F.eye(-.5, .15, .32, '^'); F.smile(0, -.18, .32, .24, .075); F.blush(.74, -.2, .2)
    for x, z in ((-.6, 2.1), (.55, 2.45), (-.5, 3.3), (.6, 3.6), (.05, 2.9)): [F.m.box((x + dx, -1.36 + .25 * x * x, z), (.34, .08, .08), 'Cream', (0, a, 0), bevel=0) for dx, a in ((0, 45), (0, -45))]
    n0 = len(m.t); [m.puff((0, 0, 0), (.36, .2, .72), ['Pink'], 7, (58, 0, 72 * q), low=0, n=2) for q in range(5)]; m.puff((0, 0, 0), (.34, .34, .32), ['Gold'], 8, low=0, n=2); m.turn(n0, (8, 14, 0), (.35, -.1, 7.3))
K.clear = {'decor_pond': {'Water': .35}, 'decor_fountain': {'Water': .35}}
K.done()
