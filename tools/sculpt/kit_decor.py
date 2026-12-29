"""Вещи для стройки во дворе, каждая отдельно: прежние вещи двора (kit_yard) и шесть новых под занятия зверей.
Качели-доска (тяжёлый сел, лёгкий взлетел), ледяная горка, полосатый тоннель, дерево с полками, подушка-рыба, арка с лапой.
Перед в -Y, пол z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
_src = (pathlib.Path(__file__).resolve().parent / 'kit_yard.py').read_text(); _src = _src[:_src.index('@K.prop(nodes=STUFF)\ndef court_1')]
exec(_src)
K = Kit('decor', K.colors)
def give(name, f):
    f.__name__ = name; K.prop(f)
for _n, _f in dict(d_den=yard_den, d_bed=yard_bed, d_bowl=yard_bowl, d_nest=nest, d_rug=rug, d_scratch=scratch, d_hoop=hoop, d_fountain=fountain, d_pup=snowpet, d_rack=rack, d_log=seat_log, d_stool=stool, d_wood=woodpile, d_bone=bone, d_tug=tug, d_rail=rail, d_ice=shards, d_bush=lambda m: bush(m, 1), d_mast=mast).items(): give(_n, (lambda g: lambda m: g(m))(_f))
@K.prop
def d_tent(m): tent(m)
@K.prop
def d_ground(m):
    """Пустой двор: ровное поле, по краям пухлый борт."""
    global away
    keep = away; away = lambda x, z, more=(): max(abs(x) - 27.2, abs(z - 49) - 45.5) + .5 * math.sin(x * .9 + 1.7 * math.sin(z * .6)); n0 = len(m.t); ground(m, (), .25, 1.5); away = keep
    for t in m.t[n0:]: t[0] = 'Path' if t[0] == 'Path2' else t[0]
@K.prop
def d_side(m):
    """Ограда по бокам и сзади, одна сетка."""
    for s in (-1, 1): [put(m, rail, s * 31.1, 18.9 + i * 9.3, 90, y=0) for i in range(9)]; [put(m, rail, s * x, 97.4, y=0) for x in (13.6, 23.5)]
def paw(m, at_, k, c='Gold', up=False):
    """Лапа-знак на стороне -Y."""
    x, y, z = at_; m.puff((x, y, z), (.95 * k, .3 * k, .78 * k), [c], 9, low=-.95, n=3); [m.puff((x + a * k, y, z + b * k), (.34 * k, .26 * k, .42 * k), [c], 7, low=-.95, n=3) for a, b in ((-1.05, .75), (-.38, 1.2), (.38, 1.2), (1.05, .75))]
def seesaw(m, tilt):
    for s in (-1, 1):
        m.beam((-1.7, s * 1.9, 0), (0, s * 1.9, 3.3), .7, .6, 'Log', bevel=.1); m.beam((1.7, s * 1.9, 0), (0, s * 1.9, 3.3), .7, .6, 'Log2', bevel=.1); m.ball((0, s * 2.35, 3.2), .55, 'Gold')
    log(m, (0, -2.2, 3.2), (0, 2.2, 3.2), .42)
    n0 = len(m.t)
    for y, c in ((-1.05, 'Log2'), (0, 'Log'), (1.05, 'Log2')): m.box((0, y, 0), (17.6, 1.0, .5), c, bevel=.1)
    for s in (-1, 1):
        m.box((s * 7.2, 0, .3), (3.6, 3.5, .3), 'Red', bevel=.08); m.box((s * 7.2, 0, .47), (2.7, 2.6, .1), 'Cream', bevel=.02); m.box((s * 8.75, 0, 0), (.4, 3.6, .8), 'Gold', bevel=.08); m.box((s * 4.4, 0, .3), (.5, 3.4, .22), 'Blue', bevel=.04)
        m.cyl((s * 5.2, -1.2, .2), (s * 5.2, -1.2, 1.6), .2, .2, 'Log', 6); m.cyl((s * 5.2, 1.2, .2), (s * 5.2, 1.2, 1.6), .2, .2, 'Log', 6); m.cyl((s * 5.2, -1.5, 1.6), (s * 5.2, 1.5, 1.6), .24, .24, 'Red2', 6)
    m.turn(n0, (0, tilt, 0), (0, 0, 3.75))
@K.prop
def d_seesaw(m): seesaw(m, 20)
@K.prop
def d_seesaw0(m): seesaw(m, -20)
@K.prop
def d_slide(m):
    """Ледяная горка: сзади лесенка, наверху площадка с аркой, вперёд голубой жёлоб с трамплинчиком."""
    H = 6.2
    for x in (-2.3, 2.3):
        for y in (1.2, 5.2): m.cyl((x, y, 0), (x, y, H + (3.6 if y < 2 else 1.6)), .42, .36, 'Log', 8, bevel=.06); m.puff((x, y, H + (3.6 if y < 2 else 1.6)), (.6, .6, .45), ['Snow'], 8, low=-.2, n=2)
    for i in range(5): m.box((0, 1.4 + .9 * i, H - .2), (5.0, .82, .4), ('Log2', 'Log')[i % 2], bevel=.06)
    m.cyl((-2.3, 1.2, H + 3.2), (2.3, 1.2, H + 3.2), .3, .3, 'Red', 7); [m.net([[A(x - .75, 1.05, H + 3.1), A(x + .75, 1.05, H + 3.1)][::-1], [A(x - .02, 1.05, H + 1.7), A(x + .02, 1.05, H + 1.7)][::-1]], ('Gold', 'Cream', 'Blue')[i], 'fl%d' % i) for i, x in enumerate((-1.5, 0, 1.5))]
    [m.net([[A(x + .75, 1.1, H + 3.1), A(x - .75, 1.1, H + 3.1)][::-1], [A(x + .02, 1.1, H + 1.7), A(x - .02, 1.1, H + 1.7)][::-1]], ('Gold', 'Cream', 'Blue')[i], 'fb%d' % i) for i, x in enumerate((-1.5, 0, 1.5))]
    for s in (-1, 1): m.cyl((s * 2.3, 1.2, H + 1.3), (s * 2.3, 5.2, H + 1.3), .2, .2, 'Rope2', 6); m.beam((s * 1.7, 9.4, 0), (s * 1.7, 5.5, H), .5, .4, 'Log', bevel=.05)
    for i in range(6): u = (i + .5) / 6; m.box((0, 9.4 - 3.9 * u, H * u), (3.6, .8, .34), 'Log2', bevel=.05)
    U = np.linspace(0, 1, 13); P = [(1.1 - 14.0 * u, .55 + (H - .45) * (1 - u) ** 1.7 + (.9 * ((u - .82) / .18) ** 2 if u > .82 else 0)) for u in U]
    sec = [(-2.35, 1.5), (-2.0, 1.75), (-1.75, 1.4), (-1.5, .35), (-.8, 0), (.8, 0), (1.5, .35), (1.75, 1.4), (2.0, 1.75), (2.35, 1.5)]
    top = [[A(x, y, z + h) for x, h in sec] for y, z in P]; bot = [[A(x, y, z - .55) for x, _ in sec] for y, z in P]
    m.net(top, lambda i, j, c, v: 'Snow' if j in (0, 1, 7, 8) else ('Ice', 'Ice2')[(i + (j in (3, 4, 5))) % 2] if j != 4 else 'GlowIce' if i % 4 == 1 else 'Ice', 'ice'); m.net([r[::-1] for r in bot], 'Snow2', 'iceb')
    for j in (0, -1): r = [[t[j], b[j]] for t, b in zip(top, bot)]; m.net(r if j else [q[::-1] for q in r], 'Snow2', 'ices')
    m.net([bot[-1][::-1], top[-1][::-1]], 'Snow2', 'icee')
    for y, h in ((-3.2, 3.2), (-6.5, 1.6)): m.puff((0, y, 0), (2.5, 1.7, h * .8), ['Snow', 'Snow'], 9, low=0, n=3, wob=.1, seed=int(-y))
    for s in (-1, 1): drift(m, s * 2.6, 3.0, 1.7, 1.5, 1.0, 3 + s); drift(m, s * 2.6, -12.2, 1.3, 1.5, .9, 7 + s)
@K.prop
def d_tunnel(m):
    """Полосатый тоннель на обручах: внутрь ныряют мелкие, крупные суют морду."""
    n = 14; R = 3.1; L = 6.0; Y = np.linspace(-L, L, 13); ring = lambda y, r: [A(r * math.cos(math.pi * (j / n * 1.24 - .12)), y, 2.2 + r * math.sin(math.pi * (j / n * 1.24 - .12))) for j in range(n + 1)]
    rad = lambda i: R + (.12 if i % 2 == 0 else -.1)
    G = [ring(y, rad(i)) for i, y in enumerate(Y)]; I = [ring(y, rad(i) - .22) for i, y in enumerate(Y)]
    m.net(G, lambda i, j, c, v: ('Red', 'Cream', 'Gold', 'Cream')[i // 2 % 4], 'cloth'); m.net([r[::-1] for r in I], lambda i, j, c, v: ('Red2', 'Rope2')[i // 2 % 2], 'cloth2')
    for y in (-L, 0, L): q = ring(y, R + .22); [m.cyl(a, b, .3, .3, 'Log2', 6, group='round') for a, b in zip(q, q[1:])]
    m.box((0, 0, .1), (4.4, 2 * L, .2), 'Rope', bevel=.02)
    for y in (-L - .3,): paw(m, (0, y - .05, 5.9), .75)
    for s in (-1, 1): [drift(m, s * 3.2, y, 1.2, 1.5, .8, int(5 + y)) for y in (-4.5, 0, 4.4)]
@K.prop
def d_tree(m):
    """Дерево с полками: ствол в канате, полка пониже, полка наверху, над ней еловая шапка в снегу, на верёвке шарик."""
    m.cyl((0, 0, 0), (0, 0, .7), 3.2, 2.7, 'Log', 11, bevel=.14); m.puff((0, 0, .55), (2.7, 2.7, .4), ['Snow'], 11, low=0, n=2)
    for i in range(14): m.cyl((0, 0, .6 + .5 * i), (0, 0, 1.05 + .5 * i), 1.0, 1.0, ('Rope', 'Rope2')[i % 2], 10, bevel=.14, group='round')
    def shelf(x, y, z, r):
        m.cyl((x, y, z - .5), (x, y, z), r - .15, r, 'Log2', 14, bevel=.12); m.puff((x, y, z - .05), (r - .4, r - .4, .5), lambda i, j, p, v: 'Red' if v[2] < .9 else 'Red', 14, low=0, n=3); m.beam((0, 0, z - 2.6), (x * 1.15, y * 1.15, z - .5), .5, .5, 'Log', bevel=.06) if x or y else None
        for i in range(10): a = 2 * math.pi * i / 10; m.ball((x + r * math.cos(a), y + r * math.sin(a), z - .25), .26, 'Gold')
    shelf(-2.9, -1.0, 3.2, 2.6); shelf(0, 0, 7.6, 3.9)
    m.cyl((0, 2.9, 7.5), (0, 2.9, 14.2), .5, .4, 'Log', 8, bevel=.06)
    for z, r, h in ((12.6, 3.6, 2.6), (14.2, 2.7, 2.4), (15.7, 1.7, 2.3)): m.turned([(r * .55, z - .1), (r, z - .3, .32, -.25), (r * .62, z + h * .4, .12), (0, z + h)], ['Leaf', 'Leaf', 'Snow'], 12); 
    for i, T in enumerate([]): pass
    n0 = len(m.t)
    m.turn(n0); m.cyl((3.6, -1.0, 7.3), (3.6, -1.0, 4.3), .09, .09, 'Rope2', 5); m.ball((3.6, -1.0, 3.7), .75, 'Blue'); m.ball((3.6, -1.0, 3.7), (.8, .8, .22), 'Cream')
@K.prop
def d_fish(m):
    """Подушка-рыба: пухлая, полосатая, глаз закрыт. На неё падают животом."""
    m.puff((0, 0, .9), (4.3, 2.9, 1.5), lambda i, j, p, v: 'Fish2' if p[2] < .55 else ('Blue' if (p[0] + 9) % 2.2 < .9 and p[0] < 1.6 else 'Fish'), 22, low=-.62, n=6)
    for s in (-1, 1): m.puff((-5.0, s * 1.35, .9), (1.9, 1.25, .7), ['Blue'], 9, (0, 0, s * -32), low=-.8, n=4)
    m.puff((.2, -2.7, .6), (1.2, .9, .35), ['Blue'], 8, (0, 0, 20), low=-.8, n=3); m.puff((.2, 2.7, .6), (1.2, .9, .35), ['Blue'], 8, (0, 0, -20), low=-.8, n=3)
    for s in (-1, 1): [m.beam((2.45 + .3 * k, s * (1.35 + .1 * abs(k)), 2.12 - .12 * abs(k)), (2.75 + .3 * k, s * (1.35 + .1 * abs(k + 1)), 2.12 - .12 * abs(k + 1)), .2, .2, 'Nose', bevel=0) for k in (-2, -1, 0, 1)]; m.puff((3.3, s * 1.75, 1.35), (.5, .4, .3), ['Berry'], 7, low=-.6, n=2)
    m.puff((4.2, 0, 1.1), (.35, .7, .4), ['Berry'], 8, low=-.8, n=3)
@K.prop
def d_arch(m):
    """Арка с лампочками: столбы в красную полоску, дуга, наверху золотая лапа."""
    for s in (-1, 1):
        for i in range(7): m.cyl((s * 5.4, 0, i * 1.05), (s * 5.4, 0, i * 1.05 + 1.05), .66, .66, ('Red', 'Cream')[i % 2], 9, bevel=.05)
        m.ball((s * 5.4, 0, 7.6), .8, 'Gold'); drift(m, s * 5.4, 0, 1.7, 1.5, .9, 4 + s)
    n = 12; P = [A(-5.4 * math.cos(math.pi * i / n), 0, 7.2 + 3.7 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for a, b in zip(P, P[1:]): m.cyl(a, b, .42, .42, 'Log2', 7, group='round')
    for i, p in enumerate(P[1:-1]): (i != 5) and (m.cyl(p, p - A(0, .0, 1.0), .1, .1, 'Dark', 5), m.ball(p - A(0, 0, 1.35), .52, ('GlowWarm', 'Glow', 'GlowIce')[i % 3]))
    paw(m, (0, -.45, 10.6), 1.35)
@K.prop
def d_lamp(m):
    """Фонарь-снежинка на низком столбе."""
    m.cyl((0, 0, 0), (0, 0, .5), 1.0, .85, 'Stone', 9, bevel=.1); m.cyl((0, 0, .4), (0, 0, 5.0), .34, .28, 'Log', 8, bevel=.04); m.cyl((0, 0, 5.0), (0, 0, 5.3), .9, .9, 'Dark', 8, bevel=.06); m.puff((0, 0, 5.3), (.72, .72, 1.3), ['GlowWarm'], 8, low=0, n=3); m.lathe([(1.15, 6.5), (.9, 6.75), (0, 7.5)], ['Red', 'Snow'], sides=8)
    for i in range(4): a = math.pi * i / 2 + .78; m.cyl((.8 * math.cos(a), .8 * math.sin(a), 5.2), (.8 * math.cos(a), .8 * math.sin(a), 6.6), .1, .1, 'Dark', 5)
    m.ball((0, 0, 7.6), .28, 'Gold')
@K.prop
def d_bulbs(m):
    """Нить лампочек на 24, концы на высоте 9."""
    bulbs(m, (-12, 0, 9), (12, 0, 9), 1.9, 12); [(m.cyl((s * 12, 0, 0), (s * 12, 0, 9.2), .45, .36, 'Log', 8, bevel=.05), m.puff((s * 12, 0, 9.2), (.7, .7, .5), ['Snow'], 8, low=-.2, n=2), m.box((s * 12, 0, 8.2), (.95, .95, .3), 'Red', bevel=.05)) for s in (-1, 1)]
K.done()
