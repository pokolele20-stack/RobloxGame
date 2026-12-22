"""Кристальный диметродон. Силуэт: солнце-витраж во всю спину над приземистым хищником, тяжёлая голова с зубами вперёд, хвост дугой с малым парусом.
Поза: грудь поднята, голова вполоборота вверх, пасть приоткрыта, лапы под телом, хвост заведён вбок. Три черты: парус из лучей и стёклышек, клыкастая высокая морда, малахитовая чешуя полосами.
Палитра: малахит, витраж от фиолетового через розовый к янтарю, светлое брюхо, розовое свечение, жёлтый глаз."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
from kit_b import *
HEAD = (0, -5.5, 7.05); PITCH = 9; K = 1.42
TP = [(0, 2.6, 4.2), (0, 4.4, 4.0), (.5, 6.2, 3.0), (2.0, 7.8, 2.3), (4.1, 8.6, 2.6), (5.6, 8.2, 4.1), (5.9, 7.4, 5.6)]
tt = Track(TP, [(0, 0, 1)] * 4 + [(-.2, 0, 1), (-.7, .2, .5), (-1, .3, 0)]); kt = tt.k; at = lambda s: tuple(tt.at(s))
B = {'Body': (None, (0, 1.8, 4.0), (0, -.5, 4.2)), 'Chest': ('Body', (0, -.5, 4.4), (0, -2.6, 4.9)), 'Neck': ('Chest', (0, -2.9, 5.6), (0, -4.4, 6.8)), 'Head': ('Neck', (0, -4.4, 6.8), (0, -8, 6.8)), 'Jaw': ('Head', (0, -5.0, 6.2), (0, -8, 5.6)),
 'LegFL1': ('Chest', (1.35, -2.3, 4.9), (2.2, -1.4, 3.2)), 'LegFL2': ('LegFL1', (2.2, -1.4, 3.2), (2.15, -2.5, 1.0)), 'LegFL3': ('LegFL2', (2.15, -2.5, 1.0), (2.2, -3.3, .3)),
 'LegBL1': ('Body', (1.0, 2.3, 4.1), (1.95, 1.0, 2.9)), 'LegBL2': ('LegBL1', (1.95, 1.0, 2.9), (1.85, 2.9, 1.55)), 'LegBL3': ('LegBL2', (1.85, 2.9, 1.55), (1.95, 2.2, .3)),
 'Tail': ('Body', at(.03), at(kt[2])), 'Tail2': ('Tail', at(kt[2]), at(kt[4])), 'Tail3': ('Tail2', at(kt[4]), at(1)),
 'SailA': ('Chest', (0, -2.4, 5.6), (0, -3, 8.5)), 'SailB': ('Body', (0, .1, 5.3), (0, .1, 10)), 'SailC': ('Body', (0, 2.4, 5.2), (0, 3.4, 8.5))}
m = Model('crystal_dimetrodon', dict(Main='#1f9c70', Deep='#12665c', Light='#69dba0', Belly='#efffdc', Dark='#10303b', Violet='#6a35d8', Magenta='#d63fc4', Rose='#ff7fae', Amber='#ffae2e', Lemon='#fff09c', Gem='#b48cff', GemL='#e6d4ff', Claw='#fff0d0', Mouth='#8c1f4f', Glow='#ff86ee', GlowEye='#ffe34d'), B, gait='trot')

# ---------- тело ----------
b = Body()
b.ball('Chest', (0, -1.95, 4.95), (1.5, 1.7, 1.7), (22, 0, 0)).ball('Chest', (0, -2.95, 5.15), (1.15, 1.0, 1.35)).ball('Body', (0, .2, 4.45), (1.02, 1.95, 1.0), (10, 0, 0)).ball('Body', (0, 2.2, 4.15), (1.2, 1.45, 1.15)).limb('Body', (0, 2.8, 4.2), (0, 4.3, 4.0), 1.05, .85)
b.limb('Neck', (0, -2.6, 5.6), (0, -4.6, 6.9), 1.35, 1.05)
b.ball('LegFL1', (1.35, -2.1, 4.75), (.85, 1.1, 1.3), (22, 16, 0)).limb('LegFL1', (1.6, -1.9, 4.3), (2.2, -1.4, 3.25), .8, .56, .3).limb('LegFL2', (2.2, -1.4, 3.2), (2.15, -2.45, 1.05), .58, .44, .2).ball('LegFL3', (2.15, -2.75, .6), (.6, .7, .52), k=.35)
b.ball('LegBL1', (1.15, 2.1, 3.9), (.95, 1.3, 1.3), (-24, 16, 0)).limb('LegBL1', (1.45, 1.7, 3.6), (1.95, 1.05, 2.95), .95, .64, .3).limb('LegBL2', (1.95, 1.15, 2.95), (1.85, 2.85, 1.6), .62, .4, .22).limb('LegBL3', (1.85, 2.85, 1.55), (1.95, 2.4, .7), .42, .48, .2).ball('LegBL3', (1.95, 2.15, .55), (.58, .7, .48), k=.35)
b.slab((0, 0, .02), (0, 0, -1), .04)
V, F = cast(b, (0, -5.8, -.2), (3.2, 5.4, 8.4), .1, 1000); m.body(V, F, b.weights(V), 'Main')
m.under('Belly', [(-6, 6.6), (-4.6, 6.3), (-3.7, 5.2), (-2.4, 4.2), (.2, 3.95), (2, 3.6), (5, 3.5)], (0, .95)); m.under('Dark', [(-4, .85), (-3, 1.0), (-2.4, 1.45), (-1.9, 1.0), (-1, 1.2)], (1.3, 4)); m.under('Dark', [(1.2, 1.0), (2.2, .95), (2.7, 1.5), (3.6, 1.2)], (1.2, 4))
rt = lambda s: float(np.interp(s, [0, kt[1], kt[3], kt[5], 1], [1.05, .95, .66, .4, .2])); wt = hat(['Body', 'Tail', 'Tail2', 'Tail3'], [0, .16, .5, .82])
N = 15; S = np.linspace(0, 1, N + 1); tube(m, tt, rt, S, 8, lambda i, j: 'Belly' if j in (3, 4) else ('Deep' if j in (0, 7) else 'Main'), wt, 'tail', lambda a: 1.0 - .08 * abs(math.sin(a)))

# чешуя: малахитовые полосы, ряд за рядом от шеи к хвосту
rnd = np.random.default_rng(4)
zc = lambda y: float(np.interp(y, [-4.6, -2.8, -1.8, 0, 2, 5], [6.8, 5.6, 4.9, 4.45, 4.15, 4.0]))      # ось тела
def coat(y): return 'Neck' if y < -3.5 else ('Chest' if y < -.4 else 'Body')
for i in range(15):
    y = -4.3 + 8.4 * i / 14; z = zc(y)
    for a in ((26, 58, 88) if i % 2 else (12, 42, 73, 103)):
        t = math.radians(a); o = A(math.sin(t), 0, math.cos(t)); p = hit(b, (0, y, z), o); n = normal(b, p)
        scale(m, p, A(0, 1, -.12) - n * .05, n, .36, .92, .13, 'Dark' if i % 4 == 0 and a < 95 else ('Deep' if a < 35 else ('Main' if a < 80 else 'Light')), coat(y), 'scales', True, color2='Deep' if a < 60 else None)
for i in range(15):
    s = .06 + .84 * i / 14; c, d, x, u = tt.fr(s)
    for a in ((-95, -60, -24, 24, 60, 95) if i % 2 else (-78, -42, 42, 78)): t = math.radians(a); o = u * math.cos(t) + x * math.sin(t); scale(m, c + o * rt(s) * .93, d, o, .42 * rt(s) + .03, .95 - .35 * s, .13, 'Dark' if i % 4 == 2 else ('Deep' if abs(a) < 50 else 'Main'), wt(s), 'scales')

# ---------- парус ----------
NR = 9; Y0, Y1 = -3.5, 3.4; RAY = []
for i in range(NR):
    u = i / (NR - 1); y = Y0 + (Y1 - Y0) * u; z = hit(b, (0, y, zc(y)), (0, 0, 1))[2] - .12; a = math.radians(-46 + 98 * u); L = 2.5 + 4.7 * math.sin(math.pi * (.08 + .82 * u)) ** .9
    RAY.append((A(0, y, z), A(0, math.sin(a), math.cos(a)), L, u))
def ws(u, h):      # веса паруса: низ сидит на хребте, верх качается
    lo = {'Chest': 1.0} if u < .42 else ({'Body': 1.0} if u > .56 else {'Chest': (.56 - u) / .14, 'Body': (u - .42) / .14}); k_ = [max(0, 1 - abs(u - c) / .45) for c in (.08, .5, .92)]; q = sum(k_); h = min(1, max(0, h) * 1.1) * .9
    w = {n: x * (1 - h) for n, x in lo.items()}
    for n, x in zip(('SailA', 'SailB', 'SailC'), k_): w[n] = x / q * h
    return {n: x for n, x in w.items() if x > .02}
rp = lambda i, h: RAY[i][0] + RAY[i][1] * RAY[i][2] * h + A(0, .5 * h * h * (RAY[i][3] - .3), 0)
NB = 5; LV = [.0, .16, .34, .54, .76, 1.0]; PAL = [('Violet', 'Violet'), ('Violet', 'Magenta'), ('Magenta', 'Rose'), ('Rose', 'Amber'), ('Amber', 'Lemon')]
for i in range(NR - 1):
    cut = lambda h, v: h * (1 - .13 * math.sin(math.pi * v)) * .93      # край между лучами вырезан дугой
    gp = lambda h, v: rp(i, cut(h, v)) * (1 - v) + rp(i + 1, cut(h, v)) * v; uu = lambda v: RAY[i][3] * (1 - v) + RAY[i + 1][3] * v
    ln = lambda j, v: LV[j] + (.055 * (1 if (i + j) % 2 else -1) * (1 if abs(v - .5) > .4 else -1) if 0 < j < NB else 0)      # свинцовые жилки ломаные, общие у соседних стёкол
    for sx in (1, -1):
        for j in range(NB):
            for hf in (0, 1):
                v0, v1 = (0, .5) if hf == 0 else (.5, 1); q = [(ln(j, v0), v0), (ln(j + 1, v0), v0), (ln(j + 1, v1), v1), (ln(j, v1), v1)]; P = [gp(h, v) for h, v in q]; W = [ws(uu(v), h) for h, v in q]
                for t in ((0, 1, 2), (0, 2, 3)):      # тёмная оправа
                    T, w = np.array([P[k_] + A(sx * .035, 0, 0) for k_ in t]), [W[k_] for k_ in t]
                    if np.cross(T[1] - T[0], T[2] - T[0])[0] * sx < 0: T, w = T[[0, 2, 1]], [w[0], w[2], w[1]]
                    m.t.append(['Dark', T, w, 'web' + str(sx)])
                c_ = PAL[j][(i + hf + j) % 2]; c_ = 'GlowEye' if j == 4 and (i + hf) % 4 == 0 else ('Glow' if j == 2 and (i + hf) % 4 == 2 else c_)
                glass(m, [p + A(sx * .05, 0, 0) for p in P], c_, .2, W, 'webglass' + str(sx), (sx, 0, 0), .09)
for i, (p, d, L, u) in enumerate(RAY):      # лучи: кристаллы, сплошь сужаются от корня к острию
    R, q = [], .36 if i % 2 == 0 else .3; e = A(0, d[2], -d[1]); tip = 1.0 + (.5 if i % 2 == 0 else .2) / L; H = (-.05, .1, .34, .62, .88)
    for n_, (h, k_) in enumerate(zip(H, (1.25, 1.1, .92, .84, .72))): c = rp(i, h); R.append([c + (A(1, 0, 0) * math.cos(t) * .9 + e * math.sin(t)) * q * k_ + d * (.12 * (j % 2)) for j, t in enumerate(2 * math.pi * j / 6 for j in range(6))])
    R.append([rp(i, tip)]); m.loft(R, ['Violet', 'Violet', 'Gem', 'GemL', 'Glow'], [ws(u, h) for h in (*H, 1)], 'ray', mirror=False)
for i, (p, d, L, u) in enumerate(RAY):      # друзы у корней лучей
    if i % 2 == 0: gem(m, p + A(.3, .1, -.1), A(.8, .1 + d[1], .8), 1.15 - .25 * abs(u - .5), .27, ['Violet', 'Gem', 'GemL', 'GemL'], coat(p[1]) if u > .05 else 'Neck', 'crystal', 5, .5, mirror=True)
# гребешок с шеи на темя
for y, z, l in ((-4.5, 8.5, 1.3), (-5.2, 8.8, 1.0)): gem(m, (0, y, z - .3), (0, .55, 1), l, .28, ['Violet', 'Gem', 'GemL', 'Glow'], 'Head', 'crystal', 5, .5)

# ---------- голова ----------
Q = .76; m.head([(f * Q, h) for f, h in ((-1.3, [(0, .95), (.6, .85), (1.0, .3), (1.06, -.3), (.74, -.72), (0, -.78)]), (-.5, [(0, 1.3), (.6, 1.2), (1.16, .56), (1.3, -.2), (.95, -.66), (0, -.7)]), (.2, [(0, 1.2), (.5, 1.1), (.98, .56), (1.2, -.18), (.92, -.6), (0, -.64)]), (.68, [(0, .84), (.32, .8), (.58, .4), (.78, -.14), (.74, -.54), (0, -.58)]),
        (1.15, [(0, .72), (.27, .68), (.44, .32), (.6, -.16), (.62, -.6), (0, -.62)]), (1.75, [(0, .76), (.28, .7), (.46, .3), (.6, -.16), (.62, -.68), (0, -.7)]), (2.12, [(0, .7), (.28, .64), (.44, .24), (.54, -.1), (.5, -.44), (0, -.48)]), (2.55, [(0, .58), (.3, .52), (.48, .14), (.6, -.2), (.56, -.68), (0, -.72)]), (2.85, [(0, .32), (.22, .28), (.38, .02), (.44, -.24), (.4, -.64), (0, -.68)]), (3.0, [(0, .0), (.1, -.02), (.2, -.12), (.24, -.3), (.2, -.48), (0, -.52)]))], 'Main')
RJ = rotm(17, 0, 0); jw = lambda f, z, x=0: A(x, .3, -.6) + RJ @ A(0, -f * .93 - .3, z + .6)
m.loft([[jw(f, z, x) for x, z in h] + [jw(f, z, -x) for x, z in reversed(h)] for f, h in ((-.5, [(.8, -.62), (.74, -1.05), (.36, -1.2)]), (.5, [(.7, -.62), (.62, -1.02), (.3, -1.14)]), (1.4, [(.56, -.6), (.48, -.94), (.24, -1.02)]), (2.0, [(.52, -.56), (.44, -.92), (.2, -1.0)]), (2.25, [(.3, -.56), (.24, -.8), (.1, -.84)]))], ['Belly'], [{'Jaw': 1.0}] * 5, 'jaw', mirror=False)
m.loft([[jw(f, z, x) for x, z in ((-w, -.58), (0, -.5), (w, -.58), (0, -.75))] for f, w in ((0, .5), (1.0, .44), (1.9, .22))], ['Mouth'], [{'Jaw': 1.0}] * 3, 'jaw', mirror=False)
m.decal('Mouth', (0, -1, -.5), (0, 0, -1), [(-.62, -1.6), (.62, -1.6), (.9, .6), (-.9, .6)], 'head', both=False, up=(0, -1, 0))
m.decal('Main', (0, -1.1, -.3), (1, 0, 0), [(-1.6, .0), (-1.6, 1), (1.6, 1), (1.6, .0)], 'head', only=('Mouth',))
for q in ([(-1.4, -.5), (-1.4, .16), (-.5, .06), (-.5, -.5)], [(-.5, -.5), (-.5, .06), (.45, .18), (.45, -.5)], [(.45, -.5), (.45, .18), (1.5, .5), (1.9, .3), (1.9, -.5)]): m.decal('Belly', (0, -1.1, -.3), (1, 0, 0), q, 'head')
m.decal('Belly', (0, -2, -.32), (0, -1, 0), [(-.7, -.4), (-.7, .06), (0, .1), (.7, .06), (.7, -.4)], 'head', both=False)
for p in ([(-.42, .05), (-.2, .42), (.06, .42), (-.2, .02)], [(.28, .1), (.5, .5), (.76, .46), (.5, .04)], [(-1.05, -.02), (-.9, .3), (-.68, .3), (-.84, -.02)]): m.decal('Deep', (.7, -1.1, .18), (1, -.1, .35), p, 'head', only=('Main',))      # полосы на морде
EYE = ((.84, -.4, .3), (.8, -.62, .24))
m.decal('Dark', *EYE, [(-.52, -.32), (-.36, .06), (.4, .4), (.58, .2), (.24, -.22), (-.14, -.32)], 'head')
m.decal('GlowEye', *EYE, [(-.27, -.17), (-.22, .07), (.3, .28), (.4, .12), (.14, -.14)], 'head'); m.decal('Dark', *EYE, [(.05, -.16), (.0, .08), (.07, .19), (.12, .02)], 'head')
m.lock([(.16, -.74, .74), (.74, -.6, .62), (1.34, .05, .82), (1.75, .75, 1.5)], .3, .24, (.55, -.5, .7), ['Deep', 'Gem'], 'Head', 'brow', n=7, w0=.45, peak=.42, border=[.66], zig=.05)      # бровь нависает над глазом
for x_, y_, z_, w_, l_, c_ in ((.3, -.95, .6, .2, .55, 'Deep'), (.36, -1.4, .56, .19, .52, 'Dark'), (.52, -.86, .22, .2, .5, 'Dark'), (.54, -1.3, .16, .2, .5, 'Deep'), (.55, -1.72, .06, .17, .42, 'Deep')): o_ = unit(A(.35 if x_ < .4 else 1, -.12, 1 if x_ < .4 else .4)); scale(m, (x_, y_, z_), A(0, 1, .06), o_, w_, l_, .1, c_, 'Head', 'mark', True)      # щитки вдоль морды
for x_, y_, z_, l_ in ((0, -1.05, .7, .5), (0, -1.45, .68, .62), (0, -1.85, .5, .42)): gem(m, (x_, y_, z_), (0, .45, 1), l_, .17, ['Violet', 'Gem', 'Glow', 'Glow'], 'Head', 'mark', 5, .4)      # гребешок на носу
m.lock([(.24, -1.75, .52), (.42, -1.98, .48), (.4, -2.2, .12)], .13, .12, (1, -.2, .4), ['Light'], 'Head', 'nose', n=4, sides=5, w0=.5, peak=.6); m.decal('Dark', (.46, -2.1, .28), (.9, -1, .1), [(-.11, -.06), (-.02, .11), (.13, .06), (.05, -.1)], 'nose')
for x, f, l, w in ((.36, 2.06, .5, .12), (.5, 1.92, .92, .16), (.54, 1.3, .84, .15), (.58, 1.0, .38, .1), (.6, .76, .5, .11), (.66, .5, .34, .1)): m.lock([(x, -f, -.42), (x + .04, -f - .08, -.42 - l * .55), (x - .02, -f + .12 * l, -.42 - l)], w, w, (0, 1, 0), ['Claw'], 'Head', 'teeth', n=3, w0=1, peak=.01)
for x, f, l, w in ((.34, 1.98, .62, .13), (.46, 1.6, .5, .11), (.5, 1.15, .32, .1), (.54, .75, .36, .1)): p = jw(f, -.6, x); m.lock([p, p + A(.04, -.03, l * .55), p + A(0, .08, l)], w, w, (0, 1, 0), ['Claw'], 'Jaw', 'teeth', n=3, w0=1, peak=.01)
# воротник-витраж за скулой и кристаллы между его лепестками
for p, w_, c in (([(1.0, .0, .55), (1.75, .3, .95), (2.35, .95, 1.5)], .42, ['Violet', 'Magenta', 'Amber']), ([(1.12, .0, .1), (2.0, .3, .2), (2.75, .95, .35)], .46, ['Violet', 'Magenta', 'Amber']), ([(1.05, .0, -.38), (1.8, .25, -.6), (2.35, .85, -.95)], .42, ['Violet', 'Magenta', 'Amber'])): m.lock(p, w_, .13, (.45, -1, .1), c, 'Head', 'ruff', n=6, w0=.6, peak=.5, border=[.4, .72], zig=.07)
for p, d, l, w in (((1.02, .02, .34), (1, .75, .42), 1.05, .2), ((1.08, .02, -.14), (1, .75, -.12), 1.05, .2)): gem(m, p, d, l, w, ['Gem', 'GemL', 'Glow', 'Glow'], 'Head', 'ruff', 5, .5, mirror=True)
for f, l in ((1.7, .5), (1.2, .62), (.65, .5)): p = jw(f, -1.0); m.lock([p + A(0, 0, .15), p + A(0, .05, -l * .5), p + A(0, .3, -l)], .15, .15, (1, 0, 0), ['Light'], 'Jaw', 'beard', n=3, mirror=False)
for y, r_, n_, c in ((-.15, 1.22, 5, 'Deep'), (.3, 1.14, 4, 'Main'), (.7, 1.05, 5, 'Dark')):
    for q_ in range(n_):
        t = math.radians(8 + 112 * (q_ + .5 * (n_ == 4)) / 4); o = A(math.sin(t), 0, math.cos(t)); scale(m, A(0, y, .12) + o * r_ * .92, A(0, 1, -.05), o, .36, .85, .16, c, 'Head', 'ruff', True, low=.12)
gem(m, (0, -.62, 1.08), (0, -.25, 1), .95, .28, ['Gem', 'GemL', 'Glow', 'Glow'], 'Head', 'mark', 6, .35, flat=1.0); m.place(('head', 'jaw', 'brow', 'nose', 'teeth', 'ruff', 'beard', 'mark'), HEAD, (PITCH, 0, 0), K)

# ---------- лапы и плечи ----------
m.paw('LegFL3', (2.17, -2.55), 1.75, 1.25, .85, 'Dark', 'Claw', toes=5, spread=24, claw_l=.75); m.paw('LegBL3', (1.95, 2.45), 1.6, 1.3, .8, 'Dark', 'Claw', toes=5, spread=22, claw_l=.75)
for c0, c1, bn, r, ang_ in (((1.5, -2.2, 5.1), (2.2, -1.45, 3.3), 'LegFL1', .9, (-50, 0, 50)), ((1.25, 2.2, 4.4), (1.95, 1.1, 3.0), 'LegBL1', 1.1, (-55, 0, 55))):      # щитки на плече и бедре
    c0, c1 = A(*c0), A(*c1); d = unit(c1 - c0); o1 = unit(A(1, 0, .3) - d * (A(1, 0, .3) @ d)); o2 = np.cross(d, o1)
    for i, f_ in enumerate((.0, .34, .68)):
        for a in (ang_ if i % 2 == 0 else (-26, 26)):
            t = math.radians(a); o = o1 * math.cos(t) + o2 * math.sin(t); p = hit(b, c0 + (c1 - c0) * f_ - o * .3, o, 2.5); n = normal(b, p); scale(m, p, d, n, .42, 1.05, .2, 'Deep' if i % 2 else 'Main', bn, 'scales', True, color2='Light' if i == 0 else None)
for p, d, l, w, bn in (((1.6, -2.3, 5.8), (.75, .3, 1), 1.35, .32, 'Chest'), ((2.05, -1.9, 5.3), (1, .4, .6), 1.0, .26, 'LegFL1'), ((1.3, -1.7, 5.9), (.6, .6, 1), .95, .24, 'Chest'), ((2.4, -1.15, 3.3), (.5, 1, .25), .85, .2, 'LegFL1'), ((1.85, 3.1, 1.6), (.3, 1, .35), .75, .18, 'LegBL2')): gem(m, p, d, l, w, ['Violet', 'Gem', 'GemL', 'Glow'], bn, 'crystal', 5, .5, mirror=True)
for i, (y, z) in enumerate(((-4.6, 5.9), (-4.35, 5.35), (-4.1, 4.75), (-3.75, 4.2), (-3.2, 3.8), (-2.5, 3.6))):      # грудные щитки
    for x in (0, .62): p = hit(b, (x * .6, y + 1.6, z + .5), (x * .25, -1, -.45)); n = normal(b, p); scale(m, p + A(0, 0, .1), A(x * .1, .35, -1), n, .46, 1.05, .12, 'Belly' if x == 0 else 'Light', 'Neck' if i < 2 else 'Chest', 'scutes', x > 0)
for (x, y, z, l, bn) in ((2.2, -1.8, 2.8, 1.0, 'LegFL2'), (2.18, -2.2, 2.05, .85, 'LegFL2'), (2.0, 1.75, 2.75, .9, 'LegBL2'), (1.98, 2.3, 2.2, .75, 'LegBL2')):      # чешуя на голенях
    for a in ((-8, 62, 112) if 'F' in bn else (-8, 62)): t = math.radians(a); o = A(math.cos(t), -math.sin(t), .1); p = hit(b, A(x, y, z) - o * .4, o, 1.6); scale(m, p, A(0, .25 if 'B' in bn else -.3, -1), o, .3, l, .14, 'Deep', bn, 'scales', True)
# хвост: кристаллы по хребту и малый парус на конце
for i, s in enumerate((.14, .22, .3, .38, .46, .54)): c, d, x, u = tt.fr(s); gem(m, c + u * rt(s) * .8, u + d * .5, 1.75 - .14 * i, .42 - .03 * i, ['Violet', 'Gem', 'GemL', 'Glow' if i % 2 == 0 else 'GemL'], wt(s), 'crystal', 5, .5)
FN_ = []
for s, l, a in ((.62, 1.1, 40), (.71, 1.6, 45), (.8, 2.0, 42), (.89, 2.2, 32), (.96, 2.3, 14), (1.0, 2.2, -8)):
    c, d, x, u = tt.fr(s); g = u * math.sin(math.radians(a + 25)) + d * math.cos(math.radians(a + 25)); FN_.append((c, unit(g), l, x, s)); m.lock([c, c + g * l * .5, c + g * (l + .5)], .13, .13, tuple(x), ['Gem', 'Glow'], wt(s), 'ray', n=4, sides=5, border=[.72], w0=.9, peak=.1, mirror=False)
for i in range(len(FN_) - 1):
    (c0, g0, l0, x0, s0), (c1, g1, l1, x1, s1) = FN_[i], FN_[i + 1]
    for sx in (1, -1):
        for j, (h0, h1) in enumerate(((0, .36), (.36, .68), (.68, .95))):
            n = unit(x0 + x1) * sx; P = [c0 + g0 * l0 * h0, c0 + g0 * l0 * h1, c1 + g1 * l1 * h1, c1 + g1 * l1 * h0]; W = [wt(s0), wt(s0), wt(s1), wt(s1)]
            for t in ((0, 1, 2), (0, 2, 3)):
                T, w = np.array([P[k_] + n * .03 for k_ in t]), [W[k_] for k_ in t]
                if np.cross(T[1] - T[0], T[2] - T[0]) @ n < 0: T, w = T[[0, 2, 1]], [w[0], w[2], w[1]]
                m.t.append(['Dark', T, w, 'web2' + str(sx)])
            glass(m, [p + n * .045 for p in P], ('Violet', 'Magenta', 'Amber')[j] if i % 2 else ('Magenta', 'Rose', 'Lemon')[j], .08, W, 'webglass2' + str(sx), n, .1)
fit(m, 10.6)
if __name__ == '__main__': shots(m, face=(A(0, -6.3, 5.9), 2.7))
