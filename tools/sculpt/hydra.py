"""Ядовитая гидра. Силуэт: трезубец из трёх голов с раскрытыми капюшонами над тяжёлым телом, сзади веером три хвоста.
Поза: стоит как хозяйка болота, глубокая грудь вперёд, талия поджата, задние ноги пружиной; средняя голова выше всех, боковые смотрят наружу.
Три главные черты: капюшоны-воротники с глазами-знаками, шеи S-дугой с жёлтыми горловыми щитками, на спине грибница и светящаяся слизь.
Палитра: изумруд, тёмная хвоя, лимонное горло, лиловые капюшоны, кислотное свечение."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
NA = [(0, -1.5, 8.2), (0, -6.6, 9.3), (0, 1.9, 12.3), (0, -2.9, 14.4)]; HA, RA, KA = (0, -3.3, 14.8), (12, 0, 0), 1.5          # средняя шея и голова
NB = [(1.5, -1.8, 7.9), (5.0, -4.6, 6.7), (5.6, -.9, 9.7), (5.7, -3.9, 11.2)]; HB, RB, KB = (5.85, -4.35, 11.5), (10, 0, 27), 1.24     # боковые
TA = [(0, 4.6, 7.0), (0, 8.0, 6.6), (0, 12.6, .2), (0, 15.6, 6.0), (0, 11.6, 11.0)]; TB = [(.9, 4.5, 6.6), (2.6, 7.8, 6.4), (5.2, 12.4, 1.0), (9.6, 13.4, 2.6), (9.8, 10.0, 8.8)]
at = lambda P, s: tuple(_bez([A(*p) for p in P], s))
B = {'Body': (None, (0, 3.6, 6.7), (0, .8, 6.9)), 'Chest': ('Body', (0, .8, 6.9), (0, -1.6, 7.5)),
 'NeckA': ('Chest', NA[0], at(NA, .5)), 'NeckA2': ('NeckA', at(NA, .5), NA[3]), 'HeadA': ('NeckA2', at(NA, .96), (0, -6, 14.5)), 'JawA': ('HeadA', (0, -3.7, 14.2), (0, -6, 13.3)),
 'NeckBL': ('Chest', NB[0], at(NB, .5)), 'NeckBL2': ('NeckBL', at(NB, .5), NB[3]), 'HeadBL': ('NeckBL2', at(NB, .96), (6.9, -6.6, 11.1)), 'JawBL': ('HeadBL', (6.0, -4.6, 11.1), (7.0, -6.6, 10.4)),
 'LegFL1': ('Chest', (2.0, -1.4, 6.7), (2.75, -.35, 4.5)), 'LegFL2': ('LegFL1', (2.75, -.35, 4.5), (2.6, -1.6, 1.8)), 'LegFL3': ('LegFL2', (2.6, -1.6, 1.8), (2.6, -2.7, .3)),
 'LegBL1': ('Body', (1.6, 4.0, 6.5), (2.65, 1.9, 4.6)), 'LegBL2': ('LegBL1', (2.65, 1.9, 4.6), (2.4, 5.0, 2.6)), 'LegBL3': ('LegBL2', (2.4, 5.0, 2.6), (2.45, 3.7, .3)),
 'TailA': ('Body', TA[0], at(TA, .4)), 'TailA2': ('TailA', at(TA, .4), at(TA, .72)), 'TailA3': ('TailA2', at(TA, .72), TA[3]),
 'TailBL': ('Body', TB[0], at(TB, .4)), 'TailBL2': ('TailBL', at(TB, .4), at(TB, .72)), 'TailBL3': ('TailBL2', at(TB, .72), TB[3])}
m = Model('toxic_hydra', dict(Main='#208a6c', Deep='#13574b', Dark='#1b1636', Scale='#3cc08c', Belly='#eef09a', Hood='#5a2a9c', Hood2='#8d3fd0', Edge='#e25ce0', Horn='#f6ecc8', Mouth='#7a1f56', Cap='#c22a78', Cap2='#f0569a', Slime='#86e23c', Stem='#f3dcc4', Glow='#a4ff38', GlowEye='#ffcf2e'), B, gait='walk')

# ---------- тело: бочка груди с горбом плеч, мощные бёдра, лапы-столбы ----------
b = Body()
b.ball('Chest', (0, -.9, 6.8), (2.4, 2.35, 2.6), (14, 0, 0), k=.7).ball('Chest', (0, -2.3, 7.0), (1.7, 1.3, 1.95), k=.6).ball('Chest', (0, .1, 8.0), (1.6, 1.9, 1.3), k=.7).ball('Body', (0, 1.9, 7.0), (1.5, 2.6, 1.5), k=.8).ball('Body', (0, 4.0, 6.7), (1.75, 1.7, 1.75), k=.6)      # глубокая грудь, поджарая талия
def neck(bn, P, r):
    T = np.linspace(0, 1, 9)
    for i in range(8): b.limb(bn[0] if T[i] < .5 else bn[1], at(P, T[i]), at(P, T[i + 1]), r(T[i]), r(T[i + 1]), .5 if i < 2 else .28)
neck(('NeckA', 'NeckA2'), NA, lambda s: 1.65 - 1.35 * s + .7 * s * s); neck(('NeckBL', 'NeckBL2'), NB, lambda s: 1.45 - 1.15 * s + .6 * s * s)
RTA, RTB = lambda s: 1.62 * (1 - s) ** .8 + .2 - .1 * s, lambda s: 1.34 * (1 - s) ** .8 + .18 - .09 * s      # толщина хвостов
for bn, P, r in (('TailA', TA, RTA), ('TailBL', TB, RTB)):      # корни хвостов вплавлены в круп, дальше гранёная труба
    T = np.linspace(0, .42, 5)
    for i in range(4): b.limb(bn, at(P, T[i]), at(P, T[i + 1]), r(T[i]) - .16 * (i > 1), r(T[i + 1]) - .16 * (i > 0) - .3 * (i == 3), .6 if i < 2 else .25)
b.ball('LegFL1', (1.95, -1.35, 6.4), (1.2, 1.5, 1.9), (18, 0, 0), k=.4).limb('LegFL1', (2.35, -1.0, 5.6), (2.78, -.35, 4.5), 1.1, .84, .25).limb('LegFL2', (2.78, -.35, 4.4), (2.6, -1.5, 1.7), .86, .56, .2).ball('LegFL2', (2.95, -.75, 3.7), (.62, .8, 1.1), (-24, 0, 0), k=.2).limb('LegFL2', (2.78, -.3, 4.4), (2.8, .3, 4.6), .5, .3, .15).ball('LegFL3', (2.6, -1.85, .7), (.98, 1.0, .78), k=.35)
b.ball('LegBL1', (1.75, 3.6, 5.8), (1.3, 2.0, 2.2), (-34, 0, 0), k=.4).limb('LegBL1', (2.2, 2.9, 5.4), (2.68, 1.95, 4.5), 1.25, .86, .25).limb('LegBL2', (2.68, 2.0, 4.5), (2.4, 4.8, 2.6), .86, .5, .2).ball('LegBL2', (2.55, 3.1, 3.9), (.7, 1.1, .75), (-35, 0, 0), k=.2).limb('LegBL2', (2.4, 4.7, 2.65), (2.4, 5.35, 2.9), .48, .26, .12).limb('LegBL3', (2.4, 4.8, 2.55), (2.45, 4.0, .75), .5, .62, .18).ball('LegBL3', (2.45, 3.6, .64), (.92, 1.0, .72), k=.35)
b.slab((0, 0, .02), (0, 0, -1), .04)
V, F = b.mesh((0, -6.4, -.2), (7.4, 12.6, 15.3), .14, 1650); m.body(V, F, b.weights(V, .3), 'Main')
m.under('Deep', [(-5, 2.3), (-2.2, 2.0), (-1.5, 3.2), (-.9, 2.1), (.6, 2.5)], (1, 5)); m.under('Deep', [(1.5, 2.2), (3.6, 1.9), (4.3, 3.3), (4.9, 2.3), (6.0, 2.7)], (1, 5))
def hit(o, d, far=6, inn=.06):
    """Точка поверхности тела на луче изнутри наружу."""
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 160); h = b.field(o + d * T[:, None]); j = np.argmax(h > 0) if (h > 0).any() else 0; return o + d * (T[j] - inn)

# ---------- голова около нуля: широкие ядовитые щёки, низкий лоб с рогатыми бровями, вздёрнутый нос, раскрытая пасть ----------
m.head([(-1.05, [(0, .55), (.45, .45), (.7, .1), (.66, -.3), (.4, -.6), (0, -.66)]),
        (-.45, [(0, .86), (.6, .74), (1.12, .22), (1.3, -.26), (.8, -.62), (0, -.68)]),
        (.2, [(0, .88), (.55, .8), (1.0, .32), (1.2, -.2), (.86, -.52), (0, -.56)]),
        (.72, [(0, .58), (.4, .55), (.72, .18), (.88, -.14), (.7, -.4), (0, -.44)]),
        (1.2, [(0, .26), (.3, .24), (.52, .04), (.64, -.14), (.56, -.36), (0, -.4)]),
        (1.75, [(0, .24), (.3, .2), (.47, .02), (.55, -.14), (.48, -.36), (0, -.42)]),
        (2.15, [(0, .3), (.28, .26), (.42, .04), (.46, -.16), (.36, -.42), (0, -.5)]),
        (2.4, [(0, .02), (.17, .0), (.24, -.12), (.25, -.24), (.17, -.4), (0, -.52)])], 'Main', 'HeadA', 'h')
RJ = rotm(24, 0, 0); J = lambda x, f, z: RJ @ A(x, -f - .1, z + .1) + A(0, .1, -.5)      # нижняя челюсть раскрыта
m.loft([[J(x, f, z) for x, z in h] for f, h in ((-.3, [(.95, .02), (.66, -.4), (-.66, -.4), (-.95, .02)]), (.55, [(.78, .0), (.56, -.42), (-.56, -.42), (-.78, .0)]), (1.3, [(.55, .0), (.4, -.36), (-.4, -.36), (-.55, .0)]), (1.85, [(.42, .08), (.28, -.28), (-.28, -.28), (-.42, .08)]), (2.1, [(.2, .1), (.13, -.12), (-.13, -.12), (-.2, .1)]))], ['Scale'], [{'JawA': 1.0}] * 5, 'j', mirror=False)
m.loft([[J(x, f, z) for x, z in h] for f, h in ((-.2, [(.84, .0), (.8, .05), (-.8, .05), (-.84, .0)]), (.55, [(.68, .0), (.64, .05), (-.64, .05), (-.68, .0)]), (1.3, [(.46, .0), (.42, .06), (-.42, .06), (-.46, .0)]), (1.85, [(.32, .08), (.28, .13), (-.28, .13), (-.32, .08)]))], ['Mouth'], [{'JawA': 1.0}] * 4, 'j', mirror=False)
m.loft([[A(x, -f, z) for x, z in h] for f, h in ((-.2, [(.7, -.56), (.6, -.7), (-.6, -.7), (-.7, -.56)]), (.6, [(.62, -.4), (.55, -.5), (-.55, -.5), (-.62, -.4)]), (1.9, [(.36, -.36), (.3, -.5), (-.3, -.5), (-.36, -.36)]))], ['Mouth'], [{'HeadA': 1.0}] * 3, 'j', mirror=False)      # нёбо
m.loft([[J(x, f, z) for x, z in h] for f, h in ((.1, [(.34, .02), (0, .16), (-.34, .02)]), (1.2, [(.26, .1), (0, .3), (-.26, .1)]), (1.7, [(.2, .3), (0, .42), (-.2, .3)]))], ['Edge'], [{'JawA': 1.0}] * 3, 'j', mirror=False)      # язык
for s_ in (0,): m.lock([J(.1, 1.6, .34), J(.2, 2.2, .5), J(.42, 2.7, .34)], .12, .07, tuple(RJ @ A(0, 0, 1)), ['Edge'], 'JawA', 'j', n=3, w0=.9, peak=.1)
EYE = ((.8, -.72, .22), (.72, -.66, .3))
m.decal('Dark', *EYE, [(-.58, -.34), (-.42, .0), (.5, .5), (.62, .22), (.2, -.2), (-.2, -.34)], 'h')
m.decal('GlowEye', *EYE, [(-.3, -.16), (-.26, .04), (.34, .36), (.42, .16), (.12, -.12)], 'h')
m.decal('Dark', *EYE, [(.05, -.14), (.02, .06), (.08, .24), (.12, .02)], 'h')
m.lock([(.2, -1.25, .3), (.72, -.95, .62), (1.25, -.1, 1.0), (1.3, .7, 1.75)], .24, .2, (.5, -.45, .75), ['Deep', 'Horn'], 'HeadA', 'b', n=6, w0=.5, peak=.35, border=[.6])      # бровь переходит в рог
m.decal('Dark', (.3, -2.2, .1), (.6, -1, .5), [(-.12, -.08), (-.02, .1), (.14, .1), (.06, -.08)], 'h')
for x, f, z, l, k in ((.3, 2.12, -.36, .95, .13), (.44, 1.72, -.32, .36, .09), (.52, 1.36, -.3, .3, .085), (.6, 1.0, -.34, .34, .09)): m.lock([(x, -f, z), (x + .05, -f - .08, z - l * .5), (x, -f + .2 * l, z - l)], k, k, (0, 1, 0), ['Horn'], 'HeadA', 't', n=2, w0=1, peak=.01)
for x, f, l, k in ((.3, 1.78, .6, .1), (.44, 1.35, .28, .08), (.56, .95, .26, .08)): p = J(x, f, .0); m.lock([p, p + RJ @ A(.04, -.05, l * .5), p + RJ @ A(0, .08, l)], k, k, (0, 1, 0), ['Horn'], 'JawA', 'j', n=2, w0=1, peak=.01)
m.lock([(0, -1.72, .0), (0, -2.25, .65), (0, -1.7, 1.35)], .2, .15, (0, -1, .4), ['Deep', 'Horn'], 'HeadA', 'b', n=4, sides=5, w0=1, peak=.01, border=[.28], mirror=False)      # рог на носу
for y, z, l in ((-1.15, .42, .5), (-.65, .72, .62)): m.lock([(0, y, z), (0, y + .1, z + l * .6), (0, y + .6 * l, z + l)], .1, .17, (1, 0, 0), ['Scale'], 'HeadA', 'b', n=2, w0=1, peak=.01, mirror=False)
for p, w, c in (([(1.02, -.45, .0), (1.5, -.2, .02), (1.95, .3, .12)], .2, 'Scale'), ([(.98, -.45, -.34), (1.5, -.25, -.5), (1.9, .2, -.78)], .24, 'Scale')): m.lock(p, w, .15, (.75, -.6, .1), [c, 'Horn'], 'HeadA', 'b', n=4, w0=.85, peak=.2, border=[.5], zig=.0)      # щёки
for x, f, l in ((.0, 1.55, .7), (.3, .8, .55)): p = J(x, f, -.34); m.lock([p, p + A(0, -.05, -l * .5), p + A(0, .3 * l, -l)], .12, .12, (0, 1, 0), ['Horn'], 'JawA', 'j', n=2, w0=1, peak=.01, mirror=x > 0)      # подбородок
m.lock([J(.36, 1.6, .0), J(.42, 1.7, -.5), J(.4, 1.62, -1.35)], .09, .09, (0, 1, 0), ['Glow'], 'JawA', 'j', n=4, w0=.5, peak=.8)      # капля яда
# капюшон: веер из шести лучей с каждой стороны
RT = (.3, .55, -.1); TI = []
for i, (a, r, y) in enumerate(((14, 2.0, 1.5), (40, 2.75, 1.45), (68, 3.15, 1.3), (96, 3.1, 1.25), (124, 2.6, 1.3), (152, 1.9, 1.35))): t = math.radians(a); TI.append((r * math.sin(t), y, .1 + r * math.cos(t)))
BW = (0, -.5, 0)
for i in range(5): m.web(RT, TI[i], TI[i + 1], {'HeadA': 1.0}, {'HeadA': 1.0}, {'HeadA': 1.0}, ['Hood', 'Hood2', 'Edge'], scallop=.2, sag=.16, nu=3, nv=2, bow_a=BW, bow_b=BW, group='w', face=(0, -1, 0))
for i, t in enumerate(TI): p, q = A(*RT), A(*t); m.lock([p, (p + q) / 2 + A(*BW) * 1.0 + A(0, -.05, 0), q + unit(q - p) * .38], .13, .15, (0, 1, 0), ['Scale', 'Horn'], 'HeadA', 'w', n=4, sides=4, prof=lambda s: 1.1 - .8 * s, border=[.86])
for i in (1, 2, 3):      # глаза-знаки на капюшоне
    c = A(*RT) + ((A(*TI[i]) + A(*TI[i + 1])) / 2 - A(*RT)) * .7 + A(0, -.4, 0); r = unit(A(c[0], 0, c[2]))
    x = np.cross(r, A(0, -1, -.12))
    for c_, k, dy in (('Dark', .44, .02), ('Glow', .27, -.05)): q = c + A(0, dy, 0); m.loft([[q + r * k * 1.3 + A(0, .06, 0), q + x * k * .7 + A(0, .06, 0), q - r * k * 1.3 + A(0, .06, 0), q - x * k * .7 + A(0, .06, 0)], [q + A(0, -.09, 0)]], [c_], [{'HeadA': 1.0}] * 2, 'w')
GR = ('h', 'j', 'b', 't', 'w', 'w1', 'w-1')
# корона средней головы
CR = [(0, [(0, .1, .8), (0, .9, 1.5), (0, 2.0, 2.6)], .24), (1, [(.45, .1, .75), (.8, .9, 1.4), (1.05, 2.1, 2.2)], .22)]
for mi, p, w in CR: m.lock(p, w, w, (1, 0, 0), ['Deep', 'Horn'], 'HeadA', 'crown', n=4, sides=5, w0=1, peak=.05, border=[.4], mirror=mi > 0)

def clone(groups, at, rot, k, ren):
    """Копия головы на боковую шею и её зеркало."""
    R = rotm(*rot)
    for c, P, w, g in [t for t in m.t if t[3] in groups]:
        Q = (P * k) @ R.T + A(*at); W = [{ren(b_): x for b_, x in d.items()} for d in w]
        m.t.append([c, Q, W, g + '_s']); m.t.append([c, (Q * A(-1, 1, 1))[[0, 2, 1]], [{side(b_, True): x for b_, x in W[i].items()} for i in (0, 2, 1)], g + '_s'])
# боковым мелкие верхние зубы не нужны
for t in m.t:
    if t[3] == 't' and abs(t[1][:, 1].mean() + 2.1) > .22: t[3] = 'tt'
clone(GR, HB, RB, KB, lambda n: n[:-1] + 'BL'); m.place(GR + ('crown', 'tt'), HA, RA, KA)

# ---------- горло и грудь: широкие щитки внахлёст ----------
def scutes(P, S, w, front, bone, mir, l=1.0, col='Belly'):
    for i, s in enumerate(S):
        c, d = A(*at(P, s)), -unit(A(*at(P, s + .02)) - A(*at(P, s - .02))); f = A(*(front(s) if callable(front) else front)); o = unit(f - d * (f @ d)); p = hit(c, o, 3, .1)
        L = l * (1.25 - .5 * s); W = w(s); m.lock([p - d * L * .5 - o * .12, p + o * .16 + d * L * .1, p + d * L * .8 + o * .02], W, .24, tuple(o), [col], bone(s), 'scute', n=3, sides=5, w0=.8, peak=.35, mirror=mir)
FB = lambda s: (.35 + .1 * s, -1, -1.1 * (1 - s))      # куда смотрит горло боковой шеи
scutes(NA, np.linspace(.93, .12, 9), lambda s: .6 + .55 * (1 - s), (0, -1, -.15), lambda s: 'NeckA2' if s > .5 else 'NeckA', False, 1.15)
scutes(NB, np.linspace(.93, .1, 8), lambda s: .5 + .5 * (1 - s), FB, lambda s: 'NeckBL2' if s > .5 else 'NeckBL', True, 1.0)
for i, a in enumerate((-22, 2, 26, 50, 72)):      # грудь и начало живота
    t = math.radians(a); p = hit((0, -1.2, 7.0), (0, -math.cos(t), -math.sin(t)), 5, .1); d = A(0, math.sin(t), -math.cos(t)); o = A(0, -math.cos(t), -math.sin(t))
    m.lock([p - d * .75 - o * .1, p + o * .22, p + d * 1.05], 1.5 - .12 * abs(i - 1), .3, tuple(o), ['Belly'], 'Chest', 'scute', n=3, sides=6, w0=.8, peak=.35, mirror=False)

# ---------- гребень: шипы по хребту шей, спины и хвостов ----------
def spines(P, S, back, bone, l, mir, w=.42):
    for s in S:
        c, d = A(*at(P, s)), unit(A(*at(P, s + .02)) - A(*at(P, s - .02))); f = A(*(back(s) if callable(back) else back)); o = unit(f - d * (f @ d)); p = hit(c, o, 3, .25) if P in (NA, NB) else c + o * ((RTA if P is TA else RTB)(s) - .12); L = l(s); q = -d if P in (NA, NB) else d
        m.lock([p - q * .15, p + o * L * .6 - q * L * .05, p + o * L * 1.0 + q * L * .55], w * L * .85, .13 * L, tuple(np.cross(o, d)), ['Hood2', 'Edge'], bone(s), 'spine', n=3, w0=.9, peak=.1, border=[.62], mirror=mir)
spines(NA, np.linspace(.82, .1, 5), (0, 1, .2), lambda s: 'NeckA2' if s > .5 else 'NeckA', lambda s: 1.75 - .5 * s, False)
spines(NB, np.linspace(.8, .3, 4), lambda s: tuple(-A(*FB(s))), lambda s: 'NeckBL2' if s > .5 else 'NeckBL', lambda s: 1.45 - .4 * s, True)
spines(TA, np.linspace(.2, .78, 6), (0, -.2, 1), lambda s: 'TailA' if s < .4 else 'TailA2' if s < .72 else 'TailA3', lambda s: 1.7 - 1.0 * s, False)
spines(TB, np.linspace(.26, .8, 5), (-.3, -.4, 1), lambda s: 'TailBL' if s < .4 else 'TailBL2' if s < .72 else 'TailBL3', lambda s: 1.4 - .8 * s, True)

# ---------- чешуя: воротники крупных пластин у основания шей, на плечах и бёдрах ----------
def scale(p, o, d, l, w, col, bone, mir=True): m.lock([p - d * l * .25 - o * .08, p + o * .2 * l + d * l * .3, p + d * l + o * .04 * l], w, w * .34, tuple(o), [col], bone, 'scale', n=2 if w < .7 else 3, w0=.8, peak=.3, mirror=mir)
def collar(P, S, front, bone, n, mir, l, w, cols, gap=58):
    for i, s in enumerate(S):
        c, d = A(*at(P, s)), -unit(A(*at(P, s + .02)) - A(*at(P, s - .02))); f = A(*(front(s) if callable(front) else front)); f = unit(f - d * (f @ d)); x = np.cross(d, f)
        for q in range(n):
            a = math.radians(gap + (360 - 2 * gap) * (q + (.5 if i % 2 else 0)) / (n - 1))
            if a > math.radians(360 - gap) + .01 or (not mir and a > math.pi + .01): continue
            o = f * math.cos(a) + x * math.sin(a); o = o if mir or o[0] > -1e-6 else o * A(-1, 1, 1); on = abs(o[0]) < .01 and not mir; scale(hit(c, o, 4, .05), o, d, l, w, cols[i % len(cols)], bone(s), mir or not on)
collar(NA, (.62, .42, .22), (0, -1, -.15), lambda s: 'NeckA2' if s > .5 else 'NeckA', 7, False, 1.7, .68, ('Deep', 'Scale', 'Deep'))
collar(NB, (.62, .4), FB, lambda s: 'NeckBL2' if s > .5 else 'NeckBL', 6, True, 1.45, .56, ('Deep', 'Scale'))
for bn, c, L in (('LegFL1', (1.5, -1.3, 6.6), ((-38, 34, 1.7, 'Deep'), (0, 40, 1.9, 'Deep'), (38, 32, 1.7, 'Deep'), (-20, 2, 1.7, 'Scale'), (18, 2, 1.7, 'Scale'))), ('LegBL1', (1.3, 3.6, 6.1), ((-45, 38, 1.7, 'Deep'), (-10, 46, 1.9, 'Deep'), (28, 40, 1.7, 'Deep')))):
    for az, el, l, col in L:
        a, e = math.radians(az), math.radians(el); o = A(math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)); scale(hit(c, o, 4, .05), o, unit(A(.25, .25 * math.sin(a), -1) - o * (A(.25, .25 * math.sin(a), -1) @ o)), l, .72, col, bn)
# веера на хвостах повторяют капюшоны
m.pipe(TA, RTA, ['Main', 'Deep', 'Main', 'Deep', 'Scale'], [('TailA', 0), ('TailA2', .4), ('TailA3', .72)], 'tail', n=13, sides=8, border=(.38, .52, .66, .8), zig=.2, tip=True)
m.pipe(TB, RTB, ['Main', 'Deep', 'Main', 'Deep', 'Scale'], [('TailBL', 0), ('TailBL2', .4), ('TailBL3', .72)], 'tail', n=12, sides=7, border=(.38, .52, .66, .8), zig=.18, tip=True, mirror=True)
def fan_tail(P, bone, k, mir, side_):
    e, d = A(*at(P, .93)), unit(A(*at(P, 1)) - A(*at(P, .9))); x = unit(A(*side_) - d * (A(*side_) @ d)); W = {bone: 1.0}; n = np.cross(d, x); Q = []
    for a, r in ((-72, 1.5), (-38, 2.3), (0, 2.9), (38, 2.3), (72, 1.5)): t = math.radians(a); Q.append(e + (d * math.cos(t) + x * math.sin(t)) * r * k)
    for i in range(4): m.web(tuple(e - d * .25), tuple(Q[i]), tuple(Q[i + 1]), W, W, W, ['Hood', 'Hood2', 'Edge'], scallop=.2, sag=.1, nu=3, nv=2, group='tf', mirror=mir, face=tuple(n))
    for q in Q: m.lock([e - d * .3, (e + q) / 2, q + unit(q - e) * .35 * k], .13 * k, .16 * k, tuple(n), ['Scale', 'Horn'], bone, 'tf', n=4, prof=lambda s: 1.2 - .85 * s, border=[.84], mirror=mir)
fan_tail(TA, 'TailA3', 1.3, False, (0, 1, .2)); fan_tail(TB, 'TailBL3', 1.05, True, (.6, .7, .3))

# ---------- грибница на спине ----------
def shroom(o, d, r, h, bone, mirror=True, cap='Cap', spot='Glow', sides=7):
    sides = 7 if r > .9 else 6
    """Гриб: ножка, пластинки снизу, гранёная шляпка с пятнами."""
    o, d = A(*o), unit(A(*d)); x = unit(np.cross(d, A(0, 1, .13))); u = np.cross(d, x); W = {bone: 1.0} if isinstance(bone, str) else bone
    R = lambda k, z, ph=0: [o + d * z + (x * math.cos(2 * math.pi * (j + ph) / sides) + u * math.sin(2 * math.pi * (j + ph) / sides)) * k for j in range(sides)]
    m.loft([R(r * .36, -.35), R(r * .22, h * .6), R(r * .26, h)], ['Stem'], [W] * 3, 'shroom', mirror=mirror)
    m.loft([R(r * .3, h - .04), R(r, h - r * .12), R(r * .96, h + r * .16), R(r * .62, h + r * .56), [o + d * (h + r * .74)]], ['Stem', cap, cap, 'Cap2'], [W] * 5, 'shroom', mirror=mirror)
    for a, e, k in ((20, .5, .27), (100, .66, .21), (190, .45, .26), (275, .56, .23))[:4 if r > .9 else 3]:
        t = math.radians(a); q = x * math.cos(t) + u * math.sin(t); n_ = unit(q * .75 + d * .8); c = o + q * r * (1.1 - .75 * e) + d * (h + r * .72 * e); y_ = np.cross(n_, x); y_ = unit(y_); x_ = np.cross(y_, n_)
        m.loft([[c - n_ * .1 + (x_ * math.cos(2 * math.pi * j / 5) + y_ * math.sin(2 * math.pi * j / 5)) * r * k for j in range(5)], [c + n_ * .09 * r ** .5]], [spot], [W] * 2, 'shroom', mirror=mirror)
for x, y, dr, r, h, bn in ((0, 1.35, (0, .25, 1), 1.55, 1.9, 'Body'), (0, 3.7, (0, .55, 1), 1.0, 1.1, 'Body'), (1.35, .4, (.6, -.1, 1), .95, 1.0, 'Chest'), (1.4, 2.6, (.75, .3, 1), 1.05, .8, 'Body'), (1.75, 4.4, (1, .6, .7), .6, .6, 'Body'), (2.1, 1.4, (1, .1, .6), .55, .5, 'Body')):
    p = hit((0, y, 6.9), (dr[0] * .9, dr[1] * .3, 1), 6, .1) if x else hit((0, y, 6.9), (0, 0, 1), 6, .1); shroom(p, dr, r, h, bn, x > 0)

# ---------- слизь: стекает со спины по бокам ----------
g = Body()
def drip(y, dy, a1, r, bn):
    """Струя: от хребта вниз по боку до угла a1 от вертикали, на конце капля."""
    pr = None; N = 7
    for i in range(N + 1):
        a = math.radians(a1 * i / N); p = hit((0, y + dy * i / N, 6.9), (math.sin(a), 0, math.cos(a)), 6, .02); k = r * (1 - .35 * math.sin(math.pi * min(1, i / N * 1.1)) + (.3 if i == N else 0))
        if pr is not None: g.limb(bn, pr[0], p, pr[1], k, .3)
        pr = (p, k)
DR = ((.45, -.1, 66, .3, 'Chest'), (1.25, .0, 112, .34, 'Body'), (2.1, .15, 84, .29, 'Body'), (3.1, .5, 48, .32, 'Body'))
for q in DR: drip(*q)
g.chain('Body', [(0, y, hit((0, y, 7), (0, 0, 1))[2] - .1) for y in (.2, 1.8, 3.9)], [.34, .5, .34], .3)
V, F = g.mesh((0, -2, 3), (5, 6, 11), .1, 400); m.body(V, F, b.weights(V, .3), 'Slime', 'slime')
for y, dy, a1, r, bn in DR:      # светящиеся капли на концах струй
    a = math.radians(a1); p = hit((0, y + dy, 6.9), (math.sin(a), 0, math.cos(a)), 6, -.1); m.lock([p + A(0, 0, .45), p + A(.12, 0, 0), p - A(-.05, 0, .62)], r * 1.05, r * .95, (0, 1, 0), ['Glow'], bn, 'slime', n=3, sides=5, w0=.12, peak=.62)

# ---------- лапы, знаки на теле ----------
m.paw('LegFL3', (2.6, -1.5), 2.4, 1.75, 1.2, 'Deep', 'Horn', toes=3, spread=24); m.paw('LegBL3', (2.45, 3.9), 2.2, 1.75, 1.1, 'Deep', 'Horn', toes=3, spread=24)
DROP = [(0, .95), (.24, .42), (.2, .16), (0, .06), (-.2, .16), (-.24, .42)]
for a in (0, 120, 240):      # трилистник яда на бедре
    c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); m.decal('Glow', (3.2, 3.2, 5.3), (1, .0, .1), [(x * c - y * s_, x * s_ + y * c) for x, y in DROP], depth=2.4)
for x, y, z, o, l in ((.55, 4.3, 8.2, (.2, .25, 1), 1.7), (1.4, 4.9, 7.8, (.6, .3, 1), 1.6), (0, 5.4, 7.8, (0, .3, 1), 1.7), (.9, 6.0, 7.4, (.3, .4, 1), 1.6), (2.0, 5.7, 7.0, (.8, .2, .8), 1.5)):
    o = unit(A(*o)); scale(hit(A(x, y, z) - o * 1.6, o, 4, .05), o, unit(A(.3 * (x > 0), 1, -.35)), l, .74, 'Deep' if x < 1 else 'Scale', 'Body', x > 0)
SC = .88      # общий рост под редкость
for t in m.t: t[1] = t[1] * SC
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, u_ * SC, v_ * SC)
if __name__ == '__main__': shots(m, face=(A(0, -4.5, 14.8) * SC, 3.9))
