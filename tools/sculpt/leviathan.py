"""Астральный левиафан. Силуэт: китовая громада дугой, шесть плавников-крыльев, корона кораллов и расколотая планета с кольцом над спиной.
Поза: всплывает из глубины космоса, голова поднята, пасть приоткрыта, хвост-полумесяц закинут вверх.
Три главные черты: планета с горящим ядром на хребте, складчатое сияющее брюхо, четыре глаза под каменными бровями.
Палитра: ночной индиго, туманность от фиолетового к розовому, лавандовое брюхо, бирюзовое свечение, коралл, золото звёзд."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
# тело: (y, z, полуширина, верх, низ)
SP = [(-5.2, 10.6, 2.6, 2.3, 3.1), (-4.0, 10.3, 3.1, 2.7, 3.6), (-2.4, 9.8, 3.45, 3.0, 4.0), (-.6, 9.3, 3.55, 3.05, 4.05), (1.2, 8.9, 3.35, 2.9, 3.6), (3.0, 8.6, 2.9, 2.55, 2.9), (4.7, 8.4, 2.35, 2.1, 2.2), (6.3, 8.5, 1.8, 1.7, 1.6), (7.8, 8.9, 1.35, 1.35, 1.2), (9.2, 9.7, 1.0, 1.05, .9), (10.4, 10.8, .78, .8, .7), (11.3, 12.2, .62, .6, .5)]
HEAD = (0, -4.9, 10.8); PITCH = -10; KH = 1.14
PL = (0, 2.0, 15.3)      # центр планеты
FA = ((2.7, -2.9, 8.6), (6.6, -3.2, 10.6)); FB = ((2.8, 1.2, 7.4), (5.6, 2.0, 5.8)); FC = ((1.8, 5.2, 8.2), (3.8, 6.2, 7.8))
B = {'Body': (None, (0, 1.6, 8.8), (0, -1.0, 9.4)), 'Chest': ('Body', (0, -1.2, 9.5), (0, -4.4, 10.4)), 'Head': ('Chest', (0, -4.6, 10.6), (0, -11, 12)), 'Jaw': ('Head', (0, -5.0, 9.4), (0, -11, 10.6)),
 'Tail': ('Body', (0, 3.6, 8.5), (0, 6.6, 8.5)), 'Tail2': ('Tail', (0, 6.6, 8.6), (0, 9.2, 9.7)), 'Tail3': ('Tail2', (0, 9.2, 9.7), (0, 11.2, 12)), 'FlukeL': ('Tail3', (.4, 11.3, 12.3), (4, 13, 14)),
 'FinAL1': ('Chest', *FA), 'FinAL2': ('FinAL1', FA[1], (11, .5, 14)), 'FinBL1': ('Body', *FB), 'FinBL2': ('FinBL1', FB[1], (8.4, 4, 4)), 'FinCL1': ('Tail', *FC),
 'Planet': ('Body', PL, (0, 2, 17.3)), 'Ring': ('Planet', PL, (3, 2, 15.3))}
m = Model('astral_leviathan', dict(Main='#322f86', Deep='#1e1b56', Dark='#100d2c', Neb1='#5b36b8', Neb2='#a746d6', Neb3='#ee7fd8', Belly='#d9dcff', Coral='#ff6f9f', CoralTip='#ffe3d6', Rock='#564b8c', RockL='#a79ce0', Ring='#ffb95e', Mouth='#5a1c5e', Glow='#58f0ff', GlowStar='#ffe27a', GlowCore='#ff8a3c'), B, gait='fly')

# ---------- обшивка: кольца точек, свой цвет у каждого треугольника ----------
def skin(R, col, W, group, caps=(True, True), capc='Mouth', mirror=False):
    tr = []; n = len(R[0])
    for i in range(len(R) - 1):
        for j in range(n):
            k = (j + 1) % n; a, b_, c, d = R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]
            for q, (p, w) in enumerate((((a, b_, c), (i, i, i + 1)), ((a, c, d), (i, i + 1, i + 1))) if (i + (j if j < n / 2 else n - 1 - j)) % 2 == (0 if j < n / 2 else 1) else (((a, b_, d), (i, i, i + 1)), ((b_, c, d), (i, i + 1, i + 1)))): tr.append((col(i, j, q), p, w))
    for i, e, f in ((0, caps[0], 1), (len(R) - 1, caps[1], 0)):
        if e: c = sum(R[i]) / n; tr += [(capc, (c, R[i][(j + 1) % n], R[i][j]) if f else (c, R[i][j], R[i][(j + 1) % n]), (i, i, i)) for j in range(n)]
    vol = sum(np.dot(p[0], np.cross(p[1], p[2])) for _, p, _ in tr)
    for s in ((1, -1) if mirror else (1,)):
        for c, p, w in tr:
            q = np.array(p) * A(s, 1, 1); ws = [{side(b_, s < 0): x for b_, x in W[k].items()} for k in w]
            if (vol < 0) != (s < 0): q, ws = q[[0, 2, 1]], [ws[0], ws[2], ws[1]]
            m.t.append([c, q, ws, group])
NR, SPAN = 7, 80      # складки брюха
def angles(g):
    """Углы точек сечения от низа, градусы; g ширина борозды 0..1."""
    st = 2 * SPAN / NR; out = [180, 208, 236, 260]
    for r in range(NR): a = -SPAN + r * st; e = st * .13 * g; out += [a + e + 360, a + st / 2 + 360, a + st - e + 360]
    return out + [460, 484, 512]
def section(w, t, b_, g, deep):
    P = []
    for i, a in enumerate(angles(g)):
        q = math.radians(a); s, c = math.sin(q), -math.cos(q); r = 1 + (deep * (.5 if (i - 4) % 3 == 1 else -.5) if 4 <= i < 4 + 3 * NR else 0); e = .88
        P.append((w * r * math.copysign(abs(s) ** e, s), (t if c > 0 else b_) * r * math.copysign(abs(c) ** e, c)))
    return P
def zone(i, j):
    """Зона сечения: 0 спина, 1 верх бока, 2 бок, 3 скула, 4 складка, 5 борозда."""
    if 4 <= j < 4 + 3 * NR - 1: return 5 if (j - 4) % 3 == 2 else 4
    j = min(j, 4 + 3 * NR + 2 - j) if j < 4 else (4 + 3 * NR + 2 - j if j > 3 else j); return {0: 0, 1: 1, 2: 2, 3: 3}[max(0, min(3, j))]

R, W = [], []
for i, (y, z, w, t, b_) in enumerate(SP):
    p, q = SP[max(0, i - 1)], SP[min(len(SP) - 1, i + 1)]; d = unit(A(0, q[0] - p[0], q[1] - p[1])); u = np.cross(A(1, 0, 0), d); c = A(0, y, z); g = max(0, min(1, (6.4 - i) / 2)); R.append([c + A(1, 0, 0) * x + u * h for x, h in section(w, t, b_, g, .055 * g + .012)])
    W.append(_ := {n: v for n, v in (('Chest', max(0, min(1, (.2 - y) / 2.6))), ('Tail', max(0, min(1, (y - 2.4) / 2.4)) * max(0, min(1, (8.0 - y) / 2.4))), ('Tail2', max(0, min(1, (y - 5.6) / 2.4)) * max(0, min(1, (10.6 - y) / 2.2))), ('Tail3', max(0, min(1, (y - 8.4) / 2.2)))) if v > .01}); r = 1 - sum(_.values()); _.update({'Body': r} if r > .01 else {})
def bodycol(i, j, q):
    z = zone(i, j)
    if z == 4: return 'Belly' if i < 7 or (i == 7 and q == 0) else ('Neb3' if i < 9 else 'Neb2')
    if z == 5: return 'Glow' if i < 6 else ('Belly' if i < 7 else ('Neb3' if i < 9 else 'Neb2'))
    k = z + (.5 if q else 0) + (.5 if i % 2 else 0) + (.6 if i > 7 else 0)
    return 'Deep' if k < .9 else 'Main' if k < 1.9 else 'Neb1' if k < 2.9 else 'Neb2' if k < 3.6 else 'Neb3'
skin(R, bodycol, W, 'body')

# ---------- голова около нуля: купол, каменные брови, длинная дуга рта, тяжёлая нижняя челюсть с зобом в складках ----------
m.head([(-1.0, [(0, 2.05), (1.2, 1.8), (2.15, .8), (2.5, -.3), (2.3, -1.0), (0, -1.0)]),
        (.3, [(0, 2.55), (1.4, 2.25), (2.5, 1.05), (2.9, -.3), (2.7, -1.2), (0, -1.0)]),
        (1.35, [(0, 2.5), (1.35, 2.22), (2.45, 1.05), (2.9, -.25), (2.7, -1.12), (0, -.9)]),
        (2.25, [(0, 2.0), (1.1, 1.78), (1.95, .82), (2.3, -.2), (2.2, -.88), (0, -.6)]),
        (3.05, [(0, 1.42), (.78, 1.28), (1.36, .6), (1.66, -.1), (1.6, -.56), (0, -.3)]),
        (4.2, [(0, 1.08), (.66, .98), (1.1, .52), (1.34, .04), (1.24, -.28), (0, -.02)]),
        (5.4, [(0, 1.12), (.56, 1.04), (.95, .6), (1.1, .22), (.98, -.05), (0, .16)]),
        (6.2, [(0, .86), (.34, .8), (.58, .52), (.64, .26), (.5, .08), (0, .2)])], 'Main', 'Head', 'head')
JH = A(0, 0, -1.1); RJ = rotm(6, 0, 0); jaw = lambda x, f, z: tuple(RJ @ (A(x, -f, z) - JH) + JH)
JR = [(-1.0, 2.5, -1.1, 2.3), (.3, 2.92, -1.2, 2.6), (1.35, 2.96, -1.12, 2.6), (2.25, 2.62, -.86, 2.4), (3.05, 2.2, -.56, 2.1), (4.2, 1.82, -.26, 1.7), (5.4, 1.42, -.02, 1.2), (6.3, .92, .16, .74), (6.85, .42, .42, .42), (7.05, .08, .62, .12)]
R = []
for f, w, zt, dp in JR:
    q = section(w, .12, dp, 1, .055); q = [(x, max(h, -.0)) if i in (0, 1, 27) or i in (2, len(q) - 2) else (x, h) for i, (x, h) in enumerate(q)]; q[0] = (0, .0); R.append([A(*jaw(x, f, zt + h)) for x, h in q])
skin(R, lambda i, j, q: 'Main' if i >= len(R) - 2 else 'Mouth' if zone(i, j) < 2 else ('Glow' if zone(i, j) == 5 else ('Main' if zone(i, j) in (2, 3) else 'Belly')), [{'Jaw': 1.0}] * len(R), 'jaw', capc='Main')
m.loft([[A(x, -f, z) for x, z in ((w, z0), (0, z0 - .02), (-w, z0), (0, z0 - .14))] for f, w, z0 in ((-.8, 2.1, -1.02), (1.3, 2.5, -1.02), (3.0, 1.45, -.44), (5.9, .55, .06))], ['Mouth'], [{'Head': 1.0}] * 4, 'head', mirror=False)      # нёбо
E1, E2 = ((2.02, -2.62, .2), (.78, -.66, .2)), ((1.36, -2.42, 1.46), (.6, -.66, .5))
for E, k in ((E1, 1.0), (E2, .62)):
    m.decal('Dark', *E, [(x * k, y * k) for x, y in ((-1.0, -.55), (-.8, .02), (.8, .72), (1.15, .5), (.55, -.26), (-.3, -.55))], 'head', depth=1.6)
    m.decal('GlowStar', *E, [(x * k, y * k) for x, y in ((-.6, -.32), (-.5, .02), (.55, .5), (.78, .32), (.28, -.2))], 'head', depth=1.6)
    m.decal('Dark', *E, [(x * k, y * k) for x, y in ((.02, -.3), (-.05, .1), (.12, .36), (.22, -.02))], 'head', depth=1.6)
m.lock([(.35, -3.75, .95), (1.75, -3.1, 1.0), (3.2, -1.5, 1.15), (3.5, .9, 2.3)], .46, .24, (.35, -.35, .9), ['Rock', 'RockL'], 'Head', 'brow', n=6, sides=6, w0=.3, peak=.45, border=[.72])      # каменные брови
m.lock([(.35, -3.05, 1.72), (1.2, -2.7, 2.0), (2.35, -1.2, 2.35), (2.7, 1.0, 3.3)], .36, .2, (.3, -.35, .9), ['Rock', 'RockL'], 'Head', 'brow', n=5, sides=6, w0=.3, peak=.45, border=[.72])
for o, q in (((2.9, -.5, .3), [(-1.3, .35), (-.2, .75), (1.4, 1.2), (.3, .15)]), ((2.9, -.5, -.1), [(-1.3, -.05), (.1, .25), (1.5, .6), (.3, -.35)]), ((2.9, -.5, -.6), [(-1.5, -.1), (.1, .15), (1.5, .35), (.2, -.35)])): m.decal(('Neb1', 'Neb2', 'Neb3')[int(round((.3 - o[2]) / .45))], o, (1, 0, 0), q, 'head', depth=2.2, only=('Main',))      # туманность по щеке
for i, f in enumerate((1.3, 2.1, 2.9, 3.7, 4.5, 5.2)):      # светящиеся поры вдоль губы
    z_, k = np.interp(f, (0, 1.35, 2.25, 3.05, 4.2, 5.4), (-.7, -.72, -.56, -.36, -.12, .1)), .2 - .015 * i; m.decal('Glow', (np.interp(f, (0, 1.35, 2.25, 3.05, 4.2, 5.4), (2.8, 2.8, 2.25, 1.63, 1.29, 1.04)), -f, z_), (1, -.6, 0), [(-k * 1.3, -k * .2), (0, k * .8), (k * 1.3, k * .5), (.1, -k * .8)], 'head', depth=.5)
m.decal('Neb1', (1.3, -4.4, .5), (1, -.2, .2), [(-1.2, -.1), (.2, .3), (1.5, .5), (.4, -.1)], 'head', depth=.8, only=('Main',))
m.lock([jaw(0, 6.2, .0), jaw(0, 7.3, .2), jaw(0, 7.5, 1.5)], .36, .3, (0, -1, .3), ['Rock', 'RockL'], 'Jaw', 'jaw', n=3, sides=5, w0=1, peak=.05, border=[.55], mirror=False)      # подбородочный рог
m.lock([(0, -5.6, 1.0), (0, -6.3, 1.5), (0, -6.1, 2.4)], .3, .3, (0, -1, .3), ['Rock', 'RockL'], 'Head', 'brow', n=3, sides=5, w0=1, peak=.05, border=[.55], mirror=False)      # рог на носу
for f, l, k in ((5.75, 1.25, .24), (4.9, .6, .17), (4.1, .85, .2), (3.2, .6, .17), (2.45, .75, .18), (1.7, .5, .15)):      # клыки снизу поверх верхней губы
    w = np.interp(f, [r[0] for r in JR], [r[1] for r in JR]) * .95; z = np.interp(f, [r[0] for r in JR], [r[2] for r in JR]); p = A(*jaw(w, f, z - .15)); m.lock([p, p + A(.14, -.06, l * .55), p + A(-.02, .14, l)], k, k, (0, 1, 0), ['CoralTip'], 'Jaw', 'jaw', n=3, sides=5, w0=1, peak=.01)
def star(o, n, k, c='GlowStar', bone='Head', group='mark', mirror=True, up=(0, 0, 1), h=.12):
    """Выпуклая звезда о четырёх лучах."""
    o, n = A(*o), unit(A(*n)); x = unit(np.cross(A(*up), n)); y = np.cross(n, x); q = [o - n * .06 + (x * math.cos(math.pi * i / 4) + y * math.sin(math.pi * i / 4) * 1.25) * k * (1 if i % 2 == 0 else .3) for i in range(8)]
    m.loft([q, [o + n * h]], [c], [bone if isinstance(bone, dict) else {bone: 1.0}] * 2, group, mirror=mirror)
star((0, -2.55, 2.0), (0, -.5, .87), .75, 'Glow', mirror=False)
# коралловая корона
def coral(P, r, bone, tines, mirror=True, group='coral'):
    Q = [A(*p) for p in P]; m.pipe(P, lambda s: r * (1 - .62 * s), ['Coral', 'Coral', 'CoralTip'], bone, group, n=6, sides=6, border=(.45, .82), mirror=mirror)
    for s, v, l in tines:
        c = _bez(Q, s); d = unit(_bez(Q, s + .05) - _bez(Q, s - .05)); v = unit(A(*v)); m.lock([c - v * .1, c + v * l * .5 + d * l * .12, c + (v * .75 + d * .6) * l], r * (.8 - .3 * s), r * (.8 - .3 * s), tuple(np.cross(v, d)), ['Coral', 'CoralTip'], bone, group, n=3, sides=5, w0=1, peak=.01, border=[.67], mirror=mirror)
coral([(.9, .0, 2.2), (1.9, 1.0, 4.0), (4.3, .4, 5.0), (4.2, 1.6, 8.0)], .56, 'Head', ((.22, (-.2, -1, .5), 1.7), (.42, (1, .2, .4), 2.0), (.58, (-.9, -.5, .5), 1.7), (.76, (.9, -.5, .4), 1.4)))
coral([(1.9, .5, 1.4), (3.8, 1.2, 1.9), (5.6, .8, 2.6), (6.6, 2.4, 4.6)], .46, 'Head', ((.3, (.1, -1, .6), 1.6), (.52, (1, -.2, .1), 1.6), (.7, (-.5, -.6, .8), 1.3)))
coral([(0, -.6, 2.5), (0, .1, 3.8), (0, -.1, 4.6), (0, .9, 5.7)], .4, 'Head', (), False); coral([(.0, -.05, 3.7), (.55, -.1, 4.2), (1.0, .3, 5.1)], .2, 'Head', ())
coral([(1.05, -.9, 2.35), (1.5, -1.1, 3.2), (2.2, -.7, 4.2)], .28, 'Head', ((.5, (.8, -.6, .5), .9),))
for f, z, k in ((3.0, 1.45, .62), (3.95, 1.12, .52), (4.8, 1.08, .42)): m.rock([(-.55, -.8), (0, -1.1), (.55, -.8), (.7, .3), (0, 1.0), (-.7, .3)], .34, (0, -f, z), (4 if f > 3.5 else 26, 0, 0), 'Head', 'brow', ('Rock', 'RockL', 'RockL'), k=k, base=.3, peak=(0, .1), mirror=False)      # пластины по носу
# воротник за головой: клинья плавников закрывают стык
for i, (a, l) in enumerate(((12, 2.0), (38, 2.4), (66, 2.7), (92, 2.9), (116, 2.6))):
    t = math.radians(a); o = A(math.sin(t), 0, math.cos(t)); p = A(2.5 * math.sin(t), .3, .15 + (2.0 if a < 90 else 1.7) * math.cos(t)); m.lock([p - o * .15 + A(0, -.7, 0), p + o * .5 + A(0, .4 * l, 0), p + o * .55 + A(0, 1.0 * l, 0)], .62, .2, tuple(o + A(0, .2, 0)), ['Neb1', 'Neb3'], 'Head', 'ruff', n=4, w0=.8, border=[.66], zig=.1)
m.place(('head', 'jaw', 'brow', 'mark', 'coral', 'ruff'), HEAD, (PITCH, 0, 0), KH)

# ---------- плавники: лопасть с толщиной, цвет полосами с зубцами, светящаяся кромка ----------
def blade(lead, trail, th, nu, V_, cols, wt, group='fin', scal=.35, camber=(0, 0, 0), mirror=True):
    L, T = [A(*p) for p in lead], [A(*p) for p in trail]; G = np.zeros((nu + 1, len(V_), 3)); N = np.zeros((nu + 1, 3))
    for i in range(nu + 1):
        u = i / nu; a, c = _bez(L, u), _bez(T, u); d = unit(_bez(L, min(1, u + .02)) - _bez(L, max(0, u - .02))); e = c - a; N[i] = unit(np.cross(d, e)); ext = e * (scal * (1 if i % 2 else -.15) * (0 if i in (0, nu) else 1) * .5)
        for j, v in enumerate(V_): z = .05 * (1 if i % 2 else -1) if 0 < j < len(V_) - 2 else 0; G[i, j] = a + (e + ext) * (v + z) + A(*camber) * math.sin(math.pi * v) * (1 - u)
    for s in ((1, -1) if mirror else (1,)):
        for f in (1, -1):
            for i in range(nu):
                for j in range(len(V_) - 1):
                    q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; H = lambda a, b_: G[a, b_] + N[a] * f * th * (1 - .8 * a / nu) * (0 if b_ in (0, len(V_) - 1) else math.sin(math.pi * min(1, V_[b_] * .8 + .28)))
                    for t in ((0, 1, 2), (0, 2, 3)) if i % 2 else ((0, 1, 3), (1, 2, 3)):
                        P = np.array([H(*q[k]) for k in t]); w = [wt(q[k][0] / nu, V_[q[k][1]]) for k in t]; nn = np.cross(P[1] - P[0], P[2] - P[0])
                        if np.linalg.norm(nn) < 1e-7: continue
                        fl = nn @ N[i] * f < 0; P = P * A(s, 1, 1)
                        if fl != (s < 0): P, w = P[[0, 2, 1]], [w[0], w[2], w[1]]
                        m.t.append([cols[min(j, len(cols) - 1)], P, [{side(b_, s < 0): x for b_, x in d_.items()} for d_ in w], group])
def finw(a, b1, b2=None, k=.42):
    def f(u, v):
        if u < .02: return {a: .6, b1: .4}
        if b2 is None: return {b1: 1.0}
        x = max(0, min(1, (u - k + .14) / .28)); return {n: w for n, w in ((b1, 1 - x), (b2, x)) if w > .02}
    return f
C5 = ['Main', 'Neb1', 'Neb2', 'Neb3', 'Glow']; V5 = [0, .2, .45, .7, .93, 1]
blade([(2.4, -4.3, 9.2), (6.0, -6.6, 9.6), (9.4, -4.8, 13.8), (12.2, 1.4, 16.4)], [(2.3, -.9, 7.4), (5.4, .4, 6.8), (9.2, 1.6, 9.4), (12.2, 1.4, 16.4)], .5, 15, V5, C5, finw('Chest', 'FinAL1', 'FinAL2'), scal=.34)
blade([(2.6, -.2, 7.4), (5.4, -1.0, 6.2), (8.6, .4, 4.6), (10.2, 4.6, 2.8)], [(2.3, 2.7, 6.9), (4.6, 4.0, 5.2), (7.6, 5.0, 3.4), (10.2, 4.6, 2.8)], .38, 12, V5, C5, finw('Body', 'FinBL1', 'FinBL2'), scal=.34)
blade([(1.5, 4.0, 8.2), (3.6, 4.0, 7.9), (5.8, 5.4, 7.4), (6.8, 8.6, 7.8)], [(1.3, 6.4, 8.2), (2.9, 7.2, 7.6), (4.9, 8.4, 7.0), (6.8, 8.6, 7.8)], .28, 9, V5, C5, finw('Tail', 'FinCL1'), scal=.34)
# хвост-полумесяц
blade([(0, 10.4, 11.0), (3.0, 10.6, 12.4), (7.4, 11.4, 13.6), (8.2, 8.2, 17.0)], [(0, 12.6, 13.4), (2.4, 13.0, 14.2), (6.2, 13.6, 15.2), (8.2, 8.2, 17.0)], .4, 13, V5, C5, lambda u, v: {'Tail3': 1.0} if u < .05 else ({'Tail3': .5, 'FlukeL': .5} if u < .15 else {'FlukeL': 1.0}), 'fluke', scal=.32)

# ---------- планета ----------
def ico():
    p = (1 + 5 ** .5) / 2; V = [unit(A(*v)) for v in ((-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1))]
    return V, [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
def planet(c, r, bone):
    V, F = ico(); c = A(*c); rnd = np.random.default_rng(5); RR = rotm(18, 12, 25); w = [{bone: 1.0}] * 3
    for f in F: m.t.append(['GlowCore', np.array([c + V[i] * r * .8 for i in f]), w, 'planet'])
    for q, f in enumerate(F):
        n = unit(sum(V[i] for i in f)); far = n @ unit(A(.75, -.45, .5)); off = .04 if far < .45 else .16 + 1.15 * (far - .45) * r; sp = .985 if far < .45 else .9; o = c + n * off
        ot = [o + (n * .0 + V[i] * r) * sp for i in f]; it = [o + V[i] * r * .7 * sp for i in f]; md = [o + unit(V[f[i]] + V[f[(i + 1) % 3]]) * r * sp * (1 + rnd.uniform(-.04, .07)) for i in range(3)]; band = 'RockL' if abs((RR @ n)[2]) < .32 else ('Rock' if (RR @ n)[2] < .7 else 'Neb1')
        T = [(ot[0], md[0], md[2]), (md[0], ot[1], md[1]), (md[2], md[1], ot[2]), (md[0], md[1], md[2])] + [(it[0], it[2], it[1])]
        for i in range(3): k = (i + 1) % 3; T += [(ot[i], it[i], it[k]), (ot[i], it[k], md[i]), (md[i], it[k], ot[k])]
        for z, t in enumerate(T): m.t.append([band if z < 4 else 'Rock', np.array(t), w, 'planet'])
planet(PL, 2.1, 'Planet')
def ring(c, r0, r1, rot, col, bone, th=.09, n=26, a0=0, a1=360):
    R_ = rotm(*rot); c = A(*c); P = lambda a, r, h: c + R_ @ A(math.cos(a) * r, math.sin(a) * r, h); full = a1 - a0 >= 360; G = []
    for i in range(n + (0 if full else 1)): a = math.radians(a0 + (a1 - a0) * i / n); G.append([P(a, r0, 0), P(a, (r0 + r1) / 2, th), P(a, r1, 0), P(a, (r0 + r1) / 2, -th)])
    for i in range(n):
        A_, B_ = G[i], G[(i + 1) % len(G)]
        for j in range(4):
            k = (j + 1) % 4
            for t in ((A_[j], B_[j], B_[k]), (A_[j], B_[k], A_[k])):
                t = np.array(t); nn = np.cross(t[1] - t[0], t[2] - t[0]); cc = (sum(A_) + sum(B_)) / 8
                if nn @ (t.mean(0) - cc) < 0: t = t[[0, 2, 1]]
                m.t.append([col[0] if j in (0, 3) else col[1], t, [{bone: 1.0}] * 3, 'ring'])
RT = (16, -14, 0); ring(PL, 2.85, 3.6, RT, ('Ring', 'CoralTip'), 'Ring'); ring(PL, 3.8, 4.3, RT, ('Neb3', 'Ring'), 'Ring', .06)
RR = rotm(*RT); ROCK = [(-.5, -.35), (.1, -.6), (.6, -.2), (.45, .4), (-.2, .55), (-.6, .15)]
for a, r, k in ((20, 3.7, .5), (75, 3.7, .36), (150, 3.75, .6), (215, 3.7, .38), (290, 3.75, .48)): p = A(*PL) + RR @ A(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r, 0); m.rock(ROCK, .5, tuple(p), (a, a * 2, a), 'Ring', 'ring', ('Rock', 'RockL', 'RockL'), k=k, base=.45, mirror=False)      # астероиды в кольце

# ---------- хребет: кратер под планетой, гряда скал и кристаллы до хвоста ----------
Y_ = [q[0] for q in SP]; topz = lambda y: np.interp(y, Y_, [q[1] + q[3] for q in SP]); wid = lambda y: np.interp(y, Y_, [q[2] for q in SP]); mid = lambda y: np.interp(y, Y_, [q[1] for q in SP]); bn_ = lambda y: 'Chest' if y < -1.1 else 'Body' if y < 3.6 else 'Tail' if y < 6.6 else 'Tail2' if y < 9.2 else 'Tail3'
def hullpt(y, a):
    """Точка на боку: a угол от верха, градусы. Возвращает точку и нормаль."""
    f = lambda y, a: A(wid(y) * math.sin(math.radians(a)) ** .88 if a > 0 else 0, y, mid(y) + (topz(y) - mid(y)) * max(0, math.cos(math.radians(a))) ** .88 if a < 90 else mid(y))
    p = f(y, a); n = np.cross(f(y + .1, a) - p, f(y, a + 1) - p); return p, unit(n if n @ (p - A(0, y, mid(y))) > 0 else -n)
for y, h, w in ((-3.6, 1.5, .5), (3.6, 1.9, .62), (4.9, 1.7, .55), (6.1, 1.45, .48), (7.2, 1.2, .4), (8.2, 1.0, .33), (9.1, .8, .27)):      # гряда по центру
    z = topz(y); m.lock([(0, y - .3, z - .5), (0, y + .1, z + h * .55), (0, y + .7 * h, z + h)], w, w * .8, (1, 0, 0), ['Rock', 'RockL'], bn_(y), 'ridge', n=3, sides=5, w0=.95, peak=.1, border=[.5], mirror=False)
PLATE = [(-.75, -.5), (-.1, -.9), (.75, -.6), (.95, .25), (.2, .85), (-.65, .6)]
for y, a, k, h, sp in ((-1.9, 16, 1.25, .8, 10), (-.6, 34, 1.15, .7, -20), (.9, 30, 1.25, .9, 15), (2.4, 20, 1.1, .8, -10), (-2.9, 36, .8, .5, 30), (2.9, 46, .8, .5, 10), (.2, 58, .75, .45, 0)):      # плиты кратера
    p, n = hullpt(y, a); m.rock(PLATE, h, tuple(p), (-math.degrees(math.asin(n[1])), math.degrees(math.atan2(n[0], n[2])), sp), bn_(y), 'plates', ('Rock', 'RockL', 'RockL'), k=k, top=.6, peak=(.12, .08))
for y, a, l, w, lean in ((-1.2, 20, 1.5, .28, (.5, -.3, 0)), (.2, 38, 1.7, .3, (.6, .0, 0)), (1.7, 24, 1.5, .28, (.4, .4, 0)), (-2.6, 14, 1.0, .22, (.3, -.6, 0)), (3.1, 26, 1.1, .22, (.4, .5, 0)), (4.4, 24, .9, .18, (.5, .5, 0)), (5.7, 26, .8, .16, (.5, .5, 0))):      # кристаллы
    p, n = hullpt(y, a); m.crystal(tuple(p - n * .1), tuple(n + A(*lean)), l, w, ['Glow', 'Glow'], bn_(y), 'gems', sides=5)
# созвездие на боку
ST = [(-3.9, 62, .34), (-2.5, 78, .24), (-1.0, 66, .42), (.7, 84, .26), (2.2, 68, .36), (3.8, 82, .24), (5.2, 66, .3), (6.8, 84, .22)]; Q = [hullpt(y, a) for y, a, _ in ST]
for i, ((p, n), (y, a, k)) in enumerate(zip(Q, ST)):
    star(tuple(p + n * .05), tuple(n), k, 'GlowStar', bn_(y), 'stars', h=.1)
    if i:
        p0, n0 = Q[i - 1]; d = unit(p - p0); a0, a1 = p0 + d * ST[i - 1][2] * .8, p - d * k * .8; mm = hullpt((ST[i - 1][0] + y) / 2, (ST[i - 1][1] + a) / 2); nn = unit(n + n0); c0 = (a0 + a1) / 2; c0 = c0 + nn * max(0, (mm[0] - c0) @ nn)
        m.lock([a0 + n0 * .04, 2 * c0 - (a0 + a1) / 2 + nn * .05, a1 + n * .04], .035, .05, tuple(nn), ['GlowStar'], {bn_(y): .5, bn_(ST[i - 1][0]): .5} if bn_(y) != bn_(ST[i - 1][0]) else bn_(y), 'stars', n=3, sides=3, prof=lambda s: 1.0)
for P_, L in (([(2.4, -4.3, 9.2), (6.0, -6.6, 9.6), (9.4, -4.8, 13.8), (12.2, 1.4, 16.4)], ((.16, .42), (.3, .38), (.44, .32), (.58, .26), (.71, .2))), ([(2.6, -.2, 7.4), (5.4, -1.0, 6.2), (8.6, .4, 4.6), (10.2, 4.6, 2.8)], ((.22, .3), (.4, .25), (.58, .2)))):      # каменные бугры по передней кромке
    Q = [A(*q) for q in P_]
    for u, k in L: c, d = _bez(Q, u), unit(_bez(Q, u + .02) - _bez(Q, u - .02)); f = unit(A(0, -1, .1) - d * (A(0, -1, .1) @ d)); m.lock([c - f * .25 - d * .3, c + f * k * 1.1 + d * k * .5, c + f * k * 1.2 + d * k * 2.6], k * .75, k * .6, tuple(np.cross(f, d)), ['Rock', 'RockL'], 'FinAL1' if P_[0][1] < -3 and u < .42 else 'FinAL2' if P_[0][1] < -3 else 'FinBL1' if u < .42 else 'FinBL2', 'plates', n=3, sides=5, w0=.9, peak=.1, border=[.6])
# звёзды на плавниках
for L_, T_, bn, pts in (([(2.4, -4.3, 9.2), (6.0, -6.6, 9.6), (9.4, -4.8, 13.8), (12.2, 1.4, 16.4)], [(2.3, -.9, 7.4), (5.4, .4, 6.8), (9.2, 1.6, 9.4), (12.2, 1.4, 16.4)], ('FinAL1', 'FinAL2'), ((.22, .38, .4), (.38, .5, .26), (.5, .3, .36), (.66, .45, .28), (.8, .4, .2))), ([(2.6, -.2, 7.4), (5.4, -1.0, 6.2), (8.6, .4, 4.6), (10.2, 4.6, 2.8)], [(2.3, 2.7, 6.9), (4.6, 4.0, 5.2), (7.6, 5.0, 3.4), (10.2, 4.6, 2.8)], ('FinBL1', 'FinBL2'), ((.3, .36, .3), (.5, .48, .22), (.66, .36, .26)))):
    L_, T_ = [A(*q) for q in L_], [A(*q) for q in T_]
    for u, v, k in pts:
        a, c = _bez(L_, u), _bez(T_, u); d = _bez(L_, u + .02) - _bez(L_, u - .02); n = unit(np.cross(d, c - a)); th = (.5 if bn[0] == 'FinAL1' else .38) * (1 - .8 * u) * math.sin(math.pi * min(1, v * .8 + .28))
        for sg in (1, -1): star(tuple(a + (c - a) * v + n * sg * (th + .03)), tuple(n * sg), k, 'GlowStar', bn[0] if u < .42 else bn[1], 'stars', up=tuple(d), h=.08)
if __name__ == '__main__': shots(m, face=(A(0, -8.4, 11.2), 4.8))
