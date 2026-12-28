"""Вышка с канатом. Главная мысль: по канату бегает деревянный гусь на колёсиках и машет крыльями, под ним едут гирляндой, а в конце бьют ногами в колокол.
Канат считается той же формулой, что rope в src/shared/Tower.luau. Ось игры -Z (вдоль каната) здесь -Y: at(x, d, y)."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('tower', {'Snow': '#F8FCFF', 'Snow2': '#D3E6FC', 'Print': '#A9C8EE', 'Log': '#A9653A', 'Log2': '#CF8D4E', 'Log3': '#7E4A34', 'End': '#F4D08F', 'Rope': '#EAD09A', 'Dark': '#3E2A3E', 'Red': '#EE3F52', 'Red2': '#AE264C', 'White': '#FFFFFF', 'Blue': '#3C8DE8', 'Mint': '#3CCB9A', 'Gold': '#FFC53A', 'Gold2': '#F08A24', 'Gold3': '#B85E1E', 'GlowWarm': '#FFD978', 'Glow': '#FFF3B0'})
pi, sin, cos = math.pi, math.sin, math.cos
TOP, HALF, LONG, HIGH, LOW, SAG, LADDER, RUNG = 26, 6.5, 262, 32.6, 13.2, 4, 7.35, 1.45
def rope(d): u = d / LONG; return HIGH + (LOW - HIGH) * u - 4 * SAG * u * (1 - u)
def at(x, d, y=0.0): return A(-x, -d, y)
def up(m, n0):
    for t in m.t[n0:]:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
def face(m, n0, way):
    for t in m.t[n0:]:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ A(*way) < 0: t[1] = t[1][[0, 2, 1]]
def tube(m, P, R, c, sides=8, bone='Body', group='round', loop=False):
    P = [A(*p) for p in P]; n = len(P); D = [unit(P[(i + 1) % n if loop else min(i + 1, n - 1)] - P[(i - 1) % n if loop else max(i - 1, 0)]) for i in range(n)]; x = unit(np.cross(D[0], A(.13, .21, 1) if abs(D[0][2]) < .9 else A(1, 0, .1))); G = []
    for i, (p, d) in enumerate(zip(P, D)): x = unit(x - d * (x @ d)); u = np.cross(d, x); G.append([p + (x * cos(t) + u * sin(t)) * (R if np.isscalar(R) else R[i]) for t in (2 * pi * j / sides for j in range(sides))])
    n0 = len(m.t); m.net(G, c, group, bone, loop=True); t = m.t[n0]; mid = t[1].mean(0); near = min(P, key=lambda p: np.linalg.norm(p - mid))
    if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ (mid - near) < 0:
        for t in m.t[n0:]: t[1] = t[1][[0, 2, 1]]
def pole(m, p, h, r=.5):
    p = A(*p)
    for i in range(6): m.cyl(p + A(0, 0, h * i / 6), p + A(0, 0, h * (i + 1) / 6), r, r, ('Red', 'White')[i % 2], 8)
    m.puff(tuple(p + A(0, 0, h)), (r * 1.5, r * 1.5, r * 1.3), ['Snow'], 8, low=-.2, n=3)
def drift(m, p, size, seed=1): m.puff(tuple(p), size, lambda i, j, q, v: 'Snow' if v[2] > .45 else 'Snow2', 9, low=-.12, n=3, wob=.13, seed=seed)
def bulbs(m, a, b, sag, n):
    a, b = A(*a), A(*b); P = [a + (b - a) * u - A(0, 0, 4 * sag * u * (1 - u)) for u in np.linspace(0, 1, n + 1)]
    for i, (p, q) in enumerate(zip(P, P[1:])): m.cyl(p, q, .07, .07, 'Dark', 4); (i and m.ball(p - A(0, 0, .5), .42, ('GlowWarm', 'Glow')[i % 2])) or None

def log(m, a, b, r=.5, c='Log', sides=8): m.cyl(tuple(a), tuple(b), r, r * .92, c, sides)

@K.prop
def tower_body(m):
    """Вышка: четыре бревна враспор, кресты, настил, шатёр под снегом, лестница сзади, фонари и флажки."""
    f, t = 8.6, 5.9; C = [(1, 1), (1, -1), (-1, -1), (-1, 1)]
    P = lambda s, q, y: at(s * (f + (t - f) * y / TOP), q * (f + (t - f) * y / TOP), y)
    for s, q in C:
        a, b = P(s, q, -.4), P(s, q, TOP); [log(m, a + (b - a) * i / 4, a + (b - a) * (i + 1) / 4, .82 - .05 * i, ('Log', 'Log2')[i % 2]) for i in range(4)]; drift(m, P(s, q, 0), (2.2, 2.0, 1.3), int(s * 2 + q + 5))
        log(m, at(s * t, q * t, TOP), at(s * t, q * t, TOP + 10.2), .48, 'Log2'); m.box(tuple(at(s * t, q * t, TOP + 6.6)), (1.15, 1.15, .4), 'Red', bevel=.08)
    for (s, q), (s2, q2) in zip(C, C[1:] + C[:1]):
        if q == q2 == -1: H = ((8.6, 17), (17.2, TOP - .6))                      # сзади между ногами стоит лестница: крест только сверху
        else: H = ((.8, 8.6), (9.0, 17), (17.4, TOP - .6))
        for y0, y1 in H:
            if q == q2 == -1: continue
            log(m, P(s, q, y0), P(s2, q2, y1), .3, 'Log3', 6); log(m, P(s2, q2, y0), P(s, q, y1), .3, 'Log3', 6)
        for y in (8.8, 17.2): log(m, P(s, q, y), P(s2, q2, y), .42, 'Log', 7)
    # настил
    for i in range(9): x = -HALF + .72 + 1.445 * i; m.beam(at(x, -HALF, TOP - .25), at(x, HALF, TOP - .25), 1.36, .5, ('Log2', 'Log', 'Log2', 'End')[i % 4], up=(0, 0, 1), bevel=.07)
    for q in (HALF - .8, 0, -HALF + .8): m.beam(at(-HALF, q, TOP - .85), at(HALF, q, TOP - .85), .7, .7, 'Log3', bevel=.08)
    for i in range(6): x = -5.4 + 2.16 * i; m.beam(at(x - 1.08, HALF + .02, TOP - .2), at(x + 1.08, HALF + .02, TOP - .2), .62, .3, ('Red', 'White')[i % 2], bevel=.05)
    # перила по бокам и с углов сзади
    for s in (1, -1):
        for d in (-t, 0, t): m.cyl(tuple(at(s * t, d, TOP)), tuple(at(s * t, d, TOP + 3.4)), .3, .26, 'Log', 7); m.puff(tuple(at(s * t, d, TOP + 3.4)), (.5, .5, .4), ['Snow'], 7, low=-.2, n=2)
        for h in (1.5, 3.0): tube(m, [at(s * t, -t + 2 * t * u, TOP + h - .5 * abs(sin(2 * pi * u))) for u in np.linspace(0, 1, 11)], .13, 'Rope', 5)
        tube(m, [at(s * (t - (t - 1.9) * u), -t, TOP + 2.8 - .3 * sin(pi * u)) for u in np.linspace(0, 1, 5)], .13, 'Rope', 5)
    # лестница
    for s in (1, -1): log(m, at(s * 1.75, -LADDER, -.3), at(s * 1.75, -LADDER, TOP + 3.4), .3, 'Log2'); m.puff(tuple(at(s * 1.75, -LADDER, TOP + 3.4)), (.46, .46, .4), ['Snow'], 7, low=-.2, n=2); [log(m, at(s * 1.75, -LADDER, y), at(s * 1.75, -t, y), .2, 'Log3', 6) for y in (8.8, 17.2, TOP - .4)]
    for i in range(1, int(TOP / RUNG) + 1): log(m, at(-1.75, -LADDER, RUNG * i), at(1.75, -LADDER, RUNG * i), .17, ('End', 'Log2')[i % 2], 6)
    # шатёр
    for q in (1, -1): m.beam(at(-t - .9, q * t, TOP + 10.2), at(t + .9, q * t, TOP + 10.2), .8, .8, 'Log', bevel=.1)
    for s in (1, -1): m.beam(at(s * t, -t - .9, TOP + 10.0), at(s * t, t + .9, TOP + 10.0), .7, .7, 'Log', bevel=.1)
    R = [(8.6, 0), (8.0, .75), (5.4, 2.6), (2.7, 4.9), (.5, 6.9)]; G = [[at(0, 0, TOP + 10.3 + h) + A(r * cos(2 * pi * (j + .5) / 16) / max(abs(cos(2 * pi * (j + .5) / 16)), abs(sin(2 * pi * (j + .5) / 16))) ** .55, r * sin(2 * pi * (j + .5) / 16) / max(abs(cos(2 * pi * (j + .5) / 16)), abs(sin(2 * pi * (j + .5) / 16))) ** .55, .22 * sin(j * 2.3 + i)) for j in range(16)] for i, (r, h) in enumerate(R)]
    n0 = len(m.t); m.net(G, lambda i, j, p, v: 'Snow' if i else 'Snow2', 'round', loop=True); face_out(m, n0, at(0, 0, TOP + 8))
    n0 = len(m.t); m.faces([at(0, 0, TOP + 9.9)] + G[0], [(0, 1 + j, 1 + (j + 1) % 16) for j in range(16)], 'Log3'); face(m, n0, (0, 0, -1))
    log(m, at(0, 0, TOP + 16.6), at(0, 0, TOP + 21.5), .16, 'Log3', 6); n0 = len(m.t); m.net([[at(.1 + 1.1 * i, .28 * sin(i * 1.5), TOP + 21.3 - .2 * i), at(.1 + 1.1 * i, .28 * sin(i * 1.5), TOP + 18.9 + .2 * i)] for i in range(5)], lambda i, j, p, v: ('Red', 'Gold')[i % 2], 'round'); n1 = len(m.t); m.t += [[c, v[[0, 2, 1]] , *r] for c, v, *r in m.t[n0:n1]]
    for i in range(7):
        x = -4.8 + 1.6 * i; p = at(x, t + .5, TOP + 9.75); m.faces([p + A(.62, 0, 0), p - A(.62, 0, 0), p - A(0, 0, 1.5), p + A(.62, .1, 0), p + A(-.62, .1, 0), p + A(0, .1, -1.5)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (0, 2, 5, 3)], ('Gold', 'Blue', 'Mint')[i % 3])
    for s in (1, -1): p = at(s * t, t, TOP + 8.6) + A(0, -.8, 0); m.ball(tuple(p), .62, 'GlowWarm'); m.box(tuple(p + A(0, 0, .72)), (.8, .8, .22), 'Dark', bevel=.05)
    for s in (1, -1): p = at(s * 2.6, -LADDER + .1, 3.4); m.ball(tuple(p), .5, 'Glow'); log(m, at(s * 1.75, -LADDER, 4.0), p + A(0, 0, .5), .1, 'Dark', 5)

def face_out(m, n0, mid):
    for t in m.t[n0:]:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ (t[1].mean(0) - mid) < 0: t[1] = t[1][[0, 2, 1]]

@K.prop
def tower_rope(m):
    """Канат: от задней балки вышки до упора. Провис по формуле, фонарики у концов."""
    tube(m, [at(0, d, rope(d)) for d in [-5.9, 0] + list(np.linspace(5.3, LONG + 1.2, 46))], .17, 'Rope', 6)
    log(m, at(-5.9, -5.9, rope(-5.9)), at(5.9, -5.9, rope(-5.9)), .4, 'Log3', 7)

@K.prop
def tower_end(m):
    """Конец каната: ворота с упором, рама колокола, копна снега за ней. Ось d та же, ноль под колоколом, d = -7.5 у упора."""
    s0 = -7.5 + 1.3
    for s in (1, -1):
        pole(m, at(s * 8.2, s0, -.3), LOW + 1.6, .55); drift(m, at(s * 8.2, s0, 0), (1.7, 1.6, 1.0), 9 + s)
        for y0, y1 in ((0, 1),): log(m, at(s * 11.2, s0 - .6, -.2), at(s * 8.2, s0, LOW - 1.2), .3, 'Log3', 6)
        for i in range(3): a, b = at(s * 7.4, 0, -.3), at(s * 6.1, 0, 18.4); log(m, a + (b - a) * i / 3, a + (b - a) * (i + 1) / 3, .8 - .06 * i, ('Log', 'Log2')[i % 2])
        log(m, at(s * 7.6, 3.8, -.2), at(s * 6.4, 0, 13), .42, 'Log3', 7); drift(m, at(s * 7.4, 0, 0), (2.4, 2.4, 1.5), 20 + s)
    for i in range(11): x = -8.5 + 1.7 * i; m.beam(at(x - .85, s0, LOW + .55), at(x + .85, s0, LOW + .55), 1.0, 1.0, ('Red', 'White')[i % 2], bevel=.1)
    m.puff(tuple(at(0, s0, LOW + 1.0)), (8.8, .8, .5), ['Snow'], 14, low=0, n=2, wob=.05); m.lathe([(.75, 0), (.75, .5), (.5, .5), (.5, 1.1)], ['Red2', 'Dark'], tuple(at(0, s0 - .5, LOW)), (90, 0, 0), 10, group='hard')
    m.beam(at(-7.6, 0, 18.4), at(7.6, 0, 18.4), 1.3, 1.3, 'Log2', bevel=.16); m.puff(tuple(at(0, 0, 18.95)), (8.0, 1.05, .8), ['Snow'], 14, low=0, n=3, wob=.06)
    for s in (1, -1): log(m, at(s * 6.4, 0, 14.2), at(s * 3.2, 0, 18.0), .34, 'Log3', 7); m.ball(tuple(at(s * 7.1, -.2, 16.9)), .6, 'GlowWarm'); m.box(tuple(at(s * 7.1, -.2, 17.6)), (.8, .8, .22), 'Dark', bevel=.05)
    # копна: широкий вал, на дальнем краю выше
    n = 26; G = []
    def h(x, d): return max(3.0 * math.exp(-((x / 9) ** 2 + ((d - 16.5) / 5.5) ** 2)), 4.6 * math.exp(-((x / 10) ** 2 + ((d - 24) / 5) ** 2)))
    for k in (1, .86, .7, .52, .34, .16, 0):
        row = []
        for j in range(n):
            a = 2 * pi * j / n; w = 1 + .05 * sin(5 * a) + .04 * sin(8 * a + 1); x, d = 15 * k * w * cos(a), 20.5 + 13 * k * w * sin(a); row.append(at(x, d, -.15 if k == 1 else max(.08, h(x, d) + .2 * sin(x + k * 6) * sin(d * .8))))
        G.append(row)
    n0 = len(m.t); m.net(G, lambda i, j, p, v: 'Snow' if v[2] > .62 else 'Snow2', 'round', loop=True); up(m, n0)
    for i in range(9): a = pi * (.02 + .96 * i / 8); drift(m, at(14.5 * cos(a), 21 + 12.5 * sin(a), 0), (2.2, 1.7, 1.1), 30 + i)

@K.prop(nodes={'Clap': (0, 0, -3.4)})
def tower_bell(m):
    """Колокол: начало на оси подвеса, вниз. Золотой, с красной лентой."""
    y = -6.2
    m.lathe([(3.25, y - 2.9), (3.35, y - 2.6), (2.75, y - 1.7), (2.35, y - .4), (2.2, y + .6), (1.85, y + 1.5), (1.1, y + 2.25), (.0, y + 2.5)], ['Gold2', 'Gold', 'Gold2', 'Gold', 'Gold', 'Gold2', 'Gold'], sides=18, group='round')
    m.lathe([(0, y - 1.0), (1.9, y - 1.4), (3.0, y - 2.8), (3.25, y - 2.9)], ['Gold3'], sides=18, group='round') if False else None
    n0 = len(m.t); m.faces([A(0, 0, y - .6)] + [A(1.9 * cos(2 * pi * j / 18), 1.9 * sin(2 * pi * j / 18), y - 1.2) for j in range(18)], [(0, 1 + j, 1 + (j + 1) % 18) for j in range(18)], 'Gold3'); m.net([[A(1.9 * cos(2 * pi * j / 18), 1.9 * sin(2 * pi * j / 18), y - 1.2) for j in range(18)], [A(3.2 * cos(2 * pi * j / 18), 3.2 * sin(2 * pi * j / 18), y - 2.9) for j in range(18)]], 'Gold3', 'round', loop=True); face(m, n0, (0, 0, -1))
    m.lathe([(2.3, y - .15), (2.52, y + .1), (2.45, y + .55), (2.15, y + .75)], ['Red', 'Red', 'Red2'], sides=18, group='round')
    for s in (1, -1): m.puff((s * .75, -2.45, y + .35), (.75, .35, .5), ['Red'], 8, low=-.6, n=3); m.box((s * .5, -2.6, y - .75), (.5, .16, 1.3), 'Red2', rot=(6, s * 14, 0), bevel=.04)
    m.ball((0, -2.6, y + .35), .34, 'Red2'); tube(m, [(0, 0, y + 2.3), (0, 0, -1.4), (0, 0, .2)], .3, 'Rope', 7); m.cyl((-1.1, 0, 0), (1.1, 0, 0), .42, .42, 'Dark', 9)
    m.cyl((0, 0, -4.4), (0, 0, y - 2.6), .16, .16, 'Dark', 6, bone='Clap'); m.ball((0, 0, y - 3.0), .75, 'Gold3', bone='Clap')

@K.prop(nodes={'WingL': (.95, 0, 1.75), 'WingR': (-.95, 0, 1.75), 'Head': (0, -1.5, 2.1), 'Bar': (0, 0, 0)})
def tower_cart(m):
    """Тележка: деревянный гусь на двух колёсиках, под ним ручка. Канат проходит через начало, перед -Y."""
    for d in (.95, -.95): m.cyl((-.2, -d, .5), (.2, -d, .5), .52, .52, 'Red', 12); m.cyl((-.3, -d, .5), (.3, -d, .5), .2, .2, 'Gold', 8)
    for s in (1, -1): m.beam((s * .42, -1.4, .75), (s * .42, 1.4, .75), .5, .2, 'Log2', bevel=.05)
    m.puff((0, .1, 1.7), (1.02, 1.75, .92), lambda i, j, p, v: 'White' if v[2] > -.2 else 'Snow2', 12, low=-.9, n=5, wob=.02); m.puff((0, 1.8, 2.15), (.6, .8, .35), ['White'], 8, low=-.8, n=3, rot=(-28, 0, 0))
    tube(m, [(0, -1.2, 1.9), (0, -1.75, 2.5), (0, -1.95, 3.2), (0, -2.0, 3.7)], [.52, .4, .34, .36], 'White', 9, 'Head'); m.puff((0, -2.1, 3.95), (.52, .62, .5), ['White'], 10, low=-.9, n=4, bone='Head')
    m.cyl((0, -2.6, 3.88), (0, -3.45, 3.7), .27, .08, 'Gold2', 8, bone='Head'); m.lathe([(.44, -.16), (.52, 0), (.44, .18)], ['Red'], (0, -1.93, 3.05), (0, 0, 0), 10, group='round', bone='Head'); m.box((.3, -1.55, 2.65), (.3, .14, .8), 'Red2', rot=(-20, 14, 0), bevel=.04, bone='Head')
    for s in (1, -1):
        m.ball((s * .42, -2.38, 4.1), .13, 'Dark', bone='Head'); W = 'WingL' if s > 0 else 'WingR'
        for i, (w, y0, c) in enumerate(((3.1, -.55, 'White'), (2.7, .15, 'Snow2'), (2.1, .8, 'White'))): m.box((s * (.9 + w / 2), y0, 1.8 - .05 * i), (w, .74, .2), c, rot=(0, 0, s * (6 + 9 * i)), bevel=.08, bone=W)
        tube(m, [(s * .42, 0, .7), (s * .75, 0, -.4), (s * 1.02, 0, -1.3)], .1, 'Rope', 6, 'Bar'); m.cyl((s * 1.25, 0, -1.3), (s * 1.42, 0, -1.3), .26, .26, 'Red', 9, bone='Bar')
    m.cyl((-1.25, 0, -1.3), (1.25, 0, -1.3), .16, .16, 'Log', 8, bone='Bar')

@K.prop
def tower_print(m):
    """След упавшего плашмя: человечек звездой, вокруг выдавленный вал. Голова к -Y."""
    S = [((0, 1.2), (0, -1.1), .95), ((0, -2.0), (0, -2.05), .72), ((.8, -.7), (2.1, -2.0), .42), ((-.8, -.7), (-2.1, -2.0), .42), ((.5, 1.3), (1.35, 3.4), .48), ((-.5, 1.3), (-1.35, 3.4), .48)]
    def dist(p): return min(np.linalg.norm(p - (np.array(a) + (np.array(b) - a) * np.clip((p - a) @ (np.array(b) - a) / max(1e-6, (np.array(b) - a) @ (np.array(b) - a)), 0, 1))) - r for a, b, r in S)
    for i, (a, b, r) in enumerate(S):
        d = unit(np.array(b, float) - a); o = np.array([-d[1], d[0]]); ang = np.linspace(-pi / 2, pi / 2, 7); z = .05 + .004 * i
        P = [A(*(np.array(b) + (d * cos(t) + o * sin(t)) * r), z) for t in ang] + [A(*(np.array(a) + (-d * cos(t) - o * sin(t)) * r), z) for t in ang]; n0 = len(m.t); m.faces(P + [sum(P) / len(P)], [(j, (j + 1) % len(P), len(P)) for j in range(len(P))], 'Print'); face(m, n0, (0, 0, 1))
    n = 40; k = 0
    for j in range(n): # вал: идём лучами из середины до края следа
        t = 2 * pi * j / n; d = np.array([cos(t), sin(t)]); c = np.array([0, .3]); r = max([q for q in np.linspace(.3, 5, 95) if dist(c + d * q) < .12]); p = c + d * (r + .2); k += 1; s = .34 + .09 * sin(j * 2.7); m.puff((p[0], p[1], .02), (s * 1.25, s * 1.25, s), ['Snow'], 7, low=0, n=2, rot=(0, 0, j * 37))

@K.prop
def tower_climb(m):
    """Кусок лестницы для наклейки на кнопке."""
    for s in (1, -1): log(m, (s * 1.3, 0, 0), (s * 1.1, 0, 6.4), .36, 'Log2'); m.puff((s * 1.1, 0, 6.4), (.6, .6, .5), ['Snow'], 8, low=-.2, n=2)
    for i in range(4): w = 1.3 - .05 * i; log(m, (-w - .1, 0, .9 + 1.5 * i), (w + .1, 0, .9 + 1.5 * i), .28, ('End', 'Red')[i % 2], 8)

if __name__ == '__main__': K.done()
