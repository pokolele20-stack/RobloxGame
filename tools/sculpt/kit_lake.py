"""Ледяное озеро лагеря. Главная мысль: каток, который нашли в лесу. Снежный вал с фонарями на верёвке, ворота из двух полосатых столбов с коньком, под синим льдом видно дно и тень рыбины.
Берег считается той же формулой, что Lake.edge в src/shared/Lake.luau. Перед в -Y, земля z = 0, верх льда z = .5."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('lake', {'Snow': '#F8FCFF', 'Snow2': '#D3E6FC', 'Snow3': '#A9CBF3', 'IceA': '#7CCBF4', 'IceB': '#69BEEE', 'IceC': '#8FD8F8', 'IceD': '#58B1E8', 'White': '#FFFFFF', 'Deep': '#0E2A66', 'Deep2': '#143C86', 'Deep3': '#1D55A6', 'Deep4': '#2C74C4', 'Weed': '#1B7F86', 'Log': '#A9653A', 'Log2': '#CF8D4E', 'End': '#F4D08F', 'Dark': '#3E2A3E', 'Red': '#EE3F52', 'Red2': '#AE264C', 'Gold': '#FFC53A', 'Rope': '#EAD09A', 'Steel': '#DCE8F6', 'Steel2': '#8FA6C8',
    'Fish': '#3F9FD8', 'Fish2': '#2B6FB4', 'Belly': '#FFE9C4', 'Lip': '#FF8D7C', 'Lip2': '#D9526A', 'Stone': '#8C9ABA', 'Glow': '#FFB347', 'GlowWarm': '#FFE08A', 'GlowIce': '#8CF4FF'})
pi, sin, cos = math.pi, math.sin, math.cos
def at(x, z, y=0.0): return A(-x, z, y)     # точка озера в осях лепки
def edge(a): return 52 + 3.5 * sin(2 * a + .5) + 2.5 * sin(3 * a + 2.1)
HOLE = (-21, 28)
GATES = ((0, 9), (-1.05, 7))
def wrap(a): return (a + pi) % (2 * pi) - pi
def gate(a): return min(max(0, min(1, (abs(wrap(a - g)) * 50 - w) / 4)) for g, w in GATES)     # 0 в проходе, 1 на валу
def polar(a, r, y=0.0): return at(r * cos(a), r * sin(a), y)
def drift(m, p, size, seed=1): m.puff(tuple(p), size, lambda i, j, q, v: 'Snow' if v[2] > .45 else 'Snow2', 9, low=-.12, n=3, wob=.13, seed=seed)
def pole(m, p, h, r=.5):
    p = A(*p)
    for i in range(6): m.cyl(p + A(0, 0, h * i / 6), p + A(0, 0, h * (i + 1) / 6), r * (1 - .03 * i), r * (1 - .03 * (i + 1)), ('Red', 'White')[i % 2], 8)
    m.puff(tuple(p + A(0, 0, h)), (r * 1.5, r * 1.5, r * 1.3), ['Snow'], 8, low=-.2, n=3)
def bulbs(m, a, b, sag, n, k=1.0):
    a, b = A(*a), A(*b); P = [a + (b - a) * u - A(0, 0, 4 * sag * u * (1 - u)) for u in np.linspace(0, 1, n + 1)]
    for i, (p, q) in enumerate(zip(P, P[1:])): m.cyl(p, q, .08, .08, 'Dark', 4); (i and m.ball(p - A(0, 0, .5 * k), .42 * k, ('GlowWarm', 'Glow', 'GlowIce')[i % 3])) or None
def skate(m, k=1.0, c=('Red', 'Red2', 'White')):
    """Ботинок с лезвием: носок в -Y."""
    n0 = len(m.t)
    m.puff((0, .1, .75), (.62, 1.15, .75), [c[0]], 10, low=-.35, n=4); m.puff((0, .62, 1.0), (.58, .62, 1.75), lambda i, j, p, v: c[0], 10, low=-.3, n=4); m.lathe([(.66, 0), (.74, .16), (.66, .34), (.4, .36)], [c[2]], (0, .62, 2.35), sides=10, group='round')
    for i in range(3): m.beam((-.34, -.3 + .2 * i, 1.42 + .28 * i), (.34, -.3 + .2 * i, 1.42 + .28 * i), .14, .1, c[2], bevel=0)
    blade(m); m.turn(n0, k=k)
def blade(m):
    """Лезвие с завитком на носу, ремни держат стойки."""
    m.box((0, 0, .06), (.13, 2.0, .18), 'Steel', bevel=.03); P = [(0, -1.0, .06), (0, -1.28, .1), (0, -1.45, .28), (0, -1.36, .47), (0, -1.18, .45)]; [m.beam(a, b, .13, .13, 'Steel', up=(1, 0, 0), bevel=0) for a, b in zip(P, P[1:])]
    for y in (-.55, .55): m.box((0, y, .22), (.2, .26, .2), 'Steel2', bevel=.03); m.box((0, y, .33), (.7, .4, .08), 'Gold', bevel=.02)

@K.prop
def lake_bank(m):
    """Вал вокруг льда: гребень то выше, то ниже, внутри синеватый срез, снаружи пологий снег. Два прохода с дощатым спуском."""
    n = 132; rnd = np.random.default_rng(4); ph = rnd.uniform(0, 6.28, 5); G = []
    lump = lambda a: 1 + .16 * sin(7 * a + ph[0]) + .13 * sin(13 * a + ph[1]) + .1 * sin(22 * a + ph[2])
    for d, h, w in ((-2.6, .47, 0), (-1.4, .62, .4), (-1.0, 1.7, 1), (.2, 2.6, 1), (1.9, 2.75, 1), (3.8, 1.75, .8), (6.2, .55, .4), (8.6, -.1, 0)):
        row = []
        for j in range(n):
            a = 2 * pi * j / n; g = gate(a); k = lump(a) if w else 1; low = max(-.1, .54 - .09 * max(0, d + 2)); y = low + (h * (1 + (k - 1) * w) - low) * g
            row.append(polar(a, edge(a) + d + (.5 * sin(17 * a + d) * w), y))
        G.append(row)
    m.net(G, lambda i, j, p, v: ('Snow3', 'Snow2', 'Snow', 'Snow', 'Snow', 'Snow2' if j % 5 == 0 else 'Snow', 'Snow')[i] if gate(2 * pi * j / n) > .5 else 'Snow2' if i < 2 else 'Snow', 'round', loop=True)
    if m.t[0][1].size and np.cross(m.t[0][1][1] - m.t[0][1][0], m.t[0][1][2] - m.t[0][1][0])[2] < 0:
        for t in m.t: t[1] = t[1][[0, 2, 1]]
    # бугры, камни, синие торосы
    for i in range(26):
        a = 2 * pi * (i + .3 * rnd.uniform(-1, 1)) / 26
        if gate(a) < 1: continue
        k = rnd.uniform(.7, 1.35); drift(m, polar(a, edge(a) + rnd.uniform(.9, 3.4), 1.3), (3.1 * k, 2.6 * k, 2.1 * k), i)
        if i % 4 == 1: m.stone(tuple(polar(a + .05, edge(a) + 5.2, .5)), (1.7 * k, 1.4 * k, 1.8 * k), 'Stone', i, 14, top='Snow', topn=.5)
        if i % 3 == 0:
            for q in range(3): p = polar(a + .045 * (q - 1), edge(a) - 1.1, .4); u = unit(polar(a, 1)) * -.55; m.cyl(p, p + A(0, 0, 1.5 + .8 * (q == 1)) + u, .55, .06, ('IceA', 'IceC')[q % 2], 5)
    for g, w in GATES:
        for s in range(5):     # дощатый спуск
            r = edge(g) - 1.2 + 2.0 * s; o = polar(g, r, .54 - .05 * s); x = unit(polar(g + pi / 2, 1)); m.beam(o - x * (w - .8 + .3 * (s % 2)), o + x * (w - .8), 1.75, .3, ('Log2', 'Log')[s % 2], bevel=.06)
        for s in (1, -1): p = polar(g, edge(g) + 1.4) + unit(polar(g + pi / 2, 1)) * s * (w + .6); drift(m, p, (2.0, 2.0, 1.3), 5 + s); pole(m, p, 11.5 if g == 0 else 9.5, .62)
    # ворота к площади: перекладина, на ней большой конёк и флажки
    x = unit(polar(pi / 2, 1)); o = polar(0, edge(0) + 1.4, 11.2); a, b = o - x * 10.6, o + x * 10.6; mid = (a + b) / 2 + A(0, 0, 2.4)
    P = [a, a * .72 + b * .28 + A(0, 0, 1.8), mid, a * .28 + b * .72 + A(0, 0, 1.8), b]; [m.cyl(p, q, .5, .5, ('Red', 'White', 'Red', 'White')[i], 8) for i, (p, q) in enumerate(zip(P, P[1:]))]
    n0 = len(m.t); skate(m, 2.5); m.turn(n0, (0, 0, 0), (0, 0, 0)); m.turn(n0, (0, 0, 0), tuple(mid + A(0, 0, .55)))
    for i in range(1, 10):
        u = i / 10; p = a + (b - a) * u + A(0, 0, 1.0 - 4.2 * u * (1 - u) + 1.6 * sin(pi * u)); m.faces([p + x * .75, p - x * .75, p - A(0, 0, 1.7), p + A(.12, 0, 0) + x * .75, p + A(.12, 0, 0) - x * .75, p + A(.12, 0, 0) - A(0, 0, 1.7)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (0, 2, 5, 3)], ('Gold', 'White', 'IceD')[i % 3])
    # скамья с обувью и коньками у ворот, лопата в сугробе
    n0 = len(m.t); [m.box((s * 2.6, 0, .75), (.8, 1.7, 1.5), 'Log', bevel=.1) for s in (1, -1)]; m.box((0, 0, 1.65), (7.4, 2.0, .42), 'Log2', bevel=.1); m.puff((-2.4, .1, 1.86), (1.0, .8, .3), ['Snow'], 8, low=0, n=2)
    n1 = len(m.t); skate(m, .85, ('IceC', 'IceD', 'White')); m.turn(n1, (0, 0, 20), (1.2, -.1, 1.95)); n1 = len(m.t); skate(m, .85, ('IceC', 'IceD', 'White')); m.turn(n1, (0, 0, -14), (2.5, 0, 1.95))
    m.turn(n0, (0, 0, -90), tuple(polar(-.27, edge(-.27) + 9.5)))
    p = polar(.28, edge(.28) + 5, 0); m.cyl(p, p + A(.6, 0, 6.2), .2, .2, 'Log2', 7); m.box(tuple(p + A(.72, 0, 6.5)), (1.4, .3, .3), 'Red', bevel=.08); drift(m, p, (2.4, 2.2, 1.7), 31)

@K.prop
def lake_lights(m):
    """Столбики на валу и нить фонариков по кругу. В проходах висит выше."""
    R = []     # от прохода до прохода: столбики у самых ворот, над проходом нити нет
    for (g, w), (h, v) in ((GATES[0], GATES[1]), (GATES[1], GATES[0])):
        a = g + (w + 4.5) / 50; b = h - (v + 4.5) / 50; b += 2 * pi if b < a else 0; n = max(1, round((b - a) * 52 / 21)); R.append([a + (b - a) * i / n for i in range(n + 1)])
    for run in R:
        P = []
        for a in run: h = 7.6; p = polar(a, edge(a) + 2.2, 1.2); m.cyl(p, p + A(0, 0, h), .32, .24, 'Log', 7); m.box(tuple(p + A(0, 0, h - .6)), (.62, .62, .3), 'Red', bevel=.05); m.puff(tuple(p + A(0, 0, h)), (.55, .55, .45), ['Snow'], 7, low=-.2, n=2); P.append(p + A(0, 0, h - .3))
        for p, q in zip(P, P[1:]): bulbs(m, p, q, 1.7, 9, 1.15)

@K.prop
def lake_bed(m):
    """Дно под льдом: тёмная середина, к берегу светлее, камни и водоросли плашмя."""
    n = 72; G = [[polar(2 * pi * j / n, (edge(2 * pi * j / n) - 1.0) * k + (1.4 * sin(5 * 2 * pi * j / n + k * 9) if 0 < k < 1 else 0), .07) for j in range(n)] for k in (1, .87, .7, .48, 0)]
    m.net(G, ['Deep4', 'Deep3', 'Deep2', 'Deep'], 'flat', loop=True)
    if np.cross(m.t[0][1][1] - m.t[0][1][0], m.t[0][1][2] - m.t[0][1][0])[2] < 0:
        for t in m.t: t[1] = t[1][[0, 2, 1]]
    rnd = np.random.default_rng(8)
    for i in range(34):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(.35, .93); p = polar(a, edge(a) * r, .07); s = rnd.uniform(.8, 2.4); c = 'Deep4' if r < .7 else 'Deep3'
        if i % 2: m.cyl(p, p + A(0, 0, .03), s, s * .9, c, 7)
        else:
            for q in range(4): t = rnd.uniform(0, 6.28); m.beam(p, p + A(cos(t), sin(t), 0) * s * 1.7, .42, .04, 'Weed', bevel=0)

@K.prop
def lake_ice(m):
    """Лёд: крупные льдины-грани трёх синих тонов, у берега светлее. Полупрозрачный, поэтому без изнанки и бортика."""
    from scipy.spatial import Delaunay
    rnd = np.random.default_rng(12); P = [(0, 0)]
    for r, n in ((7, 7), (14.5, 12), (22, 17), (30, 22), (38, 27), (45, 31)):
        P += [((r + rnd.uniform(-2, 2)) * cos(2 * pi * (j + .5 * rnd.uniform(-1, 1)) / n + r), (r + rnd.uniform(-2, 2)) * sin(2 * pi * (j + .5 * rnd.uniform(-1, 1)) / n + r)) for j in range(n)]
    P += [((edge(2 * pi * j / 60) - .9) * cos(2 * pi * j / 60), (edge(2 * pi * j / 60) - .9) * sin(2 * pi * j / 60)) for j in range(60)]; P = [q for q in P if math.dist(q, HOLE) > 4.4] + [(HOLE[0] + 3.2 * cos(2 * pi * j / 14), HOLE[1] + 3.2 * sin(2 * pi * j / 14)) for j in range(14)]
    for i, s in enumerate(Delaunay(np.array(P)).simplices):
        c = sum(np.array(P[k]) for k in s) / 3
        if math.dist(c, HOLE) < 3.0 or math.hypot(*c) > edge(math.atan2(c[1], c[0])) - .9: continue
        q = np.array([at(P[k][0], P[k][1], .5) for k in s]); q = q if np.cross(q[1] - q[0], q[2] - q[0])[2] > 0 else q[[0, 2, 1]]; f = math.hypot(*c) / edge(math.atan2(c[1], c[0])); k = rnd.random() + (f - .5) * .7
        m.t.append(['IceD' if k < .3 else 'IceB' if k < .62 else 'IceA' if k < .95 else 'IceC', q, [{'Body': 1.0}] * 3, 'ice%d' % i])

def flat(m, P, w0, w1, c, y=.53):
    """Лента по льду: трещина, след лезвия."""
    P = [A(*p) for p in P]; L, R = [], []
    for i, p in enumerate(P): d = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]); w = w0[i] if w1 is None else w0 + (w1 - w0) * i / (len(P) - 1); n = A(-d[1], d[0], 0) * w; L.append(p + n + A(0, 0, y - p[2])); R.append(p - n + A(0, 0, y - p[2]))
    n0 = len(m.t); m.net([L, R], c, 'flat')
    for t in m.t[n0:]:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
@K.prop
def lake_frost(m):
    """Рисунок на льду: звезда посередине (на ней крутятся), два круга, старая колея дугами, надутый ветром снег у берега."""
    for r, w in ((8.6, .16), (9.5, .34)): flat(m, [polar(2 * pi * i / 48, r) for i in range(49)], w, w, 'White')
    for i in range(6):
        a = i * pi / 3; flat(m, [polar(a, .4), polar(a, 7.9)], .3, .14, 'White')
        for r, l in ((3.0, 1.5), (5.0, 1.9), (6.7, 1.1)): [flat(m, [polar(a, r), polar(a, r) + unit(polar(a + s * .9, 1)) * l], .2, .08, 'White') for s in (1, -1)]
    rnd = np.random.default_rng(21); n = 0
    while n < 10:     # старая колея коньков: каждая одной дугой, у половины рядом вторая нога
        a = rnd.uniform(0, 6.28); r = rnd.uniform(14, 42); t = rnd.uniform(0, 6.28); Q = [polar(a, r)]; bend = rnd.choice((-1, 1)) * rnd.uniform(.05, .13); wave = rnd.uniform(-.07, .07); L = rnd.integers(14, 24)
        for k in range(L): t += bend + wave * sin(2 * pi * k / L); Q.append(Q[-1] + A(cos(t), sin(t), 0) * 1.1)
        if not all(math.hypot(q[0], q[1]) < 46 and math.dist((-q[0], q[1]), HOLE) > 7 and math.hypot(q[0], q[1]) > 10.5 for q in Q): continue
        n += 1; w = [.03 + .1 * sin(pi * k / L) for k in range(L + 1)]; flat(m, Q, w, None, 'Snow2')
        if n % 2: N = [unit(Q[min(k + 1, L)] - Q[max(k - 1, 0)]) for k in range(L + 1)]; flat(m, [q + A(-d[1], d[0], 0) * (.75 + .25 * sin(k * .5)) for k, (q, d) in enumerate(zip(Q, N))][2:-3], w[2:-3], None, 'Snow2')
    for i in range(30):
        a = 2 * pi * (i + .5 * rnd.uniform(-1, 1)) / 30; r = edge(a) - rnd.uniform(1.6, 3.4); k = rnd.uniform(1.4, 3.4); n = 9; o = polar(a, r, .52); x, y = unit(polar(a, 1)), unit(polar(a + pi / 2, 1))
        G = [[o + (x * cos(-2 * pi * j / n) * 1.3 + y * sin(-2 * pi * j / n) * 3.0) * k * .7 * q * (1 + .22 * sin(3 * j + i)) + A(0, 0, .26 * (1 - q)) for j in range(n)] for q in (1, .6, 0)]; n0 = len(m.t); m.net(G, ['Snow2', 'Snow'], 'round', loop=True)
        for t in m.t[n0:]:
            if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]

@K.prop
def lake_hole(m):
    """Лунка: кольцо битого льда и снега, чёрная вода, рядом ведро с рыбьим хвостом и ледобур."""
    m.lathe([(0, .3), (3.3, .3)][::-1], ['Deep'], (0, 0, 0), sides=16)
    for t in m.t:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
    for i in range(13): a = 2 * pi * i / 13; k = 1 + .25 * sin(5 * i); m.stone((3.75 * cos(a), 3.75 * sin(a), .62), (1.05 * k, .8 * k, .55 * k), ('IceC', 'Snow2', 'IceA')[i % 3], i, 12, (0, 0, math.degrees(a)), top='Snow', topn=.5)
    b = at(2.6, 6.6, .5); m.lathe([(1.0, 0), (1.35, 1.9), (1.5, 1.95), (1.5, 2.15), (1.25, 2.15), (1.15, 1.6), (0, 1.6)], ['IceD', 'Red', 'Red', 'Red2', 'Red2', 'Deep3'], tuple(b), sides=12, group='round')
    n0 = len(m.t); small(m, 1.2); m.turn(n0, (90, 0, 20), tuple(b + A(.2, 0, 1.7)))
    b = at(-4.2, 5.9, .5); m.cyl(b, b + A(0, 0, 6.4), .16, .16, 'Steel2', 6); m.beam(b + A(0, 0, 4.6), b + A(1.3, 0, 4.9), .24, .24, 'Red'); m.beam(b + A(1.3, 0, 4.8), b + A(1.3, 0, 6.0), .3, .3, 'Log2'); m.ball(tuple(b + A(0, 0, 6.5)), .36, 'Red'); drift(m, b, (1.4, 1.3, .8), 6)
    for i in range(7): a = i * 2.4; m.beam(b + A(.55 * cos(a), .55 * sin(a), .7 + .3 * i), b + A(.55 * cos(a + 1.6), .55 * sin(a + 1.6), .9 + .3 * i), .5, .08, 'Steel', bevel=0)

@K.prop
def lake_seat(m):
    """Чурбак с подушкой, верх подушки на высоте 1.15."""
    m.cyl((0, 0, 0), (0, 0, .85), 1.5, 1.36, 'Log', 16, bevel=.1); m.puff((0, 0, .84), (1.4, 1.4, .32), lambda i, j, p, v: ('Red', 'White')[j // 2 % 2], 12, low=-.2, n=3); m.ball((0, 0, 1.15), (.2, .2, .1), 'Gold'); drift(m, (.9, 1.0, 0), (1.2, 1.0, .5), 3)

@K.prop(nodes={'Tip': (0, -2.6, .12)})
def lake_rod(m):
    """Удочка: ноль в правой ладони, удилище вперёд (-Y), катушка снизу. Конец гнётся отдельным узлом."""
    m.cyl((0, .9, 0), (0, -.9, 0), .15, .13, 'Rope', 7); m.ball((0, .95, 0), .2, 'Red'); P = [(0, -.9, 0), (0, -2.6, .12), (0, -4.2, .36), (0, -5.6, .76)]; [m.cyl(a, b, .1 - .02 * i, .08 - .02 * i, ('Log2', 'Log')[i % 2], 6, bone='Tip' if i else 'Body') for i, (a, b) in enumerate(zip(P, P[1:]))]
    m.cyl((-.16, -1.25, -.3), (.16, -1.25, -.3), .28, .28, 'Red', 9, bevel=.05); m.cyl((.16, -1.25, -.3), (.42, -1.25, -.3), .06, .06, 'Steel', 5); m.ball((.45, -1.25, -.12), .11, 'Gold')
@K.prop
def lake_float(m):
    """Поплавок."""
    m.puff((0, 0, 0), (.36, .36, .36), ['Red'], 9, low=-.05, n=3); m.puff((0, 0, 0), (.36, .36, .36), ['White'], 9, (180, 0, 0), low=0, n=3); m.cyl((0, 0, .3), (0, 0, .85), .06, .04, 'Gold', 5)

def small(m, k=1.0):
    """Рыбёшка носом в -Y, глаза навыкате."""
    n0 = len(m.t); m.puff((0, -.05, 0), (.42, .6, 1.15), lambda i, j, p, v: 'Belly' if v[1] < -.35 else 'Fish' if v[1] < .5 else 'Fish2', 9, (90, 0, 0), low=-.92, n=6)
    m.net([[A(0, .75, .12), A(0, .75, -.12)], [A(0, 1.5, .62), A(0, 1.5, -.62)]], 'Red', 'tail'); m.net([[A(0, .75, -.12), A(0, .75, .12)], [A(0, 1.5, -.62), A(0, 1.5, .62)]], 'Red', 'tail2'); m.faces([(0, -.3, .5), (0, .55, .42), (0, .35, 1.0), (.05, .1, .5)], [(0, 1, 2), (0, 2, 3), (1, 2, 3), (0, 1, 3)], 'Red')
    for s in (1, -1): m.ball((s * .3, -.62, .2), (.17, .2, .2), 'White'); m.ball((s * .41, -.68, .2), (.08, .1, .11), 'Dark'); m.faces([(s * .34, -.1, -.1), (s * .75, .2, -.3), (s * .36, .25, -.12), (s * .4, .1, -.05)], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (0, 2, 3)], 'Red')
    m.lathe([(.2, 0), (.26, .08), (.16, .16)], ['Lip'], (0, -1.18, -.02), (90, 0, 0), 9, group='round'); m.turn(n0, k=k)
@K.prop
def lake_fish(m): small(m)

def tube(m, P, R, c, sides=10, bone='Body', group='round', flat=1.0, loop=False):
    """Мягкая труба по точкам: губа, валенок. R радиус в каждой точке, 0 закрывает конец."""
    P = [A(*p) for p in P]; n = len(P); D = [unit(P[(i + 1) % n if loop else min(i + 1, n - 1)] - P[(i - 1) % n if loop else max(i - 1, 0)]) for i in range(n)]; x = unit(np.cross(D[0], A(.13, .21, 1) if abs(D[0][2]) < .9 else A(1, 0, .1))); G = []
    for i, (p, d) in enumerate(zip(P, D)): x = unit(x - d * (x @ d)); u = np.cross(d, x); G.append([p + (x * cos(t) + u * sin(t) * flat) * R[i] for t in (2 * pi * j / sides for j in range(sides))])
    if loop: G.append(G[0])
    n0 = len(m.t); m.net(G, c, group, bone, loop=True); t = m.t[n0 + sides]; k = (len(G) // 2); mid = t[1].mean(0); near = min(P, key=lambda p: np.linalg.norm(p - mid))
    if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ (mid - near) < 0:
        for t in m.t[n0:]: t[1] = t[1][[0, 2, 1]]
@K.prop
def lake_boot(m):
    """Старый валенок: заплатка, дыра на носке, на голенище красный кант."""
    tube(m, [(0, .62, 3.2), (0, .6, 2.4), (0, .58, 1.6), (0, .42, .95), (0, -.1, .66), (0, -.8, .62), (0, -1.5, .6), (0, -1.95, .58), (0, -2.1, .57)], [.98, .92, .88, .92, .82, .78, .74, .48, .02], lambda i, j, p, v: 'Stone', 14)
    tube(m, [(.98 * cos(2 * pi * i / 14), .62 + .98 * sin(2 * pi * i / 14), 3.2) for i in range(14)], [.24] * 14, 'Red', 7, loop=True, group='rim'); m.lathe([(.9, 0), (0, .01)], ['Dark'], (0, .62, 3.12), sides=12); m.box((0, -.55, .06), (1.35, 3.0, .16), 'Dark', bevel=.05)
    m.box((.86, .3, 1.9), (.16, .8, .8), 'Gold', (0, 0, -16), bevel=.04); [m.beam((.97, .1 + .26 * i, 2.2), (.95, .1 + .26 * i, 2.42), .07, .07, 'Dark', bevel=0) for i in range(3)]; m.ball((-.2, -2.0, .72), (.36, .16, .3), 'Dark'); m.ball((-.16, -2.1, .68), (.2, .14, .17), 'Lip'); m.ball((-.7, -1.0, 1.12), (.3, .3, .14), 'Weed'); m.ball((-.45, -1.2, 1.2), (.22, .2, .12), 'Weed')

BIG = {'Jaw': (0, -2.4, 3.0), 'Tail': (0, 4.6, 4.2), 'FinL': (3.2, -.4, 3.4), 'FinR': (-3.2, -.4, 3.4), 'LidL': (1.75, -3.2, 6.35), 'LidR': (-1.75, -3.2, 6.35), 'Hat': (0, -.6, 7.8), 'Pout': (0, -4.6, 3.8)}
@K.prop(nodes=BIG)
def lake_big(m):
    """Хозяйка озера: пузатая рыбина с губами-подушками, веками и шапкой с помпоном, стянутой у рыбака. Нос в -Y, длина 15, центр тела z = 4.2."""
    n = 24; Y = [(-5.0, 1.3, 1.1, 4.0), (-4.7, 2.0, 1.7, 4.05), (-4.0, 2.8, 2.5, 4.15), (-3.0, 3.4, 3.2, 4.25), (-1.8, 3.8, 3.75, 4.3), (-.5, 3.95, 3.95, 4.3), (.8, 3.7, 3.8, 4.3), (2.0, 3.1, 3.4, 4.25), (3.1, 2.3, 2.7, 4.2), (4.1, 1.5, 1.95, 4.2), (4.9, .95, 1.4, 4.2)]
    def skin(i, j, p, v):
        t = 2 * pi * (j + .5) / n; s = sin(t)
        return 'Belly' if s < -.42 else 'Fish2' if s > .86 or i in (3, 5, 7) and s > .05 + .3 * abs(cos(t)) else 'Fish'
    G = [[A(w * cos(2 * pi * j / n), y, z + h * sin(2 * pi * j / n)) for j in range(n)] for y, w, h, z in Y]; m.net(G, skin, 'body', loop=True)
    if np.cross(m.t[0][1][1] - m.t[0][1][0], m.t[0][1][2] - m.t[0][1][0]) @ (m.t[0][1].mean(0) - A(0, 0, 4.2)) < 0:
        for t in m.t: t[1] = t[1][[0, 2, 1]]
    m.lathe([(0, 0), (2.2, .02)], ['Dark'], (0, -4.86, 3.8), (90, 0, 0), 16)
    for sgn, z, w, r, bone in ((1, 4.0, 2.1, .72, 'Body'), (-1, 3.45, 2.2, .84, 'Jaw')): U = np.linspace(-.12, pi + .12, 13); tube(m, [(w * cos(a), -4.75 - .75 * max(0, sin(a)), z + sgn * .78 * max(0, sin(a)) ** .8) for a in U], [r * (.45 + .6 * max(0, sin(a)) ** .6) * (0.15 if i in (0, 12) else 1) for i, a in enumerate(U)], ['Lip'], 10, bone, 'lip')
    m.puff((0, -3.4, 3.0), (2.3, 1.7, 1.75), ['Belly'], 14, (180, 0, 0), low=-.05, n=5, bone='Jaw'); [m.box((x, -5.05, 3.55), (.55, .3, .75), 'White', bevel=.1, taper=(.8, .7), bone='Jaw') for x in (-.42, .42)]
    # Поцелуй: губы вытягиваются уточкой, широкий короткий конус вниз и вперёд, на конце две губки сердечком.
    P = [A(0, -4.3, 4.05), A(0, -5.3, 4.05), A(0, -6.05, 3.95), A(0, -6.65, 3.62), A(0, -7.1, 3.15), A(0, -7.35, 2.9)]; S = [(1.9, .8), (1.85, .85), (1.5, .8), (1.12, .7), (.84, .6), (.7, .46)]; D = [unit(P[min(i + 1, 5)] - P[max(i - 1, 0)]) for i in range(6)]; ex = A(1, 0, 0); n0 = len(m.t)
    m.net([[p + ex * (w * cos(2 * pi * j / 16)) + np.cross(ex, d) * (h * sin(2 * pi * j / 16)) for j in range(16)] for p, d, (w, h) in zip(P, D, S)], lambda i, j, p, v: 'Lip2' if i == 4 else 'Lip', 'pout', 'Pout', loop=True)
    t = m.t[n0 + 32][1]
    if np.cross(t[1] - t[0], t[2] - t[0]) @ (t.mean(0) - P[2]) < 0:
        for t in m.t[n0:]: t[1] = t[1][[0, 2, 1]]
    e = D[5]; u = np.cross(ex, e); u = u * np.sign(u[2]); o = P[5] + e * .12
    for sg in (1, -1): U = np.linspace(-.1, pi + .1, 11); tube(m, [o + ex * .74 * cos(a) + u * sg * (.36 * max(0, sin(a)) ** .7 - (.11 * math.exp(-((a - pi / 2) / .28) ** 2) if sg > 0 else 0)) + e * .16 * sin(a) for a in U], [.31 * (.45 + .6 * max(0, sin(a)) ** .6) * (.15 if i in (0, 10) else 1) for i, a in enumerate(U)], ['Lip'], 8, 'Pout', 'kiss%d' % sg)
    for s, L in ((1, 'L'), (-1, 'R')):
        g = lambda i, j, p, v: 'White'
        m.puff((s * 1.75, -3.25, 6.35), (1.38, 1.3, 1.45), g, 14, low=-.9, n=7); m.puff((s * 1.68, -4.28, 6.3), (.62, .34, .74), ['Dark'], 11, low=-.95, n=5); m.ball((s * 1.68 + .22, -4.6, 6.68), (.2, .1, .23), 'White'); m.puff((s * 1.75, -3.2, 6.35), (1.5, 1.46, 1.56), ['Fish2'], 14, (-38, 0, 0), low=.02, n=5, bone='Lid' + L)
        tube(m, [(s * (.75 + .4 * k), -4.4 + .25 * abs(k - 2.2), 8.05 + .16 * (2 - abs(k - 2))) for k in range(5)], [.02, .26, .3, .26, .02], ['Dark'], 6, 'Lid' + L, 'brow')
        O = [A(s * 3.4, -1.0, 3.9), A(s * 3.7, .2, 3.4), A(s * 3.4, 1.1, 2.9)]; Q = [A(s * 6.4, .2, 3.6), A(s * 6.6, 1.7, 2.7), A(s * 5.4, 2.8, 2.0)]
        for f in (1, -1): d = A(0, 0, .12 * f); m.net([[p + d for p in O], [p + d for p in Q]] if f * s < 0 else [[p + d for p in O[::-1]], [p + d for p in Q[::-1]]], ['Red'], 'fin%d' % f, bone='Fin' + L)
        m.puff((s * 3.12, -3.2, 4.3), (.3, .75, .5), ['Lip2'], 9, (0, s * 70, 0), low=0, n=2)
        tube(m, [(s * 1.7, -5.3, 3.0), (s * 2.7, -5.9, 2.5), (s * 3.5, -5.8, 1.7), (s * 3.9, -5.4, 1.2)], [.2, .16, .12, .02], ['Lip2'], 6, 'Jaw', 'barb%d' % s)
    for f in (1, -1):
        d = A(f * .14, 0, 0); U = [[A(0, 4.4, 5.4) + d, A(0, 4.4, 4.2) + d, A(0, 4.4, 3.0) + d], [A(0, 6.6, 7.4) + d, A(0, 6.2, 4.2) + d, A(0, 6.6, 1.2) + d], [A(0, 9.4, 9.0), A(0, 7.6, 4.2), A(0, 9.4, -.2)]]; m.net(U if f < 0 else [r[::-1] for r in U], ['Red', 'Red2'], 'tail%d' % f, bone='Tail')
        V = [[A(0, .6, 8.0) + d, A(0, 2.2, 7.4) + d, A(0, 3.6, 6.3) + d], [A(0, 2.4, 10.6), A(0, 4.0, 9.5), A(0, 5.0, 7.6)]]; m.net(V if f > 0 else [r[::-1] for r in V], 'Red', 'back%d' % f)
    n0 = len(m.t); m.lathe([(1.7, 0), (2.1, .16), (2.2, .5), (2.05, .85), (1.6, .9)], ['White'], sides=14, group='round', bone='Hat'); m.puff((0, 0, .6), (1.95, 1.95, 2.5), lambda i, j, p, v: ('Red', 'Gold', 'Red', 'Gold', 'Red')[i], 14, low=0, n=5, bone='Hat'); m.puff((0, 0, 3.4), (.8, .8, .8), ['White'], 9, low=-.8, n=5, bone='Hat', wob=.1); m.turn(n0, (-14, 0, 6), (.15, -.5, 7.55))

@K.prop
def lake_kiss(m):
    """След поцелуя на щеке: две губы помадой, лицом в -Y."""
    for s_ in (1, -1): m.puff((s_ * .17, 0, .5), (.27, .05, .13), ['Red'], 10, (0, s_ * 24, 0), low=-.9, n=3); m.puff((s_ * .36, 0, .38), (.12, .045, .07), ['Red2'], 8, (0, s_ * 50, 0), low=-.9, n=3)
    m.puff((0, 0, .2), (.3, .05, .13), ['Red'], 12, low=-.9, n=3)

@K.prop(nodes={'Mid': (0, 1.6, 0), 'Tail': (0, 5.4, 0)})
def lake_shade(m):
    """Тень рыбины подо льдом: плоский силуэт сверху, виляет двумя суставами, глаза светятся."""
    def plate(P, c, bone, y=0): o = sum(A(*p, y) for p in P) / len(P); [m.t.append([c, np.array([o, A(*p, y), A(*q, y)]) if np.cross(A(*p, 0) - A(*P[0], 0), A(*q, 0) - A(*P[0], 0))[2] >= 0 or True else None, [{bone: 1.0}] * 3, 'flat']) for p, q in zip(P, P[1:] + P[:1])]
    W = [(-6.6, .7), (-6.0, 1.9), (-4.4, 2.9), (-2.2, 3.4), (0, 3.2), (2.0, 2.5)]; plate([(w, y) for y, w in W] + [(-w, y) for y, w in W[::-1]], 'Deep', 'Body')
    plate([(2.5, 1.9), (1.7, 4.2), (.8, 5.8), (-.8, 5.8), (-1.7, 4.2), (-2.5, 1.9)], 'Deep', 'Mid'); plate([(.8, 5.5), (2.9, 9.4), (0, 8.2), (-2.9, 9.4), (-.8, 5.5)], 'Deep', 'Tail'); [plate([(s * 3.0, -2.6), (s * 5.6, -.2), (s * 4.6, .9), (s * 3.0, .2)], 'Deep', 'Body') for s in (1, -1)]
    for s in (1, -1): plate([(s * 1.55 + .42 * cos(2 * pi * i / 8), -4.7 + .42 * sin(2 * pi * i / 8)) for i in range(8)], 'GlowIce', 'Body', .03)
    for t in m.t:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]

@K.prop
def lake_blade(m): blade(m)

@K.prop
def lake_crack(m):
    """Звезда трещин: лёд, по которому стукнули снизу."""
    rnd = np.random.default_rng(3)
    for i in range(9):
        t = 2 * pi * i / 9 + rnd.uniform(-.2, .2); Q = [A(0, 0, 0)]
        for k in range(3): t += rnd.uniform(-.4, .4); Q.append(Q[-1] + A(cos(t), sin(t), 0) * rnd.uniform(.8, 1.5))
        flat(m, Q, .16, .02, 'White', .02)
    for r in (1.0, 1.9): flat(m, [A(r * cos(2 * pi * i / 11) * (1 + .15 * (i % 2)), r * sin(2 * pi * i / 11) * (1 + .15 * (i % 2)), 0) for i in range(12)], .07, .07, 'Snow2', .02)
@K.prop
def lake_hands(m):
    """Две варежки держатся: наклейка на кнопку «За руки»."""
    for s, c, d, y in ((-1, 'Red', 'Red2', -.28), (1, 'IceD', 'Deep4', .28)):
        a = A(s * 3.3, y, -.2); b = A(s * 2.2, y, .75); m.cyl(a, b, 1.15, 1.2, 'Snow', 10, bevel=.18, group='round')
        m.stone((s * .75, y, 1.75), (1.75, .8, 1.25), c, 4, 30, (0, s * 34, 0), flat=-9, group='round'); m.stone((s * .55, y - .1, 3.15), (.5, .55, 1.0), d, 6, 16, (0, s * -28, 0), flat=-9, group='round')
        for k in range(3): m.stone((s * -.95 - s * .1 * k, y - .62 * -s, 2.15 - .62 * k), (.75, .42, .36), c, 5 + k, 14, (0, s * 14, 0), flat=-9, group='round')
K.done()
