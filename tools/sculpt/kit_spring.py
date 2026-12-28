"""Горячий источник. Главная мысль: в чаше сидит невозмутимая капибара с мандарином, вода под всеми закипает и выносит их на столбах.
Оси игры: вход со стороны -Z, здесь это -Y. at(x, d, y): d вперёд, к лагерю."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from kit_tower import at, face, face_out, tube, drift, log, bulbs
from kit_drums import bow, tilt, ring, fan

K = Kit('spring', {'Snow': '#F8FCFF', 'Snow2': '#D3E6FC', 'Stone': '#8292B4', 'Stone2': '#66749A', 'Stone3': '#A5B4D0', 'Log': '#A9653A', 'Log2': '#CF8D4E', 'Log3': '#7E4A34', 'End': '#F4D08F', 'Bam': '#8CCB5E', 'Bam2': '#5E9E46', 'Red': '#EE3F52', 'Red2': '#AE264C', 'White': '#FFFFFF', 'Dark': '#3E2A3E', 'Fur': '#B87A4B', 'Fur2': '#9A5F3B', 'Fur3': '#D9A06C', 'Nose': '#5B3A38', 'Orange': '#FF9A2B', 'Orange2': '#E9761A', 'Leaf': '#4CB04F', 'Water': '#53D3E6', 'Water2': '#37B6DC', 'Water3': '#8BEAF0', 'Pink': '#FF9FB0', 'Deep': '#2B8DB8', 'GlowWarm': '#FFD978', 'Glow': '#FFF3B0'})
pi, sin, cos = math.pi, math.sin, math.cos
POOL, RIM, WATER = 8.4, 2.35, 2.0

@K.prop
def spring_pool(m):
    """Чаша: два ряда камней, снаружи снежный скат, мосток со ступенькой, фонарики, ворота с полотенцами, сосна над водой."""
    n = 26
    for i in range(n):
        a = 2 * pi * i / n + .05; gate = abs((a + pi / 2 + pi) % (2 * pi) - pi) < .2; r = POOL + .85 + .2 * sin(i * 2.7); s = 1.15 + .22 * sin(i * 1.9)
        if gate: continue
        m.stone((r * cos(a), r * sin(a), 1.1), (s, 1.05, 1.35 + .16 * sin(i * 3.1)), ('Stone', 'Stone2', 'Stone3')[i % 3], i, 12, rot=(0, 0, math.degrees(a) + 90), flat=-.7, top='Snow' if i % 4 != 1 else None, topn=.75)
    n0 = len(m.t); G = [[A(r * (1 + .05 * sin(4 * t + k)) * cos(t), r * (1 + .05 * sin(4 * t + k)) * sin(t), z) for t in (2 * pi * j / 40 for j in range(40))] for k, (r, z) in enumerate(((13.6, -.1), (12.4, .55), (11.0, 1.25), (9.9, 1.75), (9.0, 1.6)))]
    G = [[p if not (abs((math.atan2(p[1], p[0]) + pi / 2 + pi) % (2 * pi) - pi) < .3) else A(p[0], p[1], min(p[2], .05)) for p in row] for row in G]
    m.net(G, lambda i, j, p, v: 'Snow' if i > 0 else 'Snow2', 'round', loop=True)
    for t in m.t[n0:]:
        if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
    m.cyl((0, 0, .02), (0, 0, .08), POOL + .6, POOL + .6, 'Deep', 30)
    # мосток
    for i in range(5): m.beam(at(-1.72 + .86 * i, 7.7, RIM - .18), at(-1.72 + .86 * i, 10.4, RIM - .18), .8, .34, ('Log2', 'Log', 'End')[i % 3], up=(0, 0, 1), bevel=.07)
    for d in (8.2, 9.9): m.beam(at(-2.2, d, RIM - .55), at(2.2, d, RIM - .55), .45, .45, 'Log3', bevel=.06)
    for s in (1, -1):
        for d in (8.2, 9.9): log(m, at(s * 1.9, d, -.2), at(s * 1.9, d, RIM - .4), .26, 'Log3', 7)
    m.beam(at(-1.7, 11.2, 1.05), at(1.7, 11.2, 1.05), 1.0, .34, 'Log2', up=(0, 0, 1), bevel=.07); [m.box(tuple(at(s * 1.3, 11.2, .45)), (.4, .8, .9), 'Log3', bevel=.05) for s in (1, -1)]
    # ворота с полотенцами
    for s in (1, -1):
        log(m, at(s * 3.6, 11.0, -.3), at(s * 3.4, 11.0, 8.4), .38, 'Red', 9); m.cyl(tuple(at(s * 3.6, 11, 0)), tuple(at(s * 3.6, 11, .9)), .52, .48, 'Dark', 9); drift(m, at(s * 3.6, 11, 0), (1.1, 1.0, .6), 3 + s)
    m.beam(at(-3.9, 11, 7.0), at(3.9, 11, 7.0), .5, .5, 'Red2', bevel=.08); tube(m, [at(x, 11, 8.7 + .035 * x * x) for x in np.linspace(-5.2, 5.2, 9)], .46, 'Red', 8); m.puff(tuple(at(0, 11, 9.1)), (4.4, .6, .35), ['Snow'], 12, low=0, n=2, wob=.04)
    for i, (x, c) in enumerate(((-2.2, 'White'), (0, 'Red'), (2.2, 'White'))): m.box(tuple(at(x, 11, 5.95)), (1.9, .12, 1.7), c, bevel=.03); m.box(tuple(at(x, 11.02, 5.5)), (1.92, .16, .3), ('Red', 'White')[i % 2], bevel=.02)
    for s in (1, -1): m.ball(tuple(at(s * 4.7, 11, 7.6)), .55, 'GlowWarm'); m.box(tuple(at(s * 4.7, 11, 8.25)), (.75, .75, .2), 'Dark', bevel=.04); log(m, at(s * 4.7, 11, 8.3), at(s * 4.7, 11, 9.1), .07, 'Dark', 5)
    # фонари на камнях
    for a in (-2.55, 2.55, -.95 + pi / 2 - .62, pi - .0): 
        p = A((POOL + 2.1) * cos(a), (POOL + 2.1) * sin(a), 1.5) if False else None
    for x, d in ((9.6, 3.4), (-9.6, 3.4), (5.6, -8.6)):
        m.stone(tuple(at(x, d, 1.7)), (.9, .9, .7), 'Stone2', 5, 10, flat=-.6); m.box(tuple(at(x, d, 2.7)), (1.1, 1.1, .25), 'Stone', bevel=.05); m.box(tuple(at(x, d, 3.25)), (.8, .8, .85), 'GlowWarm', bevel=.04); m.puff(tuple(at(x, d, 3.8)), (1.0, 1.0, .5), ['Snow'], 9, low=-.1, n=3)
    # сосна склонилась над водой
    P = [at(-9.8, -8.6, .6), at(-9.4, -8.0, 3.4), at(-8.0, -7.2, 6.0), at(-5.8, -6.6, 8.0), at(-3.4, -6.4, 9.2)]; tube(m, P, [.8, .66, .5, .36, .2], 'Log3', 9)
    for (x, d, y), s in (((-3.0, -6.4, 9.5), 1.5), ((-5.6, -7.4, 8.9), 1.8), ((-7.4, -6.0, 7.5), 1.7), ((-8.9, -8.4, 8.0), 2.0)):
        m.puff(tuple(at(x, d, y - .35)), (s * 1.25, s * 1.1, s * .5), ['Bam2'], 11, low=-.5, n=3, wob=.12, seed=int(-x * 3)); m.puff(tuple(at(x, d, y + .1)), (s * 1.12, s, s * .5), ['Snow'], 10, low=-.05, n=3, wob=.1, seed=int(-x * 5))

@K.prop
def spring_water(m):
    """Вода: круг с поясами, края светлее. Плоская, ноль на поверхности."""
    n = 36; R = (0, 3.2, 5.8, 7.6, 8.5); c = ('Water', 'Water', 'Water2', 'Water3')
    for k in range(4):
        n0 = len(m.t); R0 = max(R[k], .003); G = [[A(R0 * (1 + .03 * sin(5 * t + k)) * cos(t), R0 * (1 + .03 * sin(5 * t + k)) * sin(t), 0) for t in (2 * pi * j / n for j in range(n))], [A(R[k + 1] * (1 + .03 * sin(5 * t + k + 1)) * cos(t), R[k + 1] * (1 + .03 * sin(5 * t + k + 1)) * sin(t), 0) for t in (2 * pi * j / n for j in range(n))]]
        m.net(G, c[k], 'round', loop=True); face(m, n0, (0, 0, 1))
    m.cyl((0, 0, -.12), (0, 0, -.06), 8.4, 8.4, 'Water2', 24)

@K.prop
def spring_column(m):
    """Тело столба высотой 1: гладкая вода, полосы тянутся снизу вверх и чуть закручены. Игра растягивает по высоте."""
    n = 26; w = lambda t, z: .92 + .05 * sin(3 * t + 2.4 * z) + .1 * (1 - z) ** 6
    G = [[A(w(t, z) * cos(t + .5 * z), w(t, z) * sin(t + .5 * z), z) for t in (2 * pi * j / n for j in range(n))] for z in np.linspace(0, 1, 7)]
    m.net(G, lambda i, j, p, v: ('Water', 'Water', 'Water3', 'Water', 'Water2', 'Water2', 'Water', 'Water3', 'Water3', 'Water', 'Water2', 'Water', 'Water')[j % 13], 'round', loop=True); face_out(m, 0, A(0, 0, .5))

ROWS = 7 # шаг струй: 1 / ROWS высоты, игра сдвигает на шаг и начинает снова
@K.prop
def spring_stream(m):
    """Струи, которые бегут по столбу вверх: длинные капли в семь рядов, ниже нуля ещё ряд. Верхний ряд прячет пена."""
    for r in range(-1, ROWS):
        for k in range(7):
            a = 2 * pi * (k + .5 * (r % 2) + .13 * sin(k * 5)) / 7; z0 = (r + .18 * sin(k * 2.7)) / ROWS; L = (.95 + .3 * sin(k * 3.1)) / ROWS; W = .1 + .05 * sin(k * 1.9 + 1); P, Q = [], []
            for q, f in ((0, .05), (.18, .55), (.5, .95), (.78, 1.0), (.93, .6), (1, .05)): z = z0 + L * q; t = a + .5 * z; P.append(A(1.06 * cos(t - W * f), 1.06 * sin(t - W * f), z)); Q.append(A(1.06 * cos(t + W * f), 1.06 * sin(t + W * f), z))
            M = [(x + y) / 2 * A(1.09, 1.09, 1) for x, y in zip(P, Q)]; n0 = len(m.t); m.net([P, M, Q], 'White' if k % 3 else 'Water3', 'round'); face_out(m, n0, A(0, 0, z0 + L / 2))

@K.prop
def spring_foam(m):
    """Верх столба: круглая шапка пены, из-под неё вода валится юбкой, струйки уходят вниз дугами и рвутся на капли."""
    m.puff((0, 0, -.25), (1.75, 1.75, .95), ['White'], 16, low=-.5, n=6, wob=.05)
    for i in range(9): a = 2 * pi * i / 9 + .2 * sin(i * 2); r = 1.45 + .12 * sin(i * 4.1); m.puff((r * cos(a), r * sin(a), -.35 + .12 * sin(i * 2.3)), (.62 + .1 * sin(i * 3), .62 + .1 * sin(i * 3), .55), ['White'], 9, low=-.95, n=5)
    n = 32; G = [[A(r * (1 + .04 * sin(4 * t + 1)) * cos(t), r * (1 + .04 * sin(4 * t + 1)) * sin(t), z - (.22 * sin(4 * t) if z < -2 else 0)) for t in (2 * pi * j / n for j in range(n))] for r, z in ((1.5, -.45), (1.78, -.8), (1.86, -1.35), (1.74, -2.2))]
    n0 = len(m.t); m.net(G, lambda i, j, p, v: ('Water3', 'Water', 'Water3', 'Water3', 'Water')[j % 5], 'round', loop=True); face_out(m, n0, A(0, 0, -1.2))
    for i in range(10):
        a = 2 * pi * (i + .5) / 10; d = A(cos(a), sin(a), 0); v = 1.25 + .35 * sin(i * 2.9); f = lambda q: d * (1.55 + v * q) + A(0, 0, -.35 + .95 * q - 1.55 * q * q)
        for q, k in ((.12, .3), (.36, .27), (.6, .23), (.84, .19), (1.06, .155), (1.27, .12), (1.47, .085)): c = f(q); m.puff(tuple(c), (.85 * k, .85 * k, 1.25 * k), [('White', 'Water3')[(i + int(q * 4)) % 2]], 6, low=-.95, n=3)

@K.prop
def spring_boil(m):
    """Бурление у основания: кипящий венок пены и пузырей."""
    for i in range(12): a = 2 * pi * i / 12 + .15 * sin(i * 3); r = 1.35 + .3 * sin(i * 2.4); k = .5 + .16 * sin(i * 5.3); m.puff((r * cos(a), r * sin(a), .02), (k, k, .8 * k), [('White', 'Water3', 'White')[i % 3]], 9, low=-.5, n=4)
    for i in range(9): a = 2 * pi * i / 9 + .4; r = 2.05 + .3 * sin(i * 4.4); m.ball((r * cos(a), r * sin(a), .16 + .12 * sin(i * 2)), .17 + .06 * sin(i * 3.3), ('White', 'Water3')[i % 2])

@K.prop
def spring_ring(m):
    """Кольцо ряби радиусом 1."""
    n = 28; ring_ = lambda r, z: [A(r * cos(2 * pi * j / n), r * sin(2 * pi * j / n), z) for j in range(n)]; m.net([ring_(.86, 0), ring_(.93, .06), ring_(1, 0)], ['White', 'Water3'], 'round', loop=True) if False else None
    for a, b, c in ((ring_(.84, 0), ring_(.93, .07), 'Water3'), (ring_(.93, .07), ring_(1, 0), 'White')): n0 = len(m.t); m.net([a, b], c, 'round', loop=True); face(m, n0, (0, 0, 1))

def solid(m, n0):
    """Замкнутое тело лицом наружу: по знаку объёма."""
    if sum(np.dot(t[1][0], np.cross(t[1][1], t[1][2])) for t in m.t[n0:]) < 0:
        for t in m.t[n0:]: t[1] = t[1][[0, 2, 1]]
def blob(m, c, r, d, col, n=6):
    """Капля: круглый лоб по ходу d, хвост тянется назад и сходит в точку."""
    d = d / np.linalg.norm(d); a = np.cross(d, A(0, .3, 1)); a /= np.linalg.norm(a); b = np.cross(d, a); n0 = len(m.t)
    m.net([[c + d * r * q + (a * cos(t) + b * sin(t)) * r * w for t in (2 * pi * k / n for k in range(n))] for q, w in ((1.0, .004), (.75, .68), (.15, 1.0), (-.7, .72), (-1.9, .28), (-3.0, .03))], col, 'round', loop=True); solid(m, n0)

@K.prop
def spring_wave(m):
    """Язык воды в полёте: тонкий хвост, толстая середина, гребень загнут вперёд (-Y) и рвётся на пальцы. Прямых краёв нет."""
    n = 24; G = []
    R = ((2.7, .05, .03, .03), (2.3, .1, .12, .07), (1.9, .2, .25, .13), (1.45, .36, .42, .2), (1.0, .56, .6, .25), (.55, .8, .78, .28), (.15, 1.02, .93, .3), (-.25, 1.2, 1.02, .3), (-.6, 1.3, 1.04, .28), (-.9, 1.28, .96, .24), (-1.12, 1.14, .8, .18), (-1.26, .96, .56, .11), (-1.3, .8, .24, .04))
    for q, (y, z, w, h) in enumerate(R): # струи вдоль тела: борозды и рваный край, к гребню глубже
        f = q / (len(R) - 1); row = []
        for k in range(n):
            t = 2 * pi * k / n; c = cos(t); rag = (.05 + .2 * f) * (.6 * sin(5 * t + 1.3) + .5 * sin(9 * t + 2.6 * q)); W = w * (1 + rag)
            row.append(A(W * c + .1 * sin(2.4 * y), y + .42 * w * c * c - .3 * f * rag, z + h * sin(t) * (1 + .3 * sin(7 * t + .6 * y)) - .42 * w * c * c + .35 * h * rag))
        G.append(row)
    n0 = len(m.t); m.net(G, lambda i, j, p, v: ('Water2', 'Water', 'Water', 'Water3', 'Water', 'White', 'Water3', 'Water')[j % 8] if i < 8 else ('White', 'White', 'Water3')[(j + (i > 9)) % 3], 'round', loop=True); solid(m, n0)
    for i in range(8): # рваный гребень: пальцы разной длины, с каждого сорвалась капля
        u = -1 + 2 * i / 7; L = .55 + .42 * sin(i * 2.6); c = A(1.05 * u, -1.0 + .5 * u * u, 1.2 - .5 * u * u); d = A(.75 * u, -1, -.15 + .5 * sin(i * 1.7)); d /= np.linalg.norm(d); r = .17 + .05 * sin(i * 3.3)
        blob(m, c + d * L, r, d, 'White' if i % 2 else 'Water3'); blob(m, c + d * (L + .62 + .2 * sin(i * 4)) + A(0, 0, -.1), r * .55, d, 'Water3' if i % 2 else 'White', 5)
    for i in range(6): s = 1 if i % 2 else -1; q = i // 2; blob(m, A(s * (.75 + .28 * q), 1.7 - .8 * q, .1 + .35 * q), .12 + .02 * q, A(s * .35, -1, .1), ('Water3', 'White')[q % 2], 5)

@K.prop
def spring_spray(m):
    """Во что рассыпается язык: рой капель, крупные впереди, мелочь вокруг и сзади. Игра раздувает его на лету."""
    for i in range(26):
        a = 2.4 * i; r = 1.25 * (((i * 7) % 26 + .5) / 26) ** .6; y = -1.2 + 2.6 * ((i * 11) % 26) / 26; k = (.21 if i % 3 == 0 else .13) * (1 - .18 * y)
        blob(m, A(r * cos(a), y, .8 + .8 * r * sin(a)), k, A(.35 * r * cos(a), -1, .3 * r * sin(a)), ('Water3', 'White', 'Water')[i % 3], 6 if i % 3 == 0 else 5)

@K.prop
def spring_towel(m):
    """Полотенце на голове: сложено вчетверо, красная кайма."""
    m.box((0, 0, .1), (1.15, .85, .2), 'White', bevel=.06); m.box((0, .02, .27), (1.05, .78, .18), 'White', bevel=.06)
    for s in (1, -1): m.box((s * .36, 0, .19), (.14, .9, .42), 'Red', bevel=.04)

@K.prop
def spring_orange(m):
    """Мандарин с листиком."""
    m.puff((0, 0, .42), (.5, .5, .42), lambda i, j, p, v: 'Orange' if v[2] > -.4 else 'Orange2', 11, low=-.95, n=6); m.cyl((0, 0, .8), (.04, 0, .98), .06, .05, 'Log3', 6); m.puff((.22, 0, .95), (.26, .13, .07), ['Leaf'], 7, low=-.9, n=3, rot=(0, -20, 0))

@K.prop(nodes={'Head': (0, -1.0, 1.9), 'EarL': (.48, -.72, 2.85), 'EarR': (-.48, -.72, 2.85), 'ArmL': (.75, -.9, .75), 'ArmR': (-.75, -.9, .75)})
def spring_capy(m):
    """Капибара сидит в воде: бочонок, тупая морда, глаза полузакрыты. Ноль под ней."""
    m.puff((0, .35, 1.1), (1.35, 1.65, 1.2), lambda i, j, p, v: 'Fur' if v[2] > -.3 else 'Fur2', 13, low=-.95, n=6, wob=.03); m.puff((0, -.62, 1.35), (.95, .8, .95), ['Fur3'], 10, low=-.95, n=5)
    # голова одним куском: брусок с тупой широкой мордой, губа светлее
    S = ((-.32, .006, .006, 2.5), (-.34, .5, .42, 2.5), (-.6, .74, .6, 2.48), (-1.3, .78, .64, 2.45), (-1.9, .7, .58, 2.38), (-2.35, .64, .53, 2.3), (-2.62, .56, .45, 2.27), (-2.72, .36, .3, 2.27), (-2.78, .006, .006, 2.27)); sg = lambda x: math.copysign(abs(x) ** .62, x)
    G = [[A(w * sg(cos(t)), y + .1 * sin(t) * (y < -2.2), z + h * sg(sin(t))) for t in (2 * pi * (j + .5) / 16 for j in range(16))] for y, w, h, z in S]
    n0 = len(m.t); m.net(G, lambda i, j, p, v: 'Fur3' if p[1] < -1.75 and p[2] < 2.36 + .12 * (p[1] < -2.3) else 'Fur', 'round', loop=True, bone='Head'); mid = A(0, -1.5, 2.42)
    for t in m.t[n0:]:
        q = t[1].mean(0) - mid; q[1] = q[1] if t[1][:, 1].max() < -2.55 or t[1][:, 1].min() > -.62 else 0
        if np.dot(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]), q) < 0: t[1] = t[1][[0, 2, 1]]
    m.puff((0, -2.6, 2.6), (.42, .2, .2), ['Nose'], 9, low=-.95, n=4, bone='Head')
    for s in (1, -1):
        m.ball((s * .17, -2.77, 2.6), .06, 'Dark', bone='Head'); m.puff((s * .74, -1.75, 2.2), (.12, .2, .15), ['Pink'], 7, low=-.95, n=3, bone='Head')
        E = 'EarL' if s > 0 else 'EarR'; m.puff((s * .5, -.72, 2.98), (.22, .15, .27), ['Fur2'], 8, low=-.95, n=4, bone=E); m.puff((s * .5, -.83, 2.98), (.12, .08, .17), ['Pink'], 7, low=-.95, n=3, bone=E)
        # полуприкрытый глаз: тёмная бусина, сверху тяжёлое веко с ровным краем. Другого лица у неё нет
        c = A(s * .62, -2.02, 2.7)
        m.puff(tuple(c), (.23, .24, .2), ['Dark'], 14, low=-.95, n=6, bone='Head'); m.ball(tuple(c + A(s * .1, -.2, -.05)), .04, 'White', bone='Head')
        m.puff(tuple(c + A(0, .01, 0)), (.29, .3, .23), ['Fur'], 14, low=.0, n=5, bone='Head'); m.puff(tuple(c + A(0, .01, 0)), (.3, .31, .035), ['Fur2'], 14, low=-.95, n=3, bone='Head')
        W = 'ArmL' if s > 0 else 'ArmR'; tube(m, [(s * .8, -.75, .95), (s * .95, -1.25, .55), (s * .8, -1.7, .55)], [.36, .32, .28], 'Fur2', 8, W); m.ball((s * .8, -1.68, .55), .35, 'Fur2', bone=W); m.puff((s * .85, .1, .2), (.5, .8, .3), ['Fur2'], 9, low=-.95, n=4)
    m.puff((0, -2.68, 2.2), (.46, .17, .4), ['Fur3'], 12, low=-.95, n=5, bone='Head')
    m.beam((-.21, -2.86, 2.12), (.21, -2.86, 2.12), .1, .055, 'Dark', bevel=.02, bone='Head') # рот: короткая ровная черта

@K.prop(nodes={'Pipe': (0, 0, 2.3)})
def spring_bamboo(m):
    """Бамбуковая качалка: наполнилась, клюнула, стукнула о камень. Носик к -Y."""
    for s in (1, -1): m.cyl((s * .55, 0, -.2), (s * .55, 0, 3.0), .16, .15, 'Bam2', 8); m.cyl((s * .55, 0, 1.4), (s * .55, 0, 1.5), .19, .19, 'Bam', 8)
    m.cyl((-.75, 0, 2.3), (.75, 0, 2.3), .1, .1, 'Log3', 6); m.stone((0, 1.6, .5), (.8, .7, .7), 'Stone', 4, 11, flat=-.6, top='Snow', topn=.8)
    for i, (a, b) in enumerate(((-2.2, -.8), (-.8, .6), (.6, 1.9))): m.cyl((0, a, 2.3), (0, b, 2.3), .36, .36, 'Bam', 10, bone='Pipe'); m.cyl((0, a - .06, 2.3), (0, a + .08, 2.3), .41, .41, 'Bam2', 10, bone='Pipe')
    m.cyl((0, 1.86, 2.3), (0, 1.98, 2.3), .4, .4, 'Bam2', 10, bone='Pipe'); m.cyl((0, -2.24, 2.3), (0, -2.2, 2.3), .26, .26, 'Dark', 9, bone='Pipe')
    tube(m, [(0, 2.6, -.2), (0, 2.5, 3.6), (0, 1.9, 4.3), (0, -.9, 3.7)], [.24, .22, .2, .18], 'Bam', 8); tube(m, [(0, -.9, 3.7), (0, -1.5, 3.4), (0, -1.75, 2.75)], [.14, .13, .1], 'Water3', 6); drift(m, (.9, .9, 0), (.8, .8, .5), 4); drift(m, (-1.0, .4, 0), (.7, .8, .45), 7)

if __name__ == '__main__': K.done()
