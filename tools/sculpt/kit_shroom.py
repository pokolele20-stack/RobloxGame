"""Мир «светящийся лес»: 12 предметов одного набора. Замысел: ночь, лес выше головы, свет идёт снизу, из-под шляпок. Земля тёмная, бирюзовая, поэтому всё держится на кремовых ножках, сиреневых и розовых шляпках и мятных пластинках.
Правило цвета: мятный свет это декор и польза, тёплый жёлтый на красном это опасность (o1, o2, r). Верх у шляпок светлее, корни сверху во мху.
a колокол: высокий гриб на гнутой ножке с юбкой, под краем висят капли света, у ног двое детей; b гриб на ходулях: корни подняли ножку над землёй аркой, под ней горит огонёк, шляпка широкая, как стол; c три папоротника-улитки, в середине завитка светится бусина;
side два корня заплетены косой, из-под них лезут светящиеся шляпки; bit1 три пухлых гриба трёх красок; bit2 молодой завиток с розовой бусиной; o1 корень завязался красной петлёй с шипами, в петле висит тёплый плод; o2 поганка: толстая, красная, полосатая ножка, горящие бородавки; r споровый шар с порами;
s гриб-батут: ножка-гармошка и шляпка-мишень со стрелками вверх; gate два гриба-исполина кланяются друг другу и сводят шляпки над дорогой; big гриб-башня: окна, ступени-трутовики винтом, балкон, два гриба-флигеля.
Ворота и башню игрок видит со стороны +Y: главные виды там."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('shroom', {'Vio': '#8F55FF', 'VioL': '#C9A0FF', 'VioD': '#5A2BC4', 'Pink': '#FF5CAE', 'PinkL': '#FFAAD6', 'PinkD': '#B92C80', 'Blue': '#4C9BFF', 'BlueL': '#A4D8FF', 'BlueD': '#2A5CD6',
    'Red': '#FF4632', 'RedL': '#FF8A4A', 'RedD': '#AE1B38', 'Stem': '#FFE9C4', 'Stem2': '#FFC2A3', 'Stem3': '#D988B4', 'Gill': '#3B2A7E', 'Root': '#A25C7C', 'RootL': '#E89A8E', 'RootD': '#613069',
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
    for i in range(warts): t = .22 + .6 * ((i * .618 + .13 * seed) % 1); p, q = on(t, 137.5 * i + 40 * seed); k = R * spot[1] * (1.25 - .55 * t) * (.8 + .4 * ((i * 7) % 3) / 2); wart(m, p, q, k, k * spot[2], spot[0], 5)
    return on

def wart(m, p, n, r, h, col, sides=6, top=None):
    """Бородавка неровным куполом. top: цвет светящейся верхушки."""
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, 1, .2))); y = np.cross(n, x); k0 = [1 + .1 * math.sin(2.3 * j + 7 * r) for j in range(sides)]; ring = lambda k, z: [A(*p) + (x * math.cos(2 * math.pi * j / sides) + y * math.sin(2 * math.pi * j / sides)) * r * k * k0[j] + n * z for j in range(sides)]
    shape(m, [ring(1, -h * .6), ring(.84, h * .55), [A(*p) + n * h * 1.75]] if top else [ring(1, -h * .6), ring(.72, h * .8), [A(*p) + n * h * 1.15]], lambda i, j, c, q: (top or col) if i else col, 'wart', ends=(False, True))

def disc(m, at, r, h, cols=('Glow', 'Pink'), n=7, dip=.35, rot=(0, 0, 0)):
    """Трутовик, ступень, далёкий гриб без ножки: линза, снизу свет."""
    n0 = len(m.t); shape(m, [[A(0, 0, -h * dip)], [A(r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), 0) for j in range(n)], [A(r * .7 * math.cos(2 * math.pi * (j + .5) / n), r * .7 * math.sin(2 * math.pi * (j + .5) / n), h * .75) for j in range(n)], [A(0, 0, h)]], lambda i, j, c, q: cols[min(i, len(cols) - 1)], 'cap'); m.turn(n0, rot, at)

def window(m, p, n, w, h, frame='Wood', glow='GlowWarm', t=1.0):
    """Арочное окно на стене: рама и светящееся стекло, без задних граней."""
    N = unit(A(*n)); X = unit(np.cross(A(0, 0, 1), N)); Y = np.cross(N, X); arch = ((-.5, -.5), (.5, -.5), (.5, .12), (.3, .5), (-.3, .5), (-.5, .12)); ring = lambda k, z: [A(*p) + X * x * w * k + Y * y * h * k + N * z for x, y in arch]
    shape(m, [ring(1, -t), ring(.96, t)], frame, 'win', ends=(False, True)); shape(m, [ring(.7, t * .5), ring(.68, t * 1.3)], glow, 'win', ends=(False, True))

def ground(m):
    """Всё, что ушло под пол, ложится на z = 0; грани целиком на полу выбрасываются."""
    out = []
    for t in m.t:
        t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
        if t[1][:, 2].max() > 1e-6 and np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) > 1e-6: out.append(t)
    m.t = out

def frond(m, at, yaw, l, rise, cols=('MossL', 'Moss', 'MossD'), pairs=4, w=.34):
    """Лист папоротника дугой: жилка и пары листочков."""
    a = math.radians(yaw); d, x, o = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0), A(*at); S = lambda s: o + d * l * (.15 * s + .85 * s ** .9) + A(0, 0, rise * (2.6 * s - 2.3 * s * s))
    rope(m, S, lambda s: l * .05 * (1.3 - s), cols[1], 3, 3, tip=True, group='leaf', ends=(False, False))
    for i in range(pairs):
        s = .3 + .6 * i / pairs; p, t = S(s), unit(S(s + .05) - S(s)); k = l * w * math.sin(math.pi * (.32 + .56 * i / pairs))
        for e in (1, -1): leaf(m, p, x * e + t * .55 - A(0, 0, .12), np.cross(t, x) * 1.0, k * 1.25, k * .33, (cols[0] if i % 2 else cols[1], cols[2]), k * .1, .1, at=.5)
    leaf(m, S(.86), S(1) - S(.86) + d * .1, (0, 0, 1), l * .3, l * .085, (cols[0], cols[2]), l * .03, .1)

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

def stem(m, pts, r, n=6, sides=8, group='stem', ends=(False, False), cols=('Stem', 'Stem2', 'Stem3'), twist=0):
    """Ножка: волокна через одно, низ темнее. twist=1: волокна винтом."""
    rope(m, pts, r, lambda i, j, c, q: cols[2] if q[2] < -.55 else cols[1] if (j + i * twist) % 3 == 0 or i == 0 else cols[0], n, sides, group=group, ends=ends)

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

def puffcap(m, at, h, R, cols, lean=(0, 0), sides=6, gill='Glow', lo=True):
    """Гриб для мелочи и валов: пухлая круглая шляпка с зубчатой каймой и светящийся испод. sides чётное; lo: на пояс меньше."""
    n0 = len(m.t); m.turned([(R * .3, 0), (R * .24, h)], ['Stem'], 3 if lo else 5); m.turned([(R * .22, h), (R, h - R * .16)], [gill], sides, 'gill')
    m.turned([(R, h - R * .16), (R * .86, h + R * .36, 0, R * .1), (0, h + R * .8)] if lo else [(R, h - R * .16), (R * .92, h + R * .24, 0, R * .1), (R * .55, h + R * .66), (0, h + R * .8)], cols, sides); m.turn(n0, (*lean, 0), at)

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

def fit(m, x=None, y=None, z=None):
    """Подогнать габарит к таблице: сжать по осям, если вышло больше."""
    P = np.concatenate([t[1] for t in m.t]); k = A(*[min(1, w / s) if w else 1 for w, s in zip((x, y, z), P.max(0) - P.min(0))])
    for t in m.t: t[1] = t[1] * k

# ---------- декор ----------
@K.prop(nodes={'Sway': (1.4, 0, 12.6)})
def shroom_a(m):
    stem(m, [(-2.6, 0, -.2), (-1.5, 0, 3), (.7, .1, 8), (1.5, 0, 13), (.7, 0, 18.2)], [3.4, 1.95, 1.6, 1.55, 1.8], 6, 8); n0 = len(m.t)
    on = cap(m, (.6, 0, 16.0), 8.8, 9.7, ('Vio', 'VioL', 'Pink'), (0, -9, 0), BELL, 14, (5, .06), hole=.2, sag=.2, pleats=8, warts=7, spot=('Spot', .17, .45), seed=2, crown=3)
    skirt(m, (1.45, 0, 12.8), (0, 4, 0), 1.5, 3.9, 2.0, 6)
    for i, a in enumerate((25, 118, 200, 290)): p, q = on(0, a); drop(m, p * A(.94, .94, 1) + A(0, 0, .1), (2.8, 4.4, 3.4, 5.0)[i], .95)
    m.on(n0); shroom(m, (3.6, -1.8, 0), 6.6, 4.3, 3.8, ('Pink', 'PinkL', 'PinkD'), (12, 20), 9, 6, warts=3, seed=3)
    shroom(m, (-5.0, 2.0, 0), 3.4, 2.8, 2.5, ('Blue', 'BlueL', 'BlueD'), (-14, -20), 7, 5, warts=2, seed=4, stemn=2, pleats=5); ground(m)

@K.prop
def shroom_b(m):
    T = A(0, 0, 7.0)
    for i, (a, l) in enumerate(((10, 7.4), (82, 6.2), (150, 7.6), (222, 6.4), (296, 7.0))): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); rope(m, [T + d * .4 + A(0, 0, 1.0), A(0, 0, 6.9) + d * l * .5, A(0, 0, 3.4) + d * l * .9, d * l + A(0, 0, -.1)], [1.6, 1.15, .85, 1.3], tone('Root', 'MossL' if i % 2 else 'RootL', 'RootD', .4), 4, 5, ends=(False, False))
    stem(m, [(0, 0, 6.0), (-.5, 0, 8.6), (.2, 0, 11.6)], [2.8, 1.8, 2.2], 3, 8)
    bead(m, (0, 0, 2.9), 1.9, 'Glow', 1.3)
    on = cap(m, (.2, 0, 10.9), 9.8, 4.6, ('Pink', 'PinkL', 'PinkD'), (3, 5, 0), FLAT, 14, (4, .05), hole=.24, sag=.17, pleats=10, warts=9, spot=('Spot', .16, .5), seed=5, crown=2)
    for i, a in enumerate((70, 185, 310)): p, q = on(0, a); drop(m, p * A(.94, .94, 1), (3.0, 4.2, 2.4)[i], .9)
    d = A(math.cos(3.5), math.sin(3.5), 0); disc(m, A(0, 0, 8.0) + d * 2.6, 3.4, 2.0, ('Glow', 'Vio', 'VioL'), 8)
    for i, (a, l) in enumerate(((46, 5.4), (186, 5.0), (262, 5.6))): mini(m, (l * math.cos(math.radians(a)), l * math.sin(math.radians(a)), 0), 1.6 + .5 * i, 1.35 + .2 * i, ('Blue', 'BlueL'), (0, 8 - 8 * i))
    ground(m)

@K.prop(nodes={'Sway': (0, 0, .5)})
def shroom_c(m):
    fern(m, (-1.4, .5, 0), 18, 12, .95, n=20, leaves=0, core='GlowPink'); fern(m, (1.4, -1.4, 0), -75, 8.2, .75, n=15, leaves=0, core='GlowPink'); fern(m, (-1.4, -1.0, 0), 200, 5.6, .6, n=13, sides=4, leaves=0, core='GlowPink')
    for i, (a, l) in enumerate(((62, 6.4), (128, 5.6), (240, 6.2), (322, 5.6))): frond(m, (0, 0, .3), a, l, 2.9 + .5 * (i % 2), pairs=4)
    m.on(0); m.stone((0, 0, 0), (2.7, 2.5, 1.2), 'RootD', 3, 12, flat=-.05, top='MossD', topn=.5); ground(m)

def braid(m, knot, caps):
    """Два корня заплетены косой вдоль дороги, из-под них лезут шляпки со светящимся исподом. Корни перекручены, поэтому мох на них лежит зубцами. Все кольца лежат в плоскостях y = const, период ровно 20,6: торцы одинаковы и стыкуются. knot: где у корня наплыв."""
    L, w = 10.3, 2 * math.pi / 20.6; moss = lambda x, y: np.interp(x, (-4.5, -3.9, 0, 4.5), (0, 1.8, 2.7, 0)) * (1 + .16 * math.cos(w * y + math.pi))
    m.net([[A(x, y, z * (1 + .16 * math.cos(w * y + math.pi))) for y in np.linspace(-L, L, 4)] for x, z in ((-4.5, 0), (-3.9, 1.8), (0, 2.7), (4.5, 0))], ['MossD', 'Moss', 'Moss'], 'round', ends='MossD')
    n0 = len(m.t)
    for q, (ph, x0, az, r, c) in enumerate(((.5, -.3, 1.5, 1.35, ('RootL', 'Stem2', 'Root')), (.5 + math.pi, .3, 1.45, 1.25, ('Root', 'MossL', 'RootD')))):
        shape(m, [[A(x0 + 2.6 * math.sin(w * y + ph) + k * math.cos(a), y, 3.2 + az * math.cos(w * y + ph) + k * .92 * math.sin(a)) for j in range(6) for a in [2 * math.pi * (j + .5 + (-1) ** q * y / L) / 6]] for y in np.linspace(-L, L, 9) for k in [r * (1 + .3 * math.exp(-(y - knot - 7 * q) ** 2 / 6))]], lambda i, j, p, v: c[(1 if q or (i + j) % 3 else 0) if (e := (p[2] - 3.2 - az * math.cos(w * p[1] + ph)) / r) > .08 else 0 if e > -.45 else 2], 'round%d' % q)
    m.t[n0:] = [t for t in m.t[n0:] if any(p[2] > moss(p[0], p[1]) - .05 for p in t[1])]     # что целиком утонуло во мху, не видно
    for x, y, h, R, c, t in caps: puffcap(m, (x, y, .4), h, R, c, t)
    ground(m)

@K.prop
def shroom_side(m): braid(m, -2.0, ((-2.6, -4.2, 2.6, 2.1, ('Pink', 'PinkL'), (4, -6)), (-3.3, -1.5, 1.9, 1.3, ('Vio', 'VioL'), (-10, -8)), (-2.8, 5.6, 2.4, 1.75, ('Blue', 'BlueL'), (-6, -8))))

@K.prop
def shroom_side2(m): braid(m, 1.5, ((-2.7, .6, 2.9, 2.3, ('Vio', 'VioL'), (-4, -8)), (-3.4, 7.2, 1.9, 1.4, ('Pink', 'PinkL'), (8, -8)), (-3.4, -6.0, 1.7, 1.2, ('Blue', 'BlueL'), (6, -10))))

@K.prop
def shroom_bit1(m):
    puffcap(m, (0, .2, 0), 1.7, 1.5, ('Vio', 'VioL'), (0, 6), 8, lo=False); puffcap(m, (1.4, -.7, 0), 1.0, 1.05, ('Pink', 'PinkL'), (6, 18)); puffcap(m, (-1.3, -.7, 0), .7, .85, ('Blue', 'BlueL'), (8, -16))
    ground(m); fit(m, z=3)

@K.prop
def shroom_bit2(m):
    fern(m, (0, 0, 0), 25, 3.0, .36, n=10, sides=4, leaves=0, k=.3, turns=1.2, core='GlowPink')
    for a, l, w in ((60, 2.0, .62), (190, 2.1, .66), (305, 1.8, .6)): m.leaf((0, 0, .1), a, l, w, .75, ('MossL', 'Moss', 'MossD'), .62)
    ground(m)

# ---------- препятствия ----------
@K.prop
def shroom_o1(m):
    P = [(-4.2, -1.3, -.2), (-3.5, -1.3, 1.5), (-1.0, -1.2, 2.8), (2.2, -.9, 4.0), (3.5, -.3, 5.8), (2.2, .2, 7.7), (-.2, .3, 8.3), (-2.6, .3, 7.5), (-3.5, .5, 5.6), (-2.0, 1.0, 3.8), (1.0, 1.2, 2.8), (3.5, 1.3, 1.5), (4.2, 1.3, -.2)]; S = spline(P)
    rope(m, S, lambda s: 1.05 + .28 * math.sin(math.pi * s) + (.25 if s < .04 or s > .96 else 0), lambda i, j, c, n: 'GlowWarm' if i % 4 == 1 else 'RedD' if n[2] < -.35 else 'RedL' if n[2] > .5 else 'Red', 24, 6)
    C = A(0, 0, 5.8)
    for i, s in enumerate((.3, .385, .465, .545, .625, .7)): p = S(s); d = unit(S(s + .01) - S(s - .01)); o = p - C; o = unit(o - d * (o @ d)); m.cyl(p + o * .9, p + o * 2.15, .95, .12, 'Spot', 6, .0, group='thorn')
    drop(m, (-.1, .2, 7.4), 2.0, 1.1, 'GlowWarm', 'RedD')
    for x, y in ((-4.1, -1.3), (4.1, 1.3)): m.stone((x, y, 0), (1.3, 2.4, .9), 'RootD', 4, 12, flat=-.05, top='Moss', topn=.5)
    for x, y, h, R, l, sd in ((-3.4, 2.0, 2.4, 1.75, (-10, -8), 1), (3.2, -2.1, 3.0, 1.95, (10, 4), 2)): shroom(m, (x, y, 0), h, R, R * .85, ('Red', 'RedL', 'RedD'), l, 7, 5, warts=3, spot=('GlowWarm', .3, .45), gill=('Spot', 'RedD'), seed=sd, stemn=2, pleats=4)
    ground(m)

@K.prop
def shroom_o2(m):
    P = [(.9, 0, -.1), (-.1, 0, 2.0), (-.3, 0, 4.2), (.2, 0, 6.6)]
    rope(m, P, [2.8, 2.1, 1.85, 2.1], lambda i, j, c, n: ('Red', 'Spot')[i % 2], 6, 8, group='stem', ends=(False, False))
    on = cap(m, (.1, 0, 5.7), 5.3, 4.3, ('Red', 'RedL', 'RedD'), (3, -8, 0), [(.88, -.14), (1.03, -.02), (1.0, .2), (.84, .54), (.5, .86), (0, 1)], 12, (6, .06), hole=.38, sag=.16, sy=.82, pleats=8, gill=('GlowWarm', 'RedD'), seed=1, crown=3)
    for t, a, r in ((.3, 22, 1.2), (.27, 92, 1.0), (.32, 158, 1.25), (.27, 228, 1.05), (.31, 298, 1.2), (.66, 55, 1.0), (.62, 190, 1.0), (.64, 285, .9), (.96, 0, 1.2)): p, n = on(t, a); wart(m, p, n, r, r * .42, 'Spot', 5, 'GlowWarm')
    skirt(m, (-.25, 0, 4.6), (0, 0, 0), 1.8, 3.3, 1.2, 7, ('Spot', 'RedD'), .5)
    shroom(m, (3.4, 2.1, 0), 2.5, 1.85, 1.6, ('Red', 'RedL', 'RedD'), (-6, 12), 7, 5, warts=3, spot=('GlowWarm', .3, .45), gill=('Spot', 'RedD'), seed=2, stemn=2, pleats=4)
    for a in (60, 150, 215, 320): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)) * .85, 0); rope(m, [d * 1.8 + A(.6, 0, 1.0), d * 3.0 + A(.6, 0, .6), d * 4.1 + A(.6, 0, -.1)], [.9, .65, .35], tone('Root', 'Moss', 'RootD'), 2, 4, ends=(False, False))
    ground(m); fit(m, 11, 9)

@K.prop
def shroom_r(m):
    """Споровый шар: мухомор, который свернулся целиком. Широкие дольки вокруг оси Y чередуются, между ними светится шов, на дольках горящие бородавки: видно, как он катится."""
    N, B = 6, 7; F = (0, .11, .36, .75); G = []
    for i in range(B + 1):
        t = math.pi * i / B
        G.append([A(0, -4.75 * math.cos(t), 5)] if i in (0, B) else [A(math.cos(a) * r, -4.9 * math.cos(t), math.sin(a) * r) + A(0, 0, 5) for j in range(N) for q in range(4) for a in [2 * math.pi * (j + F[q]) / N] for r in [math.sin(t) ** .9 * (4.45 if q < 2 else 4.98)]])
    shape(m, G, lambda i, j, c, n: 'GlowWarm' if j % 4 == 0 and 0 < i < B - 1 else ('Red', 'RedL')[j // 4 % 2], 'lobes')
    for j in range(N):
        for t, da, r in (((66, .42, 1.35), (118, .7, 1.05), (38, .78, .8)) if j % 2 else ((116, .44, 1.35), (64, .7, 1.05), (145, .78, .8))): t = math.radians(t); a = 2 * math.pi * (j + da) / N; n = A(math.cos(a) * math.sin(t), -math.cos(t), math.sin(a) * math.sin(t)); wart(m, A(0, 0, 5) + n * 4.72, n, r, .5, 'Spot', 6, 'GlowWarm' if r > 1.2 else None)
    for e in (1, -1): disc(m, (0, 4.35 * e, 5), 1.7, .75, ('RedD', 'Stem2', 'Stem'), 7, rot=(-90 * e, 0, 0))
    k = 5 / max(np.linalg.norm((t[1] - A(0, 0, 5)) * A(1, 0, 1), axis=1).max() for t in m.t)
    for t in m.t: t[1] = (t[1] - A(0, 0, 5)) * k + A(0, 0, 5)

@K.prop
def shroom_s(m):
    """Гриб-батут: ножка-гармошка толщиной почти со шляпку, пухлая шляпка-подушка, стрелки вверх по скату, в середине мишень."""
    n = 16; ring = lambda r, z: [A(r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z) for j in range(n)]
    shape(m, [ring(r, z) for r, z in ((5.0, 0), (5.7, .3), (4.8, .62), (5.6, .95), (4.9, 1.3))], lambda i, j, c, q: ('VioD', 'Spot', 'VioD', 'Spot')[i], 'stem', ends=(False, False))
    shape(m, [ring(5.3, 1.2), ring(6.0, 1.4), ring(5.8, 1.9), ring(4.8, 2.42), ring(3.5, 2.68), ring(2.5, 2.8), [A(0, 0, 2.84)]], lambda i, j, c, q: ('PinkD', 'Pink', 'Pink', 'PinkL', 'Glow', 'Pink')[i], 'cap', ends=(False, False))
    for i in range(6):
        a = 2 * math.pi * (i + .5) / 6; N = unit(A(math.cos(a), math.sin(a), 1.5)); m.badge('Glow', [[(-1.35, -.62), (-1.35, .02), (0, .74), (0, .1)], [(0, .1), (0, .74), (1.35, .02), (1.35, -.62)]], A(5.2 * math.cos(a), 5.2 * math.sin(a), 2.12), N, thick=.34, bone='Body', group='mark')
        a = 2 * math.pi * i / 6; wart(m, (5.2 * math.cos(a), 5.2 * math.sin(a), 2.14), (math.cos(a), math.sin(a), 1.7), .95, .24, 'Spot', 6)
    disc(m, (0, 0, 2.76), 1.5, .24, ('Pink', 'Spot', 'GlowPink'), 8)

# ---------- главные кадры ----------
@K.prop
def shroom_gate(m):
    """Два исполина кланяются друг другу. Ножки стоят снаружи проёма, шеи гнутся над ним, шляпки сходятся на z = 25, в ложбине между ними раскрылся цветок света."""
    stem(m, [(38.9, 0, -.3), (39.8, 0, 7), (39.8, 0, 15), (38.9, 0, 22), (32.9, 0, 30.7), (21, 0, 35)], [6, 4.6, 4.0, 3.8, 3.8, 4.4], 8, 9, twist=1)
    a = cap(m, (18.6, 0, 33.4), 24.3, 11.0, ('Vio', 'VioL', 'GlowPink'), (0, -20, 0), DOME, 18, (5, .04), hole=.2, sag=.13, pleats=13, sy=.62, seed=1, crown=3, stripe='VioD')
    stem(m, [(-38.9, 0, -.3), (-40, 0, 6), (-39.8, 0, 14), (-38.4, 0, 21), (-33.0, 0, 28.2), (-22, 0, 30.8)], [6.0, 4.2, 3.6, 3.4, 3.4, 4.0], 8, 9, twist=2)
    b = cap(m, (-21.6, 0, 30.4), 19, 10.4, ('Pink', 'PinkL', 'GlowPink'), (0, 14, 0), DOME, 16, (4, .04), hole=.2, sag=.13, pleats=11, sy=.66, seed=3, crown=3)
    for on, k, W in ((a, 1.0, ((.3, 90, 3.6), (.32, 270, 3.6), (.28, 48, 2.8), (.3, 312, 2.8), (.3, 135, 2.9), (.26, 226, 2.9), (.64, 80, 2.9), (.6, 265, 3.0))), (b, .85, ((.3, 80, 3.6), (.3, 282, 3.6), (.3, 130, 3.0), (.28, 232, 3.0), (.66, 100, 2.9), (.62, 255, 2.9), (.92, 150, 3.2)))):
        for t, g, r in W: p, n = on(t, g); wart(m, p, n, r * k, r * k * .5, 'Spot')
    for on, D in ((a, ((64, 7), (102, 8.5), (244, 7.5), (284, 6))), (b, ((66, 5), (108, 6.5), (238, 6), (285, 5)))):
        for g, l in D: p, n = on(0, g); drop(m, p * A(1, .95, 1), min(l, p[2] - 26.2), 1.8)
    for s, z, x in ((1, 15.5, 39.3), (-1, 14, -39.4)): skirt(m, (x, 0, z), (0, -4 * s, 0), 3.8, 5.3, 3.6, 7, ('Stem', 'Pink' if s > 0 else 'Vio'), .45)
    for x, y, z, r, c in ((41.2, 2.6, 9.4, 4.2, 'Blue'), (41.6, -1, 20.6, 3.4, 'Blue'), (-41.2, 2.4, 8.2, 3.9, 'Vio'), (-40.6, 1.6, 20.5, 3.2, 'Blue')): disc(m, (x, y, z), min(r, 44.6 - abs(x)), r * .6, ('Glow', c, c + 'L'), 8)
    # цветок света в ложбине между шляпками
    o = A(-3.8, 0, 33.5); rope(m, [(-3.6, 0, 26), (-3.2, 0, 30), tuple(o)], [2.6, 1.9, 2.4], tone('Moss', 'MossL', 'MossD'), 2, 6, ends=(False, False))
    for i in range(12): g = 2 * math.pi * (i + .5) / 12; k = i % 2; d = A(math.cos(g), math.sin(g), .3 + .55 * k); leaf(m, o + A(math.cos(g), math.sin(g), 0) * 1.4, d, A(-d[0], -d[1], 1), 7.6, 2.5, ('PinkL', 'Pink' if k else 'Vio'), .6, .12)
    shape(m, [[o + A(0, 0, .5)]] + [[o + A(r * math.cos(math.pi * (j + .5 * q) / 4), r * math.sin(math.pi * (j + .5 * q) / 4), z) for j in range(8)] for q, (r, z) in enumerate(((1.7, 2.4), (3.5, 5.6), (2.5, 8.8)))] + [[o + A(0, 0, 10.4)]], 'Glow', 'orb')
    for s in (1, -1):
        for a0, l in ((62, 10), (118, 8.5), (242, 8.5), (298, 10)): d = A(math.cos(math.radians(a0)) * .55, math.sin(math.radians(a0)), 0); o = A(39.2 * s, 0, 0); rope(m, [o + d * 3 + A(0, 0, 3.6), o + d * l * .65 + A(0, 0, 1.8), o + d * l * 1.2], [2.4, 1.5, .8], tone('Root', 'MossL', 'RootD', .45), 2, 5, ends=(False, False))
        fern(m, (40.6 * s, 8.6, 0), 90 + 50 * s, 13, 1.0, n=14, leaves=0, core='GlowPink'); shroom(m, (36.4 * s, 9.0, 0), 6.4, 3.4, 3.0, ('Blue', 'BlueL', 'BlueD') if s > 0 else ('Vio', 'VioL', 'VioD'), (-10, 4 * s), 8, 6, warts=3, stemn=2, pleats=5); mini(m, (37 * s, -9.4, 0), 4.2, 3.0, ('Pink', 'PinkL') if s < 0 else ('Blue', 'BlueL'), (8, 0), 7)
    ground(m); top = max(t[1][:, 2].max() for t in m.t)
    for t in m.t: t[1] = np.stack([t[1][:, 0] * 1.001, t[1][:, 1], np.where(t[1][:, 2] > 24, 24 + (t[1][:, 2] - 24) * 22 / (top - 24), t[1][:, 2])], 1)  # высота ровно 46, проём 64 x 24 не тронут

@K.prop
def shroom_big(m):
    """Гриб-башня: огромная розовая шляпка с мансардными окнами, под ней балкон, по стволу винтом ступени-трутовики, у подножия два гриба-флигеля, наверху фонарь."""
    S = spline([(0, 0, -1), (-5, 0, 22), (-6, 0, 46), (2, 0, 70), (5, 0, 100)]); Rr = steps([29, 19.5, 16.5, 15, 14.5, 16, 19]); stem(m, S, Rr, 9, 14)
    H = lambda z: min(np.linspace(0, 1, 200), key=lambda s: abs(S(s)[2] - z)); wall = lambda z, a: (S(H(z)) + A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0) * Rr(H(z)) * .97, A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
    on = cap(m, (5, 0, 88), 60, 44, ('Pink', 'PinkL', 'GlowPink'), (0, 8, 0), DOME, 20, (5, .04), hole=.27, sag=.14, pleats=16, seed=2, crown=3, stripe=None)
    for t, a, r in ((.24, 62, 8), (.26, 122, 9), (.2, 185, 8), (.25, 240, 9), (.22, 305, 9), (.24, 5, 8), (.54, 40, 8), (.5, 150, 8.5), (.55, 212, 7), (.52, 275, 8), (.56, 330, 7), (.78, 95, 7), (.76, 240, 7)): p, n = on(t, a); wart(m, p, n, r, r * .42, 'Spot', 6)
    for a in (92, 152, 212, 272, 332, 32): p, n = on(.34, a); d = unit(n * A(1, 1, 0)); window(m, p + d * 1.5, d, 10, 14, 'Stem', t=3.5)
    for z, a in ((30, 95), (30, 215), (46, 130), (46, 60), (58, 175), (60, 85), (58, 280), (38, 330)): p, d = wall(z, a); window(m, p, d, 8.5, 12, 'Wood', t=1.6)
    p, d = wall(9, 105); window(m, p + d * 1.5, d, 14, 21, 'Wood', t=2.5)
    for i in range(15): z = 12 + 3.7 * i; p, d = wall(z, 135 + 34 * i); disc(m, p + d * 3.5, 7.2, 3.4, ('Glow', 'Vio', 'VioL') if i % 2 else ('Glow', 'Blue', 'BlueL'), 7)
    c = S(H(70)); m.lathe([(14, -4), (25, 0), (26, 2.2), (15, 2.2)], ['Glow', 'Wood', 'Stem2'], tuple(c), sides=14)
    for i in range(14): a = 2 * math.pi * (i + .5) / 14; m.cyl(c + A(24.4 * math.cos(a), 24.4 * math.sin(a), 2), c + A(24.4 * math.cos(a), 24.4 * math.sin(a), 7.5), 1.4, 1.4, 'Stem', 4)
    for x, y, h, R, Hh, c3, l, sd in ((34, 8, 44, 25, 19, ('Blue', 'BlueL', 'BlueD'), (-3, 9), 2), (-34, 6, 29, 20, 15, ('Vio', 'VioL', 'VioD'), (-4, -8), 4)): shroom(m, (x, y, 0), h, R, Hh, c3, l, 12, 8, warts=6, spot=('Glow', .2, .35), seed=sd, r=.28, stemn=4, pleats=10); window(m, (x + (1.5 if x > 0 else -1), y + R * .29, h * .42), (0, 1, 0), 6.5, 9.5, 'Wood', t=1.6)
    for i in range(6): u = (i + .5) / 6; m.box((8 + 22 * u, 12, 58 - 16 * u * (1 - u) + 5 * u), (3.0, 7, 1.3), ('Wood', 'Stem2')[i % 2], bevel=0)
    mini(m, (12, 34, 0), 11, 8, ('Vio', 'VioL'), (-6, 6), 8); mini(m, (-14, 32, 0), 7, 6, ('Blue', 'BlueL'), (-8, -6), 8); mini(m, (26, -26, 0), 14, 9, ('Vio', 'VioL'), (8, 6), 8)
    for a, l in ((20, 50), (75, 46), (160, 50), (205, 46), (260, 48), (315, 50)): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); rope(m, [d * 14 + A(0, 0, 15), d * l * .62 + A(0, 0, 8), d * l], [9, 6, 3], tone('Root', 'MossL', 'RootD', .5), 3, 6, ends=(False, False))
    t = on(1, 0)[0]; m.lathe([(8, -2), (6, 2), (7, 11), (5, 12)], ['Stem', 'GlowWarm', 'Wood'], tuple(t), sides=8); cap(m, t + A(0, 0, 11), 14, 12, ('Vio', 'VioL', 'Pink'), (0, 6, 0), BELL, 10, hole=.3, pleats=7, sag=.1, crown=3)
    for a, l in ((40, 14), (85, 20), (128, 15), (180, 18), (235, 14), (290, 18), (340, 14)): p, n = on(0, a); drop(m, p * A(.96, .96, 1), l, 3.2)
    ground(m)

K.done()
