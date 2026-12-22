"""Призмовый рак-богомол. Силуэт: грудь поднята столбиком, глаза-шары на стеблях, два сложенных кулака перед грудью, хвостовой веер стоит за спиной как павлиний хвост, усы двумя длинными дугами.
Поза: боксёр в стойке: корпус изогнут буквой S, кулаки поджаты, голова чуть опущена, взгляд исподлобья. Три черты: веер с глазками, ударные кулаки, глаза с поперечной полосой.
Палитра: панцирь по сегментам от зелёного через синий к пурпуру, оранжевые ноги и кулаки, кремовый низ, светится мята в глазах и на веере."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from kit_b import *
TP = [(0, -2.45, 4.75), (0, -2.0, 3.75), (0, -1.0, 2.85), (0, .5, 2.45), (0, 2.1, 2.5), (0, 3.35, 3.2), (0, 3.95, 4.55)]
tt = Track(TP, [(0, .8, .6), (0, .6, .8), (0, .3, 1), (0, 0, 1), (0, -.2, 1), (0, -.7, .7), (0, -1, .2)]); kt = tt.k; at = lambda s: tuple(tt.at(s))
SP = ['Body', 'Spine1', 'Spine2', 'Spine3', 'Spine4']; KN = [.3, .5, .66, .82, .95]
B = {'Body': (None, at(.42), at(.26)), 'Chest': ('Body', at(.26), at(.06)), 'Head': ('Chest', (0, -2.4, 4.8), (0, -4.6, 4.8)),
 'Spine1': ('Body', at(.42), at(.58)), 'Spine2': ('Spine1', at(.58), at(.74)), 'Spine3': ('Spine2', at(.74), at(.9)), 'Spine4': ('Spine3', at(.9), at(1)), 'TailL': ('Spine4', (.3, 4.1, 4.4), (2.2, 4.6, 6.2)),
 'EyeL': ('Head', (.42, -3.2, 5.3), (1.0, -3.4, 6.2)), 'EarL': ('Head', (.8, -3.5, 4.7), (2.4, -4.6, 4.9)), 'WhiskL1': ('Head', (.45, -3.8, 4.55), (2.25, -4.8, 5.5)), 'WhiskL2': ('WhiskL1', (2.25, -4.8, 5.5), (3.7, -4.2, 8.5)),
 'ClawL1': ('Chest', (.75, -1.95, 3.7), (1.75, -2.25, 2.4)), 'ClawL2': ('ClawL1', (1.75, -2.25, 2.4), (1.1, -4.2, 3.1))}
LEG = {'A': (-.9, -2.25, 2.7), 'B': (-.2, .15, 2.55), 'C': (.5, 2.75, 2.45)}      # корень y, стопа y, высота корня
for k, (y, f, z) in LEG.items(): kn = (2.2, y + (f - y) * .42, 3.15); B[f'Leg{k}L1'] = ('Body', (.7, y, z), kn); B[f'Leg{k}L2'] = (f'Leg{k}L1', kn, (3.05, f, 0))
m = Model('prism_mantis', dict(Green='#27b86a', Teal='#13a3a8', Blue='#2a63de', Violet='#6b3fd4', Pink='#e0489f', Red='#ee3f36', Main='#ff8a2a', Gold='#ffd23e', Cream='#fff0d6', Belly='#f7b98a', Dark='#1b1838', Lav='#b9a2ff', Glow='#5affc8', GlowEye='#ffe95a'), B, gait='scuttle')
wt = lambda s: {'Chest': 1.0} if s < .16 else hat(['Chest'] + SP, [.16, .3] + KN[1:])(s)
rt = lambda s: float(np.interp(s, [0, .1, .24, .45, .62, .8, .92, 1], [.72, .86, .84, .9, 1.1, 1.06, .86, .7]))

# ---------- тело и панцирь из колец ----------
tube(m, tt, lambda s: rt(s) * .82, np.linspace(0, .99, 13), 10, lambda i, j: 'Cream' if j in (4, 5, 6) else 'Belly', wt, 'belly', lambda a: 1 - .12 * (math.cos(a) < 0), tip=False)
SEG = [(.02, .13), (.13, .235), (.235, .335), (.335, .43), (.43, .54), (.54, .65), (.65, .76), (.76, .865), (.865, .97)]; COL = ['Green', 'Green', 'Teal', 'Teal', 'Blue', 'Blue', 'Violet', 'Violet', 'Pink']
def ring(s0, s1, c1, c2, trim, wide, n=9, lift=.0, end=122):
    """Кольцо панциря: передний край нырнул под соседа, задний отогнут наружу, кант другого цвета, на боку острый угол."""
    R = []; L = (s1 - s0) * tt.len; A_ = [math.radians(-end + 2 * end * j / (n - 1)) for j in range(n)]
    for f, k in ((-.12, .9), (.3, 1.04 + lift), (.92, 1.15 + lift), (1.12, 1.17 + lift), (1.1, 1.0)):
        c, d, x, u = tt.fr(min(1, max(0, s0 + (s1 - s0) * f))); R.append([c + (u * math.cos(a) * (1 + .1 * (abs(a) < .1)) + x * math.sin(a) * wide) * rt(s0 + (s1 - s0) * f) * k + d * L * .22 * (abs(a) > 1.7) * (f > .5) for a in A_])
    V = [p for r in R for p in r]; F, C = [], []
    for i in range(4):
        for j in range(n - 1): F.append((i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j)); C.append(trim if i >= 2 else (c2 if j in (n // 2 - 1, n // 2) and i == 1 else c1))
    F.append(tuple(j for j in range(n))[::-1]); C.append(c1); solid(m, V, F, lambda i: C[i], wt((s0 + s1) / 2), 'shell')
for i, (a, b_) in enumerate(SEG): ring(a, b_, COL[i], ['Teal', 'Teal', 'Blue', 'Blue', 'Violet', 'Violet', 'Pink', 'Pink', 'Violet'][i], 'Gold', 1.1 if i < 4 else 1.2, lift=.0 if i else -.03)
for i, (a, b_) in enumerate(SEG):      # гребень кристаллов по спине и бокам колец, растёт к хвосту
    s = a + (b_ - a) * .72; c, d, x, u = tt.fr(s); r = rt(s) * 1.12; k_ = .55 + .55 * math.sin(math.pi * (i + 1) / 10)
    gem(m, c + u * r * 1.05, unit(u + d * .75), .95 * k_, .24 * k_, ['Violet', 'Lav', 'Glow', 'Cream'], wt(s), 'prism', 5, .5)
for i, s in enumerate((.5, .6, .7, .8)):      # плавательные ножки под брюшком: двойные лопасти с бахромой
    c, d, x, u = tt.fr(s); p = A(.62, c[1], c[2]) - u * rt(s) * .62
    for q, (l, w_, c1) in enumerate(((1.15, .34, 'Red'), (.9, .26, 'Main'))): m.lock([p + A(.1 * q, 0, .1), p + A(.45, .1 + .2 * q, -.5), p + A(.4 + .1 * q, .45 + .2 * q, -l)], w_, .09, (1, 0, .2), [c1, 'Gold'], wt(s), 'fins', n=4, border=[.62], zig=.08)

# ---------- хвостовой веер: павлиний, с глазками ----------
E = tt.at(.97); UT = unit(A(0, .28, 1)); FN = A(0, -1, .28)
def blade(o, g, n, l, w_, cols, bone, group='fan', eye=.6, mir=True, curl=(0, .5, 0), both=True):
    """Весло из граней: o корень, g куда растёт, n лицо, curl отгиб конца. Кант по краю и светящийся глазок с двух сторон. Веер, усиковые лопасти."""
    g = unit(A(*g)); n = unit(A(*n) - g * (A(*n) @ g)); q = np.cross(g, n); o = A(*o); cl = A(*curl); V, F, C = [], [], []
    for s, k in ((0, .3), (.3, .72), (.58, 1.0), (.8, .84), (.94, .46), (1.0, .14)):
        c = o + g * l * s + cl * s * s; h = .3 + .7 * k; V += [c - q * w_ * k, c - q * w_ * k * .45 + n * .1 * h, c + n * .15 * h, c + q * w_ * k * .45 + n * .1 * h, c + q * w_ * k, c - n * .12 * h]
    for i in range(5):
        for j in range(6): F.append((i * 6 + j, i * 6 + (j + 1) % 6, i * 6 + 6 + (j + 1) % 6, i * 6 + 6 + j)); C.append(cols[2] if i >= 3 else (cols[1] if i == 2 or j in (0, 3, 4, 5) and i else cols[0]))
    F += [tuple(range(6))[::-1], tuple(range(30, 36))]; C += [cols[0], cols[2]]; solid(m, V, F, lambda i: C[i], bone, group, mir)
    if eye:
        c = o + g * l * eye + cl * eye * eye
        for r, dp, col in ((.64, .2, 'Dark'), (.46, .26, 'Glow'), (.2, .31, 'Dark')):
            for sg in ((1, -1) if both and r > .3 else (1,)): m.badge(col, [[(r * w_ * math.cos(a), r * w_ * 1.25 * math.sin(a)) for a in (math.pi * j / 3 for j in range(6))]], c + n * sg * (dp - .07), tuple(n * sg), up=tuple(g), thick=.06, bone=bone, group=group, mirror=mir)
ball(m, E + A(0, .12, .02), (.72, .5, .55), 'Violet', 'Spine4', 'fan', 7, 4)
for ang, l, w_, cl, y, e in ((0, 3.5, .8, ('Violet', 'Pink', 'Gold'), -.12, .62), (37, 3.65, .95, ('Blue', 'Violet', 'Main'), .02, .62), (74, 3.3, .95, ('Teal', 'Blue', 'Main'), .14, .62), (108, 2.3, .62, ('Green', 'Teal', 'Gold'), .24, 0)):
    t = math.radians(ang); g = unit(A(math.sin(t), 0, 0) + UT * math.cos(t)); blade(E + A(0, y, .1) + g * .2, g, FN, l, w_, cl, 'TailL' if ang else 'Spine4', eye=e, mir=ang > 0)
for a, l in ((19, 2.0), (54, 2.1), (89, 1.7)): t = math.radians(a); g = unit(A(math.sin(t), 0, 0) + UT * math.cos(t)); p = E + A(0, .3, .1); m.lock([p, p + g * l * .5 + A(0, .02, 0), p + g * l + A(0, .22, 0)], .2, .1, tuple(FN), ['Pink', 'Lav'], 'TailL', 'fan', n=4, border=[.6])

# ---------- голова: щит карапакса, под ним жвалы ----------
m.head([(-1.0, [(0, .56), (.62, .46), (1.02, .02), (1.06, -.52), (.66, -.96), (0, -1.0)]), (-.2, [(0, .8), (.68, .64), (1.12, .1), (1.12, -.5), (.7, -.98), (0, -1.0)]), (.45, [(0, .74), (.56, .6), (.98, .12), (.98, -.44), (.6, -.84), (0, -.86)]), (.95, [(0, .46), (.42, .36), (.72, .02), (.7, -.4), (.42, -.7), (0, -.74)]), (1.2, [(0, .2), (.24, .12), (.42, -.08), (.42, -.38), (.26, -.56), (0, -.6)])], 'Green')
m.decal('Teal', (0, 0, .3), (0, 0, 1), [(-.32, -1.2), (-.1, 1.8), (.1, 1.8), (.32, -1.2)], 'head', up=(0, -1, 0), both=False); m.decal('Dark', (0, -1, -.3), (0, -1, -.25), [(-.62, -.5), (-.74, .06), (0, .26), (.74, .06), (.62, -.5)], 'head', both=False)
hx = lambda r, k=1.0: [(r * k * math.cos(a), r * math.sin(a)) for a in (math.pi * (j + .5) / 3 for j in range(6))]
for y, z, r in ((.42, .0, .2), (-.12, .22, .17), (.02, -.4, .18), (.56, -.42, .13)): m.decal('Gold', (1, y, z), (1, 0, .3), hx(r * 1.5), 'head', only=('Green',)); m.decal('Dark', (1, y, z), (1, 0, .3), hx(r), 'head', only=('Gold',))      # леопардовые пятна карапакса
m.paint('Green', [(A(0, .74, 0), (0, -1, 0))], 'head', only=('Gold', 'Dark'))
tile(m, (0, -.3, .62), (0, -1, -.42), (0, -.42, 1), .56, .06, 1.3, .16, 'Main', 'Head', 'mask', top='Gold')      # рострум: щиток между глаз клином вниз
m.lock([(1.0, .75, -.75), (1.22, .1, -.85), (1.05, -.6, -.62), (.75, -.9, -.45)], .15, .12, (1, 0, .2), ['Teal'], 'Head', 'mask', n=3, w0=.7)      # кант щита снизу
for x_, y_, l, w_, c in ((.17, -1.16, .82, .15, 'Red'), (.47, -1.0, .95, .17, 'Main'), (.74, -.72, .8, .15, 'Red')): m.lock([(x_, y_, -.38), (x_ * 1.25 + .04, y_ - .4, -.55), (x_ * .75, y_ - .22, -.4 - l)], w_, .13, (0, -1, .2), [c, 'Cream'], 'Head', 'mask', n=4, sides=5, border=[.6])      # жвалы и ногочелюсти
seg(m, (.4, -.55, .4), (.74, -.82, .92), .27, .3, (0, -1, 0), ['Main', 'Red', 'Main', 'Gold'], 'EyeL', 'stalk', 7, 1.0, 1.0, ends=(1.1, 1.0))
EC = A(.86, -.95, 1.32); ball(m, EC, (.5, .52, .72), 'GlowEye', 'EyeL', 'eye', 9, 5, (0, 20, 0))      # глаз-бочонок: задняя скорлупа, веко исподлобья, поперечная полоса, зрачок
ax = A(math.sin(math.radians(20)), 0, math.cos(math.radians(20))); m.paint('Violet', [(EC + A(0, .1, 0), (-.25, -1, 0))], 'eye'); m.paint('Main', [(EC + ax * .03, tuple(ax)), (EC - ax * .13, tuple(-ax))], 'eye', only=('GlowEye',))
m.decal('Dark', EC, (.22, -1, 0), [(-.15, -.05), (-.09, .24), (.09, .24), (.15, -.05), (.09, -.34), (-.09, -.34)], 'eye', both=False, only=('GlowEye', 'Main'), up=tuple(ax)); m.paint('Violet', [(EC + ax * .26, (.55, .1, -1))], 'eye')
twin(m, 'eye'); m.lock([(.3, -1.3, 1.36), (.75, -1.5, 1.72), (1.35, -1.15, 1.98)], .16, .14, (0, -.5, 1), ['Pink', 'Gold'], 'EyeL', 'brow', n=4, border=[.7])      # бровь-козырёк
blade((.85, -.75, -.2), (1, -.95, .1), (-.3, -.5, 1), 1.75, .52, ('Red', 'Pink', 'Gold'), 'EarL', 'scale', eye=0, curl=(.1, -.2, .45))      # усиковые лопасти
m.place(('head', 'mask', 'stalk', 'eye', 'brow', 'scale'), (0, -2.75, 4.85), (10, 0, 0), 1.0)
band = lambda n, a, b_: [(a, b_)[i % 2] for i in range(n)]
m.pipe([(.45, -3.8, 4.55), (2.1, -5.1, 4.1), (3.1, -5.3, 6.6), (3.7, -4.2, 8.5)], lambda s: .12 - .06 * s, band(10, 'Red', 'Gold'), [('WhiskL1', 0), ('WhiskL2', .45)], 'whisk', n=10, sides=4, border=[i / 10 for i in range(1, 10)], mirror=True)      # усы дугой

# ---------- ударные лапки: сложены как у боксёра ----------
S0, S1, S2 = A(.7, -1.75, 3.6), A(1.75, -2.2, 2.4), A(1.12, -4.05, 3.05)
seg(m, S0, S1, .4, .5, (1, -.4, .3), ['Teal', 'Green', 'Green', 'Teal'], 'ClawL1', 'claw', 7, 1.25, .9)
ball(m, S1, .47, 'Teal', 'ClawL2', 'claw', 7, 4, (0, 0, 0), True); seg(m, S1, S2, .46, .5, (0, -.3, 1), ['Teal', 'Green', 'Main', 'Gold'], 'ClawL2', 'claw', 7, 1.2, 1.0)
o_ = unit(A(1, -.2, -.05)); mp = (S0 + S1) / 2 + A(.42, -.1, .22)
for r_, dp, c_ in ((.3, .0, 'Dark'), (.2, .05, 'Glow'), (.09, .1, 'Dark')): m.badge(c_, [hx(r_)], mp + unit(A(.8, -.35, .5)) * dp, (.8, -.35, .5), thick=.1, bone='ClawL1', group='claw', mirror=True)      # сигнальное пятно на плече
f_ = unit(S2 - S1); rz = -math.degrees(math.atan2(-f_[0], -f_[1])) ; FC = S2 + f_ * .38
ball(m, FC, (.7, .86, .82), 'Red', 'ClawL2', 'fist', 8, 5, (-14, 0, 18)); m.paint('Gold', [(FC - f_ * .34, tuple(f_))], 'fist')
for x_, z_, k_ in ((-.02, -.1, .24), (.42, .02, .15), (-.4, -.02, .15), (.2, -.5, .14), (-.26, -.48, .12)): m.decal('Cream', FC + f_ * .3 + A(0, 0, z_), tuple(f_), [(p + x_, q) for p, q in hx(k_)], 'fist', both=False)      # крапины, как на шляпке мухомора
twin(m, 'fist')
m.lock([FC + A(.1, .3, .62), FC + A(.12, -.5, .95), FC + A(.0, -1.05, .5)], .24, .16, (1, 0, 0), ['Main', 'Gold'], 'ClawL2', 'claw', n=4, border=[.6])      # сложенный палец поверх кулака
for k, (y, f, z) in LEG.items():      # ходильные ноги: бедро вверх, голень вниз
    kn = (2.2, y + (f - y) * .42, 3.15); ft = (3.05, f, 0); fw = f - y
    seg(m, (.55, y, z - .1), kn, .3, .26, (0, .2, 1), ['Main', 'Main', 'Main', 'Red'], f'Leg{k}L1', 'leg', 5, 1.2, .9); ball(m, kn, .29, 'Blue', f'Leg{k}L2', 'leg', 6, 3, mirror=True)
    seg(m, kn, (2.98, y + fw * .86, .8), .27, .17, (1, 0, .2), ['Main', 'Main', 'Main', 'Red'], f'Leg{k}L2', 'leg', 5, 1.25, .9, mid=(2.95, y + fw * .7, 2.3)); m.lock([(2.98, y + fw * .85, .95), (3.0, y + fw * .92, .45), ft], .18, .17, (0, 1, 0), ['Gold'], f'Leg{k}L2', 'leg', n=3, sides=5, w0=.9, peak=.1)
    m.lock([A(*kn) + A(-.1, 0, .1), A(*kn) + A(.1, 0, .4), A(*kn) + A(.45, 0, .7)], .12, .12, (0, 1, 0), ['Lav'], f'Leg{k}L2', 'leg', n=2)
fit(m, 7.4)
for t in m.t: t[3] = 'body' if t[3] in ('shell', 'belly') else t[3]      # панцирь и брюшко входят в размер тела (export.py, core)
if __name__ == '__main__': shots(m, face=(A(0, -3.3, 4.6), 2.7))
