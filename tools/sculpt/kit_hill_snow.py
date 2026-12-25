"""Горки мира 1 «снег».
Силуэт: ледник взлетел волной и замёрз водопадом: белая спина, с боков в два уступа падают застывшие струи, с гребня свисает снежный карниз.
Три главные вещи: мамонт, вмёрзший в торец под карнизом, бивни торчат из льда, за ним светится лёд; толстые ледяные колонны по углам обрыва; боковые водопады с уступами и ёлками.
hill_snow_up подъём и обрыв; hill_snow_pit расколотые льдины в полынье; hill_snow_land снежный трамплин на ледяных глыбах."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_kit import *
W = world('snow'); K = W.K; h = hill('snow'); EDGE = 32.4

def belt():
    """Точки вокруг горы: левый бок от подножия, угол, торец, угол, правый бок. (место края, наружу, s, доля торца 0..1)."""
    side = [(A(-EDGE, -s, 0), A(-1, 0, 0), s, 0.0) for s in (-2, 7, 14, 20, 26, 31, 36, 41, 46, 51, 56, 61, 66, 71, 76, 81, 86, 91, 96, 101, 106)]
    turn = [(A(-EDGE + 1.5 * math.sin(a), -(108 + 11 * math.sin(a) ** 1.2), 0), A(-math.cos(a), -math.sin(a), 0), 119, math.sin(a) ** 2) for a in (.25, .55, .85, 1.15, 1.4)]
    front = [(A(x, -120, 0), A(0, -1, 0), 120, 1.0) for x in (-28, -24.5, -21, -17.5)]
    L = side + turn + front; mid = [(A(x, -120, 0), A(0, -1, 0), 120, 1.0) for x in (-14, -10, -6, -2, 2, 6, 10, 14)]
    return L + mid + [(p * A(-1, 1, 1), n * A(-1, 1, 1), s, t) for p, n, s, t in reversed(L)]

BELT = belt(); N = len(BELT)
def shell():
    """Сетка горы: строки сверху вниз, столбцы вокруг. Столбцы через один вперёд и назад: бок читается струями."""
    r = np.random.default_rng(11); R = [[] for _ in range(11)]
    for j, (p, n, s, t) in enumerate(BELT):
        H = h.road(s); q = H / h.high; ext = 7 + 21.5 * min(1, q * 1.25) ** .7; z = (1.3 if j % 2 else -1.3) * min(1, q * 2); w = math.sin(j * 1.7) + math.sin(j * .63 + 1); b = min(1.2 + 3.2 * q + 1.1 * w, 6.5 if s < 98 else 2.7)
        a1, a2 = .63 + .07 * math.sin(j * .55 + 2), .29 + .06 * math.sin(j * .8); f = lambda k: k * ext
        side = [(-3.4, H - 3), (.2, H - .6), (2.4, H + b), (6.2, H + b * .25 - .4), (5.4 + z * .3, H - .13 * H - 1.5), (f(.40) + z, a1 * H), (f(.62) + z * .8, a1 * H - .03 * H - .5), (f(.66) + z, a2 * H + 1), (f(.86) + z * .8, a2 * H - .8), (f(.92) + z, -1 + .04 * H), (f(1.0) + z, -5)]
        niche = max(0, 1 - max(0, abs(p[0]) - 15) / 3.5) if t == 1 else 0; z2 = 1.0 if j % 2 else -1.0
        lip = 4.6 + 1.0 * math.sin(p[0] * .37 + 1) + .6 * math.sin(p[0] * .9)
        face = [(-4, H - 3.2), (-.4, H - 2.4), (lip, H - 2.3), (lip + 1.9, H - 4.6), (lip - .4, H - 8.4 - 1.3 * w), (-1.4 - 7.5 * niche, H - 10.6), (-2.5 + z2 - 9.5 * niche, H * .55), (-1 + z2 - 9.5 * niche, H * .3), (2 + z2 - 9 * niche, H * .13), (5.4 - 1.5 * niche, 3.4 + .8 * w), (8, -5)]
        for i in range(11): o, zz = [x * (1 - t) + y * t for x, y in zip(side[i], face[i])]; v = p + n * (o + r.uniform(-.35, .35)); R[i].append(A(v[0], v[1], zz if i in (0, 10) else max(zz, -5)))
    return R
NET = shell()
def at(j, v):
    """Точка на боку: столбец j, v строка (дробная)."""
    j = max(0, min(N - 1, j)); i = min(9, int(v)); k = min(N - 2, int(j)); u, w = v - i, j - k; g = lambda a, b: NET[a][b]; return (g(i, k) * (1 - w) + g(i, k + 1) * w) * (1 - u) + (g(i + 1, k) * (1 - w) + g(i + 1, k + 1) * w) * u
def out(j): return BELT[int(max(0, min(N - 1, round(j))))][1]

def ice(i, j, c, n):
    if i <= 3 or i in (5, 7) and abs(c[0]) > 33 or n[2] > .8: return 'Snow' if n[2] > -.1 else 'SnowB'
    if i == 4 and n[2] < -.2: return 'SnowB'
    k = (j * 7 + i * 3) % 11
    if abs(c[0]) < 40 and c[1] < -108: return 'Ice2' if abs(c[0]) < 16 and i < 8 else ('Ice', 'Ice2', 'Pale', 'Ice2')[(j + i // 3) % 4]
    return 'Pale' if k in (0, 4) else 'Ice' if j % 2 else 'Ice2' if i < 8 else 'IceD'

def stream(m, j, v0, v1, r, col, lift=.6, foot=1.5, seed=0):
    """Застывшая струя: перегибается через край и течёт по боку, у уступа раздувается."""
    T = [at(j + .25 * math.sin(3 * u + seed), v0 + (v1 - v0) * u) + out(j) * (lift + r * .35) for u in np.linspace(0, 1, 7)]
    m.pipe(W.spline(T), W.steps([r * .12, r * .95, r * 1.05, r * .9, r * 1.12, r, r * foot]), [col], 'Body', 'fall', n=6, sides=4, squash=.85, tip=False)

def column(m, a, b, r, seed=0, cols=('Ice', 'Pale', 'Ice2')):
    """Ледяная колонна: сталактит сросся со сталагмитом, пояса натёков."""
    a, b = A(*a), A(*b); rnd = np.random.default_rng(seed); G = []; T = np.linspace(0, 1, 8); sd = 7
    for i, u in enumerate(T):
        k = r * (.72 + .75 * abs(u - .55) ** 1.4 * 2) * (1.12 if i % 2 else .94); c = a + (b - a) * u + A(math.sin(4 * u + seed), math.cos(3 * u + seed), 0) * r * .16
        G.append([c + A(math.cos(q), math.sin(q), 0) * k * (1 + .1 * rnd.uniform(-1, 1)) for q in (TAU * (e + .3 * i) / sd for e in range(sd))])
    m.net(G, lambda i, j, c, n: 'Snow' if n[2] > .55 else cols[j % len(cols)] if n[2] > -.35 else cols[-1], 'fall', loop=True)

def drift(m, at_, size, seed=0): m.puff(at_, size, ['SnowB', 'Snow', 'Snow'], 10, border=(1,), low=-.1, n=3, wob=.1, seed=seed)

def mammoth(m, o, k):
    """Мамонт лбом к нам, по плечи во льду. Лепится в нуле: середина морды, вперёд -Y."""
    n0 = len(m.t); fur = lambda c, n: 'BarkD' if n[2] < -.2 or n[1] > .4 else 'Bark'
    m.stone((0, 7, 1), (13, 8, 14), 'BarkD', 4, 30, flat=-9, group='round')      # плечи
    orb(m, (0, 0, 2), (7.2, 6.6, 8.6), lambda d, n: 'Snow' if d[2] > .82 else 'Bark' if d[2] > -.3 else 'BarkD', 3, lambda v: 1 + .16 * max(0, v[2] - .5) - .1 * abs(v[0]) * (v[2] < 0) + .05 * math.sin(9 * v[0]) * (v[2] > 0))
    m.puff((0, -1.0, 9.6), (4.6, 4.2, 2.6), ['Snow'], 9, low=0, n=2, wob=.12)
    for s in (1, -1):
        m.lock([(s * 5.4, 1, 5.6), (s * 11.5, .5, 5.8), (s * 12.6, 1.5, -2.6)], 3.6, 1.3, (0, -1, .1), ['BarkD'], 'Body', 'ear', n=4, sides=6, w0=.6, peak=.5, mirror=False)      # уши
        m.lock([(s * 6.0, -.2, 4.8), (s * 10.4, -.6, 4.4), (s * 11.2, .4, -1.2)], 2.3, 1.3, (0, -1, .1), ['Bark'], 'Body', 'ear2', n=3, sides=6, w0=.5, peak=.5, mirror=False)
        m.pipe(W.spline([(s * 3.4, -4.4, -3.4), (s * 5.6, -9.4, -7.6), (s * 9.6, -14.0, -8.6), (s * 12.6, -16.4, -4.2), (s * 11.4, -17.2, 1.6), (s * 7.8, -17.4, 4.4)]), W.steps([1.75, 1.7, 1.5, 1.2, .85, .3]), ['Gold', 'Snow'], 'Body', 'tusk', n=10, sides=6, border=(.12,), tip=True)
        m.pipe([(s * 3.2, -3.6, -2.8), (s * 4.6, -6.6, -5.6)], lambda u: 2.4 - .3 * u, ['BarkD'], 'Body', 'hard', n=1, sides=7, tip=False)
        m.stone((s * 3.9, -5.0, 1.6), (1.15, .8, 1.35), 'Coal', 3, 12, flat=-9, group='round'); m.ball((s * 3.7, -5.75, 2.1), .4, 'Snow')
        m.lock([(s * 1.6, -5.6, 4.6), (s * 4.0, -6.9, 4.2), (s * 6.4, -4.2, 2.2)], 1.1, .9, (0, -1, .5), ['BarkD'], 'Body', 'brow', n=3, sides=5, w0=.5, peak=.5, mirror=False)
    m.pipe(W.spline([(0, -5.4, 1), (0, -8.2, -3.6), (0, -8.8, -8.6), (.6, -9.0, -12.6), (2.6, -10.6, -15.0), (4.8, -12.4, -13.6)]), W.steps([3.4, 2.7, 2.2, 1.8, 1.4, 1.2]), ['Bark'], 'Body', 'trunk', n=12, sides=8, wave=.06, tip=False)
    for i in range(9):      # чёлка и борода прядями
        a = -1.2 + 2.4 * i / 8; m.lock([(4.4 * math.sin(a), -4.4 * math.cos(a) - 1.2, 8.6), (6.2 * math.sin(a), -6.0 * math.cos(a) - 1.6, 6.8), (6.4 * math.sin(a), -6.0 * math.cos(a) - 1.4, 3.6 + 1.6 * abs(math.sin(a * 2)))], 1.25, .7, (math.sin(a), -1, .3), [('BarkD', 'Bark')[i % 2]], 'Body', 'fur', n=3, sides=4, w0=.8, mirror=False)
    for i in range(12):
        a = -1.5 + 3.0 * i / 11; m.lock([(10 * math.sin(a), 3.0 - 6 * math.cos(a), -2.5), (11.4 * math.sin(a), 1.4 - 6 * math.cos(a), -8.0), (10.4 * math.sin(a), 1.6 - 5.4 * math.cos(a), -13.5 - 2 * (i % 3))], 1.9, 1.0, (math.sin(a), -1, 0), [('Bark', 'BarkD', 'BarkD')[i % 3]], 'Body', 'fur', n=3, sides=4, w0=.8, mirror=False)
    m.turn(n0, (0, 0, 0), o, k)

@K.prop
def hill_snow_up(m):
    m.lit = lambda v: .54 if v[1] < -108 else 0      # торец отвёрнут от солнца
    m.net(NET, ice, 'hill')
    G = [[A(s_ * 29, -s, h.road(s) - 3) for s_ in (-1, 0, 1)] for s in np.linspace(-2, 120, 16)]; m.net([g for g in G], 'Snow', 'lid')      # крышка под плитами
    # светящийся лёд за мамонтом: осколки, к середине ярче
    P = [(-17, 3), (17, 3), (18, 26), (14, 38), (6, 43), (-6, 43), (-14, 38), (-18, 26)]; S = [(0, 27), (-6, 22), (6, 21), (0, 14), (-9, 31), (8, 32), (0, 37), (-12, 24), (12, 25), (-11, 13), (11, 12), (-5, 7), (5, 6), (-13, 7), (13, 6), (-6, 36), (7, 38)]
    for q, s in zip(cells(P, S), S):
        d = math.hypot(s[0], (s[1] - 24) / 1.2); c = 'Glow' if d < 14.2 else 'Pale' if d < 17 else 'Ice'; pane(m, q, 1.6, c, 'Ice2', 'Ice' if c != 'Ice' else 'Ice2', .6, y=-111.6, swell=.6)
    mammoth(m, (0, -116.5, 22.5), 1.12)
    # колонны держат карниз
    for x, y, r, z in ((-20.5, -121, 3.6, 46), (-28, -122.5, 2.7, 46), (21.5, -121.5, 4.4, 46), (34.5, -119, 4.8, 45), (-37, -117, 5.2, 44), (28.6, -123.6, 1.9, 45.5)): column(m, (x, y, z), (x * 1.03, y - 1.5, -2), r, int(abs(x)), (('Ice', 'Pale', 'Ice', 'Ice2'), ('Pale', 'Ice', 'Snow', 'Ice'))[int(abs(x)) % 2])
    for i, (x, l, w) in enumerate(((-16.4, 21, 2.0), (-13.6, 12, 1.6), (-10.6, 8, 1.3), (15.8, 24, 2.1), (13, 14, 1.6), (9.8, 9, 1.3), (17.8, 12, 1.4), (-18.6, 11, 1.2))): W.icicle(m, (x, -119.6 - (i % 2), 45.5), l, w, ('Pale', 'Ice')[i % 2], sides=6)      # проём аркой
    for x, y, a, b, c, q in ((-12.5, -120.5, 5, 3.6, 7, 1), (-6.5, -122, 4.6, 3.4, 5.6, 2), (0, -121, 5, 3.4, 4.6, 3), (6.5, -122.5, 4.4, 3.4, 5.2, 4), (12.5, -120.5, 5, 3.8, 8, 5), (16, -122, 3.6, 3, 5, 6)): m.stone((x, y, 5), (a, b, c), W.icy, q, 14, flat=-1, rot=(0, (x * 1.5), q * 30))      # по грудь во льду
    for x, z, a, c in ((-27, 27, 9, 2.6), (-34, 17, 8, 2.4), (28, 21, 9.5, 2.8), (36, 31, 8, 2.4), (-22, 12, 6, 2), (23, 9, 6, 2)):      # уступы на колоннах: снег и сосульки под ним
        drift(m, (x, -122.5, z), (a, 5.4, c), int(z))
        for e in range(5): W.icicle(m, (x + a * (-.6 + .3 * e), -125.4 + abs(e - 2) * .7, z + 1.2), (3.4, 5.6, 4.2, 6.6, 2.8)[(e + int(z)) % 5], .95, ('Pale', 'Ice')[e % 2], sides=4)
    for x, a, b, c in ((-27.5, 11, 5.4, 6.2), (-15, 6, 3.6, 3.0), (-4, 9, 4.6, 4.0), (8, 5, 3.4, 2.6), (19, 10, 5.4, 5.4), (30.5, 6, 4.4, 3.6)): m.puff((x, -123, 48.8), (a, b, c), ['SnowB', 'Snow', 'Snow'], 10, border=(1,), low=-.9, n=4, wob=.14, seed=int(x) % 9)      # языки карниза
    r = np.random.default_rng(5)      # сосульки под карнизом: группами, у колонн длиннее, над мамонтом короче
    for i in range(26):
        x = -33 + 66 * i / 25 + r.uniform(-.8, .8); g = .5 + .5 * math.sin(x * .55 + .8); l = (3 + 8 * g * r.uniform(.6, 1.1)) * (1 + .9 * min(1, abs(x) / 24)); l = min(l, 6) if abs(x) < 10 else l; W.icicle(m, (x, -124 + r.uniform(-1.2, 1), 47.6), l, .7 + l * .07, ('Pale', 'Ice', 'Pale', 'Ice2')[i % 4], sides=4)
    for j in (3, 5.5, 8, 9.5, 12, 14.2, 16, 18.2, 20.4, 22.4):      # струи на боках, левый и правый бок разные
        for sg in (0, 1):
            q = j + .6 * sg; J = q if not sg else N - 1 - q; big = 1.0 + .5 * math.sin(q * 2.1 + sg); k = min(1, q / 9); stream(m, J, 2.7, 6.2 + .3 * math.sin(q), 1.5 * big * k + .3, ('Ice', 'Pale', 'Ice2')[int(q * 2) % 3], seed=q)
            if int(j) % 3 != 1: stream(m, J + .7, 5.7, 9.6, 1.6 * big * k + .4, ('Pale', 'Ice', 'Ice')[int(q) % 3], foot=1.9, seed=q + 2)
    for j, v, a, b, c in ((6, 6, 5, 4, 2), (10.5, 6, 6, 4.4, 2.6), (15, 6, 5.4, 4.6, 2.4), (19.4, 6, 6, 5, 2.8), (12, 8.2, 7, 5, 2.8), (17, 8.2, 6, 5, 2.4), (21.5, 8.2, 7, 6, 3)):      # снег на уступах
        for sg in (0, 1): J = N - 1 - j - .8 if sg else j; p = at(J, v); drift(m, tuple(p + A(0, 0, -.4)), (b, a, c), int(j) + sg)
    for j, v, H in ((7.2, 5.8, 9), (11.4, 8.1, 13), (12.6, 8.4, 9), (18.2, 5.8, 11), (16.6, 8.2, 14), (21, 8.0, 12), (3.4, 8, 8)):
        for sg in (0, 1): J = N - 1 - j - 1.3 if sg else j; p = at(J, v); W.minifir(m, tuple(p - A(0, 0, 1)), H, H * .4, seed=int(j * 3) + sg)
    for x, y, l, w, d in ((-47, -121, 21, 3.8, (-.35, -.12, 1)), (-53, -114, 14, 3.0, (-.6, 0, 1)), (45, -122, 17, 3.4, (.3, -.2, 1)), (52, -112, 24, 4.2, (.42, 0, 1)), (57, -103, 13, 2.8, (.6, .2, 1)), (-12, -127, 8, 2.2, (-.2, -.3, 1)), (14, -127, 10, 2.4, (.3, -.25, 1))): n1 = len(m.t); m.crystal((x, y, -2), d, l, w, ('Ice2', 'Pale'), 'Body', sides=6, neck=.7, mirror=False); W.recol(m, n1, W.icy)
    for x, y, a, b, c in ((-6, -127, 9, 4.5, 4.6), (7, -126.5, 7, 4.2, 3.4), (-26, -127, 9, 5, 4), (28, -127, 10, 5, 4.6), (-44, -124, 9, 6, 4), (43, -126, 8, 5, 3.4)): drift(m, (x, y, -1.5), (a, b, c), int(x) % 7)
    back = lambda t: t[3] in ('pane', 'fall', 'ice', 'rock') and abs(t[1][:, 0]).max() < 36 and t[1][:, 1].max() < -105 and unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]))[1] > .35
    m.t[:] = [t for t in m.t if not back(t)]      # затылки колонн и сосулек никто не увидит
    for t in m.t:       # под дорогой всё ниже плит
        P = t[1]
        for q in P:
            if abs(q[0]) < 31.2 and q[1] < 0: q[2] = min(q[2], h.road(-q[1]) - 1.6)

def seal(m, o, yaw, k=1.0):
    """Тюлень на льдине: грудь поднята, ласты в стороны."""
    n0 = len(m.t); skin = lambda s, c, n: 'Snow' if n[2] < .1 and s > .45 else 'RockD' if n[2] > .55 else 'Rock'
    cord(m, W.spline([(0, 7.4, .7), (0, 4.4, 1.5), (0, 1.0, 2.2), (0, -1.6, 3.4), (0, -2.6, 5.2), (0, -3.4, 6.0)]), W.steps([.5, 1.5, 2.2, 2.0, 1.55, 1.1]), skin, 10, 9, .0, 0, True, 'seal')
    for s in (1, -1):
        m.lock([(s * 1.4, -1.2, 1.6), (s * 3.2, -1.8, .9), (s * 4.6, -.6, .2)], 1.1, .4, (0, 0, 1), ['RockD'], 'Body', 'fin', n=3, mirror=False); m.lock([(0, 6.8, .7), (s * .9, 8.4, .8), (s * 1.9, 9.8, .6)], .9, .35, (0, 0, 1), ['RockD'], 'Body', 'fin', n=2, mirror=False)
        m.ball((s * .62, -3.6, 6.35), .36, 'Coal'); m.ball((s * .38, -4.05, 5.75), .46, 'Snow')
    m.ball((0, -4.3, 6.05), .26, 'Coal'); m.turn(n0, (0, 0, yaw), o, k)

@K.prop
def hill_snow_pit(m):
    # полынья: тёмная вода в снежной кромке, на ней наклонённые льдины и глыбы, на средней льдине тюлень
    R = ragged(74, 80, 26, .1, 4, 3.0); n = len(R); r = np.random.default_rng(6); K_ = lambda k, z, dz=0: [A(x * k, y * k, z + dz * r.uniform(0, 1)) for x, y in R]
    m.net([K_(1.06, -4), K_(1.03, -1.6, .8), K_(.98, -.7, 1.6), K_(.91, -1.4, .5), K_(.88, -3)][::-1], ['Pale', 'Snow', 'Snow', 'SnowB'], 'round', loop=True)
    w = [(x * .9, y * .9) for x, y in R]; v = [(x * (.55 + .1 * (i % 2)), y * (.55 + .1 * (i % 2))) for i, (x, y) in enumerate(R)]; W1 = [(w, v, 'Ice2'), (v, [(0, 0)] * n, 'IceD')]
    for a, b, c in W1:
        for i in range(n):
            j = (i + 1) % n; [W.tri(m, c, [A(*p, -2.1) for p in P], (0, 0, 1), 'water') for P in ((a[i], a[j], b[j]), (a[i], b[j], b[i])) if abs(area(P)) > 1e-3]
    S = [(-22, 22), (2, 27), (22, 18), (-8, 8), (12, 3), (-26, -2), (28, -6), (-12, -14), (6, -18), (22, -26), (-22, -28), (0, -34)]
    for i, q in enumerate(cells([(x * .84, y * .84) for x, y in R], S, 3.2)):
        c = np.mean(q, 0); k = (1, .8, .94, 1.02, .7, .96, .86, 1, .74, .95, .84, 1.0)[i]; turn = (.1, -.3, .05, 0, .5, -.1, .2, 0, -.4, .1, .25, 0)[i]; R2 = np.array([[math.cos(turn), -math.sin(turn)], [math.sin(turn), math.cos(turn)]]); q = [tuple(c + R2 @ (np.array(p) - c) * k * (.9 if e % 3 else 1.0)) for e, p in enumerate(q)]; plate(m, q, -5, .1 + .5 * (i % 3), 'Snow' if i % 3 else 'Pale', 'Ice2', 'Pale', 1.1, tuple(r.uniform(-.09, .09, 2)), bottom=False)
    for x, y, l, w_, d in ((-27, 14, 11, 4.2, (-.4, .2, 1)), (-21, 9, 7.5, 3, (.3, -.2, 1)), (26, -14, 12, 4.6, (.45, .1, 1)), (31, -8, 7.5, 3, (-.2, .3, 1)), (-14, -27, 9, 3.6, (.4, -.4, 1)), (17, 27, 8.5, 3.4, (.3, .5, 1)), (-32, -16, 6, 2.6, (-.5, 0, 1))): n1 = len(m.t); m.crystal((x, y, -3), d, l + 2, w_, ('Ice2', 'Pale'), 'Body', sides=6, neck=.66, mirror=False); W.recol(m, n1, W.icy)
    for x, y, a, b, c in ((-34, 26, 9, 7, 4.4), (35, 10, 8, 9, 4), (-37, -22, 7, 9, 3.8), (33, -30, 9, 7, 4.2), (-15, 36, 9, 5, 3.2), (12, -38, 10, 5, 3)): drift(m, (x, y, -2), (a, b, c), int(x) % 9)
    seal(m, (-8, 8, .3), 24, 1.25)

@K.prop
def hill_snow_land(m):
    # трамплин: снежный накат на ледяных глыбах, у края две полосатые вехи
    P = [(A(-EDGE, -s, 0), A(-1, 0, 0), s, 0) for s in (22, 17, 12, 7, 2)] + [(A(-EDGE + 1, -.5, 0), A(-.75, .7, 0), 0, .5)] + [(A(x, 0, 0), A(0, 1, 0), 0, 1) for x in (-29, -23, -17, -11, -5)]; P = P + [(A(5.0 - 5, 0, 0), A(0, 1, 0), 0, 1)] + [(p * A(-1, 1, 1), n * A(-1, 1, 1), s, t) for p, n, s, t in reversed(P)]; G = [[] for _ in range(6)]
    for j, (p, n, s, t) in enumerate(P):
        H = h.ramp(s); w = math.sin(j * 1.9) + math.sin(j * .7); z = 1.1 if j % 2 else -.9; e = 5 + 9 * H / h.low; b = 1.4 + .5 * w
        a = [(-3, H - 3), (.1, H - .6), (2.6, H + b), (e * .62 + z, H * .62 + .6), (e * .8 + z, H * .22), (e + z, -5)]; f = [(-3, H - 3.4), (0, H - 2.6), (3.2, H - 2.6 + .3 * w), (4.6, H - 5.4 + .8 * w), (4 + z, 1.2), (6.5 + z, -5)]
        for i in range(6): o, zz = [x * (1 - t) + y * t for x, y in zip(a[i], f[i])]; v = p + n * o; G[i].append(A(v[0], v[1], zz))
    m.net([g[::-1] for g in G], lambda i, j, c, n: 'Snow' if i < 2 or n[2] > .5 else 'SnowB' if i == 2 else ('Ice2', 'Ice', 'Pale', 'Ice2')[j % 4], 'hill'); L = [[A(x, -s, h.ramp(s) - 3) for x in (30, 0, -30)] for s in np.linspace(0, 22, 6)]; m.net([g[::-1] for g in L], 'Snow', 'lid')
    for i, (x, y, l, w, d) in enumerate(((-37, 5, 13, 4.4, (-.4, .35, 1)), (-44, -3, 9.5, 3.6, (-.6, .1, 1)), (38, 4, 11, 4, (.45, .3, 1)), (45, -5, 13, 4.2, (.5, 0, 1)), (-20, 5, 6, 3.0, (-.2, .7, 1)), (12, 6, 6, 3.2, (.2, .7, 1)), (24, 5, 7, 2.6, (.3, .6, 1)))): n1 = len(m.t); m.crystal((x, y, -3), d, l, w, ('Ice2', 'Pale'), 'Body', sides=6, neck=.68, mirror=False); W.recol(m, n1, W.icy)
    for x, y, a, b, c in ((-31, 6, 8, 5, 4.4), (30, 7, 9, 5, 4.6), (-7, 7, 9, 4, 3.6), (3, 6, 6, 4, 2.8), (-46, -13, 7, 8, 4.2), (47, -15, 6, 7, 3.8)): drift(m, (x, y, -2.4), (a, b, c), int(x) % 8)
    for s in (1, -1): W.pole(m, (s * 35.6, 1.5, 5), (s * 36.6, 2.0, 19), .85, 7); W.minifir(m, (s * 45, -10 - 3 * s, 0), 11 + s, 4.6, seed=s + 2)
K.done()
