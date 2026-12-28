"""Угощение для гостя: рыбина, початок, воздушная кукуруза. Краски двора (kit_yard), чтобы потом лечь в тот же набор.
Все вещи стоят вдоль z, хват у нуля: рыбина хвостом вниз, початок листьями вниз. Попкорн вокруг нуля.
Лист: OUT=папка python3 -I tools/sculpt/kit_guest.py. Сетки для просмотра без загрузки: python3 -I tools/preview/guest/kit.py"""
import sys, pathlib, re; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
src = (pathlib.Path(__file__).resolve().parent / 'kit_yard.py').read_text()
K = Kit('guest', dict(re.findall(r"'(\w+)': '(#[0-9A-F]{6})'", src))); K.look = 'kit_yard'

@K.prop
def treat_fish(m):
    """Мороженая рыбина: тугая капля, светлое брюхо, полосатая спина, жабра, удивлённый глаз. Длина 3."""
    prof = [(.0, .16), (.35, .17), (.7, .3), (1.15, .5), (1.65, .62), (2.1, .6), (2.5, .46), (2.8, .27), (2.98, .1)]; n = 12; G = []
    for z, r in prof: G.append([A(r * .56 * math.sin(a) * (1 if abs(math.sin(a)) < .9 else 1.04), -r * math.cos(a) - .05 * math.sin(z * 1.1), z) for j in range(n) for a in (2 * math.pi * j / n,)])
    m.net(G, lambda i, j, c, v: 'Fish2' if v[1] < -.55 else ('Blue2' if v[1] > .62 else 'Blue') if (i % 2 and v[1] > .05) or v[1] > .62 else 'Fish', 'round', loop=True, ends=None)
    m.net([[A(*p) for p in ((0, -.03, 3.04),) * n], G[-1]][::-1], 'Fish', 'round', loop=True); m.net([G[0], [A(0, 0, -.03)] * n][::-1], 'Fish', 'round', loop=True)
    for s in (1, -1): m.box((0, s * .34, -.18), (.16, .62, .5), 'Blue2', rot=(s * -38, 0, 0), bevel=.04, taper=(.6, 1.5))     # хвост вилкой
    m.box((0, .72, 1.75), (.13, .5, .95), 'Blue2', rot=(-24, 0, 0), bevel=.04, taper=(.7, .5)); m.box((0, -.6, 1.25), (.12, .36, .5), 'Blue2', rot=(30, 0, 0), bevel=.03, taper=(.7, .5))
    for s in (1, -1):
        m.box((s * .37, -.1, 1.95), (.09, .5, .42), 'Blue2', rot=(28, s * 24, 0), bevel=.03, taper=(1, .5))                     # грудной плавник
        m.ball((s * .24, .1, 2.52), (.13, .17, .17), 'Snow'); m.ball((s * .335, .1, 2.53), (.05, .09, .09), 'Night')
    m.ball((0, -.16, 2.96), (.15, .13, .09), 'Berry')                                                                       # губы
    for i, (x, y, z) in enumerate(((.2, .42, 1.1), (-.22, .4, 1.5), (.18, .5, 2.05), (-.1, .3, .55))): m.stone((x, y, z), (.13, .13, .16), 'Ice', seed=i + 2, n=10)     # иней
    m.turn(0, k=1.0)

@K.prop
def treat_corn(m):
    """Початок: зёрна рядами, широкие листья розеткой, хвостик. Длина 2.9, зёрна от .8 до 2.9."""
    n = 11
    for i in range(9):
        z = .85 + i * .235; r = .47 * (1 - max(0, i - 4) ** 1.9 * .031)
        for j in range(n):
            a = 2 * math.pi * (j + (i % 2) * .5) / n; m.ball((r * math.cos(a), r * math.sin(a), z), (.155, .15, .15), 'Gold' if (i * 5 + j * 3) % 7 else 'Straw')
    m.cyl((0, 0, .6), (0, 0, 2.86), .42, .2, 'Straw2', 10); m.ball((0, 0, 2.9), (.17, .17, .15), 'Gold')
    m.cyl((0, 0, 0), (0, 0, .75), .15, .24, 'Leaf', 8, bevel=.03)
    for k in range(5):     # листья отогнуты назад
        a = 2 * math.pi * k / 5 + .3; d, x = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0); T = (0, .25, .5, .75, 1); C = [A(0, 0, .45) + d * (.34 + .62 * t ** 1.2 * (1 + .25 * (k % 2))) + A(0, 0, 1.35 * math.sin(t * 2.0) - .1 * t) for t in T]; W = (.2, .32, .3, .19, .02)
        L, M_, R_ = [c + x * w for c, w in zip(C, W)], [c - d * .09 for c in C], [c - x * w for c, w in zip(C, W)]
        for g in ([L, M_], [M_, R_], [R_, L]): m.net(g, 'Leaf', 'leaf%d' % k)

@K.prop
def treat_pop(m):
    """Вспыхнувшее зерно: четыре пухлых завитка и золотая скорлупка."""
    for i, (x, y, z, r) in enumerate(((.17, .02, .1, .27), (-.17, .1, .08, .25), (.0, -.18, .06, .25), (.02, .04, .3, .24), (.05, .2, -.08, .19))): m.ball((x, y, z), (r, r * .95, r * .9), 'Cream' if i % 2 else 'Snow', rot=(i * 25, i * 40, 0))
    m.ball((-.03, -.02, -.16), (.17, .16, .12), 'Gold')
@K.prop
def treat_bone(m):
    """Сахарная кость: два узла по два шара, кант стёртый, в середине надпил. Лежит вдоль z, середина в нуле, длина 2.6."""
    m.cyl((0, 0, -.85), (0, 0, .85), .27, .27, 'Cream', 10, bevel=.04)
    for s in (1, -1):
        for x in (1, -1): m.ball((x * .27, 0, s * 1.0), (.34, .33, .33), 'Cream')
        m.ball((0, 0, s * .86), (.36, .3, .26), 'Snow')
    m.cyl((0, 0, -.16), (0, 0, .16), .3, .3, 'Straw', 10, bevel=.03)

@K.prop
def treat_nut(m):
    """Лесной орех с шапочкой: гладкое брюхо, острый носик, шапочка бахромой. Стоит на носике, середина в нуле, рост 1.7."""
    n = 12; prof = [(-.8, .04), (-.62, .22), (-.3, .52), (.05, .66), (.35, .62)]
    m.net([[A(r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z) for j in range(n)] for z, r in prof], lambda i, j, c, v: 'Log2' if j % 4 == 1 else 'Log', 'round', loop=True)
    m.cyl((0, 0, .3), (0, 0, .62), .74, .5, 'Straw2', 12, bevel=.05); m.cyl((0, 0, .6), (0, 0, .78), .5, .16, 'Straw2', 12, bevel=.03)
    m.cyl((0, 0, .74), (.1, 0, 1.02), .1, .07, 'Dark', 8, bevel=.02)
    for j in range(9):
        a = 2 * math.pi * j / 9; m.ball((.7 * math.cos(a), .7 * math.sin(a), .3), (.17, .17, .13), 'Straw' if j % 2 else 'Straw2')

@K.prop
def treat_hay(m):
    """Сноп: тугая талия на красной верёвке, концы веером, два цветка. Лежит вдоль z, середина в нуле, длина 3.4."""
    for i in range(19):
        a = i * 2.4; r = .1 + .3 * (i / 19) ** .5; c, s = math.cos(a), math.sin(a); k = 1 + .22 * math.sin(i * 5.1)
        for d in (1, -1): m.cyl((r * .75 * c, r * .75 * s, -.05 * d), (r * 2.1 * c, r * 2.1 * s, d * 1.6 * k), .11, .06, ('Straw', 'Gold', 'Straw2', 'Leaf')[i % 4], 6)
    m.cyl((0, 0, -.2), (0, 0, .2), .47, .47, 'Red', 12, bevel=.05)
    for x, y, q in ((.75, .5, 'Berry'), (-.7, -.45, 'Blue')):
        for j in range(5): m.ball((x + .17 * math.cos(j * 1.257), y + .17 * math.sin(j * 1.257), 1.5), (.13, .13, .08), q)
        m.ball((x, y, 1.56), (.12, .12, .09), 'Gold')

@K.prop
def treat_honey(m):
    """Горшок мёда: пузатый, белый поясок, мёд через край. Дно в нуле, рост 1.9."""
    n = 14; prof = [(0, .5), (.12, .68), (.55, .92), (1.0, .9), (1.3, .7), (1.42, .64)]
    m.net([[A(r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z) for j in range(n)] for z, r in prof], lambda i, j, c, v: 'Cream' if i == 2 else 'Red', 'round', loop=True)
    m.cyl((0, 0, 0), (0, 0, .06), .5, .5, 'Red2', n); m.cyl((0, 0, 1.38), (0, 0, 1.62), .78, .8, 'Red2', n, bevel=.05)
    m.ball((0, 0, 1.6), (.66, .66, .2), 'Gold')
    for a, l in ((.4, .75), (1.7, .4), (3.0, .95), (4.4, .5), (5.4, .7)):
        c, s = .8 * math.cos(a), .8 * math.sin(a); m.cyl((c, s, 1.62), (c * 1.1, s * 1.1, 1.6 - l), .15, .13, 'Gold', 8, bevel=.02); m.ball((c * 1.1, s * 1.1, 1.6 - l), (.18, .18, .2), 'Gold')

@K.prop
def treat_tongue(m):
    """Звено языка: тянется вдоль z от нуля до единицы."""
    m.box((0, 0, .5), (.62, .22, 1.12), 'Berry', bevel=.09)
K.done()
