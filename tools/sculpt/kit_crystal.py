"""Мир «кристаллы»: 12 предметов одного набора. Замысел: под землёй кто-то живой, и всё здесь растёт по спирали к свету. Порода тёмная, индиго, сверху бархатный бирюзовый мох; из неё лезут толстые гранёные кристаллы двух семей, розовые и бирюзовые.
Земля, небо и туман здесь сиреневые, поэтому сиреневого в наборе почти нет: декор держится на тёмной породе, бирюзе и горячем розовом. Янтарь с тёмными полосами, как у осы, есть только у того, во что можно врезаться.
Свет падает слева (−X): левые грани кристаллов светлые, правые тёмные, верхние почти белые, у всех предметов одинаково. Идущий по трассе видит сторону +Y, поэтому обе стороны лицевые; вал лицом к дороге стороной −X.
a друза-вихрь: кристаллы поднимаются винтовой лестницей, верхушка главного откололась, парит и вращается (`Spin`); b разомкнутая арка с гривой аметистов, замковый камень висит в разрыве; c хрустальный лотос, над ним вращается семя света (`Spin`);
side порода в два уступа, на каждом мох свисает зубцами, из него растут кристаллы; bit1 кустик-друза; bit2 хрустальный тюльпан на мху; o1 осиная друза: янтарь в тёмную полоску; o2 столб-аметист, изломанный наискось, внутри свет; r жеода: срезы с агатовыми кольцами и друзой, снаружи порода;
s звёздный разлом, из которого пышет свет, вокруг корона кристаллов; gate хамелеон-мост: стоит над дорогой четырьмя лапами на друзах, гребень из кристаллов, хвост спиралью, шкура переливается; big гора-жеода, разрезанная насквозь, в проёме парит сердце, над горой венец кристаллов."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('crystal', {'Rock': '#46338C', 'RockD': '#2B1B60', 'RockL': '#6F58C9', 'Mint': '#5CEBC9', 'MintD': '#1E9E9C',
    'PinkL': '#FFC9F3', 'Pink': '#FF62CF', 'PinkM': '#D934B2', 'PinkD': '#8B1F96', 'TealL': '#BFFFF6', 'Teal': '#38DDE6', 'TealM': '#169BCB', 'TealD': '#17569F',
    'AmbL': '#FFF1A6', 'Amb': '#FFC22E', 'AmbM': '#FF8B1F', 'AmbD': '#C74A1E', 'White': '#FFF7FF', 'Ink': '#1C1040', 'Plum': '#4A1766',
    'Glow': '#8CFFF4', 'GlowPink': '#FF9BF2', 'GlowGold': '#FFE874'})
TAU = 2 * math.pi
PAL = {'pink': ('PinkL', 'Pink', 'PinkM', 'PinkD'), 'teal': ('TealL', 'Teal', 'TealM', 'TealD'), 'amb': ('AmbL', 'Amb', 'AmbM', 'AmbD'), 'dark': ('RockL', 'Plum', 'RockD', 'Ink'), 'rock': ('RockL', 'Rock', 'Rock', 'RockD'), 'white': ('White', 'White', 'PinkL', 'TealL'),
    'glow': ('Glow',) * 4, 'glowp': ('GlowPink',) * 4, 'glowg': ('GlowGold',) * 4}

def tri(m, c, P, out, group='gem'):
    P = np.array(P, float); P = P[[0, 2, 1]] if np.cross(P[1] - P[0], P[2] - P[0]) @ A(*out) < 0 else P; m.t.append([c, P, [{'Body': 1.0}] * 3, group])

def quad(m, c, a, b, d, e, out, group='gem'): tri(m, c, (a, b, d), out, group); tri(m, c, (a, d, e), out, group)

def recol(m, n0, f):
    """Перекрашивает грани после n0: f(центр, нормаль, цвет) -> цвет."""
    for t in m.t[n0:]: P = t[1]; t[0] = f(P.mean(0), unit(np.cross(P[1] - P[0], P[2] - P[0])), t[0])

def spline(P):
    """Плавная кривая через точки: at(s), s от 0 до 1."""
    P = [A(*p) for p in P]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; N = len(P) - 1
    def at(s):
        i = max(0, min(int(s * N), N - 1)); t = s * N - i; a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def steps(V): return lambda s: float(np.interp(s, np.linspace(0, 1, len(V)), V))

def tone(pal, n, up=0):
    """Тон грани: свет слева и сверху. up сдвигает на ступень светлее."""
    v = -.78 * n[0] + .5 * n[2]; i = 0 if n[2] > .7 else 1 if v > .16 else 2 if v > -.42 else 3; return PAL[pal][max(0, i - up)]

def rocky(c, n): return 'RockL' if n[0] < -.55 and n[2] > -.1 else 'RockD' if n[0] > .35 or n[2] < -.2 else 'Rock'

def gem(m, at, d, l, w, pal, sides=6, neck=.7, base=.7, spin=0.0, lean=.25, cut=False, bands=(), pal2='dark', foot=0.0, stub=None, slope=(1.3, .5), group='gem', zig=.05, tip=None):
    """Кристалл: призма, узкая у корня, косая верхушка. cut: фаски на рёбрах светлой ниткой. bands: доли, где цвет меняется с pal на pal2 и обратно. foot: доля длины нижнего острия (парящий осколок). stub: цвет излома, верхушки нет, срез наискось. tip: палитра верхушки."""
    d = unit(A(*d)); x = unit(np.cross(d, A(.25, 1, .15))); u = np.cross(d, x); o = A(*at); e = .16 if cut else 0
    an = [TAU * j / sides + spin + q for j in range(sides) for q in ((-e, e) if cut else (0,))]; n = len(an); v = [x * math.cos(a) + u * math.sin(a) for a in an]
    ring = lambda t, k, z=0: [o + d * l * (t + z * (1 if (j // (2 if cut else 1)) % 2 else -1)) + v[j] * w * k for j in range(n)]
    T = [(0, base)] + [(b, base + (1 - base) * min(1, b / neck * 1.15)) for b in bands]; R = [ring(*q) for q in T]
    if stub: ax = unit(A(0, 1, 0) - d * d[1]); R.append([p + d * w * (slope[0] * (.5 - abs(v[j] @ ax)) + slope[1] * (v[j] @ np.cross(d, ax))) for j, p in enumerate(ring(neck, 1))])     # излом коньком: свет виден с двух сторон дороги
    else: R.append(ring(neck, 1, zig))
    for i in range(len(R) - 1):
        for j in range(n):
            k = (j + 1) % n; nn = unit(np.cross(R[i][k] - R[i][j], R[i + 1][j] - R[i][j])); nn = nn if nn @ (v[j] + v[k]) > 0 else -nn; c = tone(pal2 if i % 2 else pal, nn, 1 if cut and j % 2 == 0 else 0); quad(m, c, R[i][j], R[i][k], R[i + 1][k], R[i + 1][j], v[j] + v[k], 'glint' if cut and j % 2 == 0 and group == 'gem' else group)     # по фаскам split.py пускает бегущий свет
    q = R[-1]
    if stub:
        c = sum(q) / n; I = [c + (p - c) * .84 for p in q]; c = c + d * w * slope[0] * .42
        for j in range(n): k = (j + 1) % n; quad(m, PAL[pal][0], q[j], q[k], I[k], I[j], d, group); tri(m, stub, (c, I[j], I[k]), d, group)
    else:
        top = o + d * l + v[0] * w * lean
        for j in range(n): k = (j + 1) % n; nn = unit(np.cross(q[k] - q[j], top - q[j])); nn = nn if nn @ (v[j] + v[k]) > 0 else -nn; tri(m, tone(tip or (pal2 if len(bands) % 2 else pal), nn, 1), (q[j], q[k], top), v[j] + v[k], group)
    if foot:
        low = o - d * l * foot
        for j in range(n): k = (j + 1) % n; nn = unit(np.cross(R[0][k] - R[0][j], low - R[0][j])); nn = nn if nn @ (v[j] + v[k]) > 0 else -nn; tri(m, tone(pal, nn), (R[0][j], R[0][k], low), v[j] + v[k], group)

def crag(m, at, h, r, seed=1, lean=(0, 0), sides=6, k=1.0, group='crag'):
    """Столб породы, сверху подушка мха с потёками через край."""
    rnd = np.random.default_rng(seed); o = A(*at); L = A(*lean, 0) * h; an = [TAU * (j + rnd.uniform(-.2, .2)) / sides + seed for j in range(sides)]; v = [A(math.cos(a), math.sin(a), 0) for a in an]
    B = [o + v[j] * r * 1.18 * rnd.uniform(.92, 1.1) for j in range(sides)]; sl = A(*rnd.uniform(-.3, .3, 2), 0); T = [o + L + v[j] * r * .84 * rnd.uniform(.92, 1.08) + A(0, 0, h + (v[j] @ sl) * r) for j in range(sides)]
    for j in range(sides): i = (j + 1) % sides; nn = unit(np.cross(B[i] - B[j], T[j] - B[j])); nn = nn if nn @ (v[j] + v[i]) > 0 else -nn; quad(m, rocky(None, nn), B[j], B[i], T[i], T[j], v[j] + v[i], group)
    c = sum(T) / sides; t = .2 * r * k; D = [c + (p - c) * 1.13 - A(0, 0, t * (3.2 if j % 2 else 1.0)) for j, p in enumerate(T)]; U = [c + (p - c) * 1.02 + A(0, 0, t) for p in T]; top = c + A(0, 0, t * 2.1)
    for j in range(sides): i = (j + 1) % sides; quad(m, 'MintD', D[j], D[i], U[i], U[j], v[j] + v[i], group); tri(m, 'Mint', (U[j], U[i], top), (0, 0, 1), group)

def boulder(m, at, size, seed=1, n=16, topn=.5): m.stone(at, size, rocky, seed, n, flat=-.05, top='Mint', topn=topn)

def ground(m, z=0.0):
    """Всё, что ушло под пол, прижимается к полу; лежащее на полу дно и вырожденные грани выбрасываются."""
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)
    m.t[:] = [t for t in m.t if t[1][:, 2].max() > z + 1e-3 and np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) > 1e-5]

@K.prop(nodes={'Spin': (2.1, -.8, 20.4)})
def crystal_a(m):
    boulder(m, (.3, .2, 0), (6.6, 6.0, 2.6), 3, 20); crag(m, (-4.6, -2.6, 0), 4.4, 2.3, 2); crag(m, (4.4, 3.2, 0), 3.2, 2.4, 5); crag(m, (4.6, -3.2, 0), 2.2, 1.7, 9)
    N = 11     # винтовая лестница: каждый следующий выше и ближе к середине
    for i in range(N):
        t = i / (N - 1); a = math.radians(-100 + 47 * i); r = 5.3 - 2.6 * t; o = A(r * math.cos(a), r * math.sin(a), .8); T = A(-math.sin(a), math.cos(a), 0); R = A(math.cos(a), math.sin(a), 0)
        gem(m, o, R * (.36 - .2 * t) + T * .24 + A(0, 0, 1), 4.6 + 13.2 * t ** 1.15, 1.15 + .95 * t, ('teal', 'pink', 'teal', 'pink', 'teal')[i % 5], sides=6 if i > 4 else 5, spin=i, cut=i > 6)
    d = unit(A(.1, -.04, 1)); gem(m, (.2, 0, 1), d, 25, 2.7, 'teal', neck=.64, cut=True, stub='Glow', spin=.3)
    n0 = len(m.t); c = A(.2, 0, 1) + d * 19.4; gem(m, c, unit(A(.22, -.05, 1)), 6.6, 2.75, 'teal', neck=.26, base=.84, foot=.16, cut=True, spin=.3, lean=.35)
    for p, l, w, q in (((-2.2, .9, 19.7), 2.8, .75, 'pink'), ((5.2, -.9, 20.2), 2.4, .65, 'teal'), ((3.9, 2.2, 20.8), 1.9, .55, 'pink'), ((-1.6, -2.4, 21.0), 1.7, .5, 'teal')): gem(m, p, (.3, .1, 1), l, w, q, sides=5, neck=.4, foot=.3)
    m.on(n0, 'Spin'); m.turn(0, k=.985); ground(m)

@K.prop
def crystal_b(m):
    S = spline([(-5.4, 0, -.5), (-6.0, 0, 4), (-4.8, 0, 8.4), (-1.9, 0, 11.2), (1.2, 0, 11.8)]); Z = spline([(6.4, 0, -.5), (7.0, .2, 3.4), (6.6, .2, 6.6), (5.2, .1, 9.2)])
    for f, r, n in ((S, steps([3.1, 2.4, 2.0, 1.7, 1.25]), 7), (Z, steps([2.7, 2.1, 1.7, 1.2]), 5)):
        n0 = len(m.t); m.pipe(f, r, ['Rock'], 'Body', 'arch', n=n, sides=7, tip=False); mid = A(.6, 0, 3.5)
        recol(m, n0, lambda c, nn, o: ('PinkL' if abs(c[1]) < .75 else 'PinkM') if nn @ unit((mid - c) * A(1, 0, 1)) > .62 else 'Mint' if nn[2] > .6 else rocky(c, nn))
    # грива: кристаллы по внешней стороне, наклонены по ходу арки
    for f, r, S_, L in ((S, steps([3.1, 2.4, 2.0, 1.7, 1.25]), (.2, .36, .5, .64, .78, .92), (2.6, 3.6, 4.6, 5.2, 4.8, 3.6)), (Z, steps([2.7, 2.1, 1.7, 1.2]), (.35, .6, .85), (2.6, 3.4, 3.4))):
        for i, (s, l) in enumerate(zip(S_, L)):
            p, dd = f(s), unit(f(min(1, s + .02)) - f(s - .02)); o = unit(np.cross(dd, A(0, 1, 0))); o = o if o @ (p - A(.6, 0, 3)) > 0 else -o
            gem(m, p, o + dd * .55, l + r(s), 1.45 - .3 * s, 'pink', cut=i > 0, spin=i)
            for sy in (1, -1): gem(m, p + A(0, sy * r(s) * .5, 0), o * .8 + dd * .5 + A(0, sy * .85, 0), l * .56 + r(s) * .5, .9, ('teal', 'pink')[i % 2], sides=5, spin=i + sy) if i % 2 == 0 or f is S and i == 1 else None
    gem(m, (3.8, 0, 10.0), (-.25, 0, 1), 3.4, 1.15, 'glow', neck=.42, foot=.45, cut=False); gem(m, (2.4, .7, 8.6), (.5, .2, 1), 1.5, .45, 'pink', sides=5, neck=.4, foot=.4); gem(m, (4.6, -.8, 13.6), (.3, -.2, 1), 1.7, .5, 'teal', sides=5, neck=.4, foot=.4)
    boulder(m, (-5.8, 0, 0), (4.2, 4.6, 2.4), 7, 16); boulder(m, (6.8, 0, 0), (3.6, 4.0, 2.0), 8, 14); gem(m, (-4.6, -3.0, .4), (.3, -.35, 1), 4.6, 1.1, 'teal', spin=1); gem(m, (5.6, 2.8, .4), (-.2, .4, 1), 3.8, 1.0, 'teal', spin=2)
    m.turn(0, at=(-.4, 0, 0), k=.93); ground(m)

@K.prop(nodes={'Spin': (0, 0, 8.8)})
def crystal_c(m):
    boulder(m, (0, 0, 0), (5.4, 5.0, 2.6), 4, 22)
    def ring(n, a0, r, z, L, w, out, rise, cols, b=.6):
        for i in range(n):
            a = TAU * (i + a0) / n; R = A(math.cos(a), math.sin(a), 0); o = R * r + A(0, 0, z); m.lock([o, o + R * L * out * .75 + A(0, 0, L * rise * .3), o + R * L * out + A(0, 0, L * rise)], w, w * .42, tuple(A(0, 0, 1) - R * .4), cols, 'Body', 'petal', n=3, border=b, w0=.6, peak=.45, mirror=False)
    ring(7, 0, 1.6, 1.8, 6.4, 1.9, .95, .22, ['TealM', 'Teal'], .5); ring(7, .5, 1.5, 2.6, 6.2, 1.9, .78, .72, ['PinkM', 'Pink']); ring(6, .2, 1.1, 3.0, 6.2, 1.7, .45, .98, ['Pink', 'PinkL']); ring(4, 0, .5, 3.2, 4.6, 1.2, .2, 1.0, ['PinkL', 'White'])
    n0 = len(m.t); gem(m, (0, 0, 8.8), (0, 0, 1), 2.8, 1.25, 'glowg', neck=.36, foot=.4, lean=0)
    for i in range(4): a = 1.57 * i + .5; gem(m, (2.5 * math.cos(a), 2.5 * math.sin(a), 8.6 + .5 * math.sin(2 * a)), (-math.sin(a) * .7, math.cos(a) * .7, 1), 1.3, .4, ('teal', 'pink')[i % 2], sides=4, neck=.4, foot=.4)
    m.on(n0, 'Spin')
    for x, y, h, r, s in ((-4.6, -2.6, 2.2, 1.5, 3), (3.4, 4.4, 1.8, 1.4, 6)): crag(m, (x, y, 0), h, r, s); gem(m, (x * .82, y * 1.35, 0), (x * .06, y * .08, 1), 3.4, .85, 'teal', sides=5, spin=s)
    ground(m)

def ledge(m, one, gems):
    """Уступы породы ступенями к дороге, на каждой полка мха с рваным краем, из-под полок лезут друзы gems. one: горб посередине, иначе два горба по краям; торцы у обоих одинаковы."""
    Y = np.linspace(-10.3, 10.3, 10); w = TAU / 20.6; Q = [(-4.5, 0, 0, 0), (-3.9, 2.0, .3, 0), (-4.2, 2.5, -.35, .28), (-2.7, 2.8, .25, .12), (-2.3, 4.5, .3, .22), (-2.6, 5.0, -.35, .3), (1.6, 5.2, .3, .2), (4.5, 0, 0, 0)]
    m.net([[A(x + (j % 2 * 2 - 1) * dx * (0 < j < 9) + .35 * (1 if one else -1) * math.cos((1 + (i + 1 - one) % 2) * w * y) * (0 < i < 7), y, z * (1 + .1 * one * math.cos(w * y) - (.1 if one else .2) * math.cos(2 * w * y)) + (j % 2 * 2 - 1) * dz * (0 < j < 9)) for j, y in enumerate(Y)] for i, (x, z, dx, dz) in enumerate(Q)], lambda i, j, c, n: ('RockL', 'RockD', 'Mint', 'RockL', 'RockD', 'Mint', 'Rock')[i] if i in (1, 2, 4, 5) or j % 2 else 'Rock', 'ridge', ends='RockD')
    for i, (x, y, z, l, r, d, q) in enumerate(gems): gem(m, (x, y, z), d, l, r, q, sides=5, spin=i)
    ground(m)

@K.prop
def crystal_side(m): ledge(m, 1, ((-2.4, -5.0, 2.6, 5.4, 1.45, (-.42, -.15, 1), 'teal'), (-3.5, -3.1, 1.4, 4.0, 1.05, (-.8, .45, 1), 'pink'), (-3.6, -7.3, 1.2, 3.8, 1.0, (-.8, -.4, 1), 'teal'), (-2.2, 4.0, 2.6, 5.6, 1.5, (-.38, .1, 1), 'pink'), (-3.4, 6.2, 1.4, 4.2, 1.1, (-.75, .45, 1), 'teal'), (2.0, .2, 2.8, 5.0, 1.35, (.4, -.1, 1), 'teal')))

@K.prop
def crystal_side2(m): ledge(m, 0, ((-2.3, -.4, 2.2, 6.6, 1.7, (-.3, .12, 1), 'pink'), (-3.4, 1.7, 1.3, 4.4, 1.15, (-.7, .5, 1), 'pink'), (-3.5, -2.4, 1.3, 3.8, 1.05, (-.7, -.5, 1), 'teal'), (1.8, -6.0, 3.2, 4.6, 1.3, (.35, -.1, 1), 'pink'), (-3.4, 7.6, 1.6, 3.4, .95, (-.8, .1, 1), 'teal')))

@K.prop
def crystal_bit1(m):
    m.puff((0, 0, -.25), (1.9, 1.7, .95), ['MintD', 'Mint'], 9, border=(1,), low=.2, n=2, wob=.08)
    for d, l, w, q in (((.12, 0, 1), 3.1, .74, 'teal'), ((.8, -.4, 1), 2.3, .55, 'pink'), ((-.85, -.45, 1), 2.1, .55, 'teal'), ((-.3, .95, 1), 2.0, .5, 'pink')): gem(m, (d[0] * .4, d[1] * .4, .1), d, l, w, q, sides=5, spin=l)
    ground(m)

@K.prop
def crystal_bit2(m):
    # хрустальный тюльпан: чаша с зубчатым краем, внутри светится самоцвет
    m.puff((0, 0, -.25), (1.6, 1.5, .8), ['Mint'], 7, low=.2, n=2)
    for a, l, w in ((205, 2.1, .66), (335, 1.9, .6)): m.leaf((0, 0, .3), a, l, w, .85, ('Teal', 'TealM', 'TealD'), .85)
    n0 = len(m.t); m.turned([(.17, -1.5), (.14, 0)], ['TealD'], 4); m.turned([(.12, 0), (.62, .3), (.72, .8, .04, .06), (.62, 1.35, .22, .28), (.3, .5)], ('PinkM', 'Pink', 'PinkL', 'PinkM'), 8); gem(m, (0, 0, .5), (0, 0, 1), 1.2, .34, 'glowg', sides=4, neck=.5); m.turn(n0, (6, 10, 0), (.1, 0, 1.6)); ground(m)

@K.prop
def crystal_o1(m):
    boulder(m, (0, 0, 0), (5.4, 4.3, 2.0), 9, 20, .6); B = (.16, .3, .44, .58)
    for i, (x, y, d, l, w) in enumerate(((.1, .2, (.06, 0, 1), 10.6, 2.15), (2.5, -.3, (.42, -.08, 1), 8.6, 1.75), (-2.5, .3, (-.44, .05, 1), 8.9, 1.8), (1.3, -2.1, (.2, -.5, 1), 6.6, 1.4), (-1.4, 2.1, (-.2, .5, 1), 6.8, 1.45), (-1.6, -2.2, (-.36, -.52, 1), 5.4, 1.2), (1.7, 2.2, (.36, .52, 1), 5.6, 1.2), (3.6, .8, (.85, .15, 1), 5.4, 1.2), (-3.6, -.8, (-.85, -.12, 1), 5.4, 1.2))):
        gem(m, (x, y, .5), d, l, w, 'amb', bands=B if l > 8 else B[1:], sides=6 if l > 8 else 5, spin=i * .7, neck=.72, tip='glowg' if i in (0, 3, 4) else 'amb')
    for x, y, s in ((3.2, -2.6, 2), (-3.4, 2.4, 5), (-.2, -3.6, 7)): crag(m, (x, y, 0), 1.6, 1.3, s)
    ground(m); m.turn(0, k=.84)

@K.prop
def crystal_o2(m):
    boulder(m, (0, 0, 0), (5.3, 4.2, 1.7), 12, 18, .6)
    gem(m, (.3, 0, .3), (.12, 0, 1), 13.0, 3.3, 'pink', neck=.66, base=.86, cut=True, stub='GlowGold', bands=(.15, .2, .36, .42), pal2='glowg', spin=.52, slope=(1.2, .7))
    for i, (x, y, d, l, w, q) in enumerate(((-3.4, .4, (-.38, .1, 1), 7.4, 1.6, 'amb'), (3.7, -.6, (.42, -.1, 1), 6.2, 1.5, 'amb'), (-1.9, -2.8, (-.3, -.5, 1), 5.0, 1.25, 'amb'), (2.2, 2.8, (.3, .5, 1), 5.2, 1.3, 'amb'), (2.4, -2.9, (.4, -.5, 1), 3.4, 1.0, 'teal'), (-2.6, 2.9, (-.4, .5, 1), 3.6, 1.0, 'teal'))): gem(m, (x, y, .3), d, l, w, q, bands=(.2, .38, .55) if q == 'amb' else (), spin=i, sides=5, tip='amb' if q == 'amb' else q)
    ground(m); m.turn(0, k=.86)

@K.prop
def crystal_r(m):
    N = 16; rnd = np.random.default_rng(6); ang = [TAU * (j + rnd.uniform(-.22, .22)) / N for j in range(N)]; wob = rnd.uniform(.94, 1.03, (6, N)); V = lambda j: A(math.cos(ang[j]), 0, math.sin(ang[j])); O = lambda r, y, i, j: A(0, y, 5) + V(j) * r * wob[i, j]
    P = [(4.0, -3.7), (4.85, -1.7), (4.85, 1.7), (4.0, 3.7)]     # скорлупа: порода, посередине осиная опояска наискось
    for i in range(3):
        for j in range(N): k = (j + 1) % N; c = ('Amb', 'Ink')[j % 2] if i == 1 else ('Rock', 'RockD', 'RockL', 'Rock', 'RockD')[(j * 3 + i) % 5]; s = 1 if i == 2 else 0; j2, k2 = ((j + 1) % N, (k + 1) % N) if i == 1 else (j, k); (j, k) = ((j + 1) % N, (k + 1) % N) if i == 2 else (j, k); j2, k2 = (j, k) if i == 2 else (j2, k2); quad(m, c, O(*P[i], i, j), O(*P[i], i, k), O(*P[i + 1], i + 1, k2), O(*P[i + 1], i + 1, j2), V(j) + V(k2) + A(0, (i - 1) * .8, 0), 'shell')
    for sy, row in ((-1, 0), (1, 3)):
        F = lambda f, y, j: A(0, sy * y, 5) + V(j) * 4.0 * f * wob[row, j]; R = [(1, 3.7), (.87, 4.15), (.74, 4.1), (.62, 3.9), (.5, 2.4)]
        for i, c in enumerate(('AmbM', 'White', 'PinkM', 'Plum')):
            for j in range(N): k = (j + 1) % N; quad(m, 'Amb' if i == 0 and j % 4 == 0 else 'PinkL' if i == 1 and j % 5 == 0 else c, F(*R[i], j), F(*R[i], k), F(*R[i + 1], k), F(*R[i + 1], j), (0, sy, 0), 'agate')
        for j in range(N): tri(m, 'GlowPink', (A(0, sy * 2.2, 5), F(*R[-1], j), F(*R[-1], (j + 1) % N)), (0, sy, 0), 'agate')
        for i in range(7): a = TAU * i / 7 + sy; q = A(math.cos(a), 0, math.sin(a)); gem(m, A(0, sy * 2.5, 5) + q * 2.0, A(0, sy, 0) - q * (.3 - .25 * (i % 2)), 2.5 if i % 2 else 1.9, .78, ('teal', 'pink', 'pink')[i % 3], sides=5, spin=i)
    m.turn(0, at=(0, 0, 0), k=1.0, about=(0, 0, 5))

@K.prop
def crystal_s(m):
    N = 16; rnd = np.random.default_rng(3); v = [A(math.cos(TAU * j / N), math.sin(TAU * j / N), 0) for j in range(N)]; st = [1.0 if j % 2 else .66 for j in range(N)]     # пасть звездой, из лучей по склону бегут светлые трещины
    R = [[v[j] * 5.9 * rnd.uniform(.94, 1.0) for j in range(N)], [v[j] * 5.0 * rnd.uniform(.97, 1.03) + A(0, 0, 1.3) for j in range(N)], [v[j] * (4.35 if j % 2 else 3.5) + A(0, 0, 2.3 + .3 * (j % 2)) for j in range(N)], [v[j] * 4.0 * st[j] + A(0, 0, 2.0) for j in range(N)], [v[j] * 3.5 * st[j] + A(0, 0, 1.2) for j in range(N)], [v[j] * 2.8 * st[j] + A(0, 0, .35) for j in range(N)]]
    for i in range(5):
        for j in range(N):
            k = (j + 1) % N; o = v[j] + v[k] + A(0, 0, .7) if i < 2 else A(0, 0, 1) if i == 2 else A(0, 0, .3) - (v[j] + v[k]); quad(m, (rocky(None, unit(o)), 'MintD' if j % 3 == 1 else 'Mint', 'White', 'Pink', 'GlowPink')[i], R[i][j], R[i][k], R[i + 1][k], R[i + 1][j], o, 'rim')
    for j in range(N): tri(m, 'White', (A(0, 0, .2), R[5][j], R[5][(j + 1) % N]), (0, 0, 1), 'rim')
    for j in range(1, N, 2):
        T = A(-v[j][1], v[j][0], 0); up = v[j] + A(0, 0, .8); sc = np.linalg.norm(R[0][j]); Q = [R[2][j] + A(0, 0, .02), v[j] * 4.75 + A(0, 0, 1.92), R[1][j] + up * .05, v[j] * (sc * .97) + A(0, 0, .28)]; q = [(-.42, .42), (-.05, .5), (-.42, .12), (.1, .1)]; L = [(Q[i] + T * a, Q[i] + T * b) for i, (a, b) in enumerate(q)]
        for a, b in zip(L, L[1:]): quad(m, 'GlowPink', a[0], a[1], b[1], b[0], up, 'crack')
    for i in range(8): a = TAU * (i * 2) / 16; q = A(math.cos(a), math.sin(a), 0); gem(m, q * 4.5 + A(0, 0, .3), q * (.42 + .16 * (i % 2)) + A(0, 0, 1), 4.0 - .8 * (i % 2), 1.2 - .2 * (i % 2), 'amb', bands=(.25, .42, .58), sides=5, spin=i, tip='amb')
    ground(m); m.turn(0, k=.92)

@K.prop
def crystal_gate(m):
    from mathutils.bvhtree import BVHTree
    # хамелеон лепится мордой в -Y, в конце поворачивается вдоль оси X: голова над одной опорой, хвост над другой
    B = 'Body'; mix = lambda n: A(n[1], -n[0], n[2])
    def front(b):
        b.ball(B, (0, -25, 31.2), (5.9, 8.5, 6.3), k=2).ball(B, (0, -34.5, 33.4), (5.9, 7.4, 6.4), k=2).limb(B, (0, -37, 32.0), (0, -42.4, 30.4), 4.8, 2.4, 1.5).limb(B, (0, -34, 29.4), (0, -41.4, 28.0), 3.3, 2.0, 1.2).limb(B, (0, -34, 38), (0, -27.0, 45.0), 4.0, 1.0, 2)
        b.limb(B, (4.0, -30.6, 30.6), (8.0, -37.3, 25.0), 3.6, 2.7, 1.0).limb(B, (8.0, -37.3, 25.0), (5.2, -38.9, 17.4), 2.6, 2.4, .8)
    def hind(b): b.ball(B, (0, 26, 31.0), (5.8, 8, 6.0), k=2).limb(B, (4.0, 30.5, 30.5), (8.4, 36.0, 24.4), 3.9, 3.0, 1.2).limb(B, (8.4, 36.0, 24.4), (5.2, 38.6, 17.6), 2.9, 2.4, .8)
    m.blob(front, 'Teal', (0, -47, 13), (13, -14, 48), .6, 368, 'cham'); m.blob(hind, 'Teal', (0, 16, 13), (13, 44, 40), .6, 176, 'cham')
    # туловище и хвост одной шкурой: пояса идут ёлочкой, розового к хвосту всё больше
    def skin(at, hw, hh, cuts, cols, sides, chev, group, last=False):
        G = []
        for s in cuts: d = unit(at(min(1, s + .01)) - at(max(0, s - .01))); u = np.cross(A(1, 0, 0), d); G.append([at(s) + A(1, 0, 0) * hw(s) * math.cos(TAU * (j + .5) / sides) * (1 - .22 * max(0, math.sin(TAU * (j + .5) / sides))) + u * hh(s) * math.sin(TAU * (j + .5) / sides) + d * chev * (abs(math.cos(TAU * (j + .5) / sides)) - .5) for j in range(sides)])
        if last: G[-1] = [sum(G[-1]) / sides]
        for i in range(len(G) - 1):
            for j in range(sides):
                k = (j + 1) % sides; a, b2 = G[i], G[i + 1]; c = sum(a) / sides; o = (a[j] + a[k]) / 2 - c; P = [(a[j], a[k], b2[0])] if len(b2) == 1 else [(a[j], a[k], b2[k]), (a[j], b2[k], b2[j])]
                for p in P: nn = unit(np.cross(p[1] - p[0], p[2] - p[0])); nn = nn if nn @ o > 0 else -nn; tri(m, 'TealL' if cols[i] == 'teal' and nn[2] < -.72 else tone(cols[i], mix(nn), nn[2] < .3), p, o, group)
    y0, y1 = -25, 27; cu = [-25, -21.6, -19.6, -15.4, -13.1, -9.0, -6.3, -2.4, .7, 4.4, 7.9, 11.2, 15.1, 18.0, 22.4, 25.0, 27]; F = lambda P: (lambda s: float(np.interp(y0 + (y1 - y0) * s, *zip(*P))))
    skin(lambda s: A(0, y0 + (y1 - y0) * s, F(((-25, 31.0), (-14, 32.4), (0, 33.2), (14, 32.6), (27, 30.6)))(s)), F(((-25, 5.7), (-8, 6.5), (6, 6.5), (27, 5.4))), F(((-25, 6.3), (-12, 7.2), (6, 7.4), (27, 5.8))), [(y - y0) / (y1 - y0) for y in cu], ['teal', 'pink'] * 8, 12, 3.4, 'torso')
    T = spline([(0, 27, 30.8), (0, 34.0, 29.4), (0, 39.8, 30.4), (0, 42.2, 35.4), (0, 39.6, 40.8), (0, 34.4, 40.8), (0, 32.3, 36.8), (0, 35.2, 33.8), (0, 38.3, 35.6), (0, 37.0, 37.8)]); r = steps([5.0, 4.1, 3.1, 2.6, 2.2, 1.9, 1.6, 1.35, 1.1, .8])
    skin(T, r, r, [0, .06, .11, .16, .205, .255, .30, .345, .385, .43, .47, .52, .57, .63, .69, .76, .83, .91, 1], ['teal', 'pink'] * 5 + ['pink'] * 8, 7, 1.2, 'tail', True)
    P = np.concatenate([t[1] for t in m.t]); recol(m, 0, lambda c, n, o: o if o != 'Teal' else tone('teal', mix(n), n[2] < .3)); bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)])
    def on(y, z, off=.15): h = bvh.ray_cast((14, y, z), (-1, 0, 0))[0]; return A(h[0] + off, y, z) if h else None
    top = lambda y: bvh.ray_cast((.05, y, 60), (0, 0, -1))[0][2]
    # гребень: кристаллы растут к середине спины и отклонены назад
    for i in range(12):
        y = -23.5 + 4.35 * i; t = 1 - abs(i - 5) / 7; z = top(y); l = min(2.8 + 7.4 * t, 45.9 - z); gem(m, (0, y, z - 1.2), (0, .3, 1), l + 1.2, 1.3 + 1.05 * t, 'pink', sides=5, cut=t > .84, spin=.5 + i, tip='glowp' if i % 3 == 2 else None)
    for y, l in ((-32.0, 3.4), (-35.4, 3.0), (-38.6, 2.4)): gem(m, (0, y, top(y) - .8), (0, -.25, 1), l, 1.1, 'pink', sides=5)
    # глаз-башенка, улыбка
    e = on(-37.0, 35.2, -1.2); m.lathe([(4.6, -.2), (4.4, .9)], ['PinkL'], tuple(e), (0, 90, -14), 8, mirror=True); m.lathe([(3.9, .6), (3.7, 1.6), (2.7, 2.9), (1.6, 3.5)], ['PinkM', 'Pink', 'GlowGold', 'Ink'], tuple(e), (0, 90, -14), 8, mirror=True); m.lathe([(.6, 3.4), (.45, 3.7)], ['White'], tuple(e + A(0, -.5, .7)), (0, 90, -14), 5, mirror=True)
    inner = lambda y, z: bvh.ray_cast((.05, y, z), (1, 0, 0))[0]     # щека изнутри: лапа снаружи не мешает
    M_ = spline([(0, -43.9, 30.9), (0, -42.2, 30.1), (0, -39.6, 29.7), (0, -37.0, 29.9), (0, -34.6, 31.0), (0, -33.2, 33.0)]); S = [A(q[0] + .8, q[1], q[2]) for q in (inner(*M_(t)[1:]) for t in np.linspace(0, 1, 9)) if q is not None]; m.pipe(spline(S), steps([.4, .6, .65, .65, .65, .35]), ['Ink'], 'Body', 'mouth', n=8, sides=3, mirror=True)
    for x, y in ((5.2, -37.6), (5.2, 38.6)):     # ступни-варежки: два пальца наружу, один внутрь
        for a, l in ((-28, 4.6), (28, 4.6), (180, 3.4)): a = math.radians(a); d = A(math.sin(a), -math.cos(a), 0); o = A(x, y, 17.7); m.lock([o - d * .6, o + d * l * .7 + A(0, 0, 1.2), o + d * l * 1.15 - A(0, 0, 2.0)], 1.8, 1.5, (0, 0, 1), ['Pink', 'PinkL'], 'Body', 'toe', n=2, border=.6, w0=.9, peak=.4)
    m.turn(0, (0, 0, -90))
    # опоры: друзы на столбах породы
    for s in (1, -1):
        for i, (x, y, h, r) in enumerate(((38.4, -5.0, 15.8, 4.7), (38.6, 5.0, 15.8, 4.7), (42.2, 0, 11, 2.7), (35.8, -10.4, 7.5, 2.9), (41.4, 10.4, 9.5, 3.2))): crag(m, (s * x, s * y, 0), h, r, i + 3 + (s > 0) * 9)
        for i, (x, y, dx, dy, l, w, q) in enumerate(((42.4, -7.6, .02, -.2, 21, 2.3, 'pink'), (41.6, 8.6, .03, .2, 17.5, 2.1, 'teal'), (39.4, -12.4, .1, -.4, 12, 1.9, 'teal'), (36.4, 12.2, -.06, .4, 11, 1.8, 'pink'), (35.0, -13.0, -.05, -.4, 6.4, 1.4, 'glow'), (40.6, 13.6, .1, .45, 7, 1.5, 'glow'))): gem(m, (s * x, s * y, 0), (s * dx, s * dy, 1), l, w, q, cut=l > 15, spin=i, sides=6 if l > 9 else 5)
    ground(m)

@K.prop
def crystal_big(m):
    C = A(0, 0, 58); OUT = [(-60, 0), (-58, 18), (-49, 36), (-45, 58), (-36, 78), (-22, 95), (-5, 105), (13, 101), (29, 90), (40, 71), (46, 50), (57, 28), (62, 0), (32, 0), (0, 0), (-32, 0)]; N = len(OUT); rnd = np.random.default_rng(5)
    an = [math.atan2(z - 58, x) for x, z in OUT]; w = rnd.uniform(.94, 1.06, N); E = lambda k, y, j: C + A(25 * k * w[j] * math.cos(an[j]), y, 31 * k * w[j] * math.sin(an[j])); O = lambda y, k, j: C + (A(OUT[j][0], y, OUT[j][1]) - C) * A(k, 1, k)
    bump = rnd.uniform(-3.5, 3.5, (2, N))
    for sy in (1, -1):     # гора разрезана насквозь: стенка полости, агатовые кольца, склон
        R = [[E(.9, 0, j) for j in range(N)], [E(1.0, sy * 15, j) for j in range(N)], [E(1.1, sy * 18, j) for j in range(N)], [E(1.2, sy * 18.6, j) for j in range(N)], [E(1.29, sy * 18.6, j) for j in range(N)], [E(1.4, sy * 18, j) for j in range(N)], [(E(1.4, 0, j) * .45 + O(0, 1, j) * .55) * A(1, 0, 1) + A(0, sy * (21 + bump[(sy + 1) // 2, j]), 0) for j in range(N)], [O(sy * 9, 1, j) for j in range(N)], [O(0, 1.02, j) for j in range(N)]]
        for i, c in enumerate(('Plum', 'White', 'Pink', 'TealL', 'TealM', 'rock', 'rock', 'rock')):
            for j in range(N):
                k = (j + 1) % N; P = (R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]); mid = sum(P) / 4
                if i > 4 and mid[2] < .5: continue
                o = A(0, sy, 0) if i in (1, 2, 3, 4, 5) else (C - mid) * A(1, 0, 1) if i == 0 else unit((mid - C) * A(1, 0, 1)) + A(0, sy * .8, 0)
                for t in ((0, 1, 2), (0, 2, 3)): Q = [P[a] for a in t]; nn = unit(np.cross(Q[1] - Q[0], Q[2] - Q[0])); nn = nn if nn @ o > 0 else -nn; tri(m, ('Mint' if nn[2] > .5 else 'MintD' if nn[2] > .36 else rocky(None, nn)) if c == 'rock' else c, Q, o, 'mount' + str(i))
    for i in range(22):     # друза внутри
        a = TAU * i / 22 * 2 + (i // 11) * .28; y = (-9, 9)[i // 11] + 2 * (-1) ** i; q = A(math.cos(a), 0, math.sin(a)); gem(m, C + q * A(24, 0, 30) + A(0, y, 0), -q + A(0, y * .05, 0), 7 + 2.6 * (i % 3), 2.7 + .4 * (i % 2), ('pink', 'teal', 'pink')[i % 3], spin=i, sides=5, tip='glowp' if i % 4 == 0 else None)
    # сердце
    H = [(0, 10.5), (4.4, 15.6), (10, 16.6), (14.6, 12.6), (14.8, 6), (10.6, -3), (0, -16)]; H = H + [(-x, z) for x, z in H[-2:0:-1]]; n = len(H); c = A(0, 0, 3)
    for sy in (1, -1):
        L = [[C + A(x * k, sy * y, (z - 2) * k + 2) for x, z in H] for k, y in ((1, 0), (.86, 5), (.5, 7.6))]
        for j in range(n):
            k = (j + 1) % n; o = A(H[j][0] + H[k][0], sy * 6, H[j][1] + H[k][1])
            for a, b2, up in ((L[0], L[1], 0), (L[1], L[2], 1)): nn = unit(np.cross(a[k] - a[j], b2[j] - a[j])); nn = nn if nn @ o > 0 else -nn; quad(m, tone('pink', nn, up), a[j], a[k], b2[k], b2[j], o, 'heart')
            tri(m, 'GlowPink', (C + A(0, sy * 7.8, 3), L[2][j], L[2][k]), (0, sy, 0), 'heart')
    # венец: кристаллы-великаны расходятся от хребта, по три в пучке, средний длиннее
    for i, (x, z, d, l, r, q) in enumerate(((-47, 46, (-1, .1, .62), 30, 5.6, 'teal'), (-43, 58, (-.8, -.08, .9), 47, 7.6, 'pink'), (-35, 72, (-.62, .1, 1), 34, 5.4, 'teal'), (-29, 78, (-.36, -.06, 1), 62, 8.8, 'teal'), (-19, 88, (-.24, .1, 1), 36, 5.8, 'pink'), (-5, 92, (-.05, 0, 1), 72, 10.4, 'pink'), (8, 94, (.1, .12, 1), 44, 6.4, 'teal'), (17, 86, (.2, -.06, 1), 58, 8.6, 'teal'), (29, 78, (.44, .1, 1), 32, 5.6, 'pink'), (35, 68, (.58, -.06, 1), 50, 7.8, 'pink'), (43, 54, (.95, .06, .85), 36, 6, 'teal'))): gem(m, (x, 0, z), d, l, r, q, cut=r > 7, spin=i * .4, neck=.74)
    # парящие островки и осколки
    for x, y, z, r, sd in ((-63, -10, 92, 8, 3), (66, 8, 84, 9.5, 8), (50, -12, 116, 5, 5)):
        n0 = len(m.t); m.lathe([(0, -1.7), (.42, -.95), (.9, -.2), (1.04, .1)], ['RockD', 'Rock', 'RockL'], (0, 0, 0), sides=8, wob=.12, seed=sd, group='isle'); del m.t[-8:]; m.stone((0, 0, 0), (1.12, 1.1, .5), 'MintD', sd, 14, flat=0, top='Mint', topn=.5); gem(m, (-.1, 0, .2), (-.12, .1, 1), 1.7, .34, 'pink', spin=sd); gem(m, (.42, -.2, .15), (.4, -.2, 1), 1.1, .25, 'teal', sides=5); gem(m, (-.5, .3, .1), (-.5, .3, 1), .9, .22, 'teal', sides=5); m.turn(n0, (0, 0, 40 * sd), (x, y, z), r)
    for i, (x, y, z, l) in enumerate(((-52, 12, 112, 9), (-36, -14, 132, 7), (34, 14, 138, 8), (58, 10, 104, 7), (22, -12, 156, 6), (-16, 10, 158, 6))): gem(m, (x, y, z), (.2 * (-1) ** i, .1, 1), l, l * .24, ('pink', 'teal', 'glow')[i % 3], sides=5, neck=.4, foot=.35, spin=i)
    for sy in (1, -1):
        for i, (x, y, h, r) in enumerate(((-50, 20, 26, 9), (-37, 28, 17, 8), (-22, 27, 9, 7), (48, 21, 30, 9), (35, 29, 20, 8), (21, 28, 10, 7), (-60, 8, 26, 8), (60, 8, 34, 9), (-52, 8, 50, 9), (-42, 16, 40, 8), (50, 10, 56, 9), (42, 17, 44, 7), (-37, 9, 78, 8), (36, 9, 82, 8), (12, 27, 6, 6), (-13, 27, 5, 6))): crag(m, (x if i > 7 else sy * x, sy * y, 0), h + (2 * sy if i > 3 else 0), r, i + 3 * sy + 5, k=.8)
        for i, (x, y, dx, dy, l, r, q) in enumerate(((-43, 27, -.2, .3, 40, 5.4, 'teal'), (-31, 34, -.1, .5, 24, 4.2, 'pink'), (42, 28, .22, .3, 36, 5.2, 'pink'), (28, 34, .12, .5, 22, 4, 'teal'), (56, 18, .5, .2, 30, 4.6, 'teal'), (-57, 18, -.5, .2, 26, 4.4, 'pink'))): gem(m, (sy * x, sy * y, 0), (sy * dx, sy * dy, 1), l, r, q, cut=i in (0, 2), spin=i)
        # река света стекает из полости
        for dx, r, c in ((0, 3.6, 'Glow'), (-4.6, 2.6, 'Teal'), (4.8, 2.6, 'TealL')): m.pipe(spline([(dx * .7, sy * 8, 28), (dx * .8, sy * 19, 26.5), (dx, sy * 24, 17), (dx * 1.3, sy * 28, 7), (dx * 1.6, sy * 38, 0)]), steps([r * .8, r, r, r * 1.2, r * 1.7]), [c], 'Body', 'fall', n=6, sides=4, squash=.7, tip=False)
        m.stone((0, sy * 40, 0), (15, 9, 2), 'TealM', 3, 14, flat=-.05, top='TealL', topn=.5)
    ground(m)

K.done()
