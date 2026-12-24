"""Песчаный червь, великан пустыни. Живёт под дюнами, виден по бегущим горбам, вылетает дугой над дорогой и ныряет с другой стороны.
Наброски силуэта: А) труба с пастью-воронкой без глаз (страшно и нет лица), Б) кобра с капюшоном (читается змеёй), В) толстый червяк-землекоп: голова-лопата шире шеи, глаза на макушке,
воротник из лепестков «розы пустыни», который он распахивает перед броском. Взят В: воротник это и замах, и примета, по которой его узнают за километр.
Главное: 1) воротник из пяти лепестков; 2) голова-лопата с двумя зубами-резцами, глаза навыкате; 3) толстые кольца тела с золотыми гребнями и персиковым брюхом.
Вылеплен прямым, вдоль Y: кости хребта Body, Spine2..12 ставит в мир src/client/giants/desert.luau по кривой. HoleA и HoleB: осыпь песка вокруг двух нор."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from giant_kit import *
C = 2.35; N, STEP = 12, 3.0            # высота оси, звенья и длина звена
EYE = A(1.38, -3.55, C + 1.72); ER = .86
bones = {'Body': (None, (0, 0, C), (0, 2, C)), 'Head': ('Body', (0, -.6, C), (0, -4, C)), 'Jaw': ('Head', (0, -2.4, C - .75), (0, -5, C - 1.2)), 'EyeL': ('Head', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(0, -.5, 0))),
 'BrowL': ('Head', (1.3, -3.6, C + 2.7), (2, -3.4, C + 2.8)), 'CheekL': ('Head', (1.7, -2.9, C - .4), (2.6, -2.9, C - .4)), 'FeelL1': ('Head', (1.75, -5.3, C - .1), (2.9, -5.9, C - .2)), 'FeelL2': ('FeelL1', (3.0, -5.7, C - .5), (4.2, -5.6, C - 1.4)),
 'FrilA': ('Body', (0, -.2, C + 1.75), (0, 2, C + 4)), 'FrilBL': ('Body', (1.45, -.2, C + 1.0), (3, 2, C + 2.6)), 'FrilCL': ('Body', (1.55, -.2, C - .75), (3, 2, C - 2.0)),
 **{f'Spine{i + 1}': ('Body' if i == 1 else f'Spine{i}', (0, i * STEP, C), (0, i * STEP + 2, C)) for i in range(1, N)}, 'Tuft': (f'Spine{N}', (0, N * STEP - .3, C), (0, N * STEP + 2, C)),
 'HoleA': (None, (0, 6, 0), (0, 6, 1)), 'HoleB': (None, (0, 24, 0), (0, 24, 1))}
m = Model('giant_worm', dict(Main='#8a4fb0', Deep='#5b2f86', Belly='#ffc58a', BellyD='#f08e5e', Gold='#ffb52e', Teal='#2fd3c4', TealD='#138c9a', Pink='#ff7f8f', White='#ffffff', Iris='#ffcf3a', Dark='#26123a', Mouth='#7a1f4c', Tooth='#fff6da', Sand='#ffdf9c', SandD='#e8ab58', Glow='#ffffff'), bones, gait='slither')
m.lit = lambda v: .74 if v.z < C - .55 and v.y > -2 else 0      # брюхо проходит у самой камеры: тени в складках на нём нет
m.flat = .004

# ---------- тело: кольца, каждое со своим горбом и золотой кромкой ----------
S = 14; R0 = 2.05
fat = lambda y: R0 * (1 - .10 * math.exp(-((y - .2) / 1.3) ** 2)) * (1 if y < 20 else 1 - .78 * ((y - 20) / 16) ** 1.7)      # чуть уже у шеи, к хвосту сходит на нет
def spine(y):
    q = y / STEP; i = int(math.floor(q)); f = q - i; f = f * f * (3 - 2 * f); nm = lambda k: 'Body' if k <= 0 else (f'Spine{k + 1}' if k < N else 'Tuft'); a, b = nm(i), nm(i + 1)
    return one(a) if a == b or f < .02 else ({a: 1 - f, b: f} if f < .98 else one(b))
def ring(y, k, wide=1.0):
    r = fat(y) * k; out = []
    for j in range(S):
        a = 2 * math.pi * (j + .5) / S; x, z = math.sin(a), math.cos(a); out.append(A(x * r * 1.05 * wide, y, C + z * r * (.9 if z < 0 else 1)))
    return out
def tone(j): a = (j + 1) / S * 2 * math.pi; c = math.cos(a); return 'Main' if c > .1 else ('Belly' if c < -.42 else 'Deep')
def belt(G, W, col):      # пояса с цветом по граням
    for i in range(len(G) - 1):
        for j in range(S):
            k = (j + 1) % S; a, b, c, d = G[i][j], G[i][k], G[i + 1][k], G[i + 1][j]; co = col(i, j)
            for t, w in (((a, b, c), (i, i, i + 1)), ((a, c, d), (i, i + 1, i + 1))):
                P = np.array(t); n = np.cross(P[1] - P[0], P[2] - P[0]); o = P.mean(0) - A(0, P.mean(0)[1], C); ws = [W[q] for q in w]
                if n @ o < 0: P, ws = P[[0, 2, 1]], [ws[0], ws[2], ws[1]]
                m.t.append([co, P, ws, 'body'])
G, W, kind = [ring(-.9, .9)], [one('Head')], []
for i in range(N):
    y = i * STEP
    for u, k, t in ((.0, .90, 'gap'), (.10, 1.03, 'gold'), (.5, 1.09, 'skin'), (.86, 1.0, 'skin')): G.append(ring(y + u * STEP, k)); W.append(spine(y + u * STEP)); kind.append(t)
G.append(ring(N * STEP, .9)); W.append(spine(N * STEP)); kind.append('gap')
def paint(i, j):
    k = kind[i] if i < len(kind) else 'gap'; t = tone(j)
    if i == 0: return t
    k = kind[i - 1]
    if k == 'gap': return 'Gold' if t == 'Main' else ('BellyD' if t == 'Belly' else 'Deep')
    return t if k != 'skin' or t != 'Deep' else 'Deep'
belt(G, W, paint)
for i in range(N):      # гребень: лепесток песчаника на каждом кольце, по бокам короткие ножки-щетинки
    y = i * STEP + 1.0; f = fat(y); h = (1.25 if i % 2 else 1.6) * f / R0; w = spine(y + .3)
    m.lock([(0, y - .5, C + f * .98), (0, y + .5, C + f + h * .75), (0, y + 1.9, C + f + h)], .52 * f / R0, .3, (0, 1, .2), ['Gold', 'Teal'], w, 'crest', n=4, sides=5, border=.5, w0=.9, peak=.2, mirror=False)
    for a, s in (((62, .5),) if i % 2 else ((62, .5), (84, .36))):      # пятна на боках
        a = math.radians(a); o = A(math.sin(a) * f * 1.12, y + (.5 if s > .4 else 1.1), C + math.cos(a) * f * 1.06); n = unit(A(math.sin(a), 0, math.cos(a))); x = unit(np.cross(n, A(0, 1, 0)))
        q = lambda k, z: [o + (A(0, 1, 0) * math.cos(t) * 1.2 + x * math.sin(t)) * s * f / R0 * k + n * z for t in np.arange(6) * math.pi / 3]; m.loft([q(1, -.14), q(.86, .07)], ['Teal' if s > .4 else 'Gold'], [w] * 2, 'spot')
    a = math.radians(112); p = A(math.sin(a) * f, y + .3, C + math.cos(a) * f * .92); m.lock([p, p + A(.5, .15, -.2) * f / R0, p + A(1.0, .7, -.55) * f / R0], .34 * f / R0, .16, (0, 0, 1), ['Deep', 'Teal'], w, 'leg', n=3, sides=5, border=.55, w0=.9, peak=.2)
y = N * STEP; f = fat(y)      # кисть хвоста: три пера
for a, L in ((0, 3.4), (62, 2.8), (180, 2.4)):
    t = math.radians(a); d = A(math.sin(t), 0, math.cos(t)); m.lock([A(0, y - .5, C) + d * f * .3, A(0, y + 1.2, C) + d * 1.3, A(0, y + L, C) + d * .9], .55, .22, tuple(np.cross(d, A(0, 1, 0)) if 0 else d), ['TealD', 'Teal'], 'Tuft', 'tuft', n=5, sides=5, border=.45, zig=.1, mirror=0 < a < 180)

# ---------- голова-лопата ----------
b = lump(m, 'Head', [(None, (0, -2.2, C + .45), (2.5, 2.3, 1.95), (0, 0, 0), .6), (None, (0, -4.7, C + .18), (2.35, 2.35, 1.0), (7, 0, 0), .9), ('CheekL', (1.75, -2.9, C - .3), (1.0, 1.45, 1.05), (0, 0, 8), .5), (None, (1.38, -3.35, C + 1.5), (.98, 1.0, .85), (0, 0, 0), .45), (None, (0, -6.0, C + .5), (1.35, .8, .62), (10, 0, 0), .5)],
     (0, -7.6, C - 3), (3.8, .8, C + 3.8), .15, 1500, 'Main', 'head', soft=.35, tidy=True, cut=[((0, -5.2, C - 1.35), (2.3, 3.4, .95), (6, 0, 0), .15)])
m.poly('Belly', [(-9, -9), (9, -9), (9, C - .02), (-9, C - .02)], 'front', group='head', far=-1.0, both=False)      # светлый низ морды
m.poly('Belly', [(-6.0, C - 3), (-6.3, C + .1), (-3.4, C + .02), (-1.6, C - .5), (-1.0, C - 3)], 'side', group='head')
m.poly('Deep', [(0, -6.9), (.55, -6.4), (.7, -4.6), (.3, -2.6), (0, -2.2)], 'top', group='head', near=C, only=('Main',))      # полоса по переносице
for x, y, s in ((1.55, -5.4, .3), (2.15, -4.6, .22)): m.poly('Teal', [(x - s, y), (x, y - s * 1.4), (x + s, y), (x, y + s * 1.4)], 'top', group='head', near=C, only=('Main',))
for x in (.62,): ball(m, (x, -6.62, C + .72), (.26, .16, .2), 'Dark', 'Head', 'nose', (4, 7), (-20, 0, 18))      # ноздри
m.lock([(0, -7.02, C + .42), (0, -6.5, C + 1.5), (0, -4.3, C + 1.32)], .66, .2, (0, -.3, 1), ['Gold', 'Teal'], 'Head', 'nose', n=6, sides=6, border=.72, zig=.12, w0=.6, peak=.35, mirror=False)      # щиток, которым роет
eye(m, EYE, ER, (.40, -1, .12), skin=('Main', 'Deep'), lid=16)
m.lock([(.45, -4.15, C + 2.42), (1.35, -4.35, C + 2.95), (2.65, -3.5, C + 2.55)], .42, .34, (.1, -.45, .9), ['Gold', 'Teal'], 'BrowL', 'brow', n=5, sides=6, border=.7, zig=.08, w0=.55, peak=.4)
# рот: нёбо тёмное, два резца сверху, язык и челюсть
ball(m, (0, -4.2, C - .62), (1.85, 2.45, .42), 'Mouth', 'Head', 'mouth', (6, 12), mirror=False)
lump(m, 'Jaw', [(None, (0, -3.7, C - 1.35), (2.0, 2.0, .72), (0, 0, 0), .5), (None, (0, -5.3, C - 1.2), (1.6, 1.25, .5), (4, 0, 0), .6)], (0, -7.2, C - 2.6), (2.6, -1, C - .2), .11, 420, 'Belly', 'jaw', cut=[((0, -4.8, C - .62), (1.45, 1.9, .42), (0, 0, 0), .1)])
ball(m, (0, -4.7, C - .98), (1.4, 1.75, .22), 'Mouth', 'Jaw', 'mouth', (5, 10), mirror=False); ball(m, (0, -4.75, C - .8), (.78, 1.35, .26), 'Pink', 'Jaw', 'mouth', (6, 9), mirror=False)
m.lock([(.42, -6.35, C + .05), (.46, -6.55, C - .75), (.44, -6.35, C - 1.45)], .38, .2, (0, -1, 0), ['Tooth'], 'Head', 'tooth', n=3, sides=6, w0=1, prof=lambda s: 1 if s < .7 else .78)
for x, y in ((1.05, -6.0), (1.5, -5.1)): m.lock([(x, y, C - 1.0), (x, y - .02, C - .6), (x * .98, y, C - .28)], .2, .17, (0, -1, 0), ['Tooth'], 'Jaw', 'tooth', n=2, sides=5, w0=1, prof=lambda s: 1 - .3 * s)
m.pipe([(1.7, -5.3, C - .1), (2.5, -6.1, C + .5), (3.5, -5.9, C - .6), (4.6, -5.0, C - 1.3)], lambda s: .24 * (1 - .55 * s), ['TealD', 'Teal'], [('FeelL1', 0), ('FeelL2', .5)], 'feel', n=8, sides=5, border=(.55,), mirror=True)      # усы-щупы
ball(m, (4.6, -5.0, C - 1.3), .3, 'Gold', 'FeelL2', 'feel', (4, 6))

# ---------- воротник: пять лепестков, вылеплен полураскрытым ----------
def petal(bn, o, a, L, wd, mirror):
    a = math.radians(a); r = A(math.cos(a), 0, math.sin(a)); d = unit(r * .72 + A(0, .7, 0)); x = np.cross(d, unit(np.cross(r, A(0, 1, 0)))); x = unit(np.cross(r, A(0, 1, 0))); n = np.cross(d, x); n = n if n[1] < 0 else -n; o = A(*o)
    rows = []
    for u, w in ((0, .5), (.25, .86), (.55, 1.0), (.8, .72), (1.0, .18)):      # чаша: края загнуты вперёд, кончик отогнут назад
        c = o + d * L * u - n * (.5 * u * u) * L * .28; rows.append([c + x * wd * w * v + n * (.34 * v * v * wd * w) for v in (-1, -.5, 0, .5, 1)])
    th = lambda u: .16 * (1 - .6 * u)
    G = [[p + n * th(i / 4) for p in q] + [p - n * th(i / 4) * (1.4 if j in (1, 2, 3) else 1) for j, p in list(enumerate(q))[::-1]] for i, q in enumerate(rows)]
    m.loft(G, ['BellyD', 'BellyD', 'Gold', 'Teal'], [{bn: .6, 'Body': .4}] + [one(bn)] * 4, 'petal', mirror=mirror)
    m.lock([o + n * .15, o + d * L * .5 + n * .18, o + d * L * .93 - n * .14 * L * .9], .16, .2, tuple(n), ['Pink', 'Gold'], bn, 'petal', n=4, sides=4, border=.6, w0=1, prof=lambda s: 1 - .6 * s, mirror=mirror)
petal('FrilA', (0, -.2, C + 1.75), 90, 4.6, 1.75, False); petal('FrilBL', (1.45, -.2, C + 1.0), 32, 4.4, 1.7, True); petal('FrilCL', (1.55, -.2, C - .75), -28, 3.8, 1.55, True)

# ---------- песок вокруг нор ----------
def heap(bn, o, r, n, h):      # кольцо осыпи: снаружи полого, гребень рваный, внутри воронка
    ring = lambda k, z, lump, t=0: [A(*o) + A(r * k * q * math.sin(a), -r * k * q * math.cos(a), z * h * (1 + lump * math.sin(5 * a + t) + lump * .5 * math.sin(3 * a))) for a in np.linspace(0, 2 * math.pi, n, endpoint=False) for q in [1 + .07 * math.sin(3 * a + t) + .05 * math.sin(7 * a)]]
    m.loft([ring(1.62, -.35, 0), ring(1.38, .22, .2), ring(1.12, .85, .2, 2), ring(.92, 1.0, .22, 4), ring(.7, .55, .1), ring(.52, -.5, 0)], ['SandD', 'Sand', 'Sand', 'Sand', 'SandD'], [one(bn)] * 6, 'round_sand', mirror=False)
    for i in range(6): a = i * 2 * math.pi / 6 + .4; k = 1.2 + .22 * (i % 3); m.rock([(.34 * math.cos(t) * (1 + .2 * (q % 2)), .3 * math.sin(t)) for q, t in enumerate(np.arange(5) * 2 * math.pi / 5)], .5, A(*o) + A(r * k * math.sin(a), -r * k * math.cos(a), .25 * h), (10 * i, 8, 40 * i), bn, 'lumps', ('SandD', 'Sand', 'Sand'), k=.7 + .35 * (i % 2), mirror=False)
heap('HoleA', (0, 6, 0), 2.75, 13, 1.15); heap('HoleB', (0, 24, 0), 2.75, 13, 1.0)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m, face=(A(0, -4, C + .6), 4.6))
