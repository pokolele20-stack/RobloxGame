"""Горка с ватрушками. Главная мысль: снежная крепость, с которой летят. Сбоку кладка из ледяных кирпичей, наверху полосатая арка с ватрушкой, внизу трамплин и сугроб, из которого кто-то уже торчит.
Форма считается теми же формулами, что height и bend в src/shared/Hill.luau. Ось игры -Z (вниз по склону) здесь -Y: at(x, d, y)."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('hill', {'Snow': '#F8FCFF', 'Snow2': '#D3E6FC', 'Snow3': '#A9CBF3', 'IceA': '#7CCBF4', 'IceB': '#62B4EA', 'IceC': '#A5E0FB', 'IceD': '#4C97D9', 'Log': '#A9653A', 'Log2': '#CF8D4E', 'End': '#F4D08F', 'Dark': '#3E2A3E', 'Red': '#EE3F52', 'Red2': '#AE264C', 'White': '#FFFFFF', 'Gold': '#FFC53A', 'Gold2': '#F08A24', 'Rope': '#EAD09A', 'Blue': '#3E7BE0', 'Mint': '#4FD0A5', 'Boot': '#8C97AE', 'Boot2': '#6A7590', 'Seat': '#2F3E6B', 'GlowWarm': '#FFE08A', 'Glow': '#FFB347'})
pi, sin, cos = math.pi, math.sin, math.cos
TOP, BACK, FOOT, LIP, HALF = 24, 27, 68, 84, 17
def ease(u): u = min(1, max(0, u)); return u * u * (3 - 2 * u)
def ground(d): return TOP if d <= 0 else .4 + (TOP - .4) * (1 - ease(d / FOOT))
def height(d): return ground(d) + sum(1.15 * ease(max(0, 1 - abs(d - a) / 5)) for a in (27, 45)) + 4.8 * min(1, max(0, (d - 71) / (LIP - 71))) ** 1.8
def bend(d): return 3.4 * sin(2 * pi * min(1, max(0, d / FOOT))) * ease(d / 14) * ease((FOOT + 4 - d) / 14)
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

@K.prop
def hill_body(m):
    """Гора: снежный верх с жёлобом, бока ледяной кладкой, бревенчатые ступени, трамплин."""
    rnd = np.random.default_rng(3); D = list(np.arange(-BACK, 0, 4.5)) + list(np.arange(0, FOOT + 8, 2.4)) + [78.5, 81.2, LIP]
    X = [-HALF, -14, -10.5, -7, -5.4, -4.3, -2.6, 0, 2.6, 4.3, 5.4, 7, 10.5, 14, HALF]
    G = []
    for d in D:
        c = bend(d) if d > 0 else 0; row = []; kick = max(0, (d - 71) / 13)
        for x in X:
            a = abs(x); inn = a <= 7; w = 1 if d < 60 else 1 - kick * 1.5
            y = height(d) + {0: 0, 2.6: .05, 4.3: .55, 5.4: 1.15, 7: .15}[a] if inn else ground(d) + .12 * sin(d * .7 + x)
            if not inn and d > 62: y = max(.05, y * (1 - (d - 62) / 10))
            if a == HALF: y -= .1
            if d > 62 and not inn: x = x / a * (a + (7.6 + (a - 10.5) * .25 - a) * ease((d - 62) / 11))
            row.append(at(x + (c if inn else c * .4 if a == 10.5 else 0), d, y if d > -6 or not inn else TOP + (.0 if a < 5 else .25)))
        G.append(row)
    def col(i, j, p, v):
        a = abs((X[j] + X[j + 1]) / 2)
        if a < 3.6 and D[i] > -4: return ('IceA', 'IceC')[i % 2] if a < 1.5 else ('IceC', 'IceA')[i % 2]
        return 'Snow' if v[2] > .93 or a < 5 else 'Snow2'
    n0 = len(m.t); m.net(G, col, 'round'); up(m, n0)
    # бока и зад кирпичами: ряд за рядом, швы вразбежку
    H = 2.6; L = 5.2
    def wall(P, way, top):
        for r in range(int(TOP // H) + 1):
            z0, z1 = r * H - .3 * (r == 0), (r + 1) * H; u = -(L / 2) * (r % 2); k = 0
            while u < P:
                a, b = max(0, u), min(P, u + L); u += L; k += 1
                if b - a < .3: continue
                ta, tb = top(a), top(b); hi = min(z1, max(ta, tb)); lo = min(z1, min(ta, tb))
                if hi <= z0 + .15: continue
                c = ('IceB', 'IceA', 'IceD', 'IceB', 'IceC', 'IceA')[(k * 7 + r * 5) % 6]; e = .55 + .25 * ((k * 3 + r) % 3 == 0); g = .09
                za, zb = min(z1, ta), min(z1, tb); o = way
                V = [o(a + g, 0, z0 + g), o(b - g, 0, z0 + g), o(b - g, 0, max(z0 + g + .02, zb)), o(a + g, 0, max(z0 + g + .02, za)), o(a + g * 3, e, z0 + g * 3), o(b - g * 3, e, z0 + g * 3), o(b - g * 3, e, max(z0 + g * 3 + .02, zb - g * 2)), o(a + g * 3, e, max(z0 + g * 3 + .02, za - g * 2))]
                m.faces(V, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], c)
    for s in (1, -1): wall(BACK + 62.4, lambda u, e, z, s=s: at(s * (HALF - .5 + e), u - BACK, z), lambda u: max(.1, ground(u - BACK) - .15))
    wall(2 * HALF, lambda u, e, z: at(u - HALF, -BACK + .5 - e, z), lambda u: TOP - .15)
    # снежная кромка поверх кладки
    for s in (1, -1):
        for i, d in enumerate(np.arange(-BACK + 1, 62, 4.3)): k = .85 + .3 * rnd.random(); drift(m, at(s * (HALF + .1), d, ground(d) - .1), (1.5 * k, 2.6, 1.15 * k), i)
    for i, x in enumerate(np.arange(-HALF, HALF + 1, 4.2)): drift(m, at(x, -BACK - .1, TOP - .1), (2.5, 1.5, 1.2), 40 + i)
    # ступени справа от жёлоба: полбревна поперёк, снег на них утоптан
    for i, d in enumerate(np.arange(2.4, 64, 2.55)): y = ground(d); m.beam(at(8.6, d, y + .02), at(14.4 + .3 * (i % 2), d, y + .02), .62, .5, ('Log2', 'Log')[i % 2], bevel=.12)
    # трамплин: доски под губой и полосатый край
    for i in range(6): x = -4.4 + 1.76 * i; m.beam(at(x, LIP + .1, 0), at(x, LIP + .1, height(LIP) - .5), 1.6, .5, ('Log2', 'Log')[i % 2], up=(0, 1, 0), bevel=.08)
    for i in range(8): x = -4.9 + 1.4 * i; m.beam(at(x - .7, LIP + .05, height(LIP) + .02), at(x + .7, LIP + .05, height(LIP) + .02), .95, .42, ('Red', 'White')[i % 2], bevel=.08)
    for s in (1, -1):
        P = [at(s * 5.5, 70.5, .1), at(s * 5.5, LIP, .1), at(s * 5.5, LIP, height(LIP) + .5), at(s * 5.5, 78, height(78) + .7)]; n0 = len(m.t); m.net([[P[0], P[3]], [P[1], P[2]]], 'Snow3', 'hard'); face(m, n0, at(s, 0)); drift(m, at(s * 6.6, 80, 0), (2.4, 5.0, 2.2), 60 + s); drift(m, at(s * 7.2, 75, 0), (2.0, 3.4, 1.4), 62 + s)

@K.prop
def hill_gate(m):
    """Арка над краем площадки: полосатые столбы, наверху огромная ватрушка, флажки. Перила, поручень вдоль ступеней, фонари."""
    x0 = 7.4
    for s in (1, -1): pole(m, at(s * x0, -.6, TOP - .2), 9.6, .62); drift(m, at(s * x0, -.6, TOP), (1.8, 1.6, 1.0), 3 + s)
    m.beam(at(-x0 - 1.0, -.6, TOP + 9.0), at(x0 + 1.0, -.6, TOP + 9.0), 1.0, 1.0, 'Log2', bevel=.15); m.puff(tuple(at(0, -.6, TOP + 9.4)), (7.6, .85, .5), ['Snow'], 12, low=0, n=2, wob=.05)
    n0 = len(m.t); ring(m, ('Red', 'White', 'Red2')); m.turn(n0, (78, 0, 0), (0, 0, 0), 1.75); m.turn(n0, (0, 0, 0), tuple(at(0, -.6, TOP + 13.0)))
    for i in range(9):
        x = -6 + 1.5 * i; p = at(x, -.9, TOP + 8.5); m.faces([p + A(.62, 0, 0), p - A(.62, 0, 0), p - A(0, 0, 1.6), p + A(.62, .1, 0), p + A(-.62, .1, 0), p + A(0, .1, -1.6)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (0, 2, 5, 3)], ('Gold', 'Blue', 'Mint')[i % 3])
    # перила вокруг площадки и поручень вниз
    def rail(P, k=1):
        for p in P: m.cyl(A(*p) - A(0, 0, .4), A(*p) + A(0, 0, 3.3), .28, .24, 'Log', 7); m.puff(tuple(A(*p) + A(0, 0, 3.25)), (.5, .5, .4), ['Snow'], 7, low=-.2, n=2)
        for p, q in zip(P, P[1:]):
            for h in (2.7, 1.5)[:k + 1]: a, b = A(*p) + A(0, 0, h), A(*q) + A(0, 0, h); tube(m, [a + (b - a) * u - A(0, 0, .5 * sin(pi * u)) for u in np.linspace(0, 1, 6)], .13, 'Rope', 5)
    B = [at(HALF - 1.4, d, TOP) for d in (-3, -10.5, -18)] + [at(HALF - 1.4, -BACK + 1.4, TOP)] + [at(x, -BACK + 1.4, TOP) for x in (8, 0, -8)] + [at(-HALF + 1.4, -BACK + 1.4, TOP)] + [at(-HALF + 1.4, d, TOP) for d in (-18, -10.5, -3)]; rail(B)
    rail([at(HALF - 1.5, d, ground(d)) for d in np.arange(4, 66, 8.6)], 0)
    # гирлянда над площадкой и вдоль левого края
    T = []
    for d in (-BACK + 2, 8, 24, 40, 56): p = at(-HALF + 1.6, d, ground(d)); m.cyl(p, p + A(0, 0, 8.2), .3, .24, 'Log', 7); m.box(tuple(p + A(0, 0, 7.8)), (.62, .62, .3), 'Red', bevel=.05); m.puff(tuple(p + A(0, 0, 8.2)), (.55, .55, .45), ['Snow'], 7, low=-.2, n=2); T.append(p + A(0, 0, 8.0))
    for p, q in zip(T, T[1:]): bulbs(m, p, q, 1.5, 9)
    # стопка запасных ватрушек в углу площадки
    for i, (c, y) in enumerate(((('Blue', 'White', 'Seat'), 0), (('Gold', 'Red', 'Gold2'), 1.2), (('Mint', 'White', 'Blue'), 2.4), (('Red', 'White', 'Red2'), 3.6))):
        n0 = len(m.t); ring(m, c, 9); m.turn(n0, (0, 0, 40 * i), tuple(at(11.3 + .25 * (i % 2), -BACK + 6.5, TOP + y + .1)), .95)
    n0 = len(m.t); ring(m, ('Mint', 'White', 'Blue'), 9); m.turn(n0, (66, 0, 0), (0, 0, 0), .95); m.turn(n0, (0, 0, 24), tuple(at(8.0, -BACK + 5.6, TOP + 2.0)))

def ring(m, c, seg=12):
    """Ватрушка: пухлое кольцо дольками, дно, две ручки, верёвка спереди. Дно z = 0, перед -Y."""
    R, r = 1.62, .74; q = 16 if seg > 9 else 12; G = []
    for i in range(9): t = 2 * pi * i / 9 + .35; G.append([A((R + r * cos(t) * (1 + (.045 if j % 2 == 0 else -.045))) * cos(2 * pi * j / q), (R + r * cos(t)) * sin(2 * pi * j / q), r + r * .94 * sin(t) * (1 + (.03 if j % 2 == 0 else -.05))) for j in range(q)])
    G.append(G[0]); n0 = len(m.t); m.net(G, lambda i, j, p, v: c[2] if p[2] < .3 else c[0] if (j // 2) % 2 else c[1], 'round', loop=True)
    for t in m.t[n0:]:
        o = t[1].mean(0); u = o * A(1, 1, 0); near = unit(u) * R + A(0, 0, r)
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ (o - near) < 0: t[1] = t[1][[0, 2, 1]]
    m.cyl((0, 0, .12), (0, 0, .42), 1.05, 1.15, 'Seat', 12)
    for s in (1, -1): tube(m, [(s * (R + .12), .52, 1.42), (s * (R + .3), .4, 1.78), (s * (R + .34), 0, 1.9), (s * (R + .3), -.4, 1.78), (s * (R + .12), -.52, 1.42)], .11, 'Dark', 6)

@K.prop
def hill_tube1(m): ring(m, ('Red', 'White', 'Red2'))
@K.prop
def hill_tube2(m): ring(m, ('Blue', 'White', 'Seat'))
@K.prop
def hill_tube3(m): ring(m, ('Gold', 'Red', 'Gold2'))
@K.prop
def hill_tube4(m): ring(m, ('Mint', 'White', 'Blue'))
@K.prop
def hill_tube5(m): ring(m, ('Blue', 'Gold', 'Seat'))

@K.prop
def hill_drift(m):
    """Сугроб-посадка: три горба, сзади торчат чьи-то валенки, на вершине флажок. Середина в (0, 0), вершина на 5.6."""
    def h(x, y): return max(5.9 * math.exp(-((x / 9.5) ** 2 + ((y + 5) / 8) ** 2)), 5.2 * math.exp(-(((abs(x) - 8.5) / 7) ** 2 + ((y + .5) / 7.5) ** 2)), 3.3 * math.exp(-(((abs(x) - 14) / 6.5) ** 2 + ((y - 5) / 7) ** 2)))
    G = []; n = 30
    for k in (1, .9, .76, .6, .44, .28, .13, 0):
        row = []
        for j in range(n):
            a = 2 * pi * j / n; w = 1 + .05 * sin(5 * a) + .04 * sin(9 * a + 1); x, y = 24 * k * w * cos(a), 16.5 * k * w * sin(a) - 2; z = h(x, y) + (.28 * sin(x * .9 + k * 7) * sin(y * .8) if .1 < k < .95 else 0); row.append(A(x, y, -.15 if k == 1 else max(.08, z)))
        G.append(row)
    n0 = len(m.t); m.net(G, lambda i, j, p, v: 'Snow' if v[2] > .6 else 'Snow2', 'round', loop=True); up(m, n0)
    rnd = np.random.default_rng(5)
    for i in range(12): a = 2 * pi * i / 12 + .2; k = rnd.uniform(.7, 1.3); drift(m, (23 * cos(a), 15.5 * sin(a) - 2, 0), (3.2 * k, 2.4 * k, 1.5 * k), i)
    # валенки: кто-то застрял раньше
    n0 = len(m.t)
    for s, lean in ((1, 10), (-1, -16)):
        n1 = len(m.t); tube(m, [(0, 0, -.8), (0, 0, .7), (0, -.05, 1.7), (0, -.1, 2.3)], [.52, .5, .52, .55], 'Boot', 9); m.puff((0, -.75, 2.15), (.55, 1.1, .5), ['Boot2'], 9, low=-.7, n=4); m.lathe([(.6, -.1), (.66, .1), (.6, .3)], ['Red'], (0, 0, .5), sides=9, group='round'); m.turn(n1, (lean * .4, lean, s * 25), (s * .8, 0, 0))
    m.turn(n0, (-14, 0, 200), (-9.5, 6.5, 4.0), 1.15)
    m.cyl((17.5, 5, .5), (17.5, 5, 8), .16, .14, 'Log2', 6); m.faces([(17.5, 5, 7.8), (17.5, 5, 6.0), (14.6, 4.6, 6.8), (17.5, 5.12, 7.8), (17.5, 5.12, 6.0), (14.6, 4.72, 6.8)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (0, 2, 5, 3)], 'Red')
if __name__ == '__main__': K.done()
