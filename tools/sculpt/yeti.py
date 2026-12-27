"""Король йети, хозяин погони: он бежит за игроком по трассе, поэтому главный вид спереди.
Силуэт: снежная гора на двух руках-колоннах. Плечи шире и выше головы, из них торчит лёд, голова висит низко вперёд между плечами, над ней корона льда и завитые рога.
Варианты были: прямоходящий великан (обычный медведь на задних лапах), сидящая глыба (не бежит), этот самый сильный.
Поза: горилла в беге, опора на кулаки, спина падает к тазу, ноги короткие. Пасть приоткрыта всегда, в рёве раскрывается до груди.
Главное: 1) плечи с ледниками и руки до земли; 2) низкая тёмная морда с клыками, короной и бараньими рогами; 3) борода сосульками и трещины живого льда на груди, руках и кулаках.
Палитра: белый и голубой мех ярусами, сине-чёрная кожа, лёд, морозное свечение, пурпурная пасть.
Кости сверх обычных: Beard (борода), CapeL (полы плаща), LidL (веко, в покое поднято под бровь), BrowL, пальцы FingersAL…DL от мизинца внутрь и большой FingersTL, у каждого вторая кость с цифрой 2.
В покое кисть сжата в кулак, на нём он бежит; раскрывают её только сцены."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -6.9, 11.0); PITCH = 5; K = 2.75
eye = lambda x, y, z: tuple(rotm(PITCH, 0, 0) @ A(x, y, z) * K + A(*HEAD)); FX, FY, FK = 7.2, -5.3, 1.3; FT = (-1.27, -.42, .42, 1.25); FQ = (.9, 1.0, 1.0, .88)
def knuckles(i):
    """Точки пальца i в кулаке: запястье, костяшка, сгиб, подушечка, кончик."""
    x, q = FX + FT[i] * FK, FQ[i]; return [A(x, FY + .3, 2.0 * FK), A(x, FY - 1.5 * FK * q, 1.75 * FK * q), A(x, FY - 1.72 * FK * q, .72 * FK), A(x, FY - .9 * FK, .3 * FK), A(x, FY, .4 * FK)]
FINGERS = {k: v for i, c in enumerate('ABCD') for k, v in ((f'Fingers{c}L', ('ArmL3', tuple(knuckles(i)[1]), tuple(knuckles(i)[2]))), (f'Fingers{c}L2', (f'Fingers{c}L', tuple(knuckles(i)[2]), tuple(knuckles(i)[3]))))}
m = Model('yeti_king', dict(Fur='#eef5ff', FurM='#a3c6f4', FurD='#5b7fd0', Skin='#3a4678', SkinD='#252c54', SkinL='#5d6fae', Dark='#11142b', Ice='#74d0f5', IceL='#dcf8ff', IceD='#2c7fc9', Horn='#5b4f8c', HornL='#b7addf', Tooth='#fff3d6', Mouth='#b0245c', Glow='#4fe6ff', GlowEye='#9dfbff'), {
 'Body': (None, (0, 4.4, 6.6), (0, 1.4, 9.2)), 'Chest': ('Body', (0, 1.4, 9.2), (0, -2.6, 12.2)), 'Neck': ('Chest', (0, -3.4, 12.2), (0, -6.3, 11.4)),
 'Head': ('Neck', (0, -6.3, 11.4), (0, -10.6, 11.0)), 'Jaw': ('Head', (0, -7.4, 9.6), (0, -10.4, 8.0)), 'Beard': ('Jaw', (0, -9.6, 7.8), (0, -9.2, 4.4)),
 'ArmL1': ('Chest', (5.4, -1.9, 13.2), (8.5, -1.5, 8.0)), 'ArmL2': ('ArmL1', (8.5, -1.5, 8.0), (7.3, -4.7, 2.5)), 'ArmL3': ('ArmL2', (7.3, -4.7, 2.5), (7.2, -5.6, .3)),
 'LegL1': ('Body', (2.5, 4.5, 6.4), (3.7, 2.7, 3.9)), 'LegL2': ('LegL1', (3.7, 2.7, 3.9), (3.7, 4.3, 1.3)), 'LegL3': ('LegL2', (3.7, 4.3, 1.3), (3.8, 2.2, .3)),
 'CapeL': ('Body', (2.6, 5.0, 8.8), (3.4, 6.8, 4.4)),
 **FINGERS, 'FingersTL': ('ArmL3', (FX - 1.7 * FK, FY + .3, 1.5 * FK), (FX - 1.95 * FK, FY - .55 * FK, 1.02 * FK)), 'FingersTL2': ('FingersTL', (FX - 1.95 * FK, FY - .55 * FK, 1.02 * FK), (FX - 1.55 * FK, FY - 1.35 * FK, .62 * FK)),
 'LidL': ('Head', eye(.4, -.62, .13), eye(.4, -.9, .13)), 'BrowL': ('Head', eye(.3, -.95, .5), eye(.8, -.8, .7))}, gait='ape')

# ---------- тело ----------
b = Body()
b.ball('Chest', (0, -1.3, 10.6), (4.5, 3.5, 3.8), k=1.4).ball('Chest', (0, .5, 12.9), (3.9, 3.1, 2.7), k=1.2).ball('Body', (0, 2.3, 8.6), (3.7, 3.6, 3.2), k=1.2).ball('Body', (0, 4.6, 6.6), (3.3, 2.6, 2.5), k=1.0)
b.ball('Chest', (1.95, -3.9, 10.3), (2.2, 1.3, 1.9), rot=(-14, 0, 12), k=.35).ball('Body', (1.0, -1.7, 7.6), (1.1, 1.0, .9), k=.3)     # грудные и живот
b.limb('Neck', (0, -2.8, 12.4), (0, -6.3, 11.3), 2.8, 2.1, 1.0)
b.ball('ArmL1', (5.9, -1.9, 13.0), (3.1, 2.9, 2.8), k=1.0).limb('ArmL1', (6.6, -1.8, 11.8), (8.4, -1.5, 8.2), 2.2, 1.6, .8)
b.limb('ArmL2', (8.4, -1.5, 8.2), (8.0, -3.0, 5.6), 1.65, 2.2, .6).limb('ArmL2', (8.0, -3.0, 5.6), (7.3, -4.7, 2.7), 2.2, 1.5, .5)
b.ball('ArmL3', (7.25, -5.1, 2.2), (2.2, 1.7, 1.7), k=.4)
b.limb('LegL1', (2.5, 4.4, 6.2), (3.7, 2.7, 3.9), 2.3, 1.65, .8).limb('LegL2', (3.7, 2.7, 3.9), (3.7, 4.2, 1.5), 1.6, 1.1, .4).ball('LegL3', (3.75, 3.6, .8), (1.2, 1.6, .85), k=.35)
b.slab((0, 0, .02), (0, 0, -1), .05)
V, F = b.mesh((0, -7.6, -.3), (11, 8, 17), .25, 1500); m.body(V, F, b.weights(V, .5), 'FurD')

def hit(o, d, far=16):
    """Точка и нормаль поверхности тела на луче снаружи внутрь."""
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 260); h = b.field(o + d * T[:, None]); j = np.argmax(h < 0)
    if not (h < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
rnd = np.random.default_rng(5)
def shag(s): return .72 + .28 * math.sin(math.pi / 2 * s / .28) if s < .28 else (1 - (s - .28) / .72) ** .82
def wt(p): return b.weights(p[None], .6)[0]
def tuft(p, n, L, w, col, fall, lift=.42, tip=None, bone=None, thick=.36, border=.55, nn=3, mirror=True):
    """Прядь: корень на теле, выгибается наружу и падает по fall. Длина и наклон чуть случайные, чтобы шерсть не была чешуёй."""
    L = max(.8, min(L * rnd.uniform(.82, 1.2), p[2] - .35)); f = A(*fall); f = unit(f - n * min(0, f @ n)); s = np.cross(n, f) * rnd.uniform(-.16, .16) * (1 if mirror else 0); g = f * .72 + n * lift + s
    m.lock([p - n * .25 - f * L * .14, p + g * L * .55, p + (f + s * 2) * L + n * lift * .3 * L], w, w * thick, tuple(n), [col, tip or col], bone or wt(p), 'fur', n=nn, prof=shag, border=border if tip else None, zig=.12 * w if tip else 0, mirror=mirror)
def ring(c, ax, L, w, col, count, half=0, tip=None, lift=.4, bone=None, r=3.4, skip=None, up=(0, -1, 0), fall=None):
    """Ярус вокруг руки или ноги: корни находятся лучом от оси наружу."""
    c, ax = A(*c), unit(A(*ax)); e = unit(A(*up) - ax * (A(*up) @ ax)); x = np.cross(ax, e); T = np.linspace(.3, r, 70)
    for i in range(count):
        a = 2 * math.pi * (i + .5 * half) / count; o = e * math.cos(a) + x * math.sin(a); g = math.degrees(math.atan2(math.sin(a), math.cos(a)))
        h = b.field(c + o * T[:, None])
        if not (h > 0).any() or (skip and skip(o)): continue
        tuft(c + o * T[np.argmax(h > 0)], o, L(o) if callable(L) else L, w, col, fall or tuple(ax), lift, tip, bone)

# ---------- мех ярусами: таз, полы плаща, спина, горб, плечи ----------
def tier(z, count, L, w, col, a0=0, a1=180, half=0, tip=None, cy=.5, lift=.42, sweep=.25, bone=None):
    """Ярус плаща вокруг туловища. Углы: 0 вперёд, 90 вбок, 180 назад."""
    for i in range(count + 1):
        a = a0 + (a1 - a0) * (i + .5 * half) / count
        if a > a1 + .1: continue
        a = a if abs(a - 180) < 1 or a < 1 else min(176, a + rnd.uniform(-4, 4)); r = math.radians(a); o = A(math.sin(r), -math.cos(r), 0); o = A(0, o[1], 0) if abs(o[0]) < .02 else o; zz = z + rnd.uniform(-.45, .45)
        T = np.linspace(.5, 8, 130); h = b.field(A(0, cy, zz) + o * T[:, None]); j = np.argmax(h > 0)
        if not (h > 0).any() or T[j] > 6.4: continue
        p = A(0, cy, zz) + o * T[j]; l = L(a) if callable(L) else L; mid = abs(o[0]) < .02; n = o
        tuft(p, n, l, w, col, (0, sweep, -1), lift, tip, bone(p) if callable(bone) else bone, mirror=not mid)
cape = lambda p: {'CapeL': .7, 'Body': .3} if p[1] > 1 and p[0] > .3 else 'Body'
tier(6.4, 6, 2.9, 1.15, 'FurM', 90, 180, 0, 'Fur', cy=3.6, bone=cape, lift=.62)
tier(8.3, 6, 3.7, 1.2, 'FurM', 84, 180, 1, None, cy=2.8, bone=cape, lift=.6)
tier(10.2, 7, 4.2, 1.2, 'Fur', 78, 180, 0, None, cy=1.6, bone=lambda p: cape(p) if p[1] > 4 else wt(p), lift=.56)
tier(12.0, 8, 4.2, 1.15, 'FurM', 80, 180, 1, 'Fur', cy=.4, lift=.55)
tier(13.9, 8, 4.0, 1.08, 'Fur', 90, 180, 0, None, cy=-.2, lift=.5)
for r_, (y, col) in enumerate(((-3.0, 'Fur'), (-1.7, 'FurM'), (-.4, 'Fur'), (.9, 'Fur'), (2.2, 'FurM'), (3.5, 'Fur'))):       # загривок: пряди назад
    for i in range(5):
        x = (i + (.5 if r_ % 2 else 0)) * 1.05; p, n = hit((x, y, 19), (0, 0, -1))
        if p is None: continue
        L = 3.0 - .12 * i; g = A(.12 * x, 1, -.05); pts = [p - n * .3 - g * .4, p + n * .55 * L * .75 + g * L * .4, p + n * .22 * L + g * L]
        m.lock(pts, .92, .34, tuple(n), [col, 'Fur'], wt(p), 'fur', n=3, prof=shag, border=.6, zig=.1, mirror=x > .1)
# плечи и руки
ax1 = A(2.0, .3, -3.6)
for t, L, w, c, tip, n_, h in ((-.1, 3.8, 1.05, 'Fur', None, 9, 0), (.35, 3.7, 1.02, 'FurM', 'Fur', 9, 1), (.85, 3.4, .98, 'Fur', None, 9, 0)):
    ring(A(6.5, -1.9, 11.9) + ax1 * t, ax1, L, w, c, n_, h, tip, .42, r=4, fall=(.25, .05, -1))
ax2 = A(-.5, -1.55, -2.7)
for t, L, w, c, tip, n_, h in ((-.05, lambda o: 3.0 + 1.0 * max(0, o[1]), .92, 'FurM', None, 9, 0), (.5, lambda o: 2.7 + 1.4 * max(0, o[1]), .92, 'Fur', None, 9, 1), (1.0, lambda o: 2.0 + 1.9 * max(0, o[1]), .86, 'FurM', 'Fur', 9, 0)):
    ring(A(8.3, -2.2, 7.4) + ax2 * t, ax2, L, w, c, n_, h, tip, .46, r=3.4, fall=(-.1, 0, -1))
# ноги
for z, X, L, c in ((14.6, (1.4, 2.7, 4.0, 5.3), 3.3, 'FurM'), (13.0, (2.2, 3.5, 4.8), 3.4, 'Fur'), (11.3, (2.9, 4.2, 5.4), 3.2, 'FurM')):       # грива спереди: закрывает стык шеи, груди и плеч
    for x in X:
        p, n = hit((x, -14, z), (0, 1, 0), 24)
        if p is not None and p[1] < 2: tuft(p, n, L, 1.0, c, (.12, -.15, -1), .4, 'Fur' if c == 'FurM' else None)
ring((2.9, 3.8, 5.4), (1.2, -1.5, -2.1), 3.0, .95, 'FurM', 9, 0, 'Fur', .35, r=3.2)
ring((3.6, 3.0, 3.8), (.1, .4, -1), 2.7, .85, 'Fur', 9, 1, None, .4, r=2.6)

# ---------- кулаки и ступни ----------
def fist(cx=FX, y0=FY, k=FK):
    '''Сжатая кисть: четыре пальца стоят на костяшках, в щелях светится лёд. Когти спрятаны в ладони и видны, когда она раскрыта.'''
    ring = lambda p, q, d: [p + (A(1, 0, 0) * .8 * math.cos(a) + unit(np.cross(A(1, 0, 0), d)) * math.sin(a)) * q * k for a in [math.pi * (2 * s + 1) / 6 for s in range(6)]]
    for i, c in enumerate('ABCD'):
        P = knuckles(i); a, b = f'Fingers{c}L', f'Fingers{c}L2'
        R = [[A(v[0], v[1], max(v[2], .02)) for v in ring(p, q, unit(P[min(4, j + 1)] - P[max(0, j - 1)]))] for j, (p, q) in enumerate(zip(P, [.5, .57, .5, .44, .36]))]
        m.loft(R, ['Skin', 'SkinL', 'Skin', 'SkinD'], [{'ArmL3': 1.0}, {'ArmL3': .5, a: .5}, {a: .5, b: .5}, {b: 1.0}, {b: 1.0}], 'hands')
        m.lock([P[4] - A(0, .5, 0), P[4] + A(0, .75, .1), P[4] + A(0, 1.5, 1.0)], .36, .4, (1, 0, 0), ['HornL', 'IceL'], b, 'hands', n=4, sides=5, w0=1, peak=.1, border=.5)
    for i, (a, c) in enumerate(zip(FT, FT[1:])):
        x = cx + (a + c) / 2 * k; f, g = 'Fingers%sL' % 'ABCD'[i], 'Fingers%sL' % 'ABCD'[i + 1]; Q = [A(x, y0 - .2, 2.32 * k), A(x, y0 - 1.35 * k, 2.02 * k), A(x, y0 - 2.0 * k, 1.35 * k), A(x, y0 - 1.95 * k, .55 * k)]
        m.loft([[Q[0]]] + [[q + A(-.13, 0, 0), q + unit(q - A(x, y0 - .8, .9)) * .16, q + A(.13, 0, 0), q - unit(q - A(x, y0 - .8, .9)) * .5] for q in Q[1:3]] + [[Q[3]]], ['Glow'], [{'ArmL3': 1.0}, {'ArmL3': .8, f: .1, g: .1}, {'ArmL3': .1, f: .45, g: .45}, {f: .5, g: .5}], 'crack')
    m.lock([(cx - 1.7 * k, y0 + .3, 1.5 * k), (cx - 2.0 * k, y0 - .6 * k, 1.0 * k), (cx - 1.55 * k, y0 - 1.35 * k, .62 * k)], .5 * k, .44 * k, (1, 0, 0), ['SkinL'], [('FingersTL', 0), ('FingersTL2', .5)], 'hands', n=5, sides=6, prof=lambda s: 1 - .5 * s ** 2)
    m.lock([(cx - 1.62 * k, y0 - 1.15 * k, .66 * k), (cx - 1.3 * k, y0 - 1.5 * k, .5 * k), (cx - .85 * k, y0 - 1.35 * k, .5 * k)], .3, .3, (0, 0, 1), ['HornL', 'IceL'], 'FingersTL2', 'hands', n=4, sides=5, w0=1, peak=.1, border=.5)
    # подушечки ладони: в кулаке их закрывают пальцы
    for x, y, r, q in ((.1, -.05, 1.0, 7), (-1.0, -1.05, .42, 6), (-.3, -1.22, .44, 6), (.42, -1.22, .44, 6), (1.08, -1.05, .4, 6)):
        m.rock([(r * 1.15 * math.cos(-2 * math.pi * i / q), r * math.sin(-2 * math.pi * i / q)) for i in range(q)], .32, (cx + x * k, y0 + y * k + .2, .74 if r > .9 else 1.36), (180, 0, 0), 'ArmL3', 'hands', ('HornL', 'HornL', 'HornL'), 1, .72, (0, 0), .5)
fist()
m.under('Skin', [(-7.6, 3.6), (-3.0, 3.0)], (4.5, 10, -7.6, -3.0))
m.paw('LegL3', (3.8, 3.4), 2.7, 2.3, 1.15, 'Skin', None, toes=4, spread=20)
for x, y in ((2.95, 1.25), (3.55, 1.02), (4.2, 1.06), (4.8, 1.36)): m.lock([(x, y + .3, .55), (x * 1.02, y - .25, .6), (x * 1.03, y - .6, .06)], .2, .2, (1, 0, 0), ['HornL'], 'LegL3', 'claws', n=3, w0=.95, peak=.15)
m.under('Skin', [(1.4, 1.35), (5.6, 1.6)], (2.0, 5.6, 1.4, 6.4))
# голая грудь и живот
for g in ([(-3.5, 9.0), (0, 8.4), (3.5, 9.0), (3.3, 12.6), (-3.3, 12.6)], [(-2.6, 5.4), (2.6, 5.4), (3.3, 9.1), (0, 8.5), (-3.3, 9.1)]):
    q = [(p[0], p[1]) for p in g]
m.poly('Skin', [(0, 8.6), (3.4, 9.2), (3.9, 11.4), (3.0, 13), (0, 13)], 'front', far=-1.0)
m.poly('Skin', [(0, 5.4), (1.9, 5.8), (2.9, 7.6), (3.4, 9.2), (0, 8.6)], 'front', far=1.0)

# ---------- лёд ----------
def crack(P, w, bone=None, group='crack', color='Glow', from_=(0, -1, 0), mirror=True):
    """Светящаяся трещина: ломаная по поверхности, видимой со стороны from_."""
    R, W = [], []; d = -unit(A(*from_)); C = []
    for q in P:
        p, n = hit(A(*q) - d * 9, d)
        if p is not None: C.append((p, n))
    if len(C) < 3: return
    for i, (p, n) in enumerate(C):
        t = unit(C[min(len(C) - 1, i + 1)][0] - C[max(0, i - 1)][0]); s = unit(np.cross(t, n)); k = w * (0 if i in (len(C) - 1,) else (.5 if i == 0 else 1.0 if i % 2 else .7))
        R.append([p + n * .02] if k == 0 else [p - s * k - n * .12, p + n * .1, p + s * k - n * .12]); W.append(bone and {bone: 1.0} or wt(p))
    m.loft(R, [color], W, group, mirror=mirror)
crack([(1.0, 0, 6.2), (1.9, 0, 7.3), (1.8, 0, 8.1), (3.0, 0, 9.0), (3.0, 0, 9.8), (4.0, 0, 10.8)], .3); crack([(1.85, 0, 7.9), (.9, 0, 8.7), (1.0, 0, 9.5), (.3, 0, 10.3)], .22); crack([(2.9, 0, 9.1), (3.7, 0, 8.6), (4.1, 0, 7.8)], .2); crack([(1.8, 0, 7.2), (2.6, 0, 6.8), (2.7, 0, 6.0)], .18)
crack([(6.2, 0, 4.4), (7.0, 0, 3.9), (6.7, 0, 3.3), (7.5, 0, 2.9), (7.2, 0, 2.3)], .2); crack([(8.4, 0, 4.3), (7.8, 0, 3.8), (8.2, 0, 3.3), (7.7, 0, 3.0)], .15)      # запястья, уходит к костяшкам
# ледники на плечах
plate = lambda s: .62 + .38 * math.sin(math.pi / 2 * s / .45) if s < .45 else 1 - .75 * ((s - .45) / .55) ** 1.6
for P, w, up, c in (([(4.2, -.4, 15.3), (7.0, 1.6, 16.0), (8.6, 2.0, 12.4)], 1.9, (.3, .5, 1), 'Ice'), ([(4.0, -2.9, 15.0), (6.6, -5.6, 15.4), (7.4, -5.3, 11.6)], 1.75, (.2, -.7, 1), 'Ice'), ([(3.9, -1.8, 15.6), (8.6, -2.2, 17.0), (10.2, -2.1, 12.2)], 2.1, (.5, 0, 1), 'Ice')):
    m.lock(P, w, .42, up, ['IceD', c, 'IceL'], 'ArmL1', 'pad', n=5, sides=6, prof=plate, border=(.2, .8), zig=.22)
    q = [_bez([A(*p) for p in P], t) + unit(A(*up)) * .42 for t in (.18, .45, .74)]; q[1] = 2 * q[1] - (q[0] + q[2]) / 2; m.lock(q, w * .62, .34, up, ['Ice', 'IceL'], 'ArmL1', 'pad', n=4, sides=6, prof=plate, border=.6, zig=.2)      # второй слой
for at, d, l, w, nk in (((5.6, -2.0, 15.0), (.4, -.1, 1), 5.4, 1.15, .42), ((7.6, -2.2, 14.4), (.95, -.05, .8), 5.0, .95, .45), ((4.4, -1.4, 15.0), (-.02, .1, 1), 3.8, .7, .55), ((6.4, .2, 14.6), (.5, .6, .9), 4.2, .85, .45), ((6.9, -4.2, 14.0), (.55, -.75, .75), 3.2, .7, .5), ((9.0, -2.0, 13.2), (1, .1, .25), 3.0, .6, .5)):
    m.crystal(at, d, l, w, ('Ice', 'IceL'), 'ArmL1', 'pad', sides=5, neck=nk)
for x, y, z, l in ((9.5, -3.4, 12.7, 1.6), (9.9, -2.3, 12.3, 2.6), (9.5, -1.0, 12.8, 1.9), (8.2, -5.1, 12.3, 1.7), (7.2, -5.4, 12.0, 2.3), (6.3, -5.3, 12.5, 1.5)): m.lock([(x, y, z + .5), (x + .05, y, z - l * .4), (x, y, z - l)], .3, .3, (1, 0, 0), ['Ice', 'IceL'], 'ArmL1', 'pad', n=2, sides=5, w0=1, peak=.05)
for at, d, l, w in (((8.9, -.6, 8.4), (.55, .8, .35), 3.0, .62), ((9.3, -1.2, 6.9), (.9, .5, .1), 2.4, .52), ((8.6, -.4, 6.9), (.25, 1, .0), 2.2, .5)): m.crystal(at, d, l, w, ('Ice', 'IceL'), 'ArmL2', 'pad', sides=5, neck=.5)      # локти
for y, l, w, bn in ((-.6, 3.6, .85, 'Chest'), (1.4, 4.2, .95, 'Chest'), (3.4, 3.4, .8, 'Body'), (5.2, 2.5, .62, 'Body')):       # хребет: горная гряда вдоль спины
    p, n = hit((0, y, 20), (0, 0, -1), 20); m.crystal(p + n * .7, (0, .55, 1), l, w, ('Ice', 'IceL'), bn, 'ridge', sides=5, neck=.42, mirror=False)
    p, n = hit((1.5, y + .7, 20), (0, 0, -1), 20); m.crystal(p + n * .9, (.42, .7, .9), l * .72, w * .72, ('IceD', 'Ice'), bn, 'ridge', sides=5, neck=.45)

# ---------- голова около нуля ----------
h = Body()
h.ball('Head', (0, .05, .35), (.86, .9, .84), k=.2).ball('Head', (0, .25, .85), (.6, .7, .6), k=.3)
h.limb('Head', (0, -.86, .4), (.74, -.58, .5), .25, .2, .16).ball('Head', (.66, -.5, -.1), (.3, .36, .34), k=.2)
h.ball('Head', (0, -.92, -.22), (.6, .5, .34), k=.2).ball('Head', (0, -1.3, -.02), (.3, .2, .17), k=.12).limb('Head', (0, -1.0, .2), (0, -1.28, .02), .17, .2, .12)
h.carve((.44, -1.03, .13), (.36, .24, .2), rot=(0, 20, 20), k=.1).carve((.13, -1.5, -.06), (.07, .12, .06), k=.04).carve((0, -.75, -.72), (.62, .75, .26), k=.06)
V, F = h.mesh((0, -1.7, -.9), (1.2, 1.3, 1.7), .05, 900); m.body(V, F, [{'Head': 1.0}] * len(V), 'Skin', 'head')
j = Body()
j.chain('Jaw', [(.62, -.05, -.62), (.58, -.72, -.98), (.32, -1.16, -1.1), (0, -1.26, -1.12)], [.2, .24, .25, .25], .12).ball('Jaw', (0, -.62, -1.04), (.56, .62, .17), rot=(14, 0, 0), k=.15)
V, F = j.mesh((0, -1.8, -1.6), (1.1, .4, -.3), .05, 420); m.body(V, F, [{'Jaw': 1.0}] * len(V), 'Skin', 'jaw')
g = Body(); g.ball('Head', (0, -.3, -.5), (.56, .5, .4)); V, F = g.mesh((0, -.9, -1), (.7, .4, 0), .07, 90); m.body(V, F, [{'Head': 1.0}] * len(V), 'Mouth', 'head')
m.sheet([(.55, .05, -.4), (.57, -.85, -.42), (.55, -.7, -1.0), (.57, -.1, -.68)], .06, 'Mouth', [{'Head': 1.0}, {'Head': 1.0}, {'Jaw': 1.0}, {'Jaw': 1.0}], 'jaw')       # щека изнутри: при рёве нет щели
m.lock([(0, -.2, -.84), (0, -.75, -.72), (0, -1.05, -.98)], .3, .1, (0, 0, 1), ['Mouth'], 'Jaw', 'jaw', n=3, w0=.9, peak=.3, mirror=False)
m.decal('SkinL', (0, -1.4, .2), (0, -1, .5), [(-.3, -.3), (.3, -.3), (.34, .1), (.12, .5), (-.12, .5), (-.34, .1)], 'head', depth=1.2, both=False)
m.decal('Dark', (0, -1.5, -.03), (0, -1, 0), [(-.3, -.12), (.3, -.12), (.33, .07), (.2, .17), (-.2, .17), (-.33, .07)], 'head', depth=.6, both=False)
EYE = ((.43, -.95, .13), (.4, -1, .02)); Z = 1.32
m.decal('Dark', *EYE, [(x * Z, y * Z) for x, y in [(-.36, -.17), (-.12, -.26), (.24, -.14), (.42, .2), (.2, .3), (-.22, .1)]], 'head', depth=.8)
m.decal('GlowEye', *EYE, [(x * Z, y * Z) for x, y in [(-.21, -.07), (0, -.16), (.2, -.05), (.3, .17), (.1, .17), (-.14, .05)]], 'head', depth=.8)
m.decal('Dark', *EYE, [(x * Z, y * Z) for x, y in [(.05, -.1), (.085, .02), (.075, .12), (.04, .02)]], 'head', depth=.8)
def lid(open_=95):
    """Веко: долька шара на кости LidL. Слеплено поднятым под бровь, поворот кости вниз на open_ градусов закрывает глаз."""
    d, o = unit(A(.4, -1, .02)), A(.4, -.62, .13); r = unit(np.cross(A(0, 0, 1), d)); r = r if r[0] > 0 else -r; u = unit(np.cross(d, r)); u = u if u[2] > 0 else -u; T = np.radians(np.linspace(8, 172, 8)); G = [math.radians(g + open_) for g in (-42, -24, -4, 18, 42, 66)]
    P = lambda g, t, q: o + (r * math.cos(t) * 1.28 + (d * math.cos(g) + u * math.sin(g)) * math.sin(t)) * q
    for i in range(5):
        for j in range(7):
            q = np.array([P(G[i], T[j], LID), P(G[i], T[j + 1], LID), P(G[i + 1], T[j + 1], LID), P(G[i + 1], T[j], LID)]); n = np.cross(q[1] - q[0], q[2] - q[0]); q = q if n @ (q.mean(0) - o) > 0 else q[::-1]
            for t in ((0, 1, 2), (0, 2, 3)):
                for s in (1, -1): Z_ = q[list(t)] * A(s, 1, 1); m.t.append(['SkinD' if i == 0 else 'SkinL', Z_ if s > 0 else Z_[[0, 2, 1]], [{side('LidL', s < 0): 1.0}] * 3, 'brow'])
LID = .5
lid()
m.lit = lambda p: .62 if abs(abs(p[0]) - FX) < 2.6 and p[1] < FY + 1.9 and p[2] < 1.7 and p[1] > FY - 2.7 else 0     # в кулаке ладонь и пальцы запеклись бы чёрными
def scar(P, w, up=(0, -1, .1)):       # светящийся шрам через глаз, только слева
    Q = []
    for x, z in P: T = np.linspace(-2, 0, 200); d = h.field(np.stack([T * 0 + x, T, T * 0 + z], 1)); Q.append(A(x, T[np.argmax(d < 0)] - .02, z))
    m.loft([[Q[0]]] + [[q + A(-w * k, .06, 0), q + A(0, -.05, 0), q + A(w * k, .06, 0)] for q, k in zip(Q[1:-1], (1, .7, 1, .6, .9))] + [[Q[-1]]], ['Glow'], [{'Head': 1.0}] * len(Q), 'brow', mirror=False)
scar([(.62, -.08), (.68, -.2), (.6, -.3), (.66, -.42)], .05)
m.lock([(.0, -1.08, .22), (.42, -1.2, .43), (1.12, -.58, .98)], .23, .19, (.2, -.6, .75), ['SkinD'], [('BrowL', 0)], 'brow', n=4, w0=.8, peak=.35)
for x, y, z, l, w, bn, s in ((.42, -1.22, -.4, .74, .14, 'Head', -1), (.09, -1.36, -.44, .22, .085, 'Head', -1), (.26, -1.32, -.44, .28, .09, 'Head', -1), (.62, -.9, -.38, .32, .1, 'Head', -1), (.52, -1.08, -.96, 1.12, .17, 'Jaw', 1), (.1, -1.26, -.98, .26, .09, 'Jaw', 1), (.29, -1.2, -.98, .36, .1, 'Jaw', 1), (.66, -.74, -.86, .4, .11, 'Jaw', 1)):
    m.lock([(x, y, z - .1 * s), (x + (.22 if l > 1 else .02), y - .12, z + l * .5 * s), (x + (.24 if l > 1 else .0), y + .04, z + l * s)], w, w, (0, 1, 0), ['Tooth'], bn, 'teeth', n=4 if l > .5 else 2, sides=5, prof=(lambda s: 1 - .7 * s ** 1.3) if l > .5 else (lambda s: 1 - .8 * s))
for P, w in (([(.3, -1.05, -.16), (.68, -1.0, -.12), (1.0, -.45, .1)], .13), ([(.2, -1.36, .0), (.46, -1.24, -.22), (.72, -.9, -.36)], .11), ([(.1, -1.24, .16), (.28, -1.22, .02), (.5, -1.12, -.12)], .08)): m.lock(P, w, w * .9, (.3, -1, .3), ['SkinL'], 'Head', 'brow', n=4, w0=.6)     # скулы и складки оскала
# уши-мех, бакенбарды клиньями, чёлка
for p, wd, c in (([(.82, -.4, .1), (1.5, -.5, .0), (2.15, .1, -.3)], .3, 'FurM'), ([(.8, -.42, -.15), (1.5, -.45, -.4), (2.0, .1, -.95)], .36, 'Fur'), ([(.72, -.42, -.4), (1.25, -.45, -.85), (1.6, .1, -1.6)], .34, 'FurM'), ([(.6, -.4, -.6), (.95, -.4, -1.2), (1.1, .15, -2.0)], .34, 'Fur'), ([(.85, -.3, .35), (1.3, -.6, .45), (1.75, -.3, .35)], .22, 'Fur')):
    m.lock(p, wd, .15, (.5, -.8, .1), [c], 'Head', 'ruff', n=4, prof=shag)
for P, w, c in (([(.02, -.66, 1.06), (.3, -1.16, 1.2), (.8, -1.14, 1.06)], .22, 'FurM'), ([(.3, -.62, 1.05), (.72, -1.08, 1.24), (1.3, -.72, 1.2)], .22, 'Fur'), ([(.1, -1.14, .54), (.3, -1.34, .7), (.62, -1.3, 1.0)], .11, 'Fur'), ([(.32, -1.14, .6), (.62, -1.28, .8), (.98, -1.1, 1.12)], .12, 'FurM'), ([(.58, -1.0, .7), (.95, -.98, .86), (1.35, -.6, 1.1)], .12, 'Fur')): m.lock(P, w, w * .5, (0, -.7, .7), [c], 'Head', 'ruff', n=4, prof=shag)       # чёлка на две стороны и седые брови
# бараньи рога: виток развёрнут к зрителю, кончик выходит вперёд
def ram(s):
    a = math.radians(128 - 400 * s); r = 1.06 - .62 * s ** .9; e = unit(A(.93, .36, 0)); return A(1.42, .2, .5) + e * r * math.cos(a) + A(0, 0, 1) * r * math.sin(a) + A(.25, -.95, .1) * s ** 1.4
m.pipe(ram, lambda s: .4 * (1 - s) ** .6 + .02, ['Horn', 'HornL', 'IceL'], 'Head', 'horns', n=28, sides=7, border=(.5, .8), zig=.05, wave=.09, mirror=True)
# корона: ледяной обод и семь зубцов
for x, y, z, dx, dy, l, w, nk in ((0, -.4, 1.15, 0, -.1, 3.15, .36, .4), (.36, -.3, 1.15, .18, -.08, 2.0, .25, .45), (.68, -.05, 1.05, .42, -.02, 2.5, .29, .4), (.62, .4, 1.1, .4, .3, 1.3, .22, .5), (.3, .62, 1.15, .14, .4, 1.7, .25, .45)): m.crystal((x, y, z), (dx, dy, 1), l, w, ('Ice', 'IceL'), 'Head', 'crown', sides=5, neck=nk, mirror=x > 0)
for a, k in ((0, .44), (42, .4), (84, .4), (126, .36), (168, .4)):
    t = math.radians(a); m.rock([(-.9, -.6), (.8, -.7), (1.0, .4), (.1, .9), (-.95, .5)], .5, (.78 * math.sin(t), .12 - .72 * math.cos(t), 1.12), (90 - 20, 0, a), 'Head', 'crown', ('IceD', 'IceD', 'Ice'), k, .7, (0, 0), .4, mirror=a > 0)
m.badge('Glow', [[(0, -.2), (.13, 0), (0, .27), (-.13, 0)]], (0, -.86, 1.22), (0, -1, .35), thick=.14, bone='Head', group='crown')
# борода: мех, поверх него сосульки
for i, (x, y, z, l, w, c) in enumerate(((.0, -1.1, -1.0, 1.5, .3, 'Fur'), (.34, -1.02, -1.0, 1.35, .28, 'FurM'), (.62, -.7, -.92, 1.1, .28, 'Fur'), (.2, -.75, -1.02, 1.7, .3, 'FurM'))): z -= .26; m.lock([(x, y + .12, z + .1), (x * 1.1, y - .12, z - l * .45), (x * .9, y + .18, z - l)], w, .13, (0, -1, .1), [c], [('Jaw', 0), ('Beard', .3)], 'beard', n=4, w0=.8, mirror=x > 0)
for x, y, z, l, w in ((0, -1.3, -1.24, 1.8, .17), (.19, -1.28, -1.24, 1.1, .12), (.36, -1.18, -1.22, 1.5, .14), (.53, -1.0, -1.18, .9, .12), (.68, -.74, -1.08, 1.15, .13)): m.lock([(x, y, z), (x * 1.04, y - .02, z - l * .5), (x, y + .08, z - l)], w, w, (1, 0, 0), ['Ice', 'IceL'], [('Jaw', 0), ('Beard', .35)], 'beard', n=4, sides=5, w0=1, peak=.05, border=.55, mirror=x > 0)
m.place(('head', 'jaw', 'brow', 'teeth', 'ruff', 'horns', 'crown', 'beard'), HEAD, (PITCH, 0, 0), K)
shots(m, face=(A(0, -8.5, 11.3), 5.4))
