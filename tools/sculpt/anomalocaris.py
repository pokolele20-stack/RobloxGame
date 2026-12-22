"""Звёздный аномалокарис. Силуэт: S-дуга, перед поднят как у кобры, по бокам крыльями расходятся лопасти, впереди два шипастых хобота, сзади веер хвоста.
Поза: парит, хватательные лапы занесены для броска, лопасти бегут волной.
Три главные черты: глаза-шары на стеблях под бронёй-бровью, закрученные шипастые лапы, ряды лопастей с горящей кромкой.
Палитра: чёрно-синий хитин, индиго, малиново-коралловые лопасти, золото кромок, бирюзовые звёзды."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -3.35, 7.15); PITCH = 12; KH = 1.12
CP = [(0, -3.0, 6.8), (0, -1.9, 6.0), (0, -1.5, 2.0), (0, 2.4, 1.6), (0, 5.0, 3.0), (0, 6.0, 5.4)]      # хребет от затылка к хвосту
cp = lambda s: _bez([A(*p) for p in CP], s)
def fr(s):
    """Точка хребта, направление к хвосту, спина."""
    d = unit(cp(min(1, s + .02)) - cp(max(0, s - .02))); u = np.cross(A(1, 0, 0), d); return cp(s), d, u if u @ A(0, .9, 1) > 0 else -u
wd = lambda s: 1.5 * max(0, 1 - s) ** .6 * (.8 + .42 * math.sin(math.pi * min(1, s * 1.4 + .2))) + .2      # полуширина
hw = lambda P: tuple(rotm(PITCH) @ (A(*P) * KH) + A(*HEAD))      # из осей головы в мир
AR = [(.6, -1.2, -.3), (1.35, -2.4, .5), (1.95, -4.6, 2.2), (1.7, -6.6, -.5), (1.0, -5.0, -3.0), (.55, -3.5, -1.9)]      # хватательная лапа
ap = lambda s: tuple(_bez([A(*p) for p in AR], s))
B = {'Body': (None, tuple(cp(.34)), tuple(cp(.1))), 'Head': ('Body', tuple(cp(.0)), hw((0, -1.5, 0))), 'Jaw': ('Head', hw((0, -.9, -.6)), hw((0, -1.6, -1.0))), 'Spine1': ('Body', tuple(cp(.42)), tuple(cp(.62))), 'Spine2': ('Spine1', tuple(cp(.62)), tuple(cp(.82))), 'Tail': ('Spine2', tuple(cp(.82)), tuple(cp(1))), 'TailL1': ('Tail', tuple(cp(.97)), (1.6, 7.6, 7.4)),
 'EyeL': ('Head', hw((.8, -.55, .35)), hw((1.7, -.7, 1.3))), 'ArmL1': ('Head', hw(ap(0)), hw(ap(.36))), 'ArmL2': ('ArmL1', hw(ap(.36)), hw(ap(.68))), 'ArmL3': ('ArmL2', hw(ap(.68)), hw(ap(1)))}
NF = 9; FS = [.05 + .83 * i / (NF - 1) for i in range(NF)]; ABC = 'ABCDEFGHI'
bone_ = lambda s: 'Body' if s < .4 else 'Spine1' if s < .62 else 'Spine2' if s < .82 else 'Tail'
for i, s in enumerate(FS): p, d, u = fr(s); B[f'Fin{ABC[i]}L'] = (bone_(s), tuple(p + A(wd(s) * .8, 0, 0)), tuple(p + A(wd(s) + 2, 0, 0)))
m = Model('star_anomalocaris', dict(Main='#2b2e78', Deep='#17184a', Dark='#0d0c26', Plate='#4d55c0', Fin='#9c2478', Fin2='#ec4a7f', Fin3='#ff9a6e', Gold='#ffc648', Pale='#ffeed8', Belly='#b9a8f5', Glow='#ffd84f', GlowStar='#7df3ff', GlowEye='#5dffc0'), B, gait='fly')

# ---------- панцирь: каждый сегмент отдельное кольцо с золотой кромкой, наплывает на следующий ----------
SEG = [0, .09, .19, .29, .39, .49, .59, .68, .77, .85, .92, 1.0]; ANG = (0, 26, 52, 78, 100, 135, 180, 225, 260, 282, 308, 334)
def ring(s, k):
    s = min(1, s); p, d, u = fr(s); w = wd(s) * k; out = []
    for a in ANG: q = math.radians(a); sn, c = math.sin(q), math.cos(q); out.append(p + A(1, 0, 0) * w * math.copysign(abs(sn) ** .8, sn) + u * w * (.66 * (1.12 if a == 0 else 1) if c > 0 else .5) * math.copysign(abs(c) ** .85, c))
    return out
def ws(s):
    N = [('Body', .3), ('Spine1', .52), ('Spine2', .72), ('Tail', .92)]
    for (a, x), (b, y) in zip(N, N[1:]):
        if s <= y: k = max(0, (s - x) / (y - x)); return {n: v for n, v in ((a, 1 - k), (b, k)) if v > .02}
    return {'Tail': 1.0}
for i in range(len(SEG) - 1):
    a, z = SEG[i], SEG[i + 1]; h = z - a; n0 = len(m.t)
    m.loft([ring(a, .84), ring(a + h * .22, .99), ring(a + h * .8, 1.04), ring(z - .004, 1.07), ring(z + .012, .86)], ['Deep', 'Main', 'Gold', 'Gold'], [ws(a), ws(a), ws(z), ws(z), ws(z)], 'shell', mirror=False)
    for t in m.t[n0:]:
        s_ = a + h * .5; p, d, u = fr(s_); c = t[1].mean(0) - p; v = c @ u / wd(s_)
        if v < -.12: t[0] = 'Belly' if t[0] != 'Deep' else 'Plate'
        elif t[0] == 'Main' and abs(c[0]) < wd(s_) * .5: t[0] = 'Plate'
    if i < len(SEG) - 2:      # киль: золотой гребешок на каждом сегменте
        s_ = a + h * .6; p, d, u = fr(s_); q = p + u * wd(s_) * .7; k = .95 - .5 * s_; m.lock([q - d * .25 * k - u * .15, q + u * .5 * k + d * .1, q + u * .62 * k + d * .75 * k], .3 * k, .12 * k, (1, 0, 0), ['Gold'], ws(z), 'keel', n=2, w0=.95, peak=.1, mirror=False)

# ---------- лопасти ----------
def blade(r, out, fw, l, w, wt, group, nu=7, cols=('Fin', 'Fin2', 'Fin3', 'Glow'), belly=.14, tooth=.13):
    """Лопасть: r корень, out куда растёт, fw передняя кромка. Полосы цвета с зубцами, светящийся задний край."""
    n = unit(np.cross(fw, out)); n = n if n[2] > 0 else -n; V_ = [0, .28, .62, .88, 1]; G = [[None] * 5 for _ in range(nu + 1)]
    L = [r + fw * w * .42, r + out * l * .4 + fw * w * .66 + n * .2, r + out * l * .82 + fw * w * .42 + n * .12, r + out * l - fw * w * .3 - n * .1]; T_ = [r - fw * w * .5, r + out * l * .3 - fw * w * .85, r + out * l * .74 - fw * w * .9 + n * .05, L[3]]
    for a in range(nu + 1):
        q = a / nu; A0, C0 = _bez(L, q), _bez(T_, q); e = C0 - A0
        for b_, v in enumerate(V_): G[a][b_] = A0 + e * (v + (.08 * (1 if a % 2 else -1) if 0 < b_ < 4 and 0 < a < nu else 0) + (tooth if b_ == 4 and a % 2 and a < nu else 0)) + n * belly * math.sin(math.pi * v) * (1 - q)
    for sx in (1, -1):
        for sg in (1, -1):
            for a in range(nu):
                for b_ in range(4):
                    for t in ((0, 1, 2), (0, 2, 3)) if a % 2 else ((0, 1, 3), (1, 2, 3)):
                        Q = [(a, b_), (a + 1, b_), (a + 1, b_ + 1), (a, b_ + 1)]; P = np.array([(G[x][y] + n * sg * (.07 if y in (1, 2) and x < nu else .012)) * A(sx, 1, 1) for x, y in (Q[k] for k in t)]); w_ = [{side(z, sx < 0): x for z, x in wt(Q[k][0] / nu).items()} for k in t]; nn = np.cross(P[1] - P[0], P[2] - P[0])
                        if np.linalg.norm(nn) < 1e-6: continue
                        if (nn @ (n * A(sx, 1, 1))) * sg < 0: P, w_ = P[[0, 2, 1]], [w_[0], w_[2], w_[1]]
                        m.t.append([cols[b_], P, w_, group])
for i, s in enumerate(FS):
    p, d, u = fr(s); out = unit(A(1, 0, 0) + u * (.5 * math.sin(i * .85 + .9) + .2) + d * (.18 + .3 * s)); fw = unit(-d - out * (-d @ out)); fw = unit(fw + u * (.55 - .35 * s)); fw = unit(fw - out * (fw @ out)); bn, bb = f'Fin{ABC[i]}L', bone_(s)
    blade(p + A(wd(s) * .74, 0, 0) - u * .06, out, fw, (2.5, 3.7, 4.3, 4.3, 3.9, 3.4, 2.9, 2.4, 1.9)[i], (1.0, 1.25, 1.35, 1.32, 1.2, 1.08, .95, .82, .68)[i], lambda q, bn=bn, bb=bb: {bb: .5, bn: .5} if q < .05 else {bn: 1.0}, 'lobe')
# веер хвоста и две ленты кометы
p, d, u = fr(1.0)
for a, l, w in ((22, 3.3, .85), (54, 2.7, .78), (88, 1.9, .62)): t = math.radians(a); out = unit(d * math.cos(t) + A(1, 0, 0) * math.sin(t)); blade(p - d * .3 + A(.06, 0, 0), out, unit(A(1, 0, 0) * math.cos(t) - d * math.sin(t)), l, w, lambda q: {'Tail': .5, 'TailL1': .5} if q < .05 else {'TailL1': 1.0}, 'fan', belly=.1)
m.lock([tuple(p - d * .2), tuple(p + d * 1.8 + u * .2), tuple(p + d * 3.4 - u * .9), tuple(p + d * 4.7 + u * .1)], .2, .16, tuple(u), ['Gold', 'Glow'], 'Tail', 'fan', n=6, border=[.55], w0=.8, peak=.2, mirror=False)

# ---------- голова около нуля: щит-стрела с рогами, пасть-диск, глаза на стеблях, лапы ----------
OUT = [(0, -2.15), (.62, -1.75), (1.12, -.95), (1.2, -.1), (1.85, 1.35), (.95, .85), (.4, 1.15)]
full = lambda k, z, dy=0: [A(x * k, (y + .3) * k - .3 + dy, z) for x, y in OUT] + [A(0, (1.0 + .3) * k - .3 + dy, z)] + [A(-x * k, (y + .3) * k - .3 + dy, z) for x, y in reversed(OUT[1:])]
m.head([(-.8, [(0, .5), (.6, .4), (.95, .0), (.8, -.45), (0, -.6)]), (.2, [(0, .6), (.7, .45), (1.05, -.05), (.85, -.55), (0, -.7)]), (1.1, [(0, .5), (.55, .38), (.85, -.05), (.7, -.5), (0, -.62)]), (1.75, [(0, .2), (.3, .12), (.42, -.08), (.3, -.32), (0, -.38)])], 'Main', 'Head', 'head')
zt = lambda P, f: [p + A(0, 0, f(p)) for p in P]; dome = lambda p: -.16 * abs(p[0]) ** 1.5 - .1 * max(0, -p[1] - 1) ** 2
m.loft([zt(full(.94, .3), dome), zt(full(1.0, .42), dome), zt(full(.86, .6), dome), zt(full(.5, .86), dome)], ['Gold', 'Gold', 'Main'], [{'Head': 1.0}] * 4, 'head', mirror=False)
m.lock([(0, -1.95, .5), (0, -1.0, .98), (0, .9, .98)], .2, .16, (0, 0, 1), ['Plate'], 'Head', 'head', n=4, sides=6, w0=.3, peak=.5, mirror=False)      # гребень щита
def star(o, n, k, c, bone, group='star', mirror=False, up=(0, 0, 1), h=.09):
    o, n = A(*o), unit(A(*n)); x = unit(np.cross(A(*up), n)); y = np.cross(n, x); q = [o - n * .06 + (x * math.cos(math.pi * i / 4) + y * math.sin(math.pi * i / 4) * 1.3) * k * (1 if i % 2 == 0 else .3) for i in range(8)]; m.loft([q, [o + n * h]], [c], [bone if isinstance(bone, dict) else {bone: 1.0}] * 2, group, mirror=mirror)
star((0, -.85, 1.02), (0, -.35, .94), .42, 'GlowStar', 'Head', 'head')
star((.72, -.2, .74), (.35, 0, .94), .24, 'GlowStar', 'Head', 'head', True)
# глаза: стебель, шар, веко-броня, щель зрачка
EC = A(1.62, -.95, .95); GA = unit(A(.4, -.9, .06))
m.pipe([(.75, -.5, .15), (1.2, -.6, .3), (1.58, -.85, .8)], lambda s: .3 - .06 * s, ['Fin', 'Fin2'], [('Head', 0), ('EyeL', .35)], 'eyes', n=4, sides=6, border=(.5,), tip=False, mirror=True)
def orb(c, r, col, bone, group, ax, lim=(-1, 1), rings=5, sides=8, st=1.0):
    x = unit(np.cross(ax, A(0, 0, 1))); y = np.cross(x, ax); T = np.linspace(math.acos(lim[1]), math.acos(lim[0]), rings); m.loft([[c + ax * r * math.cos(t)] if math.sin(t) < .05 else [c + ax * r * math.cos(t) + (x * math.cos(2 * math.pi * j / sides) + y * math.sin(2 * math.pi * j / sides)) * r * st * math.sin(t) for j in range(sides)] for t in T], col, [{bone: 1.0}] * rings, group)
orb(EC, .62, ['Dark'], 'EyeL', 'eyes', GA); orb(EC + GA * .1, .58, ['GlowEye'], 'EyeL', 'eyes', GA, (.5, .93), 3); orb(EC + GA * .13, .58, ['Glow'], 'EyeL', 'eyes', GA, (.9, 1), 2)
xx = unit(np.cross(A(0, 0, 1), GA)); yy = np.cross(GA, xx); o = EC + GA * .66; m.loft([[o - GA * .1 + (xx * x + yy * y) for x, y in ((-.03, -.46), (.13, -.1), (.13, .12), (.05, .42), (-.11, .12), (-.11, -.1))], [o + GA * .1]], ['Dark'], [{'EyeL': 1.0}] * 2, 'eyes')
m.lock([EC + A(-.3, .1, .35), EC + A(-.1, .35, .95), EC + A(.2, 1.3, 1.1), EC + A(.25, 2.0, 1.5)], .22, .15, (1, 0, .3), ['Fin', 'Fin2', 'Gold'], 'EyeL', 'eyes', n=4, sides=5, w0=.8, peak=.2, border=[.4, .75])
m.lock([EC + A(-.6, -.5, .02), EC + A(-.05, -.85, .62), EC + A(.6, -.1, .78), EC + A(.95, .75, .7)], .36, .17, tuple(unit(GA * .5 + A(0, -.1, 1))), ['Main', 'Gold'], 'EyeL', 'eyes', n=6, sides=5, w0=.5, peak=.4, border=[.78])      # веко-броня с рогом
# пасть-диск: кольцо зубастых пластин, внутри жар
MO, MN = A(0, -1.3, -.8), unit(A(0, -.82, -.57)); mx, my = A(1, 0, 0), np.cross(MN, A(1, 0, 0))
m.loft([[MO + (mx * math.cos(t) + my * math.sin(t)) * .72 - MN * .3 for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)], [MO + (mx * math.cos(t) + my * math.sin(t)) * .72 + MN * .06 for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)]], ['Glow'], [{'Jaw': 1.0}] * 2, 'mouth', mirror=False)
for i in range(12):
    t = 2 * math.pi * i / 12; e = mx * math.cos(t) + my * math.sin(t); big = i % 3 == 0; m.lock([MO + e * 1.16 - MN * .2, MO + e * .9 + MN * .24, MO + e * (.2 if big else .42) + MN * .16], .33 if big else .26, .12, tuple(MN), ['Fin2' if big else 'Fin'], 'Jaw', 'mouth', n=2, w0=1, peak=.05, mirror=False)
# хватательные лапы: сегменты кольцами, внутри ряд парных шипов
AT = [A(*p) for p in AR]; bnA = [('ArmL1', 0), ('ArmL2', .36), ('ArmL3', .68)]
ar = lambda s: .52 - .36 * s
NA = 11
for i in range(NA):      # каждый членик отдельная чашка, следующий выходит из неё
    a, z = i / NA, min(1, (i + 1.12) / NA); bn = 'ArmL1' if (i + .5) / NA < .36 else 'ArmL2' if (i + .5) / NA < .68 else 'ArmL3'; c = ('Main', 'Main', 'Main', 'Main', 'Fin', 'Fin', 'Fin', 'Fin2', 'Fin2', 'Fin3', 'Fin3')[i]; R = []
    for t, k in ((a, .74), (a + (z - a) * .75, 1.08), (z, 1.2 if i < NA - 1 else .5)):
        q, d = _bez(AT, t), unit(_bez(AT, min(1, t + .02)) - _bez(AT, max(0, t - .02))); x = unit(np.cross(A(1, .15, 0), d)); y = np.cross(d, x); R.append([q + (x * math.cos(2 * math.pi * e / 7) + y * math.sin(2 * math.pi * e / 7) * .86) * ar(t) * k for e in range(7)])
    m.loft(R, [c, 'Plate' if i < 4 else 'Gold' if i % 2 else c], [{bn: 1.0}] * 3, 'arm')
for i, s in enumerate(np.linspace(.22, .9, 8)):
    c, d = _bez(AT, s), unit(_bez(AT, s + .02) - _bez(AT, s - .02)); ct = A(1.25, -4.3, -.7); v = ct - c; v = unit(v - d * (v @ d)); l = (1.25 - .75 * s) * (1.1 if i % 2 else .7); r = ar(s); bn = 'ArmL1' if s < .36 else 'ArmL2' if s < .68 else 'ArmL3'
    for sx in (-.45, .45): w_ = unit(v + A(sx, 0, 0)); m.lock([c + w_ * r * .6, c + w_ * (r + l * .5) + d * .05, c + w_ * (r + l * .85) + d * l * .55], .17 - .08 * s, .14 - .06 * s, tuple(np.cross(w_, d)), ['Gold', 'Pale'], bn, 'arm', n=3, w0=1, peak=.05, border=[.45])
    m.lock([c - v * r * .7 - d * .15, c - v * (r + .22) + d * .1, c - v * (r + .12) + d * .5], .17 - .08 * s, .08, tuple(v), ['Plate'], bn, 'arm', n=2, w0=.9, peak=.1)      # щитки снаружи
m.lock([ap(.95), tuple(_bez(AT, 1) + A(-.05, .25, .15)), tuple(_bez(AT, 1) + A(-.1, .3, .75))], .14, .14, (1, 0, 0), ['Gold', 'Glow'], 'ArmL3', 'arm', n=3, w0=1, peak=.05, border=[.4])
m.place(('head', 'eyes', 'mouth', 'arm'), HEAD, (PITCH, 0, 0), KH)

# ---------- созвездие по спине ----------
CS = [(.1, .32, .26), (.2, -.35, .36), (.3, .2, .22), (.4, -.15, .3), (.5, .42, .38), (.6, -.1, .22), (.69, .3, .28), (.78, -.2, .2)]; Q = []
def back(s, x):
    p, d, u = fr(s); w = wd(s) * 1.05; h = .66 * w * max(0, 1 - abs(x) ** 2.4) ** .42; return p + A(x * w, 0, 0) + u * h, unit(u + A(x * .8, 0, 0)), d
for s, x, k in CS: o, n, d = back(s, x); star(o + n * .05, n, k, 'GlowStar', ws(s), 'stars', up=tuple(d)); Q.append((s, x, k))
for (s0, x0, k0), (s1, x1, k1) in zip(Q, Q[1:]):
    P = [back(s0 + (s1 - s0) * t, x0 + (x1 - x0) * t) for t in (.2, .5, .8)]; m.lock([P[0][0] + P[0][1] * .06, P[1][0] * 2 - (P[0][0] + P[2][0]) / 2 + P[1][1] * .12, P[2][0] + P[2][1] * .06], .035, .05, tuple(P[1][1]), ['GlowStar'], ws((s0 + s1) / 2), 'stars', n=2, sides=3, prof=lambda s: 1.0, mirror=False)
SC = .88
for t in m.t: t[1] = t[1] * SC
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, u_ * SC, v_ * SC)
if __name__ == '__main__': shots(m, face=(A(0, -4.6, 7.2) * SC, 3.0))
