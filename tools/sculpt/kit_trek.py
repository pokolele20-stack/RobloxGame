"""Походы и стройка лагеря. Печь это наседка: топка у неё в брюхе, под крыльями греются яйца, на спине спят питомцы. Растёт из глиняного цыплёнка в курицу и в жар-птицу.
Карусель это йетёнок, который кружится: сперва держит на плечах жердь с двумя санками, потом сани висят на подоле его полосатого пончо, потом пончо становится крышей с резными зверями, а на ладонях катаются два питомца.
Столб похода держит рюкзаки: пустой крючок значит, что питомец в пути. Перед в -Y, пол z = 0. Игрок ростом 5,5."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
src = (pathlib.Path(__file__).resolve().parent / 'kit_camp.py').read_text().rsplit('K.done()', 1)[0]
camp = {'__file__': str(pathlib.Path(__file__).resolve().parent / 'kit_camp.py'), '__name__': 'camp'}
exec(compile(src, 'kit_camp.py', 'exec'), camp)
from props import *
face, tube, log, hoop, cone, icicles, plate, quilt, drift, gem, ngon, star, beast, flat, twist, pennant, hang, bulb, garland, lamp, sack, crate, window, prints, PAW, Rt, coil, wall = (camp[k] for k in 'face tube log hoop cone icicles plate quilt drift gem ngon star beast flat twist pennant hang bulb garland lamp sack crate window prints PAW Rt coil wall'.split())
pi, sin, cos = math.pi, math.sin, math.cos

K = Kit('trek', {'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#5E3626', 'Red': '#E8414F', 'Red2': '#A3264A', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Snow3': '#9DBFF0', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Iron': '#434D72',
    'Gold': '#FFC53A', 'Gold2': '#E08A20', 'Cream': '#FFF0D2', 'Rope': '#E6CB92', 'Ice': '#A6E6FF', 'Ice2': '#4FA9F0', 'Pine': '#36A468', 'Night': '#2C2458', 'Vio': '#8E5CF6', 'Pink': '#FF7DB8', 'Skin': '#7FA9EE', 'Clay': '#E98752', 'Clay2': '#B9553A', 'Teal': '#27BFA8', 'Steel': '#B8C8E8',
    'Glow': '#FFC45A', 'GlowIce': '#84F6F6', 'GlowFire': '#FF8F30'})
make = camp['make'] = K.make     # ready берёт палитру этого набора
K.make = lambda name, f, nodes: make(name, f, nodes) if name.startswith(('res_', 'pack')) else camp['ready'](name, f, nodes)

# ---------- печь-наседка ----------
def mouth(m, at, w, h, frame='Clay2', brick='Clay', deep=.8, n=9, seed=1):
    """Топка: тёмный свод, в нём жар и поленья, вокруг арка из кирпичей. at середина порога."""
    x, y, z = at; r = w / 2; P = [A(x - r, y, z)] + [A(x + r * cos(pi - pi * i / 8), y, z + h - r + r * sin(pi * i / 8)) for i in range(9)] + [A(x + r, y, z)]
    face(m, 'Night', [p + A(0, .02, 0) for p in P], A(0, -1, 0), 'mark'); q = [A(x, y - .06, z) + (p - A(x, y, z)) * A(.82, 1, .84) for p in P]; face(m, 'GlowFire', q, A(0, -1, 0), 'mark')
    q = [A(x, y - .12, z) + (p - A(x, y, z)) * A(.56, 1, .56) for p in P]; face(m, 'Glow', q, A(0, -1, 0), 'mark')
    for i in range(n):
        a = pi - pi * (i + .5) / n; R = r + w * .11; m.box((x + R * cos(a), y - deep * .35, z + h - r + R * sin(a)), (w * .19, deep, pi * R / n * .93), (brick, frame)[i % 2], rot=(0, -math.degrees(a), 0), bevel=0)
    for s in (1, -1):
        for i in range(max(1, int((h - r) / (w * .3)))): m.box((x + s * (r + w * .11), y - deep * .35, z + w * .15 + i * w * .3), (w * .19, deep, w * .27), (frame, brick)[i % 2], bevel=0)
    m.box((x, y - deep * .7, z / 2 + .1), (w * 1.5, deep * 2.0, z + .25), 'Stone', bevel=.08)
    for s in (1, -1): log(m, (x + s * w * .3, y - .25, z + .3), (x - s * w * .22, y - .35, z + h * .3), w * .07, 'Dark', 0, sides=5)

def nest(m, at, r, straw='Gold', seed=1):
    """Гнездо под яйцо: плетёный борт и солома. Яйцо ставит игра."""
    x, y, z = at; m.lathe([(r * .72, 0), (r * 1.0, r * .2), (r * 1.08, r * .42), (r * .82, r * .5), (r * .3, r * .3), (0, r * .3)], ['Log', 'Log2', 'Rope', straw, straw], at, sides=10, wob=.05, seed=seed)
    for i in range(7): a = 2 * pi * i / 7 + seed; b = a + .55; m.beam((x + r * .98 * cos(a), y + r * .98 * sin(a), z + r * .4), (x + r * 1.2 * cos(b), y + r * 1.2 * sin(b), z + r * (.5 + .1 * (i % 2))), r * .1, r * .1, ('Gold', 'Rope')[i % 2], bevel=0)

def eye(m, at, r, out, half=False):
    """Глаз наседки: круглый, с бликом; half: прикрыт веком, дремлет."""
    o = A(*at); n = unit(A(*out)); plate(m, 'Night', [ngon(9, r)], o, n, r * .35, inset=.8)
    if half: plate(m, 'Cream', [[(-r * 1.15, 0), (r * 1.15, 0), (r * .9, r * .75), (0, r * 1.15), (-r * .9, r * .75)]], o, n, r * .5, inset=.85)
    else: plate(m, 'Snow', [ngon(6, r * .34, -r * .3, r * .35)], o + n * r * .33, n, r * .1)

def feather(m, a, d, l, w, cols, out=(0, -1, 0), t=.35, eyed=None):
    """Перо от точки a в сторону d: широкий лист с жилкой. eyed: цвет глазка на конце."""
    a, d = A(*a), unit(A(*d)); n = unit(A(*out) - d * (A(*out) @ d)); x = np.cross(d, n); T = [(0, .3), (.3, .72), (.62, 1.0), (.84, .82), (1.0, .0)]; F = [[a + d * l * u + x * s * w * k / 2 for u, k in T] for s in (1, -1)]; mid = [a + d * l * u + n * t for u, k in T]
    for s, E in ((1, F[0]), (-1, F[1])):
        for i in range(4):
            q = [E[i], E[i + 1], mid[i + 1], mid[i]] if np.linalg.norm(E[i + 1] - mid[i + 1]) > .01 else [E[i], mid[i + 1], mid[i]]; c = cols[min(i, len(cols) - 1)]; c = c if s > 0 or isinstance(c, str) else c; face(m, c[0 if s > 0 else 1] if isinstance(c, tuple) else c, q, n + x * s * .3, 'feather')
        face(m, cols[0][0] if isinstance(cols[0], tuple) else cols[0], [E[0], E[1], E[2], E[3], a + d * l, a + d * l * .3], -n, 'feather')
    if eyed: o = a + d * l * .7 + n * t * .8; plate(m, 'Night', [ngon(8, w * .3)], o, n, .14, d); plate(m, eyed, [ngon(8, w * .19)], o + n * .13, n, .12, d)

@K.prop(nodes={'Head': (0, -2.4, 5.2)})
def stove_1(m):
    """Глиняный цыплёнок ростом с игрока: брюхо топка, вместо хохолка труба, под боком одно гнездо."""
    m.lathe([(2.9, 0), (3.5, 1.2), (3.55, 2.6), (3.0, 4.2), (2.2, 5.3), (0, 5.9)], ['Clay2', 'Clay', 'Clay', 'Clay', 'Clay'], sides=12, wob=.03, seed=3)
    for i in range(9): a = 2 * pi * i / 9 + .2; m.stone((3.3 * cos(a), 3.3 * sin(a), .3), (.85, .7, .6), ('Stone', 'Stone2')[i % 2], i, 11, flat=-.5) if abs(cos(a)) > .45 or sin(a) > 0 else None
    mouth(m, (0, -3.55, .55), 2.5, 2.5, n=7, deep=.9)
    n0 = len(m.t); m.puff((0, -.9, 6.3), (2.25, 2.1, 1.95), ['Clay'], 11, low=-.75, n=5, wob=.02)
    m.lathe([(.78, 0), (.62, .55), (0, 1.35)], ['Gold', 'Gold2'], (0, -2.6, 6.0), (90, 0, 0), 6)
    for s in (1, -1): eye(m, (s * 1.12, -2.55, 6.75), .42, (s * .5, -1, .1)); plate(m, 'Clay2', [ngon(7, .4)], (s * 1.55, -2.25, 5.9), (s * .75, -1, 0), .08)
    m.on(n0, 'Head')
    tube(m, [(0, .5, 7.4), (.1, .6, 9.0), (-.1, .7, 10.4)], [.62, .6, .7], 'Iron', 7, 'Night'); hoop(m, (.1, .6, 8.9), (0, 0, 1), .76, .3, 'Steel', 7); [m.beam((-.1 + .5 * a, .7, 10.2), (-.1 + .5 * a, .7, 11.1), .16, .16, 'Iron', up=(0, 1, 0), bevel=0) for a in (1, -1)]; m.lathe([(0, 0), (1.05, .02), (.1, .65)], ['Iron'], (-.1, .7, 10.95), sides=7); drift(m, (-.1, .7, 11.4), (.75, .75, .4), 2)
    for s in (1, -1): feather(m, (s * 3.0, -1.0, 3.9), (s * .35, .75, -.75), 2.7, 1.9, ['Clay2', 'Clay', 'Clay2', 'Clay2'], (s, -.2, .2), .4)
    for i, x in enumerate((-.7, 0, .7)): feather(m, (x * .8, 2.6, 4.2), (x * .5, 1, .9), 2.3, 1.1, ['Clay2', 'Red', 'Red', 'Red2'], (0, -.6, 1), .25)
    nest(m, (4.9, -2.0, 0), 1.55); drift(m, (-4.0, 1.2, 0), (1.9, 2.2, 1.2), 5); drift(m, (3.4, 2.8, 0), (2.4, 1.8, 1.3), 6)
    for i, (x, z) in enumerate(((-4.9, .55), (-3.9, .55), (-4.4, 1.35))): log(m, (x, -3.4, z), (x, -1.2, z), .5, ('Log', 'Log2')[i % 2], 0, sides=6)

# узлы кроме головы: наседка раскладывается из мешка, как книжка (сцена возвращения шара)
@K.prop(nodes={'Head': (0, -3.6, 9.0), 'Wing1': (4.7, -2.6, 5.4), 'Wing2': (-4.7, -2.6, 5.4), 'Tail': (0, 5.2, 5.4), 'Pipe': (0, 7.2, 0), 'Nest1': (6.6, -4.4, 0), 'Nest2': (-6.6, -4.4, 0)})
def stove_2(m):
    """Белёная наседка: распушилась на двух гнёздах, на спине лежанка с красным одеялом, хвост-веер прикрывает трубу."""
    white = lambda i, j, p, v: 'Cream' if v[2] > -.1 else 'Rope'
    m.lathe([(5.0, 0), (5.5, .5), (5.3, 1.1)], ['Stone2', 'Stone'], sides=14, wob=.04)
    m.puff((0, .4, 1.0), (6.0, 6.2, 7.4), white, 16, low=0, n=6, wob=.02, seed=2)
    m.puff((0, -3.2, 5.0), (3.9, 3.4, 4.0), white, 12, low=-.6, n=5)                                          # грудь и шея
    n0 = len(m.t); m.puff((0, -4.0, 10.0), (2.75, 2.55, 2.5), white, 12, low=-.8, n=6)
    m.lathe([(.95, 0), (.8, .7), (0, 1.75)], ['Gold', 'Gold2'], (0, -6.2, 9.6), (90, 0, 0), 6)
    for s in (1, -1): eye(m, (s * 1.45, -6.05, 10.6), .55, (s * .55, -1, .15), True); m.ball((s * .55, -6.7, 8.2), (.5, .42, .85), 'Red'); plate(m, 'Pink', [ngon(8, .52)], (s * 2.0, -5.55, 9.3), (s * .8, -1, -.1), .08)
    for i, (y, z, r) in enumerate(((-5.4, 12.5, .95), (-4.0, 13.2, 1.2), (-2.5, 12.7, 1.0))): m.ball((0, y, z), (.55, r * .85, r), 'Red')
    m.on(n0, 'Head')
    mouth(m, (0, -6.55, 1.3), 3.6, 3.9, deep=1.5)
    for s in (1, -1):                                                                                          # крылья: снизу длинные синие, сверху красное плечо
        n0 = len(m.t)
        for r_, (z, x, l, w, c) in enumerate(((2.9, 6.1, 7.6, 2.3, 'Blue2'), (4.5, 5.8, 6.6, 2.3, 'Blue'), (6.1, 5.0, 5.4, 2.4, 'Red'))):
            for q in range(3): feather(m, (s * (x - q * .25), -3.6 + q * .5 + r_ * .3, z + q * .75), (s * (.1 - .05 * r_), 1, -.2 + q * .16), l - q * .5, w, [(c, c), (c, c), (c, c), 'Cream'], (s, -.1, .3 + .12 * r_), .5)
        m.puff((s * 4.7, -2.7, 5.9), (1.7, 2.1, 2.2), ['Red'], 9, (0, s * 20, 0), low=-.7, n=4); m.on(n0, 'Wing1' if s > 0 else 'Wing2'); n0 = len(m.t)
        nest(m, (s * 6.6, -4.4, 0), 2.0, seed=s + 2); m.on(n0, 'Nest1' if s > 0 else 'Nest2')
    n0 = len(m.t)
    for i in range(7): t = (i - 3) / 3; feather(m, (t * 1.8, 5.0, 5.6), (t * .85, .42, 1.1 - .22 * abs(t)), 7.4 - 1.0 * abs(t), 2.4, [('Blue2', 'Blue'), ('Blue', 'Blue2'), ('Blue', 'Blue2'), ('Red', 'Red2')], (0, -1, .4), .5)
    m.on(n0, 'Tail'); n0 = len(m.t); tube(m, [(0, 7.0, 3.5), (0, 7.2, 9), (0, 7.4, 14.6)], [1.35, 1.2, 1.15], lambda i, j: ('Stone', 'Stone2')[(i + j) % 2], 7, 'Night'); m.box((0, 7.4, 14.9), (3.2, 3.2, .8), 'Stone2', bevel=.15); drift(m, (0, 7.4, 15.2), (1.3, 1.3, .5), 3); m.on(n0, 'Pipe')
    quilt(m, lambda u, v: (-3.4 + 6.8 * u, -.9 + 5.0 * v, 8.75 - 1.4 * (2 * u - 1) ** 2 - .6 * (v - .3) ** 2), (0, 0, 1), 5, 4, .7, 'Red', 'Red2', 4, .2, .5, group='cloth')
    for s in (1, -1): m.puff((s * 1.8, -.5, 8.8), (1.4, .75, .8), ['Snow'], 8, low=-.3)
    for i, (x, y, a, b, c) in enumerate(((-6.4, 3.0, 2.6, 3.4, 1.8), (6.5, 3.2, 2.4, 3.0, 1.6), (0, 9.0, 4.0, 1.8, 1.7))): drift(m, (x, y, 0), (a, b, c), i + 7)

@K.prop(nodes={'Head': (0, -4.6, 11.4)})
def stove_3(m):
    """Жар-птица в изразцах: хвост с огненными глазками встаёт над всем лагерем, крылья легли двумя лежанками, под грудью четыре гнезда."""
    tile = lambda i, j, p, v: 'Cream' if v[2] > .82 else (('Blue', 'Cream'), ('Cream', 'Red'), ('Teal', 'Cream'), ('Cream', 'Blue'))[i % 4][(j // 2) % 2] if i > 0 else 'Blue2'
    m.lathe([(7.2, 0), (7.6, .6), (7.0, 1.4)], ['Stone2', 'Stone'], sides=16, wob=.03); m.lathe([(7.05, 1.4), (7.2, 1.7), (6.9, 2.1)], ['Gold', 'Gold2'], sides=16)
    m.puff((0, .4, 1.6), (6.9, 6.9, 8.6), tile, 20, low=0, n=8, seed=2)
    m.puff((0, -4.0, 6.0), (4.5, 3.9, 5.2), lambda i, j, p, v: ('Red', 'Red', 'GlowFire', 'Gold', 'Gold')[min(4, i)] if (i + j) % 2 else ('Red2', 'Red', 'Gold', 'Gold', 'Cream')[min(4, i)], 14, low=-.6, n=5)
    n0 = len(m.t); m.puff((0, -4.9, 12.6), (3.1, 2.9, 2.9), lambda i, j, p, v: 'Red' if i < 2 else 'Gold' if i < 3 else 'Cream', 12, low=-.8, n=6)
    m.lathe([(1.15, 0), (.95, .9), (0, 2.1)], ['Gold', 'Gold2'], (0, -7.4, 12.2), (90, 0, 0), 6)
    for s in (1, -1): plate(m, 'Cream', [ngon(9, .95)], (s * 1.6, -7.15, 13.3), (s * .55, -1, .15), .15); eye(m, (s * 1.62, -7.3, 13.3), .66, (s * .55, -1, .15)); m.ball((s * .62, -7.9, 10.7), (.55, .45, .95), 'Red')
    for i in range(5): t = (i - 2) / 2; p = A(t * 1.5, -4.6, 15.2 - .4 * abs(t)); q = p + A(t * 1.6, .3, 3.0 - .8 * abs(t)); tube(m, [p, (p + q) / 2 + A(0, 0, .2), q], [.3, .24, .16], 'Gold', 5, None); m.ball(q, .62 if i != 2 else .8, ('GlowIce', 'Red', 'GlowFire', 'Red', 'GlowIce')[i])
    m.turn(n0, (0, 0, 0), (0, .3, .3), 1.22, (0, -4.6, 11.0)); m.on(n0, 'Head')
    mouth(m, (0, -8.0, 1.7), 4.6, 5.0, 'Gold2', 'Gold', deep=1.7, n=11)
    for s in (1, -1):
        for r_, (z, x, l, w, c) in enumerate(((4.0, 7.2, 9.4, 2.7, 'Blue2'), (5.8, 6.8, 8.2, 2.7, 'Teal'), (7.6, 6.0, 6.8, 2.8, 'Red'))):
            for q in range(3): feather(m, (s * (x - q * .25), -4.0 + q * .6 + r_ * .4, z + q * .85), (s * (.34 - .1 * r_), 1, -.06 + q * .16), l - q * .6, w, [(c, c), (c, c), (c, c), 'Gold'], (s, -.1, .45 + .12 * r_), .5)
        m.puff((s * 5.6, -3.0, 7.6), (2.1, 2.4, 2.6), ['Red', 'Gold'], 10, (0, s * 20, 0), low=-.7, n=4, border=(3,))
        m.puff((s * 9.8, 2.2, 0), (3.2, 4.4, 3.6), ['Snow2', 'Cream'], 11, low=0, n=4, border=(1,)); quilt(m, lambda u, v, s=s: (s * 9.8 - 2.7 + 5.4 * u, -1.4 + 7.2 * v, 3.8 - .8 * (2 * u - 1) ** 2 - .8 * (2 * v - 1) ** 2), (0, 0, 1), 4, 5, .7, 'Red' if s > 0 else 'Blue', 'Red2' if s > 0 else 'Blue2', 5 + s, .2, .6, group='cloth')
        nest(m, (s * 7.6, -7.0, 0), 1.9, seed=s + 2); nest(m, (s * 11.4, -5.0, 0), 1.9, seed=s + 5)
    for i in range(6): t = (i - 2.5) / 2.5; feather(m, (t * 2.4, 6.4, 7.4), (t * .9, .25, 1.2 - .42 * abs(t)), 10.5, 3.0, [('Red2', 'Red'), ('Red', 'Red2'), ('GlowFire', 'Red'), ('Gold', 'Gold2')], (0, -1, .3), .6)
    for i in range(9): t = (i - 4) / 4; feather(m, (t * 2.8, 7.1, 6.8), (t * 1.12, .3, 1.35 - .62 * abs(t)), 17.0 - 2.6 * abs(t), 3.9, [('Blue2', 'Blue2'), ('Blue', 'Blue2'), ('Teal', 'Blue'), ('Gold', 'Gold2')], (0, -1, .3), .7, 'GlowFire' if i % 2 else 'GlowIce')
    tube(m, [(0, 9.2, 0), (0, 9.4, 8), (0, 9.6, 16.8)], [1.9, 1.6, 1.4], lambda i, j: ('Stone', 'Stone2')[(i + j) % 2], 8, 'Night')
    quilt(m, lambda u, v: (-3.6 + 7.2 * u, -.6 + 5.4 * v, 10.6 - 1.3 * (2 * u - 1) ** 2 - .8 * (v - .3) ** 2), (0, 0, 1), 5, 4, .7, 'Red', 'Red2', 4, .2, .5, group='cloth')
    for i, (x, y, a, b, c) in enumerate(((-8.0, 7.5, 3.4, 2.6, 2.0), (8.2, 7.5, 3.4, 2.6, 2.0), (0, 11.4, 4.4, 1.8, 2.0))): drift(m, (x, y, 0), (a, b, c), i + 7)

# ---------- карусель на йетёнке ----------
def yeti(m, k=1.0, arms=((6, 0, 9),), bone='Body', elbow=.38, legs=True, lift=0.0):
    """Йетёнок ростом 8k без шапки: белая шерсть прядями, голубое лицо, два зуба, тяжёлые ступни. arms: куда тянутся ладони (правая; левая зеркально). Лицо в -Y."""
    n0 = len(m.t); fur = lambda i, j, p, v: ('Snow2', 'Snow', 'Snow')[min(2, i)]
    for s in (1, -1) if legs else ():
        tube(m, [(s * 1.35, .1, 2.6), (s * 1.55, 0, .8)], [1.35, 1.25], 'Snow2', 8, None); m.puff((s * 1.6, -.75, 0), (1.35, 1.95, 1.0), ['Skin'], 9, low=0, n=3)
        for i in (-1, 0, 1): m.ball((s * 1.6 + i * .8, -2.55 + abs(i) * .25, .42), (.45, .5, .45), 'Skin')
    for i, (z, r, r2) in enumerate(((1.4, 3.35, 2.8), (2.8, 3.05, 2.4), (4.2, 2.6, 2.0))): m.turned([(r, z, .28, -.35), (r * .98, z + .9), (r2, z + 2.0)], fur, 18)      # три яруса шерсти
    m.puff((0, 0, 4.6), (2.35, 2.1, 1.9), ['Snow'], 12, low=0, n=3)
    head = len(m.t); m.turned([(2.55, 5.3, .3, -.3), (2.75, 6.1), (2.6, 7.2), (1.9, 8.15), (0, 8.5)], 'Snow', 18)                                # голова
    plate(m, 'Skin', [[(-1.5, .9), (-.8, 1.35), (0, 1.05), (.8, 1.35), (1.5, .9), (1.6, 0), (1.1, -.95), (0, -1.25), (-1.1, -.95), (-1.6, 0)]], (0, -2.3, 6.55), (0, -1, .06), .5, inset=.86)
    for s in (1, -1):
        o = (s * .72, -2.82, 6.95); plate(m, 'Snow', [ngon(9, .5, k=1.12)], o, (s * .14, -1, .05), .12); plate(m, 'Night', [ngon(8, .27, -s * .06, -.02, 1.15)], A(*o) + A(s * .01, -.12, 0), (s * .14, -1, .05), .08); m.ball((s * .72 - s * .02, -3.05, 7.1), .1, 'Snow')
        m.ball((s * 1.32, -2.62, 6.15), (.32, .2, .22), 'Pink')
    m.ball((0, -2.95, 6.45), (.34, .3, .26), 'Ice2')
    plate(m, 'Night', [[(-.8, .12), (.8, .12), (.62, -.35), (0, -.58), (-.62, -.35)]], (0, -2.75, 5.95), (0, -1, -.1), .1)
    plate(m, 'Pink', [[(-.4, -.25), (.4, -.25), (.2, -.48), (-.2, -.48)]], (0, -2.84, 5.95), (0, -1, -.1), .06)
    for s in (1, -1): cone(m, (s * .45, -2.9, 6.08), (s * .43, -2.95, 5.62), .15, 'Snow')
    m.turn(head, at=(0, 0, lift))
    for x, y, z in arms:
        for s in (1, -1):
            a, b, c = A(s * 2.0, 0, 5.0), A(s * (2.0 + (x - 2.0) * .55), y * .5 - .2, 4.6 + (z - 4.6) * elbow), A(s * x, y, z); tube(m, [a, b, c], [1.25, 1.35, 1.0], 'Snow', 9, None)
            d = unit(c - b); m.ball(c + d * .35, .98, 'Skin')
    m.turn(n0, k=k); m.on(n0, bone)

def bobble(m, at, r, rim=True, h=2.4, bone='Body', bands=('Red', 'Cream', 'Red', 'Cream'), seed=1):
    """Вязаная шапка с помпоном: отворот с рубчиком, полосы, шар. at низ отворота."""
    n0 = len(m.t); x, y, z = at; m.turned([(r * .96, 0, .05 * r), (r * 1.1, .12 * h, .05 * r), (r * 1.1, .34 * h, .05 * r), (r * .96, .44 * h, .05 * r)], lambda i, j, p, v: 'Snow' if j % 2 else 'Snow2', 24)
    R = [(r * .95, .44 * h), (r * .9, .66 * h), (r * .74, .9 * h), (r * .48, 1.1 * h), (r * .16, 1.2 * h)]; m.lathe(R, list(bands), sides=14); m.stone((0, 0, 1.36 * h), (r * .4, r * .4, r * .4), 'Snow', seed, 26, flat=-9)
    m.turn(n0, at=at); m.on(n0, bone)

def sled(m, at, yaw, k=1.0, color='Red', bone='Spin', rope=None):
    """Санки-сиденье. Перед в сторону yaw, rope: точка, где сходятся верёвки."""
    n0 = len(m.t)
    for s in (1, -1):
        tube(m, [(s * .95, 1.9, .3), (s * .95, -1.4, .22), (s * .95, -2.3, .6), (s * .95, -2.5, 1.25), (s * .95, -2.1, 1.6)], [.17] * 5, 'Gold', 5); m.box((s * .95, .1, .62), (.24, 2.6, .6), 'Dark', bevel=0)
    for i in range(3): m.box((-.8 + .8 * i, 0, 1.02), (.74, 3.7, .26), color, bevel=.05)
    m.box((0, 1.75, 1.75), (2.3, .3, 1.5), color, rot=(-14, 0, 0), bevel=.08, taper=(.8, 1)); plate(m, 'Cream', PAW, (0, 1.72, 1.8), (0, 1, .2), .1, k=.48); m.puff((0, .4, 1.1), (1.0, 1.3, .42), ['Cream'], 8, low=0, n=2)
    m.turn(n0, (0, 0, yaw), at, k)
    if rope is not None:
        R = rotm(0, 0, yaw)
        for p in ((-1.0, -1.7, .9), (1.0, -1.7, .9), (-1.05, 1.8, 2.3), (1.05, 1.8, 2.3)): q = A(*at) + R @ (A(*p) * k); m.cyl(q, rope, .09, .09, 'Rope', 4); m.ball(q, .17, 'Gold')
    m.on(n0, bone)

def rider(m, kind, at, yaw, k, bone, cloth='Red', top=None):
    """Резной зверь карусели: толстый бочонок, согнутые в прыжке ноги, попона, шест сквозь спину. top: до какой высоты шест."""
    n0 = len(m.t); wood = {'wolf': 'Ice2', 'bear': 'Clay', 'stag': 'Cream'}[kind]; m.puff((0, .2, 2.7), (1.25, 2.35, 1.3), [wood], 10, low=-.95, n=5)
    for s in (1, -1):
        for y, a in ((-1.5, -.9), (1.7, .9)): tube(m, [(s * .8, y, 2.3), (s * .95, y + a, 1.3), (s * .9, y + a * .7, .3)], [.5, .38, .34], wood, 7, None); m.ball((s * .9, y + a * .7 - .1, .25), (.42, .52, .34), 'Gold')
    n1 = len(m.t); beast(m, kind, (0, 0, 0), (-6, 0, 0), .86, wood=wood, light='Cream' if kind != 'stag' else 'Snow', mane=cloth, more=kind != 'stag', nape=wood); m.turn(n1, at=(0, -2.3, 4.0)); tube(m, [(0, -1.4, 3.1), (0, -2.1, 3.9)], [1.0, .8], wood, 8, None)
    quilt(m, lambda u, v: (1.42 * (2 * u - 1), -.9 + 2.1 * v, 4.05 - 1.35 * (2 * u - 1) ** 2), (0, 0, 1), 4, 2, .16, cloth, 'Gold', 3, .05, .2, group='cloth'); m.puff((0, .2, 4.0), (.75, .95, .5), ['Cream'], 8, low=0, n=2)
    tube(m, [(0, 2.3, 3.0), (0, 3.2, 3.9), (0, 3.7, 3.3)], [.42, .5, .1], cloth, 6, None)
    m.turn(n0, (0, 0, yaw), at, k); x, y, z = at; m.cyl((x, y, z - .4), (x, y, top or 11), .17, .17, 'Gold', 6); m.on(n0, bone)

ringp = lambda r, a, z=0: A(r * cos(a), r * sin(a), z)
def lever(m, r, z, bone='Spin', a=0.0):
    """Жердь с хомутом: в неё впрягается питомец и крутит карусель."""
    n0 = len(m.t); log(m, ringp(1.5, a, z), ringp(r, a, z), .34, 'Log2', 1, sides=6); d = A(-sin(a), cos(a), 0); p = ringp(r - .6, a, z)
    for s in (1, -1): hoop(m, p + ringp(s * 0 + .1, a), ringp(1, a), .5, .4, 'Red', 7)
    m.on(n0, bone)

@K.prop(nodes={'Spin': (0, 0, 0)})
def wheel_1(m):
    """Йетёнок стоит на пне и держит на плечах жердь, на концах санки на верёвках. Крутится вместе с ними."""
    m.lathe([(3.3, 0), (2.9, .5), (2.75, 1.3), (2.6, 1.45)], ['Log', 'Log', 'Dark'], sides=11, wob=.05); m.lathe([(2.6, 1.45), (0, 1.5)], ['End'], sides=11); flat(m, 'Log2', [ngon(11, 1.7)], (0, 0, 1.5), (0, 0, 1), .02); flat(m, 'End', [ngon(11, 1.2)], (0, 0, 1.5), (0, 0, 1), .04)
    n0 = len(m.t); yeti(m, .92, arms=((4.4, -.2, 7.0),), bone='Spin'); m.turn(n0, at=(0, 0, 1.5)); bobble(m, (0, .1, 8.6), 2.15, h=2.3, bone='Spin'); n0 = len(m.t)
    tube(m, [(-8.6, .5, 8.1), (-4.2, .4, 8.25), (0, .9, 8.1), (4.2, .4, 8.25), (8.6, .5, 8.1)], [.36, .42, .46, .42, .36], 'Log2', 7); [hoop(m, (s * 8.1, .5, 8.1), (1, 0, 0), .52, .5, 'Red', 7) for s in (1, -1)]; m.on(n0, 'Spin')
    for s in (1, -1): sled(m, (s * 8.1, .3, 1.0), 0 if s > 0 else 180, 1.0, ('Blue', 'Red')[s > 0], rope=(s * 8.1, .5, 7.8))
    lever(m, 7.2, 2.6, a=pi / 2)
    for i, (a, r) in enumerate(((.8, 3.6), (2.5, 3.8), (4.2, 3.7), (5.4, 3.5))): drift(m, ringp(r, a), (1.5, 1.2, .8), i, rot=math.degrees(a) + 90)

def poncho(m, neck, z0, hem, z1, bands, n, fringe='Snow'):
    """Пончо разлетелось от вращения: полосы от шеи к подолу, на подоле зубцы и кисти. Снизу тёмная подкладка."""
    k = len(bands); f = lambda t: (neck + (hem - neck) * t, z0 + (z1 - z0) * t ** 2.2 + .12 * (z0 - z1) * sin(pi * t)); P = [f(i / k) for i in range(k + 1)]
    m.turned([(hem * .995, z1 - .5, .12), (hem * 1.02, z1 - .25, .12), *P[::-1]], lambda i, j, p, v: ('Gold', 'Gold')[min(i, 1)] if i < 2 else bands[k - 1 - (i - 2)], n); m.lathe([(hem * .99, z1 - .5), (neck, z0 - 1.0)], ['Red2'], sides=n)
    for i in range(n): a = 2 * pi * i / n; p = ringp(hem * 1.0, a, z1 - .45); m.cyl(p, p - A(0, 0, .85), .16, .3, fringe if i % 2 else 'Red', 5)
    for i in range(n // 2): a = 2 * pi * (2 * i + 1) / n; t = .62; r, z = f(t); face(m, ('Gold', 'Cream')[i % 2], [ringp(r - .75, a, z + .24 + .75 * (z0 - z1) / (hem - neck)), ringp(r, a + .6 / r, z + .16), ringp(r + .75, a, z + .16 - .75 * (z0 - z1) / (hem - neck)), ringp(r, a - .6 / r, z + .16)], A(0, 0, 1), 'mark')

def drumbase(m, r, h, n, cols=('Red', 'Blue')):
    """Расписная тумба: под ней прячется ось, на щитах лапы и звёзды."""
    m.lathe([(r * 1.06, 0), (r * 1.08, h * .1), (r * .97, h * .16), (r * .97, h * .84), (r * 1.08, h * .9), (r * 1.04, h), (0, h)], ['Gold2', 'Gold', 'Cream', 'Gold', 'Gold2', 'Log2'], sides=n, spin=.5)
    for i in range(n):
        a = 2 * pi * i / n; w = 2 * r * math.tan(pi / n) * .36; o = ringp(r * .97 * cos(pi / n) + .02, a, h * .5); d = ringp(1, a); plate(m, cols[i % 2], [[(-w, -h * .25), (w, -h * .25), (w, h * .25), (-w, h * .25)]], o, d, .14); plate(m, 'Cream', PAW if i % 2 else star(5, .62, .3), o + d * .12, d, .12, k=h * .24)

@K.prop(nodes={'Spin': (0, 0, 0)})
def wheel_2(m):
    """Йетёнок подрос и кружится в полосатом пончо, руки в стороны. С подола свисают четверо саней."""
    m.lathe([(5.0, 0), (5.0, .6), (0, .65)], ['Stone2', 'Stone'], sides=16); drumbase(m, 3.6, 2.7, 10)
    n0 = len(m.t); yeti(m, 1.25, arms=((6.0, -.3, 7.9),), bone='Spin', elbow=.62, lift=.9); m.turn(n0, at=(0, 0, 2.7)); bobble(m, (0, .1, 13.5), 2.85, h=2.9, bone='Spin'); n0 = len(m.t)
    poncho(m, 2.7, 9.9, 8.4, 8.5, ('Red', 'Cream', 'Blue', 'Cream', 'Red'), 24)
    for i in range(8): a = 2 * pi * (i + .5) / 8; bulb(m, ringp(8.75, a, 8.4), .3, ('Glow', 'GlowIce')[i % 2])
    m.on(n0, 'Spin')
    for i in range(4): a = 2 * pi * i / 4 + pi / 4; p = ringp(7.7, a); sled(m, (p[0], p[1], .9), math.degrees(a), 1.05, ('Red', 'Blue', 'Teal', 'Vio')[i], rope=(p[0], p[1], 8.2))
    lever(m, 7.4, 2.2, a=pi / 2)
    for i in range(5): a = 2 * pi * i / 5 + .4; drift(m, ringp(5.4, a), (1.8, 1.2, .8), i, rot=math.degrees(a) + 90)

@K.prop(nodes={'Spin': (0, 0, 0), **{f'Seat{i + 1}': (0, 0, 0) for i in range(6)}})
def wheel_3(m):
    """Огромный йети кружится посреди лагеря: пончо стало крышей с гирляндами, под ней скачут шесть резных зверей, на каждой ладони корзина, где катается питомец."""
    m.lathe([(12.6, 0), (12.8, .5), (12.6, 1.1), (12.0, 1.4), (0, 1.45)], ['Stone2', 'Blue2', 'Gold', 'Log2'], sides=28)
    for i in range(14): a = 2 * pi * i / 14; bulb(m, ringp(12.85, a, .8), .3, ('Glow', 'Snow')[i % 2]); face(m, ('Cream', 'Red')[i % 2], [ringp(4.2, a, 1.5), ringp(11.6, a, 1.5), ringp(11.6, a + 2 * pi / 14, 1.5), ringp(4.2, a + 2 * pi / 14, 1.5)], A(0, 0, 1))
    n0 = len(m.t); drumbase(m, 4.8, 5.2, 12, ('Red', 'Teal')); m.turn(n0, at=(0, 0, 1.45)); m.on(n0, 'Spin')
    n0 = len(m.t); yeti(m, 1.85, arms=((6.7, -.4, 8.6),), bone='Spin', elbow=.66, lift=.9); m.turn(n0, at=(0, 0, 6.4)); bobble(m, (0, .15, 22.4), 4.25, h=4.4, bone='Spin', bands=('Red', 'Cream', 'Blue', 'Red')); n0 = len(m.t)
    poncho(m, 4.0, 17.1, 12.4, 14.4, ('Red', 'Cream', 'Teal', 'Cream', 'Red', 'Gold', 'Red'), 32)
    for i in range(16): a = 2 * pi * (i + .5) / 16; bulb(m, ringp(12.9, a, 14.2), .38, ('Glow', 'GlowIce', 'GlowFire', 'GlowIce')[i % 4])
    for i in range(6): a, b = 2 * pi * i / 6, 2 * pi * (i + 1) / 6; garland(m, ringp(11.6, a, 13.9), ringp(11.6, b, 13.9), 1.5, 5, .34, i)
    for s in (1, -1): x = s * 13.1; m.lathe([(1.3, 0), (2.1, .5), (2.3, 1.5), (1.8, 1.55), (1.4, .7), (0, .7)], ['Log', 'Log2', 'Rope', 'Red', 'Red'], (x, -.8, 23.3), sides=10); tube(m, [(s * 11.3, -.8, 24.7), (x, -.8, 27.2), (s * 14.9, -.8, 24.7)], [.2, .2, .2], 'Rope', 5)
    m.on(n0, 'Spin')
    for i in range(6): a = 2 * pi * i / 6 + pi / 6; p = ringp(8.9, a); rider(m, ('wolf', 'stag', 'bear')[i % 3], (p[0], p[1], 2.4 + .9 * (i % 2)), math.degrees(a) + 180, 1.08, f'Seat{i + 1}', ('Red', 'Blue', 'Vio')[i % 3], 14.6)
    for i in range(6): a = 2 * pi * i / 6 + .3; drift(m, ringp(13.4, a), (2.4, 1.2, .9), i, rot=math.degrees(a) + 90)

# ---------- вещи похода ----------
def pack(m, full):
    """Рюкзак питомца: нуль на спине между лопатками, вещь стоит на +Z, к хвосту +Y. Ширина 2, в игре умножается на рост зверя. full: набит так, что клапан не сходится."""
    w, h, b = (1.28, 2.5, .34) if full else (1.0, 1.75, .22); c = 'Red'
    m.puff((0, 0, h * .46), (w, w * .86, h * .56), lambda i, j, p, v: 'Red2' if i == 0 else c, 12, low=-.82, n=5, wob=.09 if full else .03, seed=4)
    for s in (1, -1): m.puff((s * w * .98, .05, h * .33), (.36, .52, .5), ['Blue', 'Cream'], 8, low=-.8, n=4, border=(3,)); tube(m, [(s * w * .5, -w * .8, h * .8), (s * w * .66, -w * 1.05, h * .4), (s * w * .7, -w * .85, 0), (s * w * .86, -w * .3, -.42), (s * w * .8, w * .2, -.2)], [.13] * 5, 'Cream', 5)
    m.puff((0, 0, h * .72), (w * .92, w * .84, h * .3), ['Cream'], 10, (10 if full else 0, 0, 0), low=.0, n=3); plate(m, 'Red', PAW, (0, w * .84, h * .42), (0, 1, .1), .1, k=.42 * w)
    for s in (1, -1): m.beam((s * w * .4, w * .78, h * .74), (s * w * .4, w * .92, h * .3), .16, .08, 'Dark', up=(0, 1, 0), bevel=0); m.ball((s * w * .4, w * .93, h * .5), .11, 'Gold')
    n0 = len(m.t); z = h * .97 if not full else h * 1.02
    if not full:
        tube(m, [(-1.25, 0, z), (0, 0, z + .02), (1.25, 0, z)], [.36, .39, .36], 'Teal', 9, 'Cream'); [hoop(m, (s * .55, 0, z), (1, 0, 0), .42, .16, 'Dark', 9) for s in (1, -1)]
        for s in (1, -1): plate(m, 'Teal', [ngon(8, .2)], (s * 1.25, 0, z), (s, 0, 0), .06)
    m.lathe([(.16, 0), (.3, .05), (.33, .42), (.27, .46)], ['Steel', 'Steel', 'Iron'], (w * 1.02, -w * .62, h * .5), sides=8)

@K.prop
def pack_go(m): pack(m, False)
@K.prop
def pack_full(m): pack(m, True)

def trail(m, step):
    """Столб похода: волчья морда смотрит в горы, на рогатине висят рюкзаки, по одному на каждое место."""
    h = (9.5, 10.5, 12)[step - 1]; log(m, (0, 0, 0), (0, 0, h), .72, 'Log2', 3, sides=7)
    for z in (2.0, h - 1.2): hoop(m, (0, 0, z), (0, 0, 1), .98, .7, ('Rope', 'Red')[z > 3], 7)
    n0 = len(m.t); beast(m, 'wolf', (0, 0, 0), more=step > 1, teeth=False); m.turn(n0, (-8, 0, 0), (0, -.1, h + 1.0), 1.15 + .15 * step); drift(m, (0, .1, h + 2.1 + .2 * step), (.95, .8, .55), 3)
    for i, (z, a, c, l) in enumerate(((h - 2.6, -12, 'Red', 4.4), (h - 4.0, 10, 'Blue', 4.0), (h - 5.4, -4, 'Teal', 3.6))[:step + 0 if step < 3 else 3]):   # стрелки троп
        n0 = len(m.t); s = 1 if i % 2 == 0 else -1; plate(m, c, [[(-l * .35, -.55), (l * .5, -.55), (l * .72, 0), (l * .5, .55), (-l * .35, .55)][::1]], (0, -.75, 0), (0, -1, 0), .3, inset=.94, side='Dark'); plate(m, 'Cream', [ngon(6, .3, l * .42)], (0, -1.02, 0), (0, -1, 0), .06); [flat(m, 'Cream', [[(x, -.16), (x + .5, -.16), (x + .5, .16), (x, .16)]], (0, -1.02, 0), (0, -1, 0), .04) for x in (-l * .22, l * .02)]
        if s < 0:
            for t in m.t[n0:]: t[1] = (t[1] * A(-1, 1, 1))[[0, 2, 1]]
        m.turn(n0, (0, a, 0), (0, 0, z))
    for i in range(step):                                                                                       # перекладина с крючками позади
        a = (-90, 0, 180)[i] if step > 1 else -90; d = ringp(1, Rt(a + 90)); z = 6.0; p = d * 1.0 + A(0, 0, z); tube(m, [d * .3 + A(0, 0, z - 1.4), d * 1.6 + A(0, 0, z - .1), d * 2.3 + A(0, 0, z + .5)], [.34, .3, .24], 'Log', 6); tube(m, [d * 1.9 + A(0, 0, z), d * 2.1 + A(0, 0, z - .7), d * 2.6 + A(0, 0, z - .8), d * 2.75 + A(0, 0, z - .3)], [.1, .1, .1, .1], 'Gold', 5)
    if step > 1: hang(m, (0, -2.6, h - .4), 'Lamp', 1.5); tube(m, [(0, -.4, h - 1.2), (0, -1.6, h - .2), (0, -2.6, h - .3)], [.24, .22, .16], 'Red', 6)
    if step > 2:
        for i in range(6): a = 2 * pi * i / 6 + .5; m.stone(ringp(2.5, a, .4), (1.0, .85, .8), ('Stone', 'Stone2')[i % 2], i, 12, flat=-.5, top='Snow', topn=.6)
    drift(m, (.2, .3, 0), (2.1, 1.9, 1.3), 4); drift(m, (-1.6, -.9, 0), (1.2, 1.0, .7), 6)
@K.prop
def trail_1(m): trail(m, 1)
@K.prop(nodes={'Lamp': (0, -2.6, 11.6)})
def trail_3(m): trail(m, 3)

# ---------- добыча: по одной вещи на мир ----------
@K.prop
def res_ice(m):
    """Кубик льда, внутри вмёрзла рыбка."""
    m.box((0, 0, .95), (1.8, 1.8, 1.8), 'Ice', rot=(0, 0, 12), bevel=.26)
    n0 = len(m.t)
    for r in (0, 90, 180, 270): n1 = len(m.t); plate(m, 'Ice2', [[(-.5, 0), (-.18, .27), (.22, .22), (.42, 0), (.22, -.22), (-.18, -.27)], [(.36, 0), (.68, .27), (.6, 0), (.68, -.27)]], (0, -.9, .95), (0, -1, 0), .03); plate(m, 'Night', [ngon(6, .06, -.3, .07)], (0, -.93, .95), (0, -1, 0), .02); m.turn(n1, (0, 0, r + 12))
    drift(m, (0, 0, 1.82), (.72, .68, .3), 3); m.box((1.15, -.6, .32), (.62, .62, .62), 'Ice', rot=(0, 0, 40), bevel=.1)
@K.prop
def res_log(m):
    """Полено с кольцами на торце и сучком с веточкой."""
    tube(m, [(-1.15, 0, .72), (0, 0, .75), (1.15, 0, .72)], [.7, .74, .7], 'Log', 9, 'End')
    for s in (1, -1): flat(m, 'Log2', [ngon(9, .46)], (s * 1.15, 0, .72), (s, 0, 0), .02); flat(m, 'End', [ngon(9, .3)], (s * 1.15, 0, .72), (s, 0, 0), .04); flat(m, 'Log2', [ngon(7, .13)], (s * 1.15, 0, .72), (s, 0, 0), .06)
    tube(m, [(.25, 0, 1.2), (.4, -.1, 1.75)], [.22, .17], 'Log', 6, 'End'); m.leaf((.42, -.1, 1.7), -40, .8, .3, .5, ('Pine', 'Teal', 'Pine')); m.leaf((.4, -.1, 1.7), 100, .7, .26, .5, ('Pine', 'Teal', 'Pine')); drift(m, (-.45, 0, 1.36), (.5, .42, .24), 2)
@K.prop
def res_crystal(m):
    """Куст хрусталя: четыре гранёных столбика."""
    for i, (x, y, h, r, tx, ty, c) in enumerate(((0, 0, 2.5, .52, .1, 0, 'Vio'), (-.62, -.1, 1.7, .4, -.55, -.1, 'Pink'), (.6, -.15, 1.5, .38, .55, -.15, 'Vio'), (.05, -.6, 1.15, .32, .05, -.55, 'Pink'))):
        d = unit(A(tx * .6, ty * .6, 1)); p = A(x * .6, y, 0); tube(m, [p, p + d * h * .72, p + d * h], [r * .85, r, .02], lambda i_, j, c=c: (c, 'Vio' if c == 'Pink' else 'Pink')[(j % 3 == 0)] if i_ == 0 else 'Cream' if j % 2 else c, 6, None)
    m.stone((0, 0, .15), (1.1, .9, .4), 'Stone2', 3, 12, flat=-.4)
@K.prop
def res_brick(m):
    """Три глиняных кирпича, на верхнем отпечаток лапы."""
    for x, y, z, r in ((-.62, 0, .4, 6), (.68, .05, .4, -5), (0, 0, 1.18, 14)): m.box((x, y, z), (1.2, 1.9, .74), 'Clay' if z > 1 or x > 0 else 'Clay2', rot=(0, 0, r), bevel=.1)
    plate(m, 'Clay2', PAW, (0, 0, 1.55), (0, 0, 1), .03, (0, 1, 0), k=.42)
@K.prop
def res_candy(m):
    """Карамель в полоску, хвостики обёртки."""
    m.lathe([(0, -.95), (.62, -.78), (.92, -.3), (.92, .3), (.62, .78), (0, .95)], ['Pink', 'Pink', 'Pink'], (0, 0, .98), (0, 90, 0), 12, group='round')
    for t in m.t:
        c = t[1].mean(0); a = math.atan2(c[1], c[2] - .98); t[0] = 'Cream' if int((a / (2 * pi) + .5 + c[0] * .16) * 6) % 2 else 'Pink'
    for s in (1, -1): m.lathe([(.16, 0), (.3, .22), (.85, .8), (.55, .74)], ['Red', 'Pink', 'Cream'], (s * .84, 0, .98), (0, s * 90, 0), 9)
@K.prop
def res_coal(m):
    """Уголёк с вулкана: чёрный камень, в трещинах огонь."""
    m.stone((0, 0, .95), (1.1, 1.0, 1.0), 'GlowFire', 5, 26, flat=-.9)
    rnd = np.random.default_rng(5); n0 = len(m.t); T = [t for t in m.t]; m.t = []
    for t in T: c = t[1].mean(0); n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); q = [c + (p - c) * .8 + n * .1 for p in t[1]]; face(m, 'Night' if rnd.random() > .3 else 'Iron', q, n); [face(m, 'Night', [q[i], q[(i + 1) % 3], c + (t[1][(i + 1) % 3] - c) * .8, c + (t[1][i] - c) * .8], (q[i] + q[(i + 1) % 3]) / 2 - c) for i in range(3)]
    m.t = T + m.t; m.flame((0, 0, 1.75), .95, .32, 'GlowFire', seed=2); m.flame((.3, .1, 1.7), .6, .2, 'Glow', seed=4)
@K.prop
def res_shroom(m):
    """Светогриб: шапка светится пятнами, рядом малыш."""
    for x, y, k in ((0, 0, 1.0), (.95, -.35, .52)):
        m.lathe([(.42 * k, 0), (.32 * k, .5 * k), (.36 * k, 1.1 * k)], ['Cream'], (x, y, 0), sides=8, group='round'); m.lathe([(1.0 * k, 1.05 * k), (1.12 * k, 1.2 * k), (.98 * k, 1.65 * k), (.55 * k, 2.05 * k), (0, 2.2 * k)], ['Vio', 'Teal', 'Teal', 'Teal'], (x, y, 0), sides=11, group='round'); m.lathe([(1.0 * k, 1.06 * k), (.3 * k, 1.2 * k)], ['Pink'], (x, y, 0), sides=11)
        for i in range(5): a = 2 * pi * i / 5 + .9; o = A(x + .84 * k * cos(a), y + .84 * k * sin(a), 1.72 * k); plate(m, 'GlowIce', [ngon(7, .2 * k)], o, (cos(a), sin(a), .95), .08 * k)
@K.prop
def res_star(m):
    """Звезда: пухлая, пять лучей, сияет середина."""
    n = 5; R = [ringp(1.3 if i % 2 == 0 else .84, pi / 2 + pi * i / n) for i in range(2 * n)]; f = lambda p, d: A(p[0], d, 1.3 + p[1])
    for d in (-.62, .62):
        for i in range(2 * n): a, b = R[i], R[(i + 1) % (2 * n)]; face(m, ('Gold', 'Gold2')[i % 2], [f(a, 0), f(b, 0), f(A(0, 0, 0), d)], A(0, d, 0))
        plate(m, 'Glow', [ngon(5, .42)], (0, d * .86, 1.3), (0, d, 0), .1)
    for s in (1, -1): m.ball((s * .2, -.7, 1.36), (.08, .05, .13), 'Night')

# ---------- остальные постройки, по одной ступени: чтобы увидеть лагерь целиком ----------
@K.prop
def home_2(m):
    """Дом-валенок: дверь в носке, окна в голенище, на голенище снежная шапка с трубой, на боку красная заплатка."""
    W = [(-6.4, 1.9, .9, .5), (-5.9, 2.0, 2.5, 1.9), (-4.2, 2.3, 3.5, 2.5), (-1.8, 2.8, 3.8, 3.0), (.6, 3.4, 4.0, 3.6)]; N = 14; G = []
    ring = lambda c, x, u, r, w: [A(*c) + A(1, 0, 0) * w * cos(t) + A(*u) * r * sin(t) for t in (2 * pi * j / N for j in range(N))]
    for y, z, w, h in W: G.append([A(q[0], q[1], max(.35, q[2])) for q in ring((0, y, z + .2), 0, (0, 0, 1), h, w)])
    for i, (y, z, w, h, a) in enumerate(((2.0, 5.6, 4.0, 4.2, 38), (2.7, 8.6, 3.75, 3.7, 74), (2.8, 11.6, 3.8, 3.7, 90), (2.8, 14.6, 4.1, 4.0, 90), (2.8, 16.2, 4.3, 4.2, 90))): u = unit(A(0, cos(Rt(a)) * 0 + -sin(Rt(a)), cos(Rt(a)))); G.append([A(q[0], q[1], max(.35, q[2])) for q in ring((0, y, z), 0, (0, u[1], u[2]), h, w)])
    n0 = len(m.t); col = lambda i, j, p, v: 'Stone2' if p[2] < 1.1 else ('Steel' if i < 8 else 'Red'); m.net(G, col, 'round', loop=True)
    t = m.t[n0 + 40]; c = t[1].mean(0)
    if np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]) @ (c - A(0, -2, 3)) < 0:
        for t in m.t[n0:]: t[1] = t[1][[0, 2, 1]]
    m.lathe([(4.15, 0), (4.3, .5), (4.15, 1.1), (4.0, 3), (3.8, 6), (3.6, 9)], ['Stone2', 'Stone2', 'Steel', 'Steel'], (0, 2.7, 0), sides=14, group='round')
    m.puff((0, 2.8, 16.0), (4.9, 4.8, 3.6), ['Snow2', 'Snow'], 12, low=-.2, n=4, border=(1,), wob=.06)
    tube(m, [(2.2, 4.0, 17.2), (2.3, 4.1, 21.4)], [.95, 1.0], lambda i, j: ('Stone', 'Stone2')[j % 2], 7, 'Night'); drift(m, (2.3, 4.1, 21.4), (1.0, 1.0, .5), 3)
    m.cyl((0, -6.2, 2.4), (0, -7.0, 2.4), 2.2, 2.1, 'Red2', 12); m.box((0, -6.6, 1.2), (4.2, .8, 2.3), 'Red2', bevel=0); m.cyl((0, -6.9, 2.4), (0, -7.2, 2.4), 1.7, 1.7, 'Log2', 12); m.box((0, -7.05, 1.4), (3.3, .32, 2.1), 'Log2', bevel=0); flat(m, 'Glow', [ngon(8, .62)], (0, -7.2, 3.1), (0, -1, 0), .06); m.ball((1.05, -7.35, 2.0), .22, 'Gold'); m.box((0, -8.0, .3), (4.4, 1.9, .6), 'Log', bevel=.06)
    for z, w in ((13.2, 1.15), (9.6, .95)): n1 = len(m.t); m.cyl((0, 0, 0), (0, -.55, 0), w * 1.25, w * 1.2, 'Red' if z < 13 else 'Cream', 10); flat(m, 'Glow', [ngon(10, w * .92)], (0, -.55, 0), (0, -1, 0), .04); m.box((0, -.64, 0), (w * 1.8, .1, .18), 'Cream' if z > 13 else 'Red', bevel=0); m.box((0, -.64, 0), (.18, .1, w * 1.8), 'Cream' if z > 13 else 'Red', bevel=0); drift(m, (0, -.4, -w * 1.2), (w * .9, .45, .35), 2); m.turn(n1, at=(0, -.85 if z > 13 else -1.0, z))
    for s, y, z, k in ((1, 2.4, 9.6, 1.0),):
        n1 = len(m.t); plate(m, 'Red', [[(-1.2, -1), (1.1, -1.1), (1.2, 1.0), (-1.0, 1.15)]], (0, 0, 0), (0, -1, 0), .16); [m.box((x, -.2, zz), (.12, .08, .5), 'Cream', bevel=0) for x in (-.8, 0, .8) for zz in (-1.1, 1.1)]; m.turn(n1, (0, 0, 90 * s), (s * 3.62, y, z), k)
    for i, (x, y, a, b, c) in enumerate(((4.6, -2, 2.0, 3.6, 1.7), (-4.7, 1, 2.0, 4.2, 2.0), (0, 7.2, 4.0, 1.9, 2.0))): drift(m, (x, y, 0), (a, b, c), i + 3)

@K.prop
def kettle_2(m):
    """Котёл-медведь: чугунный, на четырёх лапах, уши вместо ручек, внутри светится варево."""
    m.lathe([(1.6, 1.0), (3.4, 1.7), (4.1, 3.4), (3.7, 5.2), (3.2, 5.8), (3.7, 6.2), (3.7, 6.7), (3.1, 6.7), (3.0, 5.9)], ['Night', 'Iron', 'Iron', 'Iron', 'Iron', 'Gold2', 'Gold', 'Iron'], sides=16, group='round')
    m.lathe([(3.05, 6.1), (1.6, 6.35), (0, 6.3)], ['GlowIce', 'GlowIce'], sides=14); [m.ball(ringp(r, a, 6.4), k, c) for r, a, k, c in ((1.4, .5, .62, 'GlowIce'), (1.9, 2.4, .42, 'GlowIce'), (.6, 4.0, .5, 'Snow'), (2.0, 5.2, .5, 'Teal'))]
    for i in range(4): a = pi / 4 + pi / 2 * i; m.puff(ringp(2.9, a), (1.05, 1.2, 1.9), ['Iron'], 9, low=0, n=3); [m.ball(ringp(3.8, a + q * .13, .4), (.34, .34, .38), 'Gold') for q in (-1, 0, 1)]
    for s in (1, -1): m.cyl((s * 3.0, -1.1, 6.9), (s * 3.0, -1.7, 6.9), 1.25, 1.15, 'Iron', 10); m.cyl((s * 3.0, -1.65, 6.9), (s * 3.0, -1.85, 6.9), .7, .65, 'Pink', 9); eye(m, (s * 1.35, -3.62, 4.9), .5, (s * .35, -1, .1)); m.ball((s * 2.15, -3.25, 4.0), (.5, .3, .34), 'Pink')
    m.puff((0, -3.75, 3.7), (1.35, .95, .95), ['Stone'], 10, low=-.9, n=5); m.ball((0, -4.7, 4.1), (.5, .32, .36), 'Night')
    tube(m, [(1.2, .8, 6.4), (2.6, 1.4, 9.0), (3.0, 1.6, 10.2)], [.2, .2, .26], 'Log2', 6); 
    for i in range(7): a = 2 * pi * i / 7; log(m, ringp(1.0, a, .5), ringp(3.3, a + .3, .45), .36, ('Log', 'Log2')[i % 2], 0, sides=6)
    m.flame((0, 0, .5), 1.6, .8, 'GlowFire'); 
    for i in range(9): a = 2 * pi * i / 9; m.stone(ringp(5.3, a, .35), (.9, .75, .7), ('Stone', 'Stone2')[i % 2], i, 11, rot=(0, 0, math.degrees(a)), flat=-.5, top='Snow' if i % 2 else None, topn=.7)

@K.prop(nodes={'Tube': (0, 0, 9.4)})
def scope_2(m):
    """Подзорная труба-сова: на бревенчатой вышке, стёкла это глаза, за ней помост и лестница."""
    for s in (1, -1):
        for y in (-2.2, 2.2): log(m, (s * 2.9, y * 1.25, 0), (s * 2.0, y * .9, 7.2), .46, 'Log', 2, sides=6)
        m.beam((s * 2.8, -2.6, 1.5), (s * 2.2, 2.2, 5.6), .4, .3, 'Log2', bevel=0)
    m.beam((-2.7, -2.6, 1.8), (2.2, -2.2, 5.8), .3, .4, 'Log2', up=(0, 1, 0), bevel=0)
    for i in range(6): m.box((-2.75 + 1.1 * i, 0, 7.4), (1.02, 6.4, .4), ('Log2', 'Log')[i % 2], bevel=0)
    for s in (1, -1): m.beam((s * .8, 3.0, 7.4), (s * .9, 5.4, 0), .3, .3, 'Log', bevel=0)
    for i in range(5): t = (i + .6) / 5.4; m.beam((-.9, 3.0 + 2.4 * t, 7.4 - 7.4 * t), (.9, 3.0 + 2.4 * t, 7.4 - 7.4 * t), .22, .3, 'Rope', bevel=0)
    m.cyl((0, 0, 7.5), (0, 0, 8.7), .7, .5, 'Iron', 8); n0 = len(m.t)
    for s in (1, -1):
        for y0, y1, r, c in ((2.7, .3, .8, 'Teal'), (.5, -1.5, 1.0, 'Vio'), (-1.3, -3.4, 1.22, 'Teal')): m.cyl((s * 1.2, y0, 10), (s * 1.2, y1, 10), r, r, c, 12); m.cyl((s * 1.2, y1 + .35, 10), (s * 1.2, y1 - .05, 10), r * 1.14, r * 1.14, 'Gold', 12)
        plate(m, 'GlowIce', [ngon(12, 1.12)], (s * 1.2, -3.46, 10), (0, -1, 0), .1); plate(m, 'Night', [ngon(10, .55)], (s * 1.2, -3.55, 10), (0, -1, 0), .06); plate(m, 'Snow', [ngon(7, .2, -.25, .28)], (s * 1.2, -3.62, 10), (0, -1, 0), .04)
        feather(m, (s * 1.5, -2.3, 10.9), (s * .5, .2, 1), 2.0, 1.1, ['Vio', 'Vio', 'Gold', 'Gold'], (0, -1, 0), .25)
        for q in range(3): feather(m, (s * 2.1, -1.0 + q * .5, 10.4 - q * .3), (s * .4, 1, -.4 - q * .15), 2.4, 1.1, ['Vio', 'Teal', 'Teal', 'Gold'], (s, 0, .3), .2)
    m.lathe([(.5, 0), (0, 1.0)], ['Gold2'], (0, -3.3, 9.5), (75, 0, 0), 5); drift(m, (0, -.6, 10.8), (1.7, 1.5, .5), 4); m.turn(n0, (14, 0, 0), about=(0, 0, 9.4)); m.on(n0, 'Tube')
    for i, (x, y) in enumerate(((2.9, -2.8), (-2.9, -2.8), (2.8, 2.8), (-2.8, 2.8))): drift(m, (x, y, 0), (1.3, 1.2, .9), i)

@K.prop
def horn_2(m):
    """Рог на полозьях: завиток бараньего рога размером с избу, раструб в золоте, смотрит в горы."""
    n0 = len(m.t); n = 22; P, R = [], []
    for i in range(n + 1): t = i / n; a = 5.9 * t - 1.3; r = 1.1 + 3.0 * t ** 1.3; P.append(A((t - .5) * 2.0 + 1.6 * max(0, t - .7), -r * cos(a) * 1.0 - 6.5 * max(0, t - .82), 5.0 - r * sin(a) + 7 * max(0, t - .82))); R.append(.24 + 1.0 * t + 4.2 * max(0, t - .8) ** 1.2)
    tube(m, P, R, lambda i, j: 'Gold' if i >= n - 1 else ('Cream', 'End')[i % 2] if i > 3 else 'Dark', 10, None)
    d = unit(P[-1] - P[-2]); hoop(m, P[-1] - d * .1, d, R[-1] * 1.06, .5, 'Gold', 10); plate(m, 'Night', [ngon(10, R[-1] * .9)], P[-1] + d * .16, d, .02); 
    for i in (9, 15): q = unit(P[i + 1] - P[i]); hoop(m, P[i], q, R[i] * 1.16, .5, 'Red', 10)
    for s in (1, -1): tube(m, [(s * 1.9, 4.2, .4), (s * 1.9, -3.0, .4), (s * 1.9, -4.6, 1.0), (s * 1.9, -5.0, 2.2), (s * 1.9, -4.3, 2.8)], [.34] * 5, 'Log2', 6); [m.beam((s * 1.9, y, .4), (s * .5, y * .7, 2.6), .4, .4, 'Log', bevel=0) for y in (-2.4, 3.2)]
    for y in (-2.4, .4, 3.2): log(m, (-2.1, y, .9), (2.1, y, .9), .3, 'Log', 0, sides=6)
    drift(m, (0, 1.0, 0), (2.8, 3.0, .8), 4)

@K.prop
def stand_2(m):
    """Постамент вожака: гранёная глыба льда на каменных ступенях, спереди золотая лапа. Зверя наверх ставит игра."""
    m.lathe([(5.4, 0), (5.2, .9), (4.5, .95), (4.3, 1.8), (3.8, 1.85)], ['Stone2', 'Stone', 'Stone2', 'Stone'], sides=8, spin=.5); m.lathe([(3.7, 1.8), (3.3, 2.6), (3.5, 4.8), (3.2, 5.4), (0, 5.45)], ['Ice2', 'Ice', 'Ice', 'Snow'], sides=8, spin=.5, wob=.04, seed=3)
    plate(m, 'Gold', PAW, (0, -3.25, 3.7), (0, -1, 0), .28, k=1.25); icicles(m, (-1.35, -3.15, 4.95), (1.35, -3.15, 4.95), 5, .8, 3, .18)
    for i in range(4): a = pi / 4 + pi / 2 * i; m.cyl(ringp(4.9, a, .9), ringp(4.9, a, 2.6), .22, .22, 'Gold2', 6); bulb(m, ringp(4.9, a, 3.0), .46, 'Glow')
    for i in range(4): a = pi / 2 * i + .3; drift(m, ringp(5.0, a), (1.6, 1.0, .8), i, rot=math.degrees(a) + 90)

@K.prop
def stake(m):
    """Колышек на пустом месте: табличка, рядом первые доски. Здесь можно строить."""
    log(m, (0, 0, 0), (0, 0, 3.4), .3, 'Log', 1, sides=6); m.box((0, -.4, 3.3), (3.4, .3, 1.9), 'Log2', rot=(0, 4, 0), bevel=.08); drift(m, (0, -.35, 4.25), (1.5, .4, .3), 2)
    plate(m, 'Cream', [[(-.75, .1), (0, .72), (.75, .1), (.75, -.02), (-.75, -.02)], [(-.52, -.1), (.52, -.1), (.52, -.7), (-.52, -.7)]], (0, -.58, 3.25), (0, -1, 0), .06); drift(m, (0, 0, 0), (1.3, 1.1, .6), 3)
    for i, (x, z, r) in enumerate(((2.6, .3, 8), (2.8, .75, -6), (2.5, 1.2, 14))): m.box((x, .6, z), (.9, 4.4, .36), ('Log', 'Log2', 'End')[i], rot=(0, 0, r), bevel=.04)

@K.prop(nodes={'LampL': (7.6, -20.6, 14.5), 'LampR': (-7.6, -20.6, 14.5)})
def bluff(m):
    """Уступ за настилом: снежная терраса высотой 9 на бревенчатой стене, посередине лестница из брёвен. Стройка стоит на ней и видна с дороги над зверями.
    Верх z = 9 от y -15 до 30, ширина 72. Сзади пологий скат к горам."""
    H = 9.0; rnd = np.random.default_rng(4); X = [-36, -32.4, -28.8, -25.2, -21.6, -18, -14.4, -10.8, -7.2, -3.6, 0, 3.6, 7.2, 10.8, 14.4, 18, 21.6, 25.2, 28.8, 32.4, 36]; ys = [-15, -11.8, -8.6, -4.4, 0, 4.4, 8.8, 13.2, 17.6, 22, 26, 30]
    Z = [[H + (rnd.uniform(-.13, .02) if 0 < i < len(X) - 1 and 0 < j < len(ys) - 1 else -.2) for j in range(len(ys))] for i in range(len(X))]; top = lambda i, j: A(X[i], ys[j], Z[i][j])
    for i in range(len(X) - 1):
        for j in range(len(ys) - 1):
            if abs(X[i] + 1.8) < 7.3 and j < 2: continue
            a, b, c, d = top(i, j), top(i + 1, j), top(i + 1, j + 1), top(i, j + 1)
            for q in ((a, b, c), (a, c, d)): p = sum(q) / 3; way = min(abs(p[0] - 1.6 * sin(p[1] * .16)) - 3.4, abs(p[1] - 3 - 2 * sin(p[0] * .13)) - 2.6); face(m, 'Snow2' if way + rnd.uniform(-1.1, 1.1) < 0 else 'Snow', q, A(0, 0, 1), 'top')      # натоптано крест-накрест
    n = 12                                                                                                      # скат к горам
    for i in range(n):
        x0, x1 = -36 + 72 * i / n, -36 + 72 * (i + 1) / n; f = lambda x, t: A(x, 30 + 15 * t, (H - .2) * (1 - t) ** 1.4 + (rnd.uniform(-.0, .0)))
        for j in range(3): face(m, 'Snow' if j < 2 else 'Snow2', [f(x0, j / 3), f(x1, j / 3), f(x1, (j + 1) / 3), f(x0, (j + 1) / 3)], A(0, .5, 1), 'slope')
    r = .82; Z = [r + 1.52 * k for k in range(6)]
    for s in (1, -1):
        wall(m, (s * 21.8, -15.4, 0), (1, 0, 0), (0, -1, 0), [(z, 14.2 - .25 * (k % 2)) for k, z in enumerate(Z)], r, 4)                              # стена
        wall(m, (s * 7.3, -12, 0), (0, 1, 0), (-s, 0, 0), [(z, 3.6) for z in Z], r, 1)                                                              # щёки лестницы
        for x in (12.5, 24.5, 35.4): tube(m, [(s * x, -16.6, 0), (s * x, -16.2, 5), (s * x, -16.0, H + .6)], [1.15, 1.0, .95], 'Log2', 7, 'End'); hoop(m, (s * x, -16.1, H - 1.2), (0, 0, 1), 1.16, .8, 'Red', 7); drift(m, (s * x, -16.0, H + .5), (1.2, 1.2, .8), int(x))
        for i, (x, a, h) in enumerate(((9.8, 3.4, 1.6), (17.0, 5.0, 2.0), (21.5, 3.6, 1.5), (30, 5.8, 2.2))): drift(m, (s * x, -14.9, H - .5), (a, 2.0, h), i + s)
        for i, (x, y, a) in enumerate(((10.4, -18.2, 1.7), (15.8, -17.6, 1.2), (28.8, -17.9, 1.9), (32.5, -17.4, 1.2))): m.stone((s * x, y, a * .4), (a, a * .85, a * .95), ('Stone', 'Stone2')[i % 2], i + 3, 14, rot=(0, 0, 40 * i), flat=-.5, top='Snow', topn=.6)
        icicles(m, (s * 14, -16.2, H - .3), (s * 23, -16.2, H - .3), 7, 2.0, 5 + s, .3)
        for k in range(5): z0 = .2 + 1.8 * k; m.stone((s * 36.0, -8 + 9 * k * 1.0, 3.6), (1.4, 5.4, 5.0), ('Stone2', 'Stone')[k % 2], k + 9, 16, flat=-.75, top='Snow', topn=.6)
        # перила: столб с фонарём внизу и вверху, канат
        for y, z in ((-21.0, 0), (-9.2, H)): tube(m, [(s * 7.6, y, z), (s * 7.6, y, z + 5.4)], [.62, .56], 'Log2', 7, 'End'); hoop(m, (s * 7.6, y, z + 4.6), (0, 0, 1), .72, .6, 'Red', 7); drift(m, (s * 7.6, y, z + 5.3), (.8, .8, .5), 4)
        tube(m, [(s * 7.6, -21, 4.4), (s * 7.6, -17, 6.0), (s * 7.6, -13, 9.0), (s * 7.6, -9.2, 13.2)], .2, 'Rope', 5)
    for s in (1, -1): face(m, 'Stone2', [A(s * 35.3, -15, 0), A(s * 35.3, 45, 0), A(s * 35.3, 30, H - .7), A(s * 35.3, -15, H - .7)], A(s, 0, 0), 'side')
    for i in range(9): y, z = -20.8 + 1.45 * i, 1.0 * (i + 1); tube(m, [(-6.6, y, z - .55), (0, y, z - .52), (6.6, y, z - .55)], [.62, .66, .62], ('Log', 'Log2')[i % 2], 8, 'End'); m.box((0, y + .8, z - .45), (13.0, 1.5, .8), 'Snow2', bevel=0)
    plate(m, 'Red', [[(-2.6, -.02), (2.6, -.02), (2.6, 3.4), (-2.6, 3.4)]], (0, -8.4, H + .02), (0, 0, 1), .05, (0, 1, 0), inset=.98)

# ---------- мешок под шаром ----------
HN = 6; HP = [(2.4, 0), (4.4, .7), (5.5, 2.4), (5.6, 4.4), (4.7, 6.4), (3.0, 7.9), (1.35, 8.9), (.95, 9.5)]
def haul(m, main, seam, pat):
    """Мешок из шести полотнищ. На земле узел развязывается, и полотнища F0…F5 ложатся вокруг лепестками: нижний край каждого на петле, G0…G5 их верхние половины. K узел с петлёй верёвки."""
    lump = lambda a, z: 1 + .07 * sin(a * 3 + z * 1.3) + .05 * sin(a * 5 - z * .9)
    pt = lambda a, r, z, o=0: A(sin(a) * (r * lump(a, z) + o), -cos(a) * (r * lump(a, z) + o), z)
    for i in range(HN):
        a0, a1 = 2 * pi * (i - .5) / HN, 2 * pi * (i + .5) / HN
        for k in range(len(HP) - 1):
            n0 = len(m.t); (r0, z0), (r1, z1) = HP[k], HP[k + 1]
            for j in range(4):
                b0, b1 = a0 + (a1 - a0) * j / 4, a0 + (a1 - a0) * (j + 1) / 4; q = [pt(b0, r0, z0), pt(b1, r0, z0), pt(b1, r1, z1), pt(b0, r1, z1)]; c = main if i % 2 else pat if k in (2, 3) and j in (1, 2) else main; [m.t.append([c, np.array([q[x] for x in f]), [{'Body': 1.0}] * 3, 'web_round_haul']) for f in ((0, 1, 2), (0, 2, 3))]
            m.pipe([pt(a0, r0, z0, .05), pt(a0, r1, z1, .05)], lambda u: .17, [seam], 'Body', 'seam', n=1, sides=4, tip=False, mirror=False); m.on(n0, f'{"F" if k < 3 else "G"}{i}')
    n0 = len(m.t); m.lathe([(1.15, 0), (1.3, .35), (1.15, .7)], ['Red', 'Red2'], (0, 0, 9.1), sides=8); m.lathe([(.95, 0), (1.9, 1.0), (1.6, 1.5), (0, 1.1)], [main, seam, seam], (0, 0, 9.6), sides=9, wob=.12, seed=4); hoop(m, (0, 0, 11.0), (0, 1, 0), .7, .16, 'Rope', 9); m.on(n0, 'K')
    m.lathe([(.05, .03), (1.6, .07), (3.0, .24)], [seam, seam], (0, 0, 0), sides=12, group='sole')
    for i in range(HN): a = 2 * pi * i / HN; n0 = len(m.t); face(m, seam, [A(0, 0, .05), pt(a - pi / HN, 2.4, .05), pt(a, 2.4, .05), pt(a + pi / HN, 2.4, .05)], A(0, 0, 1), 'floor'); face(m, seam, [A(0, 0, .02), pt(a - pi / HN, 2.45, .02), pt(a, 2.45, .02), pt(a + pi / HN, 2.45, .02)], A(0, 0, -1), 'floor')
HNODES = {**{f'F{i}': (2.3 * sin(2 * pi * i / HN), -2.3 * cos(2 * pi * i / HN), .1) for i in range(HN)}, **{f'G{i}': (5.6 * sin(2 * pi * i / HN), -5.6 * cos(2 * pi * i / HN), 4.4) for i in range(HN)}, 'K': (0, 0, 9.3)}
@K.prop(nodes=HNODES)
def haul_snow(m): haul(m, 'Log2', 'Log', 'Red')
@K.prop(nodes=HNODES)
def haul_candy(m): haul(m, 'Pink', 'Red2', 'Cream')
@K.prop(nodes=HNODES)
def haul_lava(m): haul(m, 'Clay2', 'Night', 'Gold')
@K.prop
def crate_1(m): m.box((0, 0, 1.2), (2.2, 2.2, 2.2), 'End', bevel=0); [m.box((x * 1.05, y * 1.05, 1.2), (.42, .42, 2.5), 'Log2', bevel=.05) for x in (-1, 1) for y in (-1, 1)]; [m.box((0, y * 1.05, z), (2.2, .36, .42), 'Rope', bevel=.04) for y in (-1, 1) for z in (.21, 2.19)]; [m.box((x * 1.05, 0, z), (.36, 2.2, .42), 'Rope', bevel=.04) for x in (-1, 1) for z in (.21, 2.19)]

K.done()
