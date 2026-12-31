"""Дорога с вопросом, мир pine. Двигают src/client/AskView.luau и AskWood.luau. Размеры те же, что у kit_ask_snow: код у миров общий.
ask2_gate ворота из двух замшелых стволов: пролёт 100, доски висят отдельно. ask2_way, ask2_coin, ask2_what те же доски 20 на 11 в коре и мху: лицо в +Y, к саням.
ask2_cloud_* лесной туман: радиус около 9, середина в 0.
ask2_low_* низкий малинник поперёк дороги: 13 на 13, верх на 4,4, под дорогу уходит на 3.
ask2_bush_* высокий куст у обочины: 13 на 13, верх на 12, ягоды на всех высотах со стороны -Y и по бокам. Качается вокруг 0.
ask2_cane ветка в зубах: вдоль X, 5,4 в длину, середина в 0. ask2_berry ягода радиусом 0,75, черешок в +Z.
ask2_chest пень-сундук без крышки, ask2_lid крышка (петля в 0, у сундука она в y 2,3, z 3,42), ask2_fill золото внутри."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
K = Kit('ask_pine', {'Pine': '#1E7F5A', 'PineD': '#0E4748', 'PineL': '#46A84A', 'Lime': '#BCE64A', 'Moss': '#86C93A', 'Bark': '#C4652F', 'BarkD': '#74382B', 'BarkL': '#EE9A52', 'Wood': '#F0BE7C', 'Wood2': '#C98343', 'Cap': '#F2453F', 'Cream': '#FFF4DC',
    'Rope': '#E9D09A', 'White': '#F8FFF2', 'Mist': '#C6EBCB', 'MistD': '#86C4A6', 'Way': '#35C95A', 'WayD': '#1C8A45', 'Rich': '#FFA51F', 'RichD': '#C2600F', 'Vio': '#8A45F2', 'VioD': '#5423B0', 'Gold': '#FFC23A', 'GoldL': '#FFE27A', 'GoldD': '#E08A1E',
    'Ras': '#EE3E9A', 'RasL': '#FF86C4', 'RasD': '#A81E86', 'Jui': '#A92AD2', 'JuiL': '#C956EE'})

def dome(m, at, rx, ry, h, cols, seed=0, sides=10, tilt=(4, -6), z0=0.0):
    """Куст тремя ярусами листвы: верхний нависает рваным краем над нижним, снизу темно, сверху светло."""
    n0 = len(m.t)
    for rows, c in zip((((.94, .0, .12, -.1), (.68, .5)), ((.9, .36, .16, -.11), (.44, .8)), ((.64, .68, .14, -.1), (0, 1))), cols): m.turned(rows, [c], sides, 'round', spin=.5 * seed)
    m.turn(n0, (*tilt, seed * 37)); m.t[n0:] = [[t[0], t[1] * A(rx, ry, h) + A(*at), *t[2:]] for t in m.t[n0:]]

def berry(m, at, r, seed=0, cap=True):
    """Малина: костянки буграми, блик сверху, зелёная звёздочка у черешка."""
    o = A(*at); q = seed * 1.7
    def f(d, n): s = math.sin(7 * d[0] + q) + math.sin(7 * d[1] + 1.3 * q) + math.sin(6 * d[2]); return 'RasL' if d[2] > .25 and s > .9 else 'RasD' if d[2] < -.35 or s < -1.2 else 'Ras'
    orb(m, o, (r, r, r * 1.12), f, 2, lambda v: 1 + .1 * math.sin(7 * v[0] + q) * math.sin(7 * v[1] + q))
    if cap: n0 = len(m.t); m.turned([(0, .55), (.8, .82, .34, -.12), (0, 1.12)], ['Lime'], 10); m.t[n0:] = [[t[0], t[1] * r + o, *t[2:]] for t in m.t[n0:]]

def shroom(m, at, h, r, tilt=(0, 0)):
    n0 = len(m.t); m.lathe([(r * .42, 0), (r * .3, h)], ['Cream'], sides=6); m.lathe([(r * .35, h), (r, h - r * .12), (r * .86, h + r * .34), (r * .45, h + r * .68), (0, h + r * .78)], ['Wood', 'Cap'], sides=9)
    for a, e, z in ((.4, .62, .56), (2.5, .74, .42), (4.4, .6, .57), (0, 0, .78)): m.ball((r * e * math.cos(a), r * e * math.sin(a), h + r * z), r * .15, 'Cream')
    m.turn(n0, (*tilt, 0), at)
def sprig(m, at, yaw, l, w, n=3, seed=0):
    for i in range(n): m.leaf(at, yaw + (i - (n - 1) / 2) * 52 + 7 * seed, l * (1 if i == n // 2 else .82), w, .5, (('Lime', 'PineL', 'PineD'), ('PineL', 'Pine', 'PineD'))[(i + seed) % 2], .55)

@K.prop
def ask2_gate(m):
    for s in (1, -1):
        x = s * 50; m.lathe([(3.9, -2), (2.7, 1.6), (2.05, 6), (1.7, 17), (1.6, 31), (1.2, 33)], ['BarkD', 'Bark', 'Bark', 'BarkL', 'Bark'], (x, 0, 0), (0, 0, 0), 9, wob=.05, seed=4 + s)
        for a, l in ((20, 5.2), (95, 4.4), (170, 5.0), (250, 4.6), (315, 4.8)): c, d = math.cos(math.radians(a)), math.sin(math.radians(a)); m.beam((x + c * 1.6, d * 1.6, 1.5), (x + c * l, d * l, -.2), 1.4, 1.5, 'Bark', bevel=.3)
        for z, a, r in ((9, 60, 1.5), (13.2, 100, 1.2), (20, 80, 1.3)): m.lathe([(r, 0), (r * .9, r * .3), (r * .3, r * .5)], ['Cream', 'Cap'], (x - s * math.cos(math.radians(a)) * 1.9, math.sin(math.radians(a)) * 1.9, z), sides=8)
        dome(m, (x + s * 3, .4, 0), 4.6, 4.4, 5.4, ('PineD', 'Pine', 'PineL'), 1 + s); shroom(m, (x - s * 4.4, 2.4, -.1), 2.4, 1.9, (-6, 6 * s))
        dome(m, (x, 0, 30.6), 5.6, 5.0, 6.6, ('PineD', 'Pine', 'PineL'), 3 + s); dome(m, (x - s * 5.4, .4, 29.4), 3.6, 3.4, 3.6, ('PineD', 'PineL', 'Lime'), 5 + s)
        m.beam((x - s * 1, 0, 20.4), (x - s * 8.4, 0, 27.9), 1.3, 1.3, 'BarkD', bevel=.2)
    m.lathe([(1.15, -52), (1.3, -30), (1.1, -8), (1.3, 14), (1.1, 34), (1.25, 52)], ['Bark', 'BarkL', 'Bark', 'BarkL', 'Bark'], (0, 0, 28.7), (0, 90, 0), 8, wob=.05, seed=2)
    for x, l, h in ((-33, 12, 1.2), (-10, 8, 1.0), (9, 11, 1.3), (36, 10, 1.2)): m.puff((x, 0, 29.5), (l, 1.5, h), ['Moss', 'Lime'], 12, border=(1,), low=0, n=3, wob=.1, seed=int(x) + 50)
    for x, l in ((-41, 4.2), (-20, 5.0), (17, 4.6), (42, 4.0)):
        for i in range(3): m.leaf((x + i * .9 - .9, .9, 28.4), 90 + 24 * (i - 1), l * (.8 + .2 * (i == 1)), .8, -.35, ('Lime', 'PineL', 'Pine'), .7)
    for x in (-31, 0, 31):
        for d in (-7, 7): m.cyl((x + d, 0, 25.8), (x + d, 0, 30), .34, .34, 'Rope', 6); m.cyl((x + d, 0, 28.4), (x + d, 0, 29), 1.55, 1.55, 'Rope', 8)

def board(m, face, rim):
    m.box((0, 0, 0), (20.4, 1.5, 11.6), 'BarkD', bevel=.5); m.box((0, .62, 0), (18, 1.0, 9.2), face, bevel=.3); m.box((0, -.62, 0), (18, 1.0, 9.2), rim, bevel=.3)
    for z in (5.5, -5.5): m.cyl((-10.6, .1, z), (10.6, .1, z), .95, .85, lambda c, v: 'Bark' if abs(v[0]) < .5 else 'Wood', 8, .12)
    for x in (9.9, -9.9): m.cyl((x, .1, -6.4), (x, .1, 6.4), .85, .95, lambda c, v: 'BarkL' if abs(v[2]) < .5 else 'Wood', 8, .12)
    m.puff((2.0, .1, 6.2), (6.2, 1.3, 1.0), ['Moss', 'Lime'], 10, border=(1,), low=0, n=2, wob=.12, seed=4); shroom(m, (-6.4, .3, 6.2), 1.1, 1.25, (0, -10)); shroom(m, (-8.4, .2, 6.1), .7, .85, (0, 12))
def bar(m, a, b, w, col='White', y=1.35): m.beam((-a[0], y, a[1]), (-b[0], y, b[1]), w, .7, col, up=(0, 1, 0), bevel=.12)     # x как видит игрок: вправо плюс
@K.prop
def ask2_way(m): board(m, 'Way', 'WayD'); bar(m, (0, -3.4), (0, 2.2), 1.9); bar(m, (-3.1, .1), (.35, 3.55), 1.9, y=1.46); bar(m, (3.1, .1), (-.35, 3.55), 1.9, y=1.54)
@K.prop
def ask2_coin(m):
    board(m, 'Rich', 'RichD')
    for x, z, r, y in ((4.7, -.9, 2.7, 1.2), (-4.7, -.9, 2.7, 1.2), (0, .35, 3.4, 1.7)):
        m.cyl((x, y - .5, z), (x, y + .3, z), r, r, 'White', 14, .1); m.cyl((x, y, z), (x, y + .55, z), r * .84, r * .84, 'Gold', 14, .15); m.cyl((x, y + .5, z), (x, y + .62, z), r * .56, r * .56, 'GoldL', 12)
        for dx, dz, q in ((0, -.16, .24), (-.3, .14, .12), (-.1, .32, .12), (.14, .32, .12), (.32, .12, .12)): m.cyl((x + dx * r, y + .6, z + dz * r), (x + dx * r, y + .74, z + dz * r), q * r, q * r, 'GoldD', 7)
@K.prop
def ask2_what(m):
    board(m, 'Vio', 'VioD'); P = [(-2.5, 1.5), (-2.0, 3.0), (-.5, 3.85), (1.2, 3.6), (2.4, 2.3), (2.0, .9), (.8, .25), (.1, -.35), (.05, -.95)]
    def at(s): i = min(int(s * 8), 7); t = s * 8 - i; a, b = P[i], P[i + 1]; return A(-(a[0] + (b[0] - a[0]) * t), 1.5, a[1] + (b[1] - a[1]) * t)
    m.pipe(at, lambda s: .98, ['White'], 'Body', 'round', n=16, sides=7, tip=False); m.ball((2.5, 1.5, 1.5), .98, 'White'); m.ball((-.05, 1.5, -1.0), .98, 'White'); m.ball((-.05, 1.6, -3.5), 1.12, 'White')

def cloud(m, P, seed):
    for i, (x, y, z, r) in enumerate(P):
        q = np.random.default_rng(seed + i).uniform(0, 6, 3)
        orb(m, (x, y, z), (r, r, r * .9), lambda d, n: 'White' if d[2] > .12 else 'Mist' if d[2] > -.5 else 'MistD', 3, lambda v: 1 + .035 * math.sin(3 * v[0] + q[0]) + .035 * math.sin(3 * v[1] + q[1]))
@K.prop
def ask2_cloud_a(m): cloud(m, ((0, 0, .4, 7.2), (6.6, -.8, -1.2, 4.9), (-6.2, .8, -1.0, 5.2)), 3)
@K.prop
def ask2_cloud_b(m): cloud(m, ((-1.6, 0, 1.0, 6.4), (4.6, .6, -.4, 6.0), (-7.4, -.6, -1.6, 4.2)), 11)

DARK, MID, DULL = ('PineD', 'Pine', 'PineL'), ('Pine', 'PineL', 'Lime'), ('PineD', 'PineD', 'Pine')
def low(m, P, B):
    for i, (x, y, r, h, c) in enumerate(P): dome(m, (x, y, -3), r, r * .95, h + 3, c, i + 1, 10)
    for i, (x, y, z, r) in enumerate(B): berry(m, (x, y, z), r, i)
@K.prop
def ask2_low_a(m): low(m, ((0, 0, 7.4, 3.6, DULL), (4.4, -3.6, 4.4, 4.2, DARK), (-4.6, 3.4, 4.0, 3.4, DARK)), ((4.2, -5.6, 3.0, 1.0),))
@K.prop
def ask2_low_b(m): low(m, ((.6, -.4, 7.6, 3.2, DULL), (-3.4, -2.6, 4.8, 4.4, DARK), (4.8, 4.0, 3.6, 3.0, DARK)), ())
@K.prop
def ask2_low_c(m): low(m, ((-.4, .6, 7.2, 3.6, DULL), (2.8, 3.0, 4.6, 4.3, DARK)), ())

def bush(m, P, canes, B):
    for i, (x, y, z, r, h, c) in enumerate(P): dome(m, (x, y, z), r, r * .96, h, c, i + 1, 11, (3, -4))
    for i, (yaw, l, h) in enumerate(canes):      # плеть дугой, на конце листья и ягода
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); at = lambda t: A(c * l * t, s * l * t, h * math.sin(math.pi * (.12 + .62 * t)))
        m.pipe(at, lambda t: .3 - .12 * t, ['Bark'], 'Body', 'cane%d' % i, n=6, sides=5, tip=False); e = at(1.0); sprig(m, tuple(at(.72)), yaw - 60, 2.4, .85, 2, i); sprig(m, tuple(e), yaw, 2.6, .9, 3, i); berry(m, tuple(e + A(c * .6, s * .6, -1.3)), 1.15, i)
    for i, (x, y, z, r) in enumerate(B): berry(m, (x, y, z), r, i + 5)
@K.prop
def ask2_bush_a(m): bush(m, ((0, .6, -1, 6.4, 6.6, DARK), (-1.2, 1.4, 3.4, 5.0, 6.0, DARK), (.8, .8, 7.0, 3.6, 4.8, MID)), ((-100, 7.2, 11.4), (-35, 6.6, 8.6), (200, 6.6, 9.4)), ((2.2, -5.4, 2.8, 1.15), (-3.6, -4.2, 4.6, 1.1), (1.2, -3.8, 7.0, 1.15)))
@K.prop
def ask2_bush_b(m): bush(m, ((.4, .4, -1, 6.6, 5.6, DARK), (1.6, 1.2, 2.8, 4.8, 5.6, MID), (-2.6, .2, 2.6, 3.8, 4.6, DARK)), ((-70, 7.2, 9.6), (-140, 6.8, 8.0), (-10, 6.4, 10.4)), ((-2.6, -5.2, 2.6, 1.15), (3.2, -4.6, 3.8, 1.1), (1.8, -3.2, 6.4, 1.15)))
@K.prop
def ask2_cane(m):
    at = lambda t: A(-2.7 + 5.4 * t, 0, .5 * math.sin(math.pi * t)); m.pipe(at, lambda t: .2 - .07 * t, ['Bark'], 'Body', 'cane', n=6, sides=5, tip=False)
    for i, t in enumerate((.12, .34, .66, .86)): sprig(m, tuple(at(t)), 90 if i % 2 else -90, 1.7, .6, 2, i)
    sprig(m, tuple(at(1)), 0, 1.8, .6, 3, 1)
    for i, (t, y) in enumerate(((.24, -.35), (.8, .3), (.98, -.4))): berry(m, tuple(at(t) + A(0, y, -.85)), .72, i)
@K.prop
def ask2_leaf(m):      # сорванный лист: летит кувырком
    m.leaf((-1.1, 0, 0), 0, 2.2, .7, .3, ('Lime', 'PineL', 'Pine'), .4)
@K.prop
def ask2_blot(m):      # ягодная кашица комком радиусом 1: наружу смотрит +Z, нижняя половина утоплена в морду
    orb(m, (0, 0, 0), (1, 1, .3), lambda d, n: 'JuiL' if d[2] > .62 or math.sin(5 * d[0] + 2) * math.sin(4 * d[1]) > .55 else 'Jui', 2, lambda v: 1 + .2 * math.sin(3 * math.atan2(v[1], v[0]) + 1) + .1 * math.sin(5 * math.atan2(v[1], v[0])))
@K.prop
def ask2_berry(m): berry(m, (0, 0, 0), .75, 2)

def face(m, color, pts, out, group='hard'):
    for i in range(1, len(pts) - 1):
        q = [pts[0], pts[i], pts[i + 1]]; n = np.cross(q[1] - q[0], q[2] - q[0])
        if np.linalg.norm(n) > 1e-7: m.t.append([color, np.array(q if n @ out > 0 else [q[0], q[2], q[1]]), [{'Body': 1.0}] * 3, group])
@K.prop
def ask2_chest(m):
    m.box((0, 0, 1.75), (6.1, 4.1, 3.0), 'Bark', bevel=.35)
    for x in (-2.0, -.7, .7, 2.0):
        for y in (2.04, -2.04): m.box((x, y, 1.75), (.34, .24, 2.7), 'BarkD', bevel=0)
    for x in (2.75, -2.75):
        for y in (1.75, -1.75): m.beam((x * .95, y * .95, .7), (x * 1.32, y * 1.42, -.05), 1.0, 1.0, 'BarkD', bevel=.15); m.box((x * 1.06, y * 1.1, 1.8), (.8, .8, 2.9), 'Gold', bevel=.14, taper=(1.12, 1.1))
    for y in (2.1, -2.1): m.box((0, y, 3.2), (6.7, .55, .5), 'Gold', bevel=.1)
    for x in (3.05, -3.05): m.box((x, 0, 3.2), (.56, 3.6, .5), 'Gold', bevel=.1)
    m.box((0, 0, 3.08), (5.6, 3.7, .1), 'BarkD', bevel=0); m.stone((-1.7, -2.1, .5), (1.2, .6, .5), 'Moss', 3, 12, top='Lime', topn=.5); m.lathe([(.8, 0), (.72, .25), (.25, .4)], ['Cream', 'Cap'], (3.2, .6, 1.4), (0, 20, 0), 7)
@K.prop
def ask2_lid(m):
    arc = [(math.cos(math.radians(t)) * 2.3, math.sin(math.radians(t)) * 1.75) for t in (0, 32, 64, 90, 116, 148, 180)]
    def half(x0, x1, k, col):
        V = [A(x, y * k, max(0, h) * k) for x in (x0, x1) for y, h in arc]; n = len(arc)
        for i in range(n - 1): face(m, col(i), [V[i], V[i + 1], V[n + i + 1], V[n + i]], (V[i] + V[i + 1]) * A(0, 1, 1))
        for s, o in ((V[:n], x0), (V[n:], x1)): face(m, col(-1), s, A(1 if o > (x0 + x1) / 2 else -1, 0, 0))
        face(m, col(-2), [V[0], V[n - 1], V[2 * n - 1], V[n]], A(0, 0, -1))
    half(-3.0, 3.0, 1.0, lambda i: 'BarkD' if i == -2 else 'Wood' if i == -1 else ('Bark', 'BarkL')[i % 2])
    for x in (-2.95, 2.95): half(x - .34, x + .34, 1.09, lambda i: 'Gold')
    for y in (2.3, -2.3): m.box((0, y, .12), (6.5, .4, .5), 'Gold', bevel=.1)
    m.cyl((0, -2.35, -.15), (0, -2.75, -.15), .98, .9, 'Gold', 10); m.cyl((0, -2.7, -.15), (0, -2.85, -.15), .62, .62, 'Vio', 10)
    m.stone((-1.2, .5, 1.72), (1.7, 1.2, .45), 'Moss', 5, 14, flat=-.3, top='Lime', topn=.7); shroom(m, (.9, .2, 1.6), .8, .95, (0, 8)); shroom(m, (2.0, .7, 1.4), .5, .6, (0, 16))
    m.turn(0, (0, 0, 0), (0, -2.3, 0))
@K.prop
def ask2_fill(m):
    rnd = np.random.default_rng(4); m.puff((0, 0, 0), (2.7, 1.75, .8), ['GoldD', 'Gold'], 10, border=(1,), low=0, n=2, wob=.05, seed=3)
    for k in range(15):
        a = k * 2.4; r = ((k + .3) / 15) ** .5; x, y = 2.45 * r * math.cos(a), 1.5 * r * math.sin(a); d = unit(A(x * .16, y * .25, 1) + rnd.normal(0, .3, 3)); o = A(x, y, .85 - .7 * r * r)
        m.cyl(o - d * .1, o + d * .12, .68, .68, lambda c, v, d=d: 'GoldL' if v @ d > .9 else 'GoldD', 9); m.cyl(o + d * .1, o + d * .15, .42, .42, 'Gold', 6)
    m.stone((-1.5, -1.0, .6), (.42, .36, .46), 'Vio', 5, 10, flat=-9)
K.done()
