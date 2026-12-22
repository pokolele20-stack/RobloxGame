"""Хрустальный дракон. Силуэт: голова льва-дракона в кольце собственного змеиного тела, по кольцу лучами расходятся кристаллы, хвост уходит вбок языком пламени.
Поза: парит, шея S-дугой, грудь вперёд, передние лапы держат жемчужину. Три черты: кольцо-нимб, корона хрустальных рогов, грива пламенем.
Палитра: бирюза, фиолетово-розовое пламя, светлое брюхо, розовое свечение, жёлтый глаз."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
from kit_b import *
HEAD = (0, -6.3, 11.3); PITCH = 9; K = 1.75
PTS = [(0, -4.9, 11.5), (0, -3.1, 11.0), (0, -2.0, 9.2), (0, -2.7, 7.0), (.5, -2.2, 5.0), (2.8, -.4, 3.9), (5.3, 1.2, 5.6), (6.2, 2.4, 9.2), (4.4, 3.4, 13.0), (.4, 4.2, 14.7), (-3.9, 4.8, 13.2), (-6.1, 5.2, 9.4), (-5.5, 5.4, 6.4), (-2.6, 5.6, 4.8), (1.6, 6.0, 4.5), (5.4, 6.9, 5.3), (7.6, 8.0, 7.9), (7.2, 9.0, 10.8)]
UPS = [(0, .2, 1), (0, .7, .7), (0, 1, .1), (0, 1, .1), (.1, .9, .4), (.6, .5, .4), (1, .3, -.2), (1, .2, 0), (.7, .2, .7), (0, .3, 1), (-.7, .5, .6), (-.7, .9, 0), (-.1, .8, .4), (0, .5, 1), (0, .3, 1), (-.4, .2, 1), (-1, .2, .3), (-1, .3, -.2)]
tr = Track(PTS, UPS); k = tr.k
SP = [f'Spine{i}' for i in range(1, 10)]; KN = [k[4], k[5] + .01, k[7], k[8] + .02, k[10], k[11] + .02, k[13], k[15], k[16] + .02]
wt = hat(['Head', 'Neck2', 'Neck', 'Chest'] + SP, [0, k[1], k[2], k[3]] + KN)
at = lambda s: tuple(tr.at(s)); B = {'Chest': (None, at(k[3]), (0, -3.6, 7.0)), 'Neck': ('Chest', at(k[2] + .02), at(k[1])), 'Neck2': ('Neck', at(k[1] + .005), at(.01)), 'Head': ('Neck2', (0, -5.0, 11.4), (0, -8, 11)), 'Jaw': ('Head', (0, -6.6, 10.6), (0, -9, 10))}
B = {'Body': (None, at(k[3] + .02), at(k[3])), **B}; B['Chest'] = ('Body', *B['Chest'][1:])
for i, n in enumerate(SP): B[n] = (SP[i - 1] if i else 'Body', at((KN[i] + (KN[i - 1] if i else k[3])) / 2), at(KN[i]))
S1, E1, W1 = (1.0, -2.5, 6.9), (2.5, -1.9, 5.5), (1.7, -4.2, 4.7)
B |= {'LegFL1': ('Chest', S1, E1), 'LegFL2': ('LegFL1', E1, W1), 'LegFL3': ('LegFL2', W1, (1.0, -5.4, 4.6)), 'WhiskL1': ('Head', (.8, -9.0, 11.2), (3.2, -9.4, 10.2)), 'WhiskL2': ('WhiskL1', (3.2, -9.4, 10.2), (5, -7, 9)), 'Mane': ('Neck2', (0, -4.2, 11.8), (0, -2, 13)), 'EarL': ('Head', (1.5, -5.4, 11.8), (3.2, -4.6, 12.4))}
m = Model('crystal_dragon', dict(Main='#1590a6', Deep='#125f8d', Light='#4cc9cf', Belly='#d6fff3', Dark='#142a4c', Mane='#6a34cf', Mane2='#c04be0', Tip='#ffb4ef', Gem='#a884ff', GemL='#d3bdff', Claw='#fff0c9', Mouth='#8a1d56', Blue='#3d5fce', Glow='#ff6fe2', GlowEye='#ffe14a'), B, gait='fly')
HB = SP[6]; HC = tr.at(k[13] + .012)      # таз: на нижней дуге, лапы по обе стороны тела (вдоль Y)
for nm, sg in (('L', -1), ('R', 1)):
    h, kn, an, ft = HC + A(.5, sg * .6, .1), HC + A(-1.3, sg * 2.0, -.7), HC + A(.75, sg * 2.5, -2.2), HC + A(-.1, sg * 2.6, -3.5)
    m.bones |= {f'LegB{nm}1': (HB, h, kn), f'LegB{nm}2': (f'LegB{nm}1', kn, an), f'LegB{nm}3': (f'LegB{nm}2', an, ft)}

rnd = np.random.default_rng(3)
def hue(s, a):
    """Цвет чешуи: бирюза переходит через синий в фиолетовое пламя хвоста, у хребта темнее. Граница перемешана."""
    z = s + rnd.uniform(-.05, .05)
    if z > .9: return 'Mane2' if a > 50 else 'Mane'
    if z > .78: return 'Mane' if a > 50 else 'Blue'
    if z > .62: return 'Blue' if a > 30 else 'Deep'
    return 'Deep' if a < 45 else ('Main' if a < 85 else 'Light')
# ---------- тело: труба с брюхом из пластин ----------
rad = lambda s: float(np.interp(s, [0, k[1], k[2], k[3], k[4], k[6], k[9], k[12], k[14], k[15], k[16], 1], [1.0, 1.02, 1.12, 1.5, 1.42, 1.4, 1.34, 1.26, 1.1, .92, .7, .42]))
N = 46; S = np.linspace(0, 1, N + 1)
shape = lambda a: 1.0 + .06 * math.cos(2 * a) - (.05 if abs(a - math.pi) < .7 else 0)
tube(m, tr, rad, S, 10, lambda i, j: ('Mane' if S[i] > .86 else ('Blue' if S[i] > .7 else 'Deep')) if j in (0, 1, 9) or S[i] > .7 else 'Main', wt, 'body', shape, tip=False)
NB = 40
for i in range(NB):      # брюшные пластины внахлёст
    a, b_ = .012 + .95 * i / NB, .012 + .95 * (i + 1.25) / NB; V = []
    for s, q in ((a, .97), (b_, 1.17)):
        c, d, x, u = tr.fr(s); V += [c + (u * math.cos(t) + x * math.sin(t)) * rad(s) * (q if abs(t - math.pi) < .8 else q * .97) for t in (math.pi - .95, math.pi - .5, math.pi, math.pi + .5, math.pi + .95)] + [c - u * rad(s) * .6]
    solid(m, V, [(0, 1, 7, 6), (1, 2, 8, 7), (2, 3, 9, 8), (3, 4, 10, 9), (6, 7, 8, 9, 10, 11), (4, 5, 11, 10), (5, 0, 6, 11), (0, 5, 4, 3, 2, 1)], 'Belly', wt((a + b_) / 2), 'belly')
NR = 46
for i in range(NR):      # чешуя: шесть рядов ромбов, к хребту темнее
    s = .02 + .95 * i / NR; c, d, x, u = tr.fr(s); r = rad(s); L = tr.len / NR
    for a in ((-100, -60, -22, 22, 60, 100) if i % 2 else (-80, -41, 41, 80)):
        if s < k[5]: a *= .84      # на шее и груди чешуя не наползает на брюшные пластины
        t = math.radians(a); o = u * math.cos(t) + x * math.sin(t); scale(m, c + o * r * shape(t) * .97, d, o, r * .4, L * 1.75, .17 * r, hue(s, abs(a)), wt(s), 'scales')
# хребет: крупные светящиеся кристаллы-паруса, между ними по два малых, у больших по бокам друзы
i = 0; s = k[2] + .03
while s < .955:
    c, d, x, u = tr.fr(s); r = rad(s); big = i % 3 == 0; l = (.75 + r) * (1.3 if big else (.8 if i % 3 == 1 else .62)); w = r * (.5 if big else .36)
    gem(m, c + u * r * .8, u + d * .62, l, w, ['Mane2', 'Tip', 'Glow', 'Glow'] if big else ['Gem', 'GemL', 'GemL', 'Tip'], wt(s), 'crystal', 6, .5, flat=.62, x=d)
    if big:
        for sg in (1, -1): gem(m, c + (u * .72 + x * sg * .7) * r * .88 + d * .2, u + d * .8 + x * sg * .9, l * .62, w * .62, ['Gem', 'GemL', 'GemL', 'Tip'], wt(s), 'crystal', 5, .5)
    s += (.8 if big else .66) * (r + .25) / tr.len * 1.5; i += 1

# ---------- голова около нуля ----------
m.head([(-1.0, [(0, .95), (.58, .85), (.95, .4), (1.0, -.1), (.66, -.5), (0, -.55)]),
        (-.2, [(0, 1.12), (.56, 1.02), (1.04, .52), (1.2, -.02), (.82, -.5), (0, -.55)]),
        (.42, [(0, .98), (.46, .92), (.9, .46), (1.12, -.08), (.8, -.5), (0, -.52)]),
        (.8, [(0, .5), (.32, .48), (.56, .18), (.72, -.12), (.66, -.44), (0, -.46)]),
        (1.2, [(0, .24), (.26, .25), (.44, .06), (.58, -.16), (.56, -.42), (0, -.44)]),
        (1.6, [(0, .26), (.26, .3), (.46, .1), (.6, -.14), (.58, -.42), (0, -.42)]),
        (1.95, [(0, .4), (.24, .4), (.42, .14), (.54, -.12), (.5, -.44), (0, -.46)]),
        (2.22, [(0, .24), (.16, .22), (.28, .04), (.36, -.16), (.32, -.42), (0, -.46)]),
        (2.3, [(0, .06), (.1, .05), (.18, -.04), (.22, -.16), (.18, -.32), (0, -.36)])], 'Main')
RJ = rotm(19, 0, 0); jw = lambda f, z: A(0, -.35, -.5) + RJ @ (A(0, -f + .35, z + .5)); jl = [(.0, [(.7, -.5), (.62, -.82), (.3, -.98)]), (.8, [(.6, -.52), (.5, -.84), (.24, -.98)]), (1.5, [(.5, -.5), (.42, -.8), (.2, -.9)]), (1.95, [(.34, -.46), (.26, -.7), (.12, -.78)])]
m.loft([[jw(f, z) + A(x, 0, 0) for x, z in h] + [jw(f, z) + A(-x, 0, 0) for x, z in reversed(h)] for f, h in jl], ['Belly'], [{'Jaw': 1.0}] * 4, 'jaw', mirror=False)
m.loft([[jw(f, z) + A(x, 0, 0) for x, z in ((-w_, -.46), (0, -.42), (w_, -.46), (0, -.6))] for f, w_ in ((.2, .5), (1.0, .42), (1.8, .22))], ['Mouth'], [{'Jaw': 1.0}] * 3, 'jaw', mirror=False)
m.decal('Mouth', (0, -1, -.5), (0, 0, -1), [(-.6, -1.3), (.6, -1.3), (.75, .6), (-.75, .6)], 'head', both=False, up=(0, -1, 0))
for q in ([(-1.2, -.3), (-1.2, .22), (-.5, .24), (0, .2), (0, -.3)], [(0, -.3), (0, .2), (.5, .24), (.5, -.3)], [(.5, -.3), (.5, .22), (1.3, .5), (1.3, -.3)]): m.decal('Belly', (0, -1.4, -.36), (1, 0, 0), q, 'head')      # светлая губа до скулы
m.decal('Belly', (0, -2, -.36), (0, -1, 0), [(-.6, -.3), (-.6, .16), (0, .06), (.6, .16), (.6, -.3)], 'head', both=False)
EYE = ((.86, -.62, .14), (.78, -.55, .28))
m.decal('Dark', *EYE, [(-.56, -.36), (-.36, .02), (.5, .5), (.62, .26), (.2, -.2), (-.2, -.32)], 'head')
m.decal('GlowEye', *EYE, [(-.26, -.17), (-.22, .03), (.34, .35), (.42, .17), (.13, -.13)], 'head')
m.decal('Dark', *EYE, [(.06, -.16), (.02, .06), (.09, .22), (.14, .02)], 'head')
m.lock([(.16, -1.12, .36), (.66, -.86, .56), (1.3, -.1, .95), (1.75, .5, 1.5)], .26, .2, (.5, -.45, .75), ['Deep', 'Gem'], 'Head', 'brow', n=6, w0=.5, peak=.4, border=[.7], zig=.05)      # бровь с хрустальным концом
m.lock([(.2, -1.4, .26), (.36, -1.8, .6), (.42, -2.2, .34), (.3, -2.42, .06)], .22, .2, (1, -.2, .5), ['Light'], 'Head', 'nose', n=5, sides=6, w0=.4, peak=.7)      # раздутые ноздри
m.decal('Dark', (.4, -2.2, .2), (.75, -1, .1), [(-.14, -.06), (-.02, .12), (.14, .08), (.06, -.12)], 'nose'); m.decal('Dark', (.36, -2.3, .2), (.25, -1, .1), [(-.09, -.1), (-.1, .06), (.05, .12), (.1, -.02)], 'nose')
for x, y, l, w_ in ((.34, -2.05, .66, .14), (.52, -1.7, .34, .1), (.56, -1.38, .28, .09), (.58, -1.08, .42, .1)): m.lock([(x, y, -.4), (x + .03, y - .05, -.4 - l * .55), (x - .03, y + .1, -.4 - l)], w_, w_, (0, 1, 0), ['Claw'], 'Head', 'teeth', n=2, w0=1, peak=.01)      # клыки
for f, x, l in ((1.75, .3, .42), (1.35, .42, .26), (.95, .48, .24)): p = jw(f, -.5) + A(x, 0, 0); m.lock([p, p + A(.03, 0, l * .5), p + A(0, .08, l)], .09, .09, (0, 1, 0), ['Claw'], 'Jaw', 'teeth', n=2, w0=1, peak=.01)
# самоцвет во лбу в оправе
Z = A(0, -.68, .86); ZN = unit(A(0, -.62, .78))
m.badge('Claw', [[(0, .52), (.34, .06), (0, -.44), (-.34, .06)]], Z, ZN, thick=.16); m.badge('Glow', [[(0, .38), (.23, .05), (0, -.31), (-.23, .05)]], Z + ZN * .06, ZN, thick=.18)
# уши-плавники, щёки-гребни
for pa, w_, t, c, bn in (([(1.0, -.1, .55), (1.75, .2, .75), (2.5, .85, .85)], .34, .14, ['Main', 'Light'], 'EarL'), ([(1.08, -.3, .15), (1.8, .1, .1), (2.45, .95, .1)], .36, .15, ['Mane', 'Mane2'], 'Head'), ([(1.0, -.35, -.2), (1.65, .0, -.4), (2.2, .8, -.65)], .36, .15, ['Mane', 'Mane2'], 'Head'), ([(.8, -.35, -.42), (1.2, -.1, -.95), (1.5, .55, -1.45)], .32, .14, ['Mane', 'Tip'], 'Head')):
    m.lock(pa, w_, t, (.75, -.6, .1), c, bn, 'ruff', n=5, w0=.65, peak=.35, border=[.6], zig=.06)
for x, l, y in ((0, 1.5, 0), (.22, 1.15, .12)):      # борода
    p = jw(1.5 - y * 2, -.85) + A(x, 0, 0); m.lock([p + A(0, 0, .15), p + A(x * .5, -.15, -l * .5), p + A(x * .7, .45, -l)], .2, .13, (0, -1, 0), ['Mane', 'Mane2', 'Tip'], 'Jaw', 'beard', n=5, w0=.6, border=[.4, .7], zig=.05, mirror=x > 0)
# рога: гранёные стволы с отростками
def antler():
    P = [(.5, .1, .9), (1.0, .9, 1.75), (2.7, 1.5, 2.0), (3.1, .6, 3.6)]; r = lambda s: .3 * (1 - .7 * s) + .02
    m.pipe(P, r, ['GemL', 'Tip', 'Glow'], 'Head', 'horn', n=9, sides=5, border=(.45, .8), mirror=True)
    for s, d, l, w_ in ((.16, (.15, -1.1, .9), .95, .17), (.4, (.1, -.35, 1), 1.35, .19), (.58, (1, .5, .2), 1.05, .17), (.72, (-.45, -.2, 1), 1.0, .15), (.84, (1, -.2, .35), .8, .13)):
        p = _bez([A(*q) for q in P], s); gem(m, p, d, l, w_, ['GemL', 'Tip', 'Glow', 'Glow'], 'Head', 'horn', 5, .5, mirror=True)
antler()
# грива пламенем: от лба назад
FL = [(0, -.3, .98, 2.1, 52, .36), (.28, -.05, 1.0, 1.9, 44, .36), (.0, .2, 1.0, 2.5, 38, .44), (.55, .25, .85, 2.3, 30, .42), (.85, .35, .55, 2.2, 24, .42), (.35, .6, .85, 2.7, 28, .44), (.95, .5, .1, 2.1, 6, .42), (.0, .85, .7, 2.6, 18, .44), (.75, .75, .3, 2.5, 10, .42), (.8, .6, -.3, 1.9, -14, .4)]
for x, y, z, l, a, w_ in FL:
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); d = A(x * .55, ca, sa); p = A(x, y, z); q = A(0, -sa, ca)
    m.lock([p - d * .2, p + d * l * .4 + q * l * .22, p + d * l * .75 - q * l * .05, p + d * l + q * l * .3 + A(x * .2, 0, 0)], w_, w_ * .5, tuple(unit(A(x * .9 + .01, -.2, .5))), ['Mane', 'Mane2', 'Tip'], 'Mane' if y > .3 else 'Head', 'mane', n=6, w0=.6, peak=.35, border=[.42, .74], zig=.08, mirror=x > 0)
GR = ('head', 'jaw', 'brow', 'nose', 'teeth', 'mark', 'ruff', 'beard', 'horn', 'mane'); m.place(GR, HEAD, (PITCH, 0, 0), K)
W = [(.95, -9.9, 10.9), (3.4, -12.0, 12.2), (5.6, -9.6, 7.6), (6.6, -5.6, 8.6), (9.4, -4.6, 12.4)]
m.pipe(W, lambda s: .19 * (1 - s) + .02, ['Light', 'Tip'], [('Head', 0), ('WhiskL1', .15), ('WhiskL2', .5)], 'whisk', n=14, sides=4, border=(.6,), mirror=True)      # усы

# грива вниз по шее
for i in range(7):
    s = .01 + (k[3] - .03) * i / 6; c, d, x, u = tr.fr(s); r = rad(s)
    for a in ((0, 48, 92) if i % 2 else (24, 70)):
        for sg in ((1,) if a == 0 else (1, -1)):
            t = math.radians(a * sg); o = u * math.cos(t) + x * math.sin(t); l = 2.7 - .1 * i - .006 * a; p = c + o * r * .9; g = unit(d * .75 + o * .55 + A(0, .45, .1))
            m.lock([p - g * .3, p + g * l * .45 + o * .35, p + g * l * .8 + d * .1, p + g * l + o * .5 + A(0, 0, .35)], .55, .24, tuple(o), ['Mane', 'Mane2', 'Tip'], wt(s), 'mane2', n=5, w0=.65, peak=.35, border=[.45, .75], zig=.1, mirror=False)

# ---------- лапы ----------
def arm(P, R, bn, gr, mir, el):
    """Плечо, локоть, кисть: три огранённых звена с чешуйчатым наплечьем и языком пламени у локтя."""
    for i in range(2):
        a, b_ = A(*P[i]), A(*P[i + 1]); d = unit(b_ - a); 
        m.lock([a - d * .35, a * .5 + b_ * .5 + A(*el) * .12, b_ + d * .3], R[i], R[i] * .92, (0, .3, 1), ['Main'], [(bn[i], 0), (bn[i + 1], .92)] if i == 0 else bn[i], gr, n=5, sides=7, mirror=mir, prof=lambda s, i=i: (.82 + .3 * math.sin(math.pi * min(1, s * 1.3)) - .3 * s) if s < .99 else .3)
def claw(c, f, up, bn, gr, mir, sz=1.0, fingers=(-34, -10, 14, 38), curl=.6):
    """Кисть: ладонь и длинные пальцы с когтями. f вперёд, up наружу (тыльная сторона)."""
    f = unit(A(*f)); up = unit(A(*up) - f * (A(*up) @ f)); x = np.cross(f, up); c = A(*c)
    m.lock([c - f * .45 * sz, c + up * .05, c + f * .55 * sz], .5 * sz, .34 * sz, tuple(up), ['Main'], bn, gr, n=4, sides=7, w0=.7, peak=.5, mirror=mir)
    for a in fingers + (None,):
        if a is None: g = unit(-f * .5 + x * .75 - up * .3); L = .8 * sz
        else: t = math.radians(a); g = f * math.cos(t) + x * math.sin(t); L = 1.25 * sz * (1 - .003 * abs(a))
        p0 = c + g * .3 * sz; p1 = p0 + g * L * .55 + up * .24 * sz; p2 = p0 + g * L * .95 - up * curl * .45 * sz
        m.lock([p0, p1 + up * .1, p2], .2 * sz, .2 * sz, tuple(up), ['Light'], bn, gr, n=4, sides=5, w0=.9, peak=.2, mirror=mir, prof=lambda s: 1.0 - .35 * s if s < .99 else .1)
        m.lock([p2 - (p2 - p1) * .25, p2 + g * .32 * sz - up * .06 * sz, p2 + g * .42 * sz - up * .5 * sz * (.5 + curl)], .15 * sz, .17 * sz, tuple(up), ['Claw'], bn, 'claws', n=3, sides=5, w0=1, peak=.05, mirror=mir)
arm((S1, E1, W1), (1.12, .74), ('LegFL1', 'LegFL2', 'LegFL3'), 'legs', True, (1, .6, 0))
claw((1.55, -4.6, 4.75), (-.35, -1, .05), (1, -.2, .5), 'LegFL3', 'legs', True, 1.0, curl=.9)
for l, z, w_ in ((1.9, .2, .34), (1.4, -.25, .28)): m.lock([(2.3, -2.0, 5.6 + z), (3.2, -1.0, 5.9 + z * 2), (3.3 + z, -1.9 + l * 1.4, 6.6 + z * 3)], w_, .15, (1, .1, .2), ['Mane', 'Mane2', 'Tip'], 'LegFL2', 'flame', n=5, border=[.4, .72], zig=.07)
for nm, sg in (('L', -1), ('R', 1)):      # задние: бедро, колено вперёд, скакательный сустав назад, кисть
    b1, b2, b3 = (f'LegB{nm}{q}' for q in (1, 2, 3)); h, kn, an, ft = m.bones[b1][1], m.bones[b2][1], m.bones[b3][1], m.bones[b3][2]
    seg(m, h, kn + (kn - h) * .06, 1.22, .66, (0, sg, .5), 'Main', b1, 'legs', 7, 1.12, .85, False, ends=(.9, .8)); seg(m, kn - unit(an - kn) * .3, an, .82, .5, (0, sg, 0), 'Main', b2, 'legs', 7, 1.1, .9, False, ends=(.85, .9)); seg(m, an - unit(ft - an) * .25, ft, .54, .5, (0, sg, 0), 'Main', b3, 'legs', 7, 1.0, .9, False, ends=(.85, 1))
    scale(m, kn + A(-.1, sg * .25, .3), kn - h, unit(A(-.5, sg * .5, .7)), .5, 1.0, .3, 'Blue', b1, 'legs')      # наколенник
    claw(ft + A(-.1, 0, -.1), (-1, sg * .12, -.45), (-.2, 0, 1), b3, 'legs', False, 1.15, curl=.7)
    for f_, o_ in ((.02, (-.2, sg, .3)), (.3, (-.7, sg * .5, 0)), (.42, (.2, sg, .2)), (.66, (-.5, sg, 0))): d = unit(an - kn); o = unit(A(*o_) - d * (A(*o_) @ d)); scale(m, kn + (an - kn) * f_ + o * (.72 - .28 * f_), d, o, .36, .85, .14, 'Deep' if f_ > .35 else 'Blue', b2, 'legs')
    for l, w_, z in ((1.9, .34, .1), (1.3, .26, -.4)): m.lock([an + A(-.1, 0, z), an + A(.6, sg * .1, .15 + z), an + A(.5 + .3 * l, sg * .2, .55 * l + z)], w_, .16, (.2, sg, 0), ['Mane', 'Mane2', 'Tip'], b2, 'flame', n=5, border=[.4, .72], zig=.07, mirror=False)
for i, (f_, a) in enumerate(((.1, 60), (.1, 5), (.42, 95), (.42, 35), (.42, -25), (.74, 65), (.74, 10))):      # чешуя на плечах
    a0, b0 = A(*S1), A(*E1); d = unit(b0 - a0); o1 = unit(np.cross(d, A(0, -1, .2))); o1 = o1 if o1[0] > 0 else -o1; o2 = np.cross(d, o1); o2 = o2 if o2[1] < 0 else -o2; t = math.radians(a); o = o1 * math.cos(t) + o2 * math.sin(t)
    scale(m, a0 + (b0 - a0) * f_ + o * (1.12 - .2 * f_) * .92, d, o, .46, 1.0, .16, 'Deep' if i % 3 else 'Blue', 'LegFL1', 'legs', True)
for nm, sg in (('L', -1), ('R', 1)):
    h, kn = m.bones[f'LegB{nm}1'][1], m.bones[f'LegB{nm}2'][1]; d = unit(kn - h)
    for f_, a in ((-.1, 0), (-.1, 60), (-.1, -60), (.3, 30), (.3, -30), (.65, 0), (.65, 60)):
        t = math.radians(a); o1 = unit(A(0, sg, .3) - d * (A(0, sg, .3) @ d)); o = o1 * math.cos(t) + np.cross(d, o1) * math.sin(t); scale(m, h + (kn - h) * f_ + o * 1.0, d, o, .46, 1.0, .16, 'Blue' if a else 'Deep', f'LegB{nm}1', 'legs')
# жемчужина
PC = A(0, -5.15, 4.75); R0 = 1.02; V = [PC + A(0, 0, R0), PC - A(0, 0, R0)]; F = []
for q, (z, r) in enumerate(((.62, .78), (-.1, 1.0), (-.7, .7))): V += [PC + A(math.cos(2 * math.pi * (j + .5 * (q % 2)) / 8) * r, math.sin(2 * math.pi * (j + .5 * (q % 2)) / 8) * r, z) * R0 for j in range(8)]
for j in range(8):
    j1 = (j + 1) % 8; F += [(0, 2 + j, 2 + j1), (1, 18 + j1, 18 + j), (2 + j, 10 + j, 2 + j1), (2 + j1, 10 + j, 10 + j1), (10 + j, 18 + j, 18 + j1), (10 + j, 18 + j1, 10 + j1)]
solid(m, V, F, lambda i: 'Claw' if i % 6 == 0 else 'GlowEye', 'LegFL3', 'pearl'); 
for t in m.t:
    if t[3] == 'pearl': t[2] = [{'Chest': 1.0}] * 3

# ---------- хвост: кисть пламени, растёт из последних витков ----------
for s_, L in ((.86, 1.9), (.9, 2.3), (.94, 2.7)):
    c, d, x, u = tr.fr(s_)
    for a in (-90, 90, -28, 28, 180)[:5 if s_ > .92 else 4]:
        t = math.radians(a); o = u * math.cos(t) + x * math.sin(t); p = c + o * rad(s_) * .7
        m.lock([p - d * .2, p + d * L * .5 + o * L * .3, p + d * L + o * L * .34 + u * .2], .4, .2, tuple(o), ['Mane', 'Mane2', 'Tip'], wt(s_), 'tail', n=4, w0=.6, border=[.4, .72], zig=.09, mirror=False)
c, d, x, u = tr.fr(.985)
for a, l, w_, o in ((0, 7.4, .95, 0), (24, 6.2, .8, .25), (-24, 6.0, .8, -.25), (48, 4.6, .66, -.2), (-48, 4.4, .66, .2), (8, 4.8, .7, 1.0), (-8, 4.8, .7, -1.0)):
    t = math.radians(a); g = unit(d * math.cos(t) + u * math.sin(t) + x * o * .5); q = unit(u * math.cos(t) - d * math.sin(t)) * (1 if a >= 0 else -1); p = c - d * .7
    m.lock([p, p + g * l * .45 - q * l * .16, p + g * l * .7 + q * l * .22, p + g * l * .95 + q * l * .02 - u * l * .12], w_, w_ * .5, tuple(x), ['Mane', 'Mane2', 'Tip'], SP[-1], 'tail', n=8, w0=.35, peak=.45, border=[.36, .68], zig=.16, mirror=False)
fit(m, 16.8)
shots(m, face=(A(0, -7.4, 11.4), 3.6))
