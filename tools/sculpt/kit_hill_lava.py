"""Горка мира 6 «лава». Силуэт: орган из базальтовых столбов, который лезет вверх ступенями и обрывается огненной пастью.
Три главные вещи: на обрыве свод из висящих столбов с раскалёнными сломами, за ним стена лавы; по бокам лестница шестигранников в пепле, между столбами горят щели; лавопады стекают по ступеням с двух сторон.
Дорога падает сразу за санями, поэтому под ней не пусто: по спине течёт река лавы с корками. _seg плита корки с горячим низом; _pit острова в кратере (дно мира на -8,4); _land застывший язык лавы складками."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_parts import *

W = world('lava'); K = W.K; h = hill('lava'); L = h.up
R6 = 6.0; DX, DS = R6 * 3 ** .5, R6 * 1.5
FLOWS = {1: ((156, 9), (84, 7.5)), -1: ((138, 9), (66, 7))}      # лавопады по бокам: где и какой ширины; место совпадает с рядом столбов

TONE = (('Slate', 'SlateD', 'SlateL'), ('Slate', 'SlateD', 'SlateL'), ('SlateL', 'Slate', 'SlateL'), ('SlateD', 'Obs', 'Slate'), ('CharL', 'Char', 'Slate'))
def hexa(m, x, s, z0, z1, k=.95, top='Ash', side=('Slate', 'SlateD', 'SlateL'), tilt=(0, 0), hot=None, joint=None, r=R6):
    """Базальтовый столб гранью вбок. joint: высота трещины-пояска, hot: цвет сломанного нижнего конца (для висящих)."""
    q = lambda rr, z, t=0: [A(x + r * rr * math.sin(TAU * j / 6), -s - r * rr * math.cos(TAU * j / 6), z + t * (tilt[0] * math.sin(TAU * j / 6) + tilt[1] * math.cos(TAU * j / 6))) for j in range(6)]
    c = lambda i, j, p, v: side[2] if v[0] * (1 if x > 0 else -1) > .8 else side[0] if v[1] < -.2 else side[1]; out = lambda p: A(p[0] - x, p[1] + s, 0)
    G = [q(k, z0)] + ([q(k, joint - .7), q(k * .93, joint - .2), q(k * .985, joint + .5)] if joint and z0 + 3 < joint < z1 - 4 else []) + [q(k, z1 - .8, 1)]
    sheet(m, G, c, out, 'hex', loop=True); sheet(m, [G[-1], q(k * .84, z1, 1)], 'AshD' if top == 'Ash' else top, lambda p: A(p[0] - x, p[1] + s, 1), 'hex', loop=True); sheet(m, [q(k * .84, z1, 1), [A(x, -s, z1)] * 6], top, (0, 0, 1), 'hexa', loop=True)
    if hot: sheet(m, [q(k, z0), q(k * .7, z0 - r * .22), [A(x, -s, z0 - r * .1)] * 6], hot, (0, 0, -1), 'hot', loop=True)

def high(a, s, u):
    """Высота столба: у дороги выше неё, дальше ступенями вниз. a расстояние от оси, u случайное 0..1."""
    q = h.road(s); lim = 4 if s < h.crest - 6 else 2.2
    if a < 34: return q - 8.5
    k = np.interp(a, [36, 42, 47.5, 52.6, 58, 63], [1, .9, .74, .55, .37, .25]); z = q * k + (u - .42) * (6 + .1 * q) + (2.5 if a < 38 else 0) + 2.2; return min(z, q + lim)

def fall(sg, s):
    """Ступени лавопада: точки сверху вниз."""
    q = h.road(s); P = [(29, q - 7.4), (36, q - 7.0), (37.4, q - 8.4), (38.2, q * .8 - 4), (43.6, q * .8 - 5), (44.8, q * .8 - 7), (45.6, q * .54 - 1), (50.2, q * .54 - 2), (51.4, q * .54 - 5), (52.2, q * .3), (56.6, q * .3 - 1), (57.8, q * .3 - 4), (58.6, 0), (61, -2.2)]; return [(sg * x, -s, z) for x, z in P]

def crust(m, at, r, seed, sq=1.3, slope=0.0, n=7):
    """Плавающая корка на лаве."""
    rnd = np.random.default_rng(seed); q = [(r * k * math.cos(TAU * j / n), r * k * sq * math.sin(TAU * j / n)) for j in range(n) for k in (rnd.uniform(.75, 1.15),)]; o = A(*at); P = lambda k, z: [o + A(x * k, y * k, z - y * k * slope) for x, y in q]
    sheet(m, [P(1.0, -.4), P(.92, .9), P(.7, 1.3)], ['CharL', 'Char'], lambda p: p - o + A(0, 0, .5), 'crust', loop=True); sheet(m, [P(.7, 1.3), [o + A(0, 0, 1.4)] * n], 'Char', (0, 0, 1), 'crust', loop=True)

def curtain(m, x0, x1, s, z0, z1, seed=1, bow=3.0, strands=8):
    """Стена лавы: красное полотно волнами, поверх жёлтые струи с острыми концами и тёмные чешуйки остывшей корки."""
    r = np.random.default_rng(seed); w, hw = (x0 + x1) / 2, (x1 - x0) / 2; Y = lambda x, u: -s - bow * (1 - ((x - w) / hw) ** 2) - .9 * math.sin(x * .9 + 2 * u) - 4 * u ** 3
    X = np.linspace(x0, x1, 12); sheet(m, [[A(x, Y(x, u), z0 + (z1 - z0) * u) for x in X] for u in np.linspace(0, 1, 6)], 'GlowRed', (0, -1, 0), 'lava')
    for i in range(strands):
        c = x0 + 2.5 + (x1 - x0 - 5) * (i + .5) / strands; a, b = (0, 1) if i % 3 == 1 else (r.uniform(0, .25), r.uniform(.7, 1)); k = r.uniform(1.6, 2.7); ph = r.uniform(0, 6)
        V = [(c + 1.0 * math.sin(3.6 * u + ph), a + (b - a) * u, k * (.35 + .65 * math.sin(math.pi * (.08 + .8 * u)) + .16 * math.sin(9 * u + ph)) if .01 < u < .99 else .15) for u in np.linspace(0, 1, 8)]
        sheet(m, [[A(x + o * g, Y(x, u) - d, z0 + (z1 - z0) * u) for x, u, g in V] for o, d in ((-1, .9), (0, 1.9), (1, .9))], 'Glow', (0, -1, 0), 'strand')
    for i in range(9): x, u, q = r.uniform(x0 + 5, x1 - 5), r.uniform(.12, .85), r.uniform(1.0, 1.9); o = A(x, Y(x, u) - 2.1, z0 + (z1 - z0) * u); P = lambda k, d: [o + A(q * k * math.cos(TAU * j / 5 + i) * .8, -d, q * k * 1.9 * math.sin(TAU * j / 5 + i)) for j in range(5)]; sheet(m, [P(1, -.8), P(.7, .5), [o + A(0, -.7, 0)] * 5], ['RedD', 'Char'], (0, -1, 0), 'flake', loop=True)

def plate_(m, at, w, l, t, rot, seed):
    """Вздыбленный пласт корки: тёмное стекло с пеплом сверху, раскалённый слом снизу."""
    r = np.random.default_rng(seed); q = [(-w / 2, -l / 2), (-w * .1, -l * .62), (w * .46, -l * .4), (w / 2, l * .2), (w * .16, l / 2), (-w * .42, l * .36)]; n0 = len(m.t); R = lambda k, z, j=0: [A(x * k, y * k, z + j * r.uniform(-.8, .8)) for x, y in q]
    a, b, c, d = R(.9, -t), R(1, -t * .35), R(.96, t * .4), R(.8, t * .62); sheet(m, [a, b], 'GlowRed', lambda p: A(p[0], p[1], -.3), 'pl', loop=True); sheet(m, [b, c, d], ['Obs', 'SlateL'], lambda p: A(p[0], p[1], .3), 'pl', loop=True)
    sheet(m, [d, [A(0, 0, t * .7)] * 6], 'AshD', (0, 0, 1), 'pl', loop=True); sheet(m, [a, [A(0, 0, -t * 1.1)] * 6], 'RedD', (0, 0, -1), 'pl', loop=True); m.turn(n0, rot, at)

@K.prop
def hill_lava_up(m):
    m.lit = lambda v: .4; r = np.random.default_rng(12); S = np.linspace(0, L - 8, 19)
    # река лавы под дорогой, корки на ней
    sheet(m, [[A(x, -s, h.road(s) - 10) for x in (-31, 0, 31)] for s in S], 'GlowRed', (0, 0, 1), 'river')
    for i in range(13):
        c, a, l = -26 + 52 * ((i * .618 + .2) % 1), 4 + 13 * i - 9 * (i % 2), r.uniform(48, 74); b = min(a + l, L - 9); a = min(a, b - 26); k = r.uniform(2.2, 4.4); ph = i * 1.7; V = [(c + 2.6 * math.sin(3 * u + ph), a + (b - a) * u, k * math.sin(math.pi * (.04 + .92 * u)) ** .7) for u in np.linspace(0, 1, 9)]
        sheet(m, [[A(x + o * g, -s, h.road(s) - 9.7 + d) for x, s, g in V] for o, d in ((-1, 0), (0, .5), (1, 0))], 'Glow', (0, 0, 1), 'strand')
    for i, s in enumerate(np.arange(24, L - 14, 13.5)): x = (-1) ** i * (6 + 13 * ((i * .618) % 1)); crust(m, (x, -s, h.road(s) - 9.2), 7.5 + 2 * ((i * .37) % 1), i, 1.1, (h.road(s + 1) - h.road(s - 1)) / 2)
    # столбы по бокам
    rows = int((L - 8) / DS); n1 = len(m.t)
    for i in range(rows + 1):
        s = L - R6 - DS * i
        for sg in (1, -1):
            T = []
            for j in range(3):
                a = 36.9 + DX * j + (0 if i % 2 == 0 else -DX / 2); u = r.random(); z = high(a, s, u); near = [f for f in FLOWS[sg] if abs(f[0] - s) < f[1] * .5 + 3.5]
                if near and a > 34: P = fall(1, near[0][0]); z = min(p[2] for p in P if abs(p[0] - a) < 3.4) - .9 if a < 57 else z * .5
                T.append((a, z))
                if z > -1 and h.road(s) > 1: hexa(m, sg * a, s, -6 if a > 46 or s > L - 14 else max(-6, z - 40), z, .95, 'Ash' if u > .22 else 'AshD', tilt=(r.uniform(-.7, .7), r.uniform(-.7, .7)), side=TONE[int(r.integers(0, 5))], joint=z * r.uniform(.3, .75) if r.random() < .62 and z > 13 else None)
            for (a, z), (b, zz) in zip(T, T[1:]):      # жар в щелях между столбами
                q = min(z, zz) - 2 - 6 * r.random()
                if q > 4: x = sg * (a + b) / 2; sheet(m, [[A(x, -s - 2.6, -5), A(x, -s - 2.6, q)], [A(x, -s + 2.6, -5), A(x, -s + 2.6, q)]], 'GlowRed', (sg, 0, 0), 'gap')
    for sg in (1, -1):
        for s, w in FLOWS[sg]: P = fall(sg, s); W.flow(m, P, lambda t, w=w: w * (1 + .35 * t), 1.1, ('GlowRed', 'Glow'), out=(0, 0, 1)); W.pool(m, w * 1.05, 1.0, (sg * 54, -s, -2.4), 9, int(s), 1.2, ('Char', 'GlowRed', 'Glow'))
    for a, s, rot, k in ((46, 30, (14, 26, 16), 3), (-47, 36, (16, -28, -10), 4)): plate_(m, (a, -s, 8), 24, 15, 4.4, rot, k)
    # столбы у обрыва клонятся вперёд гребнем волны, чем выше, тем сильнее
    for t in m.t[n1:]:
        for p in t[1]: q = min(1, max(0, (abs(p[0]) - 31) / 8)); p[1] -= 11 * q * min(1, max(0, (-p[1] - 60) / 120)) ** 1.6 * (max(0, p[2]) / 90) ** 1.7
    # пасть: стена лавы в глубине, свод из висящих столбов, ступени внизу
    sheet(m, [[A(x, -L + 21, 82) for x in (-32, 0, 32)], [A(x, -L + 21, -5) for x in (-32, 0, 32)]], 'RedD', (0, -1, 0), 'back')
    curtain(m, -26, 26, L - 19, 81, -8.6, 3)
    for i in range(2):
        s = L - R6 - DS * i
        for j in range(-3, 4):
            x = j * DX + (0 if i == 0 else DX / 2); a = abs(x + 3)
            if abs(x) > 32: continue
            u = r.random(); z = np.interp(a, [0, 8, 17, 26, 34], [66, 60, 48, 30, 12]) + 11 * (u - .5) + 7 * i; hexa(m, x, s, z, 90 - 7.2, .95, 'Slate', hot='GlowRed', joint=z + (83 - z) * r.uniform(.3, .75))
    for x, s, z, q in ((-30, L + 2, 17, 6), (-20.5, L + 4, 9, 5), (30.5, L + 2, 22, 6), (21, L + 5, 12, 5.4), (12, L + 3, 4.5, 4.6), (-40, L + 3, 12, 6), (41, L + 3.5, 9, 6), (-50, L + 1, 20, 6), (51, L + 1.5, 16, 6)): hexa(m, x, s, -6, z, .95, 'Ash', tilt=(r.uniform(-.8, .8), r.uniform(-.8, .8)), r=q)
    check(m, h.road, (0, L), 1.4, 'up')

def bubble(m, at, r):
    """Пузырь: тёмный валик и светлый купол."""
    o = A(*at); R = lambda k, z, n=9: [o + A(k * r * math.cos(TAU * j / n), k * r * math.sin(TAU * j / n), z * r) for j in range(n)]
    sheet(m, [R(1.45, -.1), R(1.25, .16), R(1.0, .1)], 'Red', lambda p: A(0, 0, 1), 'round', loop=True); sheet(m, [R(1.0, .05), R(.86, .42), R(.5, .72), [o + A(0, 0, .82 * r)] * 9], 'Glow', lambda p: p - o + A(0, 0, .1), 'round', loop=True)

@K.prop
def hill_lava_pit(m):
    m.lit = lambda v: .42; r = np.random.default_rng(21); g = -8.4; H = (h.fly - 16) / 2
    for sg in (1, -1):      # берег кратера: рваный край, обрыв к лаве, пепел сверху
        Y = np.linspace(H, -H, 17); n = len(Y); e = np.array([28.5 - 6.5 * r.random() ** 1.5 - (4 if i % 5 == 2 else 0) for i in range(n)]); hh = np.array([1.2 + 3.6 * r.random() for _ in Y]) * np.r_[.4, np.ones(n - 2), .4]; V = lambda f: [A(sg * f(i)[0], y, f(i)[1]) for i, y in enumerate(Y)]
        sheet(m, [V(lambda i: (e[i] - 2.4, g - .4)), V(lambda i: (e[i] - 1.2, g + .7)), V(lambda i: (e[i] + 1, -3.5 + .3 * hh[i])), V(lambda i: (e[i] + 3.2, hh[i] - .6)), V(lambda i: (e[i] + 9 + 2 * math.sin(3 * i), hh[i])), V(lambda i: (46 + 5 * math.sin(2.3 * i), -2.9))], lambda i, j, p, v: 'GlowRed' if i == 0 else 'RedD' if i == 1 else ('SlateD' if j % 3 else 'Char') if i == 2 else 'Ash' if i == 3 and j % 4 != 1 else 'AshD' if i == 3 else 'Slate', (-sg * .3, 0, 1), 'bank')
    for x, y, N, q, z in ((-8, 52, 4, 5.4, 7), (13, 31, 3, 4.6, 4), (-15, 12, 5, 5.6, 6.5), (12, -6, 4, 5.6, 5), (-9, -32, 3, 5, 3), (13, -52, 4, 4.8, 2.4), (-37, 40, 4, 5.4, 10), (38, 14, 4, 5.4, 11), (-39, -28, 4, 5, 8), (38, -48, 3, 5, 6)):
        for k in range(N): a = k * TAU / 6; hexa(m, x + (0 if k == 0 else q * 3 ** .5 * math.cos(a)), -(y + (0 if k == 0 else q * 3 ** .5 * math.sin(a))), g - .5, (z if abs(x) > 30 else z) * (1 if k == 0 else r.uniform(-.1, .75)) - (0 if abs(x) > 30 else 1.6), .95, 'Ash' if k % 3 else 'AshD', TONE[(k + N) % 5], (r.uniform(-.6, .6), r.uniform(-.6, .6)), r=q)
        if abs(x) < 30: W.pool(m, q * 2.7, .5, (x + 1.5, y + 1, g - .1), 10, N, 1.1, ('Red', 'GlowRed', 'GlowRed'))
    for x, y, q in ((16, 60, 6), (-19, 33, 5), (2, 18, 6.5), (-3, -14, 6), (17, -26, 5.5), (-19, -12, 4.5), (-18, -58, 6), (1, -48, 4.6), (4, 68, 4.4)): crust(m, (x, y, g + .2), q, int(x + 40), r.uniform(.8, 1.4))
    for x, y, q in ((4, 38, 4.2), (-19, 60, 3.2), (17, 10, 3.4), (-4, 0, 2.6), (18, -38, 3.0), (-17, -44, 3.6), (0, -64, 3.0), (-2, -57, 2.0)): bubble(m, (x, y, g), q)
    check(m, lambda s: 99, (-99, 99), name='pit')

@K.prop
def hill_lava_land(m):
    m.lit = lambda v: .42; r = np.random.default_rng(6); D = h.down; R = lambda s: h.ramp(s) if s > 0 else h.low
    # язык лавы: складки канатами поперёк хода, в глубине складок жар
    S = np.r_[-3, 0, np.linspace(3, D + 2, 17)]; X = [-50, -46, -40, -35, -31.2, 0, 31.2, 35, 40, 46, 50]; G = []
    for i, s in enumerate(S):
        q = max(R(s), 0); f = (1.0 if i % 3 else -.9); row = []
        for x in X:
            a = abs(x); bow = 5 * ((a - 31) / 19) ** 2 if a > 31 else 0; z = q - 1.7 if a < 32 else q * (1 - ((a - 31.2) / 19) ** 2.2) + f * 1.1 * (a < 49) + (.9 if a < 41 else 0) - 2.4 * ((a - 31) / 19); row.append(A(x + (.8 * f if a > 32 and x > 0 else -.8 * f if a > 32 else 0), -(s + bow * (1 if s > -2 else .2)), max(z, -3.2)))
        G.append(row)
    sheet(m, G, lambda i, j, p, v: ('GlowRed' if i % 3 == 0 and 3 <= i < 17 and abs(p[0]) < 47 and p[2] > -1.5 else 'AshD' if v[2] > .9 and i % 3 == 2 and abs(p[0]) < 41 else 'SlateL' if v[2] > .8 else 'Slate' if v[1] < .2 else 'SlateD'), (0, 0, 1), 'rope')
    # лоб языка: вздутые пальцы, между ними светится
    n = 20; x = np.linspace(-49, 49, n); zt = [min(R(0) - 1.7 if abs(v) < 33 else 99, R(0) * (1 - (max(0, abs(v) - 31.2) / 19) ** 2.2) - 1.6) for v in x]; sheet(m, [[A(v, 3, max(z, -3)) for v, z in zip(x, zt)], [A(v, 4.2, max(z * .5, -3.4)) for v, z in zip(x, zt)], [A(v, 5, -8.8 if abs(v) < 32 else -4) for v in x]], ['GlowRed', 'Glow'], (0, 1, 0), 'brow')
    for i, (v, z, w, hh, d) in enumerate(((-40, 3.5, 11, 7, 5), (-24, 8.6, 9.6, 5.6, 6), (-6, 9.2, 10.4, 5.2, 5.4), (13, 8.4, 10, 5.8, 6.2), (30, 9, 8.6, 5.2, 5.2), (43, 3, 9.4, 6.4, 5.4), (-30, -2.4, 9, 7, 8.4), (-14, -2, 9.8, 7.4, 9.6), (4, -3, 10, 6.6, 8.6), (21, -2.2, 9.4, 7.2, 9.8), (34, -3, 7, 6, 7))):
        side = abs(v) > 39; a = np.linspace(-math.pi / 2, math.pi * 1.5, 14) if side else np.linspace(-.35, math.pi + .35, 9); P = []      # подушка лавы: морщины дугами, как у остывшего канатного потока
        for t in np.linspace(-1.35, 1.45, 8): k = len(P); f = math.cos(t) ** .7 * (1.0 if k % 2 else .93); P.append([A(v + w * f * math.cos(b) + .6 * math.sin(3 * b + i), 2 + d * f * max(math.sin(b), -9 if side else -.2), z + hh * math.sin(t) + (.5 if k % 2 else -.4) * math.sin(b)) for b in a])
        sheet(m, P, lambda i_, j, p, u, i=i: 'AshD' if u[2] > .8 and i < 6 else 'SlateL' if u[2] > .35 else 'Slate' if (i_ + i) % 3 else 'SlateD', (0, 1, .2), 'round')
    for sg in (1, -1):
        for a, s, q in ((52, 6, 5), (50, 19, 4.2), (47, 31, 3.4)): W.boulder(m, (sg * a, -s, -2.4), (q, q * 1.2, q * .8), int(a + 3 * sg), 14, flat=-.3)
    check(m, h.ramp, (0, D), 1.4, 'land')

@K.prop
def hill_lava_seg(m):
    m.lit = lambda v: .42; r = np.random.default_rng(2); X = np.linspace(-31.2, 31.2, 9); Y = np.linspace(10, -10, 4)
    sheet(m, [[A(x, y, -1.6) for x in X] for y in Y], 'Char', (0, 0, 1), 'top'); Z = np.array([[-5.4 - 2.2 * r.random() for _ in X] for _ in Y]); Z[-1] = Z[0]
    sheet(m, [[A(x, y, z) for x, z in zip(X, q)] for y, q in zip(Y, Z)], lambda i, j, p, v: 'Glow' if (i + j) % 3 == 0 else 'GlowRed', (0, 0, -1), 'bot')
    for sg in (1, -1): sheet(m, [[A(sg * 31.2, y, -1.6) for y in Y], [A(sg * 32.6, y + 1.2 * r.uniform(-1, 1) * (0 < i < 3), -3.4) for i, y in enumerate(Y)], [A(sg * 31.2, y, Z[i][-1 if sg > 0 else 0]) for i, y in enumerate(Y)]], ['Char', 'SlateD'], (sg, 0, 0), 'side')
    for e, y in ((0, 10), (-1, -10)): sheet(m, [[A(x, y, -1.6) for x in X], [A(x, y, z + 1.6) for x, z in zip(X, Z[e])], [A(x, y, z) for x, z in zip(X, Z[e])]], ['Char', 'GlowRed'], (0, 1 if e == 0 else -1, 0), 'end')
    for i, (x, y, q, z) in enumerate(((-24, 3, 5.4, 9), (-14.5, -2.4, 5.4, 7.2), (-5, 3, 5.2, 9.2), (4.6, -2.6, 5.4, 7), (14, 3, 5.4, 8.6), (23.6, -2.4, 5.4, 9.4))): hexa(m, x, -y, -z, -5, .95, 'Char', TONE[(i * 2) % 5], hot='GlowRed', r=q)
    check(m, lambda s: 0, (-10, 10), 1.0, 'seg')
K.done()
