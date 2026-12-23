"""Рябина с левого плеча Большого Бо (bo.py): отдельная модель, чтобы дерево качалось позже плеча и своими костями.
Вылеплена в единицах и координатах Бо: в игре ставится на его кость Chest без поправок, рост берёт у него же (src/client/Bo.luau).
Силуэт: ствол вырос из сугроба и загнулся наружу, развилка на три ветки, на каждом конце розетка из трёх листьев лицом наружу и гроздь под ней. С любой из четырёх сторон видно три грозди.
Кости: Trunk1, Trunk2, BranchA1-A2 (наружу), BranchB1-B2 (вверх, на B2 садится снегирь), Back (назад), BunchA, BunchB, BunchC (грозди)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from bo_parts import *
R0, R1, FORK, A1, A2, B1, B2, BK = (5.1, 3.0, 16.7), (5.5, 3.3, 18.4), (6.5, 3.8, 19.7), (8.8, 3.3, 20.9), (11.7, 2.9, 21.8), (7.1, 4.5, 21.3), (6.9, 4.3, 23.0), (7.9, 6.7, 21.1)
low = lambda p, d=1.3: (p[0], p[1], p[2] - d)
m = Model('bo_rowan', dict(Bark='#4a3236', BarkL='#6d4b45', Leaf='#e2702a', LeafR='#b93a26', LeafY='#f0a63a', Berry='#c9202f', BerryL='#e8453f', Snow='#e8ecf6'), {
 'Trunk1': (None, R0, R1), 'Trunk2': ('Trunk1', R1, FORK), 'BranchA1': ('Trunk2', FORK, A1), 'BranchA2': ('BranchA1', A1, A2), 'BranchB1': ('Trunk2', FORK, B1), 'BranchB2': ('BranchB1', B1, B2), 'Back': ('Trunk2', FORK, BK),
 'BunchA': ('BranchA2', A2, low(A2)), 'BunchB': ('BranchB2', B2, low(B2)), 'BunchC': ('Back', BK, low(BK))}, gait=None)
rnd = np.random.default_rng(3)
def wood(P, r0, r1, bones, n=5, sides=6, tip=False): m.pipe(spline(P), lambda s: r0 + (r1 - r0) * s, ['Bark'], bones, 'tree', n=n, sides=sides, wave=.07, tip=tip)
wood([(4.7, 2.7, 15.9), R0, R1, FORK, (6.9, 3.9, 20.0)], .78, .46, [('Trunk1', 0), ('Trunk2', .55)], n=6, sides=7)
wood([low(FORK, .3), (7.5, 3.4, 20.5), A1, A2], .44, .16, [('Trunk2', 0), ('BranchA1', .12), ('BranchA2', .55)])
wood([low(FORK, .3), (6.9, 4.2, 20.6), B1, B2], .44, .16, [('Trunk2', 0), ('BranchB1', .12), ('BranchB2', .55)])
wood([low(FORK, .3), (7.0, 5.2, 20.4), BK], .42, .16, [('Trunk2', 0), ('Back', .15)])
for t in m.t:      # светлый бок коры: ствол читается на тёмном небе
    n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]))
    if n[1] < -.25 and n[2] > -.3: t[0] = 'BarkL'

def leaflet(p, d, n, L, w, color, bone):
    """Листок: гранёная лодочка из восьми треугольников, лицом к n."""
    d, n = unit(d), unit(n); x = unit(np.cross(d, n)); u = np.cross(x, d); k = p + d * L * .42; m.loft([[p], [k + x * w, k + u * .1 * L - d * .04 * L, k - x * w, k - u * .05 * L], [p + d * L - u * .06 * L]], [color], [{bone: 1.0}] * 3, 'leaf', mirror=False)
def leaf(p, d, n, L, bone):
    """Лист рябины: стебель, пара пар листков и верхний, все широкие, чтобы читались издали."""
    d = unit(d); n = unit(n - d * (n @ d)); x = np.cross(d, n); color = rnd.choice(['Leaf', 'Leaf', 'LeafR', 'LeafY']); at = lambda s: p + d * L * s - n * L * .16 * s * s
    for s, a, k in ((.24, 1, .4), (.24, -1, .4), (.52, 1, .42), (.52, -1, .42), (.62, 0, .46)): leaflet(at(s), d * (.5 if a else 1) + x * a * .86 - n * .14, n, L * k, L * k * .29, color, bone)
    m.loft([[p + x * .06, p + n * .06, p - x * .06], [at(.7)]], ['LeafR'], [{bone: 1.0}] * 2, 'leaf', mirror=False)
def bunch(p, out, n, bone, r=.3):
    """Гроздь: ягода у стебля, под ней кольцо и конец. Ягоды мельче, чем просится: крупные делают из великана куклу."""
    c = p + out * .35 - A(0, 0, .95); m.loft([[p + A(math.cos(a), math.sin(a), 0) * .07 for a in (0, 2.1, 4.2)], [c]], ['Bark'], [{bone: 1.0}] * 2, 'tree', mirror=False); f = rnd.uniform(0, 6)
    for q in [A(0, 0, .1)] + [A(math.cos(f + i * 2 * math.pi / (n - 3)) * .52, math.sin(f + i * 2 * math.pi / (n - 3)) * .52, -.28 + rnd.uniform(-.1, .1)) for i in range(n - 3)] + [A(.2 * math.cos(f), .2 * math.sin(f), -.66), A(-.24 * math.cos(f), -.24 * math.sin(f), -.76)]: ball(m, c + q, r * rnd.uniform(.94, 1.06), 'BerryL' if rnd.random() < .3 else 'Berry', bone, 'berry', mirror=False, n=6, rows=(.75, 1.57, 2.4))
def tip(p, out, bone, hang, angles=(-68, 2, 66), L=2.9, n=6):
    """Конец ветки: розетка листьев в плоскости, которая смотрит наружу и на 28° вверх, и гроздь."""
    p, out = A(*p), unit(A(*out)); N = unit(out * math.cos(math.radians(28)) + A(0, 0, 1) * math.sin(math.radians(28))); s = unit(np.cross(A(0, 0, 1), N)); v = np.cross(N, s)
    for a in angles: a = math.radians(a + rnd.uniform(-9, 9)); leaf(p + N * .05, v * math.cos(a) + s * math.sin(a), N, L * rnd.uniform(.9, 1.08), bone)
    if n: bunch(p, out, n, hang)
def twig(a, b, bone): m.loft([[A(*a) + q for q in (A(.16, 0, 0), A(-.08, .14, 0), A(-.08, -.14, 0))], [A(*b)]], ['Bark'], [{bone: 1.0}] * 2, 'tree', mirror=False)
tip(A2, (1, -.1, 0), 'BranchA2', 'BunchA', n=7)
twig((9.2, 3.2, 21.1), (9.7, 1.9, 21.6), 'BranchA2'); tip((9.7, 1.9, 21.6), (.35, -1, 0), 'BranchA2', 'BunchA')
twig((9.6, 3.2, 21.2), (10.2, 4.7, 21.4), 'BranchA2'); tip((10.2, 4.7, 21.4), (.7, .8, 0), 'BranchA2', 'BunchA', angles=(-60, 50))
tip(B2, (.3, -1, 0), 'BranchB2', 'BunchB', angles=(-66, 0, 66), L=2.3, n=7)
twig((7.0, 4.4, 21.9), (8.4, 4.2, 23.0), 'BranchB2'); tip((8.4, 4.2, 23.0), (1, -.2, 0), 'BranchB2', 'BunchB', angles=(-60, 45), L=2.4)
twig((7.0, 4.4, 21.6), (5.7, 5.2, 22.3), 'BranchB1'); tip((5.7, 5.2, 22.3), (-.7, .8, 0), 'BranchB1', 'BunchB', angles=(-45, 60), L=2.4)
tip(BK, (.3, 1, 0), 'Back', 'BunchC', n=7)
twig((7.4, 5.9, 20.8), (6.0, 6.9, 20.7), 'Back'); tip((6.0, 6.9, 20.7), (-.5, 1, 0), 'Back', 'BunchC', angles=(-20, 70))
twig((7.5, 6.0, 20.9), (9.4, 6.6, 21.6), 'Back'); tip((9.4, 6.6, 21.6), (.9, .6, 0), 'Back', 'BunchC', angles=(-50, 45))
# снег: бугор у корня и полоски на ветках
drop = Body(); drop.ball('Trunk1', (5.0, 3.1, 16.5), (1.7, 1.7, 1.15)); drift(m, drop, (5.0, 3.1, 16.5), (.05, .1, 1), (84, 84, 100, 84), (), .1, 'Trunk1', n=10, rows=2, rough=.6, mirror=False)
for a, b, w, bone in (((7.3, 3.5, 20.75), (8.5, 3.3, 21.2), .34, 'BranchA1'), ((9.0, 3.25, 21.32), (10.3, 3.1, 21.78), .27, 'BranchA2'), ((6.95, 5.1, 20.7), (7.6, 6.1, 21.18), .3, 'Back'), ((5.9, 3.45, 19.3), (6.7, 3.85, 20.2), .38, 'Trunk2')):
    a, b = A(*a), A(*b); d = unit(b - a); x = unit(np.cross(d, A(0, 0, 1))); u = np.cross(x, d); m.loft([[a + d * .1]] + [[a + (b - a) * s + x * w * k, a + (b - a) * s + u * w * k * h, a + (b - a) * s - x * w * k] for s, k, h in ((.25, .9, .8), (.65, 1.0, .95))] + [[b]], ['Snow'], [{bone: 1.0}] * 4, 'snow', mirror=False)
shots(m)
