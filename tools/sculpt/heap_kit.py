"""Куча, в которую въезжает каюр (src/client/Bail.luau), у каждого мира из своего материала. Наборы kit_heap_<мир>.py зовут kit(мир, номер).
heap куча вокруг сидящего: он в точке 0 лицом в -Y, спереди ниже, чтобы было видно грудь. cap то, что вынес на голове: низ в z = 0, плоский. bit и chip летящие комья, центр в 0.
Правило: двух одинаковых комков рядом нет, у кучи одна вершина сбоку, а не две по бокам."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from trace_kit import *

def mound(m, H, col, rs=(0, .55, 1.05, 1.6, 2.15, 2.7, 3.2), n=22, k=lambda a: 1.0, group='round', turn=.5):
    """Горка по кругу: H(x, y) высота, k(угол) растягивает край, col(центр, нормаль, доля радиуса)."""
    G = []
    for i, r in enumerate(rs):
        ring = []
        for j in range(n):
            a = TAU * (j + turn * (i % 2)) / n; R = r * k(a); x, y = R * math.cos(a), R * math.sin(a); ring.append(A(x, y, -.12 if i == len(rs) - 1 else max(.02, H(x, y))))
        G.append(ring)
    G[0] = [G[0][0]] * n
    m.net(G, lambda i, j, c, v: col(c, v, i / (len(rs) - 2)), group, loop=True)
hump = lambda x, y, a, b, r, s=1.0, h=1.0: h * math.exp(-(((x - a) / r) ** 2 + ((y - b) / (r * s)) ** 2))
def shard(m, at, l, r, cols, lean, yaw, n=5, seed=1, group='rock'):
    """Призма с косым остриём: lean наклон от вертикали, yaw куда."""
    rnd = np.random.default_rng(seed); n0 = len(m.t); G = []
    for z, k in ((-.25, .8), (l * .62, 1), (l, 0)):
        G.append([A(.25 * r, .15 * r, l)] * n if k == 0 else [A(r * k * math.cos(TAU * j / n) * (1 + .18 * math.sin(j * 2.3 + seed)), r * k * math.sin(TAU * j / n), z + (l * .16 * math.cos(TAU * j / n + seed) if z > 0 else 0)) for j in range(n)])
    m.net(G, lambda i, j, c, v: cols[0] if i == 1 and j % 2 == 0 else cols[1 + (j + i) % (len(cols) - 1)], group, loop=True)
    m.turn(n0, (0, 0, 0), (0, 0, 0)); t, w = math.radians(lean), math.radians(yaw); d = A(math.sin(t) * math.cos(w), math.sin(t) * math.sin(w), math.cos(t)); x = unit(np.cross(d, A(math.sin(w), -math.cos(w), .01))); y = np.cross(d, x); M = np.stack([x, y, d], 1)
    for q in m.t[n0:]: q[1] = q[1] @ M.T + A(*at)
def slab(m, at, w, l, h, lean, yaw, top, side_, seed=1, n=6):
    """Кусок корки: неровная плита, лежит под углом lean, задран в сторону yaw."""
    n0 = len(m.t); plate(m, ragged(w, l, n, .4, seed, 3), -h, 0, top, side_, bevel=.1); m.turn(n0, (0, -lean, 0)); m.turn(n0, (0, 0, yaw), at)
def swirl(m, at, r, h, cols, turns=2.4, n=26, sides=6, fat=.46, lean=(0, 0)):
    """Завиток крема: жгут по спирали кверху, витки лежат друг на друге, начало и хвостик сходят на нет."""
    o = A(*at)
    def path(s): a = TAU * turns * s; q = r * (1 - s) ** .75 * (1 - fat * .8); return o + A(q * math.cos(a) + lean[0] * s * s, q * math.sin(a) + lean[1] * s * s, r * fat * .7 + (h - r * fat * .7) * s ** 1.15)
    m.pipe(path, lambda s: r * fat * min(1, .25 + s / .08) * (1 - s) ** .6 + .035, cols, 'Body', 'round', n=n, sides=sides, tip=True); m.puff((o[0], o[1], o[2]), (r * .9, r * .9, h * .62), cols, 8, low=-.2, n=3)
def curl(m, a0, a1, r, h, out, cols, n=9, seed=1, at=(0, 0), thick=.16):
    """Рваная волна: лист дугой от угла a0 до a1, верх загнут наружу, край в зубцах, с обеих сторон."""
    rnd = np.random.default_rng(seed); F, B = [], []
    for j in range(n):
        u = j / (n - 1); a = math.radians(a0 + (a1 - a0) * u); d = A(math.cos(a), math.sin(a), 0); e = math.sin(math.pi * min(1, max(0, u * .92 + .04))) ** .6; H = h * e * (1.0 if j % 2 else .66) * rnd.uniform(.85, 1.12); p = A(at[0], at[1], 0)
        L = [(0, -.1), (.1, H * .45), (.32, H * .82), (out * .72, H), (out, H * .84 if j % 2 else H * .9)]
        F.append([p + d * (r + q * e) + A(0, 0, z) for q, z in L]); B.append([p + d * (r + (q - (thick * (1 - i / 4.4))) * e) + A(0, 0, z - (.04 if i > 2 else 0)) for i, (q, z) in enumerate(L)])
    m.net(F, lambda i, j, c, v: cols[min(j, len(cols) - 1)], 'round'); m.net(B[::-1], lambda i, j, c, v: cols[min(j + 1, len(cols) - 1)], 'roundb')
    m.net([[F[j][-1] for j in range(n)], [B[j][-1] for j in range(n)]], cols[-1], 'edge'); m.net([[B[j][-1] for j in range(n)], [F[j][-1] for j in range(n)]], cols[-1], 'edge')
def drop(m, at, r, cols, k=1.0, seed=1, n=8): m.puff(at, (r, r * .92, r * k), cols, n, border=(1,), low=-.3, n=3, wob=.07, seed=seed)

# ---- снег: сугроб с гребнем и комьями разного размера
def snow_heap(m):
    H = lambda x, y: hump(x, y, 1.7, -.7, 1.35, 1.25, 1.75) + hump(x, y, -1.75, .5, .95, 1, 1.0) + hump(x, y, -.6, -1.9, 1.0, .8, .85) + .5 * max(0, 1 - math.hypot(x, y) / 3.3)
    mound(m, H, lambda c, v, r: 'SnowB' if v[2] < .52 or c[2] < .16 else 'Snow', k=lambda a: 1 + .1 * math.sin(3 * a + 1))
    for x, y, r, k, s in ((-2.35, -1.2, .72, .85, 3), (.55, -2.55, .5, .8, 5), (2.75, .9, .58, .8, 7), (-1.2, -2.65, .3, .8, 9), (-1.9, 1.9, .46, .8, 4), (3.0, -1.7, .3, .9, 6)): drop(m, (x, y, .12), r, ['SnowB', 'Snow'], k, s)
def snow_cap(m): drop(m, (0, 0, .12), .95, ['SnowB', 'Snow'], .72, 3, 10); drop(m, (.42, -.3, .5), .42, ['SnowB', 'Snow'], .8, 5)
# ---- лес: дёрн пластами, земля, корни, хвоя, шишка
def pine_heap(m):
    H = lambda x, y: hump(x, y, -1.6, -.7, 1.25, 1.2, 1.6) + hump(x, y, 1.6, -1.2, .9, 1, .95) + .55 * max(0, 1 - math.hypot(x, y) / 3.2) + .14 * math.sin(5 * x + 3 * y)
    mound(m, H, lambda c, v, r: 'BarkD' if v[2] < .62 or r > .85 else 'Bark', group='rock', k=lambda a: 1 + .13 * math.sin(4 * a))
    for x, y, z, w, l, e, yaw, s in ((-1.75, -1.0, 1.62, 1.9, 1.5, 24, 200, 1), (1.75, -1.55, .98, 1.3, 1.6, 34, -40, 2), (.1, -2.35, .5, 1.1, .85, 20, 250, 3), (2.3, .7, .62, 1.0, 1.2, 38, 20, 4), (-2.4, 1.2, .55, .9, .8, 30, 160, 5)):
        slab(m, (x, y, z), w, l, .3, e, yaw, 'Moss' if s % 2 else 'PineL', 'BarkD', s)
        for i in range(4): a = i * 1.7 + s; tent(m, x + .3 * w * math.cos(a), y + .3 * l * math.sin(a), .1, .34 + .1 * (i % 2), ('Moss', 'PineL', 'Pine'), 30 * i, (.12 * math.cos(a), .12 * math.sin(a)), z=z - .05)
    for a, b, r in (((-2.6, -1.9, .3), (-1.0, -2.5, 1.25), .09), ((.9, -2.2, .3), (2.0, -2.3, 1.15), .07), ((-.9, -1.5, 1.2), (-.2, -2.0, 1.75), .05)): m.cyl(a, b, r, r * .55, 'BarkL', 5)
    m.stone((.75, -2.7, .22), (.3, .3, .34), lambda c, v: 'BarkL' if v[2] > .2 else 'Bark', 4, 14)
def pine_cap(m):
    m.stone((0, 0, .3), (.95, .85, .42), 'BarkD', 3, 16, flat=-.6); slab(m, (.02, 0, .72), 1.7, 1.5, .22, 9, 40, 'Moss', 'Bark', 6)
    for i in range(6): a = i * 1.15; tent(m, .5 * math.cos(a), .45 * math.sin(a), .1, .42 - .04 * (i % 3), ('Moss', 'PineL', 'Pine'), 40 * i, (.16 * math.cos(a), .16 * math.sin(a)), z=.66)
    m.cyl((-.7, -.35, .5), (-.15, .1, 1.45), .06, .035, 'BarkL', 5)
# ---- кристаллы: друза острых осколков на крошке
GEM = (('White', 'PinkL', 'Pink', 'PinkM'), ('TealL', 'Teal', 'TealM', 'Teal'), ('PinkL', 'RockL', 'Rock', 'RockL'), ('White', 'TealL', 'RockL', 'Teal'))
def crystal_heap(m):
    mound(m, lambda x, y: .8 * max(0, 1 - math.hypot(x, y) / 2.8) + hump(x, y, 1.5, -.9, 1, 1, .4) + .2 * math.sin(4 * x + 5 * y), lambda c, v, r: 'RockL' if v[2] > .82 else 'Rock', group='rock', n=14, rs=(0, .9, 1.6, 2.2, 2.75), k=lambda a: 1 + .16 * math.sin(5 * a))
    for i, (x, y, l, r, e, w) in enumerate(((1.75, -.75, 2.7, .55, 22, -20), (2.3, -1.4, 1.6, .38, 46, -30), (1.0, -1.7, 1.45, .4, 40, -75), (-1.7, -.9, 1.7, .46, 32, 200), (-2.2, -.1, 1.1, .3, 56, 175), (-1.0, -1.95, 1.0, .34, 48, 245), (.1, -2.2, .8, .27, 60, 275), (2.4, .5, 1.3, .34, 50, 12), (1.7, 1.4, 1.7, .42, 34, 45), (-1.5, 1.5, 1.3, .38, 38, 135),
        (1.35, -.2, 1.5, .3, 10, 60), (2.75, -.4, .7, .22, 68, -5), (.6, -2.5, .55, .2, 72, -80), (-2.1, -1.6, .9, .25, 62, 218), (-2.5, .7, .6, .2, 70, 165), (1.7, -2.1, .7, .25, 66, -52), (-1.35, -.4, .95, .24, 14, 120), (-.4, -2.6, .42, .17, 74, 262), (.2, 2.1, .9, .3, 52, 85))): shard(m, (x, y, .1), l, r, GEM[(i * 3 + i // 4) % 4], e, w, 5 if i % 3 else 6, i)
    r = np.random.default_rng(5)
    for i in range(14): a = r.uniform(0, TAU); q = r.uniform(2.6, 3.4); tent(m, q * math.cos(a), q * math.sin(a), r.uniform(.12, .28), r.uniform(.18, .5), GEM[i % 4], r.uniform(0, 90), (.15 * math.cos(a), .15 * math.sin(a)))
def crystal_cap(m):
    for i, (x, y, l, r, e, w) in enumerate(((.05, 0, 1.45, .36, 8, 30), (-.45, -.1, .95, .28, 32, 190), (.5, -.15, .8, .26, 40, -20), (.1, .45, .75, .24, 36, 95), (-.1, -.5, .6, .22, 42, 265))): shard(m, (x, y, .15), l, r, GEM[i % 4], e, w, 5, i + 3)
# ---- песок: одна дюна с гребнем: пологая с одного бока, осыпь с другого, у подножия языки
def dune(x, y):
    c = 1.15 + .42 * math.sin(y * .8 + .5); d = x - c; top = 1.95 * math.exp(-((y + .5) / 1.75) ** 2); up = top * (math.exp(-(d / 2.0) ** 2) if d < 0 else max(0, 1 - d / 1.15))
    return max(up, .42 * max(0, 1 - math.hypot(x, y) / 3.3)) + hump(x, y, -1.5, -1.9, .75, .7, .3)
def desert_heap(m):
    U = [-1, -.8, -.6, -.4, -.2, 0, .14, .26, .36, .47, .62, .8, 1]; T = np.linspace(-1, 1, 15); G = []     # сетка вдоль гребня: ребро острое
    for u in U:
        row = []
        for t in T:
            x, y = 3.3 * u * math.sqrt(1 - t * t / 2), 3.1 * t * math.sqrt(1 - u * u / 2); e = min(1, math.hypot(x / 3.3, y / 3.1)); q = x + .42 * math.sin(y * .8 + .5) * (1 - e ** 3); row.append(A(q, y, dune(q, y) * (1 - e ** 5) - .12 * e ** 8))
        G.append(row)
    m.net(G, lambda i, j, c, v: ('SandM' if v[0] > .42 else 'Sand') if c[2] > .1 else 'SandM', 'rock')
    for i, (x, y, l, w) in enumerate(((2.75, -1.0, 1.0, .5), (2.9, .1, .75, .36), (-.4, -2.95, .9, .42), (2.2, -2.0, .6, .5))): m.puff((x, y, -.05), (l, w, .2), ['SandM', 'Sand'], 8, (0, 0, (-14, 18, 80, -50)[i]), border=(1,), low=.05, n=2, wob=.16, seed=i + 2)
    for x, y, r, s in ((-2.3, -1.5, .3, 1), (.9, -2.75, .22, 2), (3.3, -1.5, .17, 3)): m.stone((x, y, r * .4), (r, r * .8, r * .7), lambda c, v: 'Sand' if v[2] > .2 else 'SandM', s, 12)
def desert_cap(m): m.turned([(1.02, 0), (.86, .16, .05), (.5, .52, .03), (.16, .88), (0, .96)], lambda i, j, c, v: 'SandM' if c[0] > .12 and v[2] < .9 else 'Sand', 10, 'rock')
# ---- сладости: взбитый крем. Большой завиток сбоку, маленький внизу, гладкий мазок, посыпка
def candy_heap(m):
    mound(m, lambda x, y: .95 * max(0, 1 - math.hypot(x, y) / 3.1) ** .6 + hump(x, y, -1.7, -1.2, .9, 1, .35), lambda c, v, r: 'Pink' if r > .72 else 'Cream', n=24, rs=(0, .8, 1.5, 2.1, 2.6, 2.95), k=lambda a: 1 + .07 * math.sin(7 * a), turn=0)
    swirl(m, (1.75, -.65, .3), 1.25, 2.5, ['Cream'], 2.6, 30, 7); swirl(m, (-1.75, -1.2, .4), .62, 1.0, ['Pink'], 1.9, 18, 6); swirl(m, (.35, -2.35, .1), .42, .62, ['Cream'], 1.6, 14, 5); swirl(m, (-2.1, 1.0, .2), .85, 1.25, ['Cream'], 2, 20, 6)
    r = np.random.default_rng(4)
    for i in range(16): a = r.uniform(-2.9, .2); q = r.uniform(1.9, 2.7); x, y = q * math.cos(a), q * math.sin(a); m.beam((x, y, .5), (x + r.uniform(-.2, .2), y + .16, .62), .09, .09, ('Yel', 'Blue', 'Red', 'Lime', 'Vio')[i % 5], bevel=0)
def candy_cap(m): swirl(m, (0, 0, .05), 1.0, 1.35, ['Pink'], 2.1, 22, 7, lean=(.12, 0))     # крем сверху льёт кракен
# ---- лава: плиты корки дыбом, между ними жар
def lava_heap(m):
    mound(m, lambda x, y: .8 * max(0, 1 - math.hypot(x, y) / 2.8) + hump(x, y, -1.5, -.8, 1, 1, .7) + hump(x, y, 1.5, -1, .8, 1, .3), lambda c, v, r: 'Or' if .3 < r < .62 and v[2] > .75 else 'RedD' if r < .8 else 'Char', group='rock', n=16, rs=(0, .9, 1.6, 2.1, 2.6))
    C = (('Slate', 'SlateD'), ('SlateD', 'Char'), ('SlateL', 'SlateD'), ('CharL', 'Char'))
    for i, (x, y, z, w, l, h, e, a) in enumerate(((-1.75, -.75, 1.35, 1.5, 2.3, .4, 58, 205), (-2.45, .1, .75, 1.9, 1.4, .34, 40, 172), (-1.3, -1.75, .95, 1.7, 1.2, .34, 34, 238), (-.2, -2.3, .5, 1.3, 1.6, .3, 26, 268), (1.05, -1.75, .75, 1.5, 1.3, .36, 38, -62), (1.95, -1.0, .85, 1.3, 1.9, .32, 48, -28), (2.4, .2, .6, 1.5, 1.1, .3, 32, 6), (1.7, 1.4, .8, 1.3, 1.7, .32, 44, 42), (.1, 2.0, .6, 1.6, 1.2, .3, 36, 88), (-1.6, 1.5, .9, 1.2, 1.8, .34, 46, 135),
        (2.75, -1.75, .2, .8, .6, .26, 14, -30), (-2.75, -1.5, .22, .65, 1.0, .24, 20, 214), (.75, -2.95, .16, .5, .7, .2, 12, 285), (-1.1, -2.95, .14, .42, .36, .18, 8, 250), (3.1, -.7, .13, .35, .5, .18, 10, 0))): slab(m, (x * .95, y * .95, max(.14, z - .32)), w * 1.1, l * 1.1, h, e, a, *C[(i * 3 + i // 5) % 4], i + 2, 5 if i % 3 else 4)
def lava_cap(m): slab(m, (0, 0, .32), 1.75, 1.5, .32, 6, 30, 'Slate', 'Char', 3); slab(m, (.12, .05, .6), 1.15, 1.2, .26, -12, 80, 'SlateD', 'Char', 5); slab(m, (-.1, -.05, .86), .75, .6, .22, 16, 200, 'CharL', 'Char', 8)
# ---- грибы: слизь. Оплывший холм с потёками и пузырями
def shroom_heap(m):
    H = lambda x, y: 1.85 * math.exp(-(math.hypot(x - 1.55, y + .75) / 1.35) ** 4) * .92 + hump(x, y, -1.6, -1.1, .85, 1, .9) + .5 * max(0, 1 - math.hypot(x, y) / 3.1) ** .5
    mound(m, H, lambda c, v, r: 'MossD' if c[2] < .22 or v[2] < .3 else 'MossL' if v[2] > .86 and c[2] > 1.2 else 'Moss', n=26, k=lambda a: 1 + .13 * math.sin(6 * a) + .06 * math.sin(11 * a))
    for i, (x, y, z, r, k) in enumerate(((1.2, -1.0, 1.95, .5, .8), (2.2, -.3, 1.6, .3, .9), (-1.75, -1.35, 1.0, .34, .9), (-.5, -2.3, .4, .22, .9), (.6, -2.55, .3, .38, .7), (-2.5, .4, .3, .5, .75), (2.8, -1.7, .15, .26, .8), (1.75, -1.35, 1.55, .17, 1), (-2.35, -1.7, .45, .18, 1), (.1, -1.85, .5, .13, 1))): drop(m, (x, y, z), r, ['Moss', 'MossL'], k, i + 1, 9)
def shroom_cap(m):
    drop(m, (0, 0, .1), 1.02, ['Moss', 'Moss', 'MossL'], .72, 3, 11); drop(m, (-.35, .1, .7), .3, ['MossL'], .9, 2, 8)
    for a, l in ((-1.9, .55), (-1.1, .8), (.4, .5), (2.6, .7), (4.0, .4)): m.puff((.86 * math.cos(a), .82 * math.sin(a), .1 - l * .4), (.16, .16, l), ['Moss'], 6, low=-.98, n=4, seed=2)
# ---- пустота: рваные волны разного роста, расходятся от него, между ними звёзды
def space_heap(m):
    mound(m, lambda x, y: .4 * max(0, 1 - math.hypot(x, y) / 3.3), lambda c, v, r: 'Navy' if r < .5 else 'RockD', n=20, rs=(0, 1.1, 2.1, 3.1), k=lambda a: 1 + .08 * math.sin(5 * a))
    C = ('Navy', 'Rock', 'RockL', 'Dust')
    curl(m, -75, 45, 1.45, 2.7, 1.25, C, 11, 2); curl(m, 165, 262, 1.5, 1.9, 1.1, C, 9, 5); curl(m, 60, 150, 1.6, 2.2, 1.0, C, 9, 7); curl(m, -118, -62, 2.05, 1.15, .8, C, 7, 9); curl(m, -40, 12, 2.45, 1.0, .75, C, 7, 11); curl(m, 185, 225, 2.45, .55, .5, C, 5, 4)
    for x, y, z, r in ((2.6, -1.9, 1.5, .17), (-1.7, -2.3, 1.2, .13), (.2, -2.9, .9, .1), (3.2, .5, 1.3, .12)): m.ball((x, y, z), r, 'Rock')
def space_cap(m): C = ('Navy', 'Rock', 'RockL', 'Dust'); m.puff((0, 0, 0), (.98, .92, .42), ['RockD', 'Rock'], 10, border=(1,), low=0, n=2, wob=.08); curl(m, -150, 60, .42, 1.15, .62, C, 9, 3); curl(m, 70, 200, .5, .7, .45, C, 7, 6)

BIT = {'snow': ('Snow', 'SnowB', 'Snow'), 'pine': ('Bark', 'BarkD', 'Moss'), 'desert': ('Sand', 'SandM', 'Sand'), 'lava': ('Slate', 'SlateD', 'Char')}
def bits(name, m, small):
    """Летящий кусок: small мельче и другой формы."""
    c = BIT.get(name)
    if name == 'snow': drop(m, (0, 0, 0), .5, ['SnowB', 'Snow'], .8, 3 + small); drop(m, (.3, .1, .12), .3 - .08 * small, ['SnowB', 'Snow'], .9, 6)
    elif name == 'pine': m.stone((0, 0, 0), (.5, .4, .3) if small else (.45, .42, .4), lambda q, v: c[2] if v[2] > .5 else c[0] if v[0] > 0 else c[1], 5 + small, 13, flat=-.9); [tent(m, .12 * i - .12, 0, .07, .34, ('Moss', 'PineL', 'Pine'), 40 * i, (.1 * i - .1, .05), z=.2) for i in range(3)]
    elif name == 'crystal': shard(m, (0, 0, -.45), 1.15 if small else .95, .2 if small else .36, GEM[1 - small], 0, 0, 4 if small else 5, 4)
    elif name == 'desert': m.stone((0, 0, 0), (.5, .36, .26) if small else (.46, .42, .34), lambda q, v: c[0] if v[2] > -.1 else c[1], 7 + small, 11, flat=-.8)
    elif name == 'candy': swirl(m, (0, 0, -.35), .46, .8, ['Pink' if small else 'Cream'], 1.5, 14, 6)
    elif name == 'lava': slab(m, (0, 0, .1), .9, .7 if small else .95, .2 if small else .42, 0, 0, c[0], c[1 + small], 4 + small)
    elif name == 'shroom': m.puff((0, 0, 0), (.32, .32, .55) if small else (.48, .44, .44), ['Moss', 'MossL'], 8, border=(2,), low=-.98, n=4, wob=.06, seed=2)
    elif name == 'space': curl(m, -70, 70, .1, .9, .55, ('RockD', 'Rock', 'RockL'), 7, 3 + small) if not small else m.stone((0, 0, 0), (.4, .3, .3), lambda q, v: 'RockL' if v[2] > .2 else 'Rock', 3, 9, flat=-.9)

def kit(name, p):
    W = world(name); K = W.K; K.id = 'kit_heap_' + name
    for key, f in (('heap', globals()[name + '_heap']), ('cap', globals()[name + '_cap']), ('bit', lambda m: bits(name, m, 0)), ('chip', lambda m: bits(name, m, 1))): g = (lambda f: lambda m: f(m))(f); g.__name__ = f'hp{p}_{key}'; K.prop(g)
    K.done()
