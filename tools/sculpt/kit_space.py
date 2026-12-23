"""Мир «космос»: 12 предметов одного набора. Замысел: ночь без воздуха, всё парит и светится само. Земля тёмно-синяя, небо почти чёрное, поэтому камень светлый, сиреневый, с пылью сверху, а месяц, кость и обшивка кремовые: их видно за сто шагов.
Правило цвета: голубой и розовый свет это декор, тёплый жёлтый с оранжевым это опасность (o1, o2, r, s).
a три парящие скалы одна над другой, наверху корона кристаллов, вокруг ходит наклонное кольцо света (`Spin`); b антенна-цветок: тарелка с лепестками, солнечные листья, тычинка-маячок; c метеорит в кратере: кора треснула, внутри холодный свет, из темени растут кристаллы;
side пухлые лунные холмы с кратерами и друзами; bit1 друза; bit2 пухлая упавшая звезда в кратере; o1 обломок мирной станции: модуль с иллюминаторами, полосатый пояс, погнутая солнечная панель; o2 кристалл в золотой оправе с когтями; r луна: светлая и тёмная половины, между ними горящий шов;
s метеорит с хвостом огня вверх; gate месяц лёг рогами на обочины: арка из луны, вокруг неё кольцо, под ней звёзды на нитках; big скелет небесного кита, в его рёбрах вместо сердца планета с кольцом.
Ворота и кита игрок видит со стороны +Y: главные виды там."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
from scipy.spatial import SphericalVoronoi
from mathutils.bvhtree import BVHTree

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

CY, PK = ('Cry', 'CryL', 'CryD', 'Glow'), ('Pink', 'PinkL', 'PinkD', 'GlowPink')
def gem(m, at, d, l, w, cols=CY, sides=6, neck=.66, spin=.3, tip=None):
    """Кристалл: грани трёх тонов, скошенная верхушка светлее."""
    d = unit(A(*d)); x = unit(np.cross(d, A(.3, 1, .2))); u = np.cross(d, x); o = A(*at); ring = lambda t, k: [o + d * l * (t + .05 * math.cos(2.1 * j)) + (x * math.cos(2 * math.pi * j / sides + spin) + u * math.sin(2 * math.pi * j / sides + spin)) * w * k for j in range(sides)]
    shape(m, [ring(-.08, .72), ring(neck, 1.0), [o + d * l + x * w * .2]], lambda i, j, c, q: cols[3] if i and j % 3 == 0 else cols[1] if i and j % 3 == 1 else cols[1] if q[2] > .55 else (cols[0], cols[2], cols[0], cols[1])[j % 4] if i == 0 else cols[0], 'gem', ends=(False, False))

def crater(m, p, n, r, cols=('MoonL', 'MoonD', 'MoonS'), sides=7, h=.24, wide=1.2, wob=0.0, seed=1, hill=None):
    """Кратер: вал, внутренний скат, дно. wide подошва вала, wob неровность края: ровный шестигранник читался гайкой. hill (BVHTree): кольца ложатся на склон, иначе кратер торчит из него ведром."""
    e = 1 + wob * np.random.default_rng(seed).uniform(-1, 1, (sides, 2))
    n = unit(A(*n)); x = unit(np.cross(n, A(.3, .2, 1) if abs(n[2]) < .9 else A(1, 0, 0))); y = np.cross(n, x); ring = lambda k, z: [A(*p) + (x * math.cos(2 * math.pi * j / sides) + y * math.sin(2 * math.pi * j / sides)) * r * k * e[j, 0] + n * r * z * e[j, 1] for j in range(sides)]
    lie = lambda R, z: [A(*hill.ray_cast(q + n * 9, -n)[0]) + n * r * z * e[j % sides, 1] for j, q in enumerate(R)]; G = [lie(ring(wide, 0), -.05), lie(ring(.9, 0), h), lie(ring(.62, 0), .1), lie([A(*p)], .12)] if hill else [ring(wide, -h * .9), ring(.88, h), ring(.6, h * .2), [A(*p) + n * r * h * .2]]
    shape(m, G, lambda i, j, c, q: cols[i], 'crater', ends=(False, False))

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

def plated(m, at, R, n, cols, glow, h=.14, seed=1, gap=.84, sq=(1, 1, 1), top=.86, skip=None):
    """Глыба с треснувшей корой: светящееся ядро, поверх плиты-многоугольники, между ними ровные щели света. cols: плита, верхняя плита, скос."""
    o, sq = A(*at), A(*sq) * R; rnd = np.random.default_rng(seed); i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = i * 2.39996 + seed; P = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) + rnd.normal(0, .1, (n, 3)); P /= np.linalg.norm(P, axis=1)[:, None]
    m.stone(o, tuple(sq * .94), glow, seed, 24, flat=-9); V = SphericalVoronoi(P, 1); V.sort_vertices_of_regions()
    for k, r in enumerate(V.regions):
        if skip and skip(P[k]): continue
        q = [V.vertices[x] for x in r]; q = [a for a, b in zip(q, q[1:] + q[:1]) if np.linalg.norm(a - b) > .16]; c = sum(q) / len(q); lift = 1 + h * rnd.uniform(.6, 1.3); ring = lambda g, z: [o + (c + (a - c) * g) * z * sq for a in q]
        shape(m, [ring(gap, .9), ring(gap, lift), ring(gap * top, lift + h * .55)], lambda i_, j, w, nn: cols[2] if i_ == 0 else cols[1] if nn[2] > .5 else cols[0], 'plate%d' % k, ends=(False, True))

def star(m, at, r, t, col, rot=(0, 0, 0), k=.48):
    """Пухлая пятиконечная звезда лицом в -Y и +Y."""
    M, o = rotm(*rot), A(*at); R = [M @ A(r * (1 if i % 2 == 0 else k) * math.sin(math.pi * i / 5), 0, r * (1 if i % 2 == 0 else k) * math.cos(math.pi * i / 5)) + o for i in range(10)]; shape(m, [[M @ A(0, t, 0) + o], R, [M @ A(0, -t, 0) + o]], col, 'star')

def petal(m, p, d, up, l, w, cols, t=.4, cup=.25, group='leaf'):
    """Круглый лепесток: семь точек по краю, выпуклая середина. cols: лицо, изнанка."""
    d, u = unit(A(*d)), A(*up); u = unit(u - d * (u @ d)); x = np.cross(d, u); p = A(*p); E = [p + d * l * a + x * w * b + u * cup * l * a * a for a, b in ((0, -.3), (.42, -.92), (.8, -.8), (1.04, 0), (.8, .8), (.42, .92), (0, .3))]; c = p + d * l * .55 + u * cup * l * .2
    shape(m, [[c + u * t * .3], E, [c - u * t]], lambda i, j, a, b: cols[i], group)

def fit(m, x=None, y=None, z=None):
    """Подогнать габарит к таблице: сжать по осям, если вышло больше."""
    P = np.concatenate([t[1] for t in m.t]); k = A(*[min(1, w / s) if w else 1 for w, s in zip((x, y, z), P.max(0) - P.min(0))])
    for t in m.t: t[1] = t[1] * k

# ---------- декор ----------
@K.prop(nodes={'Spin': (.6, .2, 14.5)})
def space_a(m):
    boulder(m, (0, 0, 1.2), (5.8, 5.2, 3.4), 3, 18, flat=-.4, dust='Dust'); boulder(m, (4.4, -3.0, .4), (2.6, 2.3, 1.9), 5, 12, flat=-.3); boulder(m, (-4.4, 2.4, .3), (2.2, 2.4, 1.5), 7, 12, flat=-.3)
    island(m, (1.4, 0, 11.0), 6.0, 1.1, 6.2, 2, 10, lean=(-.8, .3)); island(m, (-1.2, .4, 18.0), 4.3, .8, 4.8, 4, 9, lean=(.7, 0))
    for d, l, w, x, y, c in (((.08, 0, 1), 8.0, 1.75, -1.2, .4, 0), ((.8, .25, 1), 5.4, 1.2, .3, .6, 1), ((-.85, -.1, 1), 5.6, 1.25, -2.6, .2, 0), ((-.1, -.9, 1), 4.6, 1.1, -1.0, -1.1, 1), ((-.2, .9, 1), 4.2, 1.0, -1.4, 1.8, 1)): gem(m, (x, y, 18.4), d, l, w, PK if c else CY)
    for x, y, z, d, l, w, c in ((4.2, 1.2, 11.6, (.7, .3, 1), 4.8, 1.15, 1), (5.0, -.8, 11.0, (1, -.4, .5), 2.3, .95, 0), (-2.6, -2.4, 1.8, (-.6, -.5, 1), 5.0, 1.2, 1), (-1.4, -3.6, 1.4, (-.2, -1, .8), 3.4, .95, 0), (-3.6, -.6, 11.2, (-.8, -.2, 1), 3.6, .9, 1)): gem(m, (x, y, z), d, l, w, PK if c else CY)
    gem(m, (1.2, .2, 6.4), (-.15, .1, -1), 3.4, 1.0); gem(m, (-.8, .4, 14.4), (.15, 0, -1), 3.0, .9, PK)
    n0 = len(m.t); hoop(m, (.6, .2, 14.5), 7.9, .5, (14, -16, 0), 'Glow', 20, 3); m.on(n0, 'Spin')
    for x, y, z, r, s in ((-6.0, .8, 7.9, 1.5, 7), (6.8, 2.0, 19.6, 1.25, 8), (-6.0, -2.2, 19.2, 1.0, 9)): boulder(m, (x, y, z), (r, r * .9, r * 1.1), s, 10)
    ground(m)

@K.prop(nodes={'Sway': (0, -.6, 9.2)})
def space_b(m):
    boulder(m, (0, 0, .3), (4.4, 4.0, 2.0), 2, 16, flat=-.2, dust='Dust')
    rope(m, [(0, .6, 1), (.2, 1.5, 4.2), (0, .8, 7.2), (0, -.6, 9.2)], [1.5, .95, .85, 1.2], lambda i, j, c, n: 'Glow' if i in (2, 5) else 'Hull' if n[2] > -.2 else 'Hull2', 7, 7, group='stem')
    for a in (30, 150, 270): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); rope(m, [A(0, .7, 3.4) + d * .5, A(0, .5, 3.0) + d * 2.6, d * 3.9 + A(0, .4, .9)], [.75, .6, .7], 'Gold', 3, 4)
    n0 = len(m.t); n = 12; ring = lambda r, z, s=0: [A(r * math.cos(2 * math.pi * (j + s) / n), r * math.sin(2 * math.pi * (j + s) / n), z) for j in range(n)]
    for i in range(10): a = 2 * math.pi * i / 10; k = i % 2; petal(m, A(math.cos(a), math.sin(a), 0) * 3.2 - A(0, 0, .35 * k), (math.cos(a), math.sin(a), .1 + .1 * k), (0, 0, 1), 4.3 - .5 * k, 1.75, ('PinkL', 'Pink') if k else ('Pink', 'PinkL'))
    shape(m, [[A(0, 0, -1.7)], ring(2.5, -1.2), ring(4.0, .3), ring(3.7, .55), ring(1.7, -.45, .5), [A(0, 0, -.6)]], lambda i, j, c, q: ('Hull2', 'Hull' if j % 3 else 'Cry', 'Gold', 'Hull', 'Hull2')[i], 'dish')
    for i in range(3): a = 2 * math.pi * i / 3; rope(m, [(2.9 * math.cos(a), 2.9 * math.sin(a), .2), (.3 * math.cos(a), .3 * math.sin(a), 3.4)], .24, 'Steel', 1, 3)
    ball(m, (0, 0, 3.7), 1.15, ['GlowPink'], 6, 4); m.turn(n0, (52, 0, 0), (0, -.9, 9.9)); m.on(n0)
    for s, z, y, tl in ((1, 6.2, 1.3, -28), (-1, 4.6, 1.4, 22)):
        n0 = len(m.t); m.beam((0, 0, 0), (1.6, 0, 0), .5, .5, 'Steel', bevel=0); m.box((3.9, 0, 0), (5.0, 3.0, .5), 'Gold', bevel=0)
        for x in (2.35, 3.9, 5.45): m.box((x, 0, 0), (1.25, 2.4, .72), 'Cry' if x != 3.9 else 'CryD', bevel=0)
        m.turn(n0, (24, tl, 180 if s < 0 else 0), (.2 * s, y, z))
    ground(m)

@K.prop
def space_c(m):
    n = 12; rnd = np.random.default_rng(4); ring = lambda r, z, q=.12, s=0: [A(r * (1 + q * rnd.uniform(-1, 1)) * math.cos(2 * math.pi * (j + s) / n), r * (1 + q * rnd.uniform(-1, 1)) * math.sin(2 * math.pi * (j + s) / n), max(0, z * (1 + 2.4 * q * rnd.uniform(-1, 1)))) for j in range(n)]
    shape(m, [ring(7.6, 0), ring(5.9, 2.4, .13, .5), ring(5.0, 2.2, .12), ring(3.6, .4, .05, .5), [A(0, 0, .2)]], lambda i, j, c, q: ('Rock' if j % 3 else 'RockD', 'RockL', 'RockD', 'Glow')[i], 'crater', ends=(False, False))
    plated(m, (0, 0, 4.9), 4.0, 17, ('RockD', 'Rock', 'Navy'), 'Glow', .13, 3, skip=lambda q: q[2] < -.72)
    for d, l, w, c in (((.2, 0, 1), 5.2, 1.5, 1), ((-.65, .2, 1), 4.0, 1.1, 0), ((.2, -.8, 1), 3.6, 1.0, 0), ((1, .3, .8), 3.6, 1.0, 1), ((.1, .9, .8), 3.2, .9, 1)): gem(m, A(0, 0, 4.9) + unit(A(*d)) * 3.7, d, l * .72, w, PK if c else CY)
    for a, r, s in ((40, 6.6, 1.4), (165, 6.8, 1.2), (285, 6.6, 1.3)): boulder(m, (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), .5), (s, s, s * .9), 6, 10, flat=-.5, dust='Dust')
    ground(m)

def hills(m, B, k, pits, rock, gems):
    """Лунная гряда: пухлые холмы, в них пологие кратеры pits (место, нормаль, радиус), лежит астероид rock (место, полуоси), растут друзы gems. Концы одинаковы, стык в складке."""
    m.bank(B, [(-4.5, 0), (-4.2, 1.8), (-2.4, 3.6), (.8, 4.0), (4.5, 0)], k, ['RockD', 'Rock', 'RockL', 'Rock'], .7, .3)
    hill = BVHTree.FromPolygons(np.concatenate([t[1] for t in m.t]).tolist(), [(i, i + 1, i + 2) for i in range(0, 3 * len(m.t), 3)])
    for i, (p, n, r) in enumerate(pits): crater(m, p, n, r, ('RockL', 'Rock', 'RockD'), 9, .26, 1.35, .14, i + 2, hill)
    boulder(m, *rock, 3, 12, dust='Dust')
    for x, y, d, l, wd, c in gems: gem(m, (x, y, 1.4), d, l, wd, PK if c else CY, 5)
    ground(m)

@K.prop
def space_side(m): hills(m, (-10.3, -1.6, 10.3), (1.0, 1.12), (((-2.9, 6.2, 3.5), (-.62, .05, .8), 2.3), ((-3.2, -7.2, 3.0), (-.7, -.1, .7), 1.5)), ((-.9, -4.6, 3.6), (2.2, 2.3, 2.1)), ((-2.2, -1.9, (-.3, .1, 1), 5.4, 1.2, 0), (-2.7, -.2, (-.4, .5, .8), 3.6, .9, 1), (-2.7, -3.4, (-.4, -.4, .9), 3.0, .8, 1), (-1.6, 2.6, (-.4, 0, 1), 4.6, 1.0, 1)))

@K.prop
def space_side2(m): hills(m, (-10.3, 3.0, 10.3), (1.14, .94), (((-2.0, -3.6, 4.0), (-.55, 0, .85), 2.4), ((-3.0, 6.8, 2.9), (-.7, 0, .7), 1.5)), ((.4, 1.4, 3.4), (1.7, 1.9, 1.8)), ((-2.4, 3.2, (-.3, -.1, 1), 4.8, 1.1, 1), (-2.8, 1.6, (-.4, -.4, .8), 3.2, .85, 0), (.6, -8.4, (.1, -.1, 1), 4.6, 1.0, 0)))

@K.prop
def space_bit1(m):
    for d, l, w, x, y, c in (((.1, .1, 1), 3.0, .72, 0, 0, 0), ((.9, -.2, 1), 2.2, .55, .5, -.1, 1), ((-.8, .3, 1), 2.0, .55, -.5, .1, 1), ((.1, -1, .9), 1.8, .5, .1, -.5, 0)): gem(m, (x, y, .3), d, l, w, PK if c else CY)
    boulder(m, (0, 0, .1), (1.7, 1.5, .9), 4, 12, flat=-.1, dust='Dust'); ground(m); fit(m, z=3)

@K.prop
def space_bit2(m):
    """Упавшая звезда: пухлая, со светящейся серединой, торчит из своего кратера."""
    crater(m, (0, 0, .28), (0, 0, 1), 1.5, ('Rock', 'RockL', 'RockD'), 9, .24, 1.3, .16, 4); n0 = len(m.t)
    for s in (1, -1): m.net([[A(r * (1 if j % 2 else .6) * math.sin(math.pi * j / 5 * s), -s * y, r * (1 if j % 2 else .6) * math.cos(math.pi * j / 5)) for j in range(10)] for r, y in ((1.75, 0), (1.05, .55), *([(.5, .64)] if s > 0 else []), (0, .68))], ['Pink', 'PinkL', 'GlowPink'], 'round', loop=True)
    m.turn(n0, (-14, 14, 20), (0, 0, 1.45)); ground(m); fit(m, z=3)

# ---------- препятствия ----------
@K.prop
def space_o1(m):
    """Обломок мирной станции: жилой модуль упал набок и врылся в камни."""
    n0 = len(m.t); n = 12; ring = lambda x, r, jag=0: [A(x + jag * (((j * 5) % 7) / 3 - 1), r * math.cos(2 * math.pi * (j + .5) / n), r * math.sin(2 * math.pi * (j + .5) / n)) for j in range(n)]
    G = [ring(x, r, q) for x, r, q in ((-4.9, 1.5, 0), (-4.3, 2.6, 0), (-3.6, 3.0, 0), (-2.5, 3.0, 0), (-2.4, 3.3, 0), (-1.2, 3.3, 0), (-1.1, 3.0, 0), (1.5, 3.0, 0), (1.6, 3.3, 0), (2.7, 3.3, 0), (2.8, 3.0, 0), (4.0, 2.95, .75), (3.4, 2.5, .6), (1.8, 2.3, 0))]
    shape(m, G, lambda i, j, c, q: ('Steel', 'Hull2', 'Hull', 'Hull', 'Fire' if j % 2 else 'Navy', 'Hull', 'Hull', 'Hull', 'Fire' if j % 2 else 'Navy', 'Hull', 'Hull', 'Steel', 'Navy')[i], 'hull', ends=(True, False)); shape(m, [ring(1.9, 2.4), ring(2.2, 2.4)], 'GlowWarm', 'hull', ends=(False, True))
    for sy in (1, -1):
        for x, r in ((.2, 1.12), (-3.05, .62)): p = A(x, 2.75 * sy, .95); N = unit(A(0, 2.75 * sy, .95)); m.cyl(p - N * .3, p + N * .5, r, r * .9, 'Gold', 8 if r > 1 else 6); m.cyl(p + N * .3, p + N * .62, r * .66, r * .6, 'GlowWarm', 8 if r > 1 else 6)
    m.turn(n0, (0, -20, 10), (0, 0, 4.2), 1.05)
    # солнечная панель, одна ячейка выбита
    n0 = len(m.t); m.beam((0, 0, -1.2), (0, 0, 1.4), .5, .5, 'Steel', up=(0, 1, 0), bevel=0); m.box((0, 0, 3.0), (5.4, .4, 3.2), 'Gold', bevel=0)
    for x, z in ((-1.75, 2.3), (0, 2.3), (1.75, 2.3), (-1.75, 3.75), (0, 3.75)): m.box((x, 0, z), (1.5, .6, 1.2), 'Cry' if (x + z) % 2 > .5 else 'CryD', bevel=0)
    m.turn(n0, (12, 24, 14), (-1.3, .2, 5.7), .98)
    rope(m, [(3.2, .4, 5.8), (4.7, .8, 7.4), (4.3, .6, 8.8)], [.32, .3, .3], 'Steel', 3, 4); ball(m, (4.3, .6, 9.1), .8, ['GlowWarm'], 6, 4)
    for x, y, r, s in ((-3.7, -1.6, 2.1, 3), (-3.5, 1.9, 1.8, 4), (2.7, -2.3, 1.9, 6), (3.4, 1.9, 2.1, 8), (.2, 0, 2.6, 9)): boulder(m, (x, y, .3), (r, r, r * .8), s, 12, flat=-.4)
    ground(m)

@K.prop
def space_o2(m):
    """Кристалл в оправе: четыре золотых лапки держат его, как камень в перстне, обод полосатый."""
    gem(m, (0, 0, 1.4), (.04, 0, 1), 9.2, 3.0, PK, 7, .62)
    for a, l, h in ((20, 2.8, 3.6), (100, 2.6, 4.4), (200, 2.9, 3.4), (285, 2.6, 4.2)): d = A(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); gem(m, d * 2.0 + A(0, 0, 1.4), d * .55 + A(0, 0, 1), h, .9, PK, 5)
    n = 14; ring = lambda r, z: [A(r * math.cos(2 * math.pi * (j + .5) / n), r * .8 * math.sin(2 * math.pi * (j + .5) / n), z) for j in range(n)]
    shape(m, [ring(5.55, 0), ring(5.35, 1.4), ring(4.5, 2.0), ring(2.6, 1.8)], lambda i, j, c, q: ('Fire' if j % 2 else 'Navy') if i == 0 else 'Gold' if i == 1 else 'GoldD', 'base', ends=(False, True))
    for a in (45, 135, 225, 315):
        d = A(math.cos(math.radians(a)) * 1.08, math.sin(math.radians(a)) * .8, 0); rope(m, [d * 4.0 + A(0, 0, 1.2), d * 5.2 + A(0, 0, 3.6), d * 4.6 + A(0, 0, 6.4), d * 2.6 + A(0, 0, 7.7)], [1.05, .9, .8, .65], lambda i, j, c, q: 'GlowWarm' if i == 2 else 'Gold' if q[2] > -.3 else 'GoldD', 6, 5, group='claw'); ball(m, d * 2.55 + A(0, 0, 7.7), .85, ['GoldD'], 6, 4)
    ground(m)

@K.prop
def space_r(m):
    """Расколотая луна: светлая и тёмная половины, между ними по кругу горящая трещина ровной ширины. Ось качения Y."""
    n = 18; O = A(0, 0, 5); ring = lambda la, zig, s=0: [O + 5 * A(math.cos(t) * math.cos(b), math.sin(t) * math.cos(b), math.sin(b)) for j in range(n) for t, b in [(2 * math.pi * (j + s) / n, math.radians(la + zig * (1 if j % 2 else -1) + zig * .7 * math.sin(j * 2.1)))]]
    dent = lambda R, k: [O + (p - O) * k for p in R]
    shape(m, [[O - A(0, 0, 5)], ring(-62, 0, .5), ring(-34, 2), ring(-8.5, 5), dent(ring(-6, 5), .93), dent(ring(6, 5), .93), ring(8.5, 5), ring(34, 2), ring(62, 0, .5), [O + A(0, 0, 5)]], lambda i, j, c, q: ('Plum', 'MoonS', 'MoonS', 'Fire', 'GlowWarm', 'Fire', 'Moon', 'Moon', 'MoonL')[i], 'round')
    for th, y, r, g in ((60, .12, 1.9, 1), (113, -.45, 1.45, 0), (84, .72, 1.3, 0), (143, .4, 1.25, 0), (40, -.6, 1.15, 0), (240, -.12, 1.85, 1), (293, .45, 1.5, 0), (228, .68, 1.2, 0), (300, -.55, 1.3, 0)):
        t = math.radians(th); k = math.sqrt(1 - y * y); v = A(math.cos(t) * k, y, math.sin(t) * k); crater(m, O + v * 4.72, v, r, ('MoonL', 'MoonD', 'GlowWarm' if g else 'Peach') if th < 180 else ('Rock', 'RockD', 'GlowWarm' if g else 'Navy'), 7, .16)
    k = 5.08 / max(np.linalg.norm((t[1] - O) * A(1, 0, 1), axis=1).max() for t in m.t)
    for t in m.t: t[1] = (t[1] - O) * k + O

@K.prop
def space_s(m):
    """Метеорит: раскалённая глыба носом вниз, кора треснула, хвост огня закручен вверх."""
    plated(m, (0, 0, 4.4), 4.5, 18, ('FireD', 'Fire', 'Plum'), 'GlowWarm', .14, 2, skip=lambda q: q[2] > .8)
    f = lambda a, R, z: A(R * math.cos(math.radians(a)), R * math.sin(math.radians(a)), z)
    for i, (h, w, r1) in enumerate(((13.2, 1.9, 2.6), (10.2, 1.6, 4.6), (14.8, 1.9, 2.2), (9.8, 1.6, 4.7), (12.4, 1.8, 3.0), (10.8, 1.6, 4.4))):
        a = 60 * i; m.lock([f(a, 3.0, 5.0), f(a + 6, 5.6, 7.6), f(a + 34, 3.9 if r1 < 4 else 4.2, h * .78), f(a + 62, r1, h + .6)], w, w * .6, tuple(f(a, 1, .2)), ('Fire', 'Gold') if i % 2 == 0 else ('FireD', 'Fire'), 'Body', 'tail', n=4, w0=.8, border=.5, zig=.5, mirror=False)
    m.lock([(0, 0, 6), (1.2, 0, 11), (-1.6, .4, 13.6), (1.2, 0, 17.8)], 2.7, 2.4, (0, 1, 0), ['GlowWarm'], 'Body', 'tail', n=6, sides=6, w0=.95, mirror=False)
    for x, y, z, r in ((4.4, 1.6, 12.0, .9), (-3.8, -1.8, 13.8, .8), (1.8, -3.2, 15.6, .65)): boulder(m, (x, y, z), (r, r, r * 1.2), 6, 8, ('Fire', 'Gold', 'FireD'))
    ground(m)

# ---------- главные кадры ----------
@K.prop
def space_gate(m):
    """Месяц лёг рогами вниз: слева толстый, справа тонкий. Внутренняя кромка обходит проём 64 x 24 и светится, вокруг середины кольцо, у плеча своя планетка."""
    IN = [(35.0, 0), (35.0, 8), (34.4, 16), (32.9, 24.6), (27, 29.4), (18, 31.8), (8.5, 32.8), (0, 33)]; IN += [(-x, z) for x, z in IN[-2::-1]]
    OUT = [(37.4, 0), (41.4, 8), (43.4, 17), (41.2, 27.5), (35, 35.5), (25.5, 40.6), (13.5, 43.8), (0, 45.4), (-13.5, 46), (-27, 44.8), (-37.5, 39.6), (-44, 30), (-45, 17.5), (-42.8, 8), (-38, 0)]; T = [1.2, 3.0, 4.6, 5.8, 6.6, 7.2, 7.8, 8.4, 8.8, 9.0, 8.8, 7.6, 5.8, 3.6, 1.2]
    I, O, TT = spline([(x, 0, z) for x, z in IN]), spline([(x, 0, z) for x, z in OUT]), steps(T); n = 26; G = []
    for i in range(n + 1): s = i / n; a, b, t = I(s), O(s), TT(s); w = .02 * (1 if i % 2 else -1); G.append([a + (b - a) * k + A(0, y * t, 0) for k, y in ((.0, .3), (.09, .56), (.3 + w, .9), (.78 + w, .84), (1.0, .2), (1.0, -.2), (.78 + w, -.84), (.3 + w, -.9), (.09, -.56), (.0, -.3))])
    shape(m, G, lambda i, j, c, q: ('Glow', 'Peach', 'Moon', 'MoonL', 'MoonL', 'MoonL', 'Moon', 'Peach', 'Glow', 'Glow')[j], 'moon')
    for sy in (1, -1):
        for s, k, r in ((.13, .54, 1.6), (.21, .54, 2.2), (.285, .5, 1.6), (.36, .56, 2.7), (.43, .72, 1.3), (.5, .5, 3.3), (.575, .66, 1.7), (.665, .53, 4.0), (.735, .38, 1.7), (.8, .56, 3.1), (.885, .54, 2.1)):
            a, b, t = I(s), O(s), TT(s); d = (O(s + .02) - O(s - .02)) / 2 + A(0, sy * .87 * (TT(s + .02) - TT(s - .02)) / 2, 0); v = np.cross(d, (b - a) * .48 - A(0, sy * .06 * t, 0)); v = unit(v * np.sign(v[1] * sy)); crater(m, a + (b - a) * k + A(0, sy * t * (.9 - .06 * (k - .3) / .48), 0) + v * .12, v, r, ('MoonL', 'MoonD', 'MoonS'), 7, .15)
    belt(m, (0, 0, 39.6), (20, 23.5, 26.5), 1.0, (-20, 7, 0), ('Pink', 'CryL'), 30, .7, 'GlowPink')
    q = A(38.6, 0, 40.6); ball(m, q, 3.7, ('Coral', 'Peach', 'Plum', 'Coral'), 10, 6, (20, 20, 0)); hoop(m, q, 5.6, .55, (-28, 16, 0), 'Glow', 16, 3)
    for x, l, r, c in ((-21, 5.0, 1.9, 'GlowWarm'), (-11, 3.4, 2.3, 'GlowWarm'), (0, 4.6, 2.9, 'GlowWarm'), (11, 3.2, 2.2, 'GlowWarm'), (21, 4.6, 1.9, 'GlowWarm')): z = 32.6 - (abs(x) / 21) ** 3 * 1.4; r = min(r, (z - l + 1.4 - 24.6)); m.beam((x, 0, z + .5), (x, 0, z - l + 1.2), .35, .35, 'MoonL', up=(0, 1, 0), bevel=0); star(m, (x, 0, z - l), r, r * .42, c)
    for s in (1, -1):
        for x, y, z, r, sd in ((38.6, 5.0, 1.6, 5.4, 3), (39.6, -5.0, 1.2, 5.0, 5), (41.2, .4, 2.4, 3.8, 7), (36.4, 9.6, .5, 3.4, 8), (36.6, -9.4, .5, 3.0, 6)): boulder(m, (x * s, y, z), (min(r, 45 - x), r, r * 1.05), sd, 14, flat=-.5, dust='Dust')
        for x, y, z, d, l, w, c in ((37.4, 6.6, 4, (-.06, .3, 1), 13.5, 2.3, 0), (41.0, 5.2, 5, (.12, .25, 1), 9.5, 1.8, 1), (36.2, 9.6, 2, (-.12, .9, .9), 7, 1.6, 1), (37.6, -7.0, 3.6, (-.03, -.35, 1), 12, 2.1, 1), (41.2, -5.4, 4.2, (.1, -.2, 1), 8, 1.7, 0), (36.4, -10, 1.6, (-.1, -1, .9), 5.5, 1.3, 0)): gem(m, (x * s, y, z), (d[0] * s, d[1], d[2]), l, w, PK if (c + (s > 0)) % 2 else CY)
    ground(m); fit(m, z=46)

@K.prop
def space_big(m):
    """Небесный кит: скелет плывёт над скалами, в рёбрах вместо сердца планета с кольцом. Голова в +X, хвост поднят в -X, усы светятся."""
    C = A(0, 0, 76); ball(m, C, 31, ('MoonL', 'Peach', 'Coral', 'Moon', 'Peach', 'Pink', 'Coral', 'Plum'), 18, 10, (16, -12, 0)); belt(m, C, (38, 43, 46, 52), 2.2, (-20, -12, 0), ('CryL', 'CryD', 'Cry'), 28, 1, 'Glow')
    S = spline([(54, 0, 103), (40, 0, 117), (16, 0, 127), (-10, 0, 127), (-36, 0, 118), (-56, 0, 104), (-73, 0, 97), (-88, 0, 101), (-97, 0, 115), (-100, 0, 134)]); N = 36; R = steps([6, 7, 7, 6.4, 5.4, 4.4, 3.6, 3.0, 2.4])
    rope(m, S, lambda s: R(s) * (1.12 if round(s * N) % 2 else .74), lambda i, j, c, q: 'Bone' if q[2] > -.2 else 'Bone2', N, 6, group='spine')
    for i in range(15): s = .05 + .84 * i / 14; p = S(s); t = unit(S(s + .01) - S(s - .01)); u = unit(A(-t[2], 0, t[0])); u = u if u[2] > 0 or s > .9 else -u; leaf(m, p + u * R(s) * .6, u * 1.0 + t * .55, t, 13 - 7 * s, 4.2 - 2 * s, ('Bone', 'Bone2'), 1.9, 0, at=.5)
    for i, x in enumerate((40, 27, 14, 1, -12, -25, -38)):
        s = min(np.linspace(0, .6, 200), key=lambda s: abs(S(s)[0] - x)); p = S(s); k = (.84, .97, 1.03, 1.05, 1.0, .9, .74)[i]; w = 53 * k; b = C[2] - 40 * k
        for e in (1, -1): rope(m, [p + A(0, 3 * e, -2), A(x + 2, w * .66 * e, p[2] - 6), A(x + 4, w * e, C[2] + 14), A(x + 2, w * .93 * e, C[2] - 12), A(x - 3, w * .56 * e, b)], [3.0, 2.8, 2.6, 2.3, 1.2], lambda i, j, c, q: 'Bone' if q[2] > -.25 else 'Bone2', 5, 4, group='rib')
    # череп: лоб, глазницы, клюв, челюсть, светящиеся усы
    Q = [(46, 106, 7, 8, 7), (54, 105, 17, 17, 10), (67, 102, 21, 19, 11), (81, 97, 20, 16, 9), (95, 89, 16, 13, 7), (108, 79, 11, 10, 5), (117, 70, 6, 7, 3)]
    shape(m, [[A(x, y * w, z + (u if v > 0 else d) * v) for y, v in ((.4, 1), (.95, .35), (.9, -.7), (.35, -1), (-.35, -1), (-.9, -.7), (-.95, .35), (-.4, 1))] for x, z, w, u, d in Q] + [[A(121, 0, 65)]], lambda i, j, c, q: 'Bone2' if q[2] < -.3 else 'MoonL' if q[2] > .75 else 'Bone', 'skull')
    for e in (1, -1):
        p, q = A(68, 19 * e, 98), unit(A(.12, e, .05)); m.cyl(p - q * 2, p + q * 2.4, 8.2, 7.2, 'Bone', 10); m.cyl(p, p + q * 2.8, 5.8, 5.6, 'Navy', 10); m.cyl(p, p + q * 3.7, 4.2, 3.6, 'Glow', 8)
        rope(m, [(55, 15 * e, 95), (64, 25 * e, 79), (82, 26 * e, 63), (101, 17 * e, 54), (115, 6 * e, 52), (120, 0, 54)], [4.6, 4.8, 4.4, 4.0, 3.6, 2.8], lambda i, j, c, w: 'Bone' if w[2] > -.2 else 'Bone2', 7, 5, group='jaw')
        for i in range(7): x = 77 + 5.4 * i; h = 21 - 1.3 * i; m.box((x + .6, (18.4 - 1.85 * i) * e, 95.5 - .15 * (x - 72) ** 1.42 - h / 2), (4.7, 1.4, h), ('Glow', 'CryL')[i % 2], (0, -4 - 2 * i, -14 * e), 0, (1.05, 1), (0, 0))
        # плавник: плечо и широкая лопасть из пальцев
        rope(m, [(40, 40 * e, 90), (44, 53 * e, 79), (45, 62 * e, 69)], [4.4, 3.6, 5.0], tone('Bone', 'Bone', 'Bone2'), 2, 5, group='fin')
        for dx, dz, l, o in ((.12, -.62, 30, 3.6), (-.08, -.62, 37, 1.2), (-.3, -.6, 37, -1.2), (-.55, -.52, 30, -3.6)): leaf(m, (45 + o, 61 * e, 70), (dx, .62 * e, dz), (0, .5 * e, 1), l, 5.4, ('Bone', 'Bone2'), 1.7, .12, at=.5)
        leaf(m, (45, 61 * e, 69.6), (-.2, .62 * e, -.6), (0, .5 * e, 1), 34, 14, ('Glow', 'Glow'), .7, .12, at=.62)
        # хвостовой плавник, развёрнут плашмя к дороге
        v = A(.94, .34, 0) * e; o = S(1) - A(0, 0, 4)
        for a, l, w in ((.42, 46, 7.6), (.95, 34, 6.4), (.05, 34, 6.0)): leaf(m, o, v + A(0, 0, a), (.34, -.94, 0), l, w, ('Bone', 'MoonL'), 2.4, .0, at=.5)
        leaf(m, o, v + A(0, 0, .45), (.34, -.94, 0), 38, 15, ('Glow', 'Glow'), .9, .0, at=.62)
    # скалы и друза под планетой, осколки в невесомости
    for x, y, z, r, h, sd in ((0, 0, 2, 34, 19, 3), (28, 12, 2, 22, 15, 5), (-30, -8, 2, 24, 17, 7), (8, -26, 1, 20, 12, 8), (-14, 26, 1, 20, 13, 9)): boulder(m, (x, y, z), (r, r * .9, h), sd, 16, flat=-.2, dust='Dust')
    for x, y, d, l, w, c in ((0, 2, (.03, 0, 1), 27, 6.4, 0), (11, 8, (.4, .3, 1), 24, 5, 1), (-12, 6, (-.42, .25, 1), 25, 5.2, 1), (4, -12, (.1, -.6, 1), 22, 4.8, 0), (30, 12, (.5, .3, 1), 24, 5, 0), (-32, 2, (-.5, .3, 1), 26, 5.4, 0), (-18, 28, (-.2, .6, 1), 20, 4.4, 1), (20, 24, (.3, .7, 1), 18, 4, 1), (-34, -12, (-.6, -.3, 1), 18, 4.2, 1)): gem(m, (x, y, 14 if abs(x) < 15 else 11), d, l, w, PK if c else CY)
    for x, y, z, r, sd in ((62, 26, 46, 6, 5), (-60, 30, 58, 7, 6), (-76, -20, 40, 5, 7), (84, -14, 38, 5, 8), (-30, 60, 34, 5, 9)): boulder(m, (x, y, z), (r, r * .9, r * 1.2), sd, 11, dust='Dust')
    ground(m)

K.done()
