"""Земля двора питомцев у дороги: ровное поле и ограда трёх ступеней, мяч и следы лап. Вещи двора в kit_decor.py: их расставляет игрок. Перед в -Y, пол z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('yard', {'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Snow3': '#A3C6F2', 'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#4A2A20', 'Red': '#E8414F', 'Red2': '#A3264A', 'Gold': '#FFC53A', 'Rope': '#E6CB92', 'Rope2': '#C79E5E',
    'Cream': '#FFF0D2', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Nose': '#2B3460', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Fish': '#6FC4F2', 'Fish2': '#E9F7FF', 'Berry': '#F2356C', 'Leaf': '#36A468', 'Night': '#31204A', 'Path': '#C3D8F2', 'Path2': '#AEC8EA', 'Straw': '#EDC468', 'Straw2': '#C8903E', 'Ice': '#A6E6FF', 'Ice2': '#5FB8EE', 'Glow': '#FFB347', 'GlowWarm': '#FFD98A', 'GlowIce': '#7FF1FF'})
@K.prop
def yard_ball(m):
    """Мяч из шерсти: дольки двух цветов и заплатка. Центр в нуле, радиус 1.5."""
    R = 1.5; n = 12; G = [[A(R * math.cos(e) * math.cos(-2 * math.pi * j / n), R * math.cos(e) * math.sin(-2 * math.pi * j / n), R * math.sin(e)) for j in range(n)] for e in np.linspace(-1.5, 1.5, 9)]
    m.net(G, lambda i, j, c, v: 'Gold' if i in (3, 4) else ('Red', 'Red', 'Cream')[j % 3], 'round', loop=True)
    for s in (-1, 1): m.cyl((0, 0, s * 1.46), (0, 0, s * 1.56), .3, .22, 'Gold', 8)

# Поле и ограда двора лежат в kit_court.py.
@K.prop
def print_paw(m):
    """След: подушка и четыре пальца, плоские."""
    m.cyl((0, .1, 0), (0, .1, .05), .5, .5, 'Snow3', 9); [m.cyl((x, y, 0), (x, y, .05), .2, .2, 'Snow3', 7) for x, y in ((-.55, -.35), (-.2, -.68), (.2, -.68), (.55, -.35))]
@K.prop
def print_claw(m):
    """След птицы: три пальца вперёд, один назад."""
    [m.beam((0, 0, .02), (math.sin(a) * l, -math.cos(a) * l, .02), .16, .05, 'Snow3', bevel=0) for a, l in ((0, 1.0), (.65, .9), (-.65, .9), (math.pi, .5))]

K.done()

# След копыта отдельным маленьким набором: краски двора те же, а сам двор пересобирать ради него не надо.
T = Kit('track', K.colors); T.look = K.id
@T.prop
def print_hoof(m):
    """След копыта: две половины носком вперёд, между ними щель. Плоский, как лапа."""
    H = ((.07, -.1), (.16, -.72), (.3, -.7), (.48, -.3), (.55, .12), (.46, .48), (.26, .6), (.1, .42))
    n = len(H); m.faces([(x, y, z) for z in (0, .05) for x, y in H], [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], 'Snow3', mirror=True)
T.done()
