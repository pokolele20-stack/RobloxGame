"""Мир «кристаллы»: 12 предметов одного набора. Замысел: под землёй кто-то живой, и всё здесь растёт по спирали к свету. Порода тёмная, индиго, сверху бархатный бирюзовый мох; из неё лезут толстые гранёные кристаллы двух семей, розовые и бирюзовые.
Земля, небо и туман здесь сиреневые, поэтому сиреневого в наборе почти нет: декор держится на тёмной породе, бирюзе и горячем розовом. Янтарь с тёмными полосами, как у осы, есть только у того, во что можно врезаться.
Свет падает слева (−X): левые грани кристаллов светлые, правые тёмные, верхние почти белые, у всех предметов одинаково. Идущий по трассе видит сторону +Y, поэтому обе стороны лицевые; вал лицом к дороге стороной −X.
a друза-вихрь: кристаллы поднимаются винтовой лестницей, верхушка главного откололась и парит; b разомкнутая арка с гривой аметистов, замковый камень висит в разрыве; c хрустальный лотос, над ним семя света;
side гряда породы со щётками кристаллов; bit1 кустик-друза; bit2 бутон на мху; o1 осиная друза: янтарь в тёмную полоску; o2 столб-аметист, изломанный наискось, внутри свет; r жеода: срезы с агатовыми кольцами и друзой, снаружи порода;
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

def gem(m, at, d, l, w, pal, sides=6, neck=.7, base=.7, spin=0.0, lean=.25, cut=False, bands=(), pal2='dark', foot=0.0, stub=None, group='gem', zig=.05, tip=None):
    """Кристалл: призма, узкая у корня, косая верхушка. cut: фаски на рёбрах светлой ниткой. bands: доли, где цвет меняется с pal на pal2 и обратно. foot: доля длины нижнего острия (парящий осколок). stub: цвет излома, верхушки нет, срез наискось. tip: палитра верхушки."""
    d = unit(A(*d)); x = unit(np.cross(d, A(.25, 1, .15))); u = np.cross(d, x); o = A(*at); e = .16 if cut else 0
    an = [TAU * j / sides + spin + q for j in range(sides) for q in ((-e, e) if cut else (0,))]; n = len(an); v = [x * math.cos(a) + u * math.sin(a) for a in an]
    ring = lambda t, k, z=0: [o + d * l * (t + z * (1 if (j // (2 if cut else 1)) % 2 else -1)) + v[j] * w * k for j in range(n)]
    T = [(0, base)] + [(b, base + (1 - base) * min(1, b / neck * 1.15)) for b in bands]; R = [ring(*q) for q in T]
    if stub: R.append([p + d * l * .3 * (v[j] @ u) for j, p in enumerate(ring(neck, 1))])
    else: R.append(ring(neck, 1, zig))
    for i in range(len(R) - 1):
        for j in range(n):
            k = (j + 1) % n; nn = unit(np.cross(R[i][k] - R[i][j], R[i + 1][j] - R[i][j])); nn = nn if nn @ (v[j] + v[k]) > 0 else -nn; c = tone(pal2 if i % 2 else pal, nn, 1 if cut and j % 2 == 0 else 0); quad(m, c, R[i][j], R[i][k], R[i + 1][k], R[i + 1][j], v[j] + v[k], group)
    q = R[-1]
    if stub:
        c = sum(q) / n; I = [c + (p - c) * .74 - d * w * .12 for p in q]
        for j in range(n): k = (j + 1) % n; quad(m, PAL[pal][0], q[j], q[k], I[k], I[j], d, group); tri(m, stub, (c - d * w * .12, I[j], I[k]), d, group)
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
    """Всё, что ушло под пол, прижимается к полу."""
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)

@K.prop
def crystal_a(m):
    boulder(m, (.3, .2, 0), (6.2, 5.6, 3.0), 3, 20); crag(m, (-4.0, -2.4, 0), 4.6, 2.3, 2); crag(m, (3.8, 3.0, 0), 3.4, 2.4, 5)
    N = 9     # винтовая лестница: каждый следующий выше и ближе к середине
    for i in range(N):
        t = i / (N - 1); a = math.radians(-70 + 50 * i); r = 4.9 - 2.5 * t; o = A(r * math.cos(a), r * math.sin(a), 1.0); T = A(-math.sin(a), math.cos(a), 0); R = A(math.cos(a), math.sin(a), 0)
        gem(m, o, R * (.42 - .2 * t) + T * .2 + A(0, 0, 1), 6.0 + 9.4 * t, 1.25 + .75 * t, ('teal', 'pink', 'teal')[i % 3], sides=6 if i > 3 else 5, spin=i, cut=i > 6)
    d = unit(A(.1, -.04, 1)); gem(m, (.2, 0, 1), d, 25, 2.7, 'teal', neck=.62, cut=True, stub='Glow', spin=.3)
    c = A(.2, 0, 1) + d * 19.6; gem(m, c, unit(A(.2, -.05, 1)), 5.6, 2.3, 'teal', neck=.3, base=.8, foot=.22, cut=True, spin=.3)
    for p, l, w, q in (((-2.6, .9, 18.2), 2.4, .6, 'pink'), ((3.6, -.9, 16.6), 2.1, .55, 'teal'), ((2.7, 1.8, 20.6), 1.6, .45, 'pink')): gem(m, p, (.3, .1, 1), l, w, q, sides=5, neck=.4, foot=.3)
    ground(m)

@K.prop
def crystal_b(m):
    S = spline([(-6.8, 0, -.5), (-7.2, 0, 4), (-5.6, 0, 8.4), (-2.2, 0, 11.2), (1.4, 0, 11.9)]); Z = spline([(7.4, 0, -.5), (7.9, .2, 3.4), (7.2, .2, 6.6), (5.6, .1, 9.2)])
    for f, r, n in ((S, steps([3.1, 2.4, 2.0, 1.7, 1.25]), 7), (Z, steps([2.7, 2.1, 1.7, 1.2]), 5)):
        n0 = len(m.t); m.pipe(f, r, ['Rock'], 'Body', 'arch', n=n, sides=7, tip=False); mid = A(.6, 0, 3.5)
        recol(m, n0, lambda c, nn, o: ('PinkL' if abs(c[1]) < .75 else 'PinkM') if nn @ unit((mid - c) * A(1, 0, 1)) > .62 else 'Mint' if nn[2] > .6 else rocky(c, nn))
    # грива: кристаллы по внешней стороне, наклонены по ходу арки
    for f, r, S_, L in ((S, steps([3.1, 2.4, 2.0, 1.7, 1.25]), (.2, .36, .5, .64, .78, .92), (4.4, 5.6, 6.0, 5.6, 4.8, 3.6)), (Z, steps([2.7, 2.1, 1.7, 1.2]), (.35, .6, .85), (4.2, 4.6, 3.8))):
        for i, (s, l) in enumerate(zip(S_, L)):
            p, dd = f(s), unit(f(min(1, s + .02)) - f(s - .02)); o = unit(np.cross(dd, A(0, 1, 0))); o = o if o @ (p - A(.6, 0, 3)) > 0 else -o
            gem(m, p, o + dd * .55, l + r(s), 1.45 - .3 * s, 'pink', cut=i in (1, 2), spin=i)
            for sy in (1, -1): gem(m, p + A(0, sy * r(s) * .5, 0), o * .8 + dd * .5 + A(0, sy * .85, 0), l * .56 + r(s) * .5, .9, ('teal', 'pink')[i % 2], sides=5, spin=i + sy) if i % 2 == 0 or f is S and i == 1 else None
    gem(m, (3.8, 0, 10.0), (-.25, 0, 1), 3.4, 1.15, 'glow', neck=.42, foot=.45, cut=False); gem(m, (2.4, .7, 8.6), (.5, .2, 1), 1.5, .45, 'pink', sides=5, neck=.4, foot=.4); gem(m, (4.6, -.8, 13.6), (.3, -.2, 1), 1.7, .5, 'teal', sides=5, neck=.4, foot=.4)
    boulder(m, (-7.0, 0, 0), (4.4, 4.6, 2.4), 7, 16); boulder(m, (7.6, 0, 0), (3.8, 4.0, 2.0), 8, 14); gem(m, (-4.6, -3.0, .4), (.3, -.35, 1), 4.6, 1.1, 'teal', spin=1); gem(m, (5.6, 2.8, .4), (-.2, .4, 1), 3.8, 1.0, 'teal', spin=2)
    m.turn(0, at=(.6, 0, 0)); ground(m)

@K.prop
def crystal_c(m):
    boulder(m, (0, 0, 0), (5.4, 5.0, 2.6), 4, 22)
    def ring(n, a0, r, z, L, w, out, rise, cols, b=.6):
        for i in range(n):
            a = TAU * (i + a0) / n; R = A(math.cos(a), math.sin(a), 0); o = R * r + A(0, 0, z); m.lock([o, o + R * L * out * .75 + A(0, 0, L * rise * .3), o + R * L * out + A(0, 0, L * rise)], w, w * .42, tuple(A(0, 0, 1) - R * .4), cols, 'Body', 'petal', n=3, border=b, w0=.6, peak=.45, mirror=False)
    ring(7, 0, 1.6, 1.8, 6.4, 1.9, .95, .22, ['TealM', 'Teal'], .5); ring(7, .5, 1.5, 2.6, 6.2, 1.9, .78, .72, ['PinkM', 'Pink']); ring(6, .2, 1.1, 3.0, 6.2, 1.7, .45, .98, ['Pink', 'PinkL']); ring(4, 0, .5, 3.2, 4.6, 1.2, .2, 1.0, ['PinkL', 'White'])
    gem(m, (0, 0, 8.8), (0, 0, 1), 2.8, 1.25, 'glowg', neck=.36, foot=.4, lean=0)
    for i in range(4): a = 1.57 * i + .5; gem(m, (2.5 * math.cos(a), 2.5 * math.sin(a), 8.6 + .5 * math.sin(2 * a)), (-math.sin(a) * .7, math.cos(a) * .7, 1), 1.3, .4, ('teal', 'pink')[i % 2], sides=4, neck=.4, foot=.4)
    ground(m)

@K.prop
def crystal_side(m):
    X = (-4.5, -3.3, -1.0, 1.6, 4.5); Z0 = (0, 2.9, 4.6, 3.7, 0); Y = np.linspace(-10.3, 10.3, 9); w = TAU / 20.6
    g = lambda i, y: A(X[i] + (.6 * math.sin(2 * w * y + i) if 0 < i < 4 else 0), y, Z0[i] * (1 + .2 * math.sin(3 * w * y + 1.3 * i)))
    for a, b in zip(Y, Y[1:]):
        for i in range(4): p, q, r, s = g(i, a), g(i + 1, a), g(i + 1, b), g(i, b); U = (.6 * (i - 1.5), 0, 1); c = ('Rock', 'MintD', 'Mint', 'RockD')[i]; tri(m, c, (p, q, r), U, 'ridge'); tri(m, c, (p, r, s), U, 'ridge')
    for y, s in ((-10.3, -1), (10.3, 1)): [tri(m, 'RockD', (g(0, y), g(i, y), g(i + 1, y)), (0, s, 0), 'cap') for i in (1, 2, 3)]
    for i, (x, y, l, r, d, q) in enumerate(((-2.4, -6.4, 5.4, 1.3, (-.55, -.25, 1), 'teal'), (-3.0, -4.5, 3.8, .95, (-.9, .2, 1), 'teal'), (-1.6, -4.0, 4.6, 1.1, (-.1, .4, 1), 'pink'), (-2.6, 2.2, 5.6, 1.35, (-.55, .1, 1), 'pink'), (-3.2, 4.2, 4.0, 1.0, (-.85, .4, 1), 'pink'), (-3.3, .4, 3.4, .9, (-.9, -.4, 1), 'teal'), (1.6, 6.6, 4.4, 1.2, (.5, .1, 1), 'teal'), (2.2, -1.4, 4.4, 1.2, (.6, -.2, 1), 'pink'), (-2.6, 8.2, 3.0, .85, (-.8, .1, 1), 'teal'))): gem(m, (x, y, 1.2), d, l, r, q, sides=5, spin=i)
    ground(m)

@K.prop
def crystal_bit1(m):
    m.stone((0, 0, 0), (1.9, 1.7, .8), rocky, 4, 12, flat=-.05, top='Mint', topn=.45)
    for d, l, w, q in (((.12, 0, 1), 3.0, .68, 'teal'), ((.95, .3, 1), 2.4, .52, 'pink'), ((-.85, -.45, 1), 2.2, .52, 'teal'), ((-.3, .95, 1), 1.9, .45, 'pink')): gem(m, (d[0] * .4, d[1] * .4, .1), d, l, w, q, sides=5, spin=l)
    ground(m)

@K.prop
def crystal_bit2(m):
    m.stone((0, 0, 0), (1.9, 1.7, .75), 'MintD', 6, 12, flat=-.05, top='Mint', topn=.3); m.pipe([(0, 0, .2), (-.3, 0, 1.3), (.35, 0, 2.0)], lambda s: .2, ['TealD'], 'Body', 'hard', n=2, sides=4, tip=False)
    for i in range(3): a = 2.09 * i + .3; o = A(.35, 0, 1.75); R = A(math.cos(a), math.sin(a), 0); m.lock([o, o + R * .9 + A(0, 0, .5), o + R * .55 + A(0, 0, 1.6)], .6, .28, tuple(R), ['Pink', 'PinkL'], 'Body', 'petal', n=2, border=.5, w0=.6, mirror=False)
    gem(m, (.35, 0, 2.0), (0, 0, 1), .9, .3, 'glowg', sides=4, neck=.4)
    for a, l in ((200, 2.0), (320, 1.8), (80, 1.7)): a = math.radians(a); R = A(math.cos(a), math.sin(a), 0); m.lock([(0, 0, .3), tuple(R * l * .5 + A(0, 0, 1.3)), tuple(R * l + A(0, 0, .7))], .5, .2, (0, 0, 1), ['TealM'], 'Body', 'leaf', n=2, mirror=False)
    ground(m)

@K.prop
def crystal_o1(m):
    boulder(m, (0, 0, 0), (5.4, 4.3, 2.0), 9, 20, .6); B = (.16, .3, .44, .58)
    for i, (x, y, d, l, w) in enumerate(((.1, .2, (.06, 0, 1), 10.6, 2.15), (2.5, -.3, (.42, -.08, 1), 8.6, 1.75), (-2.5, .3, (-.44, .05, 1), 8.9, 1.8), (1.3, -2.1, (.2, -.5, 1), 6.6, 1.4), (-1.4, 2.1, (-.2, .5, 1), 6.8, 1.45), (-1.6, -2.2, (-.36, -.52, 1), 5.4, 1.2), (1.7, 2.2, (.36, .52, 1), 5.6, 1.2), (3.6, .8, (.85, .15, 1), 5.4, 1.2), (-3.6, -.8, (-.85, -.12, 1), 5.4, 1.2))):
        gem(m, (x, y, .5), d, l, w, 'amb', bands=B if l > 8 else B[1:], sides=6 if l > 8 else 5, spin=i * .7, neck=.72, tip='glowg' if i in (0, 3, 4) else 'amb')
    ground(m)

@K.prop
def crystal_o2(m):
    boulder(m, (0, 0, 0), (5.3, 4.2, 1.7), 12, 18, .6)
    gem(m, (.3, 0, .3), (.12, 0, 1), 13.0, 3.3, 'pink', neck=.62, base=.86, cut=True, stub='GlowGold', bands=(.2, .25, .4, .45), pal2='amb', spin=.52)
    for i, (x, y, d, l, w, q) in enumerate(((-3.4, .4, (-.38, .1, 1), 7.0, 1.6, 'amb'), (3.7, -.6, (.42, -.1, 1), 5.6, 1.5, 'amb'), (-1.6, -3.0, (-.2, -.5, 1), 4.6, 1.2, 'amb'), (1.8, 3.0, (.2, .5, 1), 4.8, 1.25, 'amb'), (2.2, -3.0, (.4, -.5, 1), 3.4, 1.0, 'teal'), (-2.4, 3.0, (-.4, .5, 1), 3.6, 1.0, 'teal'))): gem(m, (x, y, .3), d, l, w, q, bands=(.2, .38, .55) if q == 'amb' else (), spin=i, sides=5, tip=q)
    ground(m)

@K.prop
def crystal_r(m):
    N = 16; rnd = np.random.default_rng(6); ang = [TAU * (j + rnd.uniform(-.25, .25)) / N for j in range(N)]; wob = rnd.uniform(.93, 1.03, (6, N)); O = lambda r, y, i, j: A(r * wob[i, j] * math.cos(ang[j]), y, 5 + r * wob[i, j] * math.sin(ang[j]))
    P = [(3.9, -3.5), (4.75, -2.0), (5.0, 0), (4.75, 2.0), (3.9, 3.5)]
    for i in range(4):
        for j in range(N): k = (j + 1) % N; o = O(1, 0, 2, j) - A(0, 0, 5) + O(1, 0, 2, k) - A(0, 0, 5); c = ('Mint' if (j * 7 + i * 3) % 11 < 3 else 'MintD' if (j * 7 + i * 3) % 11 == 3 else ('Rock', 'RockL', 'RockD')[(j + 2 * i) % 3]); quad(m, c, O(*P[i], i, j), O(*P[i], i, k), O(*P[i + 1], i + 1, k), O(*P[i + 1], i + 1, j), o + A(0, (i - 1.5) * .8, 0), 'shell')
    for sy, row in ((-1, 0), (1, 4)):
        F = lambda f, y, j: A(3.9 * f * wob[row, j] * math.cos(ang[j]), sy * y, 5 + 3.9 * f * wob[row, j] * math.sin(ang[j])); R = [(1, 3.5), (.86, 3.75), (.74, 3.75), (.6, 3.6), (.42, 2.4)]
        for i, c in enumerate(('AmbM', 'White', 'PinkM', 'Plum')):
            for j in range(N): k = (j + 1) % N; quad(m, 'Amb' if c == 'AmbM' and j % 4 == 0 else c, F(*R[i], j), F(*R[i], k), F(*R[i + 1], k), F(*R[i + 1], j), (0, sy, 0), 'agate')
        for j in range(N): tri(m, 'GlowPink', (A(0, sy * 2.2, 5), F(*R[-1], j), F(*R[-1], (j + 1) % N)), (0, sy, 0), 'agate')
        for i in range(7): a = TAU * i / 7 + sy; q = A(math.cos(a), 0, math.sin(a)); gem(m, A(0, sy * 2.6, 5) + q * 1.9, A(0, sy, 0) - q * .35, 2.3 if i % 2 else 1.7, .62, ('pink', 'teal')[i % 3 == 0], sides=5, spin=i)
    for i in range(5): a = TAU * i / 5 + .4; q = A(math.cos(a), 0, math.sin(a)); gem(m, A(0, (-1) ** i * .9, 5) + q * 4.2, q + A(0, .3 * (-1) ** i, 0), 1.7, .75, 'teal', sides=5, spin=i)
    m.turn(0, k=.88, about=(0, 0, 5))

@K.prop
def crystal_s(m):
    N = 14; rnd = np.random.default_rng(3); v = [A(math.cos(TAU * j / N), math.sin(TAU * j / N), 0) for j in range(N)]; st = [1.0 if j % 2 else .72 for j in range(N)]
    R = [[v[j] * 5.9 * rnd.uniform(.94, 1.03) for j in range(N)], [v[j] * 4.9 * rnd.uniform(.96, 1.05) + A(0, 0, 1.2) for j in range(N)], [v[j] * 4.1 * (st[j] * .4 + .6) + A(0, 0, 2.0 + .25 * (j % 2)) for j in range(N)], [v[j] * 3.7 * st[j] + A(0, 0, 1.8) for j in range(N)], [v[j] * 2.9 * st[j] + A(0, 0, .35) for j in range(N)]]
    for i in range(4):
        for j in range(N):
            k = (j + 1) % N; o = v[j] + v[k] + A(0, 0, .7) if i < 2 else A(0, 0, 1) - (v[j] + v[k]) * (1 if i == 3 else -.1); crack = j % 4 == 1
            quad(m, 'GlowPink' if i == 3 or crack and i > 0 else ('RockD', 'Mint', 'PinkL')[i] if i else rocky(None, unit(o)), R[i][j], R[i][k], R[i + 1][k], R[i + 1][j], o, 'rim')
    for j in range(N): tri(m, 'White', (A(0, 0, .2), R[4][j], R[4][(j + 1) % N]), (0, 0, 1), 'rim')
    for i in range(10): a = TAU * (i + .5) / 10; q = A(math.cos(a), math.sin(a), 0); gem(m, q * 4.3 + A(0, 0, .3), q * (.55 + .15 * (i % 2)) + A(0, 0, 1), 3.6 - .8 * (i % 2), 1.0 - .2 * (i % 2), 'amb', bands=(.25, .42, .58), sides=5, spin=i, tip='amb')
    ground(m)

K.done()
