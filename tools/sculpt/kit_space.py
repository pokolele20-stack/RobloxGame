"""Мир «космос»: 12 предметов одного набора. Замысел: ночь без воздуха, всё парит и светится само. Земля тёмно-синяя, небо почти чёрное, поэтому камень светлый, сиреневый, с пылью сверху, а месяц, кость и обшивка кремовые: их видно за сто шагов.
Правило цвета: голубой и розовый свет это декор, тёплый жёлтый с оранжевым это опасность (o1, o2, r, s).
a три парящие скалы одна над другой, наверху корона кристаллов, вокруг кольцо света; b антенна-цветок: тарелка с лепестками, солнечные листья, тычинка-маячок; c метеорит в кратере: кора треснула, внутри холодный свет, из темени растут кристаллы;
side гряда астероидов с друзами; bit1 друза; bit2 упавшая звезда; o1 обломок мирной станции: модуль с иллюминаторами, полосатый пояс, погнутая солнечная панель; o2 кристалл в золотой оправе с когтями; r луна: светлая и тёмная половины, между ними горящий шов;
s метеорит с хвостом огня вверх; gate месяц лёг рогами на обочины: арка из луны, вокруг неё кольцо, под ней звёзды на нитках; big скелет небесного кита, в его рёбрах вместо сердца планета с кольцом.
Ворота и кита игрок видит со стороны +Y: главные виды там."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('space', {'Rock': '#8F84E0', 'RockL': '#CFC4FF', 'RockD': '#54469C', 'Dust': '#F3EEFF', 'Moon': '#FFE3A3', 'MoonL': '#FFF8E0', 'MoonD': '#E9A867', 'MoonS': '#8C5FB8', 'Hull': '#F4F1FF', 'Hull2': '#B7BBEA', 'Steel': '#5E66B0', 'Navy': '#23245C',
    'Cry': '#3FC4FF', 'CryL': '#BDF3FF', 'CryD': '#2C68E0', 'Pink': '#FF63CF', 'PinkL': '#FFC2F0', 'PinkD': '#A534C4', 'Gold': '#FFC23A', 'GoldD': '#D97F24', 'Fire': '#FF7A28', 'FireD': '#C93A3F', 'Peach': '#FFB18C', 'Coral': '#FF7088', 'Plum': '#8E3FB0',
    'Bone': '#FBF1E0', 'Bone2': '#CDB7E0', 'Glow': '#7DF6FF', 'GlowPink': '#FF7BF3', 'GlowWarm': '#FFDD55'})

# ---------- помощники ----------
def spline(pts):
    """Гладкая кривая через точки: функция доли длины."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def steps(V): return lambda s: float(np.interp(s, np.linspace(0, 1, len(V)), V))
def tone(main, light, dark, hi=.55, lo=-.4): return lambda i, j, c, n: light if n[2] > hi else dark if n[2] < lo else main

def shape(m, G, col, group='hard', bone='Body', ends=(True, True), face=None):
    """Поверхность по кольцам точек (кольцо из одной точки это полюс). col: имя или функция(кольцо, сторона, центр, нормаль). ends: закрывать ли края. face: куда смотрит незамкнутый лист."""
    tr = []
    for i in range(len(G) - 1):
        a, b = G[i], G[i + 1]; n = max(len(a), len(b))
        for j in range(n):
            k = (j + 1) % n
            if len(b) == 1: tr.append((i, j, (a[j], a[k], b[0])))
            elif len(a) == 1: tr.append((i, j, (a[0], b[k], b[j])))
            elif np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-6: tr += [(i, j, (a[j], a[k], b[k])), (i, j, (a[j], b[k], b[j]))]
            else: tr += [(i, j, (a[j], a[k], b[j])), (i, j, (a[k], b[k], b[j]))]
    for q, i, e in ((G[0], 0, ends[0]), (G[-1], len(G) - 2, ends[1])):
        if e and len(q) > 2: tr += [(i, j, (q[0], q[j + 1], q[j]) if i == 0 and q is G[0] else (q[0], q[j], q[j + 1])) for j in range(1, len(q) - 1)]
    o = sum(p for r in G for p in r) / sum(len(r) for r in G); vol = sum(np.dot(p[0] - o, np.cross(p[1] - o, p[2] - o)) for _, _, p in tr)
    for i, j, p in tr:
        P = np.array(p); n = np.cross(P[1] - P[0], P[2] - P[0])
        if np.linalg.norm(n) < 1e-9: continue
        if (vol < 0) if face is None else (n @ A(*face) < 0): P, n = P[[0, 2, 1]], -n
        m.t.append([col(i, j, P.mean(0), unit(n)) if callable(col) else col, P, [{bone: 1.0}] * 3, group])

def rope(m, pts, r, col, n=8, sides=6, tip=False, squash=1.0, group='root', ends=(True, True), bone='Body', roll=0.0):
    """Ножка, корень, стебель: труба по кривой. r: число, список по длине или функция."""
    at = pts if callable(pts) else spline(pts); rr = r if callable(r) else steps(r) if isinstance(r, (list, tuple)) else (lambda s: r); G = []; x = None
    for i in range(n + 1):
        s = i / n; c = at(s); d = unit(at(min(1, s + .01)) - at(max(0, s - .01)))
        if x is None: x = np.cross(d, A(0, 1, 0)); x = x if np.linalg.norm(x) > .2 else np.cross(d, A(1, 0, 0))
        x = unit(x - d * (x @ d)); u = np.cross(d, x); k = rr(s)
        G.append([c] if tip and i == n else [c + (x * math.cos(2 * math.pi * (j + roll + .5 * (i % 2)) / sides) + u * squash * math.sin(2 * math.pi * (j + roll + .5 * (i % 2)) / sides)) * k for j in range(sides)])
    shape(m, G, col, group, bone, ends)

def leaf(m, p, d, up, l, w, cols, t=.22, bend=0.0, group='leaf', at=.42):
    """Лист, перо, лепесток из восьми граней: cols верх и низ."""
    d, u = unit(A(*d)), A(*up); u = unit(u - d * (u @ d)); x = np.cross(d, u); p = A(*p); c = p + d * l * at + u * bend * l * .5; E = [p, c + x * w, p + d * l - u * bend * l * .6, c - x * w]
    for s, col in ((1, cols[0]), (-1, cols[1])):
        q = c + u * t * s
        for i in range(4): P = np.array([E[i], E[(i + 1) % 4], q]); nn = np.cross(P[1] - P[0], P[2] - P[0]); m.t.append([col, P if nn @ u * s > 0 else P[[0, 2, 1]], [{'Body': 1.0}] * 3, group])

def bead(m, p, r, col, k=1.5):
    """Капля света."""
    p = A(*p); shape(m, [[p + A(0, 0, r * k)], [p + A(r * math.cos(2 * math.pi * j / 5), r * math.sin(2 * math.pi * j / 5), -r * .15) for j in range(5)], [p - A(0, 0, r)]], col, 'bead')

def ground(m):
    """Всё, что ушло под пол, ложится на z = 0; грани целиком на полу выбрасываются."""
    out = []
    for t in m.t:
        t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
        if t[1][:, 2].max() > 1e-6 and np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) > 1e-6: out.append(t)
    m.t = out

def rocky(main='Rock', top='RockL', low='RockD', dust=None): return lambda c, n: dust if dust and n[2] > .82 else top if n[2] > .38 else low if n[2] < -.3 else main

def boulder(m, at, size, seed=1, n=14, cols=('Rock', 'RockL', 'RockD'), flat=-9, rot=(0, 0, 0), dust=None): m.stone(at, size, rocky(*cols, dust), seed, n, rot, flat)

def island(m, at, R, top, deep, seed=1, n=9, sy=1.0, lean=(0, 0), cols=('Rock', 'RockL', 'RockD'), dust='Dust'):
    """Парящая скала: сверху пыльная площадка, снизу гранёный клин."""
    rnd = np.random.default_rng(seed); o = A(*at); ring = lambda r, z, s=0, q=.14: [o + A(r * R * (1 + q * rnd.uniform(-1, 1)) * math.cos(2 * math.pi * (j + s) / n), r * R * sy * (1 + q * rnd.uniform(-1, 1)) * math.sin(2 * math.pi * (j + s) / n), z + .1 * R * rnd.uniform(-1, 1)) for j in range(n)]
    shape(m, [[o + A(0, 0, top)], ring(.62, top * .92), ring(1, 0, .5), ring(.84, -deep * .3), ring(.46, -deep * .68, .5), [o + A(lean[0], lean[1], -deep)]], lambda i, j, c, q: (dust if i == 0 else cols[1] if i == 1 else cols[0] if i == 2 else cols[2] if q[2] < -.45 or i == 4 else cols[0]), 'rock%d' % seed)

def gem(m, at, d, l, w, cols=('Cry', 'CryL', 'CryD'), sides=6, neck=.66, spin=.3, tip=None):
    """Кристалл: грани трёх тонов, скошенная верхушка светлее."""
    d = unit(A(*d)); x = unit(np.cross(d, A(.3, 1, .2))); u = np.cross(d, x); o = A(*at); ring = lambda t, k: [o + d * l * (t + .05 * math.cos(2.1 * j)) + (x * math.cos(2 * math.pi * j / sides + spin) + u * math.sin(2 * math.pi * j / sides + spin)) * w * k for j in range(sides)]
    shape(m, [ring(-.08, .72), ring(neck, 1.0), [o + d * l + x * w * .2]], lambda i, j, c, q: (tip or cols[1]) if i and j % 2 else cols[1] if q[2] > .55 else (cols[0], cols[2], cols[0], cols[1])[j % 4] if i == 0 else cols[0], 'gem', ends=(False, False))

def crater(m, p, n, r, cols=('MoonL', 'MoonD', 'MoonS'), sides=7, h=.24):
    """Кратер: вал, внутренний скат, дно."""
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, .2, 1) if abs(n[2]) < .9 else A(1, 0, 0))); y = np.cross(n, x); ring = lambda k, z: [A(*p) + (x * math.cos(2 * math.pi * j / sides) + y * math.sin(2 * math.pi * j / sides)) * r * k + n * r * z for j in range(sides)]
    shape(m, [ring(1.12, -h * .7), ring(.86, h), ring(.58, h * .25)], lambda i, j, c, q: cols[i], 'crater', ends=(False, False)); shape(m, [ring(.6, h * .1), ring(.59, h * .27)], cols[2], 'crater', ends=(False, True))

def hoop(m, at, R, r, rot, col, n=20, sides=3, sy=1.0, arc=(0, 360)):
    """Обруч: тонкое кольцо."""
    M, o = rotm(*rot), A(*at); full = arc[1] - arc[0] >= 360; G = [[M @ A((R + r * math.cos(2 * math.pi * j / sides)) * math.cos(a), (R + r * math.cos(2 * math.pi * j / sides)) * sy * math.sin(a), r * math.sin(2 * math.pi * j / sides)) + o for j in range(sides)] for i in range(n + 1) for a in [math.radians(arc[0] + (arc[1] - arc[0]) * i / n)]]
    shape(m, G, col, 'hoop', ends=(not full, not full))

def belt(m, at, radii, t, rot, cols, n=28, sy=1.0, rim='Glow'):
    """Плоское кольцо планеты: полосы между радиусами radii цветов cols сверху и снизу, края rim."""
    M, o = rotm(*rot), A(*at); P = [(radii[0], -t / 2)] + [(r, t / 2 * (1 if 0 < i < len(radii) - 1 else .6)) for i, r in enumerate(radii)] + [(r, -t / 2) for r in radii[:0:-1]]; K_ = len(radii) - 1
    ring = [[M @ A(r * math.cos(2 * math.pi * i / n), r * sy * math.sin(2 * math.pi * i / n), z) + o for r, z in P] for i in range(n + 1)]; q = [rim] + list(cols) + [rim] + list(cols[::-1]); shape(m, ring, lambda i, j, c, w: q[j % len(q)], 'belt', ends=(False, False))

def ball(m, at, R, bands, n=12, lat=7, rot=(0, 0, 0), sq=1.0, group='ball', zig=True):
    """Планета: цвет поясов по широте, граница поясов зубцами."""
    M, o = rotm(*rot), A(*at); G = [[M @ A(0, 0, R * sq * math.cos(math.pi * i / lat)) + o] if i in (0, lat) else [M @ A(R * math.sin(math.pi * i / lat) * math.cos(2 * math.pi * (j + .5 * (i % 2)) / n), R * math.sin(math.pi * i / lat) * math.sin(2 * math.pi * (j + .5 * (i % 2)) / n), R * sq * math.cos(math.pi * i / lat)) + o for j in range(n)] for i in range(lat + 1)]
    shape(m, G, (lambda i, j, c, q: bands[min(len(bands) - 1, int((1 - (M.T @ (c - o))[2] / R) / 2 * len(bands)))]) if zig else (lambda i, j, c, q: bands[min(i, len(bands) - 1)]), group)

def plated(m, at, R, n, cols, glow, h=.3, seed=1, sides=5, size=1.0, sq=(1, 1, 1), up=None):
    """Глыба с треснувшей корой: светящееся ядро, поверх плиты, свет в щелях. cols: плита, верхняя плита, скос."""
    o, sq = A(*at), A(*sq); m.stone(o, tuple(sq * R * .93), glow, seed, 22, flat=-9); rnd = np.random.default_rng(seed); w = R * 1.92 / math.sqrt(n) * size
    for i in range(n):
        ph = math.acos(1 - 2 * (i + .5) / n); th = i * 2.39996 + seed; q = A(math.cos(th) * math.sin(ph), math.sin(th) * math.sin(ph), math.cos(ph))
        if up is not None and q[2] < up: continue
        x = unit(np.cross(q, A(.31, .2, 1))); y = np.cross(q, x); sp = rnd.uniform(0, 6); ring = lambda k, z: [o + ((q * z + (x * math.cos(2 * math.pi * j / sides + sp) + y * math.sin(2 * math.pi * j / sides + sp)) * w * k / R) / np.sqrt(1 + (w * k / R) ** 2 * .55)) * R * sq for j in range(sides)]
        shape(m, [ring(1.0, .9), ring(.98, 1 + h * .3), ring(.62, 1 + h * rnd.uniform(.7, 1.15))], lambda i_, j, c, nn: cols[2] if i_ == 0 else (cols[1] if nn[2] > .45 else cols[0]), 'plate%d' % i, ends=(False, True))

def star(m, at, r, t, col, rot=(0, 0, 0), k=.48):
    """Пухлая пятиконечная звезда лицом в -Y и +Y."""
    M, o = rotm(*rot), A(*at); R = [M @ A(r * (1 if i % 2 == 0 else k) * math.sin(math.pi * i / 5), 0, r * (1 if i % 2 == 0 else k) * math.cos(math.pi * i / 5)) + o for i in range(10)]; shape(m, [[M @ A(0, t, 0) + o], R, [M @ A(0, -t, 0) + o]], col, 'star')

# ---------- декор ----------
@K.prop
def space_a(m):
    boulder(m, (0, 0, 1.2), (5.4, 4.8, 3.2), 3, 18, flat=-.4, dust='Dust'); boulder(m, (3.8, -3.0, .4), (2.4, 2.1, 1.7), 5, 12, flat=-.3)
    island(m, (1.4, 0, 11.0), 5.6, 1.1, 6.0, 2, 10, lean=(-.8, .3)); island(m, (-1.2, .4, 18.4), 3.9, .8, 4.6, 4, 9, lean=(.7, 0))
    for d, l, w, x, y, c in (((.1, 0, 1), 7.6, 1.55, -1.2, .4, 0), ((.75, .2, 1), 4.8, 1.0, .1, .5, 1), ((-.8, -.1, 1), 5.2, 1.1, -2.4, .2, 0), ((-.1, -.8, 1), 3.8, .9, -1.0, -.9, 1)): gem(m, (x, y, 18.8), d, l, w, ('Pink', 'PinkL', 'PinkD') if c else ('Cry', 'CryL', 'CryD'))
    for x, y, z, d, l, w in ((4.0, 1.2, 11.6, (.7, .3, 1), 4.0, .95), (4.9, -.6, 11.2, (1, -.3, .5), 3.0, .75), (-2.6, -2.2, 1.8, (-.6, -.5, 1), 4.4, 1.05)): gem(m, (x, y, z), d, l, w, ('Pink', 'PinkL', 'PinkD'))
    gem(m, (1.2, .2, 6.6), (-.15, .1, -1), 3.0, .8); gem(m, (-.8, .4, 15.0), (.15, 0, -1), 2.8, .7, ('Pink', 'PinkL', 'PinkD'))
    hoop(m, (.6, .2, 13.4), 7.4, .34, (14, -16, 0), 'Glow', 20, 3)
    for x, y, z, r, s in ((-5.6, .8, 9.6, 1.25, 7), (6.8, 2.0, 16.6, 1.05, 8), (-4.8, -2.0, 15.0, .8, 9)): boulder(m, (x, y, z), (r, r * .9, r * 1.1), s, 10)
    ground(m)

@K.prop
def space_b(m):
    boulder(m, (0, 0, .3), (4.2, 3.8, 1.9), 2, 16, flat=-.2, dust='Dust')
    rope(m, [(0, .6, 1), (.2, 1.4, 4.4), (0, .8, 7.6), (0, -.6, 9.6)], [1.3, .75, .7, 1.0], lambda i, j, c, n: ('Hull', 'Steel')[i % 2], 7, 7, group='stem')
    for a in (30, 150, 270): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); rope(m, [A(0, .7, 3.2) + d * .5, A(0, .5, 2.8) + d * 2.4, d * 3.6 + A(0, .4, .9)], [.6, .5, .55], 'Gold', 3, 4)
    n0 = len(m.t); n = 12; ring = lambda r, z, s=0: [A(r * math.cos(2 * math.pi * (j + s) / n), r * math.sin(2 * math.pi * (j + s) / n), z) for j in range(n)]
    for i in range(10): a = 2 * math.pi * i / 10; d = A(math.cos(a), math.sin(a), .2 + .3 * (i % 2)); leaf(m, d * 3.0 - A(0, 0, .5), d, (0, 0, 1), 4.4 - .5 * (i % 2), 1.55, ('Pink' if i % 2 else 'PinkL', 'PinkD'), .3, .2)
    shape(m, [[A(0, 0, -1.7)], ring(2.4, -1.2), ring(4.1, .3), ring(3.8, .5), ring(1.7, -.45, .5), [A(0, 0, -.6)]], lambda i, j, c, q: ('Hull2', 'Hull', 'Gold', 'Hull', 'Hull2')[i], 'dish')
    for i in range(3): a = 2 * math.pi * i / 3; rope(m, [(2.9 * math.cos(a), 2.9 * math.sin(a), .2), (.3 * math.cos(a), .3 * math.sin(a), 3.4)], .2, 'Steel', 1, 3)
    ball(m, (0, 0, 3.7), .95, ['GlowPink'], 6, 4); m.turn(n0, (52, 0, 0), (0, -.9, 10.4))
    for s, z, y, tl in ((1, 6.4, 1.3, -26), (-1, 4.6, 1.4, 20)):
        n0 = len(m.t); m.beam((0, 0, 0), (1.6, 0, 0), .4, .4, 'Steel', bevel=0); m.box((3.9, 0, 0), (5.0, 2.7, .42), 'Gold', bevel=0)
        for x in (2.35, 3.9, 5.45): m.box((x, 0, 0), (1.3, 2.2, .6), 'Cry' if x != 3.9 else 'CryD', bevel=0)
        m.turn(n0, (24, tl, 180 if s < 0 else 0), (.2 * s, y, z))
    ground(m)

@K.prop
def space_c(m):
    n = 12; rnd = np.random.default_rng(4); ring = lambda r, z, q=.12, s=0: [A(r * (1 + q * rnd.uniform(-1, 1)) * math.cos(2 * math.pi * (j + s) / n), r * (1 + q * rnd.uniform(-1, 1)) * math.sin(2 * math.pi * (j + s) / n), max(0, z * (1 + 2.2 * q * rnd.uniform(-1, 1)))) for j in range(n)]
    shape(m, [ring(7.6, 0), ring(5.9, 2.5, .13, .5), ring(5.0, 2.3, .12), ring(3.6, .4, .05, .5), [A(0, 0, .2)]], lambda i, j, c, q: ('Rock', 'RockL', 'RockD', 'Glow')[i], 'crater', ends=(False, False))
    plated(m, (0, 0, 5.0), 3.7, 17, ('Rock', 'RockL', 'RockD'), 'Glow', .34, 3)
    for d, l, w, c in (((.25, 0, 1), 5.6, 1.25, 1), ((-.55, .2, 1), 4.2, .95, 0), ((.2, -.75, 1), 3.6, .85, 0), ((.95, .3, .8), 3.6, .85, 1)): gem(m, A(0, 0, 5.0) + unit(A(*d)) * 3.2, d, l * .72, w, ('Pink', 'PinkL', 'PinkD') if c else ('Cry', 'CryL', 'CryD'))
    for a, r, s in ((40, 6.6, 1.2), (165, 6.9, .95), (285, 6.6, 1.1)): boulder(m, (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), .5), (s, s, s * .9), 6, 10, flat=-.5)
    ground(m)

@K.prop
def space_side(m):
    """Гряда астероидов. Подсыпка с периодом ровно 20,6, торцы одинаковы; глыбы и друзы лежат внутри секции."""
    L, w = 10.3, 2 * math.pi / 20.6; X = (-4.5, -2.6, .2, 2.7, 4.5); Z = (0, 1.9, 2.9, 1.8, 0); G = [[A(x + (.4 * math.sin(w * y + 2 * x) if 0 < i < 4 else 0), y, z * (1 + .2 * math.cos(w * y + .7 * i))) for i, (x, z) in enumerate(zip(X, Z))] for y in np.linspace(-L, L, 6)]
    for k, (a, b) in enumerate(zip(G, G[1:])):
        for i in range(4):
            q = ((a[i], a[i + 1], b[i + 1]), (a[i], b[i + 1], b[i])) if (i + k) % 2 else ((a[i], a[i + 1], b[i]), (a[i + 1], b[i + 1], b[i]))
            for P in q: P = np.array(P); m.t.append(['RockD' if i in (0, 3) else 'Rock', P if np.cross(P[1] - P[0], P[2] - P[0])[2] > 0 else P[[0, 2, 1]], [{'Body': 1.0}] * 3, 'mound'])
    for x, y, z, r, s in ((-.9, -6.6, 2.7, 2.5, 3), (1.0, -1.9, 2.8, 2.9, 5), (-1.1, 3.0, 2.6, 2.3, 7), (.6, 7.4, 2.9, 2.6, 8)): boulder(m, (x, y, z), (r, r * 1.05, r * .95), s, 12, dust='Dust')
    for x, y, d, l, wd, c in ((-2.4, -2.6, (-.7, .1, 1), 3.4, .8, 0), (-2.9, -1.2, (-.9, .5, .7), 2.4, .6, 1), (2.6, 4.9, (.6, 0, 1), 3.2, .8, 1)): gem(m, (x, y, 1.8), d, l, wd, ('Pink', 'PinkL', 'PinkD') if c else ('Cry', 'CryL', 'CryD'), 5)
    ground(m)

@K.prop
def space_bit1(m):
    for d, l, w, x, y, c in (((.1, .1, 1), 3.0, .68, 0, 0, 0), ((.9, -.2, 1), 2.2, .5, .5, -.1, 1), ((-.8, .3, 1), 2.0, .5, -.5, .1, 1)): gem(m, (x, y, .3), d, l, w, ('Pink', 'PinkL', 'PinkD') if c else ('Cry', 'CryL', 'CryD'))
    boulder(m, (0, 0, .1), (1.7, 1.5, .9), 4, 12, flat=-.1); ground(m)

@K.prop
def space_bit2(m):
    star(m, (0, 0, 1.3), 1.9, .75, 'Moon', (-24, 14, 0)); star(m, (0, 0, 1.3), 1.1, .92, 'GlowWarm', (-24, 14, 0))
    for x, y, r, s in ((-1.4, .7, .8, 5), (1.3, .8, .65, 6), (.3, -1.0, .6, 7)): boulder(m, (x, y, .15), (r, r, r * .8), s, 9, flat=-.2)
    ground(m)

# ---------- препятствия ----------
@K.prop
def space_o1(m):
    """Обломок мирной станции: жилой модуль упал набок и врылся в камни."""
    n0 = len(m.t); n = 12; ring = lambda x, r, jag=0: [A(x + jag * (((j * 5) % 7) / 3 - 1), r * math.cos(2 * math.pi * (j + .5) / n), r * math.sin(2 * math.pi * (j + .5) / n)) for j in range(n)]
    G = [ring(x, r, q) for x, r, q in ((-4.9, 1.5, 0), (-4.3, 2.6, 0), (-3.6, 3.0, 0), (-2.5, 3.0, 0), (-2.4, 3.3, 0), (-1.2, 3.3, 0), (-1.1, 3.0, 0), (1.5, 3.0, 0), (1.6, 3.3, 0), (2.7, 3.3, 0), (2.8, 3.0, 0), (4.0, 2.95, .75), (3.4, 2.5, .6), (1.8, 2.3, 0))]
    shape(m, G, lambda i, j, c, q: ('Steel', 'Hull2', 'Hull', 'Hull', 'Fire' if j % 2 else 'Navy', 'Hull', 'Hull', 'Hull', 'Fire' if j % 2 else 'Navy', 'Hull', 'Hull', 'Steel', 'Navy')[i], 'hull', ends=(True, False)); shape(m, [ring(1.9, 2.4), ring(2.2, 2.4)], 'GlowWarm', 'hull', ends=(False, True))
    for sy in (1, -1):
        for x in (-.45, .75): p = A(x, 2.75 * sy, .95); N = unit(A(0, 2.75 * sy, .95)); m.cyl(p - N * .3, p + N * .5, .78, .7, 'Gold', 8); m.cyl(p + N * .3, p + N * .62, .5, .46, 'GlowWarm', 8)
    m.turn(n0, (0, -20, 10), (0, 0, 4.2))
    # солнечная панель, одна ячейка выбита
    n0 = len(m.t); m.beam((0, 0, -1.2), (0, 0, 1.4), .5, .5, 'Steel', up=(0, 1, 0), bevel=0); m.box((0, 0, 3.0), (5.4, .4, 3.2), 'Gold', bevel=0)
    for x, z in ((-1.75, 2.3), (0, 2.3), (1.75, 2.3), (-1.75, 3.75), (0, 3.75)): m.box((x, 0, z), (1.5, .6, 1.2), 'Cry' if (x + z) % 2 > .5 else 'CryD', bevel=0)
    m.turn(n0, (12, 24, 14), (-1.3, .2, 5.6), .98)
    rope(m, [(3.2, .4, 5.6), (4.6, .8, 7.4), (4.2, .6, 8.6)], [.3, .3, .3], 'Steel', 3, 4); ball(m, (4.2, .6, 8.9), .7, ['GlowWarm'], 6, 4)
    for x, y, r, s in ((-3.6, -1.6, 2.0, 3), (-3.4, 1.9, 1.7, 4), (2.6, -2.2, 1.8, 6), (3.2, 1.9, 2.1, 8), (.2, 0, 2.6, 9)): boulder(m, (x, y, .3), (r, r, r * .8), s, 12, flat=-.4)
    ground(m)

@K.prop
def space_o2(m):
    """Кристалл в оправе: четыре золотых когтя держат его, как камень в перстне."""
    gem(m, (0, 0, 1.4), (.04, 0, 1), 9.0, 2.9, ('Pink', 'PinkL', 'PinkD'), 7, .62)
    for a, l, h in ((20, 2.8, 3.6), (100, 2.6, 4.4), (200, 2.9, 3.4), (285, 2.6, 4.2)): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); gem(m, d * 2.0 + A(0, 0, 1.4), d * .55 + A(0, 0, 1), h, .85, ('Pink', 'PinkL', 'PinkD'), 5)
    n = 14; ring = lambda r, z: [A(r * math.cos(2 * math.pi * (j + .5) / n), r * .84 * math.sin(2 * math.pi * (j + .5) / n), z) for j in range(n)]
    shape(m, [ring(5.2, 0), ring(5.0, 1.3), ring(4.3, 1.9), ring(2.6, 1.7)], lambda i, j, c, q: ('Fire' if j % 2 else 'Navy') if i == 0 else 'Gold' if i == 1 else 'GoldD', 'base', ends=(False, True))
    for a in (45, 135, 225, 315):
        d = A(math.cos(math.radians(a)) * 1.08, math.sin(math.radians(a)) * .84, 0); rope(m, [d * 3.9 + A(0, 0, 1.2), d * 5.0 + A(0, 0, 3.6), d * 4.5 + A(0, 0, 6.4), d * 2.5 + A(0, 0, 7.6)], [1.0, .85, .75, .6], lambda i, j, c, q: 'GlowWarm' if i == 2 else 'Gold' if q[2] > -.3 else 'GoldD', 6, 5, group='claw'); ball(m, d * 2.45 + A(0, 0, 7.6), .75, ['GoldD'], 6, 4)
    ground(m)

@K.prop
def space_r(m):
    """Маленькая луна: светлая и тёмная половины, по границе горящий шов. Ось качения Y."""
    N, B = 16, 7; F = [j / N + (.012 if j % 8 == 0 else -.028 if j % 8 == 1 else 0) for j in range(N)]; G = [[A(0, -5 * math.cos(math.pi * i / B), 5)] if i in (0, B) else [A(0, 0, 5) + A(math.cos(a) * math.sin(math.pi * i / B), -math.cos(math.pi * i / B), math.sin(a) * math.sin(math.pi * i / B)) * 5 * (1 if j % 8 > 1 else .985) for j in range(N) for a in [2 * math.pi * F[j] + (.12 * (1 if i % 2 else -1) if j % 8 < 2 else 0)]] for i in range(B + 1)]
    shape(m, G, lambda i, j, c, q: 'GlowWarm' if j % 8 == 0 else ('Moon', 'MoonS')[j // 8], 'ball')
    for th, y, r, g in ((60, .1, 1.75, 1), (110, -.55, 1.25, 0), (85, .72, 1.1, 0), (150, .4, 1.2, 0), (32, -.6, 1.0, 0), (240, -.1, 1.7, 1), (285, .55, 1.3, 0), (212, .6, 1.0, 0), (300, -.6, 1.25, 0)):
        t = math.radians(th); k = math.sqrt(1 - y * y); v = A(math.cos(t) * k, y, math.sin(t) * k); lit = th < 180; crater(m, A(0, 0, 5) + v * 4.86, v, r, ('MoonL', 'MoonD', 'GlowWarm' if g else 'MoonD') if lit else ('Rock', 'RockD', 'GlowWarm' if g else 'RockD'), 7, .2)
    k = 5 / max(np.linalg.norm((t[1] - A(0, 0, 5)) * A(1, 0, 1), axis=1).max() for t in m.t)
    for t in m.t: t[1] = (t[1] - A(0, 0, 5)) * k + A(0, 0, 5)

@K.prop
def space_s(m):
    """Метеорит: раскалённая глыба носом вниз, огонь хвоста закручен вверх."""
    plated(m, (0, 0, 4.4), 4.3, 18, ('FireD', 'Fire', 'Plum'), 'GlowWarm', .3, 2, sq=(1, 1, 1.04))
    for i, (a, r, h, w, tw, c) in enumerate(((0, 3.3, 12.0, 1.9, 40, 0), (72, 3.2, 10.6, 1.7, 46, 1), (144, 3.3, 12.6, 1.9, 40, 0), (216, 3.2, 10.2, 1.7, 46, 1), (288, 3.3, 11.4, 1.8, 40, 0))):
        f = lambda q, R, z: A(R * math.cos(math.radians(a + q)), R * math.sin(math.radians(a + q)), z); m.lock([f(0, r, 5.2), f(tw * .3, r * 1.5, 8.6), f(tw, r * .9, 5 + h * .72), f(tw * 1.9, r * .35, 4.6 + h)], w, w * .55, tuple(f(0, 1, 0)), ('FireD', 'Fire') if c else ('Fire', 'Gold'), 'Body', 'tail', n=5, w0=.8, border=.5, zig=.5, mirror=False)
    m.lock([(0, 0, 6), (.6, 0, 10), (-.8, .3, 14), (.4, 0, 17.6)], 2.4, 2.0, (0, 1, 0), ['GlowWarm'], 'Body', 'tail', n=5, sides=6, w0=.95, mirror=False)
    for x, y, z, r in ((3.6, 1.6, 12.6, .7), (-3.4, -1.4, 13.6, .6), (1.4, -3.2, 15.0, .5)): boulder(m, (x, y, z), (r, r, r * 1.2), 6, 9, ('Fire', 'Gold', 'FireD'))
    ground(m)

# ---------- главные кадры ----------
@K.prop
def space_gate(m):
    """Месяц лёг рогами вниз. Внутренняя кромка обходит проём 64 x 24 и светится."""
    IN = [(35.6, 0), (35.2, 8), (34.4, 16), (32.9, 24.6), (27, 29.4), (18, 31.8), (8.5, 32.8), (0, 33)]; OUT = [(40, 0), (43.4, 8), (45, 17), (42.8, 28), (37, 36), (27.5, 41.6), (14.5, 44.8), (0, 46)]; T = [2.0, 3.6, 5.0, 6.2, 7.2, 7.8, 8.2, 8.4]
    full = lambda V: [(x, z) for x, z in V] + [(-x, z) for x, z in V[-2::-1]]; I, O, TT = spline([(x, 0, z) for x, z in full(IN)]), spline([(x, 0, z) for x, z in full(OUT)]), steps(T + T[-2::-1]); n = 24; G = []
    for i in range(n + 1): s = i / n; a, b, t = I(s), O(s), TT(s); G.append([a + (b - a) * k + A(0, y * t, 0) for k, y in ((.0, .16), (.34, .86), (.72, .8), (1.0, .2), (1.0, -.2), (.72, -.8), (.34, -.86), (.0, -.16))])
    shape(m, G, lambda i, j, c, q: ('MoonD', 'Moon', 'MoonL', 'MoonL', 'MoonL', 'Moon', 'MoonD', 'Glow')[j], 'moon')
    at = lambda s, k, y: (lambda a, b, t: (a + (b - a) * k + A(0, y * t * (.83 if .3 < k < .76 else .5), 0)))(I(s), O(s), TT(s))
    for sy in (1, -1):
        for s, k, r in ((.12, .52, 2.3), (.2, .5, 3.0), (.29, .56, 3.6), (.4, .5, 2.6), (.5, .56, 4.0), (.61, .5, 2.8), (.71, .56, 3.4), (.8, .5, 2.6), (.88, .52, 2.4)): crater(m, at(s if sy > 0 else 1 - s, k, sy), (0, sy, .06), r, sides=8, h=.2)
    belt(m, (0, 0, 39.5), (19.5, 22.5, 25.5), 1.0, (9, 7, 0), ('Pink', 'PinkL'), 30, .66, 'GlowPink')
    for x, l, r, c in ((-21, 5.0, 1.9, 'Gold'), (-11, 3.4, 2.3, 'GlowWarm'), (0, 4.6, 2.7, 'GlowWarm'), (11, 3.2, 2.2, 'GlowWarm'), (21, 4.6, 1.9, 'Gold')): z = 32.6 - (abs(x) / 21) ** 3 * 1.4; r = min(r, (z - l + 1.4 - 24.6)); m.beam((x, 0, z + .5), (x, 0, z - l + 1.2), .35, .35, 'MoonL', up=(0, 1, 0), bevel=0); star(m, (x, 0, z - l), r, r * .42, c)
    for s in (1, -1):
        for x, y, z, r, sd in ((38.4, 4.6, 1.4, 4.6, 3), (39.6, -4.4, 1.0, 4.2, 5), (41.4, .6, 2.0, 3.6, 7), (36.2, 0, .6, 3.0, 8)): boulder(m, (x * s, y, z), (min(r, 45 - x), r, r * 1.1), sd, 14, flat=-.5, dust='Dust')
        for x, y, z, d, l, w, c in ((37.2, 5.6, 3.6, (-.12, .5, 1), 9.5, 1.7, 0), (40.6, 4.6, 4.4, (.25, .4, 1), 7, 1.4, 1), (35.6, 7.6, 1.4, (-.2, 1, .8), 5, 1.1, 1), (38.0, -6.0, 3.0, (-.05, -.5, 1), 8.6, 1.6, 1), (41.2, -4.6, 3.6, (.2, -.3, 1), 6, 1.3, 0)): gem(m, (x * s, y, z), (d[0] * s, d[1], d[2]), l, w, ('Pink', 'PinkL', 'PinkD') if (c + (s > 0)) % 2 else ('Cry', 'CryL', 'CryD'))
    ground(m)

@K.prop
def space_big(m):
    """Небесный кит: скелет плывёт над скалами, в рёбрах планета с кольцом. Голова в +X, хвост вверх в -X."""
    ball(m, (0, 0, 78), 32, ('Peach', 'Coral', 'Peach', 'MoonL', 'Plum', 'Coral', 'Plum'), 18, 10, (16, -14, 0)); belt(m, (0, 0, 78), (42, 50, 53, 62), 2.4, (20, -14, 0), ('Pink', 'Plum', 'PinkL'), 34, 1, 'GlowPink')
    ground(m)

K.done()
