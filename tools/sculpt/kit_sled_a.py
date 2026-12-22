"""Сани 1–4: санки, нарты, лесной чёлн, хрустальная карета. Перед в -Y, полозья на полу, длина 12–15, ширина 6–7. m.seat: где сидит ездок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('sled_a', {'Wood': '#A8612E', 'Wood2': '#C98343', 'Dark': '#5A3020', 'Red': '#E23B4B', 'Red2': '#A81E3C', 'Gold': '#FFC23A', 'Snow': '#F4FAFF', 'Iron': '#4C5A78', 'Fur': '#E9E2DA', 'Fur2': '#A89A98', 'Rope': '#E8CF9A', 'Leaf': '#5DBB3F', 'Leaf2': '#2F7F3C', 'Moss': '#93D84E', 'Bark': '#6B4A34', 'Cap': '#F2503F',
    'Ice': '#7FD6FF', 'Ice2': '#3E9BE8', 'Vio': '#8A5CF0', 'Vio2': '#5A35C4', 'Pink': '#F2A6FF', 'Pale': '#E6F3FF', 'Glow': '#FFE27A', 'GlowIce': '#8FF6FF', 'GlowPink': '#FF86E6', 'Geode': '#43306E'})

def runner(m, x, path, r, color, trim, up=(0, 0, 1), sides=7, n=16, shoe=None, roll=.62):
    """Полоз одной гнутой трубой по точкам path [(y, z)...], завиток кончается шишкой. shoe: подошва от y до y."""
    P = [A(x, y, z) for y, z in path]; C = np.array(P); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; d /= d[-1]
    Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    def at(s):
        i = min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2); i = max(i, 0); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    m.pipe(at, lambda s: r * (1 - .35 * max(0, s - .75) / .25), [color], 'Body', 'hard', n=n, sides=sides, tip=False, mirror=True)
    e = P[-1]; m.cyl(e - A(roll * .75, 0, 0), e + A(roll * .75, 0, 0), roll, roll, trim, 9, .12, mirror=True)
    if shoe: m.box((x, (shoe[0] + shoe[1]) / 2, .16), (r * 2.5, shoe[1] - shoe[0], .32), trim, bevel=.1, mirror=True)

def plank(m, at, y0, y1, h, t, color, n=6, gap=.0, bone='Body'):
    """Гнутая доска борта: at(y) -> (x, z) середины доски, h высота, t толщина; грани чуть разного тона через одну доску."""
    Y = np.linspace(y0, y1, n + 1); V = []
    for y in Y: x, z = at(y); V += [A(x + t / 2, y, z - h / 2 + gap), A(x + t / 2, y, z + h / 2 - gap), A(x - t / 2, y, z + h / 2 - gap), A(x - t / 2, y, z - h / 2 + gap)]
    for i in range(n):
        o = i * 4; F = [(o + a, o + (a + 1) % 4, o + 4 + (a + 1) % 4, o + 4 + a) for a in range(4)]
        if i == 0: F.append((0, 1, 2, 3))
        if i == n - 1: F.append((o + 4, o + 5, o + 6, o + 7))
        m.faces([V[j] for j in range(o, o + 8)], [tuple(j - o for j in f) for f in F], color, bone, mirror=True)

def lantern(m, at, node, k=1.0, glow='Glow', frame='Iron', mirror=False):
    x, y, z = at; b = dict(bone=node, mirror=mirror)
    m.cyl((x, y, z), (x, y, z - .35 * k), .06 * k, .06 * k, frame, 5, **b); m.lathe([(0, .3 * k), (.62 * k, 0), (.5 * k, -.1 * k)], [frame], (x, y, z - .62 * k), sides=6, **b)
    m.lathe([(.36 * k, -.95 * k), (.42 * k, -.5 * k), (.36 * k, -.05 * k)], [glow], (x, y, z - .66 * k), sides=6, **b); m.lathe([(.3 * k, -.2 * k), (.52 * k, -.1 * k), (.52 * k, 0)], [frame], (x, y, z - 1.55 * k), sides=6, **b)
    for i in range(3): a = i * 2 * math.pi / 3; m.beam((x + .43 * k * math.cos(a), y + .43 * k * math.sin(a), z - .7 * k), (x + .43 * k * math.cos(a), y + .43 * k * math.sin(a), z - 1.6 * k), .1 * k, .1 * k, frame, up=(1, 0, 0), bevel=0, **b)

def tuft(m, at, n, l, w, colors, up=(0, 0, 1), out=1.0, spread=360, group='fur', bone='Body', t=.22):
    """Розетка меха: n прядей веером вокруг точки at."""
    U = unit(A(*up)); X = unit(np.cross(U, A(.2, 1, .1))); Y = np.cross(U, X)
    for i in range(n):
        a = math.radians(spread * i / n); d = X * math.cos(a) + Y * math.sin(a); p = A(*at); m.lock([p, p + d * l * .5 * out + U * .3, p + d * l * out - U * l * .22], w, t, tuple(U), [colors[i % len(colors)]], bone, group, n=3, w0=.8, mirror=False)

def spline(pts):
    """Гладкая кривая ровно через точки pts: функция доли длины 0..1."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def tube(m, pts, r, color, n=12, sides=6, bone='Body', group='hard', mirror=False, tip=False, **k):
    """Труба через точки: корень, верёвка, ветка, полоз. r: число или функция доли."""
    m.pipe(spline(pts), r if callable(r) else (lambda s: r), [color], bone, group, n=n, sides=sides, tip=tip, mirror=mirror, **k)

def slab(m, G, t, color, bone='Body', group='hard', mirror=False):
    """Толстый гнутый лист по сетке точек G[i][j]: борт, одеяло, листок, парус. t: толщина или функция(i, j). color: имя или функция(i, j, сторона): 1 лицо (по du x dv), -1 изнанка, 0 торец."""
    G = np.array(G, float); nu, nv = G.shape[0] - 1, G.shape[1] - 1; N = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)); L = np.linalg.norm(N, axis=2)
    for i, j in zip(*np.where(L < 1e-6)): N[i, j] = N[min(max(i, 1), nu - 1), min(max(j, 1), nv - 1)]
    N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[:, :, None]; T = np.array([[t(i, j) if callable(t) else t for j in range(nv + 1)] for i in range(nu + 1)])[:, :, None]; a, b = G + N * T / 2, G - N * T / 2; c = color if callable(color) else (lambda *_: color); Q = []
    for i in range(nu):
        for j in range(nv): q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; Q += [(c(i, j, 1), [a[x] for x in q]), (c(i, j, -1), [b[x] for x in q[::-1]])]
    for i in range(nu): Q += [(c(i, 0, 0), [a[i, 0], b[i, 0], b[i + 1, 0], a[i + 1, 0]]), (c(i, nv - 1, 0), [a[i + 1, nv], b[i + 1, nv], b[i, nv], a[i, nv]])]
    for j in range(nv): Q += [(c(0, j, 0), [a[0, j + 1], b[0, j + 1], b[0, j], a[0, j]]), (c(nu - 1, j, 0), [a[nu, j], b[nu, j], b[nu, j + 1], a[nu, j + 1]])]
    for s in ((1, -1) if mirror else (1,)):
        for col, q in Q:
            for tri in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
                P = np.array(tri) * A(s, 1, 1); m.t.append([col, P if s > 0 else P[[0, 2, 1]], [{side(bone, s < 0): 1.0}] * 3, group])

def pillow(m, at, size, color, rot=(0, 0, 0), bone='Body', n=12, e=.55):
    """Пухлая подушка: стопка скруглённых прямоугольников с выпуклым верхом."""
    R = rotm(*rot); x, y, z = (v / 2 for v in size); f = lambda v: math.copysign(abs(v) ** e, v); G = []
    for k, h in ((.8, -1), (1, -.45), (1, .25), (.84, .8), (.45, 1.05)): G.append([R @ A(x * k * f(math.cos(2 * math.pi * (j + .5) / n)), y * k * f(math.sin(2 * math.pi * (j + .5) / n)), z * h) + A(*at) for j in range(n)])
    m.loft(G, color if isinstance(color, list) else [color], [{bone: 1.0}] * 5, 'soft', mirror=False)

def pawmark(m, at, n, k, color, thick=.3, up=(0, 0, 1), bone='Body', sides=7):
    """Выпуклый знак лапы: подушка и четыре пальца."""
    ov = lambda x, z, a, b: [((x + a * math.cos(2 * math.pi * i / sides)) * k, (z + b * math.sin(2 * math.pi * i / sides)) * k) for i in range(sides)]
    m.badge(color, [ov(0, -.35, .56, .48), ov(-.74, .2, .22, .3), ov(-.28, .68, .23, .32), ov(.28, .68, .23, .32), ov(.74, .2, .22, .3)], at, n, up=up, thick=thick, bone=bone)

def bind(m, at, d, r, n=3, h=.24, color='Rope', bone='Body', mirror=False):
    """Обмотка верёвкой: n витков вокруг точки at вдоль d."""
    d = unit(A(*d)); o = A(*at) - d * h * n / 2
    for i in range(n): m.cyl(o + d * h * i, o + d * h * (i + 1.04), r * (1 + .06 * (i % 2)), r * (1 + .06 * ((i + 1) % 2)), color, 8, .07, bone=bone, mirror=mirror)

@K.prop(nodes={'Flag': (0, 6.75, 11), 'LampL': (2.0, 8.4, 7.1), 'LampR': (-2.0, 8.4, 7.1)})
def sled_husky(m):
    """Нарты каюра: резная волчья голова на носу, пузатый дощатый корпус, кресло в мехах, поклажа, корма с медальоном-лапой и фонарём."""
    runner(m, 2.75, [(7.9, 2.5), (7.7, 1.6), (6.4, .7), (4.4, .46), (0, .46), (-4.6, .46), (-6.6, 1.0), (-7.7, 2.5), (-7.4, 4.1), (-6.1, 4.55), (-5.5, 3.7)], .5, 'Wood2', 'Gold', shoe=(-5.0, 5.0))
    for y in (-3.6, 0, 3.6): m.box((2.55, y, 1.35), (.8, 1.2, 1.7), 'Dark', rot=(0, -9, 0), bevel=.14, taper=(.9, .72), mirror=True); m.box((2.6, y, 1.05), (1.05, 1.35, .34), 'Rope', rot=(0, -9, 0), bevel=.1, mirror=True); m.box((0, y, 1.95), (5.0, .8, .5), 'Dark', bevel=.12)
    # корпус: три пузатые доски на борт, пол, бортик
    bul = lambda y: 1 - (abs(y - .6) / 7.4) ** 2.4
    for i, (z, w, c) in enumerate(((2.55, 2.45, 'Wood'), (3.5, 2.8, 'Wood2'), (4.42, 2.95, 'Wood'))): plank(m, lambda y, z=z, w=w: (w * (.62 + .38 * bul(y)), z + .055 * max(0, abs(y) - 2) ** 1.6), -5.2, 6.4, .98, .42, c, 7, .03)
    plank(m, lambda y: (3.0 * (.62 + .38 * bul(y)), 5.05 + .055 * max(0, abs(y) - 2) ** 1.6), -5.35, 6.5, .42, .72, 'Red', 7)
    for y in (-3.3, -.4, 2.5, 5.1): x = 3.0 * (.62 + .38 * bul(y)); m.box((x + .1, y, 3.62), (.36, .62, 2.9), 'Dark', rot=(0, 8, 0), bevel=.1, mirror=True); m.stone((x + .34, y, 4.45), (.3, .3, .3), 'Gold', n=12, flat=-9, mirror=True); m.stone((x + .2, y, 2.75), (.26, .26, .26), 'Gold', n=12, flat=-9, mirror=True)
    m.box((0, .5, 2.25), (4.6, 11.2, .4), 'Dark', bevel=.1)
    m.faces([(-1.95, -5.15, 2.2), (1.95, -5.15, 2.2), (2.15, -5.5, 5.4), (-2.15, -5.5, 5.4), (-1.95, -4.7, 2.2), (1.95, -4.7, 2.2), (2.15, -5.0, 5.4), (-2.15, -5.0, 5.4)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 'Wood2')
    # волчья голова: крупные плоскости дерева, красная грива, золотые глаза
    n0 = len(m.t)
    m.stone((0, -5.5, 5.6), (1.95, 1.6, 1.75), 'Wood2', 4, 22, flat=-9)
    m.faces([(-1.15, -6.3, 4.5), (1.15, -6.3, 4.5), (1.3, -6.2, 6.0), (-1.3, -6.2, 6.0), (-.7, -8.1, 4.5), (.7, -8.1, 4.5), (.72, -8.0, 5.35), (-.72, -8.0, 5.35)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], lambda c, n: 'Wood2' if n[2] > .3 else 'Snow')
    m.faces([(-.4, -6.6, 5.9), (.4, -6.6, 5.9), (.28, -8.02, 5.4), (-.28, -8.02, 5.4), (-.5, -5.2, 7.25), (.5, -5.2, 7.25), (0, -6.9, 5.4), (0, -5.2, 6.4)], [(0, 1, 2, 3), (0, 1, 5, 4), (0, 3, 6), (1, 2, 6), (3, 2, 6), (0, 4, 7), (1, 5, 7), (4, 5, 7)], 'Snow')
    m.box((0, -7.0, 4.25), (1.55, 2.0, .55), 'Snow', rot=(6, 0, 0), bevel=.14, taper=(.9, .95)); m.stone((0, -8.2, 5.35), (.62, .45, .42), 'Dark', 6, 16, flat=-9)
    for y in (-7.75, -7.25, -6.75): m.lock([(.78, y, 4.72), (.84, y, 4.4), (.8, y - .05, 4.05)], .22, .16, (1, 0, 0), ['Pale'], 'Body', 'teeth', n=2)
    m.lock([(1.15, -5.1, 6.6), (1.75, -4.9, 7.9), (1.6, -4.6, 9.1)], .78, .36, (0, -1, .2), ['Wood2'], 'Body', 'hard', n=3, w0=.95); m.lock([(1.2, -5.42, 6.8), (1.68, -5.25, 7.7), (1.56, -4.95, 8.6)], .46, .16, (0, -1, .2), ['Red'], 'Body', 'hard', n=3, w0=.9)
    m.badge('Glow', [[(-.5, -.04), (.1, -.3), (.55, .24), (-.12, .2)]], (1.18, -6.55, 6.1), (.6, -1, .25), thick=.3, bone='Body', group='eyes', mirror=True)
    m.lock([(.4, -6.95, 6.3), (1.1, -6.6, 6.75), (2.0, -5.9, 6.95)], .36, .3, (0, -.4, 1), ['Dark'], 'Body', 'hard', n=3, w0=.9)
    for i, (z, x, l, c) in enumerate(((7.1, 1.2, 1.7, 'Red'), (6.35, 1.6, 2.1, 'Red2'), (5.5, 1.7, 2.4, 'Red'), (4.6, 1.6, 2.2, 'Red2'), (3.7, 1.4, 1.8, 'Red'))): m.lock([(x, -5.3, z), (x + .75, -5.0, z + .2), (x + 1.0 + l * .3, -3.8 - .2 * i, z - .25)], .66, .34, (.6, -.7, .3), [c], 'Body', 'fur', n=3, w0=.9)
    for i in range(4): m.lock([(0, -5.9 + i * .7, 7.0 + .1 * i), (0, -5.3 + i * .75, 8.3 - i * .1), (0, -3.9 + i * .75, 8.5 - i * .5)], .6, .4, (0, 0, 1), [('Red', 'Red2')[i % 2]], 'Body', 'fur', n=3, w0=.9, mirror=False)
    # кресло
    m.box((0, .7, 3.2), (4.1, 3.6, 1.5), 'Red2', bevel=.25); m.box((0, .55, 4.1), (3.8, 3.3, .7), 'Red', bevel=.28)
    m.faces([(-1.9, 2.4, 3.2), (1.9, 2.4, 3.2), (2.15, 2.8, 6.4), (1.3, 2.95, 7.5), (-1.3, 2.95, 7.5), (-2.15, 2.8, 6.4), (-1.9, 3.2, 3.2), (1.9, 3.2, 3.2), (2.15, 3.6, 6.4), (1.3, 3.75, 7.5), (-1.3, 3.75, 7.5), (-2.15, 3.6, 6.4)], [(0, 1, 2, 3, 4, 5), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], lambda c, n: 'Red' if n[1] < -.5 else 'Dark')
    m.pipe([(2.05, 3.0, 3.0), (2.5, 3.3, 6.0), (1.9, 3.5, 7.9), (0, 3.5, 7.95), (-1.9, 3.5, 7.9), (-2.5, 3.3, 6.0), (-2.05, 3.0, 3.0)], lambda s: .52, ['Gold'], 'Body', 'hard', n=12, sides=6, tip=False)
    for x, z in ((-.95, 5.3), (.95, 5.3), (0, 6.2)): m.stone((x, 2.72, z), (.26, .2, .26), 'Gold', n=10, flat=-9)
    m.beam((2.05, -.7, 4.9), (2.05, 2.7, 5.05), .7, .5, 'Wood2', bevel=.14, mirror=True); m.stone((2.05, -.85, 4.95), (.52, .5, .45), 'Gold', 9, 14, flat=-9, mirror=True)
    for r, (y, z, l) in enumerate(((3.3, 7.75, 1.5), (3.0, 7.0, 1.2))):
        for i in range(6): x = (i - 2.5) * .72; m.lock([(x, y - .1, z - .06 * x * x), (x * 1.08, y - .85, z + .1 - .06 * x * x), (x * 1.15, y - .95, z - l - .06 * x * x)], .56, .3, (0, -1, .5), [('Fur', 'Snow')[(i + r) % 2]], 'Body', 'fur', n=3, w0=.95, mirror=False)
    for i in range(6): x = (i - 2.5) * .74; m.lock([(x, 3.6, 7.7 - .06 * x * x), (x * 1.08, 4.4, 7.8 - .06 * x * x), (x * 1.12, 4.3, 5.9)], .58, .3, (0, 1, .5), [('Fur', 'Fur2')[i % 2]], 'Body', 'fur', n=3, w0=.95, mirror=False)
    for i, x in enumerate((-1.5, -.5, .5, 1.5)): m.lock([(x, .7, 4.5), (x * 1.05, -.9, 4.75), (x * 1.1, -1.75, 3.7)], .68, .24, (0, 0, 1), [('Fur', 'Fur2')[i % 2]], 'Body', 'fur', n=4, w0=.85, mirror=False)
    m.lathe([(0, -.2), (1.45, 0), (1.45, .35), (0, .5)], ['Fur2', 'Fur', 'Fur'], (0, 1.0, 4.35), sides=9, wob=.12)
    # поклажа за креслом
    m.cyl((-2.0, 4.75, 5.35), (2.0, 4.75, 5.35), .78, .78, 'Leaf2', 9, .16); m.cyl((-1.25, 4.75, 5.35), (-.85, 4.75, 5.35), .86, .86, 'Rope', 9); m.cyl((.85, 4.75, 5.35), (1.25, 4.75, 5.35), .86, .86, 'Rope', 9)
    m.lathe([(.95, 0), (1.15, .5), (1.15, 1.3), (.95, 1.8)], ['Wood2', 'Iron', 'Wood2'], (1.0, 4.75, 2.6), sides=9); m.stone((-1.0, 4.8, 3.6), (1.1, .95, 1.15), 'Rope', 5, 20, flat=-.9)
    m.faces([(-1.75, 6.15, 2.2), (1.75, 6.15, 2.2), (2.05, 6.45, 5.7), (-2.05, 6.45, 5.7), (-1.75, 6.6, 2.2), (1.75, 6.6, 2.2), (2.05, 6.9, 5.7), (-2.05, 6.9, 5.7)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 'Wood'); m.box((0, 6.65, 5.75), (4.5, 1.0, .5), 'Red', bevel=.14); m.box((0, 6.45, 2.2), (4.0, 1.0, .5), 'Dark', bevel=.12)
    # корма: столбы-завитки, медальон с лапой, фонарь, флажок
    runner(m, 2.0, [(6.4, 3.2), (6.6, 5.0), (6.75, 7.4), (7.3, 8.6), (8.3, 8.5), (8.4, 7.5)], .42, 'Wood', 'Gold', n=9, roll=.5)
    m.beam((-2.0, 6.75, 7.2), (2.0, 6.75, 7.2), .62, .62, 'Wood2', bevel=.14)
    m.cyl((0, 6.6, 4.0), (0, 7.15, 4.0), 1.7, 1.7, 'Gold', 12, .12); m.cyl((0, 6.7, 4.0), (0, 7.28, 4.0), 1.34, 1.34, 'Red', 12, .06)
    ov = lambda x, z, a, b, n=7: [(x + a * math.cos(2 * math.pi * i / n), z + b * math.sin(2 * math.pi * i / n)) for i in range(n)]
    m.badge('Snow', [ov(0, -.35, .56, .48), ov(-.72, .22, .22, .3), ov(-.27, .66, .23, .32), ov(.27, .66, .23, .32), ov(.72, .22, .22, .3)], (0, 7.3, 4.0), (0, 1, 0), thick=.36, bone='Body')
    lantern(m, (2.0, 8.4, 7.1), 'LampL', 1.15, mirror=True)
    m.beam((0, 6.75, 6.9), (0, 6.75, 11.9), .32, .32, 'Dark', up=(0, 1, 0), bevel=.08); m.stone((0, 6.75, 12.1), (.46, .42, .42), 'Gold', 2, 12, flat=-9)
    f = lambda k, u: (.35 * math.sin(k * 2.0) * k, 6.95 + k * 1.15, 11.6 - u * (2.8 - .5 * k) - .16 * k)
    for k in range(3):
        q = [f(k, 0), f(k + 1, 0), f(k + 1, 1), f(k, 1)] if k < 2 else [f(2, 0), f(3.1, -.1), f(2.45, .5), f(3.1, 1.05), f(2, 1)]
        for part in ([q] if k < 2 else [[q[0], q[1], q[2]], [q[0], q[2], q[4]], [q[2], q[3], q[4]]]):
            V = [A(*p) + A(.09, 0, 0) for p in part] + [A(*p) - A(.09, 0, 0) for p in part]; n = len(part); m.faces(V, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], ('Red', 'Red2', 'Red')[k], bone='Flag')
    # снег на бортах
    for y, l in ((-2.0, 1.1), (1.2, .8), (4.0, 1.2)): x = 3.0 * (.62 + .38 * bul(y)); m.stone((x, y, 5.3), (.5, l, .26), 'Snow', int(y * 7 + 60), 16, flat=-.3, mirror=True)
    m.seat = (0, .6, 4.6)

@K.prop(nodes={'FlagTail': (1.75, 5.2, 3.2), 'LampA': (-1.35, 5.75, 2.3), 'LampB': (.55, 5.75, 2.3)})
def sled_start(m):
    """Дворовые санки-собака: морду сколотили из трёх досок (одно ухо загнулось, глаз из пуговицы), хвост из метлы виляет сзади.
    Спинка из куска штакетника, на ней лоскутное одеяло; правый полоз погнут и подвязан палкой; сзади на верёвках гремят две жестянки. Силуэт: торчащие доски-уши и пышная метла."""
    # полозья: левый целый, правый погнут
    tube(m, [(2.2, 5.9, 1.3), (2.2, 5.0, .6), (2.2, 3.6, .42), (2.2, 0, .42), (2.2, -3.4, .42), (2.2, -5.3, .85), (2.2, -6.5, 2.1), (2.2, -6.4, 3.5), (2.2, -5.5, 4.0)], .42, 'Wood2', 17, 7)
    tube(m, [(-2.2, 5.6, .8), (-2.2, 4.6, .42), (-2.2, 1.5, .42), (-2.2, -2.2, .42), (-2.25, -3.5, .62), (-2.95, -4.5, 1.5), (-2.75, -5.6, 2.0), (-3.0, -6.3, 3.1), (-3.75, -6.1, 4.1)], .42, 'Wood', 17, 7)
    m.beam((-2.0, -2.5, 1.0), (-3.35, -5.9, 2.75), .4, .4, 'Wood2', bevel=.08); bind(m, (-2.42, -3.75, .98), (-.25, -1, .6), .62); bind(m, (-2.9, -5.25, 1.95), (0, -1, .5), .62)
    for x, y, c in ((2.15, -2.7, 'Wood'), (2.15, .4, 'Wood'), (2.15, 3.5, 'Dark'), (-2.15, -1.6, 'Dark'), (-2.15, 3.5, 'Wood')): m.box((x, y, 1.35), (.72, .95, 1.5), c, rot=(0, -5 if x > 0 else 6, y * 2), bevel=.1, taper=(.85, .8))
    m.cyl((-2.15, .3, .7), (-2.15, .3, 2.0), .62, .56, 'Red', 9, .08)                                # вместо ножки банка из-под краски
    for y in (-2.7, .4, 3.5): m.box((0, y, 2.05), (5.2, .8, .44), 'Dark', bevel=.1)
    # настил: доски разной длины, одна крашеная
    for i, (x, y0, y1, c, a) in enumerate(((-2.05, -4.3, 4.7, 'Wood2', 1.2), (-1.03, -4.9, 5.4, 'Wood', -.6), (0, -4.6, 5.0, 'Wood2', .5), (1.03, -5.0, 5.5, 'Ice2', -.8), (2.06, -4.2, 4.6, 'Wood', 1.0))):
        m.box((x, (y0 + y1) / 2, 2.46 + .05 * (i % 2)), (.96, y1 - y0, .42), c, rot=(0, 0, a), bevel=.1)
        for y in (-2.7, .4, 3.5): m.cyl((x + .1 * (i % 3 - 1), y, 2.6), (x + .1 * (i % 3 - 1), y, 2.78), .15, .11, 'Iron', 6)
    m.box((-1.5, -1.6, 2.72), (1.5, 1.3, .14), 'Pale', rot=(0, 0, 12), bevel=.05)
    for q in ((-2.05, -2.0), (-1.0, -2.05), (-.95, -1.15), (-2.0, -1.15)): m.cyl((*q, 2.75), (*q, 2.88), .13, .1, 'Iron', 6)
    # морда из досок
    n0 = len(m.t); tri = lambda q, y0, y1: ([(x, y0, z) for x, z in q] + [(x, y1, z) for x, z in q], [tuple(range(len(q))), tuple(range(len(q), 2 * len(q)))] + [(i, (i + 1) % len(q), len(q) + (i + 1) % len(q), len(q) + i) for i in range(len(q))])
    for x, z0, z1, c in ((-1.15, -.1, 3.0, 'Wood2'), (0, -.3, 3.35, 'Wood'), (1.15, 0, 3.1, 'Wood2')): m.box((x, 0, (z0 + z1) / 2), (1.12, .46, z1 - z0), c, rot=(0, x * 1.6, 0), bevel=.1)
    m.box((0, .38, .7), (3.5, .4, .6), 'Dark', rot=(0, 2, 0), bevel=.08); m.box((0, .38, 2.5), (3.5, .4, .6), 'Dark', rot=(0, -3, 0), bevel=.08)
    m.faces(*tri([(.55, 2.85), (1.75, 2.75), (2.0, 4.9)], -.2, .28), 'Wood'); m.faces(*tri([(.85, 3.0), (1.55, 2.95), (1.75, 4.2)], -.34, 0), 'Red')
    m.faces(*tri([(-.5, 2.8), (-1.75, 2.7), (-2.05, 3.7), (-1.2, 3.95)], -.2, .28), 'Wood'); m.faces([(-2.1, -.3, 3.55), (-1.15, -.3, 3.95), (-1.9, -1.35, 3.0), (-2.1, .2, 3.75), (-1.15, .2, 4.15), (-2.0, -1.45, 3.3)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], 'Wood2')
    m.cyl((-.85, -.2, 1.95), (-.85, -.36, 1.95), .86, .82, 'Dark', 9); m.cyl((-.85, -.3, 1.95), (-.85, -.52, 1.95), .56, .5, 'Snow', 10, .05); m.cyl((-.78, -.45, 1.92), (-.78, -.62, 1.92), .3, .26, 'Dark', 8)
    m.cyl((.92, -.2, 1.98), (.92, -.5, 1.98), .5, .44, 'Gold', 10, .05)
    for a in (45, -45): m.box((.92, -.52, 1.98), (.62, .14, .14), 'Dark', rot=(0, a, 0), bevel=0)
    m.box((0, -.95, .85), (1.75, 1.7, 1.15), 'Fur', rot=(4, 0, 0), bevel=.2, taper=(.8, .9)); m.stone((0, -1.85, 1.35), (.5, .36, .38), 'Dark', 3, 16, flat=-9); m.box((0, -1.83, .68), (.16, .1, .6), 'Dark', bevel=0); m.box((0, -.98, .36), (1.8, 1.72, .14), 'Dark', rot=(4, 0, 0), bevel=0)
    slab(m, [[(x * w, -1.45 - f, .42 - z) for x in (-.36, 0, .36)] for w, f, z in ((1, 0, 0), (1.1, .5, .12), (1.15, .75, .6), (.6, .75, 1.05))], .2, 'Red')
    m.turn(n0, rot=(-9, 0, 0), at=(0, -4.75, 2.55))
    tube(m, [(2.2, -5.75, 3.95), (1.5, -6.9, 2.9), (0, -7.6, 2.35), (-1.9, -7.2, 2.7), (-3.45, -6.2, 3.7)], .17, 'Rope', 10, 5)
    bind(m, (2.2, -5.95, 3.85), (0, 1, .5), .56, 2); bind(m, (-3.45, -6.2, 3.65), (-.7, 0, 1), .56, 2)
    # подушка с заплаткой, из угла лезет пух
    pillow(m, (0, .7, 3.15), (3.9, 3.5, 1.15), 'Red', rot=(0, 0, 4)); m.box((.75, .1, 3.72), (1.3, 1.2, .16), 'Ice2', rot=(-6, 5, 14), bevel=.05)
    for x, y, a in ((.2, -.4, 14), (.9, -.62, 14), (1.45, .1, 104), (1.2, .75, 14), (.5, .72, 14), (.1, .25, 104)): m.box((x, y, 3.8 - .05 * abs(x)), (.34, .12, .1), 'Snow', rot=(0, 0, a), bevel=0)
    tuft(m, (-1.75, -.75, 3.2), 5, .8, .24, ['Snow', 'Pale'], up=(-1, -.8, .4), group='fur')
    # спинка: штакетник
    n0 = len(m.t)
    for x, h, w, c in ((-1.95, 4.4, .82, 'Snow'), (-.98, 5.1, .84, 'Fur'), (0, 4.7, .84, 'Snow'), (.98, 5.3, .84, 'Fur')): m.faces(*tri([(x - w / 2, 0), (x + w / 2, 0), (x + w / 2, h - .7), (x, h), (x - w / 2, h - .7)], -.2, .2), c)
    m.faces(*tri([(1.55, 0), (2.38, 0), (2.38, 2.9), (2.1, 3.3), (1.95, 2.75), (1.55, 3.5)], -.2, .2), 'Snow')
    for z, a in ((1.1, 1), (3.0, -2)): m.box((0, .42, z), (4.9, .44, .6), 'Wood', rot=(0, a, 0), bevel=.1)
    m.turn(n0, rot=(-9, 0, 0), at=(0, 2.95, 2.6))
    # лоскутное одеяло через спинку до самого пола кормы
    Q = ('Red', 'Gold', 'Ice2', 'Leaf', 'Fur', 'Vio'); C = [[0, 4, 2, 1], [1, 3, 0, 4], [4, 0, 0, 2], [2, 0, 0, 3], [3, 1, 4, 0]]; Z = ((3.62, 6.0), (4.25, 6.2), (4.75, 5.35), (5.05, 4.35), (5.3, 3.35), (5.6, 2.45))
    slab(m, [[((j - 2) * (.98 + .02 * i) - .12, y + .12 * math.sin(j * 2.1 + i), z - .14 * abs(j - 2) + (.3 * math.sin(j * 1.9) if i == 5 else 0)) for j in range(5)] for i, (y, z) in enumerate(Z)], .3, lambda i, j, s: Q[C[i][j]] if s else 'Fur')
    m.box((-.12, 5.13, 4.4), (1.9, .2, 1.95), 'Snow', rot=(-14, 0, 0), bevel=.08); pawmark(m, (-.12, 5.26, 4.38), (0, 1, .25), .82, 'Red', .3)
    # хвост: метла прутьями вверх
    b = dict(bone='FlagTail'); tube(m, [(1.75, 5.0, 2.3), (1.85, 5.5, 4.2), (2.05, 6.1, 6.0), (2.15, 6.5, 7.0)], .24, 'Wood', 6, 6, **b); m.box((1.75, 5.05, 2.7), (.9, .8, .5), 'Dark', bevel=.1)
    d = unit(A(.1, .4, 1)); o = A(2.12, 6.4, 6.8); bind(m, o + d * .15, d, .58, 3, .28, 'Red', **b)
    for r, (k, l, c) in enumerate(((7, 2.6, 'Rope'), (6, 3.1, 'Gold'), (1, 3.5, 'Rope'))):
        for i in range(k): a = 2 * math.pi * (i + .5 * r) / k; e = A(math.cos(a), math.sin(a) * .8, 0) * (1 - .45 * r) if k > 1 else A(0, 0, 0); m.lock([o + e * .3, o + e * .95 + d * l * .5, o + e * 1.5 + d * l + A(.1, .5, 0)], .42, .3, tuple(e + A(0, 0, .1)), [c], 'FlagTail', 'fur', n=3, w0=.6, peak=.5, mirror=False)
    # жестянки на верёвках
    for node, (x, z, c, a) in {'LampA': (-1.35, 1.15, 'Red', 14), 'LampB': (.55, .95, 'Leaf', -10)}.items():
        tube(m, [(x, 5.55, 2.45), (x, 5.95, 2.1), (x, 6.0, z + .5)], .1, 'Rope', 4, 5, bone=node); n0 = len(m.t)
        m.lathe([(.4, -.55), (.46, -.5), (.46, -.32), (.42, -.3), (.42, .3), (.46, .32), (.46, .5), (.4, .55)], ['Pale', 'Pale', 'Pale', c, 'Pale', 'Pale', 'Pale'], sides=9, bone=node); m.turn(n0, rot=(20, a, 0), at=(x, 6.05, z))
    m.stone((-1.9, -3.3, 2.8), (.7, .9, .3), 'Snow', 8, 14, flat=-.3); m.stone((2.0, 1.9, 2.75), (.5, .8, .28), 'Snow', 9, 14, flat=-.3)
    m.seat = (0, .6, 3.6)

K.done()
