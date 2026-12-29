"""Завалы на развилке. Наборы kit_fork_<мир>.py зовут kit(мир).
<мир>_heap низкий: 56 поперёк дороги, до 7 вверх, его перепрыгивают. <мир>_wall высокий, до 24: дорога закрыта. Середина в нуле, лицом к саням (+Y).
fork_* в наборе снега: деревянный столб у стрелки и доски к нему. Доска висит за левый край в точке 0 и смотрит остриём в +X, рисунок с обеих сторон."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
R3 = lambda s: np.random.default_rng(s)

def log(m, a, b, r, cols, sides=9, group='hard', ends=None, wob=.05, seed=1):
    """Бревно, колонна, рулет: a и b середины торцов. cols (бок, бок темнее), ends кольца торца от края к середине [(доля радиуса, цвет)...]."""
    a, b = A(*a), A(*b); d = unit(b - a); x = unit(np.cross(d, A(0, 0, 1) if abs(d[2]) < .9 else A(1, 0, 0))); y = np.cross(d, x); q = R3(seed).uniform(-1, 1, sides) * wob + 1
    ring = lambda c, k: [c + (x * math.cos(TAU * j / sides) + y * math.sin(TAU * j / sides)) * r * k * q[j] for j in range(sides)]
    G = [ring(a, .93), ring(a + d * .3, 1), ring(b - d * .3, 1), ring(b, .93)]
    def quad(P, col, out):
        P = np.array(P); P = P[::-1] if np.cross(P[1] - P[0], P[2] - P[0]) @ out < 0 else P; m.t.append([col, P, [{'Body': 1.0}] * 3, group])
    for i in range(3):
        for j in range(sides):
            k = (j + 1) % sides; o = G[i][j] + G[i][k] - 2 * (a if i < 2 else b); o = o - d * (o @ d); col = cols(j, unit(o)) if callable(cols) else cols[j % len(cols)]
            quad((G[i][j], G[i + 1][j], G[i + 1][k]), col, o); quad((G[i][j], G[i + 1][k], G[i][k]), col, o)
    for c, s in ((a, -1), (b, 1)):
        E = ends or [(1, cols[0])]
        for e, (k0, col) in enumerate(E):
            k1 = E[e + 1][0] if e + 1 < len(E) else 0; p0, p1 = ring(c + d * s * .04 * e, .93 * k0), ring(c + d * s * .04 * e, .93 * k1)
            for j in range(sides):
                k = (j + 1) % sides; quad((p0[j], p0[k], p1[k]), col, d * s)
                if k1: quad((p0[j], p1[k], p1[j]), col, d * s)

def put(m, f, at, yaw=0, k=1.0, rot=(0, 0, 0)):
    n0 = len(m.t); f(); m.turn(n0, rot, (0, 0, 0)); m.turn(n0, (0, 0, yaw), at, k)
def bed(m, w, d, h, cols, n=9, seed=1, shape=lambda u: 1.0):
    """Пологий вал под завалом: рваный край у земли, верх подушками."""
    r = R3(seed); X = np.linspace(-w / 2, w / 2, n * 2 + 1); P = [(-1, -.1), (-.86, .5), (-.45, .92), (0, 1), (.45, .9), (.86, .48), (1, -.1)]; G = []
    for i, x in enumerate(X):
        e = min(1, (1 - abs(2 * x / w)) * 5 + .12); k = shape(2 * x / w) * (.82 + .2 * (i % 2) + r.uniform(-.08, .08)); G.append([A(x + r.uniform(-.5, .5), y * d / 2 * (.9 + r.uniform(-.1, .14)), max(-.2, z * h * k * e)) for y, z in P])
    m.net(G, cols, 'round')

# ---------- 1. снег ----------
def snow_heap(m, W):
    white = lambda i, j, c, n: 'SnowB' if n[2] < .34 else 'Snow'
    bed(m, 58, 9.5, 4.0, white, 9, 3)
    r = R3(7)
    for i, (x, s, z, yaw, tip) in enumerate(((-25, 4.6, 2.2, 12, 6), (-19.4, 5.6, 2.9, -20, -8), (-12.8, 5.0, 2.4, 24, 10), (-6.4, 6.2, 3.1, -8, -4), (.6, 5.2, 2.7, 30, 12), (7.2, 6.0, 3.0, -16, 5), (13.8, 5.0, 2.5, 8, -11), (19.8, 5.8, 2.9, 26, 7), (25.4, 4.4, 2.1, -14, -6))):      # глыбы льда в ряд, снег шапкой
        n0 = len(m.t); m.box((0, 0, 0), (s * 1.02, s * .92, s * .84), 'Ice', (0, 0, 0), .5, (.9, .9)); W.recol(m, n0, lambda c, n, o: 'Snow' if n[2] > .7 else 'Pale' if n[2] > .3 else 'Ice2' if n[1] > .55 or n[0] > .6 else 'IceD' if n[0] < -.6 else 'Ice')
        m.turn(n0, (tip * .7, tip, yaw), (x, .9 + (i % 3) * .5, z)); m.puff((x, .7 + (i % 3) * .5, z + s * .36), (s * .5, s * .46, .9), ['Snow'], 8, low=-.1, n=2, wob=.1, seed=i)
    for x, y, l, a in ((-22, 4.2, 2.8, -.3), (-9.6, 4.6, 3.4, .25), (4, 4.6, 3.0, -.2), (17, 4.5, 3.3, .3)): W.shard(m, (x, y, .2), (a, .55, 1), l, .75)
    for x, y, q in ((-15.6, 4.8, 1.0), (-2.6, 5.1, .8), (10.6, 4.9, 1.1), (23, 4.5, .8), (-27, 3.6, .8)): m.puff((x, y, 0), (q * 1.8, q * 1.4, q), ['Snow'], 8, low=.0, n=2, wob=.12, seed=int(x) + 40)
    floor(m)
def snow_wall(m, W):
    white = lambda i, j, c, n: 'SnowD' if n[2] < .1 else 'SnowB' if n[2] < .4 else 'Snow'
    bed(m, 62, 22, 11, white, 8, 5, lambda u: 1.12 - .5 * abs(u + .15) ** 1.6)
    for i, (x, y, z, s, rot) in enumerate(((-17, 2, 10.6, 9.6, (12, 14, 24)), (-3.5, 1, 14.4, 11.4, (-9, -12, -18)), (11, 2.2, 10.4, 10.2, (10, 16, 34)), (22, 2, 6.4, 7.6, (6, -16, -20)), (-25.5, 2.6, 5.6, 6.6, (-8, 10, 12)), (4.4, 7.2, 5.4, 6.6, (14, 8, -30)), (-10.6, 7.4, 4.9, 6.2, (-10, -14, 16)))):
        n0 = len(m.t); m.box((0, 0, 0), (s, s * .8, s * .92), 'Ice', (0, 0, 0), .8, (.88, .88)); W.recol(m, n0, lambda c, n, o: 'Pale' if n[2] > .3 else 'Ice2' if n[1] > .5 else 'IceD' if n[0] < -.5 else 'Ice')
        m.turn(n0, rot, (x, y, z)); m.puff((x, y, z + s * .42), (s * .56, s * .46, 1.5), ['Snow'], 9, low=-.1, n=2, wob=.1, seed=i)
    for at, h, r, rot in (((-10.5, -1, 13.5), 11, 3.8, (8, -26, 0)), ((17.6, -1, 8.5), 12, 4.0, (-6, 30, 0)), ((27.5, 1, 2), 8.5, 3.2, (4, 18, 0))): put(m, lambda: (W.minifir(m, (0, 0, 1.6), h, r, 3, 5, 1), m.lathe([(.8, -1), (.65, 2.6)], ['Bark'], sides=6)), at, rot=rot)
    n0 = len(m.t)      # перила снегозадержателя, снесённые лавиной
    for x in (-5, 0, 5): m.beam((x, 0, -1), (x, 0, 6), 1.0, .9, 'Bark', bevel=.1)
    for z in (1.6, 4.2): m.beam((-7, .6, z), (7, .6, z + .5), 1.3, .5, 'Red' if z > 3 else 'Red2', bevel=.1)
    m.turn(n0, (-24, 14, 12), (-1.5, 10.2, 1.0))
    floor(m)

# ---------- 2. лес ----------
RINGS = [(1, 'Bark'), (.86, 'Wood'), (.62, 'Wood2'), (.52, 'Wood'), (.26, 'Wood2'), (.16, 'Wood')]
def trunk(m, x, z, r, y0, y1, seed, dx=0, moss=True):
    log(m, (x - dx, y0, z), (x + dx, y1, z), r, lambda j, o: 'Moss' if moss and o[2] > .78 else 'BarkL' if o[2] > .3 else 'BarkD' if o[2] < -.4 else 'Bark', 10, 'trunk', RINGS, .05, seed)
def pine_heap(m, W):
    r = R3(4); x = -26.4
    for i, q in enumerate((2.5, 3.1, 2.7, 3.3, 2.6, 3.2, 2.8, 3.1, 2.5, 2.6)):       # брёвна торцами к саням
        x += q if i else 0; trunk(m, x, q * .98, q, -4.6 - r.uniform(0, .8), 4.2 + r.uniform(-.7, 1.3), i, r.uniform(-.5, .5)); x += q * .96
    for x, y, h, q in ((-18.4, 5.4, 2.8, 1.5), (-15.9, 5.8, 1.9, 1.0), (12.4, 5.6, 2.6, 1.4), (24.4, 5.2, 2.0, 1.1)): W.shroom(m, (x, y, 0), h, q)
    for x, y in ((-24, 5.2), (-6.6, 5.6), (4.8, 5.4), (18, 5.6)): W.grass(m, (x, y, 0), 5, 2.4, .4, ('Moss', 'Lime'), int(x) + 30)
    floor(m)
def pine_wall(m, W):
    r = R3(9)
    for row, (n, z, q) in enumerate(((6, 4.7, 4.8), (5, 12.7, 4.6), (3, 20.2, 4.2))):
        for i in range(n): x = (i - (n - 1) / 2) * 9.7 + (0 if row < 2 else -4.6); k = q * r.uniform(.93, 1.04); trunk(m, x + r.uniform(-.3, .3), z - (q - k), k, -10 - r.uniform(0, 3), 7 + r.uniform(-1.5, 2.6), row * 7 + i, r.uniform(-.8, .8))
    for x in (-27.6, 27.6): m.beam((x, 5.0, -1), (x * .93, 4.2, 15), 1.9, 1.7, 'BarkD', bevel=.15); m.cyl((x * .985, 4.95, 5.6), (x * .975, 4.8, 7.4), 1.5, 1.5, 'Rope', 8)
    put(m, lambda: W.cloud(m, (0, 0, 0), 5.6, 5.2, 4.4, 8, 2), (14.6, -1, 16.4)); put(m, lambda: W.cloud(m, (0, 0, 0), 4.6, 4.4, 3.6, 7, 5), (21.4, 0, 9.2))
    for x, y, h, q in ((-13, 10.4, 4.4, 2.5), (-9, 11.2, 2.8, 1.6), (16.4, 10.6, 3.9, 2.2)): W.shroom(m, (x, y, 0), h, q)
    for x, y in ((-24, 9.6), (-3, 10.8), (6, 10.6), (24, 9.4)): W.grass(m, (x, y, 0), 6, 3.4, .55, ('Moss', 'Lime'), int(x) + 30)
    floor(m)

# ---------- 3. кристаллы ----------
def crystal_heap(m, W):
    r = R3(2)
    for i in range(12): x = -26 + i * 4.75; W.boulder(m, (x, r.uniform(-.8, .8), .4), (3.5, 3.6, r.uniform(2.6, 3.6)), i + 3, 14, .55)
    for i, (x, dx, dz, l, w, p) in enumerate(((-24, .5, .42, 8, 1.7, 'pink'), (-13.4, -.6, .3, 8.4, 1.9, 'teal'), (-8, .55, .34, 8.8, 1.8, 'amb'), (4, -.5, .36, 8.6, 1.9, 'pink'), (8, .6, .3, 8.4, 1.7, 'teal'), (22.6, -.6, .32, 8.6, 1.9, 'pink'))): W.gem(m, (x, 1.8 + .4 * (i % 2), 1.4), (dx, .22, dz), l * .92, w, p, seed_ok(i))
    for x, l, p in ((-18, 3.0, 'amb'), (0, 2.8, 'teal'), (15, 3.2, 'amb'), (26.4, 2.6, 'teal')): W.gem(m, (x, 4.0, .2), (.12, .4, 1), l, .8, p, 5)
    floor(m)
seed_ok = lambda i: 6 if i % 2 else 5
def crystal_wall(m, W):
    r = R3(6)
    for i in range(9): x = -27 + i * 6.8; W.boulder(m, (x, r.uniform(-1, 1), 1.4), (5.4, 7.6, 5.0 + 3.2 * math.cos(x / 22)), i + 11, 16, .5)
    for x, y, d, l, w, p in ((-20, 1, (-.3, .1, 1), 15, 3.0, 'pink'), (-12.6, 0, (-.12, .12, 1), 20, 3.6, 'teal'), (-4.4, 1, (.1, .1, 1), 24, 4.2, 'pink'), (4.4, -.6, (-.1, .06, 1), 19.5, 3.5, 'amb'), (12.4, .6, (.16, .12, 1), 21.5, 3.8, 'teal'), (20.4, 1, (.34, .1, 1), 15.5, 3.1, 'pink'), (26.4, 2, (.6, .2, 1), 10, 2.2, 'amb'), (-26.6, 2, (-.6, .2, 1), 10, 2.2, 'amb')): W.gem(m, (x, y, .4), d, l, w, p, 6)
    for x, d, l, w, p in ((-16.6, (-.2, .8, 1), 8, 1.8, 'amb'), (-8, (.1, .9, 1), 7, 1.6, 'pink'), (.4, (-.1, .9, 1), 8.4, 1.8, 'teal'), (8.6, (.2, .8, 1), 7.4, 1.6, 'pink'), (17, (.1, .9, 1), 7.6, 1.7, 'amb')): W.gem(m, (x, 6.0, .3), d, l, w, p, 5)
    floor(m)

# ---------- 4. пустыня ----------
def drum(m, a, b, r, seed=1, gold=False):
    log(m, a, b, r, ('Cream', 'CreamD'), 14, 'hard', [(1, 'CreamD'), (.8, 'Cream'), (.36, 'CreamD')], .0, seed); a, b = A(*a), A(*b)
    if gold: d = unit(b - a); log(m, tuple(a + d * .7), tuple(a + d * 2.0), r * 1.07, ('Gold', 'GoldD'), 14, 'hard', [(1, 'Gold')], 0)
def desert_heap(m, W):
    sand = lambda i, j, c, n: 'SandM' if n[2] < .45 else 'Sand'
    bed(m, 58, 11, 2.6, sand, 8, 2)
    for i, (a, b, r, g) in enumerate((((-27.4, .4, 2.9), (-18.6, -.3, 3.1), 2.9, True), ((-17.4, .9, 2.8), (-9.4, .2, 3.0), 2.9, False), ((-7.6, .2, 3.0), (1.2, 1.0, 2.9), 3.0, True), ((3.0, .9, 2.9), (10.2, -.2, 3.0), 2.9, False), ((11.8, .2, 3.1), (20, 1.0, 2.9), 3.0, True), ((21.2, .8, 2.8), (27.6, .1, 2.6), 2.7, False))): drum(m, a, b, r, i, g)      # упавшая колонна, барабан за барабаном
    for x, y, s, q in ((-13, 5.0, 1.6, 1), (-3.4, 5.2, 1.3, 2), (6.6, 5.0, 1.7, 3), (16, 5.2, 1.3, 4), (25, 4.6, 1.5, 5)): m.stone((x, y, .5), (s * 1.2, s, s), W.shade('cream'), q, 14)
    for x, y, a in ((-21, 4.8, .3), (11.2, 4.8, 2.2)): W.frond(m, (x, y, .4), math.degrees(a), 4.2, 1.1, 2.0, 1.4)
    floor(m)
def desert_wall(m, W):
    sand = lambda i, j, c, n: 'SandD' if n[2] < .2 else 'SandM' if n[2] < .5 else 'Sand'
    bed(m, 62, 22, 9.5, sand, 7, 4, lambda u: 1.1 - .45 * abs(u - .2) ** 1.5)
    for i, (x, y, h, r, lean) in enumerate(((-19, 0, 20.4, 3.6, (.02, 0)), (-3.6, -1, 21, 3.9, (-.02, .02)), (20.4, -1, 16, 3.6, (-.16, 0)))):      # колонны стоят, верх обломан
        n = int(h // 5); p = A(x, y, 1)
        for k in range(n): q = p + A(lean[0] * 5 * (1 + .3 * k), lean[1] * 5, 4.8); drum(m, tuple(p), tuple(q), r * (1 - .03 * k), i + k, k in (0, n - 1)); p = q + A((-1) ** k * .3, 0, 0)
    drum(m, (2, 4.6, 9.4), (17.6, 3.6, 13.6), 3.7, 5, True); drum(m, (-17.4, 7.4, 3.4), (-3.4, 8.8, 3.6), 3.5, 6, True); drum(m, (3.4, 9.4, 3.2), (11.4, 8.0, 3.4), 3.4, 7)
    m.box((-11.3, -.4, 21.8), (25, 6.0, 3.2), 'CreamD', (0, 0, 0), .3); m.box((-11.3, -.4, 23.9), (27, 7.0, 1.3), 'Gold', (0, 0, 0), .2)      # балка на двух колоннах
    for x, y, s, q in ((-25.6, 7.4, 3.2, 1), (17.6, 8.6, 3.0, 3), (26, 6.4, 3.4, 4)): m.stone((x, y, 1), (s * 1.2, s, s), W.shade('cream'), q, 16)
    for x, y, a in ((-12, 10.6, 60), (14.4, 11.2, 150), (25, 10, 20)): W.frond(m, (x, y, .4), a, 6, 1.6, 3.0, 2.0)
    floor(m)

# ---------- 5. сладости ----------
def candy_heap(m, W):
    n0 = len(m.t); log(m, (-28, 0, 3.1), (28, 0, 3.1), 3.1, lambda j, o: 'CakeL' if o[2] > .1 else 'Cake', 12, 'round', [(1, 'Cake'), (.82, 'Cream'), (.62, 'Pink'), (.42, 'Cream'), (.22, 'Pink')], .0)      # рулет поперёк дороги
    r = R3(3); X = np.linspace(-27.4, 27.4, 34); G = [[A(x, 3.45 * math.sin(a * e), 3.1 + 3.45 * math.cos(a * e)) for a in (-1, -.75, -.5, -.25, 0, .25, .5, .75, 1)] for i, x in enumerate(X) for e in (1.15 + .3 * (i % 2) + .12 * (i * 7 % 3) + r.uniform(-.05, .05),)]; m.net(G, lambda i, j, c, n: 'Pink', 'glaze')
    for i, x in enumerate(np.linspace(-24, 24, 7)): W.whip(m, (x, 0, 6.2), 1.9, 1.1, 'Cream'); m.ball((x, 0, 7.2), .6, 'Red' if i % 2 else 'Yel')
    for i in range(36): a = r.uniform(-.7, .85); W.sprinkle(m, (r.uniform(-26, 26), 3.46 * math.sin(a), 3.1 + 3.46 * math.cos(a)), (0, math.sin(a), math.cos(a)), r.uniform(0, 3), 1.1, .2, W.SPR[i % 6], 4)
    for x, y, q, c in ((-21, 5.0, 1.5, ('Mint', 'MintD')), (-10, 5.2, 1.2, ('Yel', 'Or')), (3, 5.2, 1.5, ('Blue', 'BlueD')), (14.6, 5.0, 1.2, ('Lime', 'LimeD')), (24, 5.0, 1.5, ('Vio', 'VioD'))): W.gumdrop(m, (x, y, 0), q, q * 1.5, c[1], c[0])
    floor(m)
def candy_wall(m, W):
    def tier(at, r, h, tilt, c0, drip, n=14):      # ярус торта: корж, крем, корж, глазурь сверху с потёками
        n0 = len(m.t); m.lathe([(r * .98, 0), (r, h * .3), (r, h * .38), (r * 1.02, h * .42), (r * 1.02, h * .56), (r, h * .6), (r, h * .96), (r * .9, h), (0, h)], [c0, c0, 'Cream', 'Cream', 'Cream', c0, drip, drip], sides=n, group='round')
        for j in range(n): a = TAU * (j + .5) / n; l = h * (.3, .5, .38)[j % 3]; m.lock([A(math.cos(a) * r * .97, math.sin(a) * r * .97, h * 1.0), A(math.cos(a) * r * 1.05, math.sin(a) * r * 1.05, h - l * .5), A(math.cos(a) * r * 1.03, math.sin(a) * r * 1.03, h - l)], r * .2, r * .1, (math.cos(a), math.sin(a), 0), [drip], 'Body', 'drip', n=2, sides=5, w0=1, mirror=False)
        for j in range(n // 2): a = TAU * j / (n // 2); W.whip(m, (math.cos(a) * r * .74, math.sin(a) * r * .74, h * .98), r * .17, r * .2, 'Cream')
        m.turn(n0, tilt, at)
    tier((-13, 0, 0), 14.5, 9.4, (0, 0, 0), 'Cake', 'Pink', 16); tier((-15, -.6, 9.2), 10, 7.6, (3, 5, 0), 'Choc', 'Cream', 12); tier((-16.6, -.6, 16.6), 6, 5.0, (-4, 10, 0), 'CakeL', 'Mint', 10)
    tier((15.4, 1, 4.2), 12.4, 8.4, (-24, 22, 0), 'Choc', 'Mint', 14)      # сползший ярус
    W.stripes(m, [(2, 6, 0), (3.4, 5, 9), (5, 4.4, 18), (7.8, 4.6, 21.6), (10.6, 4.4, 20.4), (11.2, 4, 17.4)], 1.35)
    n0 = len(m.t); W.whip(m, (27, 1, 0), 4.4, 6.4, 'Cream'); m.ball((27, 1, 6.8), 1.3, 'Red'); W.whip(m, (1.4, 7.6, 0), 4.2, 5.4, 'Pink'); m.ball((1.4, 7.6, 5.8), 1.2, 'Yel')
    for x, y, q, c in ((-24, 10.4, 2.5, ('Lime', 'LimeD')), (-7.4, 12, 2.2, ('Blue', 'BlueD')), (9, 11.6, 2.6, ('Yel', 'Or')), (20, 11, 2.2, ('Vio', 'VioD'))): W.gumdrop(m, (x, y, 0), q, q * 1.5, c[1], c[0])
    floor(m)

# ---------- 6. лава ----------
def lava_heap(m, W):
    r = R3(5); W.flow(m, [(-28, 3.4, .5), (-14, 3.9, .7), (0, 3.3, .6), (14, 4.0, .7), (28, 3.4, .5)], 2.6, .5)
    x = -26.4
    for i in range(13):       # обломки базальтовых столбов стоят вплотную, за ними светится
        q = r.uniform(2.1, 2.6); h = (4.6, 6.2, 5.2, 6.6, 4.2, 5.8)[i % 6]; W.hexcol(m, x, r.uniform(-.7, .5), q, h, 'Ash' if i % 3 else 'AshD', spin=r.uniform(0, 1), slope=(r.uniform(-.2, .2), .22)); x += 4.4
    for i in range(12): W.hexcol(m, -24.2 + i * 4.4, 2.9 + r.uniform(-.2, .3), r.uniform(1.3, 1.8), r.uniform(1.8, 3.4), 'SlateL', spin=r.uniform(0, 1), slope=(0, .3))
    for x, y, s, q in ((-20, 5.4, 1.3, 2), (-7, 5.6, 1.0, 3), (7.6, 5.4, 1.4, 4), (21.6, 5.4, 1.1, 5)): W.boulder(m, (x, y, .4), (s * 1.3, s, s), q)
    floor(m)
def lava_wall(m, W):
    r = R3(8)
    for i in range(10):
        for row, (y, k) in enumerate(((-3.4, 1.0), (1.8, .78), (6.6, .42))):
            x = -27.4 + i * 6.1 + (3 if row % 2 else 0); h = (15 + 8 * math.cos((x + 6) / 17) + r.uniform(-2, 2)) * k
            if x < 30: W.hexcol(m, x, y + r.uniform(-.4, .4), 3.5, max(3, h), 'Ash' if (i + row) % 3 else 'AshD', spin=r.uniform(0, .4), slope=(r.uniform(-.15, .15), .12), bands=())
    W.flow(m, [(-7.6, -2.0, 21.8), (-7.2, 1.6, 17.6), (-7.8, 5.2, 10.6), (-6.8, 9.0, 4.4), (-6.0, 12.6, .7)], 4.4, .9); W.flow(m, [(12.4, -1, 14.8), (12.6, 3.6, 10.6), (13.6, 7.6, 5.4), (14.6, 11.6, .6)], 3.0, .8); W.pool(m, 5.0, .6, (-6, 13.2, 0)); W.pool(m, 3.6, .6, (14.8, 12.2, 0), seed=3)
    for x, y, s, q in ((-24, 10.8, 2.7, 2), (4.6, 11.4, 2.5, 3), (24.6, 10.4, 2.9, 4)): W.boulder(m, (x, y, .6), (s * 1.2, s, s), q)
    floor(m)

# ---------- 7. грибы ----------
SHR = (('Pink', 'PinkL', 'PinkD'), ('Vio', 'VioL', 'VioD'), ('Red', 'RedL', 'RedD'), ('Blue', 'BlueL', 'BlueD'))
def shroom_heap(m, W):
    r = R3(3); W.rope(m, [(-28, -1, 1.2), (-14, -1.8, 2.2), (0, -1.2, 1.4), (14, -1.8, 2.2), (28, -1, 1.2)], lambda s: 1.5, 'Root', 12, 6)
    for i, (x, h, q) in enumerate(((-24.6, 2.6, 4.2), (-16.8, 3.2, 5.0), (-7.8, 2.4, 4.4), (.8, 3.2, 5.2), (9.8, 2.6, 4.4), (17.6, 3.2, 4.8), (25, 2.4, 4.0))): W.shroom(m, (x, .4 + .6 * (i % 2), 0), h, q, 3.6, SHR[i % 4], (r.uniform(-.12, .12), .12), n=12, sides=7, seed=i + 1, r=.28)      # низкие грибы плечом к плечу
    for x, y, h, q, c in ((-20.8, 5.2, 2.2, 1.4, 3), (-12.2, 5.4, 1.8, 1.2, 0), (-3.4, 5.4, 2.3, 1.5, 2), (5.6, 5.4, 1.8, 1.2, 1), (13.8, 5.4, 2.2, 1.4, 3), (21.6, 5.2, 1.8, 1.2, 2)): W.mini(m, (x, y, 0), h, q, SHR[c])
    for x in (-26.6, -9.6, 9.6, 26.6): W.frond(m, (x, 4.6, .1), 90 + x, 3.2, 1.4)
    floor(m)
def shroom_wall(m, W):
    bed(m, 62, 15, 9, lambda i, j, c, n: 'MossD' if n[2] < .35 else 'Moss' if n[2] < .75 else 'MossL', 8, 4, lambda u: 1.1 - .4 * abs(u) ** 2)      # моховой вал: под шляпками нет просвета
    for i, (x, y, h, q, H, c, lean) in enumerate(((-19, 0, 12, 9.4, 7, 1, (-.16, .1)), (-3, -1.4, 18, 10.6, 8, 2, (.06, .12)), (14.4, -.6, 13.4, 10.4, 7.6, 0, (.14, .14)), (25.6, 1.4, 6.6, 6.0, 5, 3, (.24, .1)), (-28, 2.6, 5.6, 5.0, 4.4, 0, (-.3, .1)))): W.shroom(m, (x, y, 0), h, q, H, SHR[c], lean, n=14, sides=9, seed=i + 3, r=.34, warts=5)
    for i, (x, y, h, q, c) in enumerate(((-11, 7.4, 4.8, 5.4, 3), (4.6, 8, 4.0, 5.2, 1), (19.6, 7.6, 3.8, 4.8, 2), (-22.4, 8, 3.2, 4.2, 2))): W.shroom(m, (x, y, 0), h, q, 3.8, SHR[c], (0, .16), n=12, sides=7, seed=i + 9, r=.3)
    for P, q in (([(-31, 3, 1), (-20, 4.6, 7), (-9, 4, 3.4), (3, 5.2, 8.6), (13, 4.4, 4), (22, 5, 6.6), (31, 3, 1)], 1.9), ([(-29, -2, 6), (-12, 3.6, 11), (4, 3, 5.4), (20, 3.4, 10), (30, 0, 4)], 1.5)): W.rope(m, P, lambda s, q=q: q, 'Root', 22, 7)
    for x, y in ((-16, 11), (-1.6, 11.8), (12, 11.4), (26, 9)): W.frond(m, (x, y, .1), 90 + x, 5, 2.2)
    floor(m)

# ---------- 8. космос ----------
def space_heap(m, W):
    r = R3(6); X = -26.2
    for i in range(10): q = r.uniform(3.4, 4.1); W.boulder(m, (X, r.uniform(-.7, .7), 2.5 + r.uniform(-.2, .3)), (q, q * .95, q * .98), i + 2, 16, flat=-.7, rot=(0, 0, 40 * i)); X += 5.8
    for x, d, l in ((-23.4, (.2, .5, 1), 3.6), (-11.6, (-.3, .5, 1), 3.9), (.2, (.2, .5, 1), 3.4), (11.8, (-.2, .5, 1), 3.9), (23.4, (.3, .5, 1), 3.5)): W.gem(m, (x, 2.6, 1.0), d, l, .95)
    n0 = len(m.t); m.cyl((0, 0, 0), (0, 0, .5), 2.6, 2.6, 'Hull', 10, .1); m.cyl((0, 0, .5), (0, 0, .7), 2.0, 2.0, 'Steel', 10); [m.box((2.2 * math.cos(TAU * k / 4), 2.2 * math.sin(TAU * k / 4), .55), (.5, .5, .3), 'Gold', bevel=.05) for k in range(4)]; m.turn(n0, (-62, 0, 14), (-6, 3.6, 2.7))      # крышка люка от станции
    for x, y, s, q in ((-17, 5.2, 1.3, 21), (5.6, 5.4, 1.5, 22), (17.4, 5.2, 1.2, 23)): W.boulder(m, (x, y, .5), (s * 1.2, s, s), q)
    floor(m)
def space_wall(m, W):
    for i, (x, y, z, s) in enumerate(((-21, 0, 6.6, 10), (-6, -2, 10.4, 12.6), (12, -1, 7.4, 11), (25, 1, 4.6, 7.4), (-29, 2, 3, 5.4), (2.6, 6.4, 3.6, 5.6), (-13.6, 7, 3.4, 5.2))): W.boulder(m, (x, y, z), (s, s * .84, s * .94), i + 5, 26, flat=-.8, rot=(0, 0, 50 * i))
    n0 = len(m.t)      # спутник связи воткнулся в камень: корпус, две солнечные панели, тарелка антенны
    m.cyl((0, 0, -4), (0, 0, 5), 2.9, 2.9, 'Hull', 10, .3); m.cyl((0, 0, -1), (0, 0, .4), 3.05, 3.05, 'Gold', 10)
    for s in (1, -1):
        m.beam((s * 2.6, 0, .4), (s * 5, 0, .4), .7, .7, 'Steel', bevel=0); m.box((s * 10, 0, .4), (10, .5, 6), 'Hull2', bevel=.12)
        for i in range(3):
            for j in range(2): m.box((s * (6.9 + 3.1 * i), 0, -1.0 + 2.8 * j), (2.7, .8, 2.4), 'CryD' if (i + j) % 2 else 'Cry', bevel=.08)
    m.lathe([(.6, 5), (.6, 6.4), (3.6, 7.6), (4.0, 8.2), (3.4, 8.0), (0, 6.9)], ['Steel', 'Hull2', 'Hull', 'Hull', 'Hull2'], sides=12, group='round'); m.cyl((0, 0, 6.9), (0, 0, 9.2), .3, .3, 'Gold', 6); m.ball((0, 0, 9.4), .7, 'GlowWarm')
    m.turn(n0, (-20, 24, -8), (4.4, 4.0, 15.4))
    for x, y, d, l, w in ((-19, 7.6, (-.2, .6, 1), 9, 2.0), (-24, 6.4, (-.4, .5, 1), 6.4, 1.5), (18.6, 7.6, (.2, .6, 1), 9.4, 2.1), (22.8, 6.8, (.5, .5, 1), 6.2, 1.5), (-5.6, 9.4, (0, .8, 1), 6.4, 1.5)): W.gem(m, (x, y, .6), d, l, w)
    floor(m)

# ---------- указатель ----------
def fork_post(m, W):
    m.lathe([(1.35, 0), (1.05, 1.2), (.95, 15.6), (1.15, 16.0), (.9, 17.0), (0, 17.6)], ['Bark', 'BarkD', 'Red', 'Red', 'Red2'], sides=8, group='hard')
    for z in (8.8, 14.2): m.cyl((0, 0, z), (0, 0, z + .9), 1.22, 1.22, 'Gold', 8)
    m.puff((0, 0, 0), (3.0, 2.8, 1.5), ['Snow'], 9, low=0, n=2, wob=.12); floor(m)
def board(m, face, rim, draw):
    # доска-стрелка: толстая, с белым кантом, рисунок выпуклый с обеих сторон
    pane(m, [(0, -3.0), (10.4, -3.0), (14.6, 0), (10.4, 3.0), (0, 3.0)], 1.3, face, 'BarkD', rim, .55)
    for s in (1, -1): draw(s * .78)
def bar(m, y, a, b, w, col): a, b = A(a[0], y, a[1]), A(b[0], y, b[1]); m.beam(tuple(a), tuple(b), w, .5, col, up=(0, 1, 0), bevel=.06)
def fork_way(m, W): board(m, 'Ice2', 'Snow', lambda y: (bar(m, y, (2, 0), (9.0, 0), 1.3, 'Snow'), bar(m, y, (6.8, 1.9), (9.5, -.25), 1.3, 'Snow'), bar(m, y, (6.8, -1.9), (9.5, .25), 1.3, 'Snow')))
def fork_coin(m, W):
    def draw(y): m.cyl((5.6, y * .8, 0), (5.6, y * 1.7, 0), 2.35, 2.35, 'Gold', 12, .15); m.cyl((5.6, y * 1.7, 0), (5.6, y * 1.95, 0), 1.6, 1.6, 'GlowWarm', 12); bar(m, y, (9.2, 1.4), (11.2, -.2), 1.0, 'Gold'); bar(m, y, (9.2, -1.4), (11.2, .2), 1.0, 'Gold')
    board(m, 'Fir', 'Snow', draw)
def fork_no(m, W):
    pane(m, [(0, -3.0), (12, -3.0), (12, 3.0), (0, 3.0)], 1.3, 'Red', 'BarkD', 'Snow', .55)
    for s in (1, -1): bar(m, s * .78, (3.8, 2.0), (8.2, -2.0), 1.35, 'Snow'); bar(m, s * .8, (3.8, -2.0), (8.2, 2.0), 1.35, 'Snow')

def kit(name):
    W = world(name); K = W.K; K.id = 'kit_fork_' + name
    for key in (f'{name}_heap', f'{name}_wall', *(('fork_post', 'fork_way', 'fork_coin', 'fork_no') if name == 'snow' else ())):
        g = (lambda f: lambda m: f(m, W))(globals()[key]); g.__name__ = key; K.prop(g)
    K.done()
