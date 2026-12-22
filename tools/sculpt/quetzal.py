"""Кетцалькоатль туманности. Силуэт: шея-башня, клюв-копьё вперёд и хвост кометы назад от темени, под ними два узких острых паруса.
Поза: сел на утёс и расправил крылья, грудь поднята, клюв чуть приоткрыт, две ленты хвоста уходят назад S-дугой.
Три главные черты: гребень-комета (раскалённое ядро и шлейф), крылья с галактикой и созвездиями, шея в ярусах пуха.
Палитра: полночь, бирюза, мята, розово-персиковая туманность, золото кометы."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
LG = 1.9      # на столько тело поднято ногами
HEAD = (0, -2.8, 14.0); PITCH = 9; KH = 1.42
S, E, W, T = (.95, -.5, 6.5), (3.2, .9, 6.2), (4.9, -1.2, 9.9), (11.6, 2.4, 14.6)      # плечо, локоть, кисть, конец летательного пальца
NP = [(0, -.7, 6.4), (0, -4.4, 8.2), (0, 1.0, 11.2), (0, -2.5, 13.8)]
TL = [(.3, 1.9, 4.7), (.9, 4.6, 4.6), (2.2, 7.6, .0), (3.0, 11.4, 3.4), (4.4, 12.4, .4)]
at = lambda P, s: tuple(_bez([A(*p) for p in P], s))
B = {'Body': (None, (0, 1.6, 4.8), (0, .2, 5.6)), 'Chest': ('Body', (0, .2, 5.6), (0, -.9, 6.5)), 'Neck': ('Chest', NP[0], at(NP, .5)), 'Neck2': ('Neck', at(NP, .5), NP[3]), 'Head': ('Neck2', NP[3], (0, -4.8, 13.7)), 'Jaw': ('Head', (0, -3.3, 13.5), (0, -9, 12.5)),
 'Crest': ('Head', (0, -2.7, 15.3), (0, .5, 16.4)), 'WingL1': ('Chest', S, E), 'WingL2': ('WingL1', E, W), 'WingL3': ('WingL2', W, T),
 'LegBL1': ('Body', (.75, 1.3, 4.6), (1.2, -.1, 2.9)), 'LegBL2': ('LegBL1', (1.2, -.1, 2.9), (1.05, 1.7, .5)), 'LegBL3': ('LegBL2', (1.05, 1.7, .5), (1.1, .4, -1.7)),
 'TailL1': ('Body', TL[0], at(TL, .34)), 'TailL2': ('TailL1', at(TL, .34), at(TL, .67)), 'TailL3': ('TailL2', at(TL, .67), TL[4])}
m = Model('nebula_quetzal', dict(Main='#2b3a80', Deep='#182150', Dark='#0d1026', Teal='#1d92a3', Mint='#7be8c8', Violet='#7a46c8', Rose='#e2559b', Peach='#ffb07c', Beak='#ffb52b', BeakD='#e85d2c', Pale='#eef7ff', Glow='#ffd44a', GlowStar='#8ef4ff'), B, gait='bird')

b = Body()
b.ball('Chest', (0, -.35, 5.85), (1.18, 1.3, 1.3), (30, 0, 0)).ball('Body', (0, 1.0, 5.1), (.86, 1.3, .84), (-24, 0, 0)).ball('Body', (0, 1.8, 4.6), (.7, .8, .7))
T_ = np.linspace(0, 1, 9)
for i in range(8): b.limb('Chest' if i < 1 else 'Neck' if T_[i] < .5 else 'Neck2', at(NP, T_[i]), at(NP, T_[i + 1]), 1.1 - 1.15 * T_[i] + .72 * T_[i] ** 2, 1.1 - 1.15 * T_[i + 1] + .72 * T_[i + 1] ** 2, .4 if i < 2 else .2)
b.ball('Chest', (.85, -.4, 6.3), (.6, .8, .65), k=.35)
b.ball('LegBL1', (.85, .95, 4.4), (.72, 1.0, 1.15), (-24, 0, 0), k=.35).limb('LegBL1', (1.0, .6, 4.0), (1.2, -.05, 2.9), .7, .38, .2)
V, F = b.mesh((0, -4.6, 1), (2.2, 3, 14.6), .09, 640); m.body(V, F, b.weights(V), 'Main')
# голени и стопы: колено вперёд, пятка назад, четыре пальца
m.lock([(1.2, -.2, 3.2), (1.24, .35, 2.0), (1.05, 1.85, .25)], .34, .46, (1, 0, 0), ['Main', 'Teal', 'Beak'], 'LegBL2', 'leg', n=6, sides=6, border=[.25, .5], zig=.1, prof=lambda s: 1.0 - .58 * s)
m.lock([(1.05, 1.95, .62), (1.08, 1.3, -.6), (1.1, .35, -1.78)], .23, .27, (1, 0, 0), ['BeakD', 'Beak'], 'LegBL3', 'leg', n=5, sides=6, border=[.3], zig=.08, prof=lambda s: 1.0 - .2 * math.sin(math.pi * s) if s < .99 else 0)
m.lock([(1.05, 1.6, .4), (1.05, 2.2, .5), (1.05, 2.65, .95)], .13, .13, (1, 0, 0), ['Dark'], 'LegBL3', 'leg', n=2, w0=1, peak=.05)
for x, y in ((.4, -.55), (.88, -.95), (1.4, -.92), (1.85, -.5)):
    a, e = A(1.1, .6, .28 - LG), A(x, y, .14 - LG); d = unit(e - a); m.lock([a, (a + e) / 2 + A(0, 0, .16), e + d * .12], .2, .17, (0, 0, 1), ['Beak'], 'LegBL3', 'leg', n=3, sides=5, w0=.9, peak=.1, prof=lambda s: 1 - .35 * s if s < .99 else 0); m.lock([e - d * .05 + A(0, 0, .04), e + d * .3 + A(0, 0, .12), e + d * .55 - A(0, 0, .13)], .1, .12, tuple(np.cross(d, A(0, 0, 1))), ['Dark'], 'LegBL3', 'leg', n=2, w0=1, peak=.05)

# ---------- голова около нуля: узкий череп, клюв-копьё с режущим краем, бровь-гребень, ядро кометы на лбу ----------
m.head([(-.95, [(0, .5), (.35, .42), (.52, .12), (.5, -.2), (.3, -.48), (0, -.52)]),
        (-.35, [(0, .82), (.42, .7), (.7, .22), (.7, -.2), (.44, -.55), (0, -.58)]),
        (.3, [(0, .78), (.4, .68), (.66, .22), (.66, -.2), (.44, -.5), (0, -.52)]),
        (.85, [(0, .52), (.3, .46), (.48, .12), (.5, -.2), (.36, -.4), (0, -.42)])], 'Main', 'Head', 'head')
rb = lambda f, h: [A(x, -f, z) for x, z in h] + [A(-x, -f, z) for x, z in reversed(h) if x > 1e-6]
BK = [(.5, [(0, .84), (.18, .66), (.5, .12), (.56, -.22), (0, -.32)]), (1.2, [(0, .78), (.14, .58), (.42, .04), (.48, -.22), (0, -.31)]), (2.3, [(0, .52), (.12, .36), (.31, -.01), (.37, -.2), (0, -.28)]), (3.4, [(0, .27), (.1, .16), (.22, -.05), (.26, -.18), (0, -.25)]), (4.4, [(0, .08), (.07, .02), (.14, -.08), (.16, -.17), (0, -.22)])]
m.loft([rb(*q) for q in BK] + [[A(0, -5.7, -.24)]], ['BeakD', 'Beak', 'Beak', 'Dark', 'Dark'], [{'Head': 1.0}] * 6, 'beak', mirror=False)
RJ = rotm(7, 0, 0); jw = lambda P: [RJ @ (p - A(0, 0, -.35)) + A(0, 0, -.35) for p in P]
m.loft([jw(rb(f, h)) for f, h in ((.3, [(0, -.34), (.46, -.32), (.4, -.6), (0, -.72)]), (1.4, [(0, -.32), (.38, -.3), (.3, -.56), (0, -.72)]), (2.5, [(0, -.3), (.26, -.28), (.2, -.48), (0, -.62)]), (3.7, [(0, -.27), (.15, -.25), (.12, -.38), (0, -.46)]))] + [jw([A(0, -5.2, -.27)])], ['BeakD', 'Beak', 'Beak', 'Dark'], [{'Jaw': 1.0}] * 5, 'beak', mirror=False)
for f, z in ((.95, .72), (1.55, .62), (2.15, .48)): m.lock([(.0, -f - .3, z - .1), (0, -f - .1, z + .25), (0, -f + .55, z + .52)], .26, .07, (1, 0, 0), ['BeakD', 'Glow'], 'Head', 'beak', n=3, w0=1, peak=.05, border=[.6], mirror=False)      # зазубрины килем
m.lock([(.3, -1.5, .22), (.34, -1.75, .22), (.25, -2.05, .13)], .05, .05, (1, 0, .5), ['Dark'], 'Head', 'beak', n=2)
EYE = ((.63, -.42, .12), (.92, -.36, .16))
m.decal('Dark', *EYE, [(-.62, -.3), (-.34, .02), (.36, .36), (.95, .42), (.5, .02), (.05, -.24)], 'head', depth=.8)
m.decal('GlowStar', *EYE, [(-.24, -.12), (-.2, .05), (.24, .26), (.33, .12), (.1, -.12)], 'head', depth=.8)
m.decal('Dark', *EYE, [(.03, -.12), (.0, .07), (.06, .18), (.1, .02)], 'head', depth=.8)
m.lock([(.2, -1.0, .36), (.6, -.72, .42), (.95, .0, .66)], .17, .11, (.6, -.4, .75), ['Beak'], 'Head', 'brow', n=4, w0=.45, peak=.5)
for p, w, c in (([(.55, -.1, .2), (1.05, .35, .3), (1.35, 1.15, .7)], .28, 'Main'), ([(.58, -.15, -.12), (1.15, .3, -.12), (1.5, 1.05, .0)], .32, 'Teal'), ([(.46, -.2, -.38), (.95, .15, -.52), (1.2, .8, -.85)], .3, 'Mint'), ([(.25, -.3, -.5), (.45, -.1, -1.0), (.5, .3, -1.55)], .26, 'Pale')): m.lock(p, w, .13, (.75, -.6, .1), [c], 'Head', 'ruff', n=4, w0=.7, peak=.32)
# комета: ядро и шлейф
CM = A(0, -.62, 1.12); NV = [unit(A(*v)) for v in ((0, -1, 0), *[(math.cos(a), -.42, math.sin(a)) for a in np.linspace(0, 2 * math.pi, 6)[:5]], *[(math.cos(a), .42, math.sin(a)) for a in np.linspace(math.pi / 5, 2.2 * math.pi, 6)[:5]], (0, 1, 0))]
NF = [(0, 1 + i, 1 + (i + 1) % 5) for i in range(5)] + [(1 + i, 6 + i, 1 + (i + 1) % 5) for i in range(5)] + [(6 + i, 6 + (i + 1) % 5, 1 + (i + 1) % 5) for i in range(5)] + [(11, 6 + (i + 1) % 5, 6 + i) for i in range(5)]
for f in NF:
    P = np.array([CM + NV[i] * .5 for i in f]); P = P if np.cross(P[1] - P[0], P[2] - P[0]) @ (P.mean(0) - CM) > 0 else P[[0, 2, 1]]; m.t.append(['Glow', P, [{'Crest': 1.0}] * 3, 'comet'])      # ядро
for x, a, l, w, t_, dz, cs in ((0, 17, 7.6, .7, .42, .0, ('Glow', 'Beak', 'BeakD', 'Rose')), (.28, 13, 6.0, .54, .3, -.05, ('Beak', 'BeakD', 'Rose', 'Violet')), (.2, 27, 5.2, .44, .28, .22, ('Glow', 'Beak', 'BeakD', 'Rose')), (.42, 4, 4.6, .42, .24, -.22, ('BeakD', 'Rose', 'Violet', 'Main')), (0, 38, 3.4, .34, .24, .32, ('Glow', 'Beak', 'BeakD', 'BeakD')), (.52, -6, 3.0, .32, .2, -.42, ('Rose', 'Violet', 'Main', 'Main'))):      # шлейф: все струи назад, концы чуть опадают
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); d = A(x * .5, ca, sa); p = CM + A(x, .0, dz); u_ = A(0, -sa, ca)
    m.lock([p - d * .1, p + d * l * .33 + u_ * .07 * l, p + d * l * .68 + u_ * .06 * l, p + d * l - u_ * .1 * l], w, t_, (0, -sa * .3, 1) if x else (1, 0, 0), list(cs), 'Crest', 'comet', n=8, w0=.6, peak=.25, border=[.2, .45, .72], zig=.14, mirror=x > 0) if x else m.lock([p - d * .1, p + d * l * .33 + u_ * .07 * l, p + d * l * .68 + u_ * .06 * l, p + d * l - u_ * .1 * l], w, t_, (1, 0, 0), list(cs), 'Crest', 'comet', n=8, sides=6, w0=.6, peak=.25, border=[.2, .45, .72], zig=.14, mirror=False)
m.place(('head', 'beak', 'ruff', 'brow', 'comet'), HEAD, (PITCH, 0, 0), KH)

# ---------- крылья ----------
def lead(u):
    if u < .16: k = u / .16; return A(*S) * (1 - k) + A(*E) * k
    if u < .4: k = (u - .16) / .24; return A(*E) * (1 - k) + A(*W) * k
    return _bez([A(*W), A(5.8, -1.6, 13.2), A(9.2, -.2, 15.0), A(*T)], (u - .4) / .6)
TR = [A(*p) for p in ((1.0, 1.9, 3.2), (3.2, 4.0, 1.8), (7.6, 4.4, 6.2), (10.2, 3.6, 11.0), T)]
VB = [0, .14, .3, .46, .62, .78, .93, 1]; NU = 21
G = np.zeros((NU + 1, len(VB), 3)); N_ = np.zeros((NU + 1, 3))
for i in range(NU + 1):
    u = i / NU; a, c = lead(u), _bez(TR, u ** .85); e = c - a; ext = e * (.1 if i % 3 == 0 else -.06) * (0 if i in (0, NU) else 1)
    d = unit(lead(min(1, u + .02)) - lead(max(0, u - .02))); n = np.cross(d, e); N_[i] = unit(n if n[1] > 0 else -n)
    for j, v in enumerate(VB): G[i, j] = a + (e + ext) * v + A(0, .55, 0) * math.sin(math.pi * v) * math.sin(math.pi * min(1, u * 1.15)) + (d * .1 * (1 if i % 2 else -1) if 0 < j < len(VB) - 2 else 0)
def ww(u, v):
    r = {'Body': max(0, (v - .35) / .65) * max(0, 1 - u / .22), 'Chest': max(0, .5 - v) * max(0, 1 - u / .1)}; r = {k: x for k, x in r.items() if x > .02}; q = 1 - sum(r.values())
    x1, x2 = max(0, min(1, (u - .08) / .16)), max(0, min(1, (u - .32) / .16)); r.update({k: x * q for k, x in (('WingL1', 1 - x1), ('WingL2', x1 * (1 - x2)), ('WingL3', x1 * x2)) if x * q > .02}); return r
def wcol(i, j, q):
    u = (i + (.33 if q else .66)) / NU; k = j + (.5 if q else 0) + (.4 if i % 2 else 0); r = math.hypot((u - .6) / .3, (VB[j] + (.1 if q else .04) - .44) / .36) + (.09 if (i + q) % 2 else 0)
    if j == len(VB) - 2: return 'Mint'
    for lim, c in ((.3, 'Peach'), (.58, 'Rose'), (.86, 'Violet')):
        if r < lim: return c
    return 'Deep' if k < 1.6 else 'Main' if k < 3.6 else 'Teal' if k < 5.6 else 'Mint'
for sx in (1, -1):
    for sg in (1, -1):
        for i in range(NU):
            for j in range(len(VB) - 1):
                P4 = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                for q, t in enumerate(((0, 1, 2), (0, 2, 3)) if i % 2 else ((0, 1, 3), (1, 2, 3))):
                    P = np.array([(G[P4[k]] + N_[P4[k][0]] * .035 * sg) * A(sx, 1, 1) for k in t]); w = [{side(z, sx < 0): x for z, x in ww(P4[k][0] / NU, VB[P4[k][1]]).items()} for k in t]; nn = np.cross(P[1] - P[0], P[2] - P[0])
                    if np.linalg.norm(nn) < 1e-6: continue
                    if (nn @ (N_[i] * A(sx, 1, 1))) * sg < 0: P, w = P[[0, 2, 1]], [w[0], w[2], w[1]]
                    m.t.append([wcol(i, j, q), P, w, 'web' + str(sg)])
def onwing(u, v, h):
    """Точка и нормаль на перепонке."""
    fi, vj = u * NU, np.interp(v, VB, range(len(VB))); i, j = min(int(fi), NU - 1), min(int(vj), len(VB) - 2); a, c = fi - i, vj - j
    return G[i, j] * (1 - a) * (1 - c) + G[i + 1, j] * a * (1 - c) + G[i, j + 1] * (1 - a) * c + G[i + 1, j + 1] * a * c + N_[i] * h, N_[i]
def spark(u, v, k, c='GlowStar'):
    for sg in (1, -1):
        o, n = onwing(u, v, .05 * sg); n = n * sg; x = unit(np.cross(A(0, 0, 1), n)); y = np.cross(n, x); m.loft([[o + (x * math.cos(math.pi * i / 4) + y * math.sin(math.pi * i / 4) * 1.3) * k * (1 if i % 2 == 0 else .3) for i in range(8)], [o + n * .1]], [c], [ww(u, v)] * 2, 'stars')
def streak(pts, w, c='GlowStar'):
    for sg in (1, -1):
        Q = [onwing(u, v, .06 * sg)[0] for u, v in pts]; n = onwing(*pts[len(pts) // 2], 0)[1] * sg; R = []
        for i, q in enumerate(Q): d = unit(Q[min(i + 1, len(Q) - 1)] - Q[max(0, i - 1)]); x = np.cross(d, n); k = w * math.sin(math.pi * (i + .6) / (len(Q) + .2)) ** .7; R.append([q + x * k, q + n * .06, q - x * k])
        m.loft(R, [c], [ww(*p) for p in pts], 'stars')
UC, VC = .6, .44      # галактика: ядро и два рукава
spark(UC, VC, .42, 'Glow')
for ph in (0, math.pi):
    streak([(UC + .27 * r ** .8 * math.cos(ph + 4.6 * r), VC + .42 * r ** .8 * math.sin(ph + 4.6 * r)) for r in np.linspace(.12, .95, 9)], .2, 'Glow'); streak([(UC + .23 * r * math.cos(ph + .9 + 4.0 * r), VC + .36 * r * math.sin(ph + .9 + 4.0 * r)) for r in np.linspace(.4, .95, 5)], .1)
CS = [(.2, .5, .2), (.3, .32, .28), (.38, .56, .2), (.34, .78, .24)]; CS2 = [(.9, .42, .26)]
for q in CS + CS2 + [(.46, .82, .18), (.74, .16, .2)]: spark(*q)
for C_ in (CS,):
    for a, c in zip(C_, C_[1:]): streak([(a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t) for t in (.18, .5, .82)], .035)
# рука: плечо, предплечье, кисть с тремя когтями и летательный палец
m.lock([(.5, -.45, 6.4), (1.9, .3, 6.5), (3.15, 1.0, 6.2)], .56, .56, (0, 0, 1), ['Main'], 'WingL1', 'arm', n=4, sides=6, prof=lambda s: 1.1 - .35 * s if s < .99 else 0)
m.lock([(2.95, 1.1, 5.9), (3.7, .35, 7.7), (4.95, -1.3, 10.15)], .46, .46, (0, 1, 0), ['Main'], 'WingL2', 'arm', n=5, sides=6, prof=lambda s: .85 + .3 * math.sin(math.pi * min(1, s * 1.6)) - .35 * s if s < .99 else 0)
FP = [A(*W), A(5.8, -1.6, 13.2), A(9.2, -.2, 15.0), A(*T)]
m.lock([tuple(p) for p in FP], .34, .34, (0, 1, 0), ['Teal', 'Deep', 'Teal', 'Mint', 'Glow'], 'WingL3', 'arm', n=11, sides=6, border=[.24, .3, .62, .88], zig=.06, prof=lambda s: 1.05 - .85 * s if s < .99 else 0)
for dx, dy, dz in ((-.5, -.5, .75), (-.15, -.95, .5), (-.75, -.35, .1)): c = A(4.85, -1.35, 10.0); v = A(dx, dy, dz); m.lock([c, c + v * .8 + A(0, 0, .15), c + v * 1.45 - A(0, .1, .25)], .16, .16, (1, .3, 0), ['BeakD', 'Dark'], 'WingL2', 'arm', n=3, sides=5, w0=1, peak=.05, border=[.4])

# ---------- пух: шея ярусами, воротник-звезда, спина, бёдра ----------
RW = (.03, .145, .26, .375, .49, .605, .71); PF = NP[::-1]
m.fur(PF, (1.0, 1.7), RW, 4, (1.35, 1.9), (.42, .7), ['Deep', 'Main', 'Violet', 'Main', 'Teal', 'Main', 'Teal'], lambda s: 'Neck2' if s < .5 else 'Neck', arc=(0, 112), out=.3, up=(0, 1, .3), surf=b, n=3, thick=.3)
m.fur(PF, (1.0, 1.7), RW, 2, (1.2, 1.8), (.42, .66), ['Pale', 'Peach', 'Pale', 'Mint', 'Pale', 'Mint', 'Pale'], lambda s: 'Neck2' if s < .5 else 'Neck', arc=(132, 180), out=.26, up=(0, 1, .3), surf=b, n=3, thick=.3)
m.fur([(0, -1.2, 7.2), (0, -.6, 6.2), (0, .1, 5.0)], 1.9, (.05, .4), 7, (2.0, 1.6), (.68, .62), ['Teal', 'Main'], 'Chest', out=.24, up=(0, 1, .5), surf=b, n=3, thick=.26, tip='Mint', border=.7)
m.fur([(0, .2, 6.2), (0, 1.2, 5.6), (0, 2.4, 4.6)], 1.3, (.1, .4, .7), 3, (1.6, 1.5), (.56, .5), ['Deep', 'Main', 'Teal'], 'Body', arc=(0, 105), out=.16, up=(0, .3, 1), surf=b, n=3, thick=.28)
for q in range(5):
    a = math.radians(-70 + 58 * q); o = A(math.cos(a), math.sin(a), 0)
    for z, l, c, r_ in ((4.35, 1.5, 'Main', .72), (3.75, 1.15, 'Teal', .56)): p = A(1.0, .75 - (4.35 - z) * .7, z) + o * r_ * A(.85, 1.1, 1); m.lock([p - o * .12 + A(0, 0, .25), p + o * .16 - A(0, .1, l * .45), p - o * .14 + A(.04, -.3, -l)], .44, .12, tuple(o), [c], 'LegBL1', 'fur', n=2, w0=.75)
# ленты хвоста
for k_, (P, w) in enumerate(((TL, .42),)):
    m.lock(P, w * 1.15, .22, (.8, -.3, .7), ['Deep', 'Teal', 'Mint', 'Glow'], [('TailL1', 0), ('TailL2', .34), ('TailL3', .67)], 'tail', n=12, sides=4, border=[.2, .55, .86], zig=.16, prof=lambda s: .5 + .15 * s + 1.0 * math.sin(math.pi * min(1, max(0, (s - .6) / .4)) ** 1.3) if s < .995 else 0)
m.fur([(0, 1.6, 4.9), (0, 2.4, 4.4), (0, 3.6, 3.9)], .6, (.1, .4), 3, (1.7, 1.9), (.44, .46), ['Main', 'Teal'], 'Body', arc=(0, 150), out=.2, up=(0, .3, 1), n=3, thick=.28, tip='Mint', border=.68)
for t in m.t: t[1] = t[1] + A(0, 0, LG)
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, u_ + A(0, 0, LG), v_ + A(0, 0, LG))
SC = .565
for t in m.t: t[1] = t[1] * SC
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, u_ * SC, v_ * SC)
if __name__ == '__main__': shots(m, face=(A(0, -4.2, 14.5 + LG) * SC, 3.0))
