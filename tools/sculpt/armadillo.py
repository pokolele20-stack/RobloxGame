"""Грибной плащеносец (розовый броненосец). Силуэт: панцирь-горб с отвесной кормой, грибная роща на спине, спереди огромные когти-лопаты.
Поза: вот-вот начнёт рыть: грудь ниже крупа, одна дуга от носа до кормы, когти впереди.
Главная черта: розовый панцирь-плащ с семейкой светящихся грибов.
Палитра: розовый и малиновый панцирь, белоснежный пух, бирюзовые шляпки, салатный свет, кремовые когти."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -2.75, 3.75); PITCH = 16; KH = 1.12
hw = lambda *P: tuple(rotm(PITCH) @ (A(*P) * KH) + A(*HEAD))
B = {'Body': (None, (0, .6, 3.4), (0, -1.0, 3.4)), 'Chest': ('Body', (0, -1.0, 3.4), (0, -2.6, 3.5)), 'Head': ('Chest', (0, -2.5, 3.7), hw(0, -2.8, 0)), 'Jaw': ('Head', hw(0, -.3, -.4), hw(0, -2.3, -.35)), 'EarL': ('Head', hw(.7, .1, .6), hw(1.5, .5, 1.5)),
 'LegFL1': ('Chest', (1.15, -1.6, 3.2), (1.6, -1.0, 2.1)), 'LegFL2': ('LegFL1', (1.6, -1.0, 2.1), (1.65, -1.9, .95)), 'LegFL3': ('LegFL2', (1.65, -1.9, .95), (1.7, -3.2, .2)),
 'LegBL1': ('Body', (1.0, 1.9, 3.2), (1.5, 1.0, 1.95)), 'LegBL2': ('LegBL1', (1.5, 1.0, 1.95), (1.45, 2.3, 1.05)), 'LegBL3': ('LegBL2', (1.45, 2.3, 1.05), (1.5, 1.4, .1)), 'Tail1': ('Body', (0, 3.1, 2.3), (0, 4.4, 1.5)), 'Tail2': ('Tail1', (0, 4.4, 1.5), (0, 5.7, 2.2))}
m = Model('shroom_armadillo', dict(Pink='#f58aa6', PinkL='#ffc0c9', PinkD='#c94672', Edge='#8f2a58', Fuzz='#fff8f2', Fuzz2='#e6cfe6', Skin='#f0a596', Claw='#fff0cf', ClawD='#c98f5a', Dark='#24101f', Eye='#ffd23c', Cap='#17a7a8', Cap2='#5fe3cf', Stem='#f6e7cf', Moss='#7fb84a', Glow='#d6ff6b'), B, gait='trot')

# ---------- тело: поджарый живот, бедро и плечо отдельными буграми ----------
b = Body(); b.ball('Chest', (0, -1.45, 3.35), (1.25, 1.45, 1.15), (-8, 0, 0)).ball('Body', (0, .5, 3.6), (1.1, 1.7, .95)).ball('Body', (0, 1.9, 3.45), (1.15, 1.15, 1.2))
b.limb('LegFL1', (1.1, -1.7, 3.1), (1.62, -1.0, 2.05), .72, .46, .3).ball('LegBL1', (1.12, 1.75, 2.85), (.68, .95, 1.1), (30, 0, 0), k=.3).limb('LegBL1', (1.3, 1.4, 2.5), (1.5, .95, 1.95), .6, .42, .25)
V, F = b.mesh((0, -3.4, 1.2), (2.6, 3.4, 5.0), .09, 440); m.body(V, F, b.weights(V), 'Skin')
# голени, предплечья, стопы
m.lock([(1.62, -.75, 2.45), (1.78, -1.0, 1.6), (1.66, -2.2, .7)], .52, .54, (1, 0, 0), ['Skin', 'PinkD'], 'LegFL2', 'leg', n=5, sides=7, border=[.72], zig=.08, prof=lambda s: .62 + .42 * math.sin(math.pi * min(1, s * 1.5)) if s < .67 else .62 if s < .99 else 0)
m.lock([(1.5, .7, 2.3), (1.58, 1.0, 1.5), (1.46, 2.65, 1.0)], .42, .48, (1, 0, 0), ['Fuzz', 'Skin'], 'LegBL2', 'leg', n=5, sides=6, border=[.4], zig=.1, prof=lambda s: .7 + .35 * math.sin(math.pi * min(1, s * 1.6)) if s < .62 else .7 - .55 * (s - .62) if s < .99 else 0)
m.lock([(1.45, 2.8, 1.2), (1.46, 2.45, .75), (1.5, 1.75, .2)], .27, .27, (1, 0, 0), ['Skin', 'PinkD'], 'LegBL3', 'leg', n=4, sides=6, border=[.5], prof=lambda s: .55 + .45 * min(1, s * 4) if s < .99 else 0)
m.paw('LegBL3', (1.5, 2.0), .95, 1.05, .55, 'PinkD', 'Claw', toes=3, claw_l=1.2)
# передняя кисть: ладонь-лопата и четыре огромных когтя
m.lock([(1.66, -1.75, 1.0), (1.69, -2.3, .85), (1.71, -3.05, .5)], .8, .42, (0, -.35, 1), ['PinkD'], 'LegFL3', 'leg', n=4, sides=7, w0=.6, peak=.55)
for i, (x, l, k, dx) in enumerate(((1.18, 1.35, .2, -.32), (1.52, 2.0, .27, -.1), (1.9, 1.9, .27, .16), (2.24, 1.3, .2, .42))):
    p = A(x, -2.5 + .14 * abs(i - 1.5), .74); m.lock([p + A(0, .08, .0), p + A(dx * .5, -l * .5, .42), p + A(dx, -l, .0), p + A(dx * 1.1, -l * 1.12, -.66)], k, k * .8, (0, 0, 1), ['ClawD', 'Claw'], 'LegFL3', 'claws', n=4, sides=5, w0=1, peak=.05, border=[.25], zig=.05)

# ---------- панцирь: пояса внахлёст, задний край каждого зубчатый и приподнят ----------
def arch(E, k, a1, na=10, ridge=.05):
    """Дуга щитков на поперечнике E = (y, z, наклон назад, полуширина, высота)."""
    y, z, t, w, h = E; t = math.radians(t); u = A(0, math.sin(t), math.cos(t)); d = A(0, math.cos(t), -math.sin(t)); out = []
    for j in range(na + 1): a = math.radians(-a1 + 2 * a1 * j / na); r = k * (1 + (ridge if j % 2 else -ridge * .4)); out.append((A(0, y, z) + A(1, 0, 0) * w * r * math.sin(a) + u * h * r * math.cos(a), d))
    return out
def mix(a, c, t): return tuple(x * (1 - t) + y * t for x, y in zip(a, c))
def band(E0, E1, W, group, a1, par=0, na=10, over=.18, tooth=.12):
    """Пояс: тёмный передний край, два тона щитков, светлая зубчатая кромка внахлёст, торец вниз."""
    R = [[p for p, _ in arch(E0, .97, a1, na)], [p for p, _ in arch(mix(E0, E1, .62), 1.03, a1, na)], [p + d * (over + (tooth if j % 2 else -.03)) for j, (p, d) in enumerate(arch(E1, 1.08, a1, na))], [p + d * over * .4 for p, d in arch(E1, .9, a1, na)]]
    C = A(0, *mix(E0, E1, .5)[:2])
    for i in range(3):
        for j in range(na):
            q = [R[i][j], R[i][j + 1], R[i + 1][j + 1], R[i + 1][j]]
            for t in ((0, 1, 2), (0, 2, 3)) if (j < na / 2) else ((0, 1, 3), (1, 2, 3)):
                P = np.array([q[k] for k in t]); n = np.cross(P[1] - P[0], P[2] - P[0]); f = P.mean(0) - C if i < 2 else arch(E1, 1, a1, na)[0][1]; k = abs(j + .5 - na / 2) / (na / 2) * a1 + (9 if par % 2 else -5) + (7 if i == 1 else 0) ; m.t.append(['Edge' if i == 2 else ('Edge' if i == 0 else 'PinkD') if k < 30 else ('PinkD' if i == 0 else 'Pink') if k < 78 else 'Pink' if i == 0 else 'PinkL', P if n @ f > 0 else P[[0, 2, 1]], [W] * 3, group])
ED = [(-2.75, 3.55, -26, 1.15, 1.05), (-2.05, 3.55, -15, 1.5, 1.4), (-1.35, 3.6, -7, 1.75, 1.65), (-.6, 3.6, -1, 1.92, 1.82), (.15, 3.6, 4, 2.0, 1.95), (.9, 3.6, 10, 2.02, 2.05), (1.6, 3.55, 19, 1.98, 2.08), (2.2, 3.45, 33, 1.9, 1.98), (2.65, 3.25, 52, 1.8, 1.8), (2.85, 3.0, 76, 1.68, 1.6)]
for i in range(9): band(ED[i], ED[i + 1], {'Chest': 1.0} if i < 2 else {'Chest': .5, 'Body': .5} if i == 2 else {'Body': 1.0}, 'shell', 104, i)
# отвесная корма: розетка щитков кругами
CC, UU, DD = A(0, 3.0, 2.95), unit(A(0, .18, 1)), unit(A(0, 1, -.18))
rg = lambda r, h, n, ph=0: [CC + (A(1, 0, 0) * math.sin(2 * math.pi * (j + ph) / n) * 1.04 + UU * math.cos(2 * math.pi * (j + ph) / n) * (1 if abs((j + ph) / n - .5) > .25 else .86)) * r * (1.05 if j % 2 else .95) + DD * h for j in range(n)]
for r0, r1, h, c in ((1.66, 1.2, .1, 'PinkL'), (1.26, .76, .3, 'Pink'), (.82, .3, .5, 'PinkD')): m.loft([rg(r0, h - .3, 14), rg(r0, h, 14), rg(r1, h + .16, 14)], ['Edge', c], [{'Body': 1.0}] * 3, 'rump', mirror=False)

# ---------- пух: юбка из-под панциря, манишка, штаны ----------
def skirt(e, a, l, w, c, out=.28):
    i = min(int(e), len(ED) - 2); E = mix(ED[i], ED[i + 1], e - i); t = math.radians(E[2]); ar = math.radians(a); p = A(0, E[0], E[1]) + A(E[3] * .93 * math.sin(ar), 0, 0) + A(0, math.sin(t), math.cos(t)) * E[4] * math.cos(ar) * .93; bn = 'Chest' if e < 2.5 else 'Body'
    m.lock([p + A(-.1, -.05, .25), p + A(out, .08, -l * .45), p + A(out * .35, .32, -l)], w, w * .34, (1, 0, .3), [c], bn, 'fur', n=3, w0=.75)
for e, l, o in ((.9, 1.0, .55), (1.45, 1.25, .75), (2.05, 1.15, .7)): skirt(e, 96, l, .44, 'Fuzz', o)      # наплечье поверх руки
for q in range(2, 9): skirt(.7 + q * .95, 98, 1.0 + .35 * math.sin(q * 1.9) ** 2 + (.2 if q in (3, 4) else 0), .42, 'Fuzz' if q % 3 else 'Fuzz2', .34)
for q in range(2, 8): skirt(1.15 + q * .95, 106, 1.35, .4, 'Fuzz2' if q % 3 else 'Fuzz', .12)
for x, y, z, l in ((0, -2.65, 3.1, 1.3), (.5, -2.5, 3.1, 1.15), (.95, -2.2, 3.1, 1.0), (.25, -2.2, 2.6, 1.0)): m.lock([(x, y, z), (x * 1.2, y - .35, z - l * .5), (x * 1.1, y + .15, z - l)], .36, .15, (x * .6, -1, .1), ['Fuzz'], 'Chest', 'fur', n=3, w0=.8, mirror=x > 0)

# ---------- голова около нуля: клин с пятаком, лобный щит, раскосые глаза, уши-раковины ----------
m.head([(-.6, [(0, .75), (.6, .62), (.9, .05), (.65, -.55), (0, -.6)]), (.25, [(0, .82), (.66, .66), (1.0, .02), (.72, -.5), (0, -.55)]), (.95, [(0, .62), (.46, .5), (.74, .02), (.52, -.36), (0, -.4)]), (1.8, [(0, .34), (.22, .28), (.4, .02), (.28, -.22), (0, -.26)]), (2.6, [(0, .16), (.13, .11), (.24, -.05), (.15, -.2), (0, -.22)]), (3.05, [(0, .1), (.1, .06), (.18, -.08), (.11, -.2), (0, -.22)])], 'Skin', 'Head', 'head')
m.loft([[A(x, -f, z) for x, z in ((w, z0), (w * .8, z0 - h), (0, z0 - h * 1.25), (-w * .8, z0 - h), (-w, z0), (0, z0 + .05))] for f, w, z0, h in ((-.2, .66, -.45, .3), (.7, .56, -.4, .3), (1.7, .3, -.26, .2), (2.35, .14, -.2, .1))], ['PinkL'], [{'Jaw': 1.0}] * 4, 'head', mirror=False)
m.loft([[A(x * k, -f, z0 + z * k) for x, z in ((0, .15), (.14, .1), (.19, -.02), (.1, -.13), (0, -.1), (-.1, -.13), (-.19, -.02), (-.14, .1))] for f, k, z0 in ((2.85, .95, -.05), (3.0, 1.3, -.04), (3.22, 1.15, -.04), (3.34, .5, -.08))], ['PinkD'], [{'Head': 1.0}] * 4, 'head', mirror=False)      # мягкий кончик носа
m.decal('Dark', (.2, -3.12, -.02), (1, -.5, 0), [(-.1, -.06), (-.05, .06), (.08, .03), (.06, -.05)], 'head', depth=.3)
m.lock([(0, -.3, -.5), (0, -1.3, -.38), (0, -2.3, -.22)], .16, .07, (0, 0, 1), ['PinkD'], 'Jaw', 'head', n=3, mirror=False)      # язык
for f, z, k in ((1.95, .3, .34), (2.35, .2, .27)): m.rock([(-.5, -.45), (0, -.75), (.5, -.45), (.62, .3), (0, .6), (-.62, .3)], .22, (0, -f, z), (14, 0, 0), 'Head', 'hshell', ('Edge', 'PinkD', 'PinkD'), k=k, base=.4, mirror=False)      # щитки по носу
for q, (E0, E1) in enumerate((((-2.0, .12, -18, .36, .34), (-1.45, .1, -14, .6, .54)), ((-1.45, .1, -14, .6, .56), (-.8, .08, -10, .84, .74)), ((-.8, .08, -10, .84, .76), (-.05, .06, -4, 1.06, .92)), ((-.05, .06, -4, 1.06, .92), (.6, .08, 4, 1.18, 1.0)))): band(E0, E1, {'Head': 1.0}, 'hshell', (46, 58, 62, 80)[q], q, na=6, over=.12, tooth=.1)
EY, EV = (.78, -.92, .12), (.8, -.55, .22)
for c, q in (('Dark', [(-.4, -.2), (-.36, .06), (.26, .32), (.5, .24), (.3, -.12), (0, -.26)]), ('Eye', [(-.24, -.11), (-.2, .06), (.22, .22), (.32, .15), (.18, -.07), (0, -.16)]), ('Dark', [(-.01, -.14), (-.04, .04), (.05, .17), (.1, 0)])): m.decal(c, EY, EV, [(x * 1.1, y * 1.1) for x, y in q], 'head', depth=.9)
m.lock([(.26, -1.75, .34), (.62, -1.3, .5), (1.05, -.7, .56), (1.35, .0, .9)], .2, .13, (.5, -.3, .8), ['PinkD', 'Edge'], 'Head', 'hshell', n=4, sides=5, w0=.5, peak=.4, border=[.7])      # бровь-козырёк
m.lock([(.72, .25, .6), (1.25, .35, 1.2), (1.35, .75, 1.75)], .36, .12, (.6, -.8, .1), ['PinkD'], 'EarL', 'head', n=3, sides=5, w0=.6, peak=.45); m.lock([(.8, .12, .72), (1.24, .2, 1.18), (1.3, .56, 1.5)], .22, .08, (.6, -.8, .1), ['PinkL'], 'EarL', 'head', n=3, sides=4, w0=.6, peak=.45)
for x, y, z, l, dz in ((.85, -.35, -.2, 1.0, -.3), (.8, -.1, -.45, .95, -.75), (.92, -.1, .1, .9, .1)): m.lock([(x - .1, y, z), (x + .3, y + .3 * l, z + dz * .4), (x + .42, y + l, z + dz)], .3, .13, (1, -.2, .1), ['Fuzz'], 'Head', 'head', n=3, w0=.8)
m.place(('head', 'hshell'), HEAD, (PITCH, 0, 0), KH)
# хвост-лопатка в щитках
m.lock([(0, 2.9, 2.35), (0, 3.9, 1.5), (0, 4.8, 1.3), (0, 5.9, 2.3)], .44, .2, (0, .2, 1), ['PinkD', 'Pink', 'PinkD', 'Pink', 'PinkL'], [('Tail1', 0), ('Tail2', .5)], 'tail', n=9, sides=6, border=[.25, .42, .58, .76], zig=.08, prof=lambda s: .55 - .12 * math.sin(math.pi * s) + (.75 * math.sin(math.pi * (s - .5) / .5) ** .8 if s > .5 else 0) if s < .99 else 0, mirror=False)

# ---------- грибная семейка ----------
def shroom(o, d, r, h, bone, mirror=False, sides=7, nsp=4):
    """Гриб: гнутая ножка с юбочкой, светящиеся пластинки, двухцветная шляпка, светящиеся пятна."""
    o, d = A(*o), unit(A(*d)); x = unit(np.cross(d, A(0, 1, .13))); u = np.cross(d, x); W = {bone: 1.0}; top = o + d * h; bs = o + A(0, 0, -.25) - d * .1
    R = lambda c, k, z=0, ph=0, zz=0: [c + d * (z + zz * (1 if j % 2 else -1)) + (x * math.cos(2 * math.pi * (j + ph) / sides) + u * math.sin(2 * math.pi * (j + ph) / sides)) * k for j in range(sides)]
    m.loft([R(bs, r * .4), R(o + d * h * .45 + A(0, .06, 0), r * .24), R(top, r * .28)], ['Stem'], [W] * 3, 'shroom', mirror=mirror)
    m.loft([R(top, r * .3, -.04), R(top, r * .95, -r * .16)], ['Glow'], [W] * 2, 'shroom', mirror=mirror)
    m.loft([R(top, r * .93, -r * .14), R(top, r * 1.04, -r * .2, 0, r * .06), R(top, r, r * .14), R(top, r * .68, r * .55), [top + d * r * .82]], ['Cap', 'Cap', 'Cap', 'Cap2'], [W] * 5, 'shroom', mirror=mirror)
    for a, e, k in ((20, .5, .22), (110, .62, .17), (190, .42, .2), (280, .58, .19))[:nsp]:
        t = math.radians(a); q = x * math.cos(t) + u * math.sin(t); n_ = unit(q * .75 + d * .8); c = top + q * r * (1.16 - .75 * e) + d * r * .75 * e; y_ = unit(np.cross(n_, x)); x_ = np.cross(y_, n_); m.loft([[c - n_ * .08 + (x_ * math.cos(2 * math.pi * j / 5) + y_ * math.sin(2 * math.pi * j / 5)) * r * k for j in range(5)], [c + n_ * .1 * r ** .5]], ['Glow'], [W] * 2, 'shroom', mirror=mirror)
def back(e, a, k=1.0): i = min(int(e), len(ED) - 2); E = mix(ED[i], ED[i + 1], e - i); t, ar = math.radians(E[2]), math.radians(a); u = A(0, math.sin(t), math.cos(t)); n = unit(A(math.sin(ar), 0, 0) + u * math.cos(ar)); return A(0, E[0], E[1]) + (A(E[3] * math.sin(ar), 0, 0) + u * E[4] * math.cos(ar)) * k, n
for e, a, r, h, dv in ((5.0, -6, 1.15, 1.45, (0, .1, .5)), (3.7, 16, .78, .95, (.1, -.3, .6)), (6.4, 20, .8, .85, (.2, .3, .5)), (4.4, 46, .5, .6, (.2, 0, .5)), (6.0, -34, .62, .75, (-.1, .1, .6)), (3.6, -26, .46, .55, (0, -.2, .6)), (7.3, -8, .42, .5, (0, .1, .7))):
    p, n = back(e, a); shroom(p, n + A(*dv), r, h, 'Body', nsp=4 if r > .7 else 2, sides=7 if r > .6 else 6)
for e, a, l in ((4.5, -20, .55), (5.5, 12, .6), (4.3, 6, .5), (5.6, -22, .5), (5.0, 30, .5), (6.7, 4, .5)): p, n = back(e, a, 1.03); m.lock([p - n * .1 + A(0, -.3, 0), p + n * .22, p + n * .1 + A(0, l, 0)], .34, .16, tuple(n), ['Moss'], 'Body', 'moss', n=3, sides=5, w0=.6, mirror=False)      # мох у корней
SC = .75
for t in m.t: t[1] = t[1] * SC
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, u_ * SC, v_ * SC)
if __name__ == '__main__': shots(m, face=(A(0, -4.0, 3.6) * SC, 1.8))
