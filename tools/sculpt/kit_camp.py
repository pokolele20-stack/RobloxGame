"""Лагерь каюров: посёлок в снежной долине. Пухлые брёвна, тяжёлый снег, тёплый свет в окнах, на каждом доме резной зверь.
У каждой постройки своя мысль: дорожки растут от брёвен с флажками к порталу из кольца планеты, ворота старта держит олень с рогами во всю ширину,
большой дом смотрит окном-лапой, пещера это пасть йети с ледяными клыками, лавка приехала на полозьях, помост для саней стоит под дугой из двух гигантских полозьев,
над доской следов выглядывает медведь. Перед в -Y, пол z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('camp', {'Log': '#B06A36', 'Log2': '#D08C4A', 'End': '#F2CB8C', 'Dark': '#5E3626', 'Red': '#E8414F', 'Red2': '#A3264A', 'Blue': '#3F7DE6', 'Blue2': '#294894', 'Snow': '#F6FBFF', 'Snow2': '#C4DCFB', 'Stone': '#8C9ABA', 'Stone2': '#606D92', 'Iron': '#434D72', 'Steel': '#B8C8E8',
    'Gold': '#FFC53A', 'Gold2': '#E08A20', 'Ruby': '#F2356C', 'Cream': '#FFF0D2', 'Rope': '#E6CB92', 'Ice': '#86D0FF', 'Ice2': '#4492EE', 'Ice3': '#2C58BE', 'Pine': '#36A468', 'Night': '#2C267E', 'Vio': '#7E57F2', 'Rock': '#7E90BE', 'Rock2': '#586798', 'Belt': '#3E3858', 'Pink': '#F58CFF',
    'Glow': '#FFD66B', 'GlowIce': '#84F6F6', 'GlowFire': '#FF8F30'})
Rt = math.radians

# ---------- помощники ----------
def face(m, color, pts, out, group='hard', bone='Body'):
    """Многоугольник веером, лицом в сторону out."""
    for i in range(1, len(pts) - 1):
        q = [pts[0], pts[i], pts[i + 1]]; n = np.cross(q[1] - q[0], q[2] - q[0])
        if np.linalg.norm(n) > 1e-7: m.t.append([color, np.array(q if n @ out > 0 else [q[0], q[2], q[1]]), [{bone: 1.0}] * 3, group])

def tube(m, pts, r, color, sides=8, ends='End', bone='Body', group='log', spin=.5, snow=None):
    """Бревно, труба, канат по ломаной. r число или список. color имя или функция(i, j). snow: грани, что смотрят вверх круче порога, белые. ends: цвет торцов или None."""
    P = [A(*p) for p in pts]; n = len(P); r = r if hasattr(r, '__len__') else [r] * n; R = []; x = None
    for i in range(n):
        d = unit(P[min(n - 1, i + 1)] - P[max(0, i - 1)]); x = np.cross(d, A(0, 0, 1) if abs(d[2]) < .95 else A(0, 1, 0)) if x is None else x - d * (x @ d); x = unit(x); u = np.cross(x, d)
        R.append([P[i] + (x * math.cos(2 * math.pi * (j + spin) / sides) + u * math.sin(2 * math.pi * (j + spin) / sides)) * r[i] for j in range(sides)])
    for i in range(n - 1):
        for j in range(sides):
            k = (j + 1) % sides; q = [R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]]; o = sum(q) / 4 - (P[i] + P[i + 1]) / 2; c = color(i, j) if callable(color) else color
            face(m, 'Snow' if snow is not None and unit(o)[2] > snow else c, q, o, group, bone)
    if ends:
        for e, o in ((0, P[0] - P[1]), (n - 1, P[-1] - P[-2])):
            if r[e] > .02: face(m, ends, R[e], o, group, bone)

def log(m, a, b, r, c='Log', mid=1, **k):
    """Прямое бревно с кольцами посередине, чтобы тень не заливала его целиком."""
    a, b = A(*a), A(*b); tube(m, [a + (b - a) * i / (mid + 1) for i in range(mid + 2)], r, c, **k)

def hoop(m, at, d, r, w, color, sides=8, spin=.5, bone='Body'):
    """Виток верёвки или обруч вокруг оси d."""
    d = unit(A(*d)); tube(m, [A(*at) - d * w / 2, A(*at) + d * w / 2], r, color, sides, color, bone, 'hoop', spin)

def cone(m, p, q, r, color, sides=4, bone='Body', base=False):
    """Сосулька, зуб, шип: от p к острию q."""
    p, q = A(*p), A(*q); d = unit(q - p); x = unit(np.cross(d, A(.3, .2, 1) if abs(d[2]) < .9 else A(1, .2, 0))); u = np.cross(d, x); R = [p + (x * math.cos(2 * math.pi * j / sides) + u * math.sin(2 * math.pi * j / sides)) * r for j in range(sides)]
    for j in range(sides): face(m, color, [R[j], R[(j + 1) % sides], q], R[j] + R[(j + 1) % sides] - 2 * p, 'cone', bone)
    if base: face(m, color, R, p - q, 'cone', bone)

def icicles(m, a, b, n, l, seed=1, r=.35, colors=('GlowIce', 'Ice', 'Snow2'), out=(0, 0, 0)):
    rnd = np.random.default_rng(seed); a, b = A(*a), A(*b)
    for i in range(n): p = a + (b - a) * ((i + rnd.uniform(.2, .8)) / n); h = l * rnd.uniform(.45, 1.1); cone(m, p + A(0, 0, .15), p + A(*out) - A(0, 0, h), r * (.6 + .5 * h / l), colors[i % len(colors)])

def plate(m, color, polys, o, n, h=.12, up=(0, 0, 1), k=1.0, inset=.88, dome=0.0, side=None, bone='Body', sink=.05):
    """Накладка на плоскости: выпуклые многоугольники [(вправо, вверх)...] от точки o, нормаль n."""
    N = unit(A(*n)); X = unit(np.cross(A(*up), N)); Y = np.cross(N, X); O = A(*o)
    for q in polys:
        q = [A(*p) * k for p in q]; c = sum(q) / len(q); f = lambda p, off: O + X * p[0] + Y * p[1] + N * off; n_ = len(q); lo, hi = [f(p, -sink) for p in q], [f(c + (p - c) * inset, h) for p in q]
        for i in range(n_): j = (i + 1) % n_; face(m, side or color, [lo[i], lo[j], hi[j], hi[i]], lo[i] + lo[j] - 2 * f(c, 0) + N * .2 * k, 'mark', bone)
        if dome: [face(m, color, [hi[i], hi[(i + 1) % n_], f(c, h + dome)], N, 'mark', bone) for i in range(n_)]
        else: face(m, color, hi, N, 'mark', bone)

def quilt(m, P, N, nu, nv, t, color='Snow', edge='Snow2', seed=1, puff=.35, hang=.5, group='snow', skirt=None):
    """Снежное одеяло: P(u, v) точка крыши, N нормаль, t толщина. Край скруглён и свисает на hang, верх в буграх."""
    rnd = np.random.default_rng(seed); N = unit(A(*N)); G = np.zeros((nu + 1, nv + 1, 3)); B = np.zeros((nu + 1, nv + 1, 3))
    for i in range(nu + 1):
        for j in range(nv + 1):
            e = i in (0, nu) or j in (0, nv); p = A(*P(i / nu, j / nv)); G[i, j] = p + N * t * ((.62 if e else 1) + (0 if e else rnd.uniform(-puff, puff))); B[i, j] = p - A(0, 0, hang * (1 + rnd.uniform(-.6, .7))) if e else p
    for i in range(nu):
        for j in range(nv):
            a, b, c, d = G[i, j], G[i + 1, j], G[i + 1, j + 1], G[i, j + 1]
            for q in (((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d))): face(m, color, list(q), N, group)
    rim = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)]; mid = A(*P(.5, .5))
    for a, b in zip(rim, rim[1:] + rim[:1]): q = [G[a], G[b], B[b], B[a]]; face(m, edge, q, sum(q) / 4 - mid - N * ((sum(q) / 4 - mid) @ N), group)
    if skirt: face(m, skirt, [B[0, 0], B[nu, 0], B[nu, nv], B[0, nv]], -N, group)

def drift(m, at, size, seed=1, n=8, rot=0, color='Snow', flat=0):
    """Сугроб, шапка снега: пухлый неровный купол на точке at, size полуоси."""
    n = min(9, max(7, n - 5 if n > 9 else n)); rnd = np.random.default_rng(int(seed) + 50); c, s = math.cos(Rt(rot)), math.sin(Rt(rot)); o = A(*at)
    f = lambda x, y, z: o + A(size[0] * x * c - size[1] * y * s, size[0] * x * s + size[1] * y * c, size[2] * z); w = rnd.uniform(.86, 1.14, n); h = rnd.uniform(.5, .72, n); a = [2 * math.pi * i / n for i in range(n)]
    L0 = [f(math.cos(t) * k, math.sin(t) * k, 0) for t, k in zip(a, w)]; L1 = [f(math.cos(t + .3) * k * .74, math.sin(t + .3) * k * .74, z) for t, k, z in zip(a, w, h)]; T = f(rnd.uniform(-.15, .15), rnd.uniform(-.15, .15), 1)
    for i in range(n): j = (i + 1) % n; face(m, color, [L0[i], L0[j], L1[i]], L0[i] + L0[j] - 2 * o + A(0, 0, .5), 'snow'); face(m, color, [L0[j], L1[j], L1[i]], L1[i] + L1[j] - 2 * o + A(0, 0, .5), 'snow'); face(m, color, [L1[i], L1[j], T], A(0, 0, 1), 'snow')

ngon = lambda n, r, x=0, y=0, k=1.0, s=0.0: [(x + r * math.sin(2 * math.pi * (i + s) / n), y + r * k * math.cos(2 * math.pi * (i + s) / n)) for i in range(n)]
PAW = [ngon(7, .52, 0, -.36, .86), ngon(6, .25, -.66, .2, 1.3), ngon(6, .26, -.24, .62, 1.3), ngon(6, .26, .24, .62, 1.3), ngon(6, .25, .66, .2, 1.3)]
star = lambda n, r, q, x=0, y=0: [[(x, y)] + [(x + R * math.sin(t), y + R * math.cos(t)) for R, t in ((q, 2 * math.pi * (i - .5) / n), (r, 2 * math.pi * i / n), (q, 2 * math.pi * (i + .5) / n))] for i in range(n)]

def beast(m, kind, at, rot=(0, 0, 0), k=1.0, wood='Log2', light='Cream', dark='Dark', eye='Glow', mane='Red', more=True, teeth=True):
    """Резная голова зверя мордой в -Y, около 3 studs в поперечнике при k = 1: wolf, bear, stag. more: грива и щёки."""
    n0 = len(m.t); w = {'wolf': 1.0, 'bear': 1.25, 'stag': .86}[kind]; sn = {'wolf': 2.1, 'bear': 1.75, 'stag': 2.5}[kind]; sw = {'wolf': 1.0, 'bear': 1.5, 'stag': 1.25}[kind]; deer = kind == 'stag'
    H = [(-.9, [(0, 1.0), (.8, .75), (1.0, 0), (.72, -.75), (0, -.95)]), (.15, [(0, 1.15), (.72, .98), (1.06, .1), (.78, -.62), (0, -.85)]), (.75, [(0, .9), (.55, .78), (.86, .12), (.62, -.45), (0, -.68)]), (1.02, [(0, .42), (.34 * sw, .36), (.52 * sw, 0), (.42 * sw, -.42), (0, -.56)]), (sn, [(0, .14), (.24 * sw, .1), (.36 * sw, -.1), (.3 * sw, -.4), (0, -.46)])]
    if deer: H[3] = (1.15, [(0, .62), (.4, .52), (.6, .02), (.46, -.5), (0, -.64)]); H[4] = (sn, [(0, .2), (.36, .12), (.46, -.2), (.34, -.58), (0, -.64)])
    R = [[A(x * w, -f, z) for x, z in h] + [A(-x * w, -f, z) for x, z in reversed(h) if x > 1e-6] for f, h in H]; n = len(R[0])
    for i in range(4):
        for j in range(n): q = [R[i][j], R[i][(j + 1) % n], R[i + 1][(j + 1) % n], R[i + 1][j]]; c = sum(q) / 4; o = c - A(0, c[1], 0); face(m, light if (i == 3 and c[2] < (.12 if not deer else -.2)) or c[2] < -.45 else wood, q, o + A(0, -.3 if i > 1 else 0, .2 if i == 2 and c[2] > 0 else 0), 'beast')
    face(m, light, R[4], A(0, -1, 0), 'beast'); face(m, dark, R[0], A(0, 1, 0), 'beast'); y1 = -sn
    m.stone((0, y1 - .04, .04), (.3 * sw, .26, .24), dark, 6, 11, flat=-9)
    for s in (1, -1):
        L = lambda p, *a, **b: m.lock([A(*q) * A(s, 1, 1) for q in p], *a, mirror=False, **b); M = lambda q: [(x * s, y) for x, y in q][::s]
        plate(m, dark if deer else eye, [M([(-.32, -.06), (.06, -.24), (.36, .12), (.1, .3), (-.22, .22)] if deer else [(-.26, -.02), (.08, -.16), (.3, .16), (-.06, .12)])], (s * .62 * w, -.86, .42), (s * .62, -1, .2), .1, k=1.15)
        if deer: plate(m, eye, [M([(-.2, .0), (.05, -.12), (.24, .1), (.06, .18), (-.12, .14)])], (s * .62 * w, -.86, .42), (s * .62, -1, .2), .16, k=1.15)
        else: L([(.24 * w, -1.12, .52), (.62 * w, -1.0, .78), (1.12 * w, -.55, .92)], .2, .17, (0, -.5, 1), [dark], 'Body', 'beast', n=2, w0=.9)
        if kind == 'wolf': L([(.62, -.05, .85), (.92, .05, 1.6), (.86, .2, 2.3)], .46, .2, (0, -1, .2), [wood], 'Body', 'beast', n=2, w0=1); L([(.64, -.24, .95), (.88, -.18, 1.5), (.82, -.05, 2.0)], .26, .1, (0, -1, .2), [mane], 'Body', 'beast', n=2, w0=1)
        if kind == 'bear': m.cyl((s * 1.02, .05, 1.0), (s * 1.02, -.3, 1.05), .48, .42, wood, 7); m.cyl((s * 1.02, -.28, 1.04), (s * 1.02, -.36, 1.06), .26, .22, mane, 6)
        if deer: L([(.6, .1, .7), (1.25, .05, .98), (2.05, .15, .72)], .36, .16, (0, -1, .4), [wood], 'Body', 'beast', n=3, w0=.5, peak=.5); L([(.75, -.08, .74), (1.25, -.12, .92), (1.8, .0, .74)], .2, .1, (0, -1, .4), [light], 'Body', 'beast', n=2, w0=.6)
        if more:
            for z, x, l in ((.25, .95, 1.0), (-.25, .9, 1.15), (-.7, .7, 1.05)): L([(x * w, -.35, z), (x * w + .4, -.1, z - .05), (x * w + .35 + l * .3, .55 + l * .4, z - .35)], .4, .18, (.6, -.7, .2), [mane if z else wood], 'Body', 'beast', n=2, w0=.95)
        if teeth and not deer: cone(m, (s * .26 * sw, y1 + .18, -.34), (s * .27 * sw, y1 + .12, -.78), .1, 'Snow')
    if more:
        for i in range(3): m.lock([(0, -.45 + i * .5, 1.0 - i * .05), (0, -.1 + i * .5, 1.65 - i * .1), (0, .65 + i * .5, 1.6 - i * .4)], .3, .26, (0, 0, 1), [mane], 'Body', 'beast', n=2, w0=.95, mirror=False)
    if not deer: m.box((0, y1 + .62, -.68), (.62 * sw, 1.15, .3), light, rot=(8, 0, 0), bevel=0, taper=(.9, .95))
    m.turn(n0, rot, at, k)

# ---------- беговые дорожки ----------
def belt(m, slat, deep, inlay, w=7.7, cleat=None):
    """Полотно узлом Belt: десять одинаковых реек с шагом 1,5 от y = -8,2 до 6,7. Концы прячутся под барабанами и до сдвига на 1,5, и после."""
    m.box((0, -.75, 1.86), (w - .2, 14.9, .3), deep, bone='Belt', bevel=0)
    for i in range(10):
        y = -7.5 + 1.5 * i; m.box((0, y, 2.05), (w, 1.34, .3), slat, bevel=0, taper=(.985, .84), bone='Belt'); flat(m, inlay, [[(-2.5, -.42), (0, -.42), (0, .42), (-2.5, .42)], [(0, -.42), (2.5, -.42), (2.5, .42), (0, .42)]], (0, y, 2.2), (0, 0, 1), .03, up=(0, 1, 0), bone='Belt')
        if cleat: cleat(y)

def drum(m, color, cap, r=1.45, sides=8, seg=3):
    for y in (-7.55, 7.55): tube(m, [(-4.8 + 9.6 * i / seg, y, 1.42) for i in range(seg + 1)], r, color, sides, cap, group='drum')

@K.prop(nodes={'Belt': (0, 0, 2.2)})
def mill_1(m):
    """Дорожка из брёвен и верёвок: рамой служат два полоза с завитком, спереди столбы с волчьими головами, между ними верёвка с флажками, перила из каната."""
    belt(m, 'Log', 'Dark', 'Log2'); drum(m, lambda i, j: ('Log', 'Log2')[j % 2], 'End')
    for x in (-2.6, 2.6): hoop(m, (x, -7.55, 1.42), (1, 0, 0), 1.6, .6, 'Rope', 8); hoop(m, (x, 7.55, 1.42), (1, 0, 0), 1.6, .6, 'Rope', 8)
    for s in (1, -1):
        tube(m, [(s * 4.35, 8.9, .6), (s * 4.35, 3.0, .6), (s * 4.35, -3, .6), (s * 4.35, -8.4, .7), (s * 4.35, -9.9, 1.7), (s * 4.35, -10.2, 3.1), (s * 4.35, -9.4, 4.1), (s * 4.35, -8.5, 3.7)], [.6, .6, .6, .6, .56, .5, .42, .34], 'Log2', 6); log(m, (s * 4.35, 6.3, 1.72), (s * 4.35, -6.3, 1.72), .56, 'Log2', 2, sides=6)
        for y in (-3.6, 3.6): hoop(m, (s * 4.35, y, 1.2), (0, 1, 0), 1.02, .6, 'Rope', 6)
        log(m, (s * 4.3, -6.4, .4), (s * 4.0, -6.6, 11.6), .54, 'Log2', 2, sides=6, ends=None); log(m, (s * 4.35, 6.6, .6), (s * 4.3, 6.7, 5.0), .5, 'Log2', 1, sides=6, ends=None)
        hoop(m, (s * 4.2, -6.5, 4.8), (0, 0, 1), .72, .6, 'Rope', 6); hoop(m, (s * 4.0, -6.6, 11.0), (0, 0, 1), .74, .6, 'Red', 6); m.stone((s * 4.3, 6.7, 5.1), (.78, .78, .5), 'Snow', 3, 12, flat=-.4)
        tube(m, [(s * 4.2, -6.4, 5.0), (s * 4.35, -2.6, 3.95), (s * 4.35, 2.2, 3.8), (s * 4.3, 6.6, 4.7)], .22, 'Rope', 4, None)
        beast(m, 'wolf', (s * 3.98, -6.6, 12.2), k=.86, more=False, teeth=False)
    P = lambda t: A(4.0 * (2 * t - 1), -6.7, 10.5 - 2.0 * (1 - (2 * t - 1) ** 2)); tube(m, [P(i / 4) for i in range(5)], .16, 'Rope', 4, None)
    for i in range(5): a, b = P((i + .1) / 5), P((i + .9) / 5); plate(m, ('Red', 'Gold', 'Blue', 'Gold', 'Red')[i], [[(-.6, .1 - (b - a)[2] / 2), (.6, .1 + (b - a)[2] / 2), (.06, -1.5)]], (a + b) / 2, (0, -1, 0), .08, sink=.08, inset=1)
    for x in (1.7, -1.7): log(m, (x, -7.6, 2.4), (x, -7.9, 5.2), .34, 'Dark', 0, sides=5, ends=None)   # пульт: доска с лапой
    n0 = len(m.t); m.box((0, 0, 0), (5.2, .5, 2.5), 'Log2', bevel=.16); m.box((0, -.05, 1.32), (5.6, .8, .5), 'Red', bevel=0); m.cyl((0, -.2, -.05), (0, -.45, -.05), 1.0, .95, 'Dark', 8); plate(m, 'Glow', PAW, (0, -.45, -.05), (0, -1, 0), .14, k=.8); flat(m, 'Glow', PAW, (0, .25, -.05), (0, 1, 0), .03, k=1.0)
    for s in (1, -1): plate(m, 'Gold', [ngon(5, .4, s * 1.75, 0)], (0, -.24, 0), (0, -1, 0), .2, inset=.7)
    m.turn(n0, (-14, 0, 0), (0, -7.95, 5.9)); drift(m, (0, -7.75, 7.4), (2.4, .55, .36), 4, 13, flat=-.2)

@K.prop(nodes={'Belt': (0, 0, 2.2)})
def mill_2(m):
    """Сталь и лёд: гнутые стальные борта со светящейся щелью, от передних углов поднимаются ледяные бивни и сходятся над бегуном, между остриями висит кристалл."""
    belt(m, 'Iron', 'Blue2', 'Ice2'); drum(m, lambda i, j: 'Steel' if i in (0, 2) else ('Ice2', 'Ice')[j % 2], 'Iron')
    for s in (1, -1):
        for y0, y1 in ((-6.6, -2.2), (-2.2, 2.2), (2.2, 6.6)): m.box((s * 4.35, (y0 + y1) / 2, 1.6), (1.0, y1 - y0 - .12, 1.8), 'Steel', bevel=.18, taper=(.7, 1)); m.box((s * 4.78, (y0 + y1) / 2, 1.4), (.24, y1 - y0 - 1.0, .4), 'GlowIce', bevel=0)
        for y in (-6.3, -2.2, 2.2, 6.3): m.box((s * 4.3, y, 1.2), (1.3, .6, 2.4), 'Iron', bevel=0, taper=(.8, 1))
        tube(m, [(s * 4.15, -6.2, 1.6), (s * 4.5, -7.5, 4.4), (s * 4.55, -8.0, 7.2), (s * 4.1, -7.5, 10), (s * 2.9, -6.6, 12.4), (s * 1.4, -5.8, 13.8)], [.92, .88, .78, .62, .42, .04], lambda i, j: ('Ice2', 'Ice', 'Ice', 'Ice', 'Snow')[i], 7, None, group='tusk')
        hoop(m, (s * 4.3, -6.8, 3.0), (s * .2, -.6, 1), 1.06, .6, 'Steel', 7); hoop(m, (s * 4.55, -7.85, 6.2), (0, -.1, 1), .98, .45, 'Steel', 7)
        for x, y, l, w, d, c in ((4.5, -5.0, 2.2, .45, (.1, -.2, 1), 'Ice'), (4.2, -4.2, 1.4, .36, (.05, .3, 1), 'GlowIce'), (4.4, 7.4, 2.6, .5, (.05, .35, 1), 'Ice'), (3.7, 8.0, 1.6, .4, (-.2, .5, 1), 'Ice2')): m.crystal((s * x, y, 1.8), (s * d[0], d[1], d[2]), l, w, [c, 'Snow' if c != 'GlowIce' else c], 'Body', sides=5, neck=.5, mirror=False)
        icicles(m, (s * 4.8, -5, .95), (s * 4.8, 5, .95), 6, .7, 3 + s, .22); drift(m, (s * 4.35, 3.8, 2.65), (.6, 1.7, .34), 5, 12, flat=-.2)
    m.crystal((0, -6.4, 11.0), (0, 0, 1), 1.8, .66, ['GlowIce', 'GlowIce'], 'Body', sides=6, neck=.45, mirror=False); m.crystal((0, -6.4, 11.1), (0, 0, -1), 1.4, .66, ['Ice', 'Snow'], 'Body', sides=6, neck=.2, mirror=False)
    n0 = len(m.t); m.box((0, 0, 0), (4.8, .5, 2.7), 'Steel', bevel=.2); m.box((0, -.06, 0), (3.9, .56, 1.8), 'Blue2', bevel=0); flat(m, 'GlowIce', [[(-1.6, -.5), (-1.2, -.5), (-1.2, -.1), (-1.6, -.1)], [(-.9, -.5), (-.5, -.5), (-.5, .2), (-.9, .2)], [(-.2, -.5), (.2, -.5), (.2, .45), (-.2, .45)]], (0, -.34, 0), (0, -1, 0)); flat(m, 'Snow', PAW, (1.15, -.34, 0), (0, -1, 0), k=.7); flat(m, 'GlowIce', PAW, (0, .25, 0), (0, 1, 0), .03, k=1.05)
    m.turn(n0, (-14, 0, 0), (0, -7.8, 5.6)); m.box((0, -7.55, 3.5), (1.3, .9, 2.4), 'Iron', bevel=0, taper=(.7, .8)); drift(m, (0, -7.6, 7.05), (2.3, .55, .36), 4, 13, flat=-.2)

@K.prop(nodes={'Belt': (0, 0, 2.2)})
def mill_3(m):
    """Золото и рубин: алый ковёр на золотой раме с лапами льва, две витые колонны держат арку, над ней солнце с рубиновым сердцем."""
    belt(m, 'Gold', 'Gold2', 'Red2'); drum(m, lambda i, j: ('Gold', 'Gold2')[j % 2], 'Ruby', sides=10)
    for s in (1, -1):
        for y in (-7.55, 7.55): m.cyl((s * 4.8, y, 1.42), (s * 5.05, y, 1.42), .85, .5, 'Gold', 7)
        for y0, y1 in ((-6.4, -2.15), (-2.15, 2.15), (2.15, 6.4)): y = (y0 + y1) / 2; m.box((s * 4.35, y, 1.6), (.86, y1 - y0, 1.3), 'Red2', bevel=0); m.box((s * 4.35, y, 2.42), (1.1, y1 - y0, .44), 'Gold', bevel=.12); m.box((s * 4.35, y, .9), (1.1, y1 - y0, .36), 'Gold2', bevel=0); m.stone((s * 4.78, y, 1.64), (.3, .8, .5), 'Ruby', 5, 11, flat=-9)
        for y in (-6.3, -2.15, 2.15, 6.3): m.box((s * 4.42, y, 1.62), (1.0, .56, 1.3), 'Gold', bevel=0)
        for y in (-5.6, 6.0):
            m.stone((s * 4.35, y, .5), (.72, .9, .62), 'Gold', 7, 11, flat=-.8)
            for t in (-.42, 0, .42): m.stone((s * 4.35 + t, y - .8, .3), (.27, .42, .32), 'Gold2', 3, 8, flat=-.9)
        twist(m, (s * 4.2, -6.7, 2.9), 8.2, .66, ('Gold', 'Ruby', 'Gold'), 6, 7, 26)
        m.lathe([(.7, 0), (1.05, .4), (1.05, .8), (.6, .95)], ['Gold2', 'Gold', 'Gold'], (s * 4.2, -6.7, 11.0), sides=7); m.lathe([(1.0, 0), (.95, .5), (.65, .7)], ['Gold'], (s * 4.2, -6.7, 2.4), sides=7)
        tube(m, [(s * 4.2, -6.7, 11.7), (s * 3.6, -6.7, 12.9), (s * 2.3, -6.7, 13.0), (s * 1.2, -6.7, 12.2)], [.5, .48, .42, .3], 'Gold', 6, None)
    m.cyl((0, -6.35, 12.0), (0, -7.05, 12.0), 1.5, 1.5, 'Gold', 10, .14)
    for y in (-7.05, -6.35): m.stone((0, y, 12.0), (.85, .42, .85), 'Ruby', 5, 15, flat=-9)
    for i in range(9): a = Rt(-100 + i * 25); r = 2.6 if i % 2 == 0 else 2.15; d = A(math.sin(a), 0, math.cos(a)); cone(m, A(0, -6.7, 12) + d * 1.3, A(0, -6.7, 12) + d * r, .42, ('Gold', 'Gold2')[i % 2])
    n0 = len(m.t); m.box((0, 0, 0), (4.4, .6, 2.4), 'Gold', bevel=.2); m.box((0, -.08, 0), (3.6, .6, 1.6), 'Red2', bevel=0); plate(m, 'Glow', PAW, (0, -.38, 0), (0, -1, 0), .12, k=.85); flat(m, 'Glow', PAW, (0, .3, 0), (0, 1, 0), .03, k=1.0)
    for s in (1, -1): m.stone((s * 2.2, -.1, 1.15), (.5, .42, .5), 'Ruby', 4, 11, flat=-9)
    m.turn(n0, (-14, 0, 0), (0, -7.75, 5.5)); m.lathe([(1.0, 0), (.5, .6), (.45, 1.4), (.9, 2.1)], ['Gold', 'Gold2', 'Gold'], (0, -7.6, 2.5), sides=7)

@K.prop(nodes={'Belt': (0, 0, 2.2)})
def mill_4(m):
    """Космос: палуба парит на светящихся соплах, спереди портал из кольца планеты, по кольцу сидят луны, на пульте голограмма галактики."""
    def cleat(y): flat(m, 'GlowIce', [[(-1.0, -.32), (0, .12), (0, .42), (-1.0, -.02)], [(0, .12), (1.0, -.32), (1.0, -.02), (0, .42)]], (0, y, 2.24), (0, 0, 1), .04, up=(0, -1, 0), bone='Belt')
    belt(m, 'Belt', 'Night', 'Night', cleat=cleat); drum(m, lambda i, j: 'Vio' if i in (0, 2) else 'Night', 'GlowIce')
    for s in (1, -1):
        for y0, y1, c in ((-6.6, -2.3, 'Night'), (-2.1, 2.1, 'Vio'), (2.3, 6.6, 'Night')): m.box((s * 4.35, (y0 + y1) / 2, 1.75), (1.1, y1 - y0, 1.5), c, bevel=.2, taper=(.62, 1)); m.box((s * 4.82, (y0 + y1) / 2, 1.5), (.24, y1 - y0 - .9, .36), 'GlowIce', bevel=0)
        for y in (-4.6, 0, 4.6): m.lathe([(.95, .0), (.8, .5), (.55, 1.0)], ['Steel', 'Iron'], (s * 3.9, y, .35), sides=7); m.cyl((s * 3.9, y, 0), (s * 3.9, y, .4), .4, .76, 'GlowIce', 7)
        m.lock([(s * 4.3, 6.6, 1.6), (s * 4.7, 8.8, 2.8), (s * 4.7, 9.0, 5.2)], .9, .24, (1, 0, 0), ['Vio', 'Pink'], 'Body', 'fin', n=3, w0=.9, border=.6, mirror=False)
    N = 18; prof = [(4.0, 0), (4.25, .45), (4.95, .32), (4.95, -.32), (4.25, -.45)]; C = A(0, -6.6, 8.3)   # кольцо-портал
    L = [[C + A(r * math.sin(2 * math.pi * j / N), y, r * math.cos(2 * math.pi * j / N) * 1.05) for j in range(N)] for r, y in prof]
    for i in range(5):
        for j in range(N): k = (j + 1) % N; q = [L[i][j], L[i][k], L[(i + 1) % 5][k], L[(i + 1) % 5][j]]; g = sum(q) / 4; face(m, 'GlowIce' if i in (0, 4) else (('Gold', 'Vio', 'Vio')[j % 3] if i != 2 else 'Night'), q, g - C - unit((g - C) * A(1, 0, 1)) * 4.55, 'ring')
    on = lambda a, y=0: C + A(4.6 * math.sin(Rt(a)), y, 4.8 * math.cos(Rt(a)))
    for a, r, c in ((-52, 1.05, 'Pink'), (42, .8, 'Ice2'), (112, .62, 'Gold')): m.stone(on(a), (r, r, r), c, 3, 18, flat=-9)
    m.lathe([(1.2, -.08), (1.75, 0), (1.2, .08)], ['Glow'], on(-52), (24, 18, 0), 11); m.box((0, -7.0, 2.9), (3.6, 1.6, 1.2), 'Night', bevel=.2, taper=(.8, .8))
    for a, r in ((-18, .6), (12, .85), (76, .55), (-96, .55)): plate(m, 'Glow', star(4, r, r * .32), on(a, -.36), (0, -1, 0), .14)
    m.lathe([(.4, 0), (1.9, .5), (2.1, .75), (1.7, .7), (0, .55)], ['Vio', 'Steel', 'GlowIce', 'Night'], (0, -7.8, 4.0), (-24, 0, 0), 11); m.lathe([(.5, 0), (.4, 1.4)], ['Steel'], (0, -7.6, 3.0), sides=6)
    for s in range(3):
        for i in range(3): t = s * 2.094 + i * .55; r = .42 + i * .42; u = lambda t, r: (r * math.cos(t), r * math.sin(t)); w = .26 - i * .05; plate(m, ('Pink', 'Pink', 'Vio')[i], [[u(t, r - w), u(t + .6, r + .42 - w), u(t + .6, r + .42 + w), u(t, r + w)]], (0, -8.15, 4.85), (0, -.42, 1), .16, up=(0, 1, .4))
    m.stone((0, -8.2, 5.2), (.5, .5, .5), 'GlowIce', 4, 14, flat=-9)

def flat(m, color, polys, o, n, h=.05, up=(0, 0, 1), k=1.0, bone='Body'):
    """Рисунок без толщины: плоские многоугольники на высоте h над плоскостью (o, n)."""
    N = unit(A(*n)); X = unit(np.cross(A(*up), N)); Y = np.cross(N, X); O = A(*o) + N * h
    for q in polys: face(m, color, [O + X * p[0] * k + Y * p[1] * k for p in q], N, 'mark', bone)

def twist(m, at, h, r, colors, sides=6, n=6, turn=30, tilt=(0, 0, 0)):
    """Витая колонна: грани уходят винтом, цвета чередуются по граням."""
    R = rotm(*tilt); G = [[A(*at) + R @ A(r * (1 + .06 * (i % 2)) * math.cos(2 * math.pi * j / sides + Rt(turn) * i), r * (1 + .06 * (i % 2)) * math.sin(2 * math.pi * j / sides + Rt(turn) * i), h * i / n) for j in range(sides)] for i in range(n + 1)]
    for i in range(n):
        for j in range(sides): k = (j + 1) % sides; q = [G[i][j], G[i][k], G[i + 1][k], G[i + 1][j]]; face(m, colors[j % len(colors)], q, sum(q) / 4 - sum(G[i] + G[i + 1]) / (2 * sides), 'twist')

@K.prop(nodes={'FlagL': (29.9, 0, 42), 'FlagR': (-29.9, 0, 42), 'LampL': (13.5, -1.2, 26.8), 'LampR': (-13.5, -1.2, 26.8)})
def start_gate(m):
    """Ворота старта: две связки брёвен на каменных пятах, двойная перекладина с клетками финишной ленты, посередине голова оленя смотрит и в лагерь, и на трассу,
    рога на всю ширину ворот, на рогах снег и фонари. Проём 48 x 26."""
    for s in (1, -1):
        for i, (x, y, h, r, c) in enumerate(((26.6, -1.6, 34, 2.1, 'Log2'), (26.9, 1.9, 33, 2.0, 'Log'), (30.0, 0, 36.5, 2.3, 'Log'))): tube(m, [(s * (x + .6), y * 1.25, 0), (s * (x + .3), y * 1.1, 9), (s * x, y, 18), (s * (x - .2), y, 27), (s * (x - .3), y, h)], [r * 1.12, r, r * .96, r * .95, r * .92], c, 8, 'End'); drift(m, (s * (x - .3), y, h + .1), (r * 1.15, r * 1.15, 1.0), i + 3, 13, flat=-.3)
        for z in (8, 20): tube(m, [(s * 28.1, 0, z), (s * 28.1, 0, z + 1.9)], [5.0, 4.9], 'Rope', 9, 'Rope')
        for i, (x, y, r) in enumerate(((25.6, -3.4, 2.3), (30.6, -3.6, 2.9), (33.2, .4, 2.7), (30.4, 3.8, 2.8), (25.7, 3.5, 2.2))): m.stone((s * x if x > 25.7 else s * 26.2, y, .8), (r, r * .9, r * .95), 'Stone', i * 3 + 2, 16, rot=(0, 0, i * 40), flat=-.5, top='Snow', topn=.7)
        # вымпел с лапой и флаг
        m.box((s * 28.1, -4.6, 21.6), (4.6, .8, .8), 'Dark', bevel=.14)
        for y0, z0, z1, w in ((-5.0, 21.4, 17.5, 2.0), (-5.05, 17.5, 13.6, 2.0)): m.box((s * 28.1, y0, (z0 + z1) / 2), (w * 2, .3, z0 - z1), 'Red', bevel=0)
        for q in (-1, 1): m.faces([(s * 28.1 + q * 2.0, -5.2, 13.6), (s * 28.1, -5.2, 13.6), (s * 28.1 + q * 1.2, -5.2, 11.6), (s * 28.1 + q * 2.0, -4.9, 13.6), (s * 28.1, -4.9, 13.6), (s * 28.1 + q * 1.2, -4.9, 11.6)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], 'Red')
        plate(m, 'Snow', PAW, (s * 28.1, -5.2, 17.3), (0, -1, 0), .22, k=1.7)
        log(m, (s * 29.5, 0, 35), (s * 29.5, 0, 45), .42, 'Dark', 0, sides=6); m.stone((s * 29.5, 0, 45.2), (.8, .8, .8), 'Gold', 2, 12, flat=-9)
        for k in range(3): pennant(m, (s * 29.9, 0, 44.4), s, k, 'FlagL' if s > 0 else 'FlagR')
    # перекладина
    for z, x, r, c in ((28.6, 33.5, 1.9, 'Log'), (36.2, 32.5, 1.7, 'Log2')): tube(m, [(-x + 2 * x * i / 8, 0, z + .8 * math.sin(math.pi * i / 8)) for i in range(9)], r, c, 8, 'End', snow=.85 if z > 30 else None)
    for x in range(-20, 21, 5):
        for y in (-1, 1):
            for dz in (0, 1):
                z = 31.2 + dz * 2.1 + .8 * math.cos(x / 33 * math.pi / 2); c = ('Snow', 'Blue2')[(x // 5 + dz) % 2]; m.box((x, y * 1.0, z + .5), (4.9, .5, 2.05), c, bevel=0)
    for i, (a, b) in enumerate(((-23, -12), (12, 23))): quilt(m, lambda u, v, a=a, b=b: (a + (b - a) * u, -1.7 + 3.4 * v, 38.1), (0, 0, 1), 4, 2, 1.5, seed=i + 2, hang=.8)
    icicles(m, (-22, -1.2, 27.6), (22, -1.2, 27.6), 15, 2.6, 4, .5)
    for s in (1, -1): lantern(m, (s * 13.5, -1.2, 26.8), 'LampL' if s > 0 else 'LampR', 1.7)
    # олень: голова на обе стороны, рога общие
    for r in (0, 180): n0 = len(m.t); beast(m, 'stag', (0, 0, 0), wood='Log2', mane='Red', k=1); m.turn(n0, (0, 0, r), (0, -2.0 if r == 0 else 2.0, 37.2), 4.6)
    m.stone((0, 0, 37.4), (4.4, 3.4, 5.6), 'Log', 5, 24, flat=-.8)
    for s in (1, -1):
        B = [(s * 2.2, 0, 41.5), (s * 5.5, .6, 45.5), (s * 11.5, .4, 46.5), (s * 17.5, 0, 48.5), (s * 21, 0, 54)]; tube(m, B, [1.35, 1.25, 1.1, .9, .06], lambda i, j: 'Cream' if i == 3 else 'End', 7, None, group='horn')
        for p, d, l, r in (((3.8, .3, 43.6), (-.05, -.35, 1), 7, .85), ((8.6, .5, 46), (.12, 0, 1), 8.5, .9), ((13.0, .3, 46.9), (.25, 0, 1), 7, .8), ((16.8, 0, 48.2), (.9, 0, .25), 5, .7), ((6.0, .5, 45.6), (.35, -1, .1), 4.2, .7)): p = A(s * p[0], p[1], p[2]); d = unit(A(s * d[0], d[1], d[2])); tube(m, [p, p + d * l * .5 + A(s * .5, 0, 0), p + d * l + A(s * -.2, 0, .6)], [r, r * .72, .05], lambda i, j: ('End', 'Cream')[i], 6, None, group='horn')
        for x, z, a in ((9.5, 47.3, 2.4), (15, 48.4, 2.0)): drift(m, (s * x, .3, z), (a, 1.1, .7), int(x), 12, flat=-.3)

def pennant(m, at, s, k, bone, w=2.6, h=4.2, colors=('Red', 'Red2', 'Red'), y=.12):
    """Полотнище флага кусками k = 0, 1, 2 с раздвоенным концом, тянется в сторону s по X."""
    f = lambda u, v: A(at[0] + s * u * w, at[1] + .45 * math.sin(u * 2.1) * u, at[2] - v * (h - .35 * u) - .25 * u); parts = [[f(k, 0), f(k + 1, 0), f(k + 1, 1), f(k, 1)]] if k < 2 else [[f(2, 0), f(3.1, -.05), f(2.5, .5)], [f(2, 0), f(2.5, .5), f(2, 1)], [f(2.5, .5), f(3.1, 1.05), f(2, 1)]]
    for q in parts: face(m, colors[k], [p - A(0, y, 0) for p in q], A(0, -1, 0), 'flag', bone); face(m, colors[k], [p + A(0, y, 0) for p in q], A(0, 1, 0), 'flag', bone)

def lantern(m, at, node, k=1.0, glow='Glow', frame='Iron'):
    """Подвесной фонарь под точкой at: колпак, свет, донце, прутья."""
    x, y, z = at; b = dict(bone=node); m.cyl((x, y, z), (x, y, z - .4 * k), .08 * k, .08 * k, frame, 4, **b); m.lathe([(.12 * k, .42 * k), (.66 * k, 0), (.5 * k, -.12 * k)], [frame], (x, y, z - .72 * k), sides=6, **b); m.lathe([(.36 * k, -1.0 * k), (.44 * k, -.5 * k), (.38 * k, -.05 * k)], [glow], (x, y, z - .76 * k), sides=6, **b); m.lathe([(.28 * k, -.24 * k), (.54 * k, -.12 * k), (.5 * k, .02 * k)], [frame], (x, y, z - 1.72 * k), sides=6, **b)
    for i in range(3): a = i * 2 * math.pi / 3 + .5; c, d = .46 * k * math.cos(a), .46 * k * math.sin(a); m.beam((x + c, y + d, z - .8 * k), (x + c, y + d, z - 1.78 * k), .12 * k, .12 * k, frame, up=(1, 0, 0), bevel=0, **b)

def bulb(m, p, r, c, bone='Body'):
    """Огонёк, шляпка гвоздя, бусина: восьмигранник."""
    p = A(*p); X = [A(r, 0, 0), A(0, r, 0), A(-r, 0, 0), A(0, -r, 0)]
    for z in (r * 1.15, -r * 1.15):
        for i in range(4): a, b = X[i], X[(i + 1) % 4]; face(m, c, [p + a, p + b, p + A(0, 0, z)], a + b + A(0, 0, z), 'bulb', bone)

def garland(m, a, b, sag, n=6, r=.5, seed=1, bulbs=True):
    """Еловая гирлянда с огоньками и красными бусинами от a до b."""
    a, b = A(*a), A(*b); P = [a + (b - a) * i / n - A(0, 0, sag * (1 - (2 * i / n - 1) ** 2)) for i in range(n + 1)]; tube(m, P, [r * (1.15 if i % 2 else .8) for i in range(n + 1)], 'Pine', 5, None, group='garland'); out = unit(np.cross(b - a, A(0, 0, 1))); out = out if out[1] < 0 else -out
    for i in range(n): p = (P[i] + P[i + 1]) / 2; bulb(m, p + out * r * .9 - A(0, 0, r * .4), r * .62, ('Glow', 'Red')[i % 2]) if bulbs else None

def wall(m, c, d, out, rows, r, seg=2, colors=('Log', 'Log2'), caps=True):
    """Сруб: ряды бревён [(высота, полуширина)] вдоль d от точки c, наружу out. Рисуются только видимые грани."""
    c, d, out = A(*c), unit(A(*d)), unit(A(*out)); T = [Rt(t) for t in (-85, -30, 30, 85)]
    for i, (z, hw) in enumerate(rows):
        G = [[c + d * hw * (2 * k / seg - 1) + out * r * math.cos(t) + A(0, 0, z + r * math.sin(t)) for t in T] for k in range(seg + 1)]
        for k in range(seg):
            for j in range(3): q = [G[k][j], G[k][j + 1], G[k + 1][j + 1], G[k + 1][j]]; face(m, colors[i % 2], q, out * math.cos((T[j] + T[j + 1]) / 2) + A(0, 0, math.sin((T[j] + T[j + 1]) / 2)), 'wall')
        if caps: face(m, 'End', G[0], -d, 'wall'); face(m, 'End', G[-1], d, 'wall')

def stubs(m, at, d, zs, r, l=1.5, c='Log'):
    """Торцы венцов на углу сруба."""
    for i, z in enumerate(zs): p = A(at[0], at[1], z); tube(m, [p, p + unit(A(*d)) * (l + .35 * (i % 2))], r, c, 6, None, group='stub'); q = p + unit(A(*d)) * (l + .35 * (i % 2)); X = unit(np.cross(A(*d), A(0, 0, 1))); face(m, 'End', [q + (X * math.cos(math.pi * (j + .5) / 3) + A(0, 0, 1) * math.sin(math.pi * (j + .5) / 3)) * r * 1.02 for j in range(6)], A(*d), 'stub')

def window(m, at, face_, w, h, shut='Red', trim='Cream', snow=True):
    """Окно со светом, переплётом, ставнями и снегом на подоконнике. face_: угол стены (0 смотрит в -Y)."""
    n0 = len(m.t); t = .42; flat(m, 'Glow', [[(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]], (0, 0, 0), (0, -1, 0), .15); m.box((0, -.2, 0), (t * .8, .4, h), trim, bevel=0); m.box((0, -.2, h * .08), (w, .4, t * .8), trim, bevel=0)
    m.box((0, -.25, h / 2 + .2), (w + 1.2, .9, .7), trim, bevel=0); m.box((0, -.35, -h / 2 - .2), (w + 1.2, 1.2, .6), trim, bevel=0)
    for s in (1, -1):
        m.box((s * (w / 2 + .15), -.22, 0), (.5, .6, h), trim, bevel=0)
        if shut: m.box((s * (w / 2 + .5 + w * .2), -.3, 0), (w * .4, .4, h * .98), shut, rot=(0, 0, -s * 12), bevel=0); flat(m, 'Cream', [[(0, .7), (.45, 0), (0, -.7), (-.45, 0)]], (s * (w / 2 + .5 + w * .2), -.52, 0), (s * -.2, -1, 0), .03)
    if snow: drift(m, (0, -.55, -h / 2 + .08), (w * .55, .62, .55), 3, 7); drift(m, (.2, -.3, h / 2 + .52), (w * .62, .55, .55), 5, 7)
    m.turn(n0, (0, 0, face_), at)

@K.prop
def lodge(m):
    """Большой дом каюров: высокий зал коньком вперёд и два низких крыла, крыша прогнута под снегом, как спина спящего зверя. На фасаде горит окно-лапа,
    на коньке резной волк, крыльцо на витых столбах с гирляндой, каменная труба, поленница. Высота 44."""
    r = 1.3; P2 = 2.42; z = lambda k: 2.8 + r + P2 * k; hw = lambda h: min(13.0, 17.6 * (35.6 - h) / 21.5 - 1.8)
    m.box((0, 0, 1.4), (28.5, 30.5, 2.8), 'Stone2', bevel=0)
    for s in (1, -1): m.box((s * 19.5, .5, 1.2), (14.5, 21.5, 2.4), 'Stone2', bevel=0)
    for i, x in enumerate((-12.4, -9.4, 9.4, -24.5, -19.5, 16.5, 20.5, 24.7)): m.stone((x, -15.2 if abs(x) < 14 else -10.2, 1.2), (2.1, 1.0, 1.6), 'Stone', i, 11, flat=-.8)
    wall(m, (0, -14, 0), (1, 0, 0), (0, -1, 0), [(z(k), hw(z(k))) for k in range(13)], r, 4); wall(m, (0, 14, 0), (1, 0, 0), (0, 1, 0), [(z(k), hw(z(k))) for k in range(13)], r, 1, caps=False)
    for s in (1, -1):
        stubs(m, (s * 13.1, -14), (0, -1, 0), [z(k) for k in range(6)], r * .98); wall(m, (s * 13, -11.5, 0), (0, 1, 0), (s, 0, 0), [(z(k), 2.6) for k in range(4, 6)], r, 1, caps=False)
        wall(m, (s * 19, -9.4, 0), (1, 0, 0), (0, -1, 0), [(z(k) - .4, 6.6) for k in range(4)], r, 2, ('Log2', 'Log'), False); wall(m, (s * 19, 10.4, 0), (1, 0, 0), (0, 1, 0), [(z(k) - .4, 6.6) for k in range(4)], r, 1, ('Log2', 'Log'), False)
        wall(m, (s * 25.6, .5, 0), (0, 1, 0), (s, 0, 0), [(z(k) - .4, 9.9 if k < 4 else 11.6 * (23 - z(k)) / 11 - .8) for k in range(8)], r, 2, ('Log2', 'Log'), False); stubs(m, (s * 25.7, -9.3), (0, -1, 0), [z(k) - .4 for k in range(4)], r * .95, 1.3, 'Log2')
        window(m, (s * 19.4, -10.9, 8.4), 0, 4.4, 4.6, 'Blue' if s < 0 else 'Red'); window(m, (s * 27.1, .5, 8.6), s * 90, 4.4, 4.6, 'Red' if s < 0 else 'Blue', snow=False)
        zr = lambda u: 35.4 + 2.6 * (2 * u - 1) ** 2   # крыша зала: прогиб вдоль конька и плавный вынос у карниза
        quilt(m, lambda u, v, s=s: (s * (17.8 * v + .1), -18.4 + 36.4 * u, zr(u) - (zr(u) - 13.6) * v ** .9 + 1.0 * v ** 5), (s * .77, 0, .64), 7, 4, 2.0, seed=4 + s, puff=.75, hang=1.7, skirt='Dark')
        for y, c in ((-17.6, 'Red'), (17.2, 'Dark')): m.beam((-s * 1.6, y, 38.6), (s * 17.2, y, 13.4), 1.3, 2.4, c, up=(s * .77, 0, .64), bevel=0)
        icicles(m, (s * 17.6, -17.6, 13.4), (s * 17.6, -8, 13.2), 6, 3.2, 5 + s, .5)
        zw = lambda u: 23.4 + 1.2 * u ** 2   # крыша крыла и слуховое окно
        for t in (1, -1): quilt(m, lambda u, v, s=s, t=t: (s * (9 + 20.0 * u), .5 - t * 13.0 * v, zw(u) - (zw(u) - 11.2) * v ** .92 + .8 * v ** 5), (0, -t * .68, .73), 4, 3, 1.7, seed=8 + s * 2 + t, puff=.55, hang=1.4, skirt='Dark'); m.beam((s * 28.2, .5 + t * 1.0, 26.2), (s * 28.2, .5 - t * 12.6, 11.4), 1.1, 2.0, 'Blue2', up=(0, -t * .68, .73), bevel=0)
        ridge(m, [(s * x, .5, h) for x, h in ((8, 24.7), (15, 24.9), (22, 25.2), (29.4, 26.0))], 1.5); icicles(m, (s * 14, -12.4, 11.0), (s * 28, -12.4, 11.0), 8, 2.6, 7 + s, .45)
        n0 = len(m.t); m.faces([(-2.3, -2.5, -2.2), (2.3, -2.5, -2.2), (2.3, -2.5, 2.2), (0, -2.5, 4.8), (-2.3, -2.5, 2.2), (-2.3, 2.5, -2.2), (2.3, 2.5, -2.2), (2.3, 2.5, 2.2), (0, 2.5, 4.8), (-2.3, 2.5, 2.2)], [(0, 1, 2, 3, 4), (1, 6, 7, 2), (0, 5, 9, 4)], 'Log2'); window(m, (0, -2.6, .3), 0, 2.6, 2.8, None, snow=False)
        for t in (1, -1): quilt(m, lambda u, v, t=t: (t * 3.5 * v, -3.6 + 7.6 * u, 5.2 - 3.6 * v), (t * .7, 0, .7), 2, 2, 1.0, seed=3 + t, puff=.2, hang=.7, skirt='Dark')
        m.turn(n0, at=(s * 19.8, -7.6, 16.6))
    ridge(m, [(0, -18.8 + 37.2 * u, 36.9 + 2.6 * (2 * u - 1) ** 2) for u in np.linspace(.06, 1, 7)], 1.9)
    m.cyl((0, -14.8, 24.8), (0, -15.9, 24.8), 5.0, 4.8, 'Red', 14, .3); flat(m, 'Night', [ngon(14, 4.1)], (0, -15.9, 24.8), (0, -1, 0), .06); plate(m, 'Glow', PAW, (0, -15.9, 24.7), (0, -1, 0), .3, k=3.7)   # окно-лапа
    drift(m, (0, -15.6, 29.5), (3.4, 1.0, 1.1), 6)
    for i in range(3): m.box((0, -18.6 - i * 1.5, 2.3 - i * .8), (12.6 + i * 1.4, 8 - i * .4, .8), ('Log2', 'Log')[i % 2], bevel=0)   # крыльцо
    for s in (1, -1):
        twist(m, (s * 5.4, -20.4, 2.6), 10.0, .95, ('Log2', 'Log', 'End'), 6, 5, 28); m.box((s * 5.4, -20.4, 3.2), (2.6, 2.6, 1.2), 'Red', bevel=0); m.box((s * 5.4, -20.4, 12.7), (2.6, 2.6, .9), 'Red', bevel=0); log(m, (s * 5.4, -23.0, 13.6), (s * 5.4, -14, 13.6), .8, 'Log2', 0, sides=5)
        quilt(m, lambda u, v, s=s: (s * 8.4 * v, -23.6 + 9.4 * u, 19.0 + 1.0 * (1 - u) - 6.0 * v ** .9), (s * .58, 0, .8), 3, 3, 1.5, seed=12 + s, puff=.45, hang=1.2, skirt='Dark'); m.beam((-s * .9, -23.2, 20.4), (s * 8.2, -23.2, 13.4), 1.0, 1.7, 'Red', up=(s * .58, 0, .8), bevel=0)
        lamp(m, (s * 5.4, -22.6, 12.9), 1.6); garland(m, (0, -23.7, 18.2), (s * 7.6, -23.7, 13.0), -.3, 4, .66)
    ridge(m, [(0, -23.4, 21.3), (0, -19, 20.9), (0, -14.4, 20.4)], 1.2); plate(m, 'End', [[(-6.6, -.6), (6.6, -.6), (0, 4.4)]], (0, -22.4, 14.4), (0, -1, 0), .2, inset=.96); plate(m, 'Gold', star(5, 1.4, .62), (0, -22.6, 15.9), (0, -1, 0), .3)
    for x, c in ((-2.0, 'Log2'), (0, 'Log'), (2.0, 'Log2')): m.box((x, -15.9, 8.0), (1.9, .8, 9.6), c, bevel=0)
    for zz in (5.2, 11.2): m.box((0, -16.35, zz), (6.0, .3, .7), 'Iron', bevel=0)
    for x in (3.5, -3.5): m.box((x, -15.8, 7.9), (1.0, 1.4, 10.4), 'Red', bevel=0)
    m.box((0, -15.8, 13.2), (8.6, 1.5, 1.1), 'Red', bevel=0); flat(m, 'Glow', [ngon(8, 1.25)], (0, -16.3, 8.6), (0, -1, 0), .1); m.box((0, -16.4, 8.6), (2.6, .2, .3), 'Iron', bevel=0); m.box((0, -16.4, 8.6), (.3, .2, 2.6), 'Iron', bevel=0); bulb(m, (2.0, -16.5, 6.6), .45, 'Gold')
    for zz, w, c, x in ((27, 5.8, 'Stone', 8.2), (33.5, 5.0, 'Stone2', 7.9), (39, 4.4, 'Stone', 8.4)): m.box((x, 5, zz), (w, w, 7.2), c, rot=(0, (x - 8.1) * 14, 0), bevel=.4)   # труба
    m.box((8.6, 5, 42.4), (5.8, 5.8, 1.4), 'Stone2', bevel=0); m.box((8.6, 5, 43.2), (2.8, 2.8, .5), 'GlowFire', bevel=0); drift(m, (9.9, 6.6, 43.0), (2.2, 1.5, 1.1), 4); drift(m, (7.2, 3.4, 43.0), (1.6, 1.3, 1.0), 6)
    beast(m, 'wolf', (0, -19.0, 38.6), (-6, 0, 0), 3.0, wood='Log2', mane='Blue'); tube(m, [(0, -18, 37.4), (0, -14.5, 37.4)], [2.4, 1.5], 'Blue', 7, None); tube(m, [(0, 16.5, 38.6), (0, 19.0, 40.0), (0, 20.4, 42.4), (0, 18.8, 44.4)], [1.6, 1.4, 1.0, .1], lambda i, j: ('Log2', 'Log2', 'Blue')[i], 6, None)
    for i, (x, zz) in enumerate(((10.2, 3.7), (12.2, 3.7), (14.2, 3.7), (11.2, 5.4), (13.2, 5.4), (12.2, 7.1))): tube(m, [(x, -19.6, zz), (x, -15.6, zz)], .98, ('Log', 'Log2', 'Dark')[i % 3], 6, 'End')   # поленница
    m.box((12.2, -17.6, 2.4), (7.4, 4.4, .7), 'Dark', bevel=0); drift(m, (12.2, -17.6, 7.7), (1.7, 2.3, 1.0), 6)
    for x, y, a, b, c, s in ((-23.5, -13.2, 5.6, 3.4, 3.2, 1), (22.5, -13.4, 6.4, 3.4, 2.8, 2), (-12.6, -17.4, 4.2, 3.2, 3.4, 3), (29.2, 1, 3.0, 9, 3.4, 4), (-29.2, 2, 3.0, 9, 3.6, 5), (0, 16.4, 14, 3.2, 3.4, 6), (20, 13, 8, 3, 3.2, 7), (-20, 13, 8, 3, 3.0, 8), (17.6, -18.6, 3.0, 2.5, 2.2, 9)): drift(m, (x, y, 0), (a, b, c), s)

@K.prop
def cave(m):
    """Пещера короля йети сама похожа на йети: проём 34 x 30 это пасть с ледяными клыками, над ней насупленные брови из скал и прищуренные глаза,
    по бокам завитые рога, на темени корона из льда. Внутри синяя глубина и светящиеся друзы."""
    N = 24; rnd = np.random.default_rng(12); sg = lambda v, p: math.copysign(abs(v) ** p, v)
    def ring(y, w, h, jit=0, zb=-1.0): return [A(w * sg(math.cos(math.pi * (1 - i / N)), .72) + (rnd.uniform(-jit, jit) if 0 < i < N else 0), y + (rnd.uniform(-jit, jit) * .8), max(zb, h * math.sin(math.pi * i / N) ** .72 + (rnd.uniform(-jit, jit) if 0 < i < N else zb))) for i in range(N + 1)]
    R = [ring(25, 8, 13), ring(16, 13, 22, .8), ring(7, 16.2, 28.6, .6), ring(-1.5, 17.6, 30.6, .3), ring(-5.2, 20.6, 34.2, .8), ring(-3.0, 26.5, 40.5, 1.6), ring(5, 31, 46.5, 2.2), ring(15, 31, 44, 3.0), ring(25, 26, 34, 3.0), ring(31, 15, 20, 2.0), ring(33, 4, 6, .5)]
    def col(i, c, n):
        if i < 3: return ('Night', 'Ice3', 'Ice2')[i]
        if n[2] > .5 and i > 3: return 'Snow'
        return 'Ice' if i == 3 else (('Rock', 'Rock2', 'Rock')[int(c[0] * 3 + c[2]) % 3] if i > 4 else ('Ice2', 'Ice')[int(c[0] + c[2]) % 2])
    for i in range(len(R) - 1):
        for j in range(N):
            a, b, c, d = R[i][j], R[i][j + 1], R[i + 1][j + 1], R[i + 1][j]; mid = (a + b + c + d) / 4; o = (A(0, 0, 10) - mid) * A(1, 0, 1) if i < 3 else (A(0, -1, 0) * 12 + (A(0, 0, 10) - mid) * A(.4, 0, .4) if i == 3 else (mid - A(0, 12, 6)))
            for t in (((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d))): n = unit(np.cross(t[1] - t[0], t[2] - t[0])); n = n if n @ o > 0 else -n; face(m, col(i, sum(t) / 3, n), list(t), o, 'rockface')
    face(m, 'Night', R[0], A(0, -1, 0)); m.box((0, 10, -.3), (32, 30, .8), 'Snow2', bevel=0)
    for s in (1, -1):
        tube(m, [(s * x, y, z) for x, y, z in ((16, 4, 37), (23.5, 3, 45), (32, 1, 47), (39.5, -3, 41.5), (41.5, -7, 32.5), (37, -10, 25.5), (30.5, -11, 26), (28.5, -11, 31.5), (32, -11.5, 34.5))], [6.0, 5.7, 5.3, 4.8, 4.2, 3.5, 2.7, 1.7, .2], lambda i, j: ('Night', 'Ice3', 'Night', 'Ice3', 'Night', 'Ice3', 'Ice', 'Snow')[i], 8, None, group='horn')
        M = lambda q, s=s: [(x * s, y) for x, y in q][::s]
        plate(m, 'Night', [M([(-4.6, -1.6), (1.0, -3.0), (5.6, .2), (4.8, 3.2), (-3.2, 2.0)])], (s * 9.8, -5.6, 37.2), (s * .12, -1, .3), .9, inset=.95); plate(m, 'GlowIce', [M([(-3.6, -1.0), (1.0, -2.2), (4.5, .3), (4.0, 2.2), (-2.2, 1.0)])], (s * 9.8, -5.9, 37.2), (s * .12, -1, .3), 1.3, inset=.9); plate(m, 'Night', [M([(.2, -1.7), (1.2, -.2), (.6, 1.6), (-.4, -.1)])], (s * 9.8, -5.9, 37.2), (s * .12, -1, .3), 1.7, inset=.9)
        m.stone((s * 11.4, -5.4, 42.6), (9.0, 4.6, 2.9), 'Rock2', 7, 20, rot=(-14, -s * 18, 0), flat=-.9, top='Snow', topn=.45); m.stone((s * 2.4, -5.8, 38.6), (3.2, 3.2, 3.0), 'Rock', 5, 16, flat=-.9, top='Snow', topn=.6)
        for x, y, z, l, w, lean in ((12.6, -4.6, 31.0, 11.5, 2.5, .06), (6.6, -4.9, 33.4, 6.5, 1.7, 0), (2.2, -4.9, 34.2, 4.4, 1.3, 0)): m.crystal((s * x, y, z), (s * lean, -.06, -1), l, w, ['Ice', 'Snow'], 'Body', sides=6, neck=.35, mirror=False)
        for x, y, l, w, lean in ((17.6, -7.0, 12, 2.7, -.1), (21.8, -7.6, 7.5, 2.1, .12), (13.6, -7.0, 5.0, 1.6, -.05)): m.crystal((s * x, y, -.5), (s * lean, -.1, 1), l, w, ['Ice', 'Snow'], 'Body', sides=6, neck=.4, mirror=False)
        for x, y, l, w, d, c in ((13, 9, 10, 1.9, (-.35, -.3, 1), 'GlowIce'), (13.5, 13, 6.5, 1.6, (-.8, -.2, .8), 'Ice'), (11, 16, 8, 1.7, (-.3, -.4, 1), 'GlowIce'), (15, 5, 5, 1.4, (-.6, -.6, .7), 'Ice2')): m.crystal((s * x, y, 0), (s * d[0], d[1], d[2]), l, w, [c, 'Snow' if c != 'GlowIce' else c], 'Body', sides=5, neck=.45, mirror=False)
        for x, y, z, a, b, c, q in ((29, -7, 2, 6.5, 5, 6.5, 3), (36, 1, 2, 5.5, 6, 5, 8), (25.5, -11, .8, 4, 3.4, 3.4, 11), (33, 14, 2, 6, 9, 9, 14), (24, 27, 2, 7, 6, 8, 17)): m.stone((s * x, y, z), (a, b, c), ('Rock', 'Rock2')[q % 2], q, 18, rot=(0, 0, q * 30), flat=-.4, top='Snow', topn=.5)
        for x, y, a, b, c, q in ((21.5, -13.5, 6, 3, 2.6, 2), (33.5, -10.5, 7, 4, 3.4, 5), (12, 31, 9, 5, 5, 7)): drift(m, (s * x, y, 0), (a, b, c), q)
    for x, l, w, c, y in ((0, 16, 2.9, 'GlowIce', 6), (-6.5, 12.5, 2.5, 'Ice', 7), (6.5, 12.5, 2.5, 'Ice', 7), (-12.5, 9.5, 2.3, 'Ice2', 9), (12.5, 9.5, 2.3, 'Ice2', 9)): m.crystal((x, y, 43.5 - abs(x) * .16), (x * .035, .05, 1), l, w, [c, 'Snow' if c != 'GlowIce' else c], 'Body', sides=6, neck=.5, mirror=False)
    icicles(m, (-15, -3.2, 30.4), (15, -3.2, 33), 9, 3.0, 6, .7)

DIG = {'1': [((-.3, .55), (.08, .9)), ((.05, .95), (.05, -.9)), ((-.4, -.9), (.5, -.9))], '2': [((-.5, .5), (-.25, .85)), ((-.3, .88), (.3, .88)), ((.3, .88), (.5, .4)), ((.5, .45), (-.5, -.85)), ((-.55, -.88), (.6, -.88))], '3': [((-.5, .88), (.45, .88)), ((.45, .9), (0, .15)), ((-.05, .15), (.45, -.1)), ((.48, -.05), (.4, -.65)), ((.42, -.6), (-.1, -.92)), ((-.05, -.92), (-.52, -.6))]}
def digit(m, ch, color, at, n, k, h=.3, w=.2):
    """Цифра из толстых штрихов."""
    for a, b in DIG[ch]: a, b = np.array(a), np.array(b); d = unit(b - a); q = np.array((-d[1], d[0])) * w; a, b = a - d * w * .5, b + d * w * .5; plate(m, color, [[a - q, b - q, b + q, a + q]], at, n, h, k=k, inset=.9)

@K.prop
def podium(m):
    """Пьедестал 1-2-3 из трёх великанских пней: кора, корни в снегу, на срезах годовые кольца, у каждого своя лента и цифра. За первым местом резное солнце с флагами.
    Верх ровный: середина 6, левая 4,2, правая 3, на каждом свободно 8 x 8."""
    for x, h, c, c2, ch in ((0, 6.0, 'Gold', 'Gold2', '1'), (-8.6, 4.2, 'Steel', 'Iron', '2'), (8.6, 3.0, 'Gold2', 'Red2', '3')):
        n = 16; sq = lambda r, j: (lambda t: A(math.copysign(abs(math.cos(t)) ** .42, math.cos(t)) * r, math.copysign(abs(math.sin(t)) ** .42, math.sin(t)) * r))(2 * math.pi * (j + .5) / n); G = []; f = 4.28 if x else 4.45
        for z, r, w in ((0, f + .5, .6), (h * .3, f + .05, .22), (h - .62, f, .12), (h - .56, f + .16, 0), (h - .06, f + .16, 0), (h, f - .02, 0)): G.append([A(x, 0, z) + A(*(sq(r * (1 + w * .22 * (1 if j % 2 else -1)), j)), 0) for j in range(n)])
        for i in range(5):
            for j in range(n): k = (j + 1) % n; q = [G[i][j], G[i][k], G[i + 1][k], G[i + 1][j]]; face(m, c if i > 1 else ('Log2', 'Log', 'Log2', 'Dark')[j % 4], q, (sum(q) / 4 - A(x, 0, sum(q)[2] / 4)) * (0 if i == 4 else 1) + A(0, 0, 1 if i == 4 else .2), 'stump')
        rings = [G[5]] + [[A(x, 0, h) + (p - A(x, 0, h)) * s for p in G[5]] for s in (.88, .6, .54, .26)]
        for i, col in enumerate((c2, 'End', 'Log2', 'End')):
            for j in range(n): k = (j + 1) % n; face(m, col, [rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]], A(0, 0, 1), 'top')
        face(m, 'Log2', rings[4], A(0, 0, 1), 'top'); R = min(2.2, h * .45); zc = h * .5 - .15
        m.cyl((x, -4.1, zc), (x, -4.95, zc), R, R * .95, c, 12, .16); m.cyl((x, -4.8, zc), (x, -5.05, zc), R * .8, R * .8, 'Red2' if ch != '2' else 'Blue2', 12); digit(m, ch, 'Snow', (x, -5.05, zc), (0, -1, 0), R * .62, .25, .24)
    for i in range(9): a = Rt(-80 + i * 20); d = A(math.sin(a), 0, math.cos(a)); q = A(d[2], 0, -d[0]); m.faces([A(0, 5.2 + y, 7.0) + v for y in (-.35, .35) for v in (d * 4.2 - q * 1.1, d * 4.2 + q * 1.1, d * (8.8 if i % 2 == 0 else 7.2))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], ('Gold', 'Gold2')[i % 2])   # солнце
    m.cyl((0, 4.75, 7.0), (0, 5.65, 7.0), 4.9, 4.9, 'Log2', 14, .2); m.cyl((0, 4.6, 7.0), (0, 4.9, 7.0), 4.1, 4.1, 'Red', 14); plate(m, 'Gold', PAW, (0, 4.6, 8.8), (0, -1, 0), .3, k=1.9); flat(m, 'Gold', PAW, (0, 5.65, 7.6), (0, 1, 0), .05, k=2.8)
    for s in (1, -1):
        tube(m, [(s * 8.0, 5.1, 0), (s * 8.0, 5.1, 6), (s * 8.0, 5.1, 14.6)], .42, 'Dark', 6, None); bulb(m, (s * 8.0, 5.1, 15), .8, 'Gold')
        for k in range(3): pennant(m, (s * 8.4, 5.1, 14.2), s, k, 'Body', 1.7, 3.6, ('Blue', 'Blue2', 'Blue') if s < 0 else ('Red', 'Red2', 'Red'))
        for x, y, a, b, c in ((13.2, -2.6, 1.8, 2.8, 1.6), (13.0, 2.8, 2.0, 2.6, 2.0), (4.4, -5.0, 2.0, 1.4, 1.5), (5, 5.6, 4, 1.4, 1.6)): drift(m, (s * x, y, 0), (a, b, c), int(x * 3))

def ridge(m, P, r, color='Snow'):
    """Снежный валик по коньку: закрывает щель между скатами."""
    n = len(P); tube(m, P, [r * (.8 if i in (0, n - 1) else (1.12 if i % 2 else .92)) for i in range(n)], color, 6, 'Snow2', group='snow', spin=0)

def lamp(m, at, k=1.0):
    """Простой фонарь без узла: колпак, свет, донце."""
    x, y, z = at; m.lathe([(.1 * k, 0), (.66 * k, -.5 * k), (.5 * k, -.62 * k)], ['Iron'], at, sides=6); m.lathe([(.36 * k, -1.6 * k), (.46 * k, -1.1 * k), (.4 * k, -.6 * k)], ['Glow'], at, sides=6); m.lathe([(.3 * k, -1.85 * k), (.54 * k, -1.7 * k), (.4 * k, -1.55 * k)], ['Iron'], at, sides=6)

K.done()
