"""Гусеница-великан грибного мира. Лимонный пушистый клубок катится за санями, раскрывается на лету и встаёт знаком вопроса.
Силуэт: знак вопроса. Хвост лежит на земле, перёд поднят столбом, наверху огромная щекастая голова в шляпке мухомора.
Варианты были: пяденица мостом (лицо у земли, дуть неоткуда), клубок на грибе (герой чужой сказки, шляпа и поза оттуда), знак вопроса (взят: щёки и рот высоко, есть куда отклониться перед выдохом).
Главное: 1) щёки, которые раздуваются шарами, и губы трубочкой; 2) четыре зубные щётки на спине и розовый султан на хвосте, как у настоящей волнянки; 3) шляпка набекрень.
Кости сверх обычных: S1..S4 вверх от Body к голове, T2..T5 к хвосту, Lips губы трубочкой (в покое спрятаны в голове), CheekL щёки, HornL1..2 усики, Hat шляпка, LegAL..CL ножки на груди,
BrushA..D щётки, Plume султан, ShroomA..B светящиеся грибы на спине.
Поза лепки: стоит. Сегменты жёсткие, каждый на своей кости: в кольцо и в струну тело гнётся без мятых боков."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
#        имя    y     z     r    наклон оси (0 вперёд, 90 вверх)
SEG = [('T5', 8.75, 1.25, 1.02, -14), ('T4', 7.35, 1.42, 1.36, -4), ('T3', 5.65, 1.6, 1.6, 2), ('T2', 3.75, 1.72, 1.74, 2), ('Body', 1.75, 1.85, 1.84, 14), ('S1', .15, 2.85, 1.84, 50), ('S2', -.6, 4.55, 1.76, 78), ('S3', -.72, 6.35, 1.66, 92), ('S4', -.5, 8.02, 1.54, 98)]
LEN = {'T5': 1.7, 'T4': 1.9, 'T3': 2.1, 'T2': 2.2, 'Body': 2.25, 'S1': 2.2, 'S2': 2.15, 'S3': 2.0, 'S4': 1.95}
HC = A(0, -.85, 10.55)        # середина головы
at = {n: A(0, y, z) for n, y, z, r, a in SEG}; mid = lambda a, b: tuple((at[a] + at[b]) / 2)
EYE = HC + A(1.02, -1.78, .5); ER = .74
bone = {'Body': (None, tuple(at['Body'] - A(0, 0, .2)), tuple(at['Body'] + A(0, -.8, .3)))}
for a, b in (('Body', 'S1'), ('S1', 'S2'), ('S2', 'S3'), ('S3', 'S4'), ('Body', 'T2'), ('T2', 'T3'), ('T3', 'T4'), ('T4', 'T5')): bone[b] = (a, mid(a, b), tuple(at[b]))
bone.update({'Head': ('S4', (0, -.55, 8.95), tuple(HC + A(0, -1, .3))), 'Jaw': ('Head', tuple(HC + A(0, -1.0, -1.15)), tuple(HC + A(0, -2.2, -1.5))), 'Lips': ('Head', tuple(HC + A(0, -1.2, -.72)), tuple(HC + A(0, -2.4, -.75))),
 'CheekL': ('Head', tuple(HC + A(1.45, -.95, -.6)), tuple(HC + A(2.4, -1.3, -.6))), 'EyeL': ('Head', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'BrowL': ('Head', tuple(EYE + A(-.1, -.3, .95)), tuple(EYE + A(.7, -.2, 1.0))),
 'HornL1': ('Head', tuple(HC + A(.95, -1.0, 1.75)), tuple(HC + A(1.5, -1.9, 3.0))), 'HornL2': ('HornL1', tuple(HC + A(1.5, -1.9, 3.0)), tuple(HC + A(2.6, -2.5, 3.7))), 'Hat': ('Head', tuple(HC + A(0, .55, 1.5)), tuple(HC + A(0, .8, 3.5))),
 'LegAL': ('S1', (.95, -1.25, 3.7), (1.3, -2.3, 3.6)), 'LegBL': ('S2', (.95, -2.1, 5.0), (1.35, -3.1, 5.1)), 'LegCL': ('S3', (.85, -2.2, 6.7), (1.3, -3.2, 6.9)), 'Plume': ('T5', (0, 9.3, 1.9), (0, 11.4, 3.6)),
 'BrushA': ('S3', (0, .7, 6.6), (0, 2.4, 7.2)), 'BrushB': ('S2', (0, .95, 5.0), (0, 2.7, 5.5)), 'BrushC': ('S1', (0, 1.35, 3.9), (0, 2.8, 5.0)), 'BrushD': ('Body', (0, 2.1, 3.5), (0, 2.7, 5.2)), 'ShroomA': ('T3', (.35, 5.6, 3.0), (.5, 5.7, 5.4)), 'ShroomB': ('T4', (-.4, 7.2, 2.6), (-.7, 7.4, 4.0))})
m = Model('giant_caterpillar', dict(Main='#ffd62e', Light='#fffbd2', Warm='#ff9f3a', Belly='#ffe3dc', Velvet='#33205c', Pink='#ff62ab', PinkD='#c22d86', White='#ffffff', Dark='#1d1038', Leg='#ff7d3c', Hat='#e92f57', HatD='#a3184f', Spot='#fff4df', Mouth='#a81f52', Glow='#ffffff', GlowM='#5cffd0'), bone, gait='walk')
one = lambda n: {n: 1.0}
def axes(a): t = math.radians(a); return A(0, -math.cos(t), math.sin(t)), A(0, math.sin(t), math.cos(t))      # вдоль тела к голове, к спине
# ---------- сегменты: плюшевые кольца с бархатным швом ----------
def ring(c, d, n, r, k=14, flat=.9):
    out = []
    for j in range(k):
        a = 2 * math.pi * (j + .5) / k; u = math.cos(a); out.append(c + A(1, 0, 0) * math.sin(a) * r * 1.06 + n * u * r * (1 if u > 0 else flat))
    return out
def skin(R, W, col, group):
    for i in range(len(R) - 1):
        a, b, k = R[i], R[i + 1], len(R[i])
        for j in range(k):
            q = (j + 1) % k
            for t, w in (((a[j], b[j], b[q]), (i, i + 1, i + 1)), ((a[j], b[q], a[q]), (i, i + 1, i))): m.t.append([col(i, j), np.array(t), [W[x] for x in w], group])
    for r, w, fl in ((R[0], W[0], 1), (R[-1], W[-1], 0)):
        c = sum(r) / len(r)
        for j in range(len(r)): q = (j + 1) % len(r); m.t.append([col(0 if fl else len(R) - 2, j), np.array((c, r[j], r[q]) if fl else (c, r[q], r[j])), [w] * 3, group])
for n, y, z, r, a in SEG:
    d, u = axes(a); c = at[n]; L = LEN[n] / 2; k = 14
    R = [ring(c + d * L * t, d, u, r * q) for t, q in ((-1.06, .74), (-.82, .9), (-.38, 1.0), (.3, 1.0), (.76, .9), (1.06, .74))]
    def col(i, j, k=k):
        w = min(j, k - 1 - j) / (k / 2 - 1)         # 0 спина, 1 живот
        if i in (0, 4): return 'Velvet'
        return 'Belly' if w > .74 else 'Warm' if w > .58 and i == 2 else 'Main'
    skin(R, [one(n)] * 6, col, 'seg')
    # шёрстка: два ряда прядей по кромке, корнем под кожей, концом к хвосту
    for row, (t, cnt, ln, tip) in enumerate(((.5, 6, 1.06, 'Light'), (-.3, 5, 1.2, 'Light'))):
        for j in range(cnt):
            g = math.radians(-118 + 236 * (j + .5 * (row % 2)) / (cnt - 1 + .5 * (row % 2) * 2)); o = u * math.cos(g) + A(1, 0, 0) * math.sin(g) * 1.05; b = c + d * L * t + o * r * .9; ll = ln * r / 1.7 * (1 + .16 * (-1) ** j)
            m.lock([b, b + o * ll * .42 - d * ll * .42, b + o * ll * .5 - d * ll * 1.12], .56 * r / 1.7, .2, tuple(o), ['Main', tip], n, 'fur', n=3, sides=3, border=.62, mirror=False, w0=.9, peak=.3)
# ложные ножки: пухлые присоски под сегментами, что лежат на земле
def ballm(c, r, col, bn, group, n=(5, 8), rot=(0, 0, 0), cut=None, mirror=True):
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0] * (cut or 1); y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
for n, y, x in (('T5', 9.0, .55), ('T4', 7.4, .85), ('T3', 5.65, 1.0), ('T2', 3.75, 1.08), ('Body', 1.7, 1.1)):
    G = [[A(x + q * math.cos(j * math.pi / 3), y + q * math.sin(j * math.pi / 3), z) for j in range(6)] for q, z in ((.4, 1.0), (.44, .45), (.6, .22), (.52, 0))]; m.loft(G, ['Belly', 'Leg', 'Leg'], [one(n)] * 4, 'pro')
# ножки на груди: коготок-варежка
for n, p, q, z in (('LegAL', (.95, -1.2, 3.72), (1.35, -2.45, 3.3), 0), ('LegBL', (.95, -2.0, 5.0), (1.4, -3.3, 4.85), 0), ('LegCL', (.85, -2.05, 6.7), (1.3, -3.35, 6.75), 0)):
    p, q = A(*p), A(*q); m.lock([p, (p + q) / 2 + A(.12, 0, .22), q], .34, .34, (0, 0, 1), ['Leg'], n, 'leg', n=3, sides=6, prof=lambda s: 1 - .3 * s if s < .9 else .5); ballm(q, (.36, .42, .36), 'Belly', n, 'mitt', (4, 6))
# ---------- щётки на спине, султан, грибы ----------
for n, sg, a, w in (('BrushA', 'S3', 100, .62), ('BrushB', 'S2', 84, .7), ('BrushC', 'S1', 56, .74), ('BrushD', 'Body', 26, .7)):
    d, u = axes(a); r = [q[3] for q in SEG if q[0] == sg][0]; b = at[sg] + u * r * .82 + d * .1
    for i, (x, y) in enumerate([(0, .1), (.48, .1), (-.48, .1), (.27, -.32), (-.27, -.32), (0, .5)]):       # плотный пучок, срез ровный
        o = b + A(1, 0, 0) * x * w + d * y * w; e = o + (u * 1.0 + A(1, 0, 0) * x * .34 + d * y * .3 - d * .16) * (1.75 + .12 * (i % 3)); m.lock([o, (o + e) / 2, e], .3 * w / .7, .3 * w / .7, tuple(d), ['Warm', 'Spot'], n, 'brush', n=3, sides=5, border=.42, zig=.09, mirror=False, prof=lambda s: .8 + .5 * s if s < .9 else .85)
for i in range(9):       # султан: длинные розовые перья веером
    a = math.radians(-64 + 128 * i / 8); h = 1 - .22 * abs(i - 4) / 4 + .07 * (-1) ** i; o = A(.16 * (i - 4) / 2, 9.35, 1.75); e = o + A(math.sin(a) * 1.7, 1.7 * h, 2.5 * h * math.cos(a) + .5)
    m.lock([o, o + (e - o) * .5 + A(0, -.1, .55), e], .36, .16, (0, -.6, 1), ['PinkD', 'Pink', 'Spot'], 'Plume', 'plume', n=5, sides=4, border=[.3, .8], zig=.08, mirror=False, w0=.5, peak=.55)
def shroom(bn, p, h, r, lean):
    p = A(*p); f = lambda z, q: [p + A(lean * z + q * math.cos(j * math.pi / 4), q * math.sin(j * math.pi / 4), z) for j in range(8)]
    m.loft([f(-.5, .3 * r), f(h * .5, .2 * r), f(h, .24 * r)], ['Spot'], [one(bn)] * 3, 'stalk', mirror=False); m.loft([f(h * .92, .3 * r), f(h * .82, r), f(h * 1.0, 1.02 * r), f(h * 1.0 + r * .5, .72 * r), [p + A(lean * h, 0, h + r * .78)]], ['GlowM', 'PinkD', 'Pink', 'Pink'], [one(bn)] * 5, 'cap', mirror=False)
    for a, q in ((.4, .55), (2.6, .62), (4.6, .58)): o = p + A(lean * h + q * r * math.cos(a), q * r * math.sin(a), h + r * .6); m.lock([o - A(0, 0, .05), o + A(math.cos(a) * .06, math.sin(a) * .06, .08)], .17 * r, .17 * r, (1, 0, 0), ['GlowM'], bn, 'dot', n=2, sides=5, mirror=False, prof=lambda s: 1)
shroom('ShroomA', (.35, 5.6, 3.05), 1.5, 1.05, .1); shroom('ShroomB', (-.45, 7.25, 2.6), 1.05, .74, -.2)
# ---------- голова ----------
h = Body(); H = lambda x, y, z: tuple(HC + A(x, y, z))
h.ball('Head', H(0, 0, .1), (2.38, 2.05, 2.12)).ball('Head', H(0, -1.15, -.45), (1.35, 1.15, 1.0), k=.6).ball('CheekL', H(1.42, -1.02, -.62), (1.04, 1.02, .98), k=.5)
h.carve(H(1.06, -2.12, .52), (.74, .4, .74), k=.25)
V, F = h.mesh(H(0, -3.2, -2.6), H(3.6, 2.6, 2.8), .13, 860); V, F = h.tidy(V, F); m.flat = .004; m.body(V, F, h.weights(V, .5), 'Main', 'head')
m.poly('Belly', [(-.35, HC[2] - 2.6), (1.0, HC[2] - 2.1), (1.72, HC[2] - 1.2), (1.3, HC[2] - .3), (.42, HC[2] + .12), (0, HC[2] + .5), (-.35, HC[2] + .1)], 'front', 'head', far=-1.2)
m.decal('Pink', H(1.72, -1.75, -.55), (.52, -1, -.02), [(-.44, -.12), (-.3, .26), (.06, .4), (.4, .24), (.5, -.08), (.28, -.34), (-.16, -.38)], 'head')
# Надутая щека: шар ждёт внутри головы и выезжает вместе с костью, поэтому полная щека круглая, а не острая.
ballm(H(1.02, -.72, -.62), (1.2, 1.12, 1.1), 'Main', 'CheekL', 'head', (6, 10), (0, 0, 60))
ballm(H(1.9, -1.24, -.6), (.44, .16, .4), 'Pink', 'CheekL', 'head', (2, 7), (0, 0, 60))
D = unit(A(.3, -1, .02)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'Head', 'eye', (6, 11), (0, 0, 17))
def disc(k, a0, x=0, z=0, n=10):       # плоский кружок на шаре глаза, x и z сдвигают его вбок и вверх
    d = unit(D + X * x + U * z); r = unit(np.cross(A(0, 0, 1), d)); u = np.cross(d, r)
    return [[EYE + (d * math.cos(g) + (r * math.cos(a) + u * math.sin(a)) * math.sin(g)) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + d * ER * k]]
m.loft(disc(1.03, 50), ['PinkD'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.06, 38), ['Dark'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.09, 14, -.26, .32, 7), ['Glow'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.08, 8, .2, -.3, 5), ['Glow'], [one('EyeL')] * 3, 'eye')
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .12) for a in np.linspace(0, math.pi, 9)] for g in np.radians([-88, -58, -28, 2, 24])], ['Warm', 'Main', 'Main', 'Warm'], [one('LidL')] * 5, 'eye')
for i in range(2): e = EYE + A(.5 + .16 * i, -.44 + .16 * i, .5 - .13 * i); m.lock([e, e + A(.24, -.24, .16), e + A(.52, -.26, .36 - .1 * i)], .085, .07, (0, 0, 1), ['Dark'], 'LidL', 'lash', n=2, sides=3)      # ресницы
m.lock([tuple(EYE + A(-.55, -.42, .92)), tuple(EYE + A(.1, -.4, 1.34)), tuple(EYE + A(1.0, .1, .98))], .2, .2, (.1, -.6, .8), ['Velvet'], 'BrowL', 'brow', n=4, sides=5, w0=.5, peak=.45)
ballm(H(0, -2.36, -.18), (.3, .22, .2), 'Pink', 'Head', 'nose', (4, 7), mirror=False)
# рот: тёмная полость, подбородок закрывает её и ходит вниз; губы трубочкой выезжают изнутри
ballm(H(0, -1.42, -1.0), (.86, .72, .27), 'Mouth', 'Head', 'mouth', (6, 9), mirror=False)
m.lock([H(-1.05, -2.0, -.22), H(-.62, -2.42, -1.14), H(.62, -2.42, -1.14), H(1.05, -2.0, -.22)], .085, .085, (0, -1, .2), ['Velvet'], 'Head', 'smile', n=8, sides=4, mirror=False, prof=lambda s: .5 + .5 * math.sin(math.pi * s))
j = Body(); j.ball('Jaw', H(0, -1.1, -1.24), (.95, .98, .43), rot=(6, 0, 0)); V, F = j.mesh(H(0, -2.9, -2.4), H(1.7, .2, -.4), .1, 130); m.body(V, F, [one('Jaw')] * len(V), 'Belly', 'jaw')
m.lock([H(0, -.9, -1.12), H(0, -1.5, -.98), H(0, -1.98, -1.16)], .5, .1, (0, 0, 1), ['Pink'], 'Jaw', 'jaw', n=4, sides=5, mirror=False)
LC = HC + A(0, -1.0, -.8); K = 11; torus = [[LC + A(0, y, 0) + A(math.cos(2 * math.pi * i / K), 0, math.sin(2 * math.pi * i / K)) * q for i in range(K)] for q, y in ((.62, .75), (.6, .1), (.7, -.12), (.64, -.36), (.42, -.44), (.3, -.26), (.26, .3))]
m.loft(torus, ['Belly', 'PinkD', 'Pink', 'Pink', 'PinkD', 'Dark'], [one('Lips')] * 7, 'lips', mirror=False)
# пушистый воротник и чёлка
for a in range(13):
    g = math.radians(-120 + 240 * a / 12); o = A(math.sin(g), 0, math.cos(g)); b = HC + A(0, .75, .05) + o * A(2.05, 0, 1.85); l = 1.05 + .2 * (-1) ** a
    if abs(g) < .5: continue
    m.lock([b, b + o * l * .55 + A(0, .3, 0), b + o * l * .95 + A(0, .85, -.12)], .5, .2, (0, -1, .1), ['Warm', 'Light'], 'Head', 'ruff', n=3, sides=3, border=.45, mirror=False, w0=.9, peak=.3)
for x, l in ((0, .95), (.42, .8), (-.42, .8)): m.lock([H(x * .8, -1.55, 1.35), H(x * 1.3, -2.1, 1.75), H(x * 1.7, -2.45, 1.5 + l * .35)], .3, .15, (0, -.6, 1), ['Warm', 'Light'], 'Head', 'ruff', n=4, sides=4, border=.45, mirror=False)
# усики с помпонами
hp = [H(.95, -1.0, 1.7), H(1.25, -1.7, 2.9), H(1.9, -2.3, 3.6), H(2.75, -2.55, 3.45)]
m.pipe(hp, lambda s: .15 - .05 * s, ['Velvet'], [('HornL1', 0), ('HornL2', .5)], 'horn', n=6, sides=5, tip=False, mirror=True); ballm(hp[3], .42, 'Pink', 'HornL2', 'pom', (5, 8))
# шляпка мухомора набекрень
T = rotm(-10, 13, 0); O = HC + A(.1, .5, 1.5); f = lambda z, q, w=0: [O + A(q * math.cos(i * 2 * math.pi / 14), q * math.sin(i * 2 * math.pi / 14), z + w * (i % 2)) @ T.T for i in range(14)]
m.loft([f(-.3, 1.2), f(.14, 1.3), f(.02, 2.62, .1), f(.3, 2.78, .07), f(.98, 2.42), f(1.62, 1.6), f(1.98, .7), [O + A(0, 0, 2.06) @ T.T]], ['Spot', 'Belly', 'HatD', 'Hat', 'Hat', 'Hat', 'Hat'], [one('Hat')] * 8, 'hat', mirror=False)
for a, q, z, s in ((-1.5, 1.95, 1.3, .52), (-.5, 2.3, 1.02, .4), (.5, 1.7, 1.52, .5), (1.6, 2.1, 1.2, .46), (2.6, 1.6, 1.58, .42), (3.6, 2.25, 1.06, .5), (-2.4, 1.15, 1.8, .3), (.0, .45, 2.0, .42)):
    nrm = unit(A(math.cos(a) * q, math.sin(a) * q, 1.6 * (3.1 - q) / 1.3)); o = A(math.cos(a) * q, math.sin(a) * q, z); x = unit(np.cross(nrm, A(0, 0, 1) if q > .6 else A(1, 0, 0))); y = np.cross(nrm, x); rr = lambda k, e: [O + (o + (x * math.cos(i * math.pi / 3.5) + y * math.sin(i * math.pi / 3.5)) * s * k + nrm * e) @ T.T for i in range(7)]
    m.loft([rr(1, -.25), rr(1, .06), rr(.55, .16)], ['Spot'], [one('Hat')] * 3, 'spot', mirror=False)
# голова крупнее на седьмую часть: лицо читается с трёхсот шагов
KH, N = 1.15, HC + A(0, .2, -2.0); G = {'head', 'eye', 'lash', 'brow', 'nose', 'mouth', 'smile', 'jaw', 'lips', 'ruff', 'horn', 'pom', 'hat', 'spot'}; m.place(G, N * (1 - KH), k=KH)
for n in ('Jaw', 'Lips', 'CheekL', 'CheekR', 'EyeL', 'EyeR', 'LidL', 'LidR', 'BrowL', 'BrowR', 'HornL1', 'HornR1', 'HornL2', 'HornR2', 'Hat'): p, a, b = m.bones[n]; m.bones[n] = (p, N + (a - N) * KH, N + (b - N) * KH)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
shots(m, views=((38, 14), (90, 6), (4, 8), (150, 28)), face=(tuple(HC), 4.2))
