"""Морж-гора, великан снежного мира. Спит под снегом у дороги: издалека это холм с ёлками, вблизи холм встаёт.
Силуэт: груша. Огромное пузо, грудь поднята на ластах, голова маленькая для такой туши, но усы и бивни видны за километр.
Варианты были: морж стоймя (не понятно, чем бьёт), лежащая колбаса (нет замаха), полусидя на ластах (взят: из этой позы он и встаёт, и падает пузом).
Главное: 1) усы-подушки со щетиной и два тупых бивня; 2) складки жира на шее и груди; 3) снежная шапка на спине с тремя ёлками.
Кости сверх обычных: BellyC и FlankL ходят от дыхания и плющатся при шлепке, LidL веки, BrowL снежные брови, EyeL зрачки, PadL усы, CheekL щёки, TreeA..C ёлки,
Mound сугроб-кольцо вокруг лунки и WaveL снежный вал от удара: они стоят на земле отдельно от тела."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
EYE = A(1.18, -4.62, 9.02); ER = .43
m = Model('giant_walrus', dict(Main='#b8644c', Deep='#8d4146', Belly='#eda584', Muz='#ffd6b0', Nose='#5b2740', Dark='#24122c', White='#ffffff', Tusk='#fffae2', Mouth='#b0305a', Snow='#f6fbff', SnowD='#b7d6f6', Tree='#2f9a78', TreeD='#1f6b66', Trunk='#7a4a3c', Ice='#7ed6f7', Glow='#ffffff'), {
 'Body': (None, (0, 2.6, 2.6), (0, -.6, 3.4)), 'Hip': ('Body', (0, 3.4, 2.4), (0, 6.2, 1.7)), 'Tail': ('Hip', (0, 6.2, 1.6), (0, 8.2, .9)), 'Tail2': ('Tail', (0, 8.2, .85), (0, 9.4, .6)), 'FlukeL': ('Tail2', (.4, 9.0, .6), (2.6, 11.2, .4)),
 'BellyC': ('Body', (0, -1.0, 2.2), (0, -2.6, 1.6)), 'FlankL': ('Body', (2.6, 1.0, 2.4), (3.6, 1.0, 1.8)),
 'Chest': ('Body', (0, -.6, 3.6), (0, -1.9, 5.6)), 'Chest2': ('Chest', (0, -1.9, 5.6), (0, -2.8, 7.2)), 'Neck': ('Chest2', (0, -2.7, 7.2), (0, -3.3, 8.4)), 'Head': ('Neck', (0, -3.2, 8.4), (0, -5.6, 8.6)),
 'Jaw': ('Head', (0, -3.9, 7.6), (0, -5.4, 7.0)), 'PadL': ('Head', (.5, -4.9, 8.1), (1.1, -5.9, 7.9)), 'CheekL': ('Head', (1.3, -4.0, 8.0), (2.0, -4.2, 7.8)), 'BrowL': ('Head', (.8, -4.7, 9.5), (1.6, -4.5, 9.6)), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(0, -.4, 0))), 'EyeL': ('Head', tuple(EYE), tuple(EYE + A(0, -.4, 0))),
 'FlipL1': ('Chest', (2.7, -1.7, 4.6), (4.3, -2.3, 2.5)), 'FlipL2': ('FlipL1', (4.3, -2.3, 2.5), (4.7, -3.0, .6)), 'FlipL3': ('FlipL2', (4.7, -3.0, .6), (6.2, -4.9, .25)),
 'Mound': (None, (0, 1.5, 0), (0, 1.5, 1)), 'WaveL': (None, (0, -1.5, 0), (0, -1.5, 1)),
 'TreeA': ('Body', (.3, .7, 6.4), (.3, .9, 9)), 'TreeB': ('Hip', (-1.5, 3.3, 5.0), (-1.7, 3.6, 7)), 'TreeC': ('Hip', (1.3, 5.0, 3.9), (1.4, 5.3, 5.4))}, gait='walk')
m.flat = .004      # большие гладкие бока: слитые грани давали бы длинные щепки
one = lambda n: {n: 1.0}

# ---------- туша: валики жира один на другом ----------
b = Body()
b.ball('Hip', (0, 4.3, 2.5), (2.9, 2.6, 2.45), k=.9).ball('Hip', (0, 6.2, 1.75), (2.0, 1.9, 1.65), k=.8).limb('Tail', (0, 6.9, 1.4), (0, 8.5, .8), 1.15, .62, .5).limb('Tail2', (0, 8.5, .8), (0, 9.3, .62), .62, .5, .3)
b.ball('Body', (0, 1.6, 3.25), (3.6, 2.9, 3.05), k=.9)
b.ball('BellyC', (0, -1.5, 2.35), (3.05, 2.15, 2.25), k=.5).ball('FlankL', (2.3, 1.2, 2.2), (1.95, 2.7, 2.05), k=.7)
b.ball('Chest', (0, -1.0, 4.5), (3.35, 2.35, 2.0), rot=(24, 0, 0), k=.6).ball('Chest', (1.45, -2.3, 4.3), (1.6, 1.2, 1.5), rot=(20, 0, 14), k=.5)
b.ball('Chest2', (0, -2.0, 6.2), (2.85, 2.05, 1.35), rot=(24, 0, 0), k=.28).ball('Neck', (0, -2.7, 7.5), (2.35, 1.8, 1.05), rot=(22, 0, 0), k=.24)
b.ball('FlipL1', (2.9, -1.7, 4.3), (1.5, 1.45, 1.7), k=1.0).limb('FlipL1', (3.2, -1.9, 3.9), (4.3, -2.3, 2.4), 1.25, .95, .8).limb('FlipL2', (4.3, -2.3, 2.4), (4.75, -3.0, .85), .92, .72, .3)
# голова: лоб, скулы, подбородок
b.ball('Head', (0, -3.55, 8.75), (1.75, 1.6, 1.45), k=.22).ball('Head', (0, -4.35, 8.35), (1.55, 1.0, .95), k=.4).ball('CheekL', (1.25, -3.95, 7.95), (.78, .95, .8), k=.35)
b.carve((1.3, -4.98, 9.02), (.46, .36, .44), k=.2).slab((0, 0, .03), (0, 0, -1), .06)
V, F = b.mesh((0, -6.2, -.2), (6.4, 10, 11), .14, 1880); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .5), 'Main')
def hit(o, d, far=16):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); h = b.field(o + d * T[:, None]); j = np.argmax(h < 0)
    if not (h < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
wt = lambda p: b.weights(p[None], .6)[0]
# пузо светлое, граница зубцами
m.under('Belly', [(-1.0, 1.7), (-.2, 2.0), (.8, 2.5), (1.8, 1.7), (2.8, 1.9), (3.8, 1.2), (4.8, 1.3), (5.8, .8), (7.2, .8), (8.4, .5)], (-.35, 3.0))
m.poly('Belly', [(-.4, -.2), (1.7, -.2), (2.5, 1.3), (2.75, 3.0), (2.5, 4.5), (1.9, 5.9), (1.2, 7.0), (-.4, 7.5)], 'front', far=-.9)
for z, w_ in ((3.05, 2.5), (4.05, 2.4), (5.35, 2.0), (6.72, 1.75)): m.poly('Deep', [(0, z - .1), (w_, z + .12), (w_ + .5, z + .42), (w_, z + .34), (0, z + .08)], 'front', far=-.8, only=('Belly', 'Main'))     # складки
for y, z, s in ((-.2, 5.4, .55), (1.1, 4.6, .7), (2.2, 5.0, .5), (2.9, 3.6, .62), (4.4, 3.4, .5), (.5, 3.3, .45), (5.6, 2.5, .4), (1.9, 3.0, .36)): m.poly('Deep', [(y - s, z), (y - s * .4, z + s * .62), (y + s * .6, z + s * .5), (y + s, z - s * .1), (y + s * .2, z - s * .6)], 'side', near=2.0, only=('Main',))      # пятна на боках

# ---------- ласты: пять пальцев под кожей ----------
def flip(o, bn, L, dirs, w, th, group, c=('Main', 'Deep')):
    for i, (a, k) in enumerate(dirs):
        t = math.radians(a); d = A(math.sin(t), -math.cos(t), 0) if group == 'flip' else A(math.sin(t), math.cos(t), 0); p = A(*o)
        m.lock([p - d * .4 + A(0, 0, .12), p + d * L * k * .55 + A(0, 0, .18), p + d * L * k - A(0, 0, .2)], w, th, (0, 0, 1), [c[0], c[1]], bn, group, n=5, sides=6, prof=lambda s: .8 + .3 * s if s < .85 else .68, border=.93)
flip((4.8, -3.0, .5), 'FlipL3', 3.3, ((-6, .86), (14, 1.0), (34, 1.04), (54, .96), (76, .78)), .74, .34, 'flip')
b2 = Body(); b2.ball('FlipL3', (5.1, -3.5, .42), (1.1, 1.0, .5), rot=(0, 0, 35)); V, F = b2.mesh((3.5, -5, -.2), (7, -2, 1.3), .12, 110); V = V[:]; keep = [f for f in F if all(V[i][0] > 0 for i in f)]
for s in (1, -1):
    q = V * A(s, 1, 1); m.body(q, [f if s > 0 else f[::-1] for f in keep], [one(side('FlipL3', s < 0))] * len(V), 'Main', 'flip')
flip((.45, 8.9, .5), 'FlukeL', 2.9, ((12, .8), (30, 1.0), (48, 1.0), (66, .8)), .6, .26, 'fluke')

# ---------- морда ----------
def ballm(c, r, col, bn, group, n=(7, 10), rot=(0, 0, 0), cut=None, mirror=True):
    """Гранёный шар кольцами вдоль -Y. cut: доля шара (веко)."""
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0] * (cut or 1); y, k = -math.cos(a), math.sin(a)
        G.append([A(*c)] * 0 + ([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])]))
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
D = unit(A(.42, -1, .02)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'Head', 'eye', (6, 10), (0, 0, 22))
disc = lambda k, a0, x=0, z=0, n=9: [[EYE + (D * math.cos(g) + (X * math.cos(a) + U * math.sin(a)) * math.sin(g) + X * x + U * z) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + (D + X * x + U * z) * ER * k]]
m.loft(disc(1.05, 46), ['Dark'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.1, 15, -.24, .28, 6), ['Glow'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.12, 8, .26, -.24, 5), ['Glow'], [one('EyeL')] * 3, 'eye')      # зрачок и блики. Блики светятся: без второй сетки Roblox при загрузке не создаёт RootPart
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .1) for a in np.linspace(0, math.pi, 8)] for g in np.radians([-88, -58, -28, 2, 24])], ['Deep', 'Main', 'Main', 'Deep'], [one('LidL')] * 5, 'eye')      # веко
m.lock([(.62, -5.05, 9.52), (1.25, -5.15, 9.95), (2.15, -4.3, 9.72)], .34, .27, (.2, -.5, .85), ['Snow', 'SnowD'], 'BrowL', 'brow', n=5, sides=6, border=.62, zig=.07, w0=.6, peak=.4)
m.lock([(.75, -4.75, 9.75), (1.35, -4.85, 10.25), (2.1, -4.1, 10.2)], .22, .2, (.2, -.4, .9), ['SnowD'], 'BrowL', 'brow', n=4, sides=5)
# усы: две подушки, на них щетина рядами
ballm((.82, -5.25, 8.0), (.98, .92, .8), ['Muz'] * 6, 'PadL', 'pad', (7, 11), (-8, 0, 12))
ballm((0, -5.75, 8.62), (.62, .42, .36), 'Nose', 'Head', 'nose', (5, 8), (-14, 0, 0), mirror=False)
m.lock([(.18, -6.14, 8.62), (.3, -6.2, 8.56), (.46, -5.95, 8.5)], .08, .1, (0, 0, 1), ['Dark'], 'Head', 'nose', n=3)
for r_, (z, n_, L) in enumerate(((8.22, 4, 1.5), (7.92, 5, 1.8), (7.62, 4, 1.6))):
    for i in range(n_):
        a = math.radians(4 + (i + .4 * (r_ % 2)) * 78 / n_); o = A(.82 + .94 * math.sin(a), -5.25 - .88 * math.cos(a), z); d = unit(A(math.sin(a) * .9 + .15, -math.cos(a) * .8, .1 - .32 * r_))
        m.lock([o - d * .1, o + d * L * .5, o + d * L * .92 - A(0, 0, L * .42)], .085, .085, (0, 0, 1), ['Deep', 'Nose'], 'PadL', 'whisk', n=4, sides=4, border=.5, prof=lambda s: 1 - .75 * s ** 1.4)
# бивни: толстые, с круглым концом
m.lock([(.72, -5.35, 7.75), (.98, -5.85, 6.2), (.8, -5.55, 4.75)], .36, .36, (1, 0, 0), ['Tusk'], 'Head', 'tusk', n=7, sides=8, prof=lambda s: 1 - .42 * s if s < .86 else (.64 - 1.9 * (s - .86)))
# челюсть
j = Body(); j.ball('Jaw', (0, -4.75, 7.3), (1.02, 1.05, .52), rot=(10, 0, 0)).ball('Jaw', (0, -5.35, 7.22), (.6, .5, .38), k=.2); V, F = j.mesh((0, -6.4, 6.3), (1.4, -3.4, 8.2), .1, 220); m.body(V, F, [one('Jaw')] * len(V), 'Muz', 'jaw')
ballm((0, -4.75, 7.62), (.82, .95, .3), 'Mouth', 'Head', 'mouth', (5, 9), mirror=False); m.lock([(0, -4.3, 7.62), (0, -5.1, 7.86), (0, -5.75, 7.6)], .46, .13, (0, 0, 1), ['Mouth'], 'Jaw', 'jaw', n=4, sides=6, mirror=False)
for x, y in ((.25, -5.72), (.55, -5.5)): m.lock([(x, y, 6.98), (x * 1.1, y - .12, 6.6), (x, y + .05, 6.2)], .13, .11, (0, 1, 0), ['Snow'], 'Jaw', 'jaw', n=3, sides=4)      # иней на подбородке

# ---------- снежная шапка на спине: из неё растут ёлки ----------
SN = [(-.7, .9, 'Chest'), (.5, 2.2, 'Body'), (2.0, 2.75, 'Body'), (3.6, 2.35, 'Hip'), (4.9, 1.75, 'Hip'), (5.9, .8, 'Hip')]; R, W = [], []
for i, (y, w_, bn) in enumerate(SN):
    top, bot = [], []
    for q in np.linspace(-1, 1, 9):
        ww = w_ * (1 + (.16 if (round((q + 1) * 4) + i) % 2 else -.1) * (abs(q) > .7)); p, n = hit((q * ww, y, 14), (0, 0, -1), 14)
        h = .62 * math.cos(q * 1.35) * (1 if 0 < i < len(SN) - 1 else .1) + .05; top.append(p + n * h); bot.append(p - n * .3)
    R.append(top + bot[::-1]); W.append(wt(hit((0, y, 14), (0, 0, -1), 14)[0]))
m.loft(R, ['Snow', 'Snow', 'Snow', 'Snow', 'Snow'], W, 'round_snow', mirror=False)
for x, y, l in ((2.35, .8, 1.0), (2.6, 2.4, 1.3), (2.2, 3.9, 1.0), (1.6, 5.0, .7)):        # сосульки по краю шапки
    p, n = hit((x, y, 14), (0, 0, -1), 14); m.lock([p + n * .3, p + n * .38 + A(.42, 0, -l * .5), p + A(.55, 0, -l)], .3, .16, tuple(n), ['Snow', 'Ice'], wt(p), 'snow', n=4, sides=5, border=.6, zig=.05)
def fir(bn, x, y, H, lean=0.0):
    p, _ = hit((x, y, 14), (0, 0, -1), 14); p = p + A(0, 0, .3); ring = lambda z, r_, f=0: [p + A(lean * z + r_ * (1 + .14 * (k % 2)) * math.cos(k * 2 * math.pi / 7 + f), r_ * (1 + .14 * (k % 2)) * math.sin(k * 2 * math.pi / 7 + f), z - .1 * H * (k % 2) * (r_ > .3)) for k in range(7)]
    m.loft([ring(-.4, .13 * H * .6), ring(.24 * H, .13 * H * .5)], ['Trunk'], [one(bn)] * 2, 'fir', mirror=False)
    for z0, r_, h in ((.2, .4, .42), (.44, .31, .36), (.68, .21, .32)): m.loft([[p + A(lean * z0 * H, 0, (z0 + .06) * H)], ring(z0 * H, r_ * H), ring((z0 + h * .55) * H, r_ * H * .5, .3), [p + A(lean * (z0 + h) * H, 0, (z0 + h) * H)]], ['TreeD', 'Tree', 'Snow'], [one(bn)] * 4, 'fir', mirror=False)
fir('TreeA', .3, .8, 3.0, .05); fir('TreeB', -1.5, 3.3, 2.3, -.1); fir('TreeC', 1.3, 5.0, 1.8, .08)
# ---------- снег на земле: кольцо вокруг лунки и вал, который расходится от шлепка ----------
def heap(o, n):       # рыхлый сугроб: пологий снаружи, комья по гребню, внутри засыпан, дна лунки не видно
    def ring(r, z, lump, turn=0): return [A(*o) + A(5.6 * r * q * math.sin(a), -7.6 * r * q * math.cos(a), z * (1 + lump * math.sin(5 * a + turn))) for a in np.linspace(0, 2 * math.pi, n, endpoint=False) for q in [1 + .09 * math.sin(3 * a + 1) + .05 * math.sin(7 * a + turn)]]
    return [ring(1.5, -.3, 0), ring(1.34, .3, .3), ring(1.16, .95, .22, 2), ring(.98, 1.3, .2, 4), ring(.8, 1.15, .1), ring(.45, .85, .05), [A(*o) + A(0, 0, .8)]]
SNOW = {}; key = lambda v: tuple(round(float(q), 2) for q in v)
MOUND = heap((0, 1.5, 0), 13)
for g_, tone in zip(MOUND, (.8, .9, .97, 1, .97, .93, .9)): SNOW.update({key(v): tone for v in g_})      # лунка светлая: складки в тени читались чёрными полосами
m.loft(MOUND, ['Snow'], [one('Mound')] * 7, 'round_snow', mirror=False)
def clod(c, r, n, bn, turn, flat=1.0):      # круглый ком снега: низ в голубой тени, верх белый
    ring = lambda k, z: [c + A(math.cos(q) * r * k, math.sin(q) * r * k, z * r * flat) for q in np.arange(n) * 2 * math.pi / n + turn]
    G = [ring(.96, -.3), ring(1.04, .2), ring(.84, .66), ring(.46, .95), [c + A(0, 0, 1.05 * r * flat)]]
    for g, tone in zip(G, (.62, .72, .84, .92, .96)): SNOW.update({key(v): tone for v in g})
    m.loft(G, ['SnowD', 'Snow', 'Snow', 'Snow'], [one(bn)] * 5, 'round_snow', mirror=False)
def bank(side, bn):       # вал дугой: не стенка, а груда комьев, высокая посередине
    for i, a in enumerate(np.linspace(4, 104, 7)):
        q = math.sin(math.pi * (i + .6) / 7.2) ** .6; d = A(side * math.sin(math.radians(a)), -math.cos(math.radians(a)), 0); c = A(0, -1.5, 0) + d * A(4.6, 5.6, 0)
        clod(c + d * .35 * (-1) ** i, 1.32 * q * (1 + .16 * math.sin(i * 2.4)), 7, bn, i, 1.15)
        if i % 2: clod(c + d * 1.5 + A(.3 * side, .3, 0), .55 + .12 * (i % 3), 6, bn, i)
bank(1, 'WaveL'); bank(-1, 'WaveR')
m.lit = lambda v: SNOW.get(key(v), 0)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
shots(m, face=(A(0, -4.6, 8.0), 3.0))
