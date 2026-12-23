"""Что видно в пробоине яйца: живой глаз с веками и то, чем зверь выталкивает скорлупу изнутри. Красит их код (src/client/HatchEye.luau) под каждого зверя, поэтому цвета здесь условные.
Глаз: радиус 1, центр в нуле, смотрит в -Y. Лапы: ноль там, где они проходят сквозь скорлупу, наружу -Y, внутрь +Y. Узлы: Main шерсть или кожа, Claw когти, копыто, остриё."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('hatch', {'GlowMain': '#7296D4', 'GlowClaw': '#FFF1D2', 'GlowDark': '#171B36', 'GlowIris': '#FFE14A', 'GlowWhite': '#FFFFFF'}); K.look = 'kit_eggs'
M, L, D = 'GlowMain', 'GlowClaw', 'GlowDark'
F = (90, 0, 0)     # ось тела вращения смотрит вперёд
def dome(m, r0, r, bone, color, n=12, rows=3, rot=F, spin=0.0):
    """Купол радиуса r до края r0."""
    a = math.asin(r0 / r); m.lathe([(r * math.sin(a * (1 - i / rows)), r * math.cos(a * (1 - i / rows))) for i in range(rows + 1)], [color], rot=rot, sides=n, bone=bone, spin=spin)

@K.prop(nodes={k: (0, 0, 0) for k in ('Face', 'Ball', 'Iris', 'Pupil', 'Slit', 'Glint', 'LidU', 'LidD')})
def hatch_eye(m):
    """Глаз крупно: вокруг складки шкуры, тёмное яблоко, радужка, зрачок круглый или щелью, блик, два века."""
    n = 14; rnd = np.random.default_rng(4); R = [[A(r * w * math.cos(2 * math.pi * (j + .5 * (i % 2)) / n), y, r * w * math.sin(2 * math.pi * (j + .5 * (i % 2)) / n)) for j in range(n) for w in (1 + wob * rnd.uniform(-1, 1),)] for i, (r, y, wob) in enumerate(((.96, -.42, 0), (1.2, -.62, .03), (1.5, -.36, .07), (1.95, .1, .1), (2.5, .85, .1)))]
    for i in range(4):
        for j in range(n):
            k = (j + 1) % n; a, b, c, d = R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]
            for t in (((a, b, d), (b, c, d)) if i % 2 == 0 else ((a, b, c), (a, c, d))): q = np.array(t); q = q if np.cross(q[1] - q[0], q[2] - q[0])[1] < 0 else q[::-1]; m.t.append([M, q, [{'Face': 1.0}] * 3, 'face'])
    m.lathe([(1.0, -.3), (1.0, .0), (.9, .44), (.62, .78), (0, 1.0)], [D], rot=F, sides=14, bone='Ball')
    dome(m, .74, 1.025, 'Iris', 'GlowIris', 14, 3); dome(m, .36, 1.05, 'Pupil', D, 10, 2)
    S = [(0, .66), (.1, .4), (.155, 0), (.1, -.4), (0, -.66)]; f = lambda x, z: A(x, -math.sqrt(1.055 ** 2 - x * x - z * z), z)
    for (x, z), (u, v) in zip(S, S[1:]):
        for t in ([f(0, z), f(0, v), f(u, v)], [f(0, z), f(u, v), f(x, z)], [f(0, z), f(-u, v), f(0, v)], [f(0, z), f(-x, z), f(-u, v)]):
            q = np.array(t); c = np.cross(q[1] - q[0], q[2] - q[0])
            if np.linalg.norm(c) > 1e-6: m.t.append([D, q if c[1] < 0 else q[::-1], [{'Slit': 1.0}] * 3, 'slit'])
    for x, z, r in ((-.3, .32, .19), (.22, -.3, .09)):
        c = f(x, z); N = unit(c); u = unit(np.cross(N, A(0, 0, 1))); v = np.cross(u, N); P = [c + N * .03 + (u * math.cos(t) + v * math.sin(t)) * r for t in np.linspace(0, 2 * math.pi, 7)[:-1]]
        for i in range(1, 5): q = np.array([P[0], P[i], P[i + 1]]); m.t.append(['GlowWhite', q if np.cross(q[1] - q[0], q[2] - q[0]) @ N > 0 else q[::-1], [{'Glint': 1.0}] * 3, 'glint'])
    for bone, s in (('LidU', 1), ('LidD', -1)):     # веко: четверть купола, поворачивается вокруг оси X
        P = [[A(1.13 * math.cos(b) * math.sin(a), -1.13 * math.cos(b) * math.cos(a), s * 1.13 * math.sin(b)) for a in np.linspace(-1.75, 1.75, 11)] for b in (0, .32, .72, 1.12, 1.5)]; P.insert(0, [A(p[0] * .9, p[1] * .9, p[2] * .9) for p in P[0]])
        for i in range(5):
            for j in range(10):
                for t in ((P[i][j], P[i][j + 1], P[i + 1][j + 1]), (P[i][j], P[i + 1][j + 1], P[i + 1][j])):
                    q = np.array(t); c = np.cross(q[1] - q[0], q[2] - q[0]); o = A(0, 0, -s) if i == 0 else q.mean(0)
                    if np.linalg.norm(c) > 1e-6: m.t.append([M, q if c @ o > 0 else q[::-1], [{bone: 1.0}] * 3, 'lid'])

two = {'Main': (0, 0, 0), 'Claw': (0, 0, 0)}
def arm(m, w=.62, h=.56, tip=(0, 0, 0), color=M):
    m.pipe([(0, 2.6, -1.0), (0, 1.3, -.5), (0, .5, .1), tip], lambda s: w * (1.15 - .25 * s), [color], 'Main', 'arm', n=5, sides=8, tip=False, squash=h / w)
def claw(m, a, b, c, w, up=(0, 0, 1), t=.9): m.lock([a, b, c], w, w * t, up, [L], 'Claw', 'claw', n=3, sides=5, w0=.95, peak=.15, mirror=False)

@K.prop(nodes=two)
def hatch_paw(m):
    """Мягкая лапа: четыре пухлых пальца, коготки прижаты к скорлупе."""
    arm(m, .62, .55, (0, -.1, .12)); m.stone((0, -.35, .1), (.86, .62, .5), M, 3, 26, flat=-9, bone='Main')
    for i, x in enumerate((-.66, -.23, .23, .66)):
        y = -.92 + .22 * abs(x); m.stone((x * 1.05, y, .02), (.29, .4, .33), M, 5 + i, 18, flat=-9, bone='Main'); claw(m, (x * 1.08, y - .24, .1), (x * 1.12, y - .62, .08), (x * 1.14, y - .74, -.3), .12)

@K.prop(nodes=two)
def hatch_claw(m):
    """Лапа ящера: три длинных пальца с крупными когтями и большой палец снизу."""
    arm(m, .5, .5, (0, -.1, .05)); m.stone((0, -.25, .05), (.66, .5, .42), M, 7, 22, flat=-9, bone='Main')
    for x, l in ((-.55, .82), (0, 1.0), (.55, .82)):
        m.lock([(x * .7, -.35, .15), (x * 1.1, -.7 * l - .1, .5), (x * 1.3, -1.25 * l, .1)], .23, .24, (0, 0, 1), [M], 'Main', 'toe', n=4, sides=6, w0=1, peak=.3, prof=lambda s: 1 - .35 * s, mirror=False); claw(m, (x * 1.22, -1.05 * l, .3), (x * 1.36, -1.6 * l, .28), (x * 1.42, -1.72 * l, -.42), .2)
    claw(m, (.1, -.5, -.3), (.15, -1.0, -.42), (.15, -1.05, -.85), .17)

@K.prop(nodes=two)
def hatch_hoof(m):
    """Копыто: тонкая нога, щётка меха, раздвоенное копыто."""
    m.pipe([(0, 2.4, -1.2), (0, 1.2, -.5), (0, .4, .1), (0, -.45, .02)], lambda s: .4 - .08 * math.sin(s * 3), [M], 'Main', 'leg', n=5, sides=8, tip=False)
    for i in range(7): a = i * 2 * math.pi / 7; d = A(math.cos(a), 0, math.sin(a)); m.lock([d * .3 + A(0, .1, 0), d * .62 + A(0, -.35, 0), d * .6 + A(0, -.85, 0)], .22, .1, tuple(d), [M], 'Main', 'tuft', n=3, w0=.7, mirror=False)
    for s in (1, -1): V = [(s * x, y, z) for x, y, z in ((.03, -.4, .4), (.42, -.4, .3), (.45, -.4, -.3), (.03, -.4, -.4), (.05, -1.25, .52), (.52, -1.2, .36), (.55, -1.1, -.34), (.05, -1.1, -.46))]; m.faces(V, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], L, 'Claw')

@K.prop(nodes=two)
def hatch_horn(m):
    """Рог или бивень: кольца к корню, острие вперёд и вверх."""
    m.pipe([(0, 2.2, -1.5), (0, .9, -.9), (0, -.4, -.35), (0, -2.0, .55)], lambda s: .62 * (1 - s) ** .7 + .03, [L], 'Claw', 'horn', n=11, sides=8, wave=.07); m.pipe([(0, 2.3, -1.55), (0, 1.7, -1.28), (0, 1.1, -1.0)], lambda s: .85 - .2 * s, [M], 'Main', 'root', n=2, sides=9, tip=False)

@K.prop(nodes=two)
def hatch_beak(m):
    """Клюв: верхняя половина с горбинкой и крючком, нижняя короче."""
    m.lock([(0, .7, .1), (0, -.5, .85), (0, -1.45, -.1)], .62, .5, (0, 0, 1), [L], 'Claw', 'beak', n=6, sides=6, w0=1, peak=.1, mirror=False); m.lock([(0, .6, -.2), (0, -.4, -.35), (0, -1.0, -.2)], .5, .24, (0, 0, 1), [L], 'Claw', 'beak2', n=4, sides=6, w0=1, peak=.1, mirror=False)
    m.stone((0, 1.05, .05), (.9, .75, .85), M, 9, 28, flat=-9, bone='Main')
    for a in (-50, -18, 18, 50): d = rotm(0, a, 0) @ A(0, 0, 1); m.lock([d * .5 + A(0, .7, .1), d * 1.0 + A(0, .5, .1), d * 1.1 + A(0, 1.3, .1)], .22, .09, (0, -1, 0), [M], 'Main', 'feather', n=3, w0=.6, mirror=False)

@K.prop(nodes=two)
def hatch_arm(m):
    """Щупальце: толстое, кончик завивается, снизу присоски."""
    P = [(0, 2.4, -1.2), (0, .9, -.8), (0, -.6, -.4), (.1, -1.7, .1), (.2, -1.6, 1.0), (.25, -.9, .9)]; m.pipe(P, lambda s: .56 * (1 - s) ** .6 + .07, [M], 'Main', 'arm', n=13, sides=8)
    from lib import _bez
    for i, s in enumerate(np.linspace(.4, .9, 7)): Q = [A(*p) for p in P]; c = _bez(Q, s); d = unit(_bez(Q, s + .02) - _bez(Q, s - .02)); u = unit(np.cross(A(1, 0, 0), d)); r = .56 * (1 - s) ** .6 + .07; m.stone(tuple(c - u * r * .9), (.2 * (1.2 - s), .16, .2 * (1.2 - s)), L, 3 + i, 12, flat=-9, bone='Claw')

@K.prop(nodes=two)
def hatch_leg(m):
    """Членистая нога в панцире: три сегмента и зубчатый палец."""
    P = [A(0, 2.3, -1.3), A(0, 1.0, .1), A(0, -.35, .35), A(0, -1.05, -.1)]
    for i, (a, b, r) in enumerate(zip(P, P[1:], (.42, .5, .36))): m.lock([a, (a + b) / 2 + A(0, 0, .15), b + (b - a) * .12], r, r * .9, (0, 0, 1), [M], 'Main', 'seg', n=4, sides=7, w0=.55, peak=.6, prof=lambda s: .6 + .5 * math.sin(math.pi * min(1, .15 + s * .8)), mirror=False)
    m.lock([(0, -.85, .05), (0, -1.6, .25), (0, -2.0, -.55)], .24, .3, (0, 0, 1), [L], 'Claw', 'tip', n=5, sides=6, w0=1, peak=.1, mirror=False)
    for y, z in ((-.9, -.32), (-1.2, -.3), (-1.5, -.28)): m.lock([(0, y, z + .22), (0, y - .1, z - .05), (0, y - .05, z - .18)], .08, .08, (1, 0, 0), [L], 'Claw', 'tooth', n=1, w0=1, mirror=False)

K.done()
