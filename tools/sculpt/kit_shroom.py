"""Мир «светящийся лес»: 12 предметов одного набора. Замысел: ночь, лес выше головы, свет идёт снизу, из-под шляпок. Земля тёмная, бирюзовая, поэтому всё держится на кремовых ножках, сиреневых и розовых шляпках и мятных пластинках.
Правило цвета: мятный свет это декор и польза, тёплый жёлтый на красном это опасность (o1, o2, r). Верх у шляпок светлее, корни сверху во мху.
a колокол: высокий гриб на гнутой ножке с юбкой, под краем висят капли света, у ног двое детей; b гриб на ходулях: корни подняли ножку над землёй аркой, под ней горит огонёк, шляпка широкая, как стол; c три папоротника-улитки, в середине завитка светится бусина;
side вал из переплетённых корней во мху; bit1 трое светлячковых грибов; bit2 молодой завиток и камешек; o1 корень завязался красной петлёй с шипами, в петле висит тёплый плод; o2 поганка: толстая, красная, полосатая ножка, горящие бородавки; r споровый шар с порами;
s гриб-батут: ножка-гармошка и шляпка-мишень со стрелками вверх; gate два гриба-исполина кланяются друг другу и сводят шляпки над дорогой; big гриб-башня: окна, ступени-трутовики винтом, балкон, два гриба-флигеля.
Ворота и башню игрок видит со стороны +Y: главные виды там."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('shroom', {'Vio': '#8F55FF', 'VioL': '#C9A0FF', 'VioD': '#5A2BC4', 'Pink': '#FF5CAE', 'PinkL': '#FFAAD6', 'PinkD': '#B92C80', 'Blue': '#3E8BFF', 'BlueL': '#93CBFF', 'BlueD': '#2450C8',
    'Red': '#FF4632', 'RedL': '#FF8A4A', 'RedD': '#AE1B38', 'Stem': '#FFF1D8', 'Stem2': '#FFCDB5', 'Stem3': '#D08FB4', 'Gill': '#3B2A7E', 'Root': '#A25C7C', 'RootL': '#E89A8E', 'RootD': '#613069',
    'Moss': '#4FD089', 'MossL': '#B4F060', 'MossD': '#1E8A7C', 'Spot': '#FFF6E2', 'Dark': '#2A1B4A', 'Wood': '#A9683F', 'Gold': '#FFC23A', 'Glow': '#5CFFD0', 'GlowWarm': '#FFDF5E', 'GlowPink': '#FF7FE6'})

# ---------- помощники ----------
def spline(pts):
    """Гладкая кривая через точки: функция доли длины."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def steps(V): return lambda s: float(np.interp(s, np.linspace(0, 1, len(V)), V))
def tone(main, light, dark, hi=.55, lo=-.4): return lambda i, j, c, n: light if n[2] > hi else dark if n[2] < lo else main

def shape(m, G, col, group='hard', bone='Body', ends=(True, True), face=None):
    """Поверхность по кольцам точек (кольцо из одной точки это полюс). col: имя или функция(кольцо, сторона, центр, нормаль). ends: закрывать ли края. face: куда смотрит незамкнутый лист."""
    tr = []
    for i in range(len(G) - 1):
        a, b = G[i], G[i + 1]; n = max(len(a), len(b))
        for j in range(n):
            k = (j + 1) % n
            if len(b) == 1: tr.append((i, j, (a[j], a[k], b[0])))
            elif len(a) == 1: tr.append((i, j, (a[0], b[k], b[j])))
            elif np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-6: tr += [(i, j, (a[j], a[k], b[k])), (i, j, (a[j], b[k], b[j]))]
            else: tr += [(i, j, (a[j], a[k], b[j])), (i, j, (a[k], b[k], b[j]))]
    for q, i, e in ((G[0], 0, ends[0]), (G[-1], len(G) - 2, ends[1])):
        if e and len(q) > 2: tr += [(i, j, (q[0], q[j + 1], q[j]) if i == 0 and q is G[0] else (q[0], q[j], q[j + 1])) for j in range(1, len(q) - 1)]
    o = sum(p for r in G for p in r) / sum(len(r) for r in G); vol = sum(np.dot(p[0] - o, np.cross(p[1] - o, p[2] - o)) for _, _, p in tr)
    for i, j, p in tr:
        P = np.array(p); n = np.cross(P[1] - P[0], P[2] - P[0])
        if np.linalg.norm(n) < 1e-9: continue
        if (vol < 0) if face is None else (n @ A(*face) < 0): P, n = P[[0, 2, 1]], -n
        m.t.append([col(i, j, P.mean(0), unit(n)) if callable(col) else col, P, [{bone: 1.0}] * 3, group])

def rope(m, pts, r, col, n=8, sides=6, tip=False, squash=1.0, group='root', ends=(True, True), bone='Body', roll=0.0):
    """Ножка, корень, стебель: труба по кривой. r: число, список по длине или функция."""
    at = pts if callable(pts) else spline(pts); rr = r if callable(r) else steps(r) if isinstance(r, (list, tuple)) else (lambda s: r); G = []; x = None
    for i in range(n + 1):
        s = i / n; c = at(s); d = unit(at(min(1, s + .01)) - at(max(0, s - .01)))
        if x is None: x = np.cross(d, A(0, 1, 0)); x = x if np.linalg.norm(x) > .2 else np.cross(d, A(1, 0, 0))
        x = unit(x - d * (x @ d)); u = np.cross(d, x); k = rr(s)
        G.append([c] if tip and i == n else [c + (x * math.cos(2 * math.pi * (j + roll + .5 * (i % 2)) / sides) + u * squash * math.sin(2 * math.pi * (j + roll + .5 * (i % 2)) / sides)) * k for j in range(sides)])
    shape(m, G, col, group, bone, ends)

BELL = [(.95, -.06), (1.03, .02), (.9, .2), (.76, .46), (.55, .75), (.24, .94), (0, 1)]
DOME = [(.92, -.08), (1.0, .04), (.97, .22), (.8, .56), (.46, .87), (0, 1)]
FLAT = [(.93, -.14), (1, .06), (.94, .36), (.66, .74), (.32, .95), (0, 1.02)]

def cap(m, at, R, H, cols, rot=(0, 0, 0), prof=DOME, n=12, lobe=(0, 0), hole=.2, sag=.15, gill=('Glow', 'Gill'), pleats=0, sy=1.0, warts=0, spot=('Spot', .15, .3), seed=1, crown=3, stripe=None, group='cap'):
    """Шляпка. cols: бок, макушка, кромка; макушка начинается зубцами с пояса crown. Снизу пухлая гармошка пластинок gill = (светлая, тёмная), она свисает на sag от R ниже края, поэтому свет видно и сбоку.
    lobe = (сколько волн по краю, размах). stripe: цвет клиньев через один по поясам до crown. warts бородавок: spot = (цвет, радиус от R, высота от радиуса). Возвращает on(t, угол) -> точка и нормаль, t от 0 у края до 1 на макушке."""
    M, o = rotm(*rot), A(*at); w = lambda a, r: 1 + lobe[1] * math.cos(lobe[0] * a + seed) * r; pt = lambda r, z, a: M @ A(R * r * w(a, r) * math.cos(a), R * r * w(a, r) * sy * math.sin(a), H * z) + o
    G = [[pt(r, z, 0)] if r == 0 else [pt(r, z + (.04 * math.sin(3 * j + seed) if 1 < i else 0), 2 * math.pi * (j + .5 * (i % 2)) / n) for j in range(n)] for i, (r, z) in enumerate(prof)]; Z = M @ A(0, 0, 1)
    def col(i, j, c, q):
        up = (c - o) @ Z > H * (prof[i][1] + prof[i + 1][1]) / 2; k = i + up
        return cols[2] if i == 0 else cols[1] if k > crown else stripe if stripe and j % 2 and i > 0 else cols[0]
    shape(m, G, col, group, ends=(False, False)); N = 2 * (pleats or n)
    g = lambda r, z, j: M @ A(R * r * w(2 * math.pi * j / N, r) * math.cos(2 * math.pi * j / N), R * r * w(2 * math.pi * j / N, r) * sy * math.sin(2 * math.pi * j / N), H * prof[0][1] + R * z) + o
    shape(m, [[g(.95, .03, j) for j in range(N)], [g(.62, -sag + .07 * (j % 2), j) for j in range(N)], [g(hole, -sag * .5 + .05 * (j % 2), j) for j in range(N)]], lambda i, j, c, q: gill[j % 2], 'gill', ends=(False, False), face=-Z)
    P = np.array(prof[1:]); S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P * A(R, H)[None], axis=0), axis=1))]; S /= S[-1]
    def on(t, a):
        a = math.radians(a); i = max(0, min(int(np.searchsorted(S, t, 'right')) - 1, len(P) - 2)); k = (t - S[i]) / (S[i + 1] - S[i]); r, z = P[i] * (1 - k) + P[i + 1] * k; dr, dz = (P[i + 1] - P[i]) * A(R, H)
        return pt(r * math.cos(math.pi / n) ** .7, z, a), unit(M @ A(dz * math.cos(a), dz * math.sin(a), -dr))
    for i in range(warts): t = .22 + .6 * ((i * .618 + .13 * seed) % 1); p, q = on(t, 137.5 * i + 40 * seed); k = R * spot[1] * (1.25 - .55 * t) * (.8 + .4 * ((i * 7) % 3) / 2); wart(m, p, q, k, k * spot[2], spot[0])
    return on

def wart(m, p, n, r, h, col, sides=5, top=None):
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, 1, .2))); y = np.cross(n, x); ring = lambda k, z: [A(*p) + (x * math.cos(2 * math.pi * j / sides) + y * math.sin(2 * math.pi * j / sides)) * r * k + n * z for j in range(sides)]
    shape(m, [ring(1, -h * .6), ring(.72, h * .8), [A(*p) + n * h * 1.1]], (lambda i, j, c, q: (top or col) if i else col), 'wart', ends=(False, True))

def leaf(m, p, d, up, l, w, cols, t=.22, bend=0.0, group='leaf', at=.42):
    """Лист, перо, лепесток из восьми граней: cols верх и низ."""
    d, u = unit(A(*d)), A(*up); u = unit(u - d * (u @ d)); x = np.cross(d, u); p = A(*p); c = p + d * l * at + u * bend * l * .5; E = [p, c + x * w, p + d * l - u * bend * l * .6, c - x * w]
    for s, col in ((1, cols[0]), (-1, cols[1])):
        q = c + u * t * s
        for i in range(4): P = np.array([E[i], E[(i + 1) % 4], q]); nn = np.cross(P[1] - P[0], P[2] - P[0]); m.t.append([col, P if nn @ u * s > 0 else P[[0, 2, 1]], [{'Body': 1.0}] * 3, group])

def bead(m, p, r, col, k=1.5):
    """Капля света."""
    p = A(*p); shape(m, [[p + A(0, 0, r * k)], [p + A(r * math.cos(2 * math.pi * j / 5), r * math.sin(2 * math.pi * j / 5), -r * .15) for j in range(5)], [p - A(0, 0, r)]], col, 'bead')

def drop(m, p, l, r, col='Glow', thread='Stem3'):
    """Капля на нитке: висит от точки p на длину l."""
    p = A(*p); q = p - A(0, 0, l); w = r * .3; shape(m, [[p + A(w * math.cos(2.1 * j), w * math.sin(2.1 * j), 0) for j in range(3)], [q + A(w * math.cos(2.1 * j), w * math.sin(2.1 * j), r) for j in range(3)]], thread, 'bead', ends=(False, False)); bead(m, q, r, col)

def stem(m, pts, r, n=6, sides=8, group='stem', ends=(False, False), cols=('Stem', 'Stem2', 'Stem3')):
    """Ножка: волокна через одно, низ темнее."""
    rope(m, pts, r, lambda i, j, c, q: cols[2] if q[2] < -.55 else cols[1] if j % 3 == 0 or i == 0 else cols[0], n, sides, group=group, ends=ends)

def skirt(m, at, rot, r0, r1, h, n=9, cols=('Stem', 'Pink'), zig=.35):
    """Юбка-кольцо на ножке с зубчатым краем."""
    M, o = rotm(*rot), A(*at); ring = lambda r, z, zz=0.0, n=n: [M @ A(r * math.cos(math.pi * j / n), r * math.sin(math.pi * j / n), z - zz * (j % 2)) + o for j in range(2 * n)]
    shape(m, [ring(r0, 0), ring(r1, -h, h * zig), ring(r0 * .9, -h * .45)], lambda i, j, c, q: cols[i % 2], 'skirt', ends=(False, False))

def shroom(m, at, h, R, H, cols, lean=(0, 0), n=8, sides=6, prof=DOME, warts=3, seed=1, r=.3, stemn=3, spot=('Spot', .24, .4), pleats=6, gill=('Glow', 'Gill'), **k):
    """Малый гриб целиком: ножка с наклоном lean (градусы) и шляпка."""
    o = A(*at); ax, ay = (math.radians(v) for v in lean); top = o + A(math.sin(ay) * h, -math.sin(ax) * h, h * math.cos(ax) * math.cos(ay)); mid = o + (top - o) * .5 + A(-math.sin(ay) * h * .16, math.sin(ax) * h * .16, 0)
    stem(m, [o, mid, top + (top - mid) * .12], [R * r * 1.45, R * r * .95, R * r], stemn, sides); return cap(m, top, R, H, cols, (lean[0] * 1.15, lean[1] * 1.15, 0), prof, n, warts=warts, spot=spot, seed=seed, pleats=pleats, hole=r * .8, gill=gill, **k)

def mini(m, at, h, R, cols, lean=(0, 0), n=6, gill='Glow'):
    """Самый малый гриб, 44 треугольника: свет под шляпкой, бок, макушка."""
    n0 = len(m.t); shape(m, [[A(k * math.cos(1.571 * j), k * math.sin(1.571 * j), z) for j in range(4)] for k, z in ((R * .44, -.1), (R * .3, h))], 'Stem', 'stem', ends=(False, False)); ring = lambda r, z, s=0: [A(r * R * math.cos(2 * math.pi * (j + s) / n), r * R * math.sin(2 * math.pi * (j + s) / n), h + z * R) for j in range(n)]
    shape(m, [[A(0, 0, h - R * .16)], ring(1, 0), ring(.74, .62, .5), [A(0, 0, h + R * .95)]], lambda i, j, p, q: gill if i == 0 else cols[0] if i == 1 else cols[1], 'cap'); m.turn(n0, (lean[0], lean[1], 0), at)

def fern(m, at, yaw, h, r, cols=('Moss', 'MossL', 'MossD'), turns=1.75, n=22, sides=5, leaves=7, L=.3, core='GlowWarm', k=.27, upto=.62):
    """Папоротник-улитка: стебель поднимается и закручивается, по спинке идут пары листочков, в середине бусина. L длина листочка от h, k радиус завитка от h."""
    q = h * k; C = A(q - .06 * h, 0, h - q * 1.05); P = [A(.12 * h, 0, -.02 * h), A(.02 * h, 0, .26 * h)]; M = 18
    for i in range(M + 1): f = i / M * turns * 2 * math.pi - .35; P.append(C + A(-math.cos(f), 0, math.sin(f)) * q * math.exp(-.155 * max(0, f)))
    R = rotm(0, 0, yaw); o = A(*at); P = [R @ p + o for p in P]; S = spline(P); Cw = R @ C + o; Y = R @ A(0, 1, 0)
    rope(m, S, lambda s: r * (1.3 - .95 * s), lambda i, j, c, w: cols[2] if w[2] < -.45 else cols[1] if (c - Cw) @ w > .55 * np.linalg.norm(c - Cw) else cols[0], n, sides, tip=True, group='fern')
    for i in range(leaves):
        s = .1 + (upto - .1) * i / max(1, leaves - 1); p = S(s); d = unit(S(s + .02) - S(s - .02)); out = unit(np.cross(Y, d)); out = out if out @ (p - Cw) > 0 else -out; l = h * L * (1.05 - .7 * i / leaves)
        for e in (1, -1): leaf(m, p + Y * e * r * .4, out * .35 + Y * e * .8 + d * .5, out, l, l * .27, (cols[1], cols[2]), l * .08, .16)
    if core: b = r * 1.1; shape(m, [[Cw + Y * b]] + [[Cw + (R @ A(math.cos(2 * math.pi * j / 6), 0, math.sin(2 * math.pi * j / 6))) * b for j in range(6)]] + [[Cw - Y * b]], core, 'core')

# ---------- декор ----------
@K.prop
def shroom_a(m):
    stem(m, [(-2.6, 0, -.2), (-1.5, 0, 3), (.7, .1, 8), (1.5, 0, 13), (.7, 0, 18.6)], [3.4, 1.95, 1.6, 1.55, 1.8], 7, 8)
    on = cap(m, (.6, 0, 16.4), 8.8, 9.9, ('Vio', 'VioL', 'Pink'), (0, -9, 0), BELL, 14, (5, .06), hole=.2, sag=.2, pleats=10, warts=7, spot=('Spot', .17, .45), seed=2, crown=3)
    skirt(m, (1.45, 0, 12.8), (0, 4, 0), 1.5, 3.9, 2.0, 7)
    for i, a in enumerate((25, 118, 200, 290)): p, q = on(0, a); drop(m, p * A(.94, .94, 1) + A(0, 0, .1), (2.8, 4.4, 3.4, 5.0)[i], .85)
    shroom(m, (3.6, -1.8, 0), 6.6, 4.3, 3.8, ('Pink', 'PinkL', 'PinkD'), (12, 20), 9, 6, warts=3, seed=3)
    shroom(m, (-5.0, 2.0, 0), 3.4, 2.8, 2.5, ('Blue', 'BlueL', 'BlueD'), (-14, -20), 7, 5, warts=2, seed=4, stemn=2, pleats=5)

@K.prop
def shroom_b(m):
    T = A(0, 0, 7.0)
    for i, (a, l) in enumerate(((10, 7.2), (82, 6.0), (150, 7.4), (222, 6.2), (296, 6.8))): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); rope(m, [T + d * .4 + A(0, 0, 1.0), A(0, 0, 6.8) + d * l * .45, A(0, 0, 3.4) + d * l * .84, d * l + A(0, 0, -.1)], [1.6, 1.15, .85, 1.25], tone('Root', 'MossL' if i % 2 else 'RootL', 'RootD', .4), 4, 5, ends=(False, False))
    stem(m, [(0, 0, 6.0), (-.5, 0, 8.6), (.2, 0, 11.6)], [2.8, 1.8, 2.2], 3, 8)
    bead(m, (0, 0, 2.7), 1.7, 'Glow', 1.4)
    cap(m, (.2, 0, 11.2), 10.0, 4.6, ('Pink', 'PinkL', 'PinkD'), (4, 7, 0), FLAT, 14, (4, .05), hole=.24, sag=.1, pleats=10, warts=8, spot=('Spot', .15, .4), seed=5, crown=2)
    d = A(math.cos(3.5), math.sin(3.5), 0); cap(m, A(0, 0, 8.6) + d * 2.6, 3.4, 2.3, ('Vio', 'VioL', 'VioD'), (0, 0, 0), DOME, 8, hole=.1, pleats=5, crown=2, seed=2)
    for i, (a, l) in enumerate(((46, 5.4), (186, 5.0), (262, 5.6))): mini(m, (l * math.cos(math.radians(a)), l * math.sin(math.radians(a)), 0), 1.6 + .5 * i, 1.35 + .2 * i, ('Blue', 'BlueL'), (0, 8 - 8 * i))

@K.prop
def shroom_c(m):
    fern(m, (-1.4, .5, 0), 18, 12, .95, n=22, leaves=8); fern(m, (1.4, -1.4, 0), -75, 8.2, .72, n=17, leaves=6); fern(m, (-1.4, -1.0, 0), 200, 5.8, .58, n=15, leaves=5)
    m.stone((0, 0, 0), (3.2, 3.0, 1.1), 'RootD', 3, 14, flat=-.05, top='MossD', topn=.5)

@K.prop
def shroom_side(m):
    L = 10.3; Y = np.linspace(-L, L, 7); w = 2 * math.pi / 20.6; X = (-4.5, -2.9, 0, 2.9, 4.5); Z = (0, 1.7, 2.6, 1.7, 0); G = [[A(x + (.4 * math.sin(w * y + x) if 0 < i < 4 else 0), y, z * (1 + .2 * math.sin(2 * w * y + i))) for i, (x, z) in enumerate(zip(X, Z))] for y in Y]
    for a, b in zip(G, G[1:]):
        for i in range(4):
            for P in ((a[i], a[i + 1], b[i + 1]), (a[i], b[i + 1], b[i])): P = np.array(P); n = np.cross(P[1] - P[0], P[2] - P[0]); m.t.append(['MossD' if i in (0, 3) else 'Moss', P if n[2] > 0 else P[[0, 2, 1]], [{'Body': 1.0}] * 3, 'mound'])
    for ph, x0, ax, z0, az, r, c in ((0, -.6, 2.7, 3.1, 1.6, 1.35, ('Root', 'RootL', 'RootD')), (math.pi, .4, 2.5, 3.3, 1.5, 1.2, ('Root', 'MossL', 'RootD'))):
        rope(m, lambda s: A(x0 + ax * math.sin(w * (s - .5) * 20.6 + ph + .6), (s - .5) * 20.6, z0 + az * math.cos(w * (s - .5) * 20.6 + ph)), r, tone(*c, .62), 8, 5)
    mini(m, (-3.2, -4.4, 1.2), 2.2, 1.5, ('Pink', 'PinkL'), (0, -10), 5); mini(m, (3.1, 3.6, 1.2), 2.6, 1.6, ('Vio', 'VioL'), (0, 10), 5)

@K.prop
def shroom_bit1(m):
    mini(m, (0, .2, 0), 2.0, 1.35, ('Vio', 'VioL'), (0, 6)); mini(m, (1.4, -.6, 0), 1.2, .95, ('Pink', 'PinkL'), (6, 18)); mini(m, (-1.3, -.6, 0), .8, .85, ('Blue', 'BlueL'), (8, -16))

@K.prop
def shroom_bit2(m):
    fern(m, (0, 0, 0), 25, 3.0, .36, n=11, sides=4, leaves=0, k=.3, turns=1.2)
    for a, l in ((60, 1.9), (190, 2.0), (305, 1.7)): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), .5); leaf(m, (0, 0, .05), d, (0, 0, 1), l, .5, ('MossL', 'MossD'), .14, .25)
    m.stone((1.3, .9, 0), (.95, .8, .7), 'Root', 5, 9, flat=-.05, top='RootL', topn=.4)

# ---------- препятствия ----------
@K.prop
def shroom_o1(m):
    P = [(-4.5, -1.3, -.2), (-3.7, -1.3, 1.6), (-1.0, -1.2, 3.0), (2.2, -.9, 4.3), (3.6, -.3, 6.3), (2.2, .2, 8.3), (-.2, .3, 8.9), (-2.6, .3, 8.0), (-3.6, .5, 6.0), (-2.0, 1.0, 4.0), (1.0, 1.2, 2.9), (3.7, 1.3, 1.5), (4.5, 1.3, -.2)]; S = spline(P)
    rope(m, S, lambda s: 1.0 + .22 * math.sin(math.pi * s) + (.25 if s < .04 or s > .96 else 0), lambda i, j, c, n: 'GlowWarm' if i % 4 == 1 else 'RedD' if n[2] < -.35 else 'RedL' if n[2] > .5 else 'Red', 26, 7)
    C = A(0, 0, 6.2)
    for i, s in enumerate((.16, .3, .39, .47, .55, .63, .72, .86)): p = S(s); d = unit(S(s + .01) - S(s - .01)); o = p - C if .28 < s < .74 else A(0, 0, 1); o = unit(o - d * (o @ d)); m.cyl(p + o * .8, p + o * 2.3, .55, 0, 'Spot', 5, group='thorn')
    drop(m, (-.1, .2, 7.9), 2.2, .95, 'GlowWarm', 'RedD')
    for a, x in ((0, -4.4), (180, 4.4)): m.stone((x * .98, -1.3 if x < 0 else 1.3, 0), (1.3, 2.2, .9), 'RootD', 4, 12, flat=-.05, top='Moss', topn=.5)
    shroom(m, (-3.6, 1.8, 0), 2.4, 1.6, 1.4, ('Red', 'RedL', 'RedD'), (-10, -12), 7, 5, warts=3, spot=('GlowWarm', .26, .3), gill=('Spot', 'RedD')); shroom(m, (3.3, -1.9, 0), 3.0, 1.9, 1.6, ('Red', 'RedL', 'RedD'), (12, 10), 7, 5, warts=3, spot=('GlowWarm', .26, .3), gill=('Spot', 'RedD'), seed=2)

@K.prop
def shroom_o2(m):
    P = [(.5, 0, -.1), (-.1, 0, 2.0), (-.2, 0, 4.0), (.2, 0, 5.8)]
    rope(m, P, [2.9, 2.2, 1.9, 2.0], lambda i, j, c, n: ('Red', 'Spot')[i % 2], 6, 9, group='stem', ends=(False, False))
    on = cap(m, (.2, 0, 5.0), 5.5, 5.1, ('Red', 'RedL', 'RedD'), (5, -5, 0), [(.86, -.12), (1.0, -.02), (1.0, .2), (.84, .52), (.5, .84), (0, 1)], 13, (6, .05), hole=.34, pleats=9, gill=('GlowWarm', 'RedD'), seed=1)
    for t, a, r in ((.32, 20, 1.15), (.3, 95, .95), (.34, 160, 1.2), (.28, 230, 1.0), (.33, 300, 1.15), (.66, 60, .95), (.62, 185, .9), (.66, 290, .85), (.95, 0, 1.15)): p, n = on(t, a); wart(m, p, n, r, r * .5, 'Spot', 6, 'GlowWarm')
    skirt(m, (-.15, 0, 4.4), (0, 0, 0), 1.9, 3.4, 1.3, 8, ('Spot', 'RedD'), .5)
    shroom(m, (3.6, 1.5, 0), 2.6, 1.9, 1.7, ('Red', 'RedL', 'RedD'), (-8, 14), 8, 6, warts=3, spot=('GlowWarm', .26, .3), gill=('Spot', 'RedD'), seed=2)
    for a in (40, 130, 215, 320): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); rope(m, [d * 1.8 + A(.4, 0, .9), d * 3.2 + A(.4, 0, .6), d * 4.3 + A(.4, 0, -.1)], [.9, .7, .35], tone('Root', 'Moss', 'RootD'), 3, 5)

@K.prop
def shroom_r(m):
    m.stone((0, 0, 5), (4.2, 4.2, 4.2), 'RedD', 1, 34, flat=-9); N = 30
    for i in range(N):
        ph = math.acos(1 - 2 * (i + .5) / N); th = i * 2.39996; n = A(math.cos(th) * math.sin(ph), math.cos(ph), math.sin(th) * math.sin(ph)); sec = int(((math.atan2(n[2], n[0]) / (2 * math.pi)) % 1) * 6) % 2; r = 1.12 + .22 * ((i * 5) % 3) / 2
        o = A(0, 0, 5) + n * 3.7; x = unit(np.cross(n, A(.2, .3, 1))); y = np.cross(n, x); ring = lambda k, z: [o + (x * math.cos(2 * math.pi * j / 6) + y * math.sin(2 * math.pi * j / 6)) * r * k + n * z for j in range(6)]
        shape(m, [ring(1.0, 0), ring(.62, 1.3), [o + n * .95]], lambda i, j, c, q, s=sec: 'GlowWarm' if i else ('Red' if s else 'RedL') if j % 2 else ('Red' if s else 'Spot'), 'pore', ends=(False, False))
    fitball(m)

def fitball(m):
    """Подгоняет круглый предмет: диаметр ровно 10, центр (0, 0, 5)."""
    P = np.concatenate([t[1] for t in m.t]) - A(0, 0, 5); k = 5 / np.linalg.norm(P * A(1, 0, 1), axis=1).max()
    for t in m.t: t[1] = (t[1] - A(0, 0, 5)) * k + A(0, 0, 5)

@K.prop
def shroom_s(m):
    m.lathe([(3.2, 0), (4.4, .22), (3.3, .5), (4.5, .8), (3.4, 1.1), (4.0, 1.35)], ['Stem', 'Stem3', 'Stem', 'Stem3', 'Stem'], sides=14, group='stem')
    n = 16; prof = [(5.2, 1.0), (6.0, 1.15), (6.0, 1.55), (5.1, 2.15), (3.7, 2.6), (2.0, 2.86), (0, 2.95)]; col = ('Gill', 'VioD', 'Vio', 'Glow', 'Spot', 'GlowPink')
    shape(m, [[A(r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z) for j in range(n)] if r else [A(0, 0, z)] for r, z in prof], lambda i, j, c, q: col[i], 'cap', ends=(True, True))

# ---------- главные кадры ----------
@K.prop
def shroom_gate(m):
    """Два исполина кланяются друг другу. Ножки стоят снаружи проёма, шеи гнутся над ним, шляпки сходятся на z = 25."""
    stem(m, [(39.5, 0, -.3), (39.8, 0, 7), (38.8, 0, 15), (36.6, 0, 22.5), (30.5, 0, 30), (21, 0, 35)], [6.6, 4.6, 4.0, 3.8, 3.8, 4.4], 10, 10)
    a = cap(m, (19, 0, 34.0), 24.5, 12.4, ('Vio', 'VioL', 'Pink'), (0, -21, 0), DOME, 18, (5, .04), hole=.2, sy=.62, warts=0, seed=1)
    stem(m, [(-39.8, 0, -.3), (-40, 0, 6), (-38.8, 0, 14), (-36.4, 0, 21), (-31, 0, 27), (-22, 0, 30.5)], [6.0, 4.2, 3.6, 3.4, 3.4, 4.0], 10, 10)
    b = cap(m, (-21, 0, 30), 19, 10.4, ('Pink', 'PinkL', 'PinkD'), (0, 14, 0), DOME, 16, (4, .04), hole=.2, sy=.66, warts=0, seed=3)

@K.prop
def shroom_big(m):
    """Гриб-башня."""
    stem(m, [(0, 0, -1), (-3, 0, 22), (-2, 0, 48), (4, 0, 72), (4, 0, 98)], [30, 19, 16, 15, 17], 10, 14)
    cap(m, (4, 0, 88), 60, 46, ('Pink', 'PinkL', 'PinkD'), (0, 6, 0), DOME, 20, (5, .04), hole=.28, warts=14, seed=2)

K.done()
