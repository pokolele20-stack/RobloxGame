"""Поле и ограда двора питомцев, одна модель на ступень: новичок, обжитой, богатый. Глубина одна на всех: LONG.
Прежний двор в 98 studs (court_1..3) остался в загруженном kit_yard: его берут старые версии игры."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('court', {'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Snow3': '#A3C6F2', 'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#4A2A20', 'Red': '#E8414F', 'Red2': '#A3264A', 'Gold': '#FFC53A', 'Rope': '#E6CB92', 'Rope2': '#C79E5E',
    'Cream': '#FFF0D2', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Nose': '#2B3460', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Fish': '#6FC4F2', 'Fish2': '#E9F7FF', 'Berry': '#F2356C', 'Leaf': '#36A468', 'Night': '#31204A', 'Path': '#C3D8F2', 'Path2': '#AEC8EA', 'Straw': '#EDC468', 'Straw2': '#C8903E', 'Ice': '#A6E6FF', 'Ice2': '#5FB8EE', 'Glow': '#FFB347', 'GlowWarm': '#FFD98A', 'GlowIce': '#7FF1FF'}); K.look = 'kit_yard'
# ---------------------------------------------------------------- двор целиком, одной сеткой на ступень: новичок, обжитой, богатый
# Поле ровное везде: на нём строит игрок. Вещи лежат в kit_decor.py. Числа в осях двора (Plots.yard): x вправо, z от дороги вглубь, 63 на LONG.
LONG = 133.0     # глубина двора, как Yard.TO
END = LONG - 1     # линия дальней ограды и гирлянды
FLOOR = .45
def at(x, z, y=0.0): return A(-x, z, y)     # точка площадки в осях лепки
EDGE = (0, 1.3)     # край утоптанного и край тени снега
def ground(m, away):
    """Ровное поле. away(x, z): сколько до края утоптанного, внутри меньше нуля. Узлы сетки у края сдвинуты на сам край, поэтому граница снега плавная."""
    X = np.linspace(-31.5, 31.5, 38); Z = np.linspace(0, LONG, round(LONG / 1.72) + 1); G = []; cell = 1.72
    for i, z0 in enumerate(Z):
        row = []
        for j, x0 in enumerate(X):
            x, z = x0, z0; d = away(x, z)
            for e in EDGE:
                if abs(d - e) < cell * .5 and 0 < i < len(Z) - 1 and 0 < j < len(X) - 1:
                    g = np.array((away(x + .1, z) - away(x - .1, z), away(x, z + .1) - away(x, z - .1))) / .2; k = (e - d) / max(g @ g, .3); x, z = x + np.clip(g[0] * k, -.82, .82), z + np.clip(g[1] * k, -.82, .82); break
            row.append(at(x, z, FLOOR - .05 * ((i * 7919 ^ j * 6151) % 7) / 6))     # рябь в 5 сотых: иначе сборка сольёт поле в длинные треугольники и тени поползут
        G.append(row)
    def color(i, j, c, n): d = away(-c[0], c[1]); return 'Path' if d < EDGE[0] else 'Snow2' if d < EDGE[1] else 'Snow'
    m.net(G, color, 'round')
    rim = G[0] + [r[-1] for r in G[1:]] + G[-1][-2::-1] + [r[0] for r in G[-2::-1]]; m.net([[p, A(p[0], p[1], -.4)][::-1] for p in rim], 'Snow2', 'edge')     # борт по кругу: снаружи двор не пустой
def field(blobs):
    """Поле двора: снег по краям и островками, у входа и у калитки он сходит на нет."""
    def away(x, z):
        w = 4.4 * min(1, max(0, (abs(x) - 7) / 13)) - .9; d = max(abs(x) - 28.4, w - z, z - LONG + w) +  .75 * math.sin(x * .5 + 1.7 * math.sin(z * .37)) * math.cos(z * .41)
        return max([d] + [r + .35 * math.sin(2 * math.atan2(z - b, x - a) + a) - math.hypot(x - a, z - b) for a, b, r in blobs])
    return away
def put(m, f, x, z, yaw=0.0, k=1.0, y=FLOOR): n0 = len(m.t); f(m); m.turn(n0, (0, 0, yaw), at(x, z, y), k)     # yaw в градусах, 0: лицом к дороге
def stick(m, x, z, h, lean, seed):
    p = at(x, z, 0); q = p + A(.3 * math.sin(seed * 2.1), lean, h); m.cyl(p, q, .34, .24, ('Log', 'Log2')[seed % 2], 6); m.puff(tuple(q), (.42, .4, .3), ['Snow'], 7, low=-.3, n=2); return q * A(1, 1, .62) + A(0, 0, .1)
def twigs(m, a, b, n):
    """Ограда новичка: палки вразнобой и верёвка с лоскутами."""
    P = [stick(m, a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, 2.5 + .7 * math.sin(i * 1.9), .25 * math.sin(i * 2.7), i) for i in range(n + 1)]
    for i, (p, q) in enumerate(zip(P, P[1:])):
        c = (p + q) / 2 - A(0, 0, .32); m.cyl(p, c, .11, .11, 'Rope2', 5); m.cyl(c, q, .11, .11, 'Rope2', 5)
        if i % 3 == 1: d = unit(q - p) * .5; m.net([[c - d, c + d], [c - d * .7 - A(0, 0, 1), c + d * .7 - A(0, 0, 1)]], ('Red', 'Blue', 'Gold')[i % 9 // 3], 'rag'); m.net([[c + d, c - d], [c + d * .7 - A(0, 0, 1), c - d * .7 - A(0, 0, 1)]], ('Red', 'Blue', 'Gold')[i % 9 // 3], 'rag')
def rail(m):
    """Секция ограды полегче отдельной: столбики с красной лапой, две жерди."""
    for s in (-1, 1):
        m.cyl((s * 2.6, 0, 0), (s * 2.6, 0, 3.1), .6, .52, ('Log', 'Log2')[s > 0], 7); m.puff((s * 2.6, 0, 3.0), (.92, .82, .66), ['Snow'], 7, low=-.2, n=2)
        for y in (-1, 1): m.box((s * 2.6, y * .56, 2.1), (.52, .16, .5), 'Red', bevel=0); [m.box((s * 2.6 + x, y * .56, 2.56), (.2, .16, .22), 'Red', bevel=0) for x in (-.27, 0, .27)]
    for z, c in ((1.1, 'Log'), (2.15, 'Log2')): m.cyl((-5, 0, z), (0, 0, z - .16), .27, .27, c, 5); m.cyl((0, 0, z - .16), (5, 0, z), .27, .27, c, 5)
MANY = round((LONG - 23.6) / 9.3) + 1; STEP = (LONG - 23.6) / (MANY - 1)     # секции ограды: первая у дороги, последняя вровень с дальней стороной
def rails(m, gold=False):
    """Бока начинаются в 14 от дороги: оттуда заходят с прохода. Посередине дальнего края калитка на настил."""
    for s in (-1, 1): [put(m, rail, s * 31.1, 18.9 + i * STEP, 90, y=0) for i in range(MANY)]; [put(m, rail, s * x, END + .4, y=0) for x in (13.6, 23.5)]
    if gold:
        for s in (-1, 1):
            for i in range(MANY):
                for d in (-2.6, 2.6): m.ball(at(s * 31.1, 18.9 + i * STEP + d, 3.95), .42, 'Gold')
def bulbs(m, a, b, sag, n, cols=('GlowWarm', 'Glow', 'GlowIce')):
    """Нить лампочек от столба к столбу."""
    a, b = A(*a), A(*b); P = [a + (b - a) * u - A(0, 0, 4 * sag * u * (1 - u)) for u in np.linspace(0, 1, n + 1)]
    for i, (p, q) in enumerate(zip(P, P[1:])): m.cyl(p, q, .09, .09, 'Dark', 4); (i and m.ball(p - A(0, 0, .45), .4, cols[i % len(cols)])) or None
def pole(m, x, z, h): m.cyl(at(x, z, 0), at(x, z, h), .5, .38, 'Log', 8, bevel=.06); m.puff(tuple(at(x, z, h)), (.7, .7, .5), ['Snow'], 8, low=-.2, n=2); m.box(tuple(at(x, z, h - 1)), (.95, .95, .3), 'Red', bevel=.05)
def line(m):
    """Столбы и верёвка гирлянды: сами флажки живые, их вешает Yard.luau."""
    P = [at(-30.3 + 60.6 * u, END, 17 - 16.8 * u * (1 - u)) for u in np.linspace(0, 1, 15)]
    for p in (P[0], P[-1]): m.cyl(p * A(1, 1, 0), p + A(0, 0, 1.4), .75, .55, 'Log', 8, bevel=.08); m.puff(tuple(p + A(0, 0, 1.3)), (.95, .95, .7), ['Snow'], 8, low=-.2, n=2); [m.cyl(p * A(1, 1, 0) + A(0, 0, 3 + 4 * i), p * A(1, 1, 0) + A(0, 0, 4.4 + 4 * i), .84, .82, ('Red', 'Cream')[i % 2], 8, bevel=.05) for i in range(3)]
    for a, b in zip(P, P[1:]): m.cyl(a, b, .12, .12, 'Rope2', 5)
@K.prop
def lawn_1(m):
    """Новичок: ограда из палок с верёвкой и лоскутами."""
    ground(m, field(((-18, 25, 4.6), (-14, 28, 3.4), (17, 47, 5.2), (13, 51, 3.6), (-12, 70, 5), (21, 79, 4.4), (17, 77, 3), (-20, 98, 5), (-16, 101, 3.4), (9, 112, 4.8)))); line(m)
    for s in (-1, 1): twigs(m, (s * 31.1, 14.5), (s * 31.1, END + .3), 23); twigs(m, (s * 8.4, END + .3), (s * 31.1, END + .3), 5)
@K.prop
def lawn_2(m):
    """Обжитой: расписная ограда с красными лапами."""
    ground(m, field(((-18, 25, 4), (17, 52, 4.6), (13, 55, 3.2), (-16, 92, 4.6), (-12, 95, 3)))); line(m); rails(m)
@K.prop
def lawn_3(m):
    """Богатый: на ограде золотые шары, вдоль неё нить лампочек на столбах."""
    ground(m, field(())); line(m); rails(m, True)
    X = (14.4, 41.2, 68, 94.8)
    for s in (-1, 1):
        [pole(m, s * 31.1, z, 9) for z in X]; [bulbs(m, at(s * 31.1, p, 8.4), at(s * 31.1, q, 8.4), 2.2, 13) for p, q in zip(X, X[1:])]; bulbs(m, at(s * 31.1, X[-1], 8.4), at(s * 30.3, END - .4, 12), 2.8, 17)

K.done()
