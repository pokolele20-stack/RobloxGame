"""Филин зари: снаружи ночь со звёздами, под крыльями рассвет.
Силуэт: яйцо на толстых лапах, голова шире плеч, два серпа над ней и круглое лицо-блюдце с глазами в кулак наездника; крылья плащом.
Варианты были: летящая сова крестом (спутать с фениксом), сипуха-привидение (тонкая, теряется на снегу), филин-плащ (самый сильный: у него два лица, ночное сзади и рассветное спереди).
Поза: стоит столбом, крылья приоткрыты, из-под них горит заря.
Главное: 1) голова крутится на пол-оборота, на бегу он смотрит на тебя и на того, кто гонится; 2) крылья двух цветов: ночь снаружи, заря внутри; 3) глаза-лампы в золотом блюдце.
Главный миг: филин бежит, голова щёлкает назад, глаза вспыхивают, крылья распахиваются, и за санями светает.
Кости сверх обычных: LidL (веко), EarL (серп)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
S, E, W, T = (3.3, .4, 12.0), (6.6, 2.0, 9.6), (8.4, .2, 12.8), (10.6, .6, 15.6)      # плечо, локоть, кисть, конец крыла
m = Model('dawn_owl', dict(Night='#17416b', NightD='#0d2549', NightL='#2f6f9c', Cream='#ffedcf', Peach='#ffb27a', Coral='#ff7657', Rose='#e8466f', Gold='#ffbf38', GoldD='#c8761b', Dark='#120f26', White='#ffffff', GlowEye='#ffd12b', GlowDawn='#ffc02e', GlowStar='#7fe9ff'), {
 'Body': (None, (0, 1.4, 7.0), (0, .6, 9.6)), 'Chest': ('Body', (0, .6, 9.6), (0, -.2, 12.4)), 'Neck': ('Chest', (0, -.2, 12.8), (0, -.4, 14.0)), 'Head': ('Neck', (0, -.4, 14.0), (0, -3.6, 15.0)), 'Jaw': ('Head', (0, -3.4, 14.4), (0, -4.2, 13.9)),
 'EarL': ('Head', (1.9, -1.2, 17.2), (5, -.8, 21)), 'LidL': ('Head', (1.65, -3.2, 16.4), (1.65, -4.4, 16.4)), 'WingL1': ('Chest', S, E), 'WingL2': ('WingL1', E, W), 'WingL3': ('WingL2', W, T),
 'LegL1': ('Body', (1.9, .8, 6.4), (2.1, -.1, 4.0)), 'LegL2': ('LegL1', (2.1, -.1, 4.0), (2.1, .9, 1.7)), 'LegL3': ('LegL2', (2.1, .9, 1.7), (2.1, -1.4, .3)),
 'Tail': ('Body', (0, 3.4, 6.2), (0, 5.4, 4.4)), 'TailBL': ('Body', (.9, 3.2, 6.2), (2.6, 5.0, 4.6))}, gait='biped')

b = Body()
b.ball('Body', (0, .9, 8.0), (3.7, 3.5, 3.7), (6, 0, 0), k=1.2).ball('Chest', (0, .1, 11.2), (3.9, 3.3, 3.2), k=1.2).ball('LegL1', (1.95, .5, 5.4), (1.7, 1.8, 2.3), k=.6).limb('LegL2', (2.1, .1, 3.8), (2.1, .9, 1.7), 1.25, .75, .4).limb('LegL3', (2.1, .9, 1.5), (2.1, .4, .8), .8, .7, .2)
V, F = b.mesh((0, -4, .2), (6, 6, 15), .2, 420); m.body(V, F, b.weights(V, .5), 'NightD')

# ---------- голова на месте: широкая, плоская спереди ----------
h = Body()
h.ball('Head', (0, -.4, 15.2), (4.1, 3.3, 3.2), k=.4).ball('Head', (1.9, -1.6, 15.3), (2.2, 1.9, 2.3), k=.6).slab((0, -3.35, 15), (0, -1, .06), .25)
V, F = h.mesh((0, -5, 11.4), (5.4, 4, 19), .17, 420); m.body(V, F, [{'Head': 1.0}] * len(V), 'Night', 'head')
EY = A(1.72, -3.4, 15.25); N = unit(A(.2, -1, .04)); X = unit(np.cross(A(0, 0, 1), N)) ; X = X if X[0] > 0 else -X; U = np.cross(N, X); U = U if U[2] > 0 else -U
def disc(r, z, n=16, k=(1, 1)): return [EY + (X * math.cos(2 * math.pi * (i + .5) / n) * k[0] + U * math.sin(2 * math.pi * (i + .5) / n) * k[1]) * r + N * z for i in range(n)]
H1 = {'Head': 1.0}
m.loft([disc(2.45, -.5), disc(2.35, .25), disc(1.75, .02), disc(1.35, -.12)], ['Gold', 'Cream', 'Peach'], [H1] * 4, 'face')      # блюдце
m.loft([disc(1.42, -.2), disc(1.42, .22), disc(1.2, .42)], ['Dark', 'Dark'], [H1] * 3, 'face')
m.loft([disc(1.2, .3, 12), disc(1.18, .46, 12), disc(.72, .74, 12)], ['GlowEye'], [H1] * 3, 'eye'); m.loft([disc(.72, .5, 10), disc(.68, .8, 10), [EY + N * .92]], ['Dark'], [H1] * 3, 'eye')
m.rock([(-.24, -.2), (.2, -.24), (.24, .2), (-.2, .24)], .1, tuple(EY + N * .84 + X * -.3 + U * .36), (90, 0, 11), 'Head', 'eye', ('White', 'White', 'White'), base=.1)
for i in range(16):      # лучи по блюдцу
    a = 2 * math.pi * i / 16; d = X * math.cos(a) + U * math.sin(a)
    if d[0] < -.55: continue
    m.lock([EY + d * 1.5 + N * .0, EY + d * 1.95 + N * .3, EY + d * (2.75 + .35 * max(0, d[0])) + N * .1], .42, .1, tuple(N), ['Cream', 'Gold'], 'Head', 'face', n=3, w0=.6, border=.55, zig=.05)
for i in range(19):      # тёмный кант из перьев вокруг лица
    a = math.radians(-100 + 200 * i / 18); d = X * math.cos(a) + U * math.sin(a); L = 1.5 + .5 * max(0, d[0])
    m.lock([EY + d * 2.1 - N * .35, EY + d * 2.7 + N * .1, EY + d * (2.5 + L) - N * .7], .55, .16, tuple(N + d * .4), ['Coral', 'Night'] if i % 2 else ['Rose', 'NightD'], 'Head', 'ruff', n=3, w0=.7, border=.5, zig=.08)
# клюв, бровь-галочка, веко
m.lock([(0, -3.3, 15.4), (0, -4.7, 14.9), (0, -4.3, 13.3)], .52, .5, (1, 0, 0), ['GoldD'], 'Head', 'beak', n=5, w0=.8, peak=.3, mirror=False); m.lock([(0, -3.2, 14.3), (0, -3.9, 14.0), (0, -4.0, 13.5)], .34, .2, (0, 0, 1), ['GoldD'], 'Jaw', 'beak', n=3, mirror=False)
m.lock([(.05, -4.3, 15.5), (1.5, -4.75, 16.9), (4.3, -3.3, 18.6)], .5, .34, (.2, -1, .6), ['Night', 'NightL'], 'Head', 'brow', n=5, w0=.45, peak=.45, border=.6, zig=.1)
m.lock([(0, -3.9, 15.6), (0, -4.3, 16.7), (0, -3.4, 18.3)], .5, .22, (0, -1, .4), ['Gold', 'Cream'], 'Head', 'brow', n=4, w0=.3, peak=.5, border=.5, zig=.06, mirror=False)
# серпы
for P, w, t, c in (([(1.6, -1.6, 17.4), (5.0, -1.9, 18.2), (6.6, -.9, 20.2), (5.2, -.2, 23.4)], .95, .42, ('Night', 'NightL', 'Gold')), ([(2.2, -.9, 17.0), (5.2, -.6, 17.2), (7.0, .2, 18.6), (6.8, .8, 21.0)], .75, .34, ('NightD', 'Night', 'Coral')), ([(2.6, -.2, 16.6), (5.0, .3, 16.2), (6.8, 1.0, 17.0), (7.2, 1.6, 18.8)], .6, .3, ('NightD', 'Night', 'Rose'))):
    m.lock(P, w, t, (.2, -1, .3), list(c), 'EarL', 'ears', n=7, w0=.6, peak=.35, border=(.45, .74), zig=.12)
for j, (z, n, L, w) in enumerate(((13.4, 7, 1.7, .95), (14.6, 7, 1.8, 1.0), (15.8, 6, 1.8, 1.0), (16.9, 5, 1.8, .95), (17.8, 3, 1.7, .9))):
    for i in range(n + 1):
        a = math.radians(-8 + 104 * (i + (.5 if j % 2 else 0)) / n); o = A(math.cos(a) if a < 1.555 else 0, math.sin(a), 0)
        if a > 1.6: continue
        c = A(0, -.4, z); T_ = np.linspace(.4, 6, 90); f = h.field(c + o * T_[:, None])
        if not (f > 0).any(): continue
        p = c + o * T_[np.argmax(f > 0)]; m.lock([p - o * .2 + A(0, 0, L * .25), p + o * .35 - A(0, 0, L * .35), p + o * .12 - A(0, 0, L)], w, w * .32, tuple(o + A(0, 0, .3)), ['NightD', 'Night'] if j % 2 else ['Night', 'NightL'], 'Head', 'ruff', n=3, w0=.75, peak=.35, border=.6, zig=.1, mirror=o[0] > .02)
# затылок: луна
def moon(c, r, n, bone, group, col, up=(0, 0, 1)):
    Q = []
    for i in range(7): a = math.radians(-115 + 230 * i / 6) + math.pi; Q.append((r * math.cos(a), r * math.sin(a)))
    I = [(x * .62 + .36 * r, y * .8) for x, y in Q]
    for i in range(6): m.badge(col, [[Q[i], Q[i + 1], I[i + 1], I[i]]], c, n, up, .2, bone, group)
moon((0, 3.2, 16.0), 1.75, (0, 1, .12), 'Head', 'mark', 'GlowStar')

# ---------- перья рядами ----------
CH = lambda s: 'Chest' if s < .55 else 'Body'
def rows(lst):
    """Пояс перьев вокруг тела на высоте z: (z, штук, длина, ширина, спереди (основа, кончик), сзади)."""
    for j, (z, n, L, w, fr, bk) in enumerate(lst):
        for i in range(n + 1):
            a = math.pi * (i + (.5 if j % 2 else 0)) / n
            if a > math.pi + .01: continue
            o = A(math.sin(a), -math.cos(a), 0); mid = abs(o[0]) < .02; o = A(0, o[1], 0) if mid else o; c = A(0, .5, z); T_ = np.linspace(.5, 6, 90); f = b.field(c + o * T_[:, None])
            if not (f > 0).any(): continue
            p = c + o * T_[np.argmax(f > 0)]; cols = fr if o[1] < -.05 else bk; bn = b.weights(p[None], .6)[0]
            m.lock([p - o * .15 + A(0, 0, L * .2), p + o * L * .3 - A(0, 0, L * .4), p + o * L * .1 - A(0, 0, L)], w, w * .34, tuple(o), list(cols), bn, 'fur', n=3, w0=.75, peak=.35, border=.55, zig=.12 * w, mirror=not mid)
CR, PE, CO, RO, NI, ND = ('Cream', 'Gold'), ('Peach', 'Cream'), ('Coral', 'Peach'), ('Rose', 'Coral'), ('Night', 'NightL'), ('NightD', 'Night')
rows([(5.6, 7, 2.0, 1.0, RO, ND), (6.8, 8, 2.1, 1.05, CO, NI), (8.1, 8, 2.2, 1.1, CO, ND), (9.4, 8, 2.2, 1.1, PE, NI), (10.8, 8, 2.3, 1.1, PE, ND), (12.2, 8, 2.3, 1.1, CR, NI), (13.4, 8, 2.4, 1.15, CR, ND)])
for a in range(0, 360, 45):      # штаны
    for z, L, w, c in ((4.6, 1.9, .8, ('Night', 'NightL')), (3.2, 1.6, .65, ('NightL', 'Cream'))): r = math.radians(a + (22 if z < 4 else 0)); o = A(math.cos(r), math.sin(r), 0); p = A(2.05, .3 if z > 4 else .3, z) + o * (1.4 if z > 4 else .95); m.lock([p - o * .3 + A(0, 0, .4), p + o * .5 - A(0, 0, L * .4), p + o * .1 - A(0, 0, L)], w, w * .34, tuple(o), list(c), 'LegL1' if z > 4 else 'LegL2', 'fur', n=3, w0=.75, border=.6, zig=.08)
# лапы: четыре пальца
for x, y, ln in ((-.85, -1.0, 1), (0, -1.3, 1.15), (.85, -1.0, 1), (0, 1.1, .8)):
    d = unit(A(x, y, 0)); o = A(2.1, .7, .55); m.lock([o - d * .3 + A(0, 0, .2), o + d * 1.1 * ln + A(0, 0, .45), o + d * 2.0 * ln - A(0, 0, .15)], .52, .5, (0, 0, 1), ['Gold'], 'LegL3', 'paws', n=4, sides=6, w0=.9, peak=.2, prof=lambda s: 1 - .35 * s if s < .99 else 0); e = o + d * 1.75 * ln; m.lock([e + A(0, 0, .1), e + d * .6 + A(0, 0, .35), e + d * 1.15 - A(0, 0, .5)], .3, .34, tuple(np.cross(d, A(0, 0, 1))), ['Dark'], 'LegL3', 'claws', n=3, w0=.95, peak=.15)

# ---------- крылья: снаружи ночь, внутри заря ----------
BN = [A(*S), A(*E), A(*W), A(*T)]; LN = [np.linalg.norm(BN[i + 1] - BN[i]) for i in range(3)]; TOT = sum(LN)
def on(u):
    d = u * TOT
    for i in range(3):
        if d <= LN[i] or i == 2: k = min(1, d / LN[i]); return BN[i] * (1 - k) + BN[i + 1] * k, i, k
        d -= LN[i]
def wb(i, k):
    j = i + 1 if k > .5 else i - 1; x = max(0, abs(k - .5) - .2) / .3 * .5
    return {f'WingL{i + 1}': 1.0} if j not in (0, 1, 2) or x < .02 else {f'WingL{i + 1}': 1 - x, f'WingL{j + 1}': x}
ang = lambda u: math.radians(-104 + 150 * u ** 1.5)
def feather(u, l, w_, t, cols, bo, off=0.0, curl=.12, n=5, group='wing'):
    p, i, k = on(u); a = ang(u); d = unit(A(math.cos(a), .16, math.sin(a))); s = A(-math.sin(a), 0, math.cos(a)); nrm = unit(np.cross(d, s)); nrm = nrm if nrm[1] < 0 else -nrm; p = p + nrm * off
    m.lock([p + d * .1, p + d * l * .5 + s * l * curl * .6 + nrm * .12, p + d * l - s * l * curl * .3], w_, t, tuple(nrm), cols, wb(i, k), group, n=n, w0=.5, peak=.6, border=bo, zig=.14)
k0 = len(m.t); M = 13
for q in range(M): u = .06 + .94 * q / (M - 1); feather(u, 5.4 + 3.2 * math.sin(math.pi * min(1, u * .75 + .15)), .92, .13, ['Coral', 'Peach', 'GlowDawn'], [.45, .8])
for q in range(10): u = .05 + .92 * q / 9; feather(u, 3.6 + 1.4 * u, .85, .12, ['Rose', 'Coral'], [.6], off=.24, n=3); feather(u, 3.8 + 1.5 * u, .85, .12, ['Rose', 'Coral'], [.6], off=-.24, n=3)
for q in range(8): u = .04 + .92 * q / 7; feather(u, 2.0 + .8 * u, .8, .13, ['Rose'], None, off=.45, n=3); feather(u, 2.1 + .9 * u, .85, .13, ['Coral'], None, off=-.48, n=3)
NIGHT = {'Coral': 'Night', 'Peach': 'NightL', 'Gold': 'NightL', 'GlowDawn': 'GlowStar', 'Rose': 'NightD'}
for t in m.t[k0:]:
    n = np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])
    if n[1] > 0: t[0] = NIGHT[t[0]]
m.lock([(2.6, .2, 12.6), (5.0, 1.8, 10.6), (7.2, 1.9, 9.4)], 1.05, .95, (0, 1, 0), ['Night'], 'WingL1', 'arm', n=5, sides=6, prof=lambda s: .75 + .35 * math.sin(math.pi * s) - .15 * s); m.lock([(6.3, 2.1, 9.2), (7.8, 1.0, 11.2), (8.4, -.1, 13.4), (11.2, .6, 16.4)], .72, .85, (0, 1, 0), ['Night'], [('WingL2', 0), ('WingL3', .5)], 'arm', n=8, sides=6, prof=lambda s: 1.05 - .35 * s - .65 * s ** 4)
for sg, c1, c2 in ((1, 'NightD', 'Night'), (-1, 'Coral', 'Peach')):
    for j, (dz, L) in enumerate(((-.2, 2.6), (.7, 2.0))):
        for q in range(7): u = .0 + .34 * q / 6 + .02 * j; p, i, k = on(u); d = unit(A(.25 + .3 * u, .1 * sg, -1)); o = p + A(0, 1.0 * sg, dz); m.lock([o - d * .3, o + d * L * .5 + A(0, .35 * sg, 0), o + d * L], .85, .2, (0, sg, .2), [c1, c2] if (q + j) % 2 else [c1 if sg > 0 else 'Rose', c1], wb(i, k), 'wing', n=3, w0=.7, peak=.4, border=.6, zig=.1)
# звёзды на ночной стороне
rn = np.random.default_rng(8)
for u, q, k in ((.2, .35, .34), (.38, .62, .26), (.5, .3, .4), (.62, .6, .3), (.74, .28, .26), (.86, .55, .36), (.3, .8, .2), (.9, .25, .2)):
    p, i, kk = on(u); a = ang(u); d = unit(A(math.cos(a), .16, math.sin(a))); m.badge('GlowStar', [[(0, k), (.28 * k, .28 * k), (k, 0), (.28 * k, -.28 * k), (0, -k), (-.28 * k, -.28 * k), (-k, 0), (-.28 * k, .28 * k)]], p + d * (1.2 + 5.5 * q) + A(0, .62 - .5 * q, 0), (0, 1, 0), thick=.16, bone=wb(i, kk) if False else f'WingL{i + 1}', group='star', mirror=True)

# ---------- хвост ----------
for i, (x, bn) in enumerate(((0, 'Tail'), (1.0, 'TailBL'), (1.9, 'TailBL'), (2.7, 'TailBL'))):
    k1 = len(m.t); m.lock([(x * .5, 3.0, 6.6), (x * .9, 4.8, 5.2), (x * 1.35, 6.2 - .25 * i, 2.6 + .35 * i)], .95, .16, (.12 * x, .8, .6), ['Coral', 'Peach', 'Gold'], bn, 'tail', n=5, w0=.55, peak=.6, border=(.45, .75), zig=.12, mirror=x > 0)
    for t in m.t[k1:]:
        n = np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])
        if n[2] > 0: t[0] = NIGHT[t[0]]
if __name__ == '__main__': shots(m, face=(A(0, -2, 15.5), 5))
