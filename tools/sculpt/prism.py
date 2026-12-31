"""Радужный трицератопс: живая крепость из чёрного камня с воротником-радугой.
Силуэт: огромный веер воротника выше спины вдвое, из него вперёд идут три рога, тело-скала на столбах-ногах.
Поза: голова поднята, рога в небо, грудь вперёд, вес на передних, хвост тяжёлой дугой.
Главное: 1) воротник из двух рядов гранёных самоцветов всех цветов радуги, между ними свет; 2) перламутровые рога; 3) базальтовые плиты, в щелях тот же свет.
Приём: воротник раскрывается, и над упряжкой с санями встаёт радужный купол: пока он горит, преграды разлетаются о него."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez, _chain
from curls import skin
HEAD, PITCH, K = (0, -7.8, 14.8), 3, 2.75
O = A(0, .55, .25); U = unit(A(0, .42, 1)); N = unit(np.cross(A(1, 0, 0), U)); N = N if N[1] < 0 else -N; X = A(1, 0, 0)
NN = 7; ST = 128 / (NN - .5); RAY = 'ABCDEFG'      # воротник: средний луч и шесть пар, у каждого своя кость, чтобы раскрываться волной
def pt(a, r, h): t = math.radians(a); return O + (X * math.sin(t) + U * math.cos(t)) * r + N * (h + .07 * r * r * .5)      # чаша: края чуть вперёд
fb = lambda a: 'FrillA' if a < ST / 2 else f'Frill{RAY[min(NN - 1, int(a / ST + .5))]}L'
def far(a, r): return tuple(float(v) for v in (pt(a, r, 0) * K) @ rotm(PITCH, 0, 0).T + A(*HEAD))
BOW = ('Ruby', 'Amber', 'Lemon', 'Lime', 'Teal', 'Sky', 'Violet', 'Rose')
B = {'Body': (None, (0, 5.6, 8.4), (0, 1.0, 9.0)), 'Chest': ('Body', (0, 1.0, 9.0), (0, -3.6, 9.6)), 'Neck': ('Chest', (0, -3.6, 10.8), (0, -6.2, 13.8)), 'Head': ('Neck', (0, -6.4, 14.4), (0, -13.2, 13.8)), 'Jaw': ('Head', (0, -8.2, 13.0), (0, -12.4, 11.8)),
 'FrillA': ('Head', far(0, 1.0), far(0, 3.5)), **{f'Frill{RAY[i]}L': ('Head', far(ST * i, 1.0), far(ST * i, 3.4)) for i in range(1, NN)},
 'LegFL1': ('Chest', (3.2, -3.0, 8.2), (3.8, -2.4, 5.2)), 'LegFL2': ('LegFL1', (3.8, -2.4, 5.2), (3.7, -3.2, 2.2)), 'LegFL3': ('LegFL2', (3.7, -3.2, 2.2), (3.7, -4.2, .4)),
 'LegBL1': ('Body', (2.7, 6.0, 8.2), (3.5, 4.8, 5.2)), 'LegBL2': ('LegBL1', (3.5, 4.8, 5.2), (3.3, 7.0, 3.0)), 'LegBL3': ('LegBL2', (3.3, 7.0, 3.0), (3.4, 6.0, .4)),
 'Tail': ('Body', (0, 8.2, 8.6), (0, 11.6, 7.6)), 'Tail2': ('Tail', (0, 11.6, 7.6), (0, 14.6, 7.0)), 'Tail3': ('Tail2', (0, 14.6, 7.0), (0, 17.4, 9.0))}
m = Model('prism_ceratops', dict(Main='#2b3148', Deep='#1d2136', Night='#12141f', Stone='#4a5476', Light='#8b9ac4', Horn='#fff2f7', HornD='#e6b9e6', Dark='#0d0820', Ruby='#ff3b55', Amber='#ff8a1f', Lemon='#ffd21f', Lime='#4fd63a', Teal='#16c9b0', Sky='#2f8dff', Violet='#8a3dff', Rose='#ff4fc0', GlowVein='#fff6d8', GlowEye='#ffe22e'), B, gait='walk')

# ---------- тело-скала ----------
b = Body()
b.ball('Chest', (0, -2.4, 9.0), (3.7, 3.6, 3.7), (12, 0, 0), k=.9).ball('Body', (0, 2.0, 9.0), (3.3, 4.0, 3.2), k=1.0).ball('Body', (0, 6.0, 8.8), (3.3, 3.0, 3.1), k=.9).limb('Neck', (0, -3.4, 10.4), (0, -6.4, 14.2), 3.2, 2.3, 1.0)
b.ball('LegFL1', (3.3, -2.8, 7.8), (1.95, 2.3, 2.9), (10, 0, 0), k=.6).limb('LegFL1', (3.6, -2.7, 6.8), (3.8, -2.4, 5.2), 1.75, 1.35, .5).limb('LegFL2', (3.8, -2.4, 5.1), (3.7, -3.1, 2.4), 1.35, 1.1, .3).limb('LegFL3', (3.7, -3.2, 2.2), (3.7, -3.5, 1.0), 1.1, 1.4, .3)
b.ball('LegBL1', (2.8, 6.0, 7.8), (2.1, 2.9, 3.1), (-18, 0, 0), k=.6).limb('LegBL1', (3.2, 5.4, 6.6), (3.5, 4.8, 5.2), 1.95, 1.45, .5).limb('LegBL2', (3.5, 4.9, 5.1), (3.3, 6.9, 3.1), 1.4, 1.0, .3).limb('LegBL3', (3.3, 6.9, 3.0), (3.4, 6.2, 1.0), 1.0, 1.35, .3)
b.limb('Body', (0, 7.4, 8.8), (0, 10.0, 8.2), 2.4, 1.8, .9)
b.slab((0, 0, .8), (0, 0, -1), .05)
V, F = b.mesh((0, -9.6, .2), (5.8, 11.8, 17.2), .17, 1500); m.body(V, F, b.weights(V, .35), 'Main')
m.under('Night', [(-6, 3.4), (-3.2, 3.6), (-2.6, 4.4), (-1.6, 3.4), (0, 3.4)], (1.6, 6)); m.under('Night', [(3, 3.8), (5.4, 3.8), (6.6, 4.8), (7.6, 3.8), (9, 3.8)], (1.4, 6))

# ---------- голова около нуля: клюв, скулы, рога ----------
m.head([(-.9, [(0, .8), (.6, .7), (.96, .24), (.96, -.22), (.64, -.6), (0, -.66)]), (-.2, [(0, .96), (.62, .86), (1.06, .34), (1.1, -.2), (.76, -.64), (0, -.7)]), (.4, [(0, .8), (.52, .74), (.88, .3), (.96, -.2), (.7, -.62), (0, -.68)]),
        (.95, [(0, .62), (.36, .55), (.6, .14), (.68, -.24), (.52, -.58), (0, -.64)]), (1.4, [(0, .6), (.3, .48), (.46, .06), (.5, -.28), (.38, -.54), (0, -.6)])], 'Stone')
rb = lambda h: [A(x, -h[0], z) for x, z in h[1]] + [A(-x, -h[0], z) for x, z in reversed(h[1]) if x > 1e-6]
m.loft([rb(h) for h in ((1.3, [(0, .66), (.34, .52), (.52, .08), (.56, -.34), (0, -.5)]), (1.75, [(0, .52), (.27, .36), (.42, -.04), (.42, -.46), (0, -.56)]), (2.1, [(0, .14), (.17, .04), (.26, -.24), (.24, -.62), (0, -.7)]))] + [[A(0, -2.24, -1.02)]], ['HornD', 'Horn', 'Horn'], [{'Head': 1.0}] * 4, 'beak', mirror=False)
m.loft([rb(h) for h in ((.0, [(0, -.5), (.72, -.52), (.6, -.98), (0, -1.06)]), (.9, [(0, -.56), (.5, -.57), (.4, -.96), (0, -1.02)]), (1.6, [(0, -.6), (.3, -.62), (.22, -.88), (0, -.94)]))] + [[A(0, -2.0, -.86)]], ['Deep', 'Deep', 'HornD'], [{'Jaw': 1.0}] * 4, 'beak', mirror=False)
EYE = ((.82, -.62, .12), (.8, -.62, .16)); k_ = 1.12; sc = lambda q: [(x * k_, y * k_) for x, y in q]
m.decal('Dark', *EYE, sc([(-.52, -.36), (-.34, .0), (.42, .4), (.52, .18), (.16, -.2), (-.18, -.32)]), 'head', depth=1)
m.decal('GlowEye', *EYE, sc([(-.2, -.12), (-.16, .02), (.28, .27), (.32, .12), (.1, -.12)]), 'head', depth=1); m.decal('Dark', *EYE, sc([(.06, -.12), (.03, .05), (.08, .16), (.13, .0)]), 'head', depth=1)
m.decal('Dark', (.44, -1.3, .22), (.8, -.5, .3), [(-.13, -.08), (-.02, .12), (.16, .1), (.1, -.1)], 'head', depth=.5)
m.lock([(.2, -1.12, .5), (.66, -.92, .52), (1.24, -.3, .56)], .22, .22, (.5, -.45, .75), ['Light'], 'Head', 'brow', n=4, w0=.6, peak=.4)
def horn(P, r, n=9, mir=True): m.pipe(P, lambda s: r * (1 - s) ** .75 + .02, ['HornD', 'Horn', 'Rose', 'Horn'], 'Head', 'horn', n=n, sides=6, border=(.16, .62, .74), wave=.05, mirror=mir)
horn([(.52, -.42, .72), (.95, -1.1, 1.5), (1.3, -2.1, 1.9), (1.25, -2.7, 3.1)], .34); horn([(0, -1.32, .5), (0, -1.6, .95), (0, -1.9, 1.15), (0, -1.95, 1.75)], .26, 6, False)
m.lock([(.86, -.3, -.42), (1.45, -.1, -.7), (1.9, .4, -.95)], .3, .24, (.3, -.8, .2), ['Light', 'Horn'], 'Head', 'horn', n=4, w0=.9, peak=.2, border=.45)

# ---------- воротник: веер из двух рядов самоцветов, каждый луч своего цвета ----------
def gem(a0, a1, r0, r1, col, th, bone, tip=0.0, gap=1.6, group='frill', mirror=True, back='Deep'):
    g = lambda a, r: gap / max(r, .3); rm = r0 + (r1 - r0) * .62; am = (a0 + a1) / 2; A0, A1 = a0 + g(a0, r1), a1 - g(a1, r1); R = [(A0 + .3, r0), (A1 - .3, r0), (A1, rm), (am + (a1 - a0) * .16, r1), (am, r1 + tip), (am - (a1 - a0) * .16, r1), (A0, rm)]
    c = (am, (r0 + r1) / 2); lay = lambda k, h: [pt(c[0] + (a - c[0]) * k, c[1] + (r - c[1]) * k, h) for a, r in R]
    m.loft([lay(.9, -.16), lay(1.0, -.02), lay(1.0, .1), lay(.66, .1 + th)], [back, 'GlowVein', col], [{bone: 1.0}] * 4, group, mirror=mirror)
    m.loft([[p - N * .02 for p in lay(.86, -.16)], [p - N * .16 for p in lay(.55, -.16)]], [col], [{bone: 1.0}] * 2, group, mirror=mirror)      # изнанка тоже цветная: её видно с саней
ang = [0] + [ST * i for i in range(1, NN)]
for i, a in enumerate(ang):
    h = ST / 2; mir = i > 0; c1, c2 = BOW[i % 8], BOW[(i + 1) % 8]
    gem(a - h, a + h, 1.02, 2.0, c2, .2, fb(a), mirror=mir); L = 3.55 - .1 * i
    gem(a - h, a + h, 2.12, L, c1, .28, fb(a), tip=.34, gap=1.2, mirror=mir)
    q = pt(a, L + .3, .0); d = unit(pt(a, L + 1, 0) - pt(a, L, 0)); m.lock([q - d * .3, q + d * .35 + N * .06, q + d * .85 + N * .22], .17, .15, tuple(N), ['HornD', 'Horn'], fb(a), 'frill', n=3, sides=4, w0=1, peak=.05, border=.3, mirror=mir)      # зубец-жемчужина
    if i < NN - 1:
        aa = a + h; q = pt(aa, L - .05, .02); d = unit(pt(aa, 4, 0) - pt(aa, 3, 0)); m.lock([q - d * .75, q + d * .1, q + d * .62 + N * .1], .13, .13, tuple(N), ['GlowVein'], fb(aa), 'frill', n=3, w0=.6, peak=.6)
for i, a in enumerate(ang):      # тёмная основа под камнями: у каждого луча своя, чтобы веер складывался
    for r0, r1 in ((.3, 1.9), (1.9, 3.0)):
        q = [pt(a - ST / 2, r0, -.06), pt(a + ST / 2, r0, -.06), pt(a + ST / 2, r1, -.06), pt(a - ST / 2, r1, -.06)]; m.loft([[p - N * .08 for p in q], [p + N * .06 for p in q]], ['Deep'], [{fb(a): 1.0}] * 2, 'frill', mirror=i > 0)
m.badge('Lemon', [[(0, .5), (.36, .0), (0, -.5), (-.36, .0)]], (0, -.35, .98), (0, -.4, 1), thick=.3); m.badge('GlowVein', [[(0, .32), (.22, .0), (0, -.32), (-.22, .0)]], (0, -.37, 1.08), (0, -.4, 1), thick=.28)
m.place(('head', 'beak', 'brow', 'horn', 'mark', 'frill'), HEAD, (PITCH, 0, 0), K)

# ---------- базальтовые плиты по телу: ряды, в щелях свет ----------
def slabs(o, d, w, l, bone, col, tip=None, lean=.12, up=(0, 1, -.15), mir=True, h=.42):
    P, Q = skin(b, o, d); e = A(*up); e = unit(e - Q * (e @ Q)); x = np.cross(e, Q); R = [(-.5, -.5), (.5, -.5), (.62, .05), (.34, .52), (-.34, .52), (-.62, .05)]; L = lambda s, z, dy=0: [P + x * a * w * s + e * (c * l * s + dy) + Q * z for a, c in R]
    if not mir: L = (lambda L0: lambda s, z, dy=0: [p for p in L0(s, z, dy)])(L)
    m.loft([L(1.0, -.3), L(1.02, h * .5), L(.72, h)], ['Night' if col != 'Light' else 'Stone', 'Light' if col == 'Stone' else 'Stone', col], [{bone: 1.0}] * 3, 'plates', mirror=mir)
    if tip: c = P + Q * (h + .02); m.loft([[c + x * a * w * .2 + e * k * l * .26 - Q * .1 for a, k in ((0, 1), (1, 0), (0, -1), (-1, 0))], [c + x * a * w * .13 + e * k * l * .16 + Q * .16 for a, k in ((0, 1), (1, 0), (0, -1), (-1, 0))]], [tip], [{bone: 1.0}] * 2, 'gems', mirror=mir)
for z, y, w in ((12.9, -4.6, 2.3), (11.0, -3.9, 2.5)):      # шея: загривок и бока
    for a in (34, 82): t = math.radians(a); slabs((0, y, z), (math.sin(t), .35 * math.cos(t), math.cos(t)), w, 2.0, 'Neck' if z > 12 else 'Chest', 'Stone' if a > 50 else 'Main', BOW[1] if a < 50 and z < 12 else None, h=.45)
ax = lambda y: float(np.interp(y, [-6, -2, 2, 6, 9], [12.2, 9.4, 9.0, 8.8, 8.6]))
for i, y in enumerate((-3.2, -.9, 1.4, 3.7, 6.0, 8.0)):
    bn = 'Chest' if y < 0 else 'Body'; k = 1 - .07 * i
    slabs((0, y, ax(y)), (0, 0, 1), 2.5 * k, 2.1, bn, 'Stone', BOW[i], mir=False, h=.7)
    for j, a in enumerate((38, 72, 104)):
        if a > 90 and y in (-3.2, 6.0): continue
        t = math.radians(a); slabs((0, y + (.0 if j % 2 else 1.0), ax(y)), (math.sin(t), 0, math.cos(t)), 2.35 * k, 2.1, bn, ('Main', 'Stone', 'Main')[j] if i % 2 else ('Stone', 'Main', 'Stone')[j], BOW[(i + j + 1) % 8] if j == 0 else None, h=.5)
for (o, d, w, l, bn, c) in (((3.3, -2.9, 8.4), (1, -.15, .25), 2.6, 2.5, 'LegFL1', 'Light'), ((3.6, -2.8, 6.4), (1, -.3, 0), 2.1, 1.7, 'LegFL1', 'Stone'), ((3.7, -3.0, 4.3), (.75, -1, 0), 1.7, 1.6, 'LegFL2', 'Stone'), ((2.9, 6.0, 8.4), (1, .1, .25), 3.0, 2.8, 'LegBL1', 'Light'), ((3.3, 5.2, 6.2), (1, -.3, 0), 2.2, 1.8, 'LegBL1', 'Stone'), ((3.3, 6.2, 4.0), (1, -.2, .1), 1.5, 1.6, 'LegBL2', 'Stone')):
    slabs(o, d, w, l, bn, c, {'LegFL1': 'Sky', 'LegBL1': 'Rose'}.get(bn) if c == 'Light' else None, up=(0, .15, -1), h=.55)
for i, (z, y) in enumerate(((12.6, -6.6), (11.0, -6.2), (9.4, -5.8), (7.8, -5.4), (6.5, -4.8))):      # грудь: плиты щитом
    slabs((0, -2.4, z), (0, -1, .1), 2.6 - .3 * i, 1.8, 'Chest', 'Light' if i % 2 == 0 else 'Stone', None, up=(0, 0, -1), mir=False); slabs((0, -2.4, z + .4), (.62, -1, .1), 2.0 - .2 * i, 1.7, 'Chest', 'Stone' if i % 2 == 0 else 'Main', up=(0, 0, -1))
for x0, y0, bone in ((3.7, -3.9, 'LegFL3'), (3.4, 5.8, 'LegBL3')):      # столбы-стопы: четыре гранёных копыта
    m.loft([[A(x0 + 1.5 * k * math.cos(math.tau * j / 8), y0 + .5 + 1.6 * k * math.sin(math.tau * j / 8), z) for j in range(8)] for z, k in ((0, 1.0), (.9, 1.0), (1.7, .8))], ['Night', 'Deep'], [{bone: 1.0}] * 3, 'paws')
    for a in (-52, -18, 18, 52): q = math.radians(a); d = A(math.sin(q), -math.cos(q), 0); p = A(x0, y0 + .5, 0) + d * 1.35; m.lock([p - d * .3 + A(0, 0, .75), p + d * .4 + A(0, 0, .62), p + d * .75 + A(0, 0, .0)], .5, .5, tuple(np.cross(d, A(0, 0, 1))), ['HornD', 'Horn'], bone, 'claws', n=3, w0=1, peak=.05, border=.4)

# ---------- хвост: сегменты камня и самоцветы ----------
TP = [(0, 8.6, 8.6), (0, 12.6, 8.2), (0, 14.6, 5.0), (0, 18.6, 6.6), (0, 18.8, 10.0)]; TB = [('Tail', 0), ('Tail2', .4), ('Tail3', .7)]; TR = lambda s: 2.0 * (1 - s) ** .8 + .25
m.pipe(TP, TR, ['Main'], TB, 'tail', n=12, sides=7, tip=False)
for i in range(7):
    s = .06 + .13 * i; f = lambda u, s=s: _bez([A(*p) for p in TP], min(1, s + .1 * u)); m.pipe(f, lambda u, s=s: TR(s + .1 * u) * (1.24 - .1 * u), ['Light', 'Stone'], max(_chain(TB, s + .05), key=_chain(TB, s + .05).get), 'plates', n=3, sides=7, border=(.34,), tip=False)
    c, d = f(.5), unit(f(.6) - f(.4)); u = np.cross(A(1, 0, 0), d); u = u if u @ A(0, -.3, 1) > 0 else -u; r = TR(s + .05) * 1.1; bn = max(_chain(TB, s + .05), key=_chain(TB, s + .05).get); m.crystal(c + u * r * .8, u + d * .5, 1.9 - .17 * i, .62 - .055 * i, (BOW[i], BOW[i]), bn, 'gems', sides=5, neck=.5, mirror=False)
E_ = _bez([A(*p) for p in TP], 1.0)
for i, a in enumerate((0, 34, 68)): t = math.radians(a); m.crystal(E_ - A(0, 0, .3), (math.sin(t), .25, math.cos(t)), 3.2 - .5 * i, .62 - .08 * i, (BOW[(6, 5, 7)[i]],) * 2, 'Tail3', 'gems', sides=5, neck=.45, mirror=a > 0)
if __name__ == '__main__': shots(m, face=(A(0, -10, 15.4), 5.6))
