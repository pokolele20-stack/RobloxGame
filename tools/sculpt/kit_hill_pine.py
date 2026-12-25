"""Горки мира 2 «сосны».
Силуэт: ствол лесного исполина упал и лёг комлем вверх, в торце огромный круг годичных колец, от комля в стороны расходятся корни.
Три главные вещи: торец с кольцами шириной 80 studs; в сердцевине дупло с сотами, светящийся мёд стекает по срезу, рядом ползают пчёлы; на боках кора глубокими бороздами, лестницы грибов-полок, спиленные сучья и мох языками.
hill_pine_up подъём и обрыв; hill_pine_pit поляна под обрывом: берёзовый бурелом, пень, мухоморы, папоротник; hill_pine_land поваленное бревно поперёк дороги, на нём моховой накат."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_kit import *
from mathutils.bvhtree import BVHTree
W = world('pine'); K = W.K; h = hill('pine'); EDGE, LIP = 32.4, -120.0

def R(s): return 36.2 + .9 * math.sin(s * .11) + 4.0 * max(0, (s - 84) / 36) ** 1.6
def frame(s):
    """Середина ствола на расстоянии s и направление вверх поперёк него."""
    d = unit(A(0, -2, h.road(min(120, s + 1)) - h.road(max(0, s - 1)))) if 0 < s < 119 else A(0, -1, 0); u = A(0, d[2], -d[1]); r = R(s); return A(0, -s, h.road(s) - 1.4) - u * math.sqrt(r * r - EDGE * EDGE), u, r
ST = [-3, 6, 13, 19, 25, 31, 37, 43, 49, 55, 61, 67, 73, 79, 85, 91, 97, 103, 108, 113, 117, 119.6]; NA = 15
def skin(s, a, dr=0.0):
    """Точка коры: s вдоль ствола, a угол от верха (радианы, + это +X)."""
    c, u, r = frame(s); return c + (A(math.sin(a), 0, 0) + u * math.cos(a)) * (r + dr)
def edge(s): return math.asin(min(.99, EDGE / R(s)))

def bark(m, sg):
    r = np.random.default_rng(3 + sg); G, tone = [], {}
    for i, s in enumerate(ST):
        row = []
        for j in range(NA + 1):
            t = j / NA; a = edge(s) + (math.pi * 1.0 - edge(s)) * t; rib = j % 2; crack = ((i + 2 * j) % 5 == 0); dr = 0 if j == 0 else (1.5 if rib else -1.5) - (1.3 if crack and rib else 0) + r.uniform(-.35, .35); e = r.uniform(-1.6, 1.6) if 0 < i < len(ST) - 2 else 0
            p = skin(s + e, sg * a, dr); row.append(A(p[0], p[1], max(p[2], -6)))
        G.append(row)
    def col(i, j, c, n):
        up = n[2]; k = (i * 5 + j * 3) % 7
        if j < 2 + (i * 3 % 4 == 0): return 'Moss' if k % 3 else 'PineL'
        return 'BarkD' if up < -.45 or k == 0 else 'BarkL' if up > .3 and k in (2, 5) else 'Bark'
    n0 = len(m.t); m.net(G if sg > 0 else [g[::-1] for g in G], (lambda i, j, c, n: col(i, j, c, n)) if sg > 0 else (lambda i, j, c, n: col(i, NA - 1 - j, c, n)), 'hill')
    m.t[n0:] = [t for t in m.t[n0:] if t[1][:, 2].max() > -3 and abs(t[1][:, 0]).max() > 15]

def shelf(m, s, a, w, d, th=None, cols=('Cream', 'Cap', 'Cap')):
    """Гриб-полка на коре: полукруг, снизу светлый, сверху красный с кремовым кантом."""
    th = th or w * .3; p = skin(s, a, -1); sg = 1 if a > 0 else -1; n0 = len(m.t); S = 7; T = [TAU / 2 * i / (S - 1) - TAU / 4 for i in range(S)]; ring = lambda k, z: [A(d * k * math.cos(t), w * k * math.sin(t), z) for t in T]
    G = [[A(0, 0, -th * 1.3)] * S, ring(.8, -th * .45), ring(1.0, 0), ring(.97, th * .28), ring(.72, th * .75), [A(0, 0, th * 1.0)] * S]
    m.net([g[::-1] for g in G], lambda i, j, c, n: (cols[0], cols[0], 'Cream', cols[1], cols[2])[i], 'shelf')
    if sg < 0: m.turn(n0, (0, 0, 180))
    m.turn(n0, (0, sg * 5, 0), tuple(p))

def cut(m, a, b, r, yaw=0, twig=False, moss=True):
    """Спиленный сук: кора, на срезе кольца."""
    a, b = A(*a), A(*b); d = unit(b - a); f = lambda s: a + (b - a) * s; cord(m, f, lambda s: r * (1.3 - .35 * s), lambda s, c, n: 'Moss' if moss and n[2] > .6 else 'BarkD' if n[2] < -.4 else 'Bark', 2, 8, .1, .1, False, 'cut')
    for k, c, q in ((.96, 'Wood', 0), (.6, 'Wood2', .12), (.42, 'Wood', .2), (.16, 'Wood2', .3)): W.disc(m, b + d * q * .8, d, r * k, r * k * .92, .1, c, 8)

def bee(m, at, yaw, k=1.0, face=(0, -1, 0)):
    """Пчела сидит на поверхности с нормалью face."""
    n0 = len(m.t); m.lathe([(0, -1.5), (.8, -.9), (1.0, -.1), (.95, .5), (.7, 1.1), (0, 1.5)], ['Coal', 'Honey', 'Coal', 'Honey', 'Coal'], sides=7, group='round')
    for s in (1, -1): m.lock([(s * .3, -.6, .3), (s * 1.5, -1.5, 1.0), (s * 2.0, -1.8, -.6)], .75, .16, (0, -1, .3), ['Cream'], 'Body', 'wing', n=2, w0=.6, mirror=False); m.ball((s * .4, -.5, 1.15), .26, 'Cream')
    m.turn(n0, (0, yaw, 0), at, k)

def torec(m):
    c, u, r = frame(120); top = h.high - 1.7; heart = A(2, 0, 33); n = 28; rnd = np.random.default_rng(8); w = [1 + .018 * math.sin(3 * TAU * j / n + 1) + .02 * rnd.uniform(-1, 1) for j in range(n)]
    def ring(k, y, hole=False):      # k: доля радиуса, круги съезжают от середины ствола к сердцевине
        t = (1 - k) / .68; o = A(c[0], 0, c[2]) * (1 - min(1, t)) + heart * min(1, t); q = []
        for j in range(n): a = TAU * j / n; rr = r * k * w[j] + (0 if k > .4 else .9 * math.sin(5 * a)); z = o[2] + rr * math.cos(a); q.append(A(o[0] + rr * math.sin(a), LIP - y, max(-6, min(top - (.8 if hole else 0), z))))
        return q
    K_ = [(.97, -7, 'Bark'), (1.05, -1, 'Bark'), (1.045, 2.2, 'Bark'), (.985, 2.8, 'BarkD'), (.945, .9, 'Cream')]; k = .945
    for i, dw in enumerate((.085, .075, .08, .06, .07, .055, .06)): K_ += [(k - dw + .014, .9 + .5 * (i % 2) + .25 * i, 'Bark'), (k - dw, .75 + .25 * i, ('Wood', 'BarkL', 'Wood', 'Wood', 'BarkL', 'Wood', 'BarkL')[i])]; k -= dw
    K_ += [(k - .035, 3.8, 'BarkL'), (k - .06, 3.0, 'BarkD'), (k - .05, -8, 'BarkD')]
    G = [ring(q, y) for q, y, _ in K_]; m.net(G, lambda i, j, cc, nn: K_[i][2], 'rings', loop=True); b = G[-1]; o = sum(b) / n; [W.tri(m, 'BarkD', (o, b[j], b[(j + 1) % n]), (0, -1, 0), 'rings') for j in range(n)]
    face = lambda a, q: (lambda p: A(p[0], LIP - 2.4, p[2]))(A(c[0], 0, c[2]) * (1 - min(1, (1 - q) / .68)) + heart * min(1, (1 - q) / .68) + A(math.sin(a), 0, math.cos(a)) * r * q)
    for a, q0, q1, wd in ((1.0, .42, .9, 1.7), (2.25, .4, .72, 1.4), (-1.2, .42, .84, 1.6), (-2.6, .42, .93, 1.9), (3.0, .55, .9, 1.2), (.35, .4, .6, 1.0)):      # радиальные трещины
        p, q = face(a, q0), face(a + .06, q1); x = unit(np.cross(q - p, A(0, 1, 0))); mid = (p + q) / 2 + x * .9; [W.tri(m, 'BarkD', P, (0, -1, 0), 'mark') for P in ((p - x * wd, p + x * wd, mid + x * wd * .55), (p - x * wd, mid + x * wd * .55, mid - x * wd * .55), (mid - x * wd * .55, mid + x * wd * .55, q))]
    return heart, r * (k - .05), face

@K.prop
def hill_pine_up(m):
    m.lit = lambda v: .7 if v[1] < -119 else .3
    for sg in (1, -1): bark(m, sg)
    G = [[A(x, -s, h.road(s) - 3) for x in (-32, 0, 32)] for s in np.linspace(-3, 120, 16)]; m.net(G, 'Wood2', 'lid')
    heart, hr, face = torec(m)
    # соты в дупле
    for i in range(-3, 4):
        for j in range(-3, 4):
            x, z = 5.1 * (i + .5 * (j % 2)), 4.45 * j
            if math.hypot(x, z) > hr + 1: continue
            q = [(heart[0] + x + 2.8 * math.sin(TAU * e / 6), heart[2] + z + 2.8 * math.cos(TAU * e / 6)) for e in range(6)]; k = (i * 3 + j * 5) % 7; n0 = len(m.t); pane(m, q, 3.2, 'Glow' if k in (0, 2, 3) else 'Honey', 'Honey2', 'Honey', .75, y=-114.5 - (k % 3) * .7, swell=-1.0 if k in (1, 5) else .4)
    for x, l, w_, c in ((-9.6, 7, 1.5, 'Honey'), (-6.6, 19, 2.1, 'Glow'), (-3.4, 10, 1.7, 'Honey'), (.2, 26, 2.9, 'Glow'), (3.6, 13, 1.6, 'Honey'), (6.6, 21, 2.0, 'Glow'), (9.6, 8, 1.5, 'Honey'), (12, 14, 1.2, 'Honey')):      # мёд стекает по кольцам, на конце капля
        z = heart[2] - math.sqrt(max(4, hr * hr - x * x)) + 1.6; X = heart[0] + x; e = max(z - l, 1.4); m.pipe(W.spline([(X, -114.6, z + .6), (X, -122.4, z + .8), (X + .3, -124.2, z - 1.4), (X - .3, -123.5, (z + e) / 2), (X, -123.6, e)]), W.steps([w_ * 1.25, w_ * 1.3, w_ * 1.1, w_ * .5, w_ * .42]), [c], 'Body', 'honey', n=6, sides=6, squash=.75, tip=False); m.stone((X, -123.8, e), (w_ * .78, w_ * .7, w_ * 1.3), c, 3, 12, flat=-9, group='honey')
    m.puff((heart[0] + 1, -122.6, heart[2] - hr + 1.4), (10.5, 2.6, 2.0), ['Honey', 'Glow', 'Glow'], 11, border=(1, 2), low=-.6, n=3, wob=.1)
    for x, z, yaw, k in ((-15, 42, 40, 2.0), (18.5, 27, -110, 1.8), (15, 46, 150, 1.6), (-13, 20, -30, 1.7), (8, 9, 20, 1.5)): bee(m, (x, -124.8, z), yaw, k)
    # расщепы: волокна вырвало у нижнего края и сбоку
    rnd = np.random.default_rng(4)
    for i in range(11):
        a = 1.95 + 1.5 * i / 10 + rnd.uniform(-.05, .05); l = 5 + 8 * abs(math.sin(i * 1.9)); p = face(a, .97) + A(0, 2, 0); d = unit(A(math.sin(a) * .35, -1, .3 + math.cos(a) * .1)); q = p + d * l; m.lock([p, p + d * l * .5 + A(0, 0, .6), q], 1.9, 1.1, (0, 0, 1), [('Wood', 'BarkL', 'Wood2')[i % 3]], 'Body', 'chip', n=2, sides=4, w0=1, peak=.1, mirror=False)
    # корни от комля: сползают по стволу и расходятся по земле
    for sg in (1, -1):
        for i, (s, a0, x, y, r0) in enumerate(((106, 1.3, 61, -127, 7.6), (95, 1.42, 62, -98, 6.0), (84, 1.55, 59, -76, 5.2), (109, 1.95, 50, -135, 5.4))):
            if sg < 0: x, y, r0, a0 = x - 4 * (i % 2), y - 5 * ((i + 1) % 2) + 3, r0 * (.92 if i % 2 else 1.06), a0 + .08
            p, q = skin(s, sg * a0, -4), skin(s - 1, sg * (a0 + .28), 1.0); z1 = 9.5 - i; X1 = abs(q[0]) + 4.5; cord(m, W.spline([p, q, (sg * X1, (q[1] * .7 + y * .3), max(z1, q[2] * .42)), (sg * (X1 * .5 + x * .5), (q[1] * .3 + y * .7), 4.2), (sg * x * .985, y, .6), (sg * (x + 1), y - 3, -5)]), W.steps([r0 * 1.2, r0 * 1.3, r0 * 1.05, r0 * .72, r0 * .46, r0 * .3]), lambda t, c, n: 'Moss' if n[2] > .7 and t > .3 else 'BarkD' if n[2] < -.25 else 'BarkL' if n[2] > .45 else 'Bark', 8, 7, .16, .35, False, 'root')
    # грибы-полки лесенками
    for sg, L in ((1, ((38, 1.25, 4.2), (45, 1.36, 5.4), (53, 1.3, 7.2), (62, 1.42, 6), (70, 1.36, 8.2), (80, 1.5, 6.2), (57, 1.62, 4.6), (74, 1.75, 5))), (-1, ((48, 1.28, 5), (56, 1.4, 7.4), (65, 1.33, 5.6), (74, 1.48, 8.4), (83, 1.4, 5.4), (90, 1.55, 6.6), (68, 1.7, 5)))):
        for s, a, w_ in L: shelf(m, s, sg * a, w_, w_ * .95)
    # спиленные сучья
    for s, a, l, r_ in ((66, 1.13, 12, 4.4), (94, 1.35, 11, 5.2), (-58, 1.5, 12, 4.0), (-84, 1.18, 11, 4.8), (-100, 1.45, 9, 3.6)):
        sg = 1 if s > 0 else -1; s = abs(s); p = skin(s, sg * a, -3); d = unit(p + A(0, 0, 2) - frame(s)[0] + A(0, -10, -8 if a < 1.25 else 4)); q = p + d * (l + 3); cut(m, p, q, r_)
    # моховой валик вдоль бортика и языки вниз
    for sg in (1, -1):
        for i, (s, l, w_, z) in enumerate(((9, 7, 4, 2.4), (22, 8, 3.6, 3.4), (33, 5, 3, 1.8), (46, 9, 4.6, 5), (58, 5, 3.2, 2.2), (71, 9.5, 4.4, 4.6), (86, 6, 3.4, 2.6), (99, 7, 4, 3), (112, 8, 4.2, 2.6))):
            s += 4 * (sg < 0) - 2; k = (1, .74, 1.12)[(i + (sg > 0)) % 3]; m.puff((sg * (34.2 + w_ * .3), -s, h.road(s) - 1.2), (w_, l * k, z * k + 1), ['PineL', 'Moss', 'Moss' if i % 3 else 'PineL'], 8, border=(1, 2), low=-.2, n=3, wob=.22, seed=i + (sg > 0) * 7, rot=(math.degrees(math.atan2(-(h.road(s + 1) - h.road(s - 1)), 2)), 0, 0))
        for i, s in enumerate((14, 26, 39, 52, 60, 73, 90, 106)):
            a = edge(s); l = 6 + 7 * abs(math.sin(i * 1.3 + sg)); P = [skin(s, sg * (a + x / 37), .9) for x in (0, l * .5, l)]; m.lock(P, 3.4, 1.0, (sg, 0, .3), [('Moss', 'PineL')[i % 2]], 'Body', 'moss', n=3, sides=5, w0=.9, peak=.2, mirror=False)
    P = [tuple(q) for t in m.t for q in t[1]]; soil = BVHTree.FromPolygons(P, [(i, i + 1, i + 2) for i in range(0, len(P), 3)])      # грибы стоят на том, что под ними: на мху или коре
    for s, sg in ((66, 1), (84, -1)):      # фонари на сучьях: верёвка до самой коры
        p = skin(s, sg * (1.13 if sg > 0 else 1.18), 9) + A(sg * 1.5, -3, -9); up = [(soil.ray_cast(tuple(p + A(dx, dy, 2.8)), (0, 0, 1))[0], dx, dy) for dx, dy in ((0, 0), (-2 * sg, 0), (0, 3), (-2 * sg, 3), (0, -3), (-4 * sg, 0), (-4 * sg, 3), (0, 6))]; hit, dx, dy = next((u for u in up if u[0] and u[0][2] - p[2] < 14), (None, 0, 0))
        if hit: r = hit[2] - p[2]; W.lamp(m, tuple(p + A(dx, dy, r - 2.5 if r < 4 else 0)), 1.7, max(r, 2.5) + .3)
    for sg in (1, -1):
        for s, H, r_ in ((25.5, 4.0, 2.4), (29.5, 2.4, 1.6), (62, 4.2, 2.7), (76, 2.8, 2.0), (80, 4.4, 2.8)):
            s += 5 * (sg < 0); x = 36.4; z = min(soil.ray_cast((sg * (x + e), -s + f, 120), (0, 0, -1))[0][2] for e in (-.7, .7) for f in (-.7, .7)); W.shroom(m, (sg * x, -s, z - .3), min(H, h.road(s) + 6.6 - z), r_, (0, sg * 6), 7, 3, True)
    for sg in (1, -1):      # подлесок у земли
        for i, (x, s, r_) in enumerate(((44, 30, 6), (47, 46, 7), (50, 62, 8), (46, 75, 5), (43, 108, 6))): m.puff((sg * x, -s - 3 * sg, -2.4), (r_, r_ * 1.2, r_ * .8), ['PineD', 'PineL'], 8, border=(1,), low=0, n=2, wob=.14, seed=i + 5)
        for i, (x, s, H, r_) in enumerate(((48, 38, 5, 3.6), (54, 54, 7.5, 5))): W.shroom(m, (sg * x, -s, -2.6), H, r_, (0, sg * 6), 7, 3 + 2 * (i == 1), i != 1)
    for x, y, z, s_ in ((-14, -125, 0, 6), (15, -126, 0, 7), (25, -124, 0, 5), (-24, -125, 0, 5.4)): m.stone((x, y, -2), (s_ * 1.2, s_ * .8, s_ * .8), 'Rock', int(s_), 16, flat=-.3, top='Moss', topn=.45)
    back = lambda t: t[3] in ('pane', 'honey', 'mark') and unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]))[1] > (-.1 if t[3] == 'pane' else .3)
    m.t[:] = [t for t in m.t if not back(t)]      # спины сот и потёков закрыты деревом
    for t in m.t:
        P = t[1]
        for q in P:
            if abs(q[0]) < 31.2: q[2] = min(q[2], h.road(-q[1]) - 1.6)

def birch(m, a, b, r, seed=0):
    """Берёзовое бревно: белое, чёрные чёрточки, на концах кольца."""
    a, b = A(*a), A(*b); d = unit(b - a); n = 10; rnd = np.random.default_rng(seed); dark = {(int(rnd.integers(0, n)), int(rnd.integers(0, 9))) for _ in range(15)}; G = []; x = unit(np.cross(d, A(0, 0, 1))); u = np.cross(x, d)
    for i in range(n + 1): t = i / n + (.012 if i % 2 else -.012); k = r * (1.06 - .2 * t); c = a + (b - a) * t; G.append([c + (x * math.cos(q) + u * math.sin(q)) * k for q in (TAU * j / 9 for j in range(9))])
    m.net(G, lambda i, j, c, nn: 'Coal' if (i, j) in dark else 'Birch', 'birch', loop=True)
    for p, s, k in ((a, -1, 1.05), (b, 1, .86)): [W.disc(m, p + d * s * q, d * s, r * k * e, r * k * e * .93, .12, c, 9) for e, c, q in ((.99, 'Cream', -.05), (.62, 'Wood', .1), (.4, 'Cream', .2), (.18, 'Wood', .3))]

def stump(m, at, r, H, seed=1):
    """Пень: корни, кора ребром, срез с кольцами, сбоку расщеп."""
    n0 = len(m.t); m.turned([(r * 1.3, -3, .5), (r * 1.12, H * .3, .5), (r, H * .75, .45), (r * 1.02, H, .4), (r * .9, H + .3)], lambda i, j, c, n: 'Moss' if (j * 5 + i) % 9 == 0 else ('BarkD', 'Bark', 'Bark', 'BarkL')[i] if j % 2 else 'BarkD', 14)
    for k, c, q in ((.92, 'Cream', .3), (.72, 'Wood2', .45), (.62, 'Wood', .55), (.4, 'Wood2', .7), (.3, 'Wood', .8), (.1, 'Wood2', .9)): W.disc(m, (0, 0, H + q), (0, 0, 1), r * k, r * k * .96, .12, c, 14)
    for i in range(6): W.root(m, (0, 0, 0), 60 * i + 14 * math.sin(i * 3 + seed), r * (1.9 + .3 * math.sin(i * 2)), r * .3, H * .55, ('Bark', 'BarkD')[i % 2], -1)
    m.turn(n0, (0, 0, 40 * seed), at)

def fern(m, at, k=1.0, seed=0):
    for i in range(6): m.leaf(at, 60 * i + 17 * seed, (8.6, 7.4)[i % 2] * k, 1.7 * k, (1.15, .85)[i % 2], ('Lime', 'PineL', 'PineD'), .95, 2, .3)

@K.prop
def hill_pine_pit(m):
    # поляна под обрывом: берёза упала на пень, медовая лужа, мухоморы и папоротник; середина ниже краёв
    for i, (x, y, a, b, c) in enumerate(((-26, 30, 13, 11, 4.5), (22, 36, 14, 9, 3.6), (31, 4, 9, 14, 4), (-34, -4, 8, 13, 3.4), (-20, -36, 13, 9, 4), (24, -34, 12, 10, 4.6), (0, 6, 12, 9, 1.6))): m.puff((x, y, -2.6), (a, b, c), ['PineD', 'PineL', 'Moss'], 11, border=(1, 2), low=0, n=3, wob=.14, seed=i)
    stump(m, (17, 12, -2.4), 7.4, 7.0, 2); birch(m, (-30, -22, 1.2), (21, 13, 10.2), 3.0, 3); birch(m, (-4, -32, .4), (34, -12, .8), 2.6, 5)
    m.lock([(-6, -4.5, 5.6), (-9, -1, 10), (-8.5, 1.5, 14)], 1.0, 1.0, (0, 1, 0), ['Birch'], 'Body', 'birch', n=3, sides=6, w0=1, peak=.1, mirror=False)
    for x, y in ((-8.6, 1.6),): [m.leaf((x, y, 13), 72 * i, 4.6, 1.3, .9, ('Lime', 'PineL', 'Pine'), .6, 0) for i in range(5)]
    P = [(9.5 * math.cos(TAU * i / 12) * (1 + .22 * math.sin(3 * i)), 7.5 * math.sin(TAU * i / 12) * (1 + .2 * math.cos(2 * i)) + 42) for i in range(12)]; G = [[A(x * k, 42 + (y - 42) * k, z) for x, y in P] for k, z in ((1.06, -3), (1.0, -1.7), (.86, -1.4))]; m.net(G[::-1], ['Honey', 'Honey2'], 'honey', loop=True); [W.tri(m, 'Glow', (A(0, 42, -1.2), G[2][j], G[2][(j + 1) % 12]), (0, 0, 1), 'honey') for j in range(12)]      # лужа мёда под дуплом
    for x, y, H, r, t in ((-21, 18, 8.4, 6.2, (6, -8)), (-13.5, 23, 4.8, 3.6, (-8, 6)), (-28, 10, 4.4, 3.4, (4, -12)), (28, -24, 7, 5, (-6, 8)), (34, -18, 3.8, 2.8, (0, 12))): W.shroom(m, (x, y, -2.4), H, r, t, 8, 4, r < 4)
    for i, (x, y, k) in enumerate(((-30, 34, 1.1), (30, 27, 1.2), (-33, -28, 1.05), (8, -40, 1.0))): fern(m, (x, y, -1.6), k, i)
    for x, y, s in ((10, 27, 3.4), (-16, 3, 2.6), (36, 16, 3.6), (-8, -18, 3)): m.stone((x, y, -2), (s * 1.3, s, s), 'Rock', int(s * 3), 14, flat=-.2, top='Moss', topn=.5)

@K.prop
def hill_pine_land(m):
    # бревно поменьше поперёк дороги, дорога съезжает с него по моховому откосу
    r = np.random.default_rng(2); X = np.linspace(-42, 42, 17); G = []; na = 14
    for i, x in enumerate(X): q = 5.6 + .35 * math.sin(i * 1.3); G.append([A(x + r.uniform(-1, 1) * (0 < i < 16), 2.6 + (q + (.55 if j % 2 else -.55)) * math.cos(TAU * j / na), .9 + (q + (.55 if j % 2 else -.55)) * math.sin(TAU * j / na)) for j in range(na)])
    m.net([g[::-1] for g in G], lambda i, j, c, n: ('Moss', 'PineL')[(i * 3 + j) % 4 == 0] if n[2] > .55 and (i * 5) % 7 < 4 else 'BarkD' if n[2] < -.3 or (i * 5 + j * 3) % 8 == 0 else 'BarkL' if n[2] > .5 else 'Bark', 'log', loop=True)
    for s in (1, -1):
        for k, c, q in ((1.02, 'BarkD', -.2), (.9, 'Cream', .1), (.7, 'Wood2', .25), (.62, 'Cream', .35), (.4, 'Wood2', .5), (.32, 'Wood', .6), (.1, 'Wood2', .7)): W.disc(m, (s * (42 + q), 2.6, .9), (s, 0, 0), 5.6 * k, 5.6 * k * .96, .2, c, 11)
        P = [[A(s * x, -y, z) for x, z in ((30, h.ramp(y) - 3), (32.6, h.ramp(y) - .7), (35, h.ramp(y) + 1.4 + .5 * math.sin(y)), (39 + .1 * y, h.ramp(y) * .55 + .4), (44 - .1 * y, -4))] for y in (-1, 3, 7, 11, 15, 19, 22)]; m.net(P if s > 0 else [p[::-1] for p in P], lambda i, j, c, n: ('Moss', 'PineL', 'PineL', 'Pine')[j if s > 0 else 3 - j], 'bank', ends=None)
        W.shroom(m, (s * 37, -5, 4), 3.6, 2.8, (0, s * 10), 7, 4, True); W.shroom(m, (s * 40.5, -10, 0), 5, 3.4, (0, s * 8), 8, 4); 
        a = A(s * 36, 3, 5); cut(m, a, a + A(s * 3.5, 1.5, 9.5), 1.9); m.leaf(tuple(a + A(s * 2.6, 1, 6)), 90 - s * 50, 5, 1.4, .8, ('Lime', 'PineL', 'Pine'), .6, 0)
    L = [[A(x, -y, h.ramp(y) - 3) for x in (-31, 0, 31)] for y in np.linspace(-1, 22, 6)]; m.net(L, 'Moss', 'lid')
    for x, a, b in ((-24, 6, 4), (-9, 7, 5.4), (8, 5, 3.6), (22, 7.5, 5)): m.puff((x, 6.6, -2.4), (a, 5, b), ['PineD', 'PineL', 'Moss'], 10, border=(1, 2), low=0, n=3, wob=.14, seed=int(a))
    for i, (x, l) in enumerate(((-28, 5), (-17, 7), (-13, 4), (1, 6), (14, 7.5), (18, 4.5), (28, 6))): m.lock([(x, 5.2, 6.2), (x + .5, 8.8, 5.6 - l * .4), (x, 8.6, 6 - l)], 2.6, .9, (0, 1, .4), [('Moss', 'PineL')[i % 2]], 'Body', 'moss', n=3, sides=5, w0=.9, peak=.2, mirror=False)
    for t in m.t:
        for q in t[1]:
            if abs(q[0]) < 31.2: q[2] = min(q[2], (h.ramp(-q[1]) if q[1] < 0 else h.low) - 1.6)
K.done()
