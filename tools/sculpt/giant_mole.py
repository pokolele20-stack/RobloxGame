"""Землерой-медведь, великан лесного мира. Живёт под землёй: издалека это бугор с пнём, но пень у него вместо шляпы.
Силуэт: перевёрнутый треугольник. Огромные плечи и лапы-лопаты до земли, крохотный зад, голова вросла в плечи, сверху пень набекрень.
Варианты были: сурок столбиком (лапы мелкие, нечем рыть), клин на четырёх (похож на чужого медведя, морда в землю), плечистый с лапами-лопатами и пнём (взят: понятно, чем он бьёт).
Главное: 1) лапы-лопаты с пятью когтями; 2) розовый нос-звезда и два резца; 3) пень с корнями и мухоморами на макушке, он болтается отдельно.
Кости сверх обычных: Hat пень, Nose нос-звезда, ClawL пять когтей разом, CheekL щёки, BellyC брюхо, Mound бугор у норы, MoundA..MoundC три бугра на дороге, RimA..RimC то, что от них остаётся: вал земли вокруг ямы, HumpA..HumpD бегущий кротовый ход: четыре кости цепочкой, вал гнётся по дуге, по которой идёт медведь."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
EYE = A(1.1, -3.32, 8.98); ER = .43
m = Model('giant_mole', dict(Main='#6a4a78', Deep='#43305c', Mane='#9a6fa0', Face='#ffd9a6', Nose='#ff5f8a', Dark='#1f1430', White='#ffffff', Claw='#fff1cf', Moss='#8fd43c', MossD='#4a9a3c', Bark='#b0642f', BarkD='#6e3a2c', Wood='#ffcf86', Cap='#f0413f', Soil='#8a5238', Glow='#ffffff'), {
 'Body': (None, (0, 2.0, 2.6), (0, .9, 4.4)), 'BellyC': ('Body', (0, -.2, 3.0), (0, -1.6, 2.8)), 'Tail': ('Body', (0, 4.0, 2.9), (0, 5.0, 3.3)),
 'Chest': ('Body', (0, .9, 4.4), (0, -.4, 6.8)), 'Neck': ('Chest', (0, -.7, 7.0), (0, -1.4, 8.0)), 'Head': ('Neck', (0, -1.4, 8.0), (0, -4.6, 8.2)),
 'Jaw': ('Head', (0, -2.7, 7.5), (0, -4.5, 6.9)), 'Nose': ('Head', (0, -5.0, 8.12), (0, -5.8, 8.12)), 'CheekL': ('Head', (1.4, -2.4, 7.9), (2.1, -2.5, 7.7)), 'Hat': ('Head', (0, -1.5, 9.75), (0, -1.4, 11.6)),
 'EarL': ('Head', (1.62, -1.1, 9.3), (2.3, -1.0, 9.9)), 'EyeL': ('Head', tuple(EYE), tuple(EYE + A(0, -.4, 0))), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(0, -.4, 0))), 'BrowL': ('Head', (.7, -3.5, 9.55), (1.6, -3.2, 9.6)),
 'ArmL1': ('Chest', (3.2, -.2, 6.6), (4.9, -.9, 4.2)), 'ArmL2': ('ArmL1', (4.9, -.9, 4.2), (5.2, -2.2, 1.5)), 'ArmL3': ('ArmL2', (5.2, -2.2, 1.5), (5.3, -4.4, .8)), 'ClawL': ('ArmL3', (5.3, -4.0, .95), (5.3, -5.4, .5)),
 'LegL1': ('Body', (1.6, 2.2, 2.6), (2.1, 1.3, 1.4)), 'LegL2': ('LegL1', (2.1, 1.3, 1.4), (2.2, 1.9, .5)), 'LegL3': ('LegL2', (2.2, 1.9, .5), (2.4, -.2, .3)),
 'Mound': (None, (0, 0, 0), (0, 0, 1)), **{n + 'ABC'[i]: (None, (0, -14 - 6 * i, 0), (0, -14 - 6 * i, 1)) for n in ('Mound', 'Rim') for i in range(3)}, **{'Hump' + 'ABCD'[i]: (None, (0, -9 + 3.4 * i, 0), (0, -9 + 3.4 * i, 1)) for i in range(4)}}, gait='walk')
m.flat = .004
one = lambda n: {n: 1.0}

# ---------- туша ----------
b = Body()
b.ball('Body', (0, 1.9, 3.0), (2.35, 2.2, 2.0), k=.9).ball('BellyC', (0, .2, 3.2), (2.1, 1.7, 1.75), k=.6)
b.ball('Chest', (0, .4, 5.6), (3.35, 2.35, 2.15), rot=(18, 0, 0), k=.9).ball('Chest', (0, 1.3, 6.5), (2.7, 1.9, 1.5), rot=(20, 0, 0), k=.7).ball('Chest', (1.3, -1.35, 5.3), (1.5, 1.1, 1.4), rot=(16, 0, 14), k=.5)
b.ball('ArmL1', (3.1, -.1, 6.4), (1.85, 1.75, 1.85), k=.8).limb('ArmL1', (3.4, -.3, 6.0), (4.8, -.9, 4.3), 1.55, 1.2, .5).limb('ArmL2', (4.9, -.9, 4.2), (5.2, -2.1, 1.9), 1.28, 1.2, .3)
b.ball('ArmL3', (5.25, -3.0, 1.2), (1.75, 1.5, .98), rot=(-14, 0, 0), k=.35)
b.ball('Neck', (0, -1.1, 7.4), (2.0, 1.7, 1.5), rot=(24, 0, 0), k=.7)
b.ball('Head', (0, -1.9, 8.55), (2.0, 1.85, 1.6), k=.4).limb('Head', (0, -2.8, 8.2), (0, -4.75, 8.08), 1.12, .56, .5).ball('CheekL', (1.25, -2.3, 7.75), (.95, 1.0, .85), k=.35)
b.ball('LegL1', (1.75, 1.9, 2.1), (1.15, 1.35, 1.3), k=.5).limb('LegL2', (2.1, 1.4, 1.3), (2.2, 1.7, .6), .85, .7, .3).limb('LegL3', (2.2, 1.6, .5), (2.4, -.1, .42), .68, .72, .25)
b.ball('Tail', (0, 4.2, 3.0), (.7, .9, .65), k=.4)
b.carve((1.22, -3.72, 8.98), (.44, .34, .42), k=.2).slab((0, 0, .03), (0, 0, -1), .06)
V, F = b.mesh((0, -6.0, -.2), (7.6, 5.6, 11), .13, 1550); V, F = b.tidy(V, F); W0 = b.weights(V, .5); m.body(V, F, W0, 'Main')
def hit(o, d, far=16):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); h = b.field(o + d * T[:, None]); j = np.argmax(h < 0)
    if not (h < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
wt = lambda p: b.weights(p[None], .6)[0]
# маска на морде: светлая от глаз до носа, со лба идёт тёмный клин
m.poly('Face', [(-.2, 7.0), (1.0, 7.0), (2.0, 7.5), (2.15, 8.1), (1.75, 9.2), (1.0, 9.5), (.42, 9.0), (-.2, 8.75)], 'front', far=-2.35, only=('Main',))
m.poly('Face', [(-.2, 4.0), (1.3, 3.8), (2.2, 5.2), (1.5, 6.3), (-.2, 6.6)], 'front', far=-1.0, only=('Main',))     # полумесяц на груди
m.poly('Main', [(-.2, 5.6), (.9, 5.9), (1.4, 6.7), (-.2, 6.9)], 'front', far=-1.0, only=('Face',))
m.under('Deep', [(-5.2, 2.2), (-3.6, 2.9), (-2.6, 2.5), (-1.4, 3.1), (-.2, 2.6), (.8, 3.0)], (3.4, 8))      # тёмные перчатки
m.under('Deep', [(-1.2, 1.2), (.2, 1.6), (1.4, 1.2), (2.4, 1.7), (3.2, 1.2)], (.9, 3.3))
# ---------- мех: тёмный гребень и светлая грива на плечах, крупными клиньями ----------
for row, (y, z, L, W_, n_, bn) in enumerate(((1.0, 14, 2.1, 1.0, 5, 'Chest'), (2.5, 14, 2.0, 1.0, 4, 'Chest'), (3.5, 14, 1.7, .9, 3, 'Body'))):      # грива тремя ярусами черепицей, широкие клинья
    for q in range(n_):
        x = (q - (n_ - 1) / 2) * W_ * 1.25
        if x < -.01: continue
        p, n = hit((x, y, z), (0, 0, -1), 14); d = unit(A(x * .12, 1, -.55 - .35 * row)); m.lock([p - d * .55 - n * .1, p + n * .55 + d * L * .45, p + n * .3 + d * L], W_, .3, tuple(n), ['Main', 'Mane'], bn, 'fur', n=4, border=.5, zig=.12, w0=.8, mirror=x > .01)
for (y, z), L, bn in (((.9, 6.9), 2.3, 'ArmL1'), ((-.7, 6.2), 2.1, 'ArmL1'), ((1.0, 5.3), 1.9, 'ArmL1')):        # плечо: клинья вниз вдоль руки
    p, n = hit((9, y, z), (-1, 0, -.1)); d = unit(A(.3, -.1, -1)); m.lock([p - d * .6 - n * .25, p + n * .4 + d * L * .45, p + n * .16 + d * L], .95, .32, tuple(n), ['Main', 'Mane'], bn, 'fur', n=4, border=.55, zig=.12, w0=.8)
for x, z, L in ((.45, 6.15, 1.25), (1.35, 6.0, 1.35), (2.2, 5.7, 1.2)):       # воротник-манишка под подбородком
    p, n = hit((x, -9, z), (0, 1, 0)); m.lock([p + n * .0 + A(0, 0, .4), p + n * .5 - A(0, 0, L * .4), p + n * .25 - A(-.12, 0, L)], .58, .22, tuple(n), ['Mane', 'Face'], 'Chest', 'fur', n=4, border=.6, zig=.08, w0=.75)
for a, L in ((-28, 1.15), (2, 1.35), (30, 1.15)):       # бакенбарды
    t = math.radians(a); o = A(2.0, -1.9, 7.85); d = A(math.cos(t) * .9, .42, math.sin(t) - .12); m.lock([o - d * .35, o + d * L * .5 + A(0, 0, .12), o + d * L], .5, .24, (.2, -1, .2), ['Main', 'Mane'], 'CheekL', 'fur', n=4, border=.5, zig=.07, w0=.75)
m.lock([(0, 4.6, 3.1), (0, 5.4, 3.6), (0, 5.9, 4.3)], .5, .42, (0, -1, 1), ['Mane', 'Face'], 'Tail', 'fur', n=4, sides=6, border=.5, zig=.1, mirror=False)

# ---------- лапы-лопаты: пять когтей веером, подушки ----------
for i, (a, L, x) in enumerate(((-34, 1.75, -1.32), (-15, 2.3, -.7), (2, 2.55, 0), (19, 2.35, .7), (38, 1.8, 1.32))):
    t = math.radians(a * .62); d = A(math.sin(t), -math.cos(t), 0); o = A(5.25 + x, -3.75 + .16 * abs(i - 2) ** 1.6, .98 - .06 * abs(i - 2))
    L *= .86; m.lock([o - d * .5 + A(0, 0, .1), o + d * L * .5 + A(0, 0, .5), o + d * L - A(0, 0, .72)], .47, .3, (0, 0, 1), ['Claw', 'Claw'], 'ClawL', 'claws', n=4, sides=6, border=.95, prof=lambda s: .95 if s < .5 else .95 - .5 * (s - .5) / .45)
    m.lock([o - d * .95 + A(0, 0, .36), o - d * .1 + A(0, 0, .52), o + d * .5 + A(0, 0, .28)], .5, .36, (0, 0, 1), ['Deep', 'Main'], 'ArmL3', 'toes', n=3, sides=5, border=.35, w0=.8)
m.paw('LegL3', (2.35, .9), 1.75, 1.75, .85, 'Deep', 'Claw', toes=3, spread=20, claw_l=.8)

# ---------- морда ----------
def ballm(c, r, col, bn, group, n=(6, 9), rot=(0, 0, 0), mirror=True):
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0]; y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
D = unit(A(.36, -1, .02)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'Head', 'eye', (5, 9), (0, 0, 20))
disc = lambda k, a0, x=0, z=0, n=9: [[EYE + (D * math.cos(g) + (X * math.cos(a) + U * math.sin(a)) * math.sin(g) + X * x + U * z) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + (D + X * x + U * z) * ER * k]]
m.loft(disc(1.05, 44), ['Dark'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.1, 15, -.24, .28, 6), ['Glow'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.12, 8, .26, -.24, 5), ['Glow'], [one('EyeL')] * 3, 'eye')
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .1) for a in np.linspace(0, math.pi, 8)] for g in np.radians([-88, -58, -28, 2, 24])], ['Deep', 'Main', 'Main', 'Deep'], [one('LidL')] * 5, 'eye')
m.lock([(.5, -3.72, 9.5), (1.1, -3.72, 9.92), (2.05, -2.9, 9.72)], .36, .26, (.2, -.5, .85), ['Deep', 'Mane'], 'BrowL', 'brow', n=5, sides=6, border=.62, zig=.07, w0=.65, peak=.4)
# нос-звезда: пуговица и девять мясистых лучей
NO = A(0, -5.28, 8.14); ballm(NO, (.52, .42, .46), 'Nose', 'Nose', 'nose', (5, 8), (-8, 0, 0), mirror=False)
for i in range(9):
    a = 2 * math.pi * i / 9 + math.pi / 2; d = A(math.cos(a), -.34, math.sin(a)); L = .78 if i % 2 else .92
    m.lock([NO + d * .2, NO + d * (.2 + L * .6), NO + d * (.2 + L) + A(0, -.16, 0)], .2, .15, (0, -1, 0), ['Nose', 'Face', 'Face'], 'Nose', 'nose', sides=4, n=4, border=(.6, .95), prof=lambda s: .75 + .4 * s if s < .75 else .85, mirror=False)
for x in (.16, ): m.lock([NO + A(x, -.36, .05), NO + A(x * 1.4, -.46, .0), NO + A(x * 1.7, -.36, -.12)], .07, .09, (0, 0, 1), ['Dark'], 'Nose', 'nose', n=3)
# рот и резцы
ballm((0, -3.95, 7.55), (.72, 1.0, .3), 'Dark', 'Head', 'mouth', (4, 8), (6, 0, 0), mirror=False)
j = Body(); j.ball('Jaw', (0, -3.4, 7.2), (.95, 1.25, .5), rot=(8, 0, 0)).ball('Jaw', (0, -4.2, 7.1), (.55, .5, .34), k=.2); VJ, FJ = j.mesh((0, -5.2, 6.4), (1.4, -1.9, 8.0), .1, 200); m.body(VJ, FJ, [one('Jaw')] * len(VJ), 'Face', 'jaw')
m.lock([(0, -3.0, 7.5), (0, -3.8, 7.68), (0, -4.35, 7.5)], .42, .13, (0, 0, 1), ['Cap'], 'Jaw', 'jaw', n=4, sides=6, mirror=False)
m.lock([(.27, -4.6, 7.72), (.28, -4.78, 7.3), (.26, -4.72, 6.86)], .255, .13, (0, -1, 0), ['White'], 'Head', 'teeth', n=3, sides=6, prof=lambda s: 1 if s < .9 else .85)
for i in range(3):      # усы
    a = math.radians(-22 + 26 * i); o = A(.72, -4.35, 7.95 + .12 * i); d = A(.95 * math.cos(a), -.18, math.sin(a) * .8); m.lock([o - d * .1, o + d * 1.0, o + d * 1.75 - A(0, 0, .35)], .06, .06, (0, 0, 1), ['Deep'], 'CheekL', 'whisk', n=3, sides=4, prof=lambda s: 1 - .7 * s)
# уши: круглые, медвежьи
m.lock([(1.5, -1.05, 9.2), (2.0, -1.05, 10.1), (2.35, -.95, 10.5)], .78, .34, (0, -1, .1), ['Main'], 'EarL', 'ear', n=5, sides=8, prof=lambda s: .8 + .3 * math.sin(math.pi * min(1, s * 1.1)) if s < .82 else .72)
m.lock([(1.72, -1.36, 9.5), (2.02, -1.4, 10.0), (2.22, -1.3, 10.3)], .48, .12, (0, -1, .1), ['Nose'], 'EarL', 'ear', n=4, sides=7, prof=lambda s: .8 + .25 * math.sin(math.pi * min(1, s * 1.1)) if s < .82 else .6)

# ---------- пень на макушке ----------
def stump(o, bn, tilt):
    R = rotm(*tilt); ring = lambda r, z, w=0, f=0, n=10: [A(*o) + A(r * (1 + w * math.cos(5 * 2 * math.pi * k / n + f)) * math.cos(2 * math.pi * k / n), r * (1 + w * math.cos(5 * 2 * math.pi * k / n + f)) * math.sin(2 * math.pi * k / n), z) @ R.T for k in range(n)]
    m.loft([ring(1.7, -.45, .16), ring(1.42, .1, .1), ring(1.22, .8, .06), ring(1.28, 1.72, .05), ring(1.3, 1.95, .05), ring(1.12, 1.98, .03)], ['BarkD', 'Bark', 'Bark', 'Bark', 'BarkD'], [one(bn)] * 6, 'round_stump', mirror=False)
    m.loft([ring(1.12, 1.97, .03), ring(.78, 2.02), ring(.5, 2.02), ring(.22, 2.03, 0, 0, 10), [A(*o) + A(0, 0, 2.05) @ R.T]], ['Wood', 'Bark', 'Wood', 'Bark'], [one(bn)] * 5, 'stumptop', mirror=False)
    P = lambda x, y, z: A(*o) + A(x, y, z) @ R.T
    for a, L, dz in ((20, 1.5, -.55), (78, 1.15, -.2), (140, 1.55, -.6), (205, 1.35, -.5), (262, 1.0, -.15), (318, 1.5, -.5)):      # корни свисают на лоб и уши
        t = math.radians(a); d = A(math.cos(t), math.sin(t), 0); m.lock([P(*(d * 1.15 + A(0, 0, .15))), P(*(d * (1.5 + L * .3) + A(0, 0, .1))), P(*(d * (1.4 + L * .62) + A(0, 0, dz)))], .36, .3, tuple(A(0, 0, 1) @ R.T), ['Bark', 'BarkD'], bn, 'root', n=4, sides=5, border=.6, w0=.9, peak=.1, mirror=False)
    m.lock([P(-1.2, .1, 1.0), P(-1.9, .1, 1.5), P(-2.3, .05, 2.3)], .3, .3, (0, 1, 0), ['Bark', 'BarkD'], bn, 'twig', n=4, sides=5, border=.6, w0=.9, peak=.1, mirror=False)      # сучок с листьями
    for q in ((-2.9, -.1, 2.7), (-2.2, .1, 3.2), (-1.7, .1, 2.6)): m.lock([P(-2.25, .05, 2.2), (P(-2.25, .05, 2.2) + P(*q)) / 2 + A(0, 0, .2), P(*q)], .36, .09, (0, -1, .3), ['Moss', 'MossD'], bn, 'leaf', n=4, border=.5, w0=.4, peak=.5, mirror=False)
    for a, z, s in ((-62, .75, 1.0), (-28, 1.25, .72), (150, .9, .8)):       # мухоморы на боку
        t = math.radians(a); d = A(math.cos(t), math.sin(t), 0); c = d * 1.62 * (.75 + .25 * s) + A(0, 0, z); r2 = lambda r, zz, n=8: [P(*(c + A(r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n), zz))) for k in range(n)]
        m.loft([[P(*(d * 1.0 + A(0, 0, z - .35) + A(x, y, 0))) for x, y in ((.12, .12), (-.12, .12), (-.12, -.12), (.12, -.12))], [P(*(c + A(x, y, .02))) for x, y in ((.16, .16), (-.16, .16), (-.16, -.16), (.16, -.16))]], ['White'], [one(bn)] * 2, 'cap', mirror=False)
        m.loft([r2(.62 * s, -.04), r2(.66 * s, .1), r2(.42 * s, .4 * s + .05), [P(*(c + A(0, 0, .55 * s)))]], ['White', 'Cap', 'Cap'], [one(bn)] * 4, 'round_cap', mirror=False)
        for u, v in ((.0, -.36), (.34, .12)) if s > .75 else (): m.lock([P(*(c + A(u * s, v * s, .24 * s))), P(*(c + A(u * s * 1.06, v * s * 1.06, .36 * s))), P(*(c + A(u * s, v * s, .5 * s)))], .1 * s, .1 * s, (1, 0, 0), ['White'], bn, 'cap', n=2, sides=5, w0=1, mirror=False)
    for a in (100, 180, 235): t = math.radians(a); d = A(math.cos(t), math.sin(t), 0); m.lock([P(*(d * .9 + A(0, 0, 2.0))), P(*(d * 1.4 + A(0, 0, 2.05))), P(*(d * 1.5 + A(0, 0, 1.2)))], .42, .14, tuple(d), ['Moss', 'MossD'], bn, 'moss', n=4, border=.6, w0=.8, mirror=False)
stump((0, -1.45, 9.95), 'Hat', (0, 9, 0))

# ---------- дёрн на загривке: трава и комья земли ----------
for i, (x, y, z) in enumerate(((.0, .7, 0), (1.0, 1.1, 0), (-.9, 1.5, 0), (.2, 2.0, 0), (1.9, .6, 0), (-1.9, .7, 0))):
    p, n = hit((x, y, 14), (0, 0, -1), 14); G = [[p + A((r * (1 + .15 * (k % 2))) * math.cos(k * math.pi / 3.5), r * (1 + .15 * (k % 2)) * math.sin(k * math.pi / 3.5), 0) + n * h for k in range(7)] for r, h in ((.85, -.15), (.8, .16), (.42, .34))] + [[p + n * .4]]
    m.loft(G, ['Soil', 'Moss', 'Moss'], [wt(p)] * 4, 'round_turf', mirror=False)
    for q in range(2): t = i * 1.7 + q * 2.1; d = A(math.cos(t) * .5, math.sin(t) * .5, 1); m.lock([p + n * .25 + d * A(.3, .3, 0), p + n * .5 + d * .4, p + d * .95 + n * .2], .16, .07, (math.sin(t), -math.cos(t), .1), ['MossD', 'Moss'], wt(p), 'grass', n=3, border=.5, w0=.9, mirror=False)

# ---------- земля: бугор у норы, три бугра на дороге, бегущий ход ----------
def heap():      # кольцо комьев вокруг норы: снаружи дёрн, гребень и нутро земляные
    n = 13
    def ring(r, z, lump, turn=0): return [A(4.6 * r * q * math.sin(a), -4.6 * r * q * math.cos(a), z * (1 + lump * math.sin(5 * a + turn))) for a in np.linspace(0, 2 * math.pi, n, endpoint=False) for q in [1 + .08 * math.sin(3 * a + 1) + .05 * math.sin(7 * a + turn)]]
    return [ring(1.62, -.3, 0), ring(1.44, .5, .3), ring(1.24, 1.1, .2, 2), ring(1.02, 1.35, .22, 4), ring(.8, 1.1, .1), ring(.45, .7, .05), [A(0, 0, .6)]]
m.loft(heap(), ['BarkD', 'Soil', 'Soil', 'Soil', 'BarkD', 'BarkD'], [one('Mound')] * 7, 'round_soil', mirror=False)
for i in range(7):       # куски дёрна по гребню
    a = i * .9 + .2; o = A(5.3 * math.sin(a), -5.3 * math.cos(a), .95); m.rock([(1.0 * math.cos(k * 1.26 + i), .8 * math.sin(k * 1.26 + i)) for k in range(5)], .4, tuple(o), (20 * math.sin(i * 2), 18 * math.cos(i * 3), i * 40), 'Mound', 'rocks', ('Soil', 'MossD', 'Moss'), 1 + .25 * (i % 3), mirror=False)
def dome(cy, bn, turn):       # бугор до удара: земля вспучена, по гребню трещины, сверху клочья травы
    n = 10
    def ring(r, z, lump=0.): return [A(r * (1 + lump * math.sin(3 * a + turn)) * math.sin(a), cy - 1.05 * r * (1 + lump * math.sin(2 * a + turn)) * math.cos(a), z * (1 + lump * math.sin(4 * a + turn))) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    m.loft([ring(2.42, -.35), ring(2.3, .12, .05), ring(1.85, .78, .1), ring(1.15, 1.28, .12), [A(.1, cy, 1.55)]], ['BarkD', 'Soil', 'Soil', 'BarkD'], [one(bn)] * 5, 'round_soil', mirror=False)
    for a in (.4, 3.2):
        o = A(1.7 * math.sin(a), cy - 1.7 * math.cos(a), .75); m.lock([o, o + A(.1, .05, .4), o + A(.35 * math.sin(a), -.35 * math.cos(a), .75)], .2, .09, (math.sin(a), -math.cos(a), .2), ['MossD', 'Moss'], bn, 'grass', n=3, border=.5, w0=.9, mirror=False)
def crater(cy, bn, turn):     # после удара: вал рваной земли вокруг ямы, на гребне куски дёрна. Яма шире лапы: предплечье стоит в ней свободно
    n = 10
    def ring(r, z, lump=0., q=0): return [A(r * k * math.sin(a), cy - r * k * math.cos(a), z * (1 + lump * math.sin(5 * a + turn + q))) for a in np.linspace(0, 2 * math.pi, n, endpoint=False) for k in [1 + .07 * math.sin(3 * a + turn) + .04 * math.sin(7 * a + q)]]
    m.loft([ring(2.6, -.6), ring(2.38, .5, .3), ring(2.05, 1.32, .26, 2), ring(1.72, 1.16, .2, 4), ring(1.4, .46, .1), [A(0, cy, .4)]], ['BarkD', 'Soil', 'Soil', 'BarkD', 'BarkD'], [one(bn)] * 6, 'round_soil', mirror=False)
    for i in range(3):
        a = i * 2.1 + turn; m.rock([(.5 * math.cos(k * 1.26 + i), .42 * math.sin(k * 1.26 + i)) for k in range(5)], .24, (2.12 * math.sin(a), cy - 2.12 * math.cos(a), 1.1), (25 * math.sin(i * 2), 22 * math.cos(i * 3), i * 40), bn, 'rocks', ('Soil', 'MossD', 'Moss'), 1 + .2 * (i % 3), mirror=False)
for i in range(3): dome(-14 - 6 * i, 'Mound' + 'ABC'[i], .3 + 1.5 * i); crater(-14 - 6 * i, 'Rim' + 'ABC'[i], .8 + 1.7 * i)
RUN = lambda y: (lambda k, f: {'Hump' + 'ABCD'[k]: 1 - f, 'Hump' + 'ABCD'[k + 1]: f} if f > .02 else one('Hump' + 'ABCD'[k]))(*(lambda q: (int(q), q - int(q)) if q < 3 else (3, 0))(max(0, (y + 9) / 3.4)))
RIDGE = ((-12.0, .7, .5), (-11.5, 1.9, 2.3), (-10.4, 2.55, 3.5), (-8.8, 2.5, 3.2), (-6.6, 2.3, 2.75), (-4.2, 2.1, 2.45), (-1.8, 1.95, 2.05), (.6, 1.75, 1.6), (2.8, 1.4, 1.0), (4.6, .6, .2))
def ridge():      # кротовый ход: крутой лоб впереди, хвост сходит на нет. Дёрн взрезан и лежит по бокам, по гребню сырая земля комьями
    G = []
    for i, (y, w, z) in enumerate(RIDGE):
        k = .13 * (-1) ** i; G.append([A(x * w + .22 * math.sin(i * 2.3), y + k * abs(x), zz * z - (.9 if zz == 0 else 0)) for x, zz in ((-1.2, 0), (-1.0, .34), (-.68, .8 + k), (-.2, 1.04 - k), (.26, .98 + k), (.7, .74 - k), (1.02, .32), (1.2, 0))])
    return G
f0 = len(m.t); m.loft(ridge(), ['Soil'] * (len(RIDGE) - 1), [RUN(y) for y, w, z in RIDGE], 'round_soil', mirror=False)
for t in m.t[f0:]:
    c = t[1].mean(0); w, z = (float(np.interp(c[1], [r[0] for r in RIDGE], [r[j] for r in RIDGE])) for j in (1, 2)); q = c[2] / max(z, .1)
    t[0] = 'MossD' if q < .24 else 'Moss' if q < .56 else 'BarkD' if q > .93 else 'Soil'
for i, (x, y, k) in enumerate(((.5, -10.9, 1.25), (-1.0, -10.2, 1.1), (1.3, -8.6, 1.0), (-.9, -7.4, 1.2), (.9, -5.2, 1.05), (-1.1, -3.4, .9), (.5, -.9, .85))):      # комья на гребне
    z = float(np.interp(y, [r[0] for r in RIDGE], [r[2] for r in RIDGE])) * (1.02 - .22 * abs(x)); m.rock([(.62 * math.cos(q * 1.26 + i), .5 * math.sin(q * 1.26 + i)) for q in range(5)], .36, (x, y, z), (28 * math.sin(i * 2), 26 * math.cos(i * 3), i * 50), next(iter(RUN(y))), 'rocks', ('Soil', 'BarkD', 'Soil') if i % 2 else ('Soil', 'MossD', 'Moss'), k, mirror=False)
for i, (x, y) in enumerate(((1.75, -10.6), (-1.95, -9.6), (1.9, -7.4), (-1.8, -5.6), (1.7, -3.2), (-1.5, -1.0))):      # трава дыбом по краям разреза
    z = float(np.interp(y, [r[0] for r in RIDGE], [r[2] for r in RIDGE])); o = A(x, y, z * .52); d = A(math.copysign(.55, x), -.25, 0); m.lock([o - d * .3 - A(0, 0, .2), o + d * .5 + A(0, 0, .75), o + d * 1.5 + A(0, 0, 1.25)], .4, .12, (d[0], -.4, .4), ['MossD', 'Moss'], next(iter(RUN(y))), 'grass', n=3, border=.45, w0=.9, mirror=False)
from collections import Counter; print(Counter(t[3] for t in m.t).most_common())
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
import os
if os.environ.get('ONLY'): m.t = [t for t in m.t if not any(k.startswith(('Mound', 'Rim', 'Hump')) for w in t[2] for k in w)]      # для просмотра одного зверя
shots(m, face=(A(0, -3.4, 8.4), 3.2))
