"""Виверна пламени. Силуэт: стоячая S от кончика хвоста до рогов, а по бокам два огненных паруса выше головы.
Поза: корпус поднят на 60 градусов, вес на двух когтистых лапах, голова смотрит сверху вниз. Передних лап нет: руки это крылья.
Черты: обсидиановая шкура с лавой в щелях брони, раскалённая грудь, огненная грива, хвост с перепончатым веером."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -5.0, 17.7); PITCH = 20; K = 1.62
S, E, W = (1.35, -1.0, 11.6), (5.2, 1.9, 12.6), (7.4, -.5, 19.4)                          # плечо, локоть, кисть крыла
TIPS = [(15.6, 3.2, 28.4), (19.6, 6.2, 20.6), (18.0, 8.8, 12.6), (12.2, 9.8, 6.2)]       # концы пальцев
HIP = (1.1, 2.4, 7.0)                                                                    # сюда крыло крепится к телу
BP = [(0, 3.0, 5.6), (0, .7, 7.0), (0, -2.0, 8.6), (0, -1.6, 12.2)]                         # хребет корпуса, от таза к холке
NP = [(0, -1.3, 11.2), (0, -4.6, 12.6), (0, -.9, 15.2), (0, -4.9, 17.5)]                    # шея
TP = [(0, 2.2, 6.3), (0, 6.2, 5.2), (0, 8.4, -2.6), (0, 15.6, -.4), (0, 16.4, 4.4), (0, 14.6, 8.2)]    # хвост
at = lambda P, s: _bez([A(*p) for p in P], s)
def ride(P, s, back=(0, 1, .3)):
    """Точка кривой, направление, нормаль к спине."""
    d = unit(at(P, min(1, s + .01)) - at(P, max(0, s - .01))); n = np.cross(A(1, 0, 0), d); return at(P, s), d, n if n @ A(*back) > 0 else -n
TB = [('Tail', 0), ('Tail2', .3), ('Tail3', .54), ('Tail4', .78)]
tb = lambda s: 'Tail' if s < .3 else ('Tail2' if s < .54 else ('Tail3' if s < .78 else 'Tail4'))
nb = lambda s: 'Chest' if s < .2 else ('Neck' if s < .6 else 'Neck2')
bb = lambda s: 'Body' if s < .5 else 'Chest'
TR = lambda s: 1.3 * (1 - s) ** .75 + .2
m = Model('inferno_dragon', dict(Main='#4a2440', Deep='#331731', Dark='#1f0f22', Stone='#5b3350', Red='#c4222f', Gold='#ffb02b', Pale='#ffdc85', Wing='#e03a22', Wing0='#7c1530', Ember='#ff7420', Horn='#ffe9bd', Glow='#ff8a1a', GlowEye='#ffe84a'), {
 'Body': (None, (0, 2.0, 6.5), (0, .2, 8.0)), 'Chest': ('Body', (0, .2, 8.0), (0, -1.2, 10.8)), 'Neck': ('Chest', at(NP, .12), at(NP, .55)), 'Neck2': ('Neck', at(NP, .55), at(NP, .95)),
 'Head': ('Neck2', (0, -4.6, 17.3), (0, -7.6, 16.4)), 'Jaw': ('Head', (0, -5.3, 16.9), (0, -7.8, 15.4)),
 'WingL1': ('Chest', S, E), 'WingL2': ('WingL1', E, W), 'WingL3': ('WingL2', W, TIPS[0]),
 'LegBL1': ('Body', (1.7, 1.8, 6.5), (2.5, -.75, 4.7)), 'LegBL2': ('LegBL1', (2.5, -.75, 4.7), (2.35, 2.3, 2.5)), 'LegBL3': ('LegBL2', (2.35, 2.3, 2.5), (2.4, .2, .3)),
 'Tail': ('Body', at(TP, .05), at(TP, .3)), 'Tail2': ('Tail', at(TP, .3), at(TP, .54)), 'Tail3': ('Tail2', at(TP, .54), at(TP, .78)), 'Tail4': ('Tail3', at(TP, .78), at(TP, 1))}, gait='bird')

# тело: могучая грудь, узкая талия, бёдра-окорока, голени тонкие
b = Body()
b.ball('Chest', (0, -1.5, 10.0), (1.95, 1.75, 2.3), (-28, 0, 0)).ball('Chest', (0, -2.3, 9.7), (1.25, 1.2, 1.85), (-22, 0, 0)).limb('Body', (0, -.3, 8.2), (0, 1.7, 6.7), 1.25, 1.2).ball('Body', (0, 2.0, 6.5), (1.35, 1.5, 1.35))
b.ball('Chest', (1.35, -.7, 11.0), (1.0, 1.15, 1.15), (0, 20, 0), .45).limb('Chest', (0, -.4, 11.6), (0, .7, 9.0), .95, .7)
q = np.linspace(.08, .97, 9); b.chain([nb(s) for s in q][:-1], [at(NP, s) for s in q], [1.6, 1.5, 1.34, 1.2, 1.08, .98, .92, .9, .92], .3)
q = np.linspace(.03, .26, 4); b.chain(['Body', 'Tail', 'Tail'], [at(TP, s) for s in q], [1.25, 1.18, 1.05, .95], .3)
b.ball('LegBL1', (1.95, 1.0, 5.9), (1.4, 2.3, 1.85), (40, 0, 0)).limb('LegBL1', (2.2, .2, 5.6), (2.5, -.75, 4.75), 1.3, 1.0, .25).limb('LegBL2', (2.5, -.55, 4.65), (2.35, 2.1, 2.6), 1.02, .58, .2).ball('LegBL2', (2.5, .5, 4.1), (.82, 1.2, .78), (42, 0, 0), .25).limb('LegBL3', (2.35, 2.15, 2.55), (2.4, 1.0, .8), .6, .7, .2)
b.ball('LegBL3', (2.4, .75, .65), (.9, 1.0, .62), k=.35)
V, F = b.mesh((0, -7.0, -.2), (4.0, 6.4, 19.0), .14, 1900); m.body(V, F, b.weights(V), 'Main')
m.under('Dark', [(-1.5, 2.3), (.4, 2.5), (.9, 2.0), (1.5, 3.4), (2.0, 2.2), (3.2, 2.6)], (.8, 4))
ray = lambda c, o_: (lambda T, h: c + o_ * (T[np.argmax(h > 0)] if (h > 0).any() else 1.2))(np.linspace(.1, 3.6, 90), b.field(c + o_ * np.linspace(.1, 3.6, 90)[:, None]))

# броня: длинные плиты остриём вниз, под каждой светится кайма лавы
def plate(ring, o_, n, up, bone, h=.3, k=1.0, cols=('Dark', 'Stone', 'Stone'), top=.62):
    N = unit(A(*n)); X = unit(np.cross(A(*up), N)); Y = np.cross(N, X); G = [[A(*o_) + (X * x + Y * y) * k * s_ + N * z_ for x, y in ring] for s_, z_ in ((1, -.3), (1.03, h * .4), (top, h))]
    m.loft(G, list(cols), [{bone: 1.0}] * 3, 'armor')
SH = [(-.62, .55), (.0, .85), (.62, .55), (.7, -.2), (.0, -1.35), (-.7, -.2)]
def pad(o_, n, k, bn, turn=(0, .1, 1)):
    N = unit(A(*n)); plate([(x * 1.13, y * 1.1 - .04) for x, y in SH], A(*o_) - N * .12 * k, n, turn, bn, .2, k, ('Glow',) * 3, .9); plate(SH, o_, n, turn, bn, .42, k, top=.5)
for o_, n, k, bn, t in (((3.45, -.25, 5.0), (1, -.25, .1), 1.1, 'LegBL1', (0, 1, .9)), ((3.35, .95, 5.8), (1, 0, .15), 1.5, 'LegBL1', (0, .9, 1)), ((2.75, 2.1, 7.0), (.8, .25, .6), 1.6, 'LegBL1', (0, .6, 1)),
                        ((3.3, .8, 3.8), (1, .1, .2), .85, 'LegBL2', (0, -1, .9)), ((2.05, -1.0, 12.2), (.65, .05, .75), 1.35, 'Chest', (-.7, .1, .6))): pad(o_, n, k, bn, t)
for o_, d, l, bn in (((2.6, -1.5, 5.0), (.25, -1, .5), 1.6, 'LegBL2'), ((2.4, 2.75, 2.75), (.15, 1, .5), 2.0, 'LegBL2'), ((2.6, 2.3, 7.5), (.7, .6, .6), 1.7, 'LegBL1'), ((1.9, -.6, 12.6), (.65, .3, .9), 2.0, 'Chest')):     # колени, пятки, бёдра, плечи
    p, d = A(*o_), unit(A(*d)); m.lock([p - d * .3, p + d * l * .5, p + d * l + A(0, 0, .35)], .3, .26, (1, 0, 0), ['Dark', 'Horn'], bn, 'armor', n=4, sides=5, w0=1, peak=.01, border=[.3])

# чешуя рядами сверху вниз: тёмный хребет, багровые кончики по бокам
nk, bk = lambda s: nb(1 - s), lambda s: bb(1 - s)
m.fur(NP[::-1], (.95, 1.7), (.04, .16, .28, .4, .52, .64, .76, .88), 3, (1.7, 2.4), (.5, .8), ['Dark', 'Deep'], nk, arc=(16, 60), out=.15, up=(0, 1, .3), surf=b, n=3, thick=.26)
m.fur(NP[::-1], (.95, 1.7), (.07, .19, .31, .43, .55, .67, .79), 3, (1.6, 2.3), (.48, .76), ['Main', 'Deep'], nk, arc=(72, 124), out=.12, up=(0, 1, .3), surf=b, n=4, thick=.24, tip='Red', border=.62)
m.fur(BP[::-1], 1.9, (.0, .18, .36, .54, .72, .9), 3, (2.4, 1.9), (.86, .72), ['Dark', 'Deep'], bk, arc=(12, 56), out=.13, up=(0, 1, .4), surf=b, n=3, thick=.24)
m.fur(BP[::-1], 1.9, (.12, .3, .48, .66), 3, (2.3, 1.8), (.84, .7), ['Main', 'Deep'], bk, arc=(70, 118), out=.11, up=(0, 1, .4), surf=b, n=4, thick=.22, tip='Red', border=.62)

# раскалённая полоса: горло, грудь, живот, низ хвоста; чем ближе к груди, тем светлее
G = [(0, -6.2, 16.2), (0, -3.6, 14.6), (0, -6.6, 11.6), (0, -4.2, 7.0), (0, -.2, 6.0), (0, 3.0, 4.6)]; g = lambda s: _bez([A(*p) for p in G], s)
for i, a_ in enumerate(np.linspace(0, 1, 21)):
    c = g(a_); dn = unit(g(min(1, a_ + .02)) - g(max(0, a_ - .02))); o_ = np.cross(dn, A(1, 0, 0)); o_ = o_ if o_ @ A(0, -1, -.5) > 0 else -o_
    T = np.linspace(-3.5, 3.5, 150); h = b.field(c + o_ * T[:, None]); inn = np.where(h < 0)[0]
    if not len(inn): continue
    p = c + o_ * T[inn[-1]]; w = .6 + .72 * math.sin(math.pi * min(1, a_ * 1.2) ** .85); l = .85 + .42 * w; bn = 'Neck2' if a_ < .16 else ('Neck' if a_ < .36 else ('Chest' if a_ < .66 else 'Body')); heat = 1 - abs(a_ - .45) * 2.6
    m.lock([p - dn * l * .5 - o_ * .22, p + o_ * .16 + dn * l * .1, p + dn * l * .95 + o_ * .16], w, .2, tuple(o_), ['Gold' if heat > .2 else 'Ember', 'Ember' if heat > .2 else 'Red'], bn, 'scute', n=5, sides=6, w0=.85, peak=.42, border=[.62], mirror=False)

# огненная грива от рогов до таза
def flame(p, d, n, l, w, bn, side_=0.0, cols=('Red', 'Ember', 'Gold')):
    x = A(side_, 0, 0); m.lock([p - n * .4, p + n * l * .5 + d * l * .1 + x * .4, p + n * l * .8 + d * l * .85 + x], w, w * .42, (1, 0, 0) if not side_ else (.8, 0, .6), list(cols), bn, 'crest', n=5, w0=.75, peak=.3, border=[.3, .66], zig=.12 * l, mirror=bool(side_))
for s, l in zip(np.linspace(.92, .1, 9), (2.6, 3.2, 3.6, 3.8, 3.9, 3.8, 3.6, 3.3, 3.0)): c, d, n = ride(NP, s); flame(ray(c, n), -d, n, l, .74, nb(s)); q = unit(n + A(.65, 0, 0)); flame(ray(c, q), -d, q, l * .74, .56, nb(s), .5)
for s, l in zip(np.linspace(.86, .1, 5), (2.7, 2.4, 2.2, 2.0, 1.8)): c, d, n = ride(BP, s); flame(ray(c, n), -d, n, l, .6, bb(s))

# хвост: труба, чешуя ромбами, шипы, снизу угли
m.pipe(TP, TR, ['Main'], TB, 'tail', n=18, sides=8, tip=False)
for i in range(12):
    s = .2 + i * .062; c, d, n = ride(TP, s, (0, .2, 1)); r = TR(s)
    for a_, col, w_ in ((50, 'Dark' if i % 2 else 'Deep', .7), (100, 'Main' if i % 2 else 'Deep', .62)):
        t = math.radians(a_); o_ = n * math.cos(t) + A(1, 0, 0) * math.sin(t); p = c + o_ * r * .9; m.lock([p - d * .2, p + d * r * .7 + o_ * .22, p + d * r * 1.7 + o_ * .12], w_ * r, .2 * r, tuple(o_), [col, 'Red'] if a_ > 60 else [col], tb(s), 'tail', n=4 if a_ > 60 else 3, w0=.8, border=[.62] if a_ > 60 else None)
    p = c - n * r * .88; m.lock([p - d * r * .5 + n * .1, p - n * .12 + d * r * .2, p + d * r * 1.1 - n * .06], .62 * r, .2 * r, tuple(-n), ['Red' if i > 5 else 'Ember'], tb(s), 'scute', n=3, sides=6, w0=.85, peak=.3, mirror=False)
    flame(c + n * r * .9, d, n, 1.8 - .07 * i, .46 - .014 * i, tb(s), 0.0, ('Dark', 'Horn', 'Horn'))
# веер на конце хвоста: пять лучей и перепонка
c, d, n = ride(TP, .97, (0, .2, 1)); c0 = c - d * .6; X = A(1, 0, 0); T4 = {'Tail4': 1.0}
RAY = [(90 - a_, l) for a_, l in ((0, 6.4), (34, 5.6), (68, 4.4))]; pts = [c0 + (d * math.sin(math.radians(a_)) + X * math.cos(math.radians(a_))) * l + n * .25 * i for i, (a_, l) in enumerate(RAY)]; pts[0] = pts[0] * A(0, 1, 1)
for i in range(2): m.web(c0, pts[i], pts[i + 1], T4, T4, T4, ['Wing0', 'Wing', 'Ember', 'Gold'], scallop=.34, sag=.2, face=tuple(n))
m.web(c0, pts[2], c0 - d * 1.6 + X * .9, T4, T4, {'Tail3': .5, 'Tail4': .5}, ['Wing0', 'Wing', 'Ember'], scallop=.3, sag=.1, nu=3, face=tuple(n))
for i, p in enumerate(pts): m.pipe([c0, (c0 + p) / 2 + n * .1, p + unit(p - c0) * .7], lambda s: .3 * (1 - .8 * s) + .03, ['Red', 'Horn'], 'Tail4', 'tail', n=5, sides=6, border=(.82,), mirror=i > 0)

# голова: высокий лоб, резкий перелом, морда низко, глаза над мордой под тяжёлой бровью
m.head([(-.95, [(0, .8), (.48, .68), (.78, .32), (.84, -.1), (.56, -.5), (0, -.55)]),
        (-.25, [(0, 1.0), (.5, .9), (.88, .44), (1.02, -.1), (.68, -.56), (0, -.6)]),
        (.36, [(0, .84), (.42, .78), (.76, .34), (.93, -.14), (.64, -.56), (0, -.6)]),
        (.76, [(0, .46), (.3, .43), (.56, .1), (.7, -.2), (.55, -.55), (0, -.6)]),
        (1.0, [(0, .14), (.25, .11), (.42, -.07), (.53, -.28), (.48, -.55), (0, -.61)]),
        (1.55, [(0, .02), (.24, .0), (.36, -.15), (.44, -.33), (.4, -.55), (0, -.61)]),
        (1.98, [(0, .1), (.27, .07), (.36, -.12), (.4, -.32), (.32, -.53), (0, -.58)]),
        (2.2, [(0, -.08), (.16, -.1), (.22, -.2), (.24, -.32), (.17, -.46), (0, -.49)])])
JR = ((0, [(.56, -.56), (.46, -.92), (-.46, -.92), (-.56, -.56)]), (.95, [(.5, -.7), (.36, -1.08), (-.36, -1.08), (-.5, -.7)]), (1.7, [(.36, -.86), (.26, -1.18), (-.26, -1.18), (-.36, -.86)]), (2.0, [(.2, -.93), (.14, -1.14), (-.14, -1.14), (-.2, -.93)]))
m.loft([[A(x, -f, z) for x, z in h] for f, h in JR], ['Deep'], [{'Jaw': 1.0}] * 4, 'jaw', mirror=False)
m.decal('Dark', (0, -.8, -.58), (0, 0, -1), [(-1, -2.4), (-1, 1.4), (1, 1.4), (1, -2.4)], 'head', depth=.12, up=(0, 1, 0), both=False)      # нёбо
m.decal('Red', (0, -.9, .1), (0, -1, .3), [(0, -.05), (.18, .1), (.2, 1.2), (0, 1.2)], 'head')                                              # полоса по лбу
EYE = ((.58, -.78, .04), (.68, -.72, .2))
m.decal('Dark', *EYE, [(-.5, -.34), (-.3, -.02), (.5, .46), (.55, .22), (.14, -.16), (-.2, -.26)], 'head')
m.decal('GlowEye', *EYE, [(-.19, -.11), (-.16, .02), (.31, .31), (.36, .14), (.1, -.1)], 'head')
m.decal('Dark', *EYE, [(.075, -.1), (.055, .06), (.095, .18), (.125, .0)], 'head')
m.lock([(.13, -1.04, .1), (.5, -.9, .34), (1.1, -.3, .74)], .19, .13, (.5, -.45, .75), ['Deep'], 'Head', 'brow', n=4, w0=.5, peak=.5)      # бровь
m.decal('Dark', (.22, -2.1, -.02), (.5, -1, .5), [(-.13, -.06), (.0, .09), (.15, .07), (.05, -.08)], 'head')                         # ноздри
for wd, th, c, d in ((.27, .1, 'Gold', 0), (.15, .19, 'Glow', .06)): m.lock([(0, -.8 + d, .42), (0, -.5, .92), (0, -.02 - d, 1.06)], wd, th, (0, -.62, .78), [c], 'Head', 'mark', n=4, w0=.15, peak=.42, mirror=False)      # камень на лбу
for x, f, z, l, k in ((.26, 1.86, -.46, .74, .12), (.4, 1.45, -.52, .34, .085), (.46, 1.1, -.53, .26, .075)): m.lock([(x, -f, z), (x + .03, -f - .05, z - l * .5), (x, -f + .12, z - l)], k, k, (0, 1, 0), ['Horn'], 'Head', 'teeth', n=3, w0=1, peak=.01)
for x, f, z, l, k in ((.34, 1.66, -.9, .44, .09), (.43, 1.26, -.78, .26, .07)): m.lock([(x, -f, z), (x + .03, -f - .03, z + l * .5), (x, -f + .06, z + l)], k, k, (0, 1, 0), ['Horn'], 'Jaw', 'jaw', n=2, w0=1, peak=.01)
m.lock([(.5, -.05, .8), (1.15, .75, 1.35), (1.3, 2.1, 1.25), (.95, 2.7, 2.5)], .29, .29, (0, 0, 1), ['Dark', 'Horn'], 'Head', 'horns', n=8, sides=6, w0=1, peak=.01, border=[.16])
for p, wd, c in (([(.66, -.35, .24), (1.3, .05, .36), (1.85, .95, .7)], .33, 'Red'), ([(.68, -.42, -.1), (1.4, .0, -.08), (2.0, .85, .1)], .37, 'Main'), ([(.58, -.4, -.4), (1.2, .0, -.52), (1.65, .65, -.66)], .32, 'Red')):      # щёки: клинья назад и в стороны
    m.lock(p, wd, .16, (.75, -.6, .1), [c, 'Horn'], 'Head', 'horns', n=5, w0=.75, peak=.3, border=[.78])
for y, r_, l, wd, c, n_ in ((.3, .84, 1.0, .34, 'Deep', 4), (.72, .66, .95, .32, 'Main', 4), (1.0, .4, .8, .28, 'Deep', 3)):      # затылок закрыт рядами
    for q in range(n_):
        a = math.radians(q * 118 / (n_ - 1)); o = A(math.sin(a), 0, math.cos(a)); p = A(0, y, .12) + o * r_
        m.lock([p - A(0, .25, 0) - o * .1, p + A(0, .4 * l, 0) + o * .16, p + A(0, .95 * l, -.4 * l) - o * .1], wd, .1, tuple(o + A(0, .3, 0)), [c], 'Head', 'horns', n=3, w0=.8, mirror=q > 0)
m.lock([(0, -1.72, -.02), (0, -1.8, .4), (0, -1.4, .76)], .17, .14, (1, 0, 0), ['Horn'], 'Head', 'horns', n=3, w0=1, peak=.01, mirror=False)
m.lock([(.3, -.7, -.92), (.42, -.35, -1.3), (.4, .15, -1.6)], .2, .11, (.3, -1, 0), ['Deep', 'Horn'], 'Jaw', 'jaw', n=4, w0=.9, border=[.6])

for p, w, c in (([(.62, .05, .45), (1.35, .75, .62), (1.7, 1.9, .55), (1.5, 2.4, 1.2)], .2, 'a'), ([(.6, -.1, -.35), (1.15, .5, -.7), (1.3, 1.3, -.95), (1.0, 1.6, -.6)], .16, 'b')): m.lock(p, w, w, (0, 0, 1), ['Dark', 'Horn'], 'Head', 'horns', n=6, sides=5, w0=1, peak=.01, border=[.2])     # вторая и третья пара рогов
for x, l in ((0, 1.5), (.3, 1.15)): m.lock([(x, -1.5, -1.05), (x * 1.3, -1.6, -1.05 - l * .5), (x * 1.2, -1.15, -1.05 - l)], .2, .13, (0, -1, 0), ['Ember', 'Gold'], 'Jaw', 'jaw', n=4, w0=.8, border=[.5], mirror=x > 0)     # огненная борода

for p, w in (([(.62, .05, .45), (1.35, .75, .62), (1.7, 1.9, .55), (1.5, 2.4, 1.2)], .2), ([(.6, -.1, -.35), (1.15, .5, -.7), (1.3, 1.3, -.95), (1.0, 1.6, -.6)], .16)): m.lock(p, w, w, (0, 0, 1), ['Dark', 'Horn'], 'Head', 'horns', n=6, sides=5, w0=1, peak=.01, border=[.2])     # вторая и третья пара рогов
for x, l in ((0, 1.5), (.3, 1.15)): m.lock([(x, -1.5, -1.05), (x * 1.3, -1.6, -1.05 - l * .5), (x * 1.2, -1.15, -1.05 - l)], .2, .13, (0, -1, 0), ['Ember', 'Gold'], 'Jaw', 'jaw', n=4, w0=.8, border=[.5], mirror=x > 0)     # огненная борода
m.place(('head', 'jaw', 'teeth', 'horns', 'brow', 'mark'), HEAD, (PITCH, 0, 0), K)
# лапы хищной птицы: три пальца вперёд, один назад
for a_, l in ((-34, 2.5), (0, 3.0), (34, 2.5), (180, 1.6)):
    q = math.radians(a_); d = A(math.sin(q), -math.cos(q), 0); o_ = A(2.4, .6, 0); s = np.cross(d, A(0, 0, 1))
    ring = lambda f, w, h: [o_ + d * l * f + s * w * x + A(0, 0, h * z) for x, z in ((-1, .1), (-.7, .75), (0, 1), (.7, .75), (1, .1), (0, 0))]
    m.loft([ring(.08, .56, 1.3), ring(.45, .52, .95), ring(.6, .62, 1.05), ring(1.0, .4, .66)], ['Dark', 'Stone', 'Dark'], [{'LegBL3': 1.0}] * 4, 'paws')
    p = o_ + d * l; m.lock([p - d * .15 + A(0, 0, .3), p + d * .95 + A(0, 0, .78), p + d * 1.35 + A(0, 0, .02)], .3, .4, tuple(s), ['Horn'], 'LegBL3', 'claws', n=4, w0=1, peak=.05)

# крылья
H, G2, G1, CH, BD = {'WingL3': 1.0}, {'WingL2': 1.0}, {'WingL1': 1.0}, {'Chest': 1.0}, {'Body': 1.0}
COLS = ['Wing0', 'Wing', 'Ember', 'Gold']; BOW = [(-.7, -.6, 1.2), (.2, -.5, 1.0), (.8, -.4, .6), (0, 0, 0)]
for i in range(3): m.web(W, TIPS[i], TIPS[i + 1], H, H, H, COLS, scallop=.24, sag=.9, bow_a=BOW[i], bow_b=BOW[i + 1])
EB = {'WingL1': .5, 'WingL2': .5}
m.web(E, TIPS[3], HIP, EB, H, BD, COLS, scallop=.24, sag=.6)
m.web(E, W, TIPS[3], EB, H, H, ['Wing0', 'Wing0', 'Wing', 'Ember'], scallop=0, sag=.15)
m.web(E, HIP, (S[0], S[1] + .4, S[2] - .3), EB, BD, CH, ['Wing0'], scallop=0, sag=.1, nu=3, nv=2)
m.pipe([S, (2.8, .4, 12.9), E], lambda s: 1.05 - .4 * s, ['Main'], [('WingL1', 0), ('WingL2', .85)], 'arm', n=6, sides=7, tip=False, mirror=True)
m.pipe([E, (5.3, 1.4, 16.0), W], lambda s: .72 - .16 * s, ['Main'], [('WingL2', 0), ('WingL3', .9)], 'arm', n=6, sides=7, tip=False, mirror=True)
for i, t in enumerate(TIPS):
    a, z = A(*W), A(*t); mid = (a + z) / 2 + A(*BOW[i]); m.pipe([a, mid, z + unit(z - mid) * .9], lambda s: .46 * (1 - .8 * s) + .03, ['Main', 'Red', 'Horn'], 'WingL3', 'arm', n=7, sides=6, border=(.45, .88), mirror=True)
for q, u_, bn in (([W, (6.8, -1.9, 21.4), (8.4, -2.6, 24.0)], .5, 'WingL3'), ([(5.2, 2.2, 12.7), (5.6, 3.8, 12.9), (5.5, 4.9, 14.6)], .4, 'WingL2')): m.lock(q, u_, u_ * .8, (0, 1, 0), ['Dark', 'Horn'], bn, 'arm', n=4, sides=5, w0=1, peak=.01, border=[.3])
for a, z, bn, k in ((S, E, 'WingL1', 1.15), (E, W, 'WingL2', 1.0)):    # щитки по переднему краю крыла, угли в стыках
    a, z = A(*a), A(*z)
    for i in range(5):
        s = i / 5; d = unit(z - a); p = a * (1 - s) + z * s + (A(0, -.5, .6) if bn == 'WingL1' else A(-.7, -.3, 0)) * math.sin(math.pi * s); o_ = unit(A(.2, -1, .25)); m.lock([p - d * .3 + o_ * .35, p + d * .7 + o_ * .75, p + d * 1.8 + o_ * .55], .56 * k, .2, tuple(o_), ['Deep' if i % 2 else 'Stone', 'Red'], bn, 'arm', n=4, w0=.8, border=[.66])
m.lean = .5
shots(m, face=(A(*HEAD) + A(0, -1.2, 0), 4.0))
