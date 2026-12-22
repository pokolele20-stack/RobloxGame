"""Ядовитый удильщик. Силуэт: распахнутая пасть-капкан в полтела, над ней дуга удочки с горящим грибом, сзади рваный веер хвоста.
Поза: завис в толще, пасть настежь, хвост поджат вверх для рывка.
Три главные черты: игольчатые зубы разной длины, гриб-фонарь на удочке, светящиеся язвы яда по бокам.
Палитра: глубинный петроль, фиолетовый и сиреневый низ, малиновая пасть, кислотно-зелёный свет."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -.2, 5.3); PU, PJ = -20, 24      # верх пасти задран, челюсть опущена
RU, RJ = rotm(PU, 0, 0), rotm(PJ, 0, 0); up_ = lambda *p: tuple(RU @ A(*p) + A(*HEAD)); jw_ = lambda *p: tuple(RJ @ A(*p) + A(*HEAD))
ROD = [up_(0, -.3, 2.4), (0, 2.4, 11.2), (0, -1.6, 15.2), (0, -6.8, 15.0), (0, -7.0, 12.1)]
B = {'Body': (None, (0, 2.6, 5.2), (0, .2, 5.2)), 'Head': ('Body', (0, .1, 5.6), up_(0, -3.6, 1)), 'Jaw': ('Body', (0, .2, 4.9), jw_(0, -4, 0)), 'Tail1': ('Body', (0, 3.0, 5.0), (0, 5.0, 5.5)), 'Tail2': ('Tail1', (0, 5.0, 5.5), (0, 6.6, 6.8)), 'TailFan': ('Tail2', (0, 6.6, 6.8), (0, 8.6, 8.6)),
 'Rod1': ('Head', ROD[0], (0, -.6, 10.4)), 'Rod2': ('Rod1', (0, -.6, 10.4), (0, -5.6, 10)), 'FinAL1': ('Body', (1.9, 1.3, 4.3), (4.4, 3.0, 4.6)), 'FinB': ('Body', (0, 1.6, 7.2), (0, 3.6, 8.8)), 'FinC': ('Tail1', (0, 4.0, 4.3), (0, 5.4, 2.6))}
m = Model('toxic_angler', dict(Main='#22707a', Deep='#15424f', Dark='#07131b', Vio='#5f31a8', Vio2='#a052dc', Belly='#d6a4ff', Gum='#e5447e', Throat='#5a123f', Tooth='#f6ffd9', FinT='#ff86c0', Stem='#f0e2c8', CapD='#4f8f1e', Glow='#b2ff2c', GlowEye='#ffd42e', GlowSpot='#f4ffb0'), B, gait='fly')

# ---------- обшивка кольцами: у каждого треугольника свой цвет ----------
def skin(R, col, W, group, caps=('Throat', 'Throat')):
    tr = []; n = len(R[0])
    for i in range(len(R) - 1):
        for j in range(n):
            k = (j + 1) % n; a, b_, c, d = R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]; jj = min(j, n - 1 - j); L = j < n / 2
            for q, (p, w) in enumerate((((a, b_, c), (i, i, i + 1)), ((a, c, d), (i, i + 1, i + 1))) if (i + jj) % 2 == (0 if L else 1) else (((a, b_, d), (i, i, i + 1)), ((b_, c, d), (i, i + 1, i + 1)))): tr.append((col(i, jj, sum(1 for x in w if x == i + 1) - 1), p, w))
    for i, e, f in ((0, caps[0], 1), (len(R) - 1, caps[1], 0)):
        if e: c = sum(R[i]) / n; tr += [(e, (c, R[i][(j + 1) % n], R[i][j]) if f else (c, R[i][j], R[i][(j + 1) % n]), (i, i, i)) for j in range(n)]
    vol = sum(np.dot(p[0], np.cross(p[1], p[2])) for _, p, _ in tr)
    for c, p, w in tr:
        q, ws = np.array(p), [W[k] for k in w]
        if vol < 0: q, ws = q[[0, 2, 1]], [ws[0], ws[2], ws[1]]
        m.t.append([c, q, ws, group])
def full(h, f, rot):      # полуконтур (x, z) от макушки к низу -> кольцо на месте
    P = [A(x, -f, z) for x, z in h]; P = P + [p * A(-1, 1, 1) for p in reversed(P) if p[0] > 1e-6]; return [rot @ p + A(*HEAD) for p in P]
# верх пасти: темя, лоб, скула, губа, десна, нёбо
UP = [(-1.3, [(0, 2.25), (.95, 2.05), (1.8, 1.3), (2.15, .3), (1.9, -.3), (1.2, -.1), (0, .1)]), (-.2, [(0, 3.15), (1.2, 2.85), (2.25, 1.7), (2.65, .35), (2.35, -.1), (1.5, .7), (0, 1.1)]), (1.0, [(0, 3.2), (1.25, 2.9), (2.3, 1.7), (2.7, .3), (2.4, -.1), (1.55, .8), (0, 1.25)]),
      (2.1, [(0, 2.6), (1.1, 2.35), (2.0, 1.35), (2.4, .2), (2.1, -.15), (1.35, .55), (0, .95)]), (3.0, [(0, 1.65), (.85, 1.45), (1.5, .85), (1.8, .12), (1.5, -.15), (.95, .25), (0, .5)]), (3.7, [(0, .85), (.5, .78), (.9, .45), (1.05, .1), (.85, -.12), (.5, .05), (0, .15)])]
skin([full(h, f, RU) for f, h in UP], lambda i, j, q: ('Deep' if j + .5 * q + .5 * (i % 2) < 1.2 else 'Main') if j < 3 else 'Gum' if j == 3 else 'Throat' if j == 5 else 'Gum', [{'Body': .5, 'Head': .5}] + [{'Head': 1.0}] * 5, 'head', caps=(None, 'Main'))
# челюсть-ковш: дно, десна, губа, бок, подбородок
JW = [(-1.3, [(0, -.9), (1.2, -.7), (1.9, -.1), (2.15, -.35), (2.05, -1.4), (1.2, -2.3), (0, -2.6)]), (-.2, [(0, -1.3), (1.4, -1.0), (2.35, .0), (2.7, -.25), (2.55, -1.4), (1.5, -2.3), (0, -2.6)]), (1.1, [(0, -1.4), (1.5, -1.1), (2.5, .05), (2.9, -.15), (2.65, -1.3), (1.55, -2.15), (0, -2.45)]), (2.4, [(0, -1.2), (1.35, -.95), (2.3, .2), (2.7, .05), (2.4, -1.05), (1.35, -1.8), (0, -2.05)]),
      (3.6, [(0, -.8), (.95, -.6), (1.7, .4), (2.05, .3), (1.75, -.65), (.95, -1.3), (0, -1.5)]), (4.7, [(0, .0), (.55, .15), (1.0, .95), (1.3, .95), (1.15, .0), (.6, -.75), (0, -1.0)]), (5.3, [(0, .7), (.3, .8), (.5, 1.25), (.66, 1.3), (.6, .5), (.32, -.05), (0, -.2)])]
skin([full(h, f, RJ) for f, h in JW], lambda i, j, q: 'Throat' if j == 0 else 'Gum' if j < 3 else ('Main' if j + .5 * q + .5 * (i % 2) < 4.2 else 'Vio' if j + .5 * q + .5 * (i % 2) < 5.2 else 'Vio2'), [{'Body': .5, 'Jaw': .5}] + [{'Jaw': 1.0}] * 6, 'jaw', caps=(None, 'Main'))
# туловище к хвосту
SP = [(-.5, 5.35, 1.9, 1.9, 2.0), (.5, 5.4, 2.4, 2.45, 2.5), (1.6, 5.3, 2.25, 2.3, 2.45), (2.7, 5.15, 1.75, 1.8, 1.9), (3.8, 5.2, 1.2, 1.35, 1.25), (4.9, 5.6, .8, 1.0, .85), (5.9, 6.2, .52, .78, .65), (6.8, 7.0, .3, .7, .6)]
SA = (0, 32, 62, 92, 122, 152, 180); BR, BW = [], []
def wb(y): t1 = max(0, min(1, (y - 2.2) / 1.6)); t2 = max(0, min(1, (y - 4.4) / 1.4)); w = {'Body': 1 - t1, 'Tail1': t1 * (1 - t2), 'Tail2': t2}; return {k: v for k, v in w.items() if v > .02}
for i, (y, z, w, t, b_) in enumerate(SP):
    p, q = SP[max(0, i - 1)], SP[min(len(SP) - 1, i + 1)]; d = unit(A(0, q[0] - p[0], q[1] - p[1])); u = np.cross(A(1, 0, 0), d); P = [A(0, y, z) + A(1, 0, 0) * w * math.sin(math.radians(a)) + u * (t if a < 91 else b_) * math.cos(math.radians(a)) for a in SA]; BR.append(P + [v * A(-1, 1, 1) for v in P[-2:0:-1]]); BW.append(wb(y))
skin(BR, lambda i, j, q: (lambda k: 'Deep' if k < (2.4 if i in (2, 4, 6) else 1.3) else 'Main' if k < 3.2 else 'Vio' if k < 4.2 else 'Vio2' if k < 5.3 else 'Belly')(j + .5 * q + .5 * (i % 2)), BW, 'body', caps=('Throat', 'Deep'))
def onsurf(R, i, a, h=0.0):
    """Точка и нормаль на обшивке: i дробный номер кольца, a дробный номер ребра от макушки."""
    def g(i, a): k, l = max(0, min(int(i), len(R) - 2)), min(int(a), len(R[0]) // 2 - 1); s, t = i - k, a - l; return (R[k][l] * (1 - t) + R[k][l + 1] * t) * (1 - s) + (R[k + 1][l] * (1 - t) + R[k + 1][l + 1] * t) * s
    o, C = g(i, a), sum(R[min(int(i), len(R) - 1)]) / len(R[0]); n = unit(np.cross(g(i, a + .2) - g(i, a - .2 if a >= .2 else a), g(i + .2, a) - g(i - .2, a))); n = n if n @ (o - C) > 0 else -n; n = n if a > .01 else unit(n * A(0, 1, 1)); return o + n * h, n
HR, KR = [full(h, f, RU) for f, h in UP], [full(h, f, RJ) for f, h in JW]
def disk(o, n, k, s=6, ph=0.0): x = unit(np.cross(A(0, .2, 1), n)); y = np.cross(n, x); return [o + (x * math.cos(2 * math.pi * (e + ph) / s) + y * math.sin(2 * math.pi * (e + ph) / s)) * k for e in range(s)]
def sore(o, n, k, w, ring='Vio2'):      # язва: кратер с горящим ядром
    m.loft([disk(o - n * .1, n, k), disk(o + n * .22 * k, n, k * .72)], [ring], [w] * 2, 'sore'); m.loft([disk(o + n * .1 * k, n, k * .56, 5, .5), [o + n * .55 * k]], ['Glow'], [w] * 2, 'sore')
for i, a, k in ((1.5, 2.4, .42), (2.35, 1.75, .3), (2.5, 3.0, .34), (3.35, 2.3, .28), (4.2, 2.6, .22), (5.1, 2.2, .16)): o, n = onsurf(BR, i, a); sore(o, n, k, wb(o[1]))
for i, a, k in ((.75, 2.35, .4), (1.5, 1.45, .3), (4.1, 2.0, .22), (.9, 1.5, .24)): sore(*onsurf(HR, i, a), k, {'Head': 1.0})
for i, a, k in ((1.6, 4.45, .34), (2.5, 4.3, .28), (3.4, 4.5, .24), (.7, 4.4, .28)): sore(*onsurf(KR, i, a), k, {'Jaw': 1.0}, 'FinT')
def wart(R, i, a, k, c, w): o, n = onsurf(R, i, a); m.loft([disk(o - n * .1, n, k, 5), disk(o + n * k * .55, n, k * .55, 5, .3)], [c], [w] * 2, 'wart')
for i, a, k, c in ((1.0, .55, .26, 'Vio'), (1.9, .6, .2, 'Vio'), (2.0, 2.65, .17, 'Vio2'), (4.2, 1.5, .16, 'Vio'), (.3, .8, .3, 'Vio'), (1.25, 2.75, .2, 'Vio2'), (3.7, .8, .15, 'Vio')): wart(HR, i, a, k, c, {'Head': 1.0})
for i, a, k in ((1.9, 1.2, .26), (2.8, 1.1, .2), (3.7, 1.35, .17), (3.0, 2.4, .16), (4.6, 1.4, .13)): o, n = onsurf(BR, i, a); wart(BR, i, a, k, 'Vio', wb(o[1]))
# жаберные щели: три наплывающие крышки, под ними горит яд
for q, i in enumerate((1.95, 1.5, 1.05)):
    Q = [onsurf(BR, i + .3 * math.sin(math.pi * t), 1.35 + 2.3 * t, .1) for t in np.linspace(0, 1, 4)]; n = Q[1][1]; P = [o for o, _ in Q]; m.lock([tuple(x) for x in P], .3, .13, tuple(n), ['Main', 'Vio'], 'Body', 'gill', n=5, sides=4, w0=.4, peak=.5, border=[.55], zig=.08); m.lock([tuple(x + A(.02, .3, 0)) for x in P], .1, .16, tuple(n), ['Glow'], 'Body', 'gill', n=4, sides=3, w0=.4, peak=.5)
# шипы: линия челюсти, подбородок, хребет
for f, i, a, l, k in ((0, .6, 3.95, 1.0, .3), (0, 1.5, 3.95, 1.25, .32), (0, 2.5, 3.95, 1.1, .29), (0, 3.4, 3.95, .85, .24), (0, 4.3, 4.0, .7, .2)):
    o, n = onsurf(KR, i, a); d = unit(n + A(.1, .75, -.25)); m.lock([o - d * .2, o + d * l * .5, o + d * l + A(0, .3 * l, .1)], k, k * .6, tuple(np.cross(d, A(0, 0, 1))), ['Deep', 'Vio2'], 'Jaw', 'jaw', n=3, sides=5, w0=1, peak=.05, border=[.55])
m.lock([jw_(0, -5.1, -.1), jw_(0, -5.9, -.1), jw_(0, -6.1, .9)], .3, .26, tuple(RJ @ A(0, 1, 0)), ['Deep', 'Vio2'], 'Jaw', 'jaw', n=3, sides=5, w0=1, peak=.05, border=[.5], mirror=False)
for y, l in ((1.0, 1.0), (4.6, .8), (5.4, .6)):
    i = np.interp(y, [p[0] for p in SP], range(len(SP))); o, n = onsurf(BR, i, 0); d = unit(n + A(0, .7, 0)); m.lock([o - d * .2, o + d * l * .5, o + d * l + A(0, .3 * l, 0)], .22 * l + .06, .2 * l, (1, 0, 0), ['Deep', 'Vio2'], wb(y), 'jaw', n=3, sides=5, w0=1, peak=.05, border=[.5], mirror=False)
# знак на лбу: три капли яда
o, n = onsurf(HR, 3.35, 0); x_ = A(1, 0, 0); y_ = unit(np.cross(n, x_)); y_ = y_ if y_[2] > 0 else -y_
for a in (90, 215, 325):
    v = x_ * math.cos(math.radians(a)) + y_ * math.sin(math.radians(a)); w = np.cross(n, v); q = [o + v * r + w * t - n * .08 for r, t in ((.1, 0), (.42, .2), (.62, .14), (.72, 0), (.62, -.14), (.42, -.2))]; m.loft([q, [o + v * .5 + n * .16]], ['Glow'], [{'Head': 1.0}] * 2, 'mark', mirror=False)
# ---------- глаза, брови, ноздри ----------
hp = lambda p: RU @ A(*p) + A(*HEAD)
E, V = (1.9, -2.05, 1.22), (.52, -.8, .3)
for c, q in (('Dark', [(-.62, -.42), (-.55, .1), (.4, .55), (.78, .42), (.5, -.2), (0, -.48)]), ('GlowEye', [(-.42, -.26), (-.36, .1), (.36, .38), (.54, .28), (.32, -.14), (0, -.32)]), ('Dark', [(.0, -.28), (-.06, .06), (.08, .28), (.16, -.02)])): m.decal(c, hp(E), RU @ A(*V), [(x * 1.2, y * 1.2) for x, y in q], 'head', depth=1.4)
h_ = lambda *P: [tuple(hp(p)) for p in P]
m.lock(h_((.4, -3.15, 1.4), (1.35, -2.85, 1.95), (2.45, -1.7, 2.2), (3.0, .1, 3.2)), .42, .24, tuple(RU @ A(.4, -.4, .85)), ['Deep', 'Vio2'], 'Head', 'brow', n=6, sides=5, w0=.35, peak=.45, border=[.7], zig=.08)
for x, y, z, l, k in ((1.15, -.9, 2.85, 1.2, .3), (1.95, -.1, 2.1, 1.3, .3), (2.5, .6, .9, 1.0, .26), (.0, -1.3, 3.0, .9, .26), (.0, -2.1, 2.5, .7, .22)): p = A(x, y, z); d = unit(A(x * .35, .75, .75)); m.lock(h_(p - d * .15, p + d * l * .5, p + d * l + A(0, .35 * l, 0)), k, k * .7, tuple(RU @ A(.3, -.6, .6)), ['Deep', 'FinT'], 'Head', 'brow', n=3, sides=5, w0=1, peak=.05, border=[.62], mirror=x > 0)
o, n = onsurf(HR, 4.25, 1.15); m.decal('Dark', o, n, [(-.24, -.1), (-.1, .12), (.26, .16), (.12, -.08)], 'head', depth=.6); q = unit(np.cross(n, A(0, 1, .6))); m.lock([o - q * .32 + A(0, 0, .12), o + n * .16 + A(0, 0, .22), o + q * .34 + A(0, 0, .16)], .11, .1, tuple(n), ['Vio'], 'Head', 'brow', n=3, sides=4)      # ноздри с валиком
# ---------- зубы-иглы ----------
def tooth(p, d, l, k, bn): x = unit(np.cross(d, A(1, .3, 0))); m.lock([p - d * .1, p + d * l * .5, p + d * l + A(-.08 * np.sign(p[0]), .16 * l, 0)], k, k, tuple(x), ['Tooth'], bn, 'teeth', n=3, sides=4, w0=1, peak=.02, mirror=p[0] > .05)
def lip(T, f, e): i = max(1, sum(1 for t in T if t[0] < f)); a, b_ = T[i - 1], T[i]; k = (f - a[0]) / (b_[0] - a[0]); return A(a[1][e][0] * (1 - k) + b_[1][e][0] * k, -f, a[1][e][1] * (1 - k) + b_[1][e][1] * k)
for f, l, k in ((.3, .7, .12), (1.0, 1.25, .16), (1.7, .75, .13), (2.35, 1.6, .18), (2.95, .85, .14), (3.4, 1.35, .17)): q = lip(UP, f, 4) + A(.08, 0, .05); tooth(RU @ q + A(*HEAD), RU @ unit(A(-.1, .06, -1)), l, k, 'Head')
tooth(hp((.32, -3.62, -.02)), RU @ unit(A(0, .1, -1)), 1.0, .14, 'Head')
for f, l, k in ((.6, .8, .13), (1.35, 1.35, .17), (2.0, .8, .13), (2.7, 1.9, .2), (3.35, 1.0, .15), (4.0, 2.2, .22), (4.6, 1.1, .15)): q = lip(JW, f, 2) + A(-.04, 0, .02); tooth(RJ @ q + A(*HEAD), RJ @ unit(A(-.08, .12, 1)), l, k, 'Jaw')
tooth(np.array(jw_(.26, -5.1, 1.0)), RJ @ unit(A(0, .15, 1)), 1.4, .15, 'Jaw')
# язык и усы-бородки с каплями
m.lock([jw_(0, .4, -1.0), jw_(0, -1.6, -.5), jw_(0, -3.0, -.5), jw_(0, -3.7, .5)], .62, .24, tuple(RJ @ A(0, 0, 1)), ['Gum', 'FinT'], 'Jaw', 'jaw', n=5, sides=6, w0=.9, peak=.3, border=[.6], zig=.1, mirror=False)
for x, f, l in ((0, 4.3, 2.2), (.75, 3.5, 1.6), (1.35, 2.4, 1.1)):
    z = -np.interp(f, (2.4, 3.6, 4.6), (1.75, 1.2, .6)) + .1; p = np.array(jw_(x, -f, z)); m.lock([p, p + A(x * .15, -.35, -l * .5), p + A(x * .2, .15, -l * .8), p + A(x * .25, -.2, -l)], .15, .15, (1, 0, 0), ['Vio2', 'Glow'], 'Jaw', 'jaw', n=5, sides=5, border=[.72], prof=lambda s: 1 - .75 * s if s < .7 else (.55 + .9 * math.sin(math.pi * min(1, (s - .7) / .3)) if s < .99 else 0), mirror=x > 0)

# ---------- удочка и гриб-фонарь ----------
m.pipe(ROD, lambda s: (.36 - .24 * s) * (1.12 if round(s * 18) % 2 else .9), ['Deep', 'Vio', 'Vio2'], [('Rod1', 0), ('Rod2', .42)], 'rod', n=18, sides=6, border=(.3, .62), mirror=False)
def shroom(o, d, r, h, bone, mirror=True, sides=8, lamp=False):
    """Гриб: ножка, пластинки снизу, гранёная шляпка с пятнами. lamp: фонарь, висит на макушке."""
    o, d = A(*o), unit(A(*d)); x = unit(np.cross(d, A(0, 1, .13))); u = np.cross(d, x); W = {bone: 1.0}
    R = lambda k, z, ph=0, zz=0: [o + d * (z + zz * (1 if j % 2 else -1)) + (x * math.cos(2 * math.pi * (j + ph) / sides) + u * math.sin(2 * math.pi * (j + ph) / sides)) * k for j in range(sides)]
    m.loft([R(r * .1 if lamp else r * .3, -.45 * r), R(r * .2, h * .3), R(r * .3, h)], ['Stem'], [W] * 3, 'shroom', mirror=mirror)
    m.loft([R(r * .28, h - .04), R(r * .96, h - r * .12)], ['GlowSpot'], [W] * 2, 'shroom', mirror=mirror)
    m.loft([R(r * .94, h - r * .1), R(r * 1.06, h - r * .2, 0, r * .07), R(r * 1.02, h + r * .12, 0, r * .06), R(r * .74, h + r * .55), R(r * .36, h + r * .84), [o + d * (h + r * .94)]], ['CapD', 'CapD', 'Glow', 'Glow', 'Glow'], [W] * 6, 'shroom', mirror=mirror)
    for a, e, k in ((20, .5, .24), (75, .75, .16), (120, .4, .2), (175, .62, .22), (235, .45, .2), (290, .7, .18), (325, .3, .15))[:7 if r > .7 else 3]:
        t = math.radians(a); q = x * math.cos(t) + u * math.sin(t); n_ = unit(q * .8 + d * .75); c = o + q * r * (1.2 - .75 * e) + d * (h + r * .8 * e); m.loft([disk(c - n_ * .12, n_, r * k, 6), disk(c + n_ * .06 * r, n_, r * k * .7, 6)], ['CapD' if lamp else 'GlowSpot', 'GlowSpot'], [W] * 2, 'shroom', mirror=mirror)
    if lamp:      # корешки-щупальца с каплями света
        for e in range(5): t = 2 * math.pi * e / 5 + .3; q = x * math.cos(t) + u * math.sin(t); l = 1.0 + .5 * (e % 2); c = o + q * r * .1 - d * .3 * r; m.lock([c, c + q * .4 - d * l * .5, c + q * .1 - d * l * .8, c + q * .35 - d * l * 1.3], .1, .1, tuple(np.cross(q, d)), ['Stem', 'Glow'], bone, 'shroom', n=5, sides=4, border=[.72], prof=lambda s: 1 - .7 * s if s < .7 else (.6 + 1.0 * math.sin(math.pi * min(1, (s - .7) / .3)) if s < .99 else 0), mirror=False)
        for e in range(4): t = 2 * math.pi * (e * 2 + 1) / 8; q = x * math.cos(t) + u * math.sin(t); c = o + q * r * 1.0 + d * (h - r * .1); l = .5 + .25 * (e % 2); m.lock([c, c - d * l * .5, c - d * l], .13, .13, tuple(q), ['Glow'], bone, 'shroom', n=3, sides=4, prof=lambda s: .55 + .6 * s if s < .8 else .2, mirror=False)
LT = A(0, -.18, 1); LR, LH = 1.5, .62; shroom(A(*ROD[-1]) - unit(LT) * (LH + LR * .84), LT, LR, LH, 'Rod2', False, lamp=True)
for s, d, r, h, bn in ((.16, (.7, .5, .5), .46, .5, 'Rod1'), (.24, (-.6, .3, .8), .34, .4, 'Rod1'), (.5, (.3, .3, 1), .42, .4, 'Rod2'), (.64, (-.5, -.1, 1), .3, .3, 'Rod2')): shroom(tuple(_bez([A(*p) for p in ROD], s)), d, r, h, bn, False, 6)

# ---------- рваные плавники: лучи-иглы и перепонка с вырезами ----------
def raggedfan(root, rays, bone, group, mirror, face, bow=(0, 0, 0), wr=None):
    r = A(*root); K = [A(*q) for q in rays]; W = {bone: 1.0}
    for a, c in zip(K, K[1:]): m.web(tuple(r), tuple(r + a * .84), tuple(r + c * .84), wr or W, W, W, ['Vio', 'Vio2', 'FinT', 'FinT'], scallop=.34, sag=.14, nu=4, nv=3, bow_a=bow, bow_b=bow, group=group, mirror=mirror, face=face)
    for a in K: m.lock([tuple(r), tuple(r + a * .5 + A(*bow) * .5), tuple(r + a)], .1, .1, tuple(face), ['Deep', 'Deep', 'Glow'], bone, group + 'r', n=4, sides=4, w0=1, peak=.05, border=[.5, .84], mirror=mirror)
raggedfan((1.95, 1.5, 4.5), ((1.7, .5, 3.6), (3.5, 1.1, 3.0), (4.8, 2.0, 1.3), (4.5, 2.7, -.7), (3.1, 2.7, -2.2), (1.5, 2.2, -2.6)), 'FinAL1', 'fin', True, (0, -1, .3), wr={'Body': .5, 'FinAL1': .5})
raggedfan((0, 1.9, 7.2), ((0, .2, 3.0), (0, 1.6, 3.5), (0, 2.9, 2.7), (0, 3.6, 1.2)), 'FinB', 'dors', False, (1, 0, 0), wr={'Body': 1.0})
raggedfan((0, 3.7, 4.2), ((0, .0, -2.1), (0, 1.3, -2.7), (0, 2.6, -1.7)), 'FinC', 'anal', False, (1, 0, 0), wr={'Tail1': 1.0})
raggedfan((0, 6.5, 6.8), ((0, -.9, 3.9), (0, .9, 5.0), (0, 2.9, 4.5), (0, 3.9, 2.7), (0, 4.6, .8), (0, 3.7, -1.1), (0, 2.0, -2.6)), 'TailFan', 'caud', False, (1, 0, 0), wr={'Tail2': 1.0})
SC = .58
for t in m.t: t[1] = t[1] * SC
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, u_ * SC, v_ * SC)
if __name__ == '__main__': shots(m, face=(A(0, -2.2, 5.6) * SC, 2.9))
