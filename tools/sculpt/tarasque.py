"""Тараск пустоты: зверь, который носит на спине расколотую гору с космосом внутри.
Силуэт: два хребта обсидиановых пиков, между ними светящийся разлом, над разломом висит чёрное солнце в кольце; впереди огромная львиная голова в тёмной гриве, сзади хвост дугой с кристаллом.
Варианты были: круглый панцирь с ровными иглами (ёж или черепаха), один конус-вулкан (торт), расколотая гора с затмением (самый сильный).
Поза: тяжёлый шаг на шести медвежьих лапах, грудь вперёд, голова поднята, пасть приоткрыта, гора падает от вершины к хвосту.
Главное: 1) гора шипов и разлом; 2) чёрное солнце с кольцом над спиной; 3) львиная морда, почти белая рядом с чёрной гривой.
Палитра: пепельно-сиреневый мех, чёрно-фиолетовая грива с пурпурными концами, обсидиан, свет разлома лиловый и бирюзовый, золотые глаза.
Кости сверх обычных: Sun (чёрное солнце с кольцом), ManeL (бок гривы), Tail4."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -8.6, 10.6); PITCH = 4; K = 2.6; SUN = A(0, .4, 18.0)
m = Model('void_tarasque', dict(Fur='#9786cc', FurL='#cdc1f4', FurD='#5b4a98', Dark='#140d29', Pale='#eee6ff', Mane='#24184a', ManeM='#4c2f8f', ManeT='#b657ff', Obs='#2a1f4f', ObsL='#4f3d92', ObsT='#b3a2ff', Bone='#fff3df', Mouth='#b0245c', GlowVoid='#b43dff', GlowStar='#7df3ff', GlowEye='#ffc53a'), {
 'Body': (None, (0, 5.0, 6.6), (0, 1.0, 7.0)), 'Chest': ('Body', (0, 1.0, 7.0), (0, -4.6, 7.6)), 'Neck': ('Chest', (0, -4.6, 8.2), (0, -7.6, 10.4)),
 'Head': ('Neck', (0, -7.6, 10.4), (0, -12.4, 10.2)), 'Jaw': ('Head', (0, -9.0, 9.4), (0, -12.2, 8.2)), 'EarL': ('Head', (1.9, -8.2, 12.6), (3.0, -7.8, 14.0)), 'ManeL': ('Neck', (2.4, -6.6, 10.4), (5.6, -5.0, 8.6)),
 'LegFL1': ('Chest', (3.5, -4.2, 7.0), (4.6, -4.0, 4.2)), 'LegFL2': ('LegFL1', (4.6, -4.0, 4.2), (4.6, -5.0, 1.3)), 'LegFL3': ('LegFL2', (4.6, -5.0, 1.3), (4.6, -7.0, .3)),
 'LegML1': ('Body', (4.4, 1.4, 7.0), (5.6, 1.6, 4.2)), 'LegML2': ('LegML1', (5.6, 1.6, 4.2), (5.6, .8, 1.3)), 'LegML3': ('LegML2', (5.6, .8, 1.3), (5.6, -1.2, .3)),
 'LegBL1': ('Body', (3.6, 7.0, 7.0), (4.8, 6.0, 4.2)), 'LegBL2': ('LegBL1', (4.8, 6.0, 4.2), (4.7, 7.6, 1.5)), 'LegBL3': ('LegBL2', (4.7, 7.6, 1.5), (4.7, 5.4, .3)),
 'Tail': ('Body', (0, 8.0, 7.2), (0, 10.1, 6.3)), 'Tail2': ('Tail', (0, 10.1, 6.3), (0, 11.9, 8.6)), 'Tail3': ('Tail2', (0, 11.9, 8.6), (0, 12.1, 12.4)), 'Tail4': ('Tail3', (0, 12.1, 12.4), (0, 10.1, 16.2)),
 'Sun': ('Body', (0, .4, 15.0), (0, .4, 19.0))}, gait='walk')

# ---------- тело: грудь, брюхо, шесть лап ----------
b = Body()
b.ball('Body', (0, 2.0, 6.3), (4.3, 6.4, 2.3), k=1).ball('Chest', (0, -3.6, 6.9), (3.7, 2.9, 2.9), k=1.2).ball('Body', (0, 6.4, 6.6), (3.7, 2.7, 2.3), k=1)
b.limb('Neck', (0, -4.4, 8.0), (0, -7.0, 10.6), 2.9, 2.0, 1.0)
for n, (x0, y0), (x1, y1), y2 in (('LegFL', (3.3, -4.0), (4.6, -4.0), -5.0), ('LegML', (4.2, 1.4), (5.6, 1.6), .8), ('LegBL', (3.4, 6.8), (4.8, 6.0), 7.4)):
    b.limb(n + '1', (x0, y0, 6.7), (x1, y1, 4.3), 2.2, 1.6, .8).limb(n + '2', (x1, y1, 4.3), (x1, y2, 1.6), 1.6, 1.25, .4).ball(n + '3', (x1, y2 - .5, .95), (1.45, 1.6, .95), k=.4)
b.slab((0, 0, .02), (0, 0, -1), .05)
V, F = b.mesh((0, -10.5, -.3), (8, 9.6, 13.4), .25, 1250); m.body(V, F, b.weights(V, .5), 'Fur')
m.under('FurD', [(-9, 2.0), (-5.4, 2.3), (-4.4, 3.2), (-2.6, 2.4), (-1, 2.2), (.4, 2.4), (1.4, 3.3), (3.4, 2.4), (4.4, 2.2), (6.6, 3.3), (7.4, 2.6), (9.6, 2.4)], (2.5, 8))

# ---------- общие приёмы ----------
rnd = np.random.default_rng(11)
def shag(s): return .72 + .28 * math.sin(math.pi / 2 * s / .28) if s < .28 else (1 - (s - .28) / .72) ** .82
def hit(o, d, f=None, far=16):
    """Точка и нормаль поверхности на луче снаружи внутрь (f: тело или панцирь)."""
    f = f or b; o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 260); h = f.field(o + d * T[:, None])
    if not (h < 0).any(): return None, None
    p = o + d * T[np.argmax(h < 0)]; e = np.eye(3) * .08; q = f.field(np.concatenate([p + e, p - e])); return p, unit(q[:3] - q[3:])
def wt(p): return b.weights(p[None], .6)[0]
def tuft(p, n, L, w, col, fall, lift=.42, tip=None, bone=None, border=.55, mirror=True, group='fur', nn=3):
    L = max(.7, min(L * rnd.uniform(.84, 1.18), p[2] - .3)) if group == 'fur' else L * rnd.uniform(.88, 1.14); f = A(*fall); f = unit(f - n * min(0, f @ n)); s = np.cross(n, f) * rnd.uniform(-.14, .14) * (1 if mirror else 0); g = f * .72 + n * lift + s
    m.lock([p - n * .25 - f * L * .14, p + g * L * .55, p + (f + s * 2) * L + n * lift * .3 * L], w, w * .36, tuple(n), [col, tip or col], bone or wt(p), group, n=nn, prof=shag, border=border if tip else None, zig=.12 * w if tip else 0, mirror=mirror)
def ring(c, ax, L, w, col, count, half=0, tip=None, lift=.4, r=3.4, fall=None):
    c, ax = A(*c), unit(A(*ax)); e = unit(A(0, -1, 0) - ax * (A(0, -1, 0) @ ax)); x = np.cross(ax, e); T = np.linspace(.3, r, 70)
    for i in range(count):
        a = 2 * math.pi * (i + .5 * half) / count; o = e * math.cos(a) + x * math.sin(a); h = b.field(c + o * T[:, None])
        if (h > 0).any(): tuft(c + o * T[np.argmax(h > 0)], o, L(o) if callable(L) else L, w, col, fall or tuple(ax), lift, tip)

# ---------- мех на лапах, пальцы, когти ----------
for n, (x0, y0), (x1, y1), y2 in (('LegFL', (3.3, -4.0), (4.6, -4.0), -5.0), ('LegML', (4.2, 1.4), (5.6, 1.6), .8), ('LegBL', (3.4, 6.8), (4.8, 6.0), 7.4)):
    a, c, d = A(x0, y0, 6.7), A(x1, y1, 4.3), A(x1, y2, 1.6)
    v = {'LegFL': 1.12, 'LegML': .92, 'LegBL': 1.0}[n]; back = lambda k: (lambda o: k * v * (.85 + .55 * max(0, o[1])))
    ring(a * .6 + c * .4, c - a, back(3.0), 1.02, 'Fur', 8, 0, 'FurL', .44, r=3.6); ring(c, d - c + (c - a) * .3, back(2.5), .95, 'Fur', 8, 1, 'FurL', .46, r=3); ring(c * .5 + d * .5, d - c, back(1.5), .85, 'FurD', 7, 0, 'Fur', .45, r=2.6)
    m.paw(n + '3', (x1, y2 - .9), 3.1, 2.1, 1.35, 'FurD', None, toes=4, spread=20)
    for i, u in enumerate((-1.1, -.38, .38, 1.1)):
        q = A(x1 + u * 1.22, y2 - 2.75 + .25 * abs(u), .72); o = A(.28 * u, -1, 0); m.lock([q - o * .35, q + o * .55 + A(0, 0, .2), q + o * 1.15 - A(0, 0, .68)], .27, .33, (1, 0, 0), ['Obs', 'ObsT'], n + '3', 'claws', n=4, w0=.95, peak=.12, border=.55, zig=.05)

# ---------- панцирь: купол с разломом вдоль спины ----------
C0, RX, RY = A(0, 1.8, 6.4), 6.5, 7.4
s = Body().ball('Body', C0, (RX, RY, 7.0)).slab((0, 0, 6.5), (0, 0, -1), .2)
s.carve((0, 1.4, 15.6), (2.2, 6.6, 6.5), k=.2)
V, F = s.mesh((0, -6.4, 5.6), (7.2, 10, 14.2), .24, 460); m.body(V, F, [{'Body': 1.0}] * len(V), 'Obs', 'shell')
EL = lambda rx, ry, k=14: [(rx * math.cos(2 * math.pi * i / k), 1.4 + ry * math.sin(2 * math.pi * i / k)) for i in range(k)]
m.poly('Dark', EL(1.95, 6.2), 'top', group='shell', far=12.2, both=False); m.poly('GlowVoid', EL(1.75, 5.6), 'top', group='shell', far=11.0, both=False)
m.paint('GlowVoid', [((0, 0, 9.7), (0, 0, -1))], 'shell', only=('Obs',))       # пики растут прямо из света
def star(c, k, n=(0, 0, 1), up=(0, 1, 0), bone='Body', color='GlowStar', mirror=False, thick=.12):
    m.badge(color, [[(0, k), (.3 * k, .3 * k), (k * .8, 0), (.3 * k, -.3 * k), (0, -k), (-.3 * k, -.3 * k), (-k * .8, 0), (-.3 * k, .3 * k)]] if k > .4 else [[(0, k), (.42 * k, 0), (0, -k), (-.42 * k, 0)]], c, n, up, thick, bone, 'star', mirror)
for x, y, z, k in ((.0, -1.6, 9.8, .5), (-.3, .4, 9.5, .38), (.1, 2.6, 9.6, .5)): star((x, y, z), k)
def spike(p, d, L, w, bend=(0, .12, 0), cols=('Obs', 'ObsL', 'ObsT'), bone='Body', mirror=True, sides=5, br=(.3, .72), group='spike', n=4):
    """Обсидиановый пик: гранёный, шире всего у четверти высоты, чуть изогнут, светлый конец."""
    p, d = A(*p), unit(A(*d)); q = [p - d * .5, p + d * L * .5 - A(*bend) * L * .5, p + d * L + A(*bend) * L * .5]
    m.lock(q, w, w * .86, (d[1], .2, 1) if abs(d[0]) > .8 else (1, .3, 0), list(cols), bone, group, n=n, sides=sides, prof=lambda t: .82 + .18 * t / .2 if t < .2 else 1 - .8 * ((t - .2) / .8) ** 1.15, border=br, zig=.2 * w, mirror=mirror)
# два хребта по краям разлома: вершина над центром, к голове и хвосту ниже
for y, L, w, dx, dy in ((-3.5, 3.4, 1.1, .3, -.34), (-2.0, 6.0, 1.55, .26, -.2), (.2, 8.6, 2.0, .28, -.05), (2.9, 9.8, 2.15, .24, .12), (5.3, 6.6, 1.7, .25, .3), (7.0, 4.2, 1.2, .26, .5)):
    p, n = hit((3.0, y, 18), (0, 0, -1), s); spike(p, (dx, dy, 1), L, w, (.05, .1, 0))
for y, L, w, dx, dy in ((-3.0, 3.6, 1.15, .7, -.3), (-.8, 5.2, 1.5, .68, -.12), (1.6, 6.6, 1.7, .66, .02), (4.2, 5.6, 1.55, .66, .18), (6.4, 3.6, 1.2, .62, .45)):
    p, n = hit((4.6, y, 18), (0, 0, -1), s); spike(p, (dx, dy, 1), L, w, (.04, .1, 0))
for a, L, w in ((26, 2.4, .9), (46, 3.2, 1.1), (66, 3.8, 1.2), (88, 4.1, 1.25), (110, 3.8, 1.2), (132, 3.2, 1.1), (155, 2.6, .9)):       # нижний пояс: в стороны
    r = math.radians(a); o = A(math.sin(r), -math.cos(r) * .9, 0); p, n = hit(C0 + A(0, 0, 2.6) + o * 9, -o, s); spike(p, o + A(0, .1, .5), L, w, (0, .08, .06), n=3)
for x, z, L, w, d in ((0, 10.4, 3.6, 1.15, (0, .75, .8)), (0, 8.4, 2.8, .95, (0, 1, .3))):       # корма: пики по середине
    p, n = hit((x, 14, z), (0, -1, 0), s); spike(p, d, L, w, (0, 0, .1), mirror=False)
for y, x, L, w, d in ((-2.6, .5, 2.6, .5, (.15, -.3, 1)), (-1.2, 1.2, 4.2, .62, (.3, -.1, 1)), (1.6, 1.4, 4.6, .7, (.34, .05, 1)), (4.2, 1.2, 4.0, .62, (.3, .22, 1)), (5.8, .4, 3.0, .5, (.12, .5, 1))):       # свет разлома: горящие кристаллы между хребтами
    m.crystal((x, y, 9.6), d, L, w, ('GlowVoid', 'GlowStar'), 'Body', 'rift', sides=5, neck=.6)
# край панциря: тяжёлые клинья
for i in range(11):
    r = math.radians(9 + 16.2 * i); o = A(math.sin(r), -math.cos(r), 0); p = C0 + A(o[0] * RX, o[1] * RY, .5) * A(.96, .96, 1); L = 1.5 if i % 2 else 1.2
    m.lock([p - o * .5 + A(0, 0, .4), p + o * .6 * L + A(0, 0, .1), p + o * L - A(0, 0, .9)], .95, .42, (o[0], o[1], 1.6), ['ObsL', 'ObsT'], 'Body', 'rim', n=3, w0=.95, peak=.3, border=.62, zig=.12)
def crack(P, w, f=None, color='GlowStar', from_=(1, 0, 0), bone='Body', group='crack', mirror=True):
    """Светящаяся трещина по поверхности f, видимой со стороны from_."""
    d = -unit(A(*from_)); C = [c for c in (hit(A(*q) - d * 9, d, f) for q in P) if c[0] is not None]; R, W = [], []
    if len(C) < 3: return
    for i, (p, n) in enumerate(C):
        t = unit(C[min(len(C) - 1, i + 1)][0] - C[max(0, i - 1)][0]); x = unit(np.cross(t, n)); k = w * (.5 if i == 0 else 1.0 if i % 2 else .65)
        R.append([p + n * .02] if i == len(C) - 1 else [p - x * k - n * .15, p + n * .12, p + x * k - n * .15]); W.append({bone: 1.0} if bone else wt(p))
    m.loft(R, [color], W, group, mirror=mirror)
for y, k in ((-2.6, 1), (.4, 1.2), (3.0, 1.1), (5.6, .9)):       # от разлома вниз по бокам
    crack([(0, y, 11.2), (0, y + .5, 11.0), (0, y - .1, 10.0), (0, y + .7, 9.2), (0, y + .3, 8.3), (0, y + .8, 7.4)], .42 * k, s, 'GlowVoid')
    crack([(0, y + .3, 9.8), (0, y + 1.2, 9.5), (0, y + 1.4, 8.5)], .24 * k, s)

# ---------- чёрное солнце в кольце ----------
R_ = []; 
for t in (0, 32, 62, 90, 118, 148, 180): a = math.radians(t); R_.append([SUN + 1.6 * A(math.sin(a) * math.cos(u), -math.cos(a), math.sin(a) * math.sin(u)) for u in [2 * math.pi * i / 9 for i in range(9)]] if t % 180 else [SUN - A(0, 1.6 * math.cos(a), 0)])
m.loft(R_, ['Dark'], [{'Sun': 1.0}] * 7, 'sun', mirror=False)
def halo(r, w, h, rot, color, n=26):
    Q = rotm(*rot); G = []
    for i in range(n + 1): a = 2 * math.pi * i / n; e = A(math.cos(a), math.sin(a), 0); k = 1 + .5 * math.sin(a * 2 + .6); G.append([SUN + Q @ (e * (r + w * k * u) + A(0, 0, h * v)) for u, v in ((-1, 0), (0, 1), (1, 0), (0, -1))])
    m.loft(G, [color], [{'Sun': 1.0}] * (n + 1), 'halo', mirror=False)
halo(2.7, .36, .12, (58, 14, 0), 'GlowStar'); halo(3.35, .11, .08, (70, -12, 0), 'GlowVoid', 22)
for a, r, k in ((18, 3.5, .62), (160, 3.5, .7), (245, 3.6, .5), (318, 3.4, .45)):       # осколки на орбите
    a = math.radians(a); p = SUN + rotm(60, 10, 0) @ A(r * math.cos(a), r * math.sin(a), 0); m.crystal(p - A(0, 0, k), (.3 * math.cos(a), .2, 1), k * 2.2, k * .55, ('ObsL', 'ObsT'), 'Sun', 'halo', sides=4, neck=.5, mirror=False)

# ---------- хвост ----------
TL = [(0, 7.0, 7.2), (0, 11.8, 3.3), (0, 15.2, 11.6), (0, 10.0, 16.4)]; tb = [('Tail', 0), ('Tail2', .28), ('Tail3', .55), ('Tail4', .78)]; TP = [A(*p) for p in TL]; from lib import _chain
TR = lambda t: 1.95 - 1.3 * t ** .8
m.pipe(TL, TR, ['Mane', 'Obs'], tb, 'tail', n=16, sides=8, border=(.5,), zig=.1, wave=.07, tip=False)
for i in range(10):       # щитки с шипом сверху, по бокам пламя гривы
    t = .06 + .092 * i; p, r = _bez(TP, t), TR(t); d = unit(_bez(TP, t + .02) - _bez(TP, t - .02)); u = unit(np.cross(d, A(1, 0, 0))); u = u if u @ (p - A(0, 6, 14)) > 0 else -u; bt = _chain(tb, t); x = A(1, 0, 0)
    m.lock([p + u * r * .7 - d * r * .5, p + u * r * 1.45 + d * r * .4, p + u * r * 1.7 + d * r * 1.6], r * .8, r * .3, tuple(u), ['ObsL', 'ObsT'], bt, 'tail', n=3, w0=.8, border=.6, zig=.08, mirror=False)
    m.lock([p + (x * .85 + u * .3) * r * .8 - d * r * .3, p + (x * 1.3 + u * .35) * r + d * r * .7, p + (x * 1.15 + u * .2) * r + d * r * 2.0], r * .52, r * .2, (1, u[1] * .3, u[2] * .3), ['ManeM', 'ManeT'], bt, 'tail', n=3, prof=shag, border=.55, zig=.06)
    m.lock([p + (x * .7 - u * .6) * r * .8 - d * r * .3, p + (x * .95 - u * .85) * r + d * r * .7, p + (x * .8 - u * .8) * r + d * r * 1.9], r * .5, r * .2, (.6, -u[1], -u[2]), ['Mane', 'ManeM'], bt, 'tail', n=3, prof=shag, border=.55, zig=.06)
E, D = TP[-1], unit(TP[-1] - _bez(TP, .93))
m.crystal(E - D * .2, D, 4.6, 1.05, ('GlowVoid', 'GlowStar'), 'Tail4', 'tail', sides=6, neck=.5, mirror=False)
X = A(1, 0, 0); Y = np.cross(D, X)
for i in range(6):
    a = 2 * math.pi * (i + .5) / 6; o = X * math.cos(a) + Y * math.sin(a); m.lock([E - D * .7 + o * .3, E + D * .7 + o * 1.55, E + D * (2.5 if i % 2 else 1.9) + o * 1.1], .5, .24, tuple(o), ['ObsL', 'ObsT'], 'Tail4', 'tail', n=4, border=.6, zig=.08, mirror=False)

# ---------- голова около нуля: старый лев ----------
h = Body()
h.ball('Head', (0, .05, .32), (.94, 1.0, .84), k=.2).ball('Head', (0, .3, .5), (.9, .8, .8), k=.2).limb('Head', (0, -.82, .42), (.8, -.55, .52), .26, .2, .16).ball('Head', (.74, -.45, -.12), (.32, .42, .38), k=.2)
h.limb('Head', (0, -.7, .3), (0, -1.62, .0), .34, .25, .14).ball('Head', (0, -1.1, -.24), (.56, .72, .32), k=.18).ball('Head', (.27, -1.6, -.3), (.32, .33, .28), k=.1).ball('Head', (0, -1.78, -.02), (.26, .16, .17), k=.08)
h.carve((.5, -1.02, .16), (.34, .24, .19), rot=(0, 18, 24), k=.1).carve((0, -.95, -.72), (.6, .95, .2), k=.05).carve((0, -1.98, -.34), (.04, .2, .3), k=.05)
V, F = h.mesh((0, -2.1, -.95), (1.3, 1.4, 1.5), .055, 800); m.body(V, F, [{'Head': 1.0}] * len(V), 'FurL', 'head')
j = Body(); j.chain('Jaw', [(.62, .0, -.6), (.54, -.8, -.92), (.3, -1.45, -1.08), (0, -1.55, -1.1)], [.22, .23, .24, .25], .12).ball('Jaw', (0, -.7, -1.02), (.52, .75, .16), rot=(12, 0, 0), k=.15).ball('Jaw', (0, -1.5, -1.22), (.28, .22, .2), k=.15)
V, F = j.mesh((0, -2, -1.6), (1.1, .5, -.3), .055, 330); m.body(V, F, [{'Jaw': 1.0}] * len(V), 'FurL', 'jaw')
g = Body(); g.ball('Head', (0, -.42, -.55), (.6, .62, .46)); V, F = g.mesh((0, -1.1, -1.1), (.7, .5, 0), .07, 110); m.body(V, F, [{'Head': 1.0}] * len(V), 'Mouth', 'throat')
m.lock([(0, -.2, -.84), (0, -.85, -.7), (0, -1.35, -.95)], .3, .1, (0, 0, 1), ['Mouth'], 'Jaw', 'jaw', n=3, w0=.9, peak=.3, mirror=False)
m.sheet([(.55, .05, -.4), (.57, -1.05, -.45), (.55, -.9, -.95), (.58, -.05, -.66)], .06, 'Mouth', [{'Head': 1.0}, {'Head': 1.0}, {'Jaw': 1.0}, {'Jaw': 1.0}], 'jaw')
EYE = ((.5, -.95, .12), (.45, -1, .1)); Z = 1.3; sc = lambda q, k=1: [(x * Z * k, y * Z * k) for x, y in q]
for p in ([(-1.6, -.95), (-1.6, -.06), (-.9, -.02), (-.3, -.3), (-.3, -.95)], [(-.3, -.95), (-.3, -.3), (.5, -.35), (.5, -.95)]): m.decal('Pale', (0, -.9, -.1), (1, -.15, 0), [(-x if False else x, y) for x, y in p], 'head')
m.decal('Dark', *EYE, sc([(-.42, -.36), (-.3, -.04), (.42, .32), (.52, .2), (.18, -.18), (-.2, -.28)]), 'head', depth=.9)
m.decal('GlowEye', *EYE, sc([(-.2, -.06), (0, -.12), (.2, -.04), (.32, .16), (.1, .15), (-.14, .04)]), 'head', depth=.9)
m.decal('Dark', *EYE, sc([(.05, -.11), (.09, .02), (.08, .12), (.035, .02)]), 'head', depth=.9)
m.decal('Dark', (0, -1.9, .02), (0, -1, .35), [(-.27, .13), (.27, .13), (.13, -.2), (-.13, -.2)], 'head', depth=.5, both=False)
m.lock([(.02, -1.02, .28), (.46, -1.12, .47), (1.12, -.5, .98)], .23, .19, (.2, -.6, .75), ['Fur'], 'Head', 'brow', n=4, w0=.8, peak=.35)
for P, w, c in (([(.12, -1.6, .02), (.42, -1.42, -.12), (.72, -.98, -.2)], .11, 'FurL'), ([(.1, -1.24, .3), (.3, -1.2, .12), (.5, -1.12, -.04)], .08, 'Fur'), ([(.34, -1.08, -.12), (.76, -.92, -.08), (1.08, -.3, .12)], .15, 'FurL')): m.lock(P, w, w * .9, (.3, -1, .3), [c], 'Head', 'brow', n=4, w0=.6)
for x, y, z, l, w, bn, q in ((.4, -1.58, -.46, .82, .15, 'Head', -1), (.12, -1.8, -.48, .2, .08, 'Head', -1), (.25, -1.74, -.48, .26, .085, 'Head', -1), (.54, -1.2, -.44, .34, .1, 'Head', -1), (.42, -1.32, -.98, .7, .13, 'Jaw', 1), (.1, -1.58, -.98, .24, .08, 'Jaw', 1), (.25, -1.5, -.98, .28, .085, 'Jaw', 1), (.56, -.95, -.88, .32, .1, 'Jaw', 1)):
    m.lock([(x, y, z - .1 * q), (x + .03, y - .1, z + l * .5 * q), (x + .02, y + (.1 if l > .6 else .0), z + l * q)], w, w, (0, 1, 0), ['Bone'], bn, 'teeth', n=4 if l > .5 else 2, sides=5, prof=(lambda s: 1 - .7 * s ** 1.3) if l > .5 else (lambda s: 1 - .8 * s))
for c, wd, t, o, hh in (('Fur', .5, .18, 0, 0), ('ManeM', .3, .06, -.17, .28)): m.lock([(.74, .05 + o, .85), (1.15, -.05 + o, 1.35), (1.4, .15 + o, 1.85 - hh)], wd, t, (.3, -1, .1), [c], 'EarL', 'ears', n=4, w0=.9, peak=.4)
# знак затмения на лбу и осколки-корона
m.badge('GlowStar', [[(0, .34), (.1, .02), (0, -.3), (-.1, .02)]], (0, -.86, .84), (0, -.82, .57), thick=.14, group='mark'); m.badge('GlowVoid', [[(.16, .02), (.3, .2), (.26, -.02), (.13, -.18)]], (0, -.84, .84), (0, -.82, .57), thick=.12, group='mark', mirror=True)
for x, y, z, d, L, w in ((0, -.3, 1.2, (0, -.1, 1), 1.0, .2), (.34, -.2, 1.15, (.3, -.02, 1), .75, .17), (.62, .0, 1.05, (.55, .05, .9), .6, .15)): spike((x, y, z), d, L, w, (0, .1, 0), bone='Head', mirror=x > 0, n=3, group='crown')
# щёки, борода
for P, wd, c in (([(.84, -.3, .22), (1.4, -.1, .5), (1.7, .6, .95)], .22, 'Fur'), ([(.88, -.34, .02), (1.55, -.2, .1), (2.0, .65, .3)], .3, 'FurL'), ([(.86, -.4, -.22), (1.55, -.35, -.38), (2.0, .5, -.6)], .37, 'Pale'), ([(.76, -.45, -.45), (1.25, -.45, -.85), (1.55, .3, -1.5)], .36, 'FurL'), ([(.6, -.5, -.68), (.9, -.5, -1.2), (.95, .1, -1.9)], .3, 'Pale')): m.lock(P, wd, .16, (.6, -.75, .1), [c], 'Head', 'ruff', n=4, prof=shag)
for P, w, c, t in (([(.04, -.4, 1.16), (.34, -.84, 1.24), (.74, -.92, .82)], .2, 'ManeM', 'ManeT'), ([(.3, -.35, 1.12), (.74, -.66, 1.16), (1.16, -.52, .56)], .24, 'Mane', 'ManeM')): m.lock(P, w, .1, (.2, -.7, .7), [c, t], 'Head', 'ruff', n=4, prof=shag, border=.6, zig=.04)       # чёлка на две стороны
for x, y, z, l, w, c in ((0, -1.55, -1.25, 1.35, .27, 'ManeM'), (.24, -1.42, -1.22, 1.1, .24, 'Mane'), (.46, -1.05, -1.12, 1.15, .26, 'ManeM')): m.lock([(x, y + .1, z + .1), (x * 1.15, y - .12, z - l * .45), (x * .9, y + .2, z - l)], w, .13, (0, -1, .1), [c, 'ManeT'], 'Jaw', 'beard', n=4, prof=shag, border=.6, zig=.03, mirror=x > 0)
# грива: четыре яруса тёмного пламени от морды назад
for k_, (rx, y, L, w, n_, c, t, out, h_) in enumerate(((1.02, -.1, 1.25, .38, 8, 'ManeM', 'ManeT', .8, 0), (1.12, .3, 1.7, .46, 9, 'Mane', 'ManeM', .74, 1), (1.2, .75, 1.9, .5, 9, 'Mane', 'ManeT', .66, 0), (1.2, 1.2, 1.8, .55, 7, 'Mane', 'ManeM', .55, 1))):
    for i in range(n_ + 1):
        a = math.radians((i + .5 * h_) * 180 / n_)
        if a > math.pi + .01: continue
        o = A(math.sin(a), 0, math.cos(a)); o = A(0, 0, o[2]) if abs(o[0]) < .02 else o; mid = abs(o[0]) < .02; p = A(0, y + (1.3 * max(0, -o[2] - .45) if k_ < 2 else 0), .18) + o * rx * A(1, 1, .98); l = L * rnd.uniform(.86, 1.14) * (1.15 if o[2] < 0 else 1.0); f = A(0, 1, -.25)
        side_ = {'Neck': 1.0} if k_ > 1 else {'Head': 1.0}; side_ = {'ManeL': .6, 'Neck': .4} if k_ > 1 and o[0] > .5 else side_
        m.lock([p - f * .2, p + o * out * l * .75 + f * l * .25, p + o * out * l + f * l * .78 + A(0, 0, -.12 * l)], w, w * .4, tuple(o + A(0, -.5, 0)), [c, t], side_, 'mane', n=4, prof=shag, border=.6, zig=.05, mirror=not mid)
m.place(('head', 'throat', 'jaw', 'brow', 'teeth', 'ears', 'mark', 'crown', 'ruff', 'beard', 'mane'), HEAD, (PITCH, 0, 0), K)
# грудь: грива стекает к лапам
for z, X, L, c, t in ((8.6, (2.5, 3.8), 3.4, 'Mane', 'ManeM'), (7.4, (.7, 2.0, 3.2), 3.2, 'ManeM', 'ManeT'), (6.2, (0, 1.3, 2.5), 2.6, 'Mane', 'ManeM')):
    for x in X:
        p, n = hit((x, -14, z), (0, 1, 0), None, 24)
        if p is not None: n = n if x else unit(n * A(0, 1, 1)); tuft(p, n, L, 1.0, c, (.1 * (x > 0), -.2, -1), .4, t, mirror=x > 0)
for z, X, L, c, t in ((8.0, (1.6, 2.9), 2.6, 'Mane', 'ManeM'), (6.4, (1.0, 2.2, 3.4), 2.8, 'FurD', 'Fur')):       # круп под хвостом
    for x in X:
        p, n = hit((x, 16, z), (0, -1, 0), None, 24)
        if p is not None: tuft(p, n, L, 1.0, c, (.1, .25, -1), .45, t)
S = .93       # длина не больше 26 studs
for t in m.t: t[1] = t[1] * S
m.bones = {n: (p, a * S, c * S) for n, (p, a, c) in m.bones.items()}
shots(m, face=(A(0, -9.7, 9.9), 5.2))
