"""Воздушный шар-голова йети с корзиной (docs/trek.md). Сшит из ткани: полотнища, оборки меха, глаза-подушки с веками, рога-мешочки.
Всё одной моделью: тряпкой, надутым и в полёте его делают кости. Кости G<ряд><сектор> лежат сеткой по ткани (ряд 0 макушка, 7 горловина), игра двигает их, а ткань тянется между ними.
Сектор 0 спереди, дальше по кругу через бок, где x > 0. M0…M9 губы по кругу, MC середина рта. EyeL, LidL, UnderL глаз и веки, BrowL бровь, HornL1…3 рог.
C0…C7 середины верёвок корзины, T0…T3 середины растяжек, P0…P3 колышки, S0…S3 мешочки с песком. Верёвка это кривая по трём точкам: концы и середина."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
pi, S, C = math.pi, math.sin, math.cos
rnd = np.random.default_rng(4)
R0 = [(0, 38.6), (6.8, 37.2), (11.2, 33.2), (13.3, 27.8), (13.2, 22), (10.6, 16.9), (6.5, 13.4), (3.7, 11.2)]     # радиус и высота рядов
def ring(t):
    t = min(max(t, 0), 6.9999); i = int(t); f = t - i; g = lambda k: A(*R0[k]) if 0 <= k < 8 else (A(-R0[1][0], R0[1][1]) if k < 0 else 2 * A(*R0[7]) - A(*R0[6]))
    a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); return .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)
TT = np.linspace(0, 7, 400); ZZ = np.array([ring(t)[1] for t in TT]); tz = lambda z: float(np.interp(-z, -ZZ, TT))
def at(a, t):
    r, z = ring(t); r = max(0, r); w = abs(((a + pi) % (2 * pi)) - pi)
    r *= 1 + .03 * abs(S(8 * a)) * min(1, t / 1.5) * (0 if w < .8 and 2 < t < 6 else 1)     # полотнища чуть выпуклые, под лицом ровно
    r += 1.5 * math.exp(-((w - .95) / .42) ** 2 - ((z - 19.2) / 3.4) ** 2)     # щёки
    return A(S(a) * r * 1.05, -C(a) * r * .97, z)
def nor(a, t):
    t = min(max(t, .03), 6.97); u = at(a + .01, t) - at(a - .01, t); v = at(a, t + .01) - at(a, t - .01); return unit(np.cross(v, u))
def wt(a, t):
    s = (a % (2 * pi)) / (pi / 4); j = int(s) % 8; f = s - int(s); i = min(int(t), 6); g = t - i; W = {}
    for k, x in ((i, 1 - g), (i + 1, g)):
        for q, y in ((j, 1 - f), ((j + 1) % 8, f)):
            n = f'G{k}{q}' if k else 'G00'; W[n] = W.get(n, 0) + x * y
    return {n: w for n, w in W.items() if w > .004}
B = {'Body': (None, (0, 0, 0), (0, 0, 1)), 'Basket': ('Body', (0, 0, 0), (0, 0, 1)), 'G00': ('Body', tuple(at(0, 0)), (0, 0, 40))}
one = lambda n, p, up=(0, 0, 1), par='Body': B.__setitem__(n, (par, tuple(p), tuple(A(*p) + A(*up))))
for i in range(1, 8):
    for j in range(8): one(f'G{i}{j}', at(j * pi / 4, i))
# лицо: s вправо по дуге, z вверх
def face(s, z, off=0): t = tz(z); a = s / max(4, ring(t)[0]); return at(a, t) + nor(a, t) * off, wt(a, t)
ER, EX, EZ = 5.0, 4.35, 26.6; en = nor(EX / 13.2, tz(EZ)); EC = face(EX, EZ)[0] - en * ER * .66
for q, par in (('EyeL', 'Body'), ('LidL', 'EyeL'), ('UnderL', 'EyeL')): one(q, EC, par=par)
one('BrowL', face(EX + .2, EZ + 4.1)[0])
MZ = 18.6; mouth = lambda k, w=5.0, u=1.0, d=3.3: (C(k) * w, MZ + (S(k) * u + .55 * abs(C(k)) ** 2 if S(k) > 0 else S(k) * d + .55 * abs(C(k)) ** 2))     # улыбка: верх почти прямой, низ полный
for k in range(10): one(f'M{k}', face(*mouth(k * pi / 5), .3)[0])
one('MC', face(0, MZ - 1, .1)[0])
one('TeethU', face(0, MZ + .3, .5)[0]); one('TeethD', face(0, MZ - 2.6, .5)[0]); one('Tongue', face(0, MZ - 2.4, .5)[0])     # когда рот мал, их убирают внутрь
HP = [A(7.6, .4, 34.0), A(11.6, 0, 36.6), A(14.0, -1.0, 40.0), A(13.4, -2.2, 43.6)]     # рог: толстый, в стороны и вверх
for i in range(3): one(f'HornL{i + 1}', HP[i], par=f'HornL{i}' if i else 'Body')
RX, RY, RH = 7.6, 5.8, 5.0; rim = lambda a, k=1.0, z=RH: A(S(a) * RX * k, -C(a) * RY * k, z)
ca = [(j + .5) * pi / 4 for j in range(8)]; ta = [pi / 4, 3 * pi / 4, 5 * pi / 4, 7 * pi / 4]
top = lambda a: at(a, 6.95)
for j in range(8): one(f'C{j}', (rim(ca[j]) + top(ca[j])) / 2)
PEG = [A(S(a) * 15, -C(a) * 12.5, 0) for a in ta]
for j in range(4): one(f'T{j}', (rim(ta[j]) + PEG[j] + A(0, 0, 1)) / 2); one(f'P{j}', PEG[j]); one(f'S{j}', rim(ta[j] + (.42 if j % 2 else -.42), 1.06, 4.4), par='Basket')

m = Model('yeti_balloon', dict(Fur='#f4f9ff', FurP='#cfe2fb', FurM='#93b8ee', FurD='#5b7fd0', Skin='#46589c', SkinL='#6f86cc', SkinD='#2b3568', Dark='#171a38', White='#ffffff', Pupil='#1b2350', Tooth='#fff1cf', Mouth='#8e2450', Tongue='#f0638a', Horn='#7a66b8', HornL='#c3b4ee', Cheek='#ff9fb2',
    Red='#e2483d', RedL='#ff8a5c', Wicker='#d8964a', WickerD='#a8642c', WickerL='#f0bd72', Rope='#f0d9a4', Wood='#8a5530', Sand='#e9d3a0', Glow='#ffd98a'), B, gait=None)
one1 = lambda b: {b: 1.0}
def tri(c, p, w, g, out):
    p = np.array(p); n = np.cross(p[1] - p[0], p[2] - p[0])
    if np.linalg.norm(n) < 1e-7: return
    if n @ out < 0: p, w = p[[0, 2, 1]], [w[0], w[2], w[1]]
    m.t.append([c, p, list(w), g])
def quad(c, p, w, g, out): tri(c, [p[0], p[1], p[2]], [w[0], w[1], w[2]], g, out); tri(c, [p[0], p[2], p[3]], [w[0], w[2], w[3]], g, out)
# ---------- ткань ----------
NA, TS = 48, [0, .5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 7]
for i in range(len(TS) - 1):
    for j in range(NA):
        a, b = j * 2 * pi / NA, (j + 1) * 2 * pi / NA; q = [(a, TS[i]), (b, TS[i]), (b, TS[i + 1]), (a, TS[i + 1])]; pan = (j // 6) % 2     # восемь полотнищ через одно
        c = ('FurP', 'FurM')[pan] if TS[i] >= 5 else ('Fur', 'FurP')[pan]
        quad(c, [at(*x) for x in q], [wt(*x) for x in q], 'web_round_cloth', nor((a + b) / 2, (TS[i] + TS[i + 1]) / 2))
# ---------- оборки меха: ряд языков внахлёст ----------
def tuft(a, z, w, L, col, lift, tip=None, lean=0.0):
    """Язык ткани: корень на шаре, низ свободный."""
    t = tz(z); r = ring(t)[0]; h = w / 2 / max(3, r); lo = tz(max(z - L, 11.4)); n = nor(a, t); da = lean / max(4, r)
    p = [at(a - h, t) + n * .08, at(a + h, t) + n * .08, at(a + h * .8 + da * .6, (t + lo) / 2) + n * lift * .55, at(a + da, lo) + nor(a, lo) * lift, at(a - h * .8 + da * .6, (t + lo) / 2) + n * lift * .55]; k = at(a + da * .4, t * .6 + lo * .4) + n * (lift * .7 + .5)
    ws = [wt(a - h, t), wt(a + h, t), wt(a + h * .8, (t + lo) / 2), wt(a + da, lo), wt(a - h * .8, (t + lo) / 2)]; wk = wt(a, t * .6 + lo * .4)
    for x in range(5): y = (x + 1) % 5; tri((tip or col) if x in (2, 3) else col, [p[x], p[y], k], [ws[x], ws[y], wk], 'web_fur', n)
def hidden(a, z):     # под лицом мех не растёт
    s = (((a + pi) % (2 * pi)) - pi) * max(4, ring(tz(z))[0]); return (abs(s) / 10.0) ** 2.4 + (abs(z - 23.2) / 9.2) ** 2.4 < 1 if z > 13 else False
for z, n, L, lift, col, tip in ((36.6, 12, 4.2, .9, 'Fur', None), (33.4, 18, 4.8, 1.2, 'FurP', 'Fur'), (29.6, 20, 5.2, 1.4, 'Fur', None), (25.4, 20, 5.2, 1.5, 'FurP', 'Fur'), (21.4, 20, 5.0, 1.6, 'Fur', None), (17.6, 18, 4.4, 1.4, 'FurP', 'Fur'), (14.6, 14, 3.4, .9, 'FurM', 'FurP')):
    for i in range(n):
        a = 2 * pi * (i + (.5 if n % 4 else .25)) / n + rnd.uniform(-.03, .03)
        if not hidden(a, z): tuft(a, z, 2 * pi * ring(tz(z))[0] / n * 1.12, L * rnd.uniform(.88, 1.12), col, lift, tip, rnd.uniform(-.6, .6))
# ---------- лицо ----------
def patch(col, cx, cz, f, off, n=32, rings=3, group='web_round_face', edge=None, dome=0.0):
    """Нашивка по ткани: f(угол) -> (вправо, вверх) от середины."""
    P = [[face(cx, cz, off + dome)]]
    for r in range(1, rings + 1): k = r / rings; P.append([face(cx + f(2 * pi * j / n)[0] * k, cz + f(2 * pi * j / n)[1] * k, off + dome * (1 - k * k)) for j in range(n)])
    P.append([face(cx + f(2 * pi * j / n)[0] * 1.015, cz + f(2 * pi * j / n)[1] * 1.015, -.25) for j in range(n)]); o = nor(cx / 13, tz(cz))
    for j in range(n):
        k = (j + 1) % n; tri(col, [P[0][0][0], P[1][j][0], P[1][k][0]], [P[0][0][1], P[1][j][1], P[1][k][1]], group, o)
        for r in range(1, rings + 1):
            q = [P[r][j], P[r][k], P[r + 1][k], P[r + 1][j]]; ed = r == rings; mid = sum(x[0] for x in q) / 4; quad(edge or col if ed else col, [x[0] for x in q], [x[1] for x in q], group + ('E' if ed else ''), mid - P[0][0][0] if ed else o)
def heart(k): x, y = C(k), S(k); return 9.0 * x * (1 - .1 * y), 7.6 * y + (1.5 * math.exp(-((abs(x) - .52) / .3) ** 2) - .7 * math.exp(-(x / .2) ** 2) if y > 0 else 0)
patch('Skin', 0, 22.9, heart, .35, n=44, rings=6)
def spike(s, z, ds, dz, w, col, lift=.9):     # бахрома вокруг лица
    d = A(ds, dz); l = np.linalg.norm(d); d /= l; e = A(-d[1], d[0]) * w / 2; q = [face(s + e[0], z + e[1], .5), face(s - e[0], z - e[1], .5), face(s + d[0] * l, z + d[1] * l, lift)]; k = face(s + d[0] * l * .35, z + d[1] * l * .35, lift + .5); o = nor(s / 13, tz(z))
    for i in range(3): tri(col, [q[i][0], q[(i + 1) % 3][0], k[0]], [q[i][1], q[(i + 1) % 3][1], k[1]], 'web_fringe', o)
for i in range(30):
    k = 2 * pi * (i + .5) / 30; x, y = heart(k); d = A(C(k) * 1.0, S(k) * .8 - .25); d /= np.linalg.norm(d); L = rnd.uniform(2.6, 3.6); spike(x * .97, 22.9 + y * .97, d[0] * L, d[1] * L, 2.5, 'Fur' if i % 2 else 'FurP')
for s in (1, -1):
    patch('Cheek', s * 8.0, 20.0, lambda k: (1.9 * C(k), 1.5 * S(k)), .62, n=18, rings=2, group='web_round_blush')
patch('SkinL', 0, 23.0, lambda k: (1.5 * C(k) * (1 + .15 * S(k)), 1.05 * S(k)), .5, n=16, rings=3, group='round_nose', dome=1.1)
# глаза: шар спрятан в ткани, видна шапочка; веко поворачивается вокруг середины шара и уходит внутрь
def ball(bone, c, r, col, cone, group, el=None, az=None, na=20, ne=9, sx=1, ax=None):
    """Кусок шара лицом вперёд. cone: раствор шапочки или el, az: пределы по высоте и в стороны."""
    if el is None:
        g = lambda i, j: (cone * i / ne, 2 * pi * j / na); pt = lambda th, ph: c + (ax * C(th) + (ux * C(ph) + uy * S(ph)) * S(th)) * r; ax = unit(ax if ax is not None else A(0, -1, 0)); ux = unit(np.cross(ax, A(0, 0, 1))); uy = np.cross(ux, ax)
        for i in range(ne):
            for j in range(na): q = [pt(*g(i, j)), pt(*g(i, j + 1)), pt(*g(i + 1, j + 1)), pt(*g(i + 1, j))]; quad(col(i, j) if callable(col) else col, q, [one1(bone)] * 4, group, sum(q) / 4 - c)
    else:
        pt = lambda e, z: c + A(S(z) * C(e), -C(z) * C(e), S(e)) * r
        for i in range(ne):
            for j in range(na):
                e0, e1 = (el[0] + (el[1] - el[0]) * k / ne for k in (i, i + 1)); z0, z1 = (az * (2 * k / na - 1) for k in (j, j + 1)); q = [pt(e0, z0), pt(e0, z1), pt(e1, z1), pt(e1, z0)]; quad(col(i) if callable(col) else col, q, [one1(bone)] * 4, group, sum(q) / 4 - c)
for s in (1, -1):
    X = lambda p: A(p[0] * s, p[1], p[2]); n = lambda b: side(b, s < 0); c = X(EC); look = A(-.1 * s, -1, .0)
    ball(n('EyeL'), c, ER, 'White', 1.05, 'round_eye', ax=A(s * en[0] * .8, -1, 0), na=26, ne=6)
    ball(n('EyeL'), c, ER + .1, 'Pupil', .5, 'round_pupil', ax=look, na=20, ne=4)
    ball(n('EyeL'), c, ER + .2, 'White', .15, 'round_spark', ax=A(-.1 * s - .22, -1, .26), na=10, ne=2)
    ball(n('LidL'), c, ER + .35, lambda i: 'SkinD' if i == 0 else 'SkinL', 0, 'round_lid', el=(-.1, 1.5), az=1.15, ne=8, na=16)
    ball(n('UnderL'), c, ER + .3, lambda i: 'SkinL', 0, 'round_under', el=(-1.4, -.09), az=1.15, ne=6, na=16)
    b0 = [face(s * (EX + x), EZ + 4.1 + y, .7)[0] for x, y in ((-3.6, -.7), (-1.4, .7), (1.4, .9), (4.0, -.5))]
    m.pipe(b0, lambda u: .35 + 1.0 * S(pi * min(1, .12 + .85 * u)), ['Fur'], n('BrowL'), 'round_brow', n=8, sides=7, mirror=False, squash=.7)
    for k in range(5): p, q = b0[0] + (b0[3] - b0[0]) * (.1 + .18 * k), A(s * (.5 + .1 * k), -.5, 1.3); m.lock([p + A(0, -.3, .5), p + q * .8 + A(0, -.4, .3), p + q * 1.5], .75, .4, (0, -1, 0), ['Fur'], n('BrowL'), 'fur_brow', n=3, mirror=False)
    # рог
    H = [X(p) for p in HP]; m.pipe(H, lambda u: 2.7 * (1 - u) ** .62 + .25, ['Horn', 'HornL'], [(n('HornL1'), 0), (n('HornL2'), .34), (n('HornL3'), .67)], 'round_horn', n=12, sides=10, border=(.62,), mirror=False)
    m.pipe([X(HP[0]) + A(-s * 1.0, 0, -.7), X(HP[0]) + A(s * .5, 0, .35)], lambda u: 3.2 - .35 * u, ['FurM'], n('HornL1'), 'round_cuff', n=3, sides=10, mirror=False)
# рот: губы кольцом, внутри темно, язык и четыре тупых зуба
N = 40; mw = lambda k: (lambda s: {f'M{int(s) % 10}': 1 - (s - int(s)), f'M{(int(s) + 1) % 10}': s - int(s)} if s - int(s) > .004 else {f'M{int(s) % 10}': 1.0})((k % (2 * pi)) / (pi / 5))
mix = lambda k, x: {**{b: w * x for b, w in mw(k).items()}, 'MC': 1 - x} if x < .996 else mw(k)
lip = lambda k, x, off: (lambda q: face(q[0] * x, MZ - 1 + (q[1] - MZ + 1) * x, off)[0])(mouth(k))
def mring(rows, group, col):
    for i in range(len(rows) - 1):
        for j in range(N):
            a, b = 2 * pi * j / N, 2 * pi * (j + 1) / N; (x0, o0), (x1, o1) = rows[i], rows[i + 1]; q = [lip(a, x0, o0), lip(b, x0, o0), lip(b, x1, o1), lip(a, x1, o1)]; o = A(0, -1, 0) if abs(x1 - x0) > .03 else (sum(q) / 4 - face(0, MZ - 1)[0]) * (1 if x0 >= 1 else -1)
            quad(col, q, [mix(a, min(1, x0)), mix(b, min(1, x0)), mix(b, min(1, x1)), mix(a, min(1, x1))], group, o)
mring([(0.0, .42), (.5, .42), (1.0, .42)], 'web_round_gap', 'Mouth'); mring([(1.0, .42), (1.0, 1.0)], 'web_round_lipI', 'SkinD'); mring([(1.0, 1.0), (1.13, 1.05)], 'web_round_lipT', 'SkinL'); mring([(1.13, 1.05), (1.2, .3)], 'web_round_lipO', 'SkinL')
for j in range(14):     # язык
    a, b = (2 * pi * x / 14 for x in (j, j + 1)); g = lambda k: (C(k) * 2.4, MZ - 2.4 + S(k) * (.75 if S(k) > 0 else 1.15)); p = [face(0, MZ - 2.4, .8)[0], face(*g(a), .6)[0], face(*g(b), .6)[0]]; tri('Tongue', p, [one1('Tongue')] * 3, 'web_round_tongue', A(0, -1, 0))
for x, up, h, b in ((-1.75, 1, 1.25, 'M3'), (1.75, 1, 1.25, 'M2'), (-2.7, 0, 1.75, 'M6'), (2.7, 0, 1.75, 'M9')):     # зубы: верхние по центру, нижние клыки по бокам
    tb = 'TeethU' if up else 'TeethD'; k = {'M3': 3, 'M2': 2, 'M6': 6, 'M9': 9}[b] * pi / 5; z0 = mouth(math.acos(max(-1, min(1, x / 5.0))) * (1 if up else -1))[1]; d = -1 if up else 1
    q = [face(x + e * .8, z0 + d * f * h, o)[0] for e, f, o in ((-1, -.1, .55), (1, -.1, .55), (.8 if up else .45, 1, 1.0), (-.8 if up else -.45, 1, 1.0))]; quad('Tooth', q, [one1(tb)] * 4, 'tooth', A(0, -1, 0)); kq = [v + A(0, .5, 0) for v in q]
    for i in range(4): quad('Tooth', [q[i], q[(i + 1) % 4], kq[(i + 1) % 4], kq[i]], [one1(tb)] * 4, 'toothS', (q[i] + q[(i + 1) % 4]) / 2 - sum(q) / 4)
# шарф у горловины
for i in range(32):     # шарф: валик вокруг горловины, полосатый
    a, b = 2 * pi * i / 32, 2 * pi * (i + 1) / 32; prof = [(6.15, .1), (6.2, .95), (6.45, 1.35), (6.75, 1.15), (6.95, .1)]
    for (t0, o0), (t1, o1) in zip(prof, prof[1:]):
        q = [at(a, t0) + nor(a, t0) * o0, at(b, t0) + nor(b, t0) * o0, at(b, t1) + nor(b, t1) * o1, at(a, t1) + nor(a, t1) * o1]; quad('Red' if (i // 4) % 2 else 'RedL', q, [wt(a, t0), wt(b, t0), wt(b, t1), wt(a, t1)], 'web_round_scarf', sum(q) / 4 - A(0, 0, 12.2))
# ---------- корзина ----------
NB = 40; prof = [(.80, .25), (.9, .0), (.93, .5), (.99, 1.1), (.955, 1.7), (1.02, 2.3), (.975, 2.9), (1.03, 3.5), (.985, 4.1), (1.0, 4.5)]
def tub(rows, group, cols, inn=False):
    for i in range(len(rows) - 1):
        for j in range(NB):
            a, b = 2 * pi * j / NB, 2 * pi * (j + 1) / NB; (k0, z0), (k1, z1) = rows[i], rows[i + 1]; f = 1 + (.022 if (i + j // 2) % 2 else -.0); q = [rim(a, k0 * f, z0), rim(b, k0 * f, z0), rim(b, k1 * f, z1), rim(a, k1 * f, z1)]; o = sum(q) / 4 * A(1, 1, 0); quad(cols(i, j), q, [one1('Basket')] * 4, group, -o if inn else o)
tub(prof, 'wicker', lambda i, j: ('Wicker', 'WickerL')[(i + j // 2) % 2] if i > 1 else 'WickerD'); tub([(.92, 4.7), (.9, 3), (.88, 2.0)], 'wickerIn', lambda i, j: 'WickerD', True)
for j in range(NB): a, b = 2 * pi * j / NB, 2 * pi * (j + 1) / NB; tri('Wood', [rim(a, .89, 2.0), rim(b, .89, 2.0), A(0, 0, 2.0)], [one1('Basket')] * 3, 'floor', A(0, 0, 1)); tri('WickerD', [rim(a, .8, .25), rim(b, .8, .25), A(0, 0, .25)], [one1('Basket')] * 3, 'under', A(0, 0, -1))
for j in range(NB):     # мягкий борт
    a, b = 2 * pi * j / NB, 2 * pi * (j + 1) / NB; h = [(.97 + .075 * C(u), 4.75 + .5 * S(u)) for u in np.linspace(0, 2 * pi, 8)]
    for (k0, z0), (k1, z1) in zip(h, h[1:]): q = [rim(a, k0, z0), rim(b, k0, z0), rim(b, k1, z1), rim(a, k1, z1)]; quad('Red' if (j // 5) % 2 else 'RedL', q, [one1('Basket')] * 4, 'round_rim', sum(q) / 4 - (rim((a + b) / 2, .97, 4.75)))
for j in range(8): a = ca[j]; m.pipe([rim(a, 1.03, .6), rim(a, 1.06, 2.6), rim(a, 1.05, 4.5)], lambda u: .3, ['Wood'], 'Basket', 'rib', n=3, sides=5, mirror=False)
def rope(p0, w0, mid, wm, p2, w2, r, col='Rope', n=9):
    """Верёвка по трём точкам: вес вершины это вес точки кривой, поэтому прогиб даёт одна середина."""
    d = unit(p2 - p0); x = unit(np.cross(d, A(.2, .3, 1))); y = np.cross(d, x); L = []
    for i in range(n + 1):
        s = i / n; k = ((1 - s) ** 2, 2 * s * (1 - s), s * s); p = p0 * k[0] + mid * k[1] + p2 * k[2]; W = {}
        for u, w in zip(k, (w0, wm, w2)):
            for b, v in w.items(): W[b] = W.get(b, 0) + u * v
        L.append(([p + (x * C(h) + y * S(h)) * r for h in (0, pi / 2, pi, 3 * pi / 2)], {b: v for b, v in W.items() if v > .002}))
    for i in range(n):
        for j in range(4): k = (j + 1) % 4; q = [L[i][0][j], L[i][0][k], L[i + 1][0][k], L[i + 1][0][j]]; quad(col, q, [L[i][1]] * 2 + [L[i + 1][1]] * 2, 'web_round_rope', sum(q) / 4 - (sum(L[i][0]) + sum(L[i + 1][0])) / 8)
for j in range(8): a = ca[j]; p, q = rim(a), top(a); w = {f'G7{j}': .5, f'G7{(j + 1) % 8}': .5}; rope(p, one1('Basket'), (p + q) / 2, one1(f'C{j}'), q, w, .2)
for j in range(4):
    p, q = rim(ta[j], 1.03, 4.6), PEG[j] + A(0, 0, 1.0); b = f'P{j}'; rope(p, one1('Basket'), (p + q) / 2, one1(f'T{j}'), q, one1(b), .2); o = unit(PEG[j] * A(1, 1, 0))
    m.pipe([PEG[j] - A(0, 0, 1.6) - o * .5, PEG[j] + A(0, 0, .3), PEG[j] + A(0, 0, 1.7) + o * .5], lambda u: .16 + .3 * min(1, u * 2.2), ['Wood'], b, 'peg', n=4, sides=6, mirror=False); m.pipe([PEG[j] + A(0, 0, .75) + o * .12, PEG[j] + A(0, 0, 1.15) + o * .26], lambda u: .62, ['Rope'], b, 'loop', n=2, sides=6, mirror=False)
    s = B[f'S{j}'][1]; c = A(*s); f = f'S{j}'; o = unit(c * A(1, 1, 0)); m.pipe([c + o * .1, c + o * .55 - A(0, 0, .5), c + o * .75 - A(0, 0, 1.5), c + o * .75 - A(0, 0, 2.7)], lambda u: (.12, .3, .85, .95, .7)[min(4, int(u * 4.99))], ['Sand'], f, 'round_sack', n=9, sides=8, mirror=False)
for a in (0, pi):     # фонарь спереди и сзади
    c = rim(a, 1.16, 3.3); f = lambda *z: [c + A(0, 0, k) for k in z]; m.pipe(f(-.75, .75), lambda u: .5, ['Glow'], 'Basket', 'round_lamp', n=3, sides=8, mirror=False)
    for z in (-1.0, .7): m.pipe(f(z, z + .3), lambda u: .66, ['Wood'], 'Basket', 'cap', n=2, sides=8, mirror=False)
EYES = [EC, EC * A(-1, 1, 1)]; m.lit = lambda v: .74 if min(np.linalg.norm(A(*v) - c) for c in EYES) < ER + .27 and v[1] < EC[1] else .47 if v[2] > 11 else 0     # белок под веком не темнеет
def bend(m):     # вид 7: глаза открыты
    from mathutils import Matrix
    for pb in bpy.data.objects['Rig'].pose.bones:
        a = {'Lid': -66, 'Und': 60}.get(pb.name[:3])
        if a: B = np.array(pb.bone.matrix_local.to_3x3()); pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = Matrix((B.T @ rotm(a, 0, 0) @ B).tolist()).to_quaternion()
    bpy.context.view_layer.update()
lib = sys.modules['lib']; lib.bend = bend
shots(m, views=((24, 8), (90, 6), (0, 4), (160, 14)), face=(A(0, -10, 23), 14))
if shots.__name__ == 'export':
    import json, pathlib      # не зверь: ступни и лишние окраски не нужны
    jf = pathlib.Path(__file__).resolve().parents[2] / f'assets/models/{m.id}.json'; d = json.loads(jf.read_text())
    for k in ('gait', 'feet', 'low', 'wing'): d.pop(k, None)
    d['fx'] = True; jf.write_text(json.dumps(d, ensure_ascii=False, indent=1))
