"""Горка мира 8 «космос». Силуэт: пузатая игрушечная ракета-исследователь лежит на стартовой раме, хвост у земли, круглый нос над обрывом; сани едут ложбиной по её спине.
Три главные вещи: нос с великанским иллюминатором, за стеклом космонавт машет летящим; белые бока с окнами в золотых ободах, коралловые пояса и эмблема с планетой; хвост с дюзами и плавниками по обе стороны дороги, его видно с подъезда.
Въезд на ракету это ферма. _pit лунное дно: планета с кольцом, кратеры, обломки обшивки; _land надувной мат космонавтов: толстые камеры со швами."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_parts import *

W = world('space'); K = W.K; h = hill('space'); L = h.up; q = h.road
A0, B0 = lambda s: float(np.interp(s, [70, 86, 108, 135, 180], [37, 42, 46, 48, 48])), lambda s: float(np.interp(s, [70, 86, 108, 135, 160, 180], [15, 19.5, 27, 32.5, 34, 34]))
NOSE = 215.0

def sect(s):
    """Сечение корпуса: полуширина, полувысота, высота оси. От 178 до 215 корпус сходится в нос."""
    u = min(s, 178.0); a, b = A0(u), B0(u); z = q(u) + 2.4 - b * (1 - (31.4 / a) ** 2.2) ** (1 / 2.2); k = (max(0, 1 - ((s - 178) / (NOSE - 178)) ** 2.5)) ** (1 / 2.5) if s > 178 else 1.0; z -= 11 * (max(0, s - 188) / 27) ** 1.6; return a * k, b * k, z

def on(s, t, lift=0.0):
    """Точка корпуса и нормаль: s вдоль хода, t угол от правого бока (+X) вверх, в градусах."""
    f = lambda s, t: (lambda a, b, z, c, d: A(a * math.copysign(abs(c) ** (2 / 2.2), c), -s, z + b * math.copysign(abs(d) ** (2 / 2.2), d)))(*sect(s), math.cos(math.radians(t)), math.sin(math.radians(t)))
    p = f(s, t); n = np.cross(f(s, t + 1) - f(s, t - 1), f(s + .3, t) - f(s - .3, t)); n = unit(n if n @ A(p[0], 0, p[2] - sect(s)[2]) >= 0 else -n); return p + n * lift, n

def dial(m, p, n, prof, cols, sides=16, group='round', up=(0, 0, 1)):
    """Круглая деталь на поверхности: обод, дюза, люк. prof [(радиус, высота вдоль нормали)...], цвет на пояс."""
    n = unit(A(*n)); x = unit(np.cross(A(*up), n)); y = np.cross(n, x); p = A(*p); R = lambda r, z: [p + (x * math.cos(TAU * j / sides) + y * math.sin(TAU * j / sides)) * r + n * z for j in range(sides)]
    for (a, za), (b, zb), c in zip(prof, prof[1:], cols):
        mid = p + n * (za + zb) / 2; d = unit(A(zb - za, b - a)) if abs(zb - za) + abs(b - a) > 1e-6 else A(1, 0); sheet(m, [R(a, za), R(b, zb)], c, lambda c_: unit(c_ - mid) * d[0] - n * d[1], group, loop=True)

def belt(m, s, w, lift, col, a0=0, a1=360, n=30):
    """Пояс вокруг корпуса."""
    T = np.linspace(a0, a1, n); G = [[on(s + d, t, e)[0] for t in T] for d, e in ((-w / 2, -.3), (-w / 2 + .5, lift), (w / 2 - .5, lift), (w / 2, -.3))]; sheet(m, G, col, lambda c: A(c[0], 0, c[2] - sect(s)[2]), 'round')

def port(m, s, t, r, glass='Glow'):
    """Иллюминатор: золотой обод, светлое стекло, крест блика."""
    p, n = on(s, t); dial(m, p, n, [(r * 1.38, -.8), (r * 1.34, 1.0), (r * 1.12, 1.7), (r * .98, .6)], ['GoldD', 'Gold', 'GoldD'], 14); dial(m, p, n, [(r, .7), (0, 1.1)], [glass], 14, 'glass')
    x = unit(np.cross(A(0, 0, 1), n)); y = np.cross(n, x)      # косой блик на стекле
    for a, w in ((-.42, .2), (-.08, .09)): o = p + n * 1.35; sheet(m, [[o + x * r * (a - w - .5) + y * r * -.1, o + x * r * (a + w - .5) + y * r * -.22], [o + x * r * (a - w + .3) + y * r * .66, o + x * r * (a + w + .3) + y * r * .52]], 'Hull', n, 'shine')

def slab(m, P, t, n, col, edge, group='fin'):
    """Плавник: плоский контур P толщиной t вдоль n, края тоньше."""
    P = [A(*p) for p in P]; c = sum(P) / len(P); n = unit(A(*n)); a, b = [[c + (p - c) * .86 + n * t * g for p in P] for g in (.5, -.5)]
    sheet(m, [a, P, b], edge, lambda w: w - c, group, loop=True)
    for R, d in ((a, n), (b, -n)): sheet(m, [R, [c + d * t * .55] * len(P)], col, d, group, loop=True)

def truss(m, a, b, w, col='Gold', brace='Steel', k=3):
    """Ферма: два пояса и раскосы между точками a и b, w сдвиг второго пояса."""
    a, b, w = A(*a), A(*b), A(*w); [m.beam(p, r, 1.7, 1.7, col, up=(.3, 1, .2), bevel=0) for p, r in ((a, b), (a + w, b + w))]
    for i in range(k): p, r = a + (b - a) * i / k, a + (b - a) * (i + 1) / k; m.beam(p + (w if i % 2 else 0), r + (0 if i % 2 else w), 1.0, 1.0, brace, up=(.3, 1, .2), bevel=0)

def star_(m, p, n, r, col='Gold', k=.45):
    n = unit(A(*n)); x = unit(np.cross(A(0, 0, 1), n)); y = np.cross(n, x); R = [A(*p) + (x * math.sin(math.pi * i / 5) + y * math.cos(math.pi * i / 5)) * r * (1 if i % 2 == 0 else k) for i in range(10)]; sheet(m, [[v - n for v in R], [v + n * .8 for v in R]], 'GoldD', lambda c: c - A(*p), 'star', loop=True); sheet(m, [[v + n * .8 for v in R], [A(*p) + n * 1.8] * 10], col, n, 'star', loop=True)

def crew(m, at, yaw, k=1.0, wave=1, fine=False):
    """Космонавт-игрушка: круглый шлем, ранец, одна рука вверх."""
    n0 = len(m.t)
    if fine:      # крупный, за стеклом носа: гладкий шлем, золотой обод, блик на стекле
        orb(m, (0, 0, 5.6), (2.35, 2.1, 2.2), 'Hull', 5); dial(m, (0, -1.0, 5.6), (0, -1, 0), [(2.02, -.2), (1.98, .5), (1.66, .95)], ['GoldD', 'Gold'], 18); dial(m, (0, -1.0, 5.6), (0, -1, 0), [(1.68, .8), (1.2, 1.2), (0, 1.45)], ['Navy', 'Navy'], 18); [m.beam((-.9 + e, -2.36, 6.1), (-.3 + e, -2.36, 6.7), .28, .2, 'CryL', up=(0, 1, 0), bevel=0) for e in (0, .5)]
    else: m.ball((0, 0, 5.6), (2.3, 2.1, 2.1), 'Hull', group='round'); m.ball((0, -.75, 5.6), (1.75, 1.6, 1.45), 'Navy', group='round')
    m.box((0, 0, 2.6), (2.9, 2.2, 3.0), 'Hull', bevel=.5, taper=(.8, .85)); m.box((0, 1.5, 3.0), (2.3, 1.2, 2.6), 'Coral', bevel=0); m.box((0, -1.15, 2.8), (1.3, .3, .9), 'Cry', bevel=0)
    for s in (1, -1): m.box((s * .85, -.1, .6), (1.2, 1.5, 1.6), 'Hull2', bevel=0); m.beam((s * 1.3, 0, 3.6), (s * 2.9, -.3, 5.8 if s == wave else 2.0), .95, .95, 'Hull', bevel=0)
    m.turn(n0, (0, 0, yaw), at, k)

@K.prop
def hill_space_up(m):
    m.lit = lambda v: .5; r = np.random.default_rng(3)
    # корпус
    S = [70, 76, 84, 94, 104, 116, 128, 140, 152, 164, 176, 184, 191, 197, 202, 206, 209.5, 212.3, 214.2, NOSE]; n = 32; T = [360 * j / n for j in range(n)]
    def skin(i, j, p, v):
        s = -p[1]
        if s > 197 or s < 84: return 'Hull' if 205.5 < s < 211.5 else 'Coral'
        return 'Hull2' if v[2] < -.45 or (i * 5 + j * 3) % 11 == 0 else 'Hull'
    n0 = len(m.t); sheet(m, [[on(min(s, NOSE - .01), t)[0] for t in T] for s in S], skin, lambda c: A(c[0], -max(0, -c[1] - 178) * .6, c[2] - 60 if -c[1] > 178 else c[2] - sect(-c[1])[2]), 'round', loop=True)
    sheet(m, [[on(70, t)[0] for t in T], [A(0, -71, sect(70)[2])] * n], 'Steel', (0, 1, 0), 'hard', loop=True)
    for s, w, e, c in ((85.5, 3.2, .9, 'Gold'), (120, 7, .7, 'Coral'), (125, 2, .9, 'Gold'), (158, 2.2, .8, 'Steel'), (197, 3.4, 1.0, 'Gold')): belt(m, s, w, e, c)
    press(m, lambda s: q(s) - max(0, s - 199) * .9, n0, 1.5, EDGE, 6, 10)      # за краем дороги нос сразу уходит вниз
    for sg in (1, -1):      # коралловая черта вдоль борта и фары на носу
        U = np.linspace(87, 196, 12); V = [[on(s, 90 - sg * (90 - a), e)[0] for s in U] for a, e in ((-20, -.2), (-19, .5), (-13, .5), (-12, -.2))]; sheet(m, V, 'Coral', (sg, 0, 0), 'round'); p, nn = on(204, 90 - sg * 132); dial(m, p, nn, [(4.2, -1), (4, 1.6), (3, 1.9), (2.8, 1.2)], ['Steel', 'Gold', 'GoldD'], 12); dial(m, p, nn, [(2.9, 1.3), (0, 1.7)], ['GlowWarm'], 12, 'glass')
    for sg in (0, 1):      # окна по бокам, эмблема, люк, заклёпки
        t = lambda a: 180 - a if sg else a
        for s, a, w in ((98, 4, 3.4), (110, 10, 4.2), (134, 14, 4.6), (150, 15, 5.4), (185, 14, 4.4)): port(m, s, t(a), w)
        p, nn = on(170, t(6)); dial(m, p, nn, [(9.6, -1), (9.4, .7), (0, .9)], ['Navy', 'Navy'], 18, 'emb'); o = p + nn * .9; x = unit(np.cross(A(0, 0, 1), nn)); y = np.cross(nn, x)      # эмблема: планета с кольцом и звезда
        dial(m, o + x * -.8, nn, [(5, -.4), (4.4, 1.0), (0, 1.9)], ['Cry', 'CryL'], 12, 'emb'); E = lambda k, z: [o + x * (-.8) + (x * .94 + y * .34) * 8.2 * k * math.cos(TAU * j / 16) + (y * .94 - x * .34) * 2.5 * k * math.sin(TAU * j / 16) + nn * (z + (1.6 if math.sin(TAU * j / 16) < 0 else -1.0)) for j in range(16)]; sheet(m, [E(1.0, .5), E(.74, .5)], 'Gold', nn, 'emb', loop=True); star_(m, o + x * 5.6 + y * 5, nn, 2.0)
        p, nn = on(141, t(-22)); dial(m, p, nn, [(6, -.5), (5.6, .8), (4.6, .8), (4.2, .3), (0, .4)], ['Steel', 'Hull2', 'Steel', 'Coral'], 12, 'hatch')
    # нос: большой иллюминатор, внутри космонавт
    p, nn = A(0, -NOSE - .2, sect(NOSE)[2]), A(0, -1, 0); dial(m, p, nn, [(17.5, -4.6), (17.6, .9), (15.6, 3.0), (13.4, 2.4), (13.0, .5)], ['GoldD', 'Gold', 'Gold', 'GoldD'], 24); dial(m, p, nn, [(13.4, .6), (0, .7)], ['Glow'], 24, 'glass')
    n1 = len(m.t); crew(m, (0, 0, 0), 0, 3.0, 1, True); m.turn(n1, (0, 0, 0), (0, -NOSE - 1.6, p[2] - 18.4)); m.t[n1:] = cut(cut(m.t[n1:], (0, 0, p[2] - 10.6), (0, 0, -1))[0], (0, -NOSE - .7, 0), (0, 1, 0))[0]
    for a in range(12): v = TAU * (a + .5) / 12; m.ball((16.6 * math.cos(v), -NOSE - 2.6, p[2] + 16.6 * math.sin(v)), .75, 'Steel')
    for sg in (1, -1):
        # ускоритель с дюзой, хомуты
        a, b = A(sg * 48.5, -70, 15), A(sg * 50, -137, 47); d = unit(b - a); m.cyl(a, b, 9.6, 9.6, 'Hull', 14, group='round')
        for k, c, w in ((.04, 'Coral', 3), (.3, 'Gold', 1.6), (.62, 'Coral', 5), (.95, 'Gold', 1.6)): m.cyl(a + (b - a) * k, a + (b - a) * k + d * w, 10.3, 10.3, c, 14, group='round')
        dial(m, b, d, [(9.6, 0), (8.6, 5), (5.8, 9.6), (0, 12)], ['Coral', 'Coral', 'Coral'], 14, up=(1, 0, 0)); dial(m, a, -d, [(9.6, 0), (4.6, 1.0), (5.2, 3), (8.6, 10.5), (7.6, 10.5), (4.4, 4)], ['Hull2', 'Steel', 'Steel', 'Gold', 'Navy'], 14, up=(1, 0, 0)); dial(m, a, -d, [(5.4, 5.6), (0, 5.2)], ['GlowWarm'], 14, 'glass', up=(1, 0, 0))
        for s, z in ((92, 24), (128, 41)): m.beam((sg * 38, -s, z), (sg * 49, -s, z), 3, 3, 'Steel', bevel=0)
        # плавники: верхний крылом над дорогой, нижний до земли
        slab(m, [(sg * 36, -74, 24), (sg * 38, -116, 60), (sg * 45, -100, 58), (sg * 56, -72, 36.5), (sg * 55, -64, 30)], 3.4, (-.62 * sg, .3, 1), 'Coral', 'Gold'); slab(m, [(sg * 34, -78, 18), (sg * 40, -106, 26), (sg * 60, -84, 3), (sg * 62, -66, -4), (sg * 56, -64, -4)], 3.4, (.8 * sg, .2, 1), 'Coral', 'Gold')
    for x, z in ((-19, 11), (0, 7), (19, 11)): dial(m, (x, -70, z), (0, 1, -.12), [(5, -1), (5.6, 2), (9, 11), (8, 11), (4.6, 4)], ['Steel', 'Steel', 'Gold', 'Navy'], 14, up=(1, 0, 0)); dial(m, (x, -70, z), (0, 1, -.12), [(5.6, 5.4), (0, 5)], ['GlowWarm'], 14, 'glass', up=(1, 0, 0))
    # въезд: ферма от земли до хвоста
    P = np.arange(0, 85, 12.0)
    for sg in (1, -1):
        for a, b in zip(P, P[1:]):
            za, zb = q(a), q(b); m.beam((sg * 32.6, -a, za - 2.6), (sg * 32.6, -b, zb - 2.6), 3.2, 3.4, 'Coral' if int(a / 12) % 2 else 'Hull', bevel=0)
            if zb > 6: m.beam((sg * 32.6, -b, -4), (sg * 32.6, -b, zb - 3), 2.4, 2.4, 'Gold', up=(0, 1, 0), bevel=0)
            if zb > 9 and b < 73: m.beam((sg * 32.6, -a, -2 if int(a / 12) % 2 else za - 3), (sg * 32.6, -b, zb - 4 if int(a / 12) % 2 else -2), 1.4, 1.4, 'Steel', bevel=0)
    for s in P[2:-1]: m.beam((-32, -s, q(s) - 5), (32, -s, q(s) - 5), 2, 2, 'Steel', bevel=0)
    # стартовая рама: стол, башни с лапами, раскосы под носом
    R = lambda k, z: [A(x * k, -140 - y * k, z) for x, y in ((-58, -44), (-44, -58), (44, -58), (58, -44), (58, 52), (44, 64), (-44, 64), (-58, 52))]; sheet(m, [R(1.03, -5), R(1.03, -1.8), R(1.0, -.6)], ['Steel', 'Gold'], lambda c: A(c[0], c[1] + 140, .1), 'pad', loop=True); sheet(m, [R(1.0, -.6), R(.9, -.5)], lambda i, j, p, v: 'Navy' if j % 2 else 'Gold', (0, 0, 1), 'pad', loop=True); sheet(m, [R(.9, -.5), [A(0, -140, -.5)] * 8], 'Hull2', (0, 0, 1), 'pad', loop=True)
    for s in (124, 172):
        a, b, z = sect(s); zz = z - b * .62
        for sg in (1, -1):
            truss(m, (sg * 52, -s + 5, -1), (sg * 38.5, -s + 5, zz), (0, -10, 0), k=4 if s > 150 else 3); m.box((sg * 38, -s, zz + 1), (5, 15, 3.4), 'Coral', (0, -40 * sg, 0), bevel=.6); m.box((sg * 52, -s, .6), (9, 17, 2.6), 'Steel', bevel=.6)
        m.beam((-46, -s, zz * .5), (46, -s, zz * .5), 2, 2, 'Steel', bevel=0)
    for sg in (1, -1): m.beam((sg * 44, -129, zz * .3), (sg * 49, -167, 5), 1.5, 1.5, 'Steel', bevel=0); m.beam((sg * 28, -194, 1), (sg * 8, -190, 37), 2.6, 2.6, 'Gold', bevel=0); m.beam((sg * 28, -194, 1), (sg * 38, -172, zz), 1.6, 1.6, 'Steel', bevel=0); m.box((sg * 28, -194, .8), (8, 8, 3), 'Steel', bevel=.6)
    m.box((0, -190, 37.4), (24, 12, 3.6), 'Coral', bevel=.8)
    # шланги к баку, бочки, техники
    for pts, c in (([(-54, -150, 1), (-57, -146, 14), (-50, -142, 26), (-43, -140, 37)], 'Fire'), ([(-51, -158, 1), (-55, -156, 11), (-49, -153, 22), (-43.5, -150, 33)], 'Cry'), ([(54, -146, 1), (57, -148, 12), (52, -150, 24), (43, -151, 36)], 'Fire')): W.rope(m, pts, 1.5, c, 10, 6, group='round', ends=(False, False))
    for x, s, c in ((-53, 152, 'Coral'), (55, 143, 'Cry'), (47, 148, 'Gold')): m.lathe([(4, -1), (4, 5), (3.2, 6.4), (0, 7)], [c, 'Hull', 'Hull'], (x, -s, 0), sides=10, group='round')
    crew(m, (18, -199, -.4), 200, 1.25, 1); crew(m, (-47, -183, -.4), 60, 1.2, -1); crew(m, (47, -98, -2.4), -60, 1.2, 1)
    check(m, q, (0, L), 1.4, 'up')

def planet(m, at, R, rot):
    """Упавшая планета-игрушка: полосатый шар и кольцо."""
    W.ball(m, at, R, ('PinkL', 'PinkL', 'Pink', 'PinkL', 'Peach', 'Pink', 'PinkD', 'Pink', 'PinkD'), 16, 9, rot, group='round', zig=False); W.belt(m, at, (R * 1.32, R * 1.55, R * 1.62, R * 1.95), 1.0, rot, ('Cry', 'Hull', 'CryD'), 30)

@K.prop
def hill_space_pit(m):
    m.lit = lambda v: .5; PK = (*W.PK[:3], 'Glow'); r = np.random.default_rng(17); g = -2.4
    planet(m, (-24, 44, 11), 15, (24, -16, 0))
    # кратеры с пухлым валом: крупные к обрыву, мелкие к посадке
    for x, y, q, w in ((20, 40, 18, 15), (-7, -6, 19, 16), (33, -36, 13, 13), (-30, -48, 14, 13), (5, -66, 8, 10), (47, 8, 9, 11), (-49, 2, 9, 11)):
        n0 = len(m.t); e = 1 + .13 * r.uniform(-1, 1, w); R = lambda k, z: [A(x + q * k * e[j] * math.cos(TAU * j / w), y + q * k * e[j] * math.sin(TAU * j / w), g + z * q * e[j]) for j in range(w)]; f = r.uniform(0, 6); sheet(m, [R(1.55, -.03), R(1.2, .13), R(1.0, .25), R(.84, .2), R(.6, .03), R(0, .0)], lambda i, j, p, v: ('RockD', 'Rock', 'Dust' if math.sin(3.2 * j / w * TAU / 2 + f) > -.1 else 'RockL', 'RockD', 'Rock')[i], (0, 0, 1), 'round', loop=True)
    for x, y, a, b, c, s in ((-46, 60, 11, 9, 6, 3), (48, 54, 12, 10, 7, 5), (52, -22, 8, 9, 5, 7), (-52, -26, 9, 10, 6, 9), (18, 8, 6, 5, 3.4, 11), (-18, -26, 5, 5, 2.6, 13)): W.boulder(m, (x, y, g), (a, b, c), s, 15, flat=-.3, dust='Dust')
    for x, y, l, w, c, k in ((40, 56, 13, 2.6, W.CY, 0), (45, 50, 9, 2, PK, 1), (36, 62, 7, 1.7, PK, 2), (-51, -18, 10, 2.2, PK, 3), (-46, -24, 7, 1.8, W.CY, 4), (17, 11, 6, 1.5, W.CY, 5)): W.gem(m, (x, y, g + 1.4), (math.sin(k * 2.1) * .35, math.cos(k * 2.1) * .3, 1), l, w, c)
    # обломки обшивки: изогнутый лист с окном, половина пояса, солнечная батарея, тарелка антенны
    n0 = len(m.t); a = np.linspace(-.75, .75, 8); F = lambda R_, y: [A(R_ * math.sin(t), y, R_ * math.cos(t) - 18) for t in a]; Y = [-9, -3, 3, 8]; sheet(m, [F(18, y + 1.2 * (i % 2)) for i, y in enumerate(Y)], ['Hull', 'Coral', 'Hull'], (0, 0, 1), 'sheet'); sheet(m, [F(17, y + 1.2 * (i % 2)) for i, y in enumerate(Y)], 'Steel', (0, 0, -1), 'sheet')
    for y, k in ((Y[0], -1), (Y[-1] + 1.2, 1)): sheet(m, [F(18, y), F(17, y)], 'Steel', (0, k, 0), 'sheet')
    for i, k in ((0, -1), (-1, 1)): sheet(m, [[F(18, y + 1.2 * (j % 2))[i] for j, y in enumerate(Y)], [F(17, y + 1.2 * (j % 2))[i] for j, y in enumerate(Y)]], 'Steel', (k, 0, 0), 'sheet')
    dial(m, (0, 0, -.2), (0, 0, 1), [(5, -1), (4.8, .9), (3.8, .9), (3.6, .3)], ['GoldD', 'Gold', 'GoldD'], 12, up=(0, 1, 0)); dial(m, (0, 0, -.2), (0, 0, 1), [(3.7, .4), (0, .6)], ['Glow'], 12, 'glass', up=(0, 1, 0)); m.turn(n0, (-24, 30, 35), (8, 22, 5.5))
    n0 = len(m.t); m.box((0, 0, 0), (22, 11, .9), 'Steel', bevel=0)
    for i in range(4):
        for j in range(2): m.box((-8.1 + 5.4 * i, -2.6 + 5.2 * j, .5), (4.8, 4.6, .5), 'CryD' if (i + j) % 2 else 'Cry', bevel=0)
    m.beam((11, 0, 0), (17, 0, 0), 1.4, 1.4, 'Gold', bevel=0); m.turn(n0, (18, -14, -50), (26, -12, 2.4))
    n0 = len(m.t); m.lathe([(1.4, -2), (4.6, .4), (7.6, 3.4), (7.2, 3.6), (4, 1.4), (0, .6)], ['Hull2', 'Hull2', 'Gold', 'Hull', 'Hull'], sides=12, group='round'); m.beam((0, 0, .5), (0, 0, 5), .6, .6, 'Steel', up=(0, 1, 0), bevel=0); m.ball((0, 0, 5.4), .9, 'GlowWarm'); m.turn(n0, (34, 22, 0), (-33, 12, 2.2))
    crew(m, (-8, 12, g), 150, 1.3, 1)
    check(m, lambda s: 99, (-99, 99), name='pit')

@K.prop
def hill_space_land(m):
    m.lit = lambda v: .52; D = h.down; R = lambda s: h.ramp(s) if s > 0 else h.low; X = 31.3
    S = np.r_[-4, np.linspace(0, D, 11)]; sheet(m, [[A(x, -s, max(R(s) - 1.7, -2.2)) for s in S] for x in (-X, X)], 'Hull2', (0, 0, 1), 'top')
    def tube(P, r0, cols, seams, n=8, squash=1.0):
        """Надувная камера вдоль ломаной P: подушки между швами."""
        f = W.spline(P); G = []; C = []
        for i in range(seams):
            for u, k in ((0, .8), (.3, 1.04), (.7, 1.04)): G.append(((i + u) / seams, k)); C.append(cols[i % len(cols)])
        G.append((1.0, .8)); ring = []
        for t, k in G:
            c = f(t); d = unit(f(min(1, t + .01)) - f(max(0, t - .01))); x = unit(np.cross(d, A(0, 0, 1))); y = np.cross(x, d); rr = (r0(t) if callable(r0) else r0) * k; ring.append([c + (x * math.cos(TAU * j / n) + y * squash * math.sin(TAU * j / n)) * rr for j in range(n)])
        cen = np.array([np.mean(q, 0) for q in ring]); sheet(m, ring, lambda i, j, p, v: C[i], lambda p: p - cen[np.argmin(np.linalg.norm(cen - p, axis=1))], 'round', loop=True)
        for q, c, k in ((ring[0], cols[0], f(0) - f(.02)), (ring[-1], C[-1], f(1) - f(.98))): o = np.mean(q, 0) + unit(k) * 1.6; sheet(m, [q, [o] * n], c, k, 'round', loop=True)
    # борта: толстая камера по краю ската, под ней вторая
    for sg in (1, -1):
        tube([(sg * 37, 1 if s == 0 else -s, max(R(s) - 1.6, 1.6) + (.8 if s > 40 else 0)) for s in (0, 14, 30, 45, 57)], lambda t: 5.6 - 1.4 * t, ('Coral', 'Hull'), 6)
        tube([(sg * 40, 0, 6.0), (sg * 40.5, -12, 3.6), (sg * 40, -26, .2)], lambda t: 6.4 - 2.0 * t, ('Hull2', 'Hull'), 3)
        for s, z in ((8, 11), (24, 4)): m.beam((sg * 43, -s, z), (sg * 53, -s - 3, -2.2), .8, .8, 'Gold', bevel=0); m.box((sg * 53, -s - 3, -1.4), (3.6, 3.6, 3), 'Steel', bevel=.5)
    # лоб мата: четыре камеры поперёк, верхняя коралловая, на средней звёзды
    for z, y, rr, cols, k in ((R(0) - 5.6, 2.0, 4.6, ('Coral', 'Hull', 'Coral'), 7), (R(0) - 13, 3.4, 5.0, ('Hull', 'Hull2'), 6), (R(0) - 20.6, 4.6, 5.2, ('Coral', 'Coral', 'Hull'), 7)): tube([(-37, y, z), (0, y + .8, z), (37, y, z)], rr, cols, k, 8)
    for x in (-18.4, 6.2, 18.6): star_(m, (x, 8.6, R(0) - 13), (0, 1, 0), 3.4)
    dial(m, (30.6, 8.6, R(0) - 13), (0, 1, 0), [(3.2, -1), (3, 1), (1.8, 1.2), (1.6, 2.8), (0, 3)], ['Steel', 'Gold', 'Steel', 'Coral'], 10)      # клапан
    trim(m, 0, (0, 0, -6), (0, 0, -1)); check(m, h.ramp, (0, D), 1.4, 'land')
K.done()
