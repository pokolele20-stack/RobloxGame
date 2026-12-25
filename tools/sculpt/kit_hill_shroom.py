"""Горка мира 7 «светящийся лес». Силуэт: лестница великанских шляпок, каждая краем лежит на соседней, последняя раскрыта зонтом над пропастью.
Три главные вещи: зонт у обрыва, снизу горят пластинки, с края свисают капли света; под ним ножка-башня с дверцей, окнами и ступенями-трутовиками винтом; шляпки трёх красок смещены то влево, то вправо, под каждой своя ножка с юбкой.
_pit моховая поляна с перевёрнутой светящейся шляпкой, грибами и папоротником; _land шляпка, просевшая под весом, ножка сложилась гармошкой."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_parts import *

W = world('shroom'); K = W.K; h = hill('shroom'); L = h.up
VIO, PINK, BLUE = ('Vio', 'VioL', 'VioD'), ('Pink', 'PinkL', 'PinkD'), ('Blue', 'BlueL', 'BlueD')
PROF = ((.93, -.17), (.985, -.1), (1.0, .02), (.955, .22), (.82, .52), (.58, .82), (.3, .97), (0, 1))

def spot(m, p, n, r):
    """Пятно на шляпке: плоская пухлая лепёшка."""
    x = unit(np.cross(n, A(.3, 1, .2))); y = np.cross(n, x); R = lambda k, z: [p + (x * math.cos(TAU * j / 8) * 1.15 + y * math.sin(TAU * j / 8)) * r * k + n * z for j in range(8)]; sheet(m, [R(1, -.7), R(.92, .35), R(.55, .75)], 'Spot', lambda c: c - p + n * .3, 'round', loop=True); sheet(m, [R(.55, .75), [p + n * .8] * 8], 'Spot', lambda c: n, 'round', loop=True)

def frill(m, c, r0, r1, hh, n=10):
    """Юбка на ножке: сливочная, с цветной зубчатой каймой, изнанка тёмная."""
    R = lambda r, z, zz=0.0: [A(c[0] + r * math.cos(TAU * j / (2 * n)), c[1] + r * math.sin(TAU * j / (2 * n)), c[2] + z - zz * (j % 2)) for j in range(2 * n)]; o = lambda p: A(p[0] - c[0], p[1] - c[1], 1)
    sheet(m, [R(r0, 0), R(r0 + (r1 - r0) * .7, -hh * .5), R(r1, -hh * .82, hh * .3)], ['Stem', 'Pink'], o, 'skirt', loop=True); sheet(m, [R(r1, -hh * .82, hh * .3), R(r0 * .95, -hh * .42)], 'PinkD', lambda p: A(p[0] - c[0], p[1] - c[1], -9), 'skirt', loop=True)

def bigcap(m, road, s0, x0, rx, rs, top, H, tilt, cols, seed=1, n=30, hole=.24, sag=.2, over=5.0, lobe=.035, warts=9, glow='Glow', stem_at=None):
    """Шляпка под дорогой: купол прижат сверху плитами, у бортов поднимается над ними. top высота макушки до прижима, tilt наклон вдоль хода. Снизу гармошка светящихся пластинок."""
    r = np.random.default_rng(seed); e = 2 / 2.3; f = lambda v: math.copysign(abs(v) ** e, v); w = lambda a, k: 1 + lobe * k * math.cos(5 * a + seed) + lobe * .6 * k * math.sin(3 * a + 2 * seed)
    P = lambda k, z, a: A(x0 + rx * k * w(a, k) * f(math.cos(a)), -(s0 + rs * k * w(a, k) * f(math.sin(a))), top - H + H * z + tilt * rs * k * f(math.sin(a)))
    n0 = len(m.t); G = [[P(k, z, TAU * (j + .5 * (i % 2)) / n) for j in range(n)] for i, (k, z) in enumerate(PROF)]
    sheet(m, G, lambda i, j, p, v: cols[1] if i == 0 or i == 1 and v[2] < 0 and j % 2 else cols[2] if i < 3 else cols[1] if i > 4 or i == 4 and v[2] > .5 and (int((math.atan2(-(p[1] + s0) / rs, (p[0] - x0) / rx) / TAU + .5) * n * 1.999) % 4 < 2) else cols[0], lambda p: A((p[0] - x0) / rx, (p[1] + s0) / rs, .8), 'round', loop=True); press(m, road, n0, 1.5, EDGE, over, 9.0)
    N = 2 * n + 8; hx = (x0, s0) if stem_at is None else stem_at      # пластинки сходятся к ножке
    def g(k, z, j): a = TAU * j / N; p = P(1, 0, a); q = A(hx[0], -hx[1], top - H); u = q + (p - q) * k; return A(u[0], u[1], top - H + H * z + (p[2] - (top - H)) * k)
    sheet(m, [[g(.95, -.13, j) for j in range(N)], [g(.62, -.17 - sag + .07 * (j % 2), j) for j in range(N)], [g(hole, -.17 - sag * .6 + .05 * (j % 2), j) for j in range(N)]], lambda i, j, p, v: glow if j % 2 else cols[2], (0, 0, -1), 'gill', loop=True)
    if s0 + rs > h.up and road is h.road:      # перед обрывом пятна видны летящим и пассажиру
        for a, k, q in ((.5, .93, 3.4), (.31, .9, 2.6), (.66, .95, 2.4), (.8, .9, 3.6), (.2, .95, 2.0), (.57, .985, 1.8)): a *= math.pi; p = P(k, np.interp(k, [.82, .955, 1], [.52, .22, .02]), a); u = unit(A((p[0] - x0) / rx ** 1.2, (p[1] + s0) / rs ** 1.2, .55 / rs ** .2 * .55)); spot(m, p, u, q)
    for i in range(warts):      # бородавки только по бокам, где их видно
        a = (.1 + .8 * ((i * .618 + .17 * seed) % 1)) * math.pi * .5 * (1 if i % 2 else -1) * .9 + (math.pi if i % 4 > 1 else 0); k = r.uniform(.74, .93); p, d1, d2 = P(k, np.interp(k, [.58, .82, .955], [.82, .52, .22]), a), P(k + .02, np.interp(k + .02, [.58, .82, .955], [.82, .52, .22]), a), P(k, np.interp(k, [.58, .82, .955], [.82, .52, .22]), a + .03)
        nn = np.cross(d1 - p, d2 - p); nn = unit(nn if nn[2] > 0 else -nn); q = r.uniform(1.8, 3.8) * min(1, rs / 25)
        if abs(p[0]) > EDGE + q * .8 and p[2] + q * .4 < road(-p[1]) + over: spot(m, p, nn, q)

def leg(m, x, s, z0, z1, r, bend=(0, 0), skirt=.8, seed=1, n=6, sides=9):
    """Ножка: снизу толще, волокна, юбка под шляпкой."""
    a, b = A(x + bend[0], -s - bend[1], z0), A(x, -s, z1); P = [a, a + (b - a) * .35 + A(bend[0] * .25, bend[1] * -.25, 0), a + (b - a) * .7 - A(bend[0] * .1, 0, 0), b]
    W.stem(m, P, [r * 1.5, r * 1.12, r * .95, r * .9, r * .95, r * 1.12], n, sides); at = W.spline(P); c = at(skirt); frill(m, c, r * .93, r * 1.7, r * .8, 7)
    m.lathe([(r * 2.1, z0 - .5), (r * 1.85, z0 + r * .3), (r * 1.3, z0 + r * .62)], ['MossD', 'Moss'], (a[0], a[1], 0), sides=9, group='round', wob=.12, seed=seed)

@K.prop
def hill_shroom_up(m):
    m.lit = lambda v: .5; q = h.road
    C = ((16, 6, 45, 25, BLUE), (49, -8, 49, 27, PINK), (83, 8, 48, 27, VIO), (117, -7, 51, 28, BLUE), (149, 8, 49, 27, PINK))
    for i, (s, x, rx, rs, c) in enumerate(C):
        H = 17 if i else 12; bigcap(m, q, s, x, rx, rs, q(s) + 4.5, H, .1 if i == 0 else .46, c, i + 1, 22 if i else 18, stem_at=(x * 1.7, s + 3))
        if i: leg(m, x * 1.7, s + 3, -5, q(s) - 9, (0, 7.5, 8.5, 9.5, 9)[i], (3 if x > 0 else -3, -4), .72 if i > 1 else .5, i)
    # зонт у обрыва и ножка-башня
    bigcap(m, q, 180, 0, 60, 31, 95, 19, .06, VIO, 6, 34, .3, .3, 2.6, .03, 12, stem_at=(0, 177)); R = [27, 20.5, 17, 15.4, 15, 15.6, 18.5]; at = W.spline([(4, -174, -6), (2, -178, 22), (-1, -177, 50), (0, -177, 72)])
    W.rope(m, at, R, lambda i, j, p, v: 'Stem3' if v[2] < -.6 else 'Stem2' if j % 4 == 0 or i == 0 else 'Stem', 9, 16, group='stem', ends=(False, False)); frill(m, at(.84), 14.4, 23.5, 8.5, 13)
    for a, l in ((18, 24), (62, 20), (118, 21), (162, 25), (215, 20), (325, 20)):      # корни во мху
        d = A(math.cos(math.radians(a)), -math.sin(math.radians(a)), 0); o = A(4, -174, 0); W.rope(m, [o + d * 16 + A(0, 0, 13), o + d * 25 + A(0, 0, 4), o + d * (22 + l * .6) + A(0, 0, -.6), o + d * (24 + l) + A(0, 0, -5)], [7, 5, 3.6, 2], W.tone('Stem2', 'Stem', 'Stem3'), 5, 6)
    for i in range(12):      # ступени-трутовики винтом
        a = math.radians(-62 + 33 * i); t = .1 + .052 * i; c = at(t); rr = float(np.interp(t, np.linspace(0, 1, 7), R)); d = A(math.cos(a), -math.sin(a), 0); n0 = len(m.t); W.disc(m, (0, 0, 0), 9.2 - .28 * i, 2.8, ('Glow', 'Pink' if i % 3 else 'Vio', 'PinkL' if i % 3 else 'VioL'), 9, .55, (0, 0, 0)); m.turn(n0, (0, 0, 0), tuple(c + d * (rr + 1.6)))
    f = lambda t, a: (lambda c, rr, d: (tuple(c + d * (rr + .1)), tuple(d)))(at(t), float(np.interp(t, np.linspace(0, 1, 7), R)), A(math.sin(a), -math.cos(a), 0))
    for t, a, w, hh in ((.15, .12, 11, 17), (.5, -.62, 7, 10), (.56, .5, 6.4, 9), (.7, -.06, 5.4, 7.6), (.42, 1.9, 6, 9), (.6, -1.9, 6, 9)): p, d = f(t, a); W.window(m, p, d, w, hh, 'Wood', 'GlowWarm', 1.3)
    for i in range(18):      # капли света по краю зонта
        a = TAU * (i + .5) / 18; x, s = 53 * math.cos(a), 180 + 26.5 * math.sin(a)
        if i % 3 != 2 and s > 160: W.drop(m, (x, -s, 73.5), 5 + 9 * ((i * .618) % 1), 1.25 + .5 * (i % 2), 'Glow', 'Stem3')
    # грибы поменьше по бокам, у каждого свой рост
    for x, s, hh, r, H, c, lean in ((50, 62, 11, 10, 7, PINK, (0, 6)), (-50, 82, 20, 11, 8, VIO, (0, -4)), (50, 112, 27, 11, 9, BLUE, (4, 3)), (51, 142, 44, 9.5, 8, VIO, (0, 2)), (-50, 160, 40, 11, 8, BLUE, (3, -3)), (46, 172, 15, 9, 7, PINK, (-6, 6)), (-44, 190, 12, 8, 6, VIO, (-8, -10)), (33, 193, 9, 6.4, 5, BLUE, (-10, 6))):
        W.shroom(m, (x, -s, -3), hh + 3, r, H, (c[0], c[1], 'Stem'), lean, 8, 6, W.DOME if hh < 25 else W.BELL, 2, int(s), .3, 3, pleats=8)
    for x, s, a, b, c in ((42, 100, 15, 14, 5), (-44, 112, 14, 16, 5), (44, 184, 13, 11, 5), (-40, 176, 15, 12, 6), (38, 66, 12, 12, 4), (-42, 60, 12, 13, 4), (30, 150, 14, 14, 4)): m.puff((x, -s, -3.4), (a, b, c + 1.5), ('MossD', 'Moss', 'MossL'), 9, border=(1, 2), zig=.06, low=0, wob=.12, seed=int(s))
    trim(m, 0, (0, 0, -6), (0, 0, -1)); check(m, q, (0, L), 1.4, 'up')

@K.prop
def hill_shroom_pit(m):
    m.lit = lambda v: .5; r = np.random.default_rng(31); g = -2.4
    # мох островами, ближе к обрыву гуще
    for x, y, a, b, c in ((-23, 47, 24, 27, 8), (25, 28, 21, 24, 6), (-16, -4, 22, 20, 6.4), (22, -28, 22, 24, 5), (-24, -52, 19, 20, 4), (47, 58, 13, 15, 7), (-49, 10, 12, 16, 7), (50, -4, 11, 14, 6.4)): m.puff((x, y, g - .4), (a, b, c), ('MossD', 'Moss', 'MossL'), 12, border=(1, 3), zig=.05, low=0, n=4, wob=.17, seed=int(a + b + x + 60))
    # упавшая шляпка лежит вверх пластинками и светится, как чаша
    n0 = len(m.t); W.cap(m, (0, 0, 0), 19, 10, PINK, (0, 0, 0), W.DOME, 12, lobe=(5, .06), hole=.22, sag=.12, gill=('Glow', 'PinkD'), pleats=16, warts=0); W.stem(m, [(0, 0, -3), (1, 0, -7), (3, 1, -12)], [5.4, 4.6, 5], 3, 9, ends=(False, True)); m.turn(n0, (158, 12, 20), (20, 28, 9.4))
    for x, y, hh, q, H, c, l in ((-26, 52, 17, 11, 8, VIO, (6, -8)), (-34, 38, 10, 8, 6, BLUE, (0, -12)), (40, 2, 14, 10, 7, BLUE, (0, 8)), (-38, -14, 13, 9, 7, PINK, (4, -8)), (44, 50, 12, 8, 6, VIO, (0, 9))):
        W.shroom(m, (x, y, g), hh, q, H, (c[0], c[1], 'Stem'), l, 8, 6, W.DOME, 2, int(x + 50), .3, 3, pleats=8)
    for i in range(16):      # светящаяся мелочь россыпью, у земли к посадке ниже
        a = 2.4 * i; d = 6 + 7.6 * i ** .62; x, y = d * math.cos(a), 1.35 * d * math.sin(a) - 4; W.mini(m, (x * .95, y, g + 1), r.uniform(1.6, 4.2), r.uniform(2.0, 3.8), (PINK, BLUE, VIO)[i % 3][:2], (r.uniform(-12, 12), r.uniform(-12, 12)), 6, ('Glow', 'Glow', 'GlowPink')[i % 3])
    for x, y, w, l, u in ((-2, 34, 40, 17, 11), (0, 30, 280, 15, 11), (-32, -34, 60, 15, 9), (-34, -36, 190, 14, 9), (-29, -38, 310, 14, 10), (33, -46, 330, 13, 7)): W.frond(m, (x, y, g + 1), w, l, u, pairs=4)
    check(m, lambda s: 99, (-99, 99), name='pit')

@K.prop
def hill_shroom_land(m):
    m.lit = lambda v: .5; D = h.down; q = lambda s: h.ramp(s) if s > 0 else h.low - .02 * s
    bigcap(m, q, 17, 2, 53, 25, h.low + 1.5, 13, -.38, PINK, 4, 22, .3, .16, 2.0, .05, 7, stem_at=(0, 8)); bigcap(m, q, 36, -4, 46, 14, 4.4, 8, -.1, BLUE, 7, 16, .3, .1, 2.0, .05, 3)
    for i, (k, z) in enumerate(((1.16, -2.4), (1.0, .6), (1.13, 3.4))):      # ножка сложилась гармошкой под весом
        R = lambda rr, zz: [A(15 * rr * math.cos(TAU * j / 14) + 1.4 * (i - 1), -3 + 8 * rr * math.sin(TAU * j / 14), zz) for j in range(14)]; sheet(m, [R(k * .84, z - 1.8), R(k * 1.05, z - .2), R(k * 1.03, z + .9), R(k * .8, z + 2.2)], ['Stem3', 'Stem', 'Stem2'], lambda p: A(p[0], p[1] + 3, 0), 'round', loop=True)
    for x, s, hh, r, H, c, l in ((-41, -5, 7, 8, 6, VIO, (0, -10)), (44, -3, 9, 8.6, 6, BLUE, (0, 8)), (33, -8, 4.4, 5.4, 4, PINK, (-8, 8)), (50, 26, 7, 7, 5, VIO, (0, 8)), (-51, 24, 8, 7.4, 6, PINK, (0, -8))): W.shroom(m, (x, -s, -3), hh + 1, r, H, (c[0], c[1], 'Stem'), l, 7, 5, W.DOME, 2, int(s + 60), .3, 2, pleats=6)
    for x, s, a, b, c in ((-26, -4, 17, 9, 3.4), (22, -5, 18, 9, 3)): m.puff((x, -s, -3), (a, b, c), ('MossD', 'Moss', 'MossL'), 9, border=(1, 2), zig=.07, low=0, wob=.12, seed=int(a + x + 60))
    trim(m, 0, (0, 0, -6), (0, 0, -1)); check(m, h.ramp, (0, D), 1.4, 'land')
K.done()
