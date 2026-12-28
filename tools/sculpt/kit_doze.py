"""Логово спящего короля йети. Главная мысль: страшный зверь спит, как ребёнок: ночной колпак на роге, розовые подушечки на пятках, в охапке потёртый мишка.
Перед в -Y, земля z = 0. Подушечки и колпак лепятся в мерках йети: в игре их ставят на кость с его масштабом."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('doze', {'Pink': '#FF9DB8', 'Pink2': '#E8708F', 'Pad': '#7A62A8', 'Glow': '#9DFBFF', 'Iris': '#1F6FC4', 'Snow': '#F8FCFF', 'Snow2': '#D3E6FC', 'Step': '#A9C6EC', 'Bear': '#C98A4B', 'Bear2': '#A66A33', 'Cream': '#FFE3B5', 'Dark': '#3E2A3E', 'Red': '#EE3F52', 'Red2': '#AE264C', 'Gold': '#FFC53A', 'Gold2': '#F08A24', 'White': '#FFFFFF', 'Patch': '#5BC0EB', 'Patch2': '#7BD36A', 'Log': '#A9653A', 'Log2': '#CF8D4E', 'Rope': '#EAD09A', 'Letter': '#CFF3FF', 'Letter2': '#6FC3F2'})
pi, sin, cos = math.pi, math.sin, math.cos
def tube(m, P, R, c, sides=10, bone='Body', group='round'):
    """Мягкая труба по точкам. R радиус в каждой точке."""
    P = [A(*p) for p in P]; n = len(P); D = [unit(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]) for i in range(n)]; x = unit(np.cross(D[0], A(.13, .21, 1) if abs(D[0][2]) < .9 else A(1, 0, .1))); G = []
    for i, (p, d) in enumerate(zip(P, D)): x = unit(x - d * (x @ d)); u = np.cross(d, x); G.append([p + (x * cos(t) + u * sin(t)) * R[i] for t in (2 * pi * j / sides for j in range(sides))])
    n0 = len(m.t)
    if isinstance(bone, str): m.net(G, c, group, bone, loop=True)
    else:
        for b, i0, i1 in bone: m.net(G[i0:i1 + 1], lambda i, j, p, v: c(i + i0, j, p, v), group, b, loop=True)     # одна труба по нескольким узлам, без щелей
    t = m.t[n0 + sides]; mid = t[1].mean(0); near = min(P, key=lambda p: np.linalg.norm(p - mid))
    if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ (mid - near) < 0:
        for t in m.t[n0:]: t[1] = t[1][[0, 2, 1]]

@K.prop
def doze_pad(m):
    """Подушечки одной стопы: широкая тёмно-лиловая и четыре пальца. Подошва в плоскости z = 0, смотрит вниз, пальцы в -Y, щиколотка над началом."""
    n0 = len(m.t)
    m.puff((0, -.32, 0), (1.42, .95, .34), ['Pad'], 18, low=0, n=3)
    for x, y, k in ((-1.02, -1.75, .9), (-.34, -2.12, 1), (.36, -2.12, 1), (1.04, -1.75, .9)): m.puff((x, y, 0), (.3 * k, .42 * k, .3), ['Pink2'], 10, low=0, n=3)
    m.turn(n0, (180, 0, 0)); n1 = len(m.t)
    for t in m.t[n0:n1]: t[1] = t[1] * A(1, -1, 1); t[1] = t[1][[0, 2, 1]]

@K.prop
def doze_eye(m):
    """Глаз, который приоткрылся: светится сам, радужка и зрачок смотрят в -Y. Середина шара в начале."""
    T = [180, 140, 105, 78, 56, 50, 30, 25, 0]
    m.lathe([(1.16 * sin(math.radians(t)), 1.16 * cos(math.radians(t))) if 0 < t < 180 else (0, 1.16 * cos(math.radians(t))) for t in T], ['Glow', 'Glow', 'Glow', 'Glow', 'Iris', 'Iris', 'Dark', 'Dark'], rot=(90, 0, 0), sides=16, group='round')
    m.ball((-.34, -1.1, .36), (.17, .08, .17), 'White')

@K.prop(nodes={'Mid': (0, .5, 3.1), 'Tip': (0, 1.9, 4.3)})
def doze_cap(m):
    """Ночной колпак: мятая опушка, полосы, длинный хвост с помпоном."""
    m.lathe([(1.55, -.1), (2.0, .1), (2.12, .5), (1.95, .85), (1.5, .95)], ['Snow'], sides=14, group='round', wob=.05)
    P = [(0, 0, .5), (0, .02, 1.3), (0, .12, 2.1), (0, .42, 2.9), (0, 1.0, 3.6), (0, 1.75, 4.15), (0, 2.5, 4.2), (0, 3.2, 3.8), (0, 3.75, 3.1), (0, 4.1, 2.3)]; R = [1.75, 1.68, 1.5, 1.28, 1.05, .86, .7, .54, .4, .26]
    tube(m, P, R, lambda i, j, p, v: ('Red', 'White')[i % 2], 12, (('Body', 0, 3), ('Mid', 3, 6), ('Tip', 6, 9)), 'cap')
    m.puff((0, 4.2, 1.9), (.62, .62, .62), ['Snow'], 9, low=-.8, n=5, bone='Tip', wob=.12)

BEAR = {'Head': (0, 0, 2.75), 'ArmL': (.85, 0, 2.35), 'ArmR': (-.85, 0, 2.35), 'LegL': (.48, -.1, .75), 'LegR': (-.48, -.1, .75)}
@K.prop(nodes=BEAR)
def doze_bear(m):
    """Плюшевый мишка короля: заплатки, глаза-пуговицы, одно ухо надкушено. Рост 4.6."""
    m.puff((0, 0, 1.6), (1.02, .82, 1.15), ['Bear'], 12, low=-.95, n=6, wob=.03); m.puff((0, -.42, 1.5), (.66, .5, .8), ['Cream'], 11, low=-.95, n=5)
    m.puff((0, -.03, 3.4), (1.02, .88, .92), ['Bear'], 12, low=-.95, n=6, bone='Head', wob=.03); m.puff((0, -.72, 3.15), (.5, .42, .38), ['Cream'], 10, low=-.95, n=5, bone='Head'); m.ball((0, -1.13, 3.27), (.2, .13, .15), 'Dark', bone='Head')
    m.beam((0, -1.12, 3.14), (0, -1.05, 2.92), .06, .05, 'Dark', bevel=0, bone='Head'); [m.beam((0, -1.06, 2.93), (s * .2, -1.0, 2.86), .06, .05, 'Dark', bevel=0, bone='Head') for s in (1, -1)]
    for s in (1, -1):
        m.puff((s * .78, .05, 4.12), (.4, .24, .4), ['Bear'], 9, low=-.8, n=4, bone='Head'); m.puff((s * .78, -.12, 4.12), (.24, .14, .24), ['Pink'], 8, low=-.8, n=3, bone='Head')
        m.cyl((s * .4, -.78, 3.52), (s * .42, -.94, 3.54), .2, .2, 'Dark' if s > 0 else 'Patch', 10, bone='Head'); [m.ball((s * .4 + dx, -.96, 3.54 + dz), .035, 'White', bone='Head') for dx, dz in ((-.06, .06), (.06, -.06))]
        L = 'L' if s > 0 else 'R'; tube(m, [(s * .8, 0, 2.4), (s * 1.15, -.1, 2.1), (s * 1.45, -.2, 1.65), (s * 1.6, -.28, 1.25), (s * 1.63, -.3, 1.05)], [.3, .36, .37, .34, .02], ['Bear', 'Bear', 'Bear', 'Bear2'], 9, 'Arm' + L)
        tube(m, [(s * .5, -.2, .72), (s * .6, -.7, .55), (s * .68, -1.2, .5), (s * .72, -1.62, .55), (s * .72, -1.78, .58)], [.42, .44, .45, .46, .02], ['Bear', 'Bear', 'Bear', 'Bear2'], 10, 'Leg' + L); m.puff((s * .72, -1.72, .58), (.32, .12, .34), ['Pink'], 9, low=-.9, n=3, bone='Leg' + L)
    m.box((.5, -.62, 2.15), (.62, .1, .56), 'Patch', rot=(8, 0, 20), bevel=.04); m.box((-.62, .58, 3.72), (.6, .1, .5), 'Patch2', rot=(-20, -30, 12), bevel=.04, bone='Head')
    m.lathe([(.62, -.14), (.72, 0), (.62, .16)], ['Red'], (0, -.02, 2.62), (6, 0, 0), 11, group='round'); m.box((.3, -.72, 2.42), (.3, .12, .62), 'Red2', rot=(-10, 14, 0), bevel=.05)

@K.prop
def doze_feather(m):
    """Перо жар-птицы: им щекочут. Стержень вдоль Z, рука у z = 0.3, кончик у z = 3.6."""
    n = 9; T = np.linspace(0, 1, n); c = lambda t: A(0, .5 * t * t, .7 + 3.0 * t); W = lambda t: .62 * sin(pi * min(1, .12 + .9 * t)) ** .7 * (1 - .15 * t)
    tube(m, [(0, 0, -.35), (0, 0, .3), (0, .02, .9), c(.4), c(.8)], [.075, .07, .06, .045, .02], ['Cream'], 6)
    for s in (1, -1):
        E = [c(t) + A(s * W(t) * (1.12 if i % 2 else .8), .1, .22) for i, t in enumerate(T)]; M = [c(t) + A(0, -.05, 0) for t in T]; col = lambda i, j, p, v: ('Gold', 'Gold', 'Gold2', 'Gold2', 'Red', 'Red', 'Red2', 'Red2')[i]
        m.net([[a, b] for a, b in zip(E, M)] if s > 0 else [[b, a] for a, b in zip(E, M)], col, 'vane%d' % s); m.net([[b, a] for a, b in zip(E, [q + A(0, .1, 0) for q in M])] if s > 0 else [[a, b] for a, b in zip(E, [q + A(0, .1, 0) for q in M])], col, 'back%d' % s)
    e = c(.8); m.puff(tuple(e + A(0, -.09, -.05)), (.24, .05, .3), ['Patch'], 9, low=-.9, n=3); m.puff(tuple(e + A(0, -.13, -.05)), (.12, .05, .16), ['Dark'], 8, low=-.9, n=3)

@K.prop
def doze_basket(m):
    """Корзина с перьями у тропы: взял и понял, что делать."""
    m.lathe([(1.0, 0), (1.35, .6), (1.5, 1.3), (1.42, 1.32), (1.2, .5), (0, .45)], ['Log2', 'Log', 'Log', 'Dark'], sides=12, group='hard')
    for z, r in ((.35, 1.22), (.85, 1.42), (1.32, 1.5)): tube(m, [(r * cos(2 * pi * i / 14), r * sin(2 * pi * i / 14), z) for i in range(15)], [.1] * 15, 'Rope', 6)
    m.puff((0, 0, .9), (1.32, 1.32, .45), ['Snow'], 11, low=0, n=3, wob=.08)
    for k, (x, y, tx, ty, r) in enumerate(((-.5, .1, 10, -20, 20), (.35, -.2, 16, 14, -30), (.1, .5, -14, 4, 70), (-.1, -.5, 24, -6, 0))):
        n0 = len(m.t); doze_feather(m); m.turn(n0, (tx, ty, r), (x, y, 1.0), .82)
    m.puff((1.5, -.6, 0), (.9, .7, .4), ['Snow'], 9, low=0, n=3, wob=.1); m.puff((-1.4, .5, 0), (.8, .8, .35), ['Snow2'], 9, low=0, n=3, wob=.1)

@K.prop
def doze_trail(m):
    """Следы короля от дороги к пещере, один лист: 9 следов, шаг 5.4. Вмятины темнее снега, пальцы вперёд (-Y), по краям валик."""
    for i in range(9):
        s = 1 if i % 2 else -1; n0 = len(m.t)
        m.puff((0, .3, -.1), (1.15, 1.5, .16), ['Step'], 12, low=0, n=3); [m.puff((x, y, -.1), (.38, .5, .15), ['Step'], 8, low=0, n=3) for x, y in ((-.95, -1.45), (-.33, -1.85), (.33, -1.85), (.95, -1.45))]
        for a in range(7): t = .5 + a * .62; m.puff((1.55 * cos(t), .3 + 1.95 * sin(t), -.05), (.55, .5, .3), ['Snow'], 7, low=0, n=3, wob=.1)
        m.turn(n0, (0, 0, s * -9), (s * 2.5, 21.6 - i * 5.4, 0), 1.0 + .06 * (i % 3))

@K.prop
def doze_z(m):
    """Буква сна."""
    P = [((-.62, .72), (.62, .72)), ((.55, .62), (-.55, -.62)), ((-.62, -.72), (.62, -.72))]
    for (a, b), (c, d) in P: m.beam((a, 0, b + 1), (c, 0, d + 1), .34, .34, 'Letter', bevel=.08)

if __name__ == '__main__': K.done()
