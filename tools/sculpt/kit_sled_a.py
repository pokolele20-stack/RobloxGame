"""Сани 1–4: санки, нарты, лесной чёлн, хрустальная карета. Перед в -Y, полозья на полу, длина 12–15, ширина 6–7. m.seat: где сидит ездок."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('sled_a', {'Wood': '#A8612E', 'Wood2': '#C98343', 'Dark': '#5A3020', 'Red': '#E23B4B', 'Red2': '#A81E3C', 'Gold': '#FFC23A', 'Snow': '#F4FAFF', 'Iron': '#4C5A78', 'Fur': '#E9E2DA', 'Fur2': '#A89A98', 'Rope': '#E8CF9A', 'Leaf': '#5DBB3F', 'Leaf2': '#2F7F3C', 'Moss': '#93D84E', 'Bark': '#6B4A34', 'Cap': '#F2503F',
    'Ice': '#7FD6FF', 'Ice2': '#3E9BE8', 'Vio': '#8A5CF0', 'Vio2': '#5A35C4', 'Pink': '#F2A6FF', 'Pale': '#E6F3FF', 'Glow': '#FFE27A', 'GlowIce': '#8FF6FF', 'GlowPink': '#FF8FE8', 'Geode': '#43306E', 'Rose': '#EE3F98'})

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
    for i in range(n): m.cyl(o + d * h * i, o + d * h * (i + 1.04), r * (1 + .06 * (i % 2)), r * (1 + .06 * ((i + 1) % 2)), color, 6, .07, bone=bone, mirror=mirror)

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

@K.prop(nodes={'FlagTail': (2.25, 5.0, 2.9), 'LampA': (-1.35, 5.75, 2.3), 'LampB': (.55, 5.75, 2.3)})
def sled_start(m):
    """Дворовые санки-собака: морду сколотили из трёх досок (одно ухо загнулось, глаз из пуговицы), хвост из метлы виляет сзади.
    Спинка из куска штакетника, на ней лоскутное одеяло; правый полоз погнут и подвязан палкой; сзади на верёвках гремят две жестянки. Силуэт: торчащие доски-уши и пышная метла."""
    # полозья: левый целый, правый погнут
    tube(m, [(2.2, 5.9, 1.3), (2.2, 5.0, .6), (2.2, 3.6, .42), (2.2, 0, .42), (2.2, -3.4, .42), (2.2, -5.3, .85), (2.2, -6.5, 2.1), (2.2, -6.4, 3.5), (2.2, -5.5, 4.0)], .42, 'Wood2', 17, 7)
    tube(m, [(-2.2, 5.6, .8), (-2.2, 4.6, .42), (-2.2, 1.5, .42), (-2.2, -2.2, .42), (-2.25, -3.5, .62), (-2.75, -4.5, 1.5), (-2.5, -5.6, 2.0), (-2.65, -6.3, 3.1), (-3.2, -6.1, 4.1)], .42, 'Wood', 17, 7)
    m.beam((-2.0, -2.5, 1.0), (-2.95, -5.9, 2.75), .4, .4, 'Wood2', bevel=.08); bind(m, (-2.38, -3.75, .98), (-.25, -1, .6), .62); bind(m, (-2.65, -5.25, 1.95), (0, -1, .5), .62)
    for x, y, c in ((2.15, -2.7, 'Wood'), (2.15, .4, 'Wood'), (2.15, 3.5, 'Dark'), (-2.15, -1.6, 'Dark'), (-2.15, 3.5, 'Wood')): m.box((x, y, 1.35), (.72, .95, 1.5), c, rot=(0, -5 if x > 0 else 6, y * 2), bevel=.1, taper=(.85, .8))
    m.cyl((-2.15, .3, .7), (-2.15, .3, 2.0), .62, .56, 'Red', 9, .08)                                # вместо ножки банка из-под краски
    for y in (-2.7, .4, 3.5): m.box((0, y, 2.05), (5.2, .8, .44), 'Dark', bevel=.1)
    # настил: доски разной длины, одна крашеная
    for i, (x, y0, y1, c, a) in enumerate(((-2.05, -4.3, 4.7, 'Wood2', 1.2), (-1.03, -4.9, 5.4, 'Wood', -.6), (0, -4.6, 5.0, 'Wood2', .5), (1.03, -5.0, 5.5, 'Ice2', -.8), (2.06, -4.2, 4.6, 'Wood', 1.0))):
        m.box((x, (y0 + y1) / 2, 2.46 + .05 * (i % 2)), (.96, y1 - y0, .42), c, rot=(0, 0, a), bevel=.1)
        for y in (-2.7, .4, 3.5): m.cyl((x + .1 * (i % 3 - 1), y, 2.6), (x + .1 * (i % 3 - 1), y, 2.78), .16, .1, 'Iron', 5)
    m.box((-1.5, -1.6, 2.72), (1.5, 1.3, .14), 'Pale', rot=(0, 0, 12), bevel=.05)
    for q in ((-2.05, -2.0), (-1.0, -2.05), (-.95, -1.15), (-2.0, -1.15)): m.cyl((*q, 2.75), (*q, 2.88), .13, .1, 'Iron', 6)
    # морда из досок
    n0 = len(m.t); tri = lambda q, y0, y1: ([(x, y0, z) for x, z in q] + [(x, y1, z) for x, z in q], [tuple(range(len(q))), tuple(range(len(q), 2 * len(q)))] + [(i, (i + 1) % len(q), len(q) + (i + 1) % len(q), len(q) + i) for i in range(len(q))])
    for x, z0, z1, c in ((-1.15, -.1, 3.0, 'Wood2'), (0, -.3, 3.35, 'Wood'), (1.15, 0, 3.1, 'Wood2')): m.box((x, 0, (z0 + z1) / 2), (1.12, .46, z1 - z0), c, rot=(0, x * 1.6, 0), bevel=.1)
    m.box((0, .38, .7), (3.5, .4, .6), 'Dark', rot=(0, 2, 0), bevel=.08); m.box((0, .38, 2.5), (3.5, .4, .6), 'Dark', rot=(0, -3, 0), bevel=.08)
    m.faces(*tri([(.55, 2.85), (1.75, 2.75), (2.0, 4.9)], -.2, .28), 'Wood'); m.faces(*tri([(.85, 3.0), (1.55, 2.95), (1.75, 4.2)], -.34, 0), 'Red')
    m.faces(*tri([(-.5, 2.8), (-1.75, 2.7), (-2.05, 3.8), (-.95, 4.05)], -.2, .28), 'Wood'); m.faces([(-2.15, -.15, 3.62), (-.85, -.15, 3.92), (-1.85, -1.15, 2.35), (-2.15, .32, 3.95), (-.85, .32, 4.25), (-1.95, -1.55, 2.6)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], 'Wood2')
    m.cyl((-.85, -.2, 1.95), (-.85, -.36, 1.95), .86, .82, 'Dark', 9); m.cyl((-.85, -.3, 1.95), (-.85, -.52, 1.95), .56, .5, 'Snow', 10, .05); m.cyl((-.78, -.45, 1.92), (-.78, -.62, 1.92), .3, .26, 'Dark', 8)
    m.cyl((.92, -.2, 1.98), (.92, -.5, 1.98), .5, .44, 'Gold', 10, .05)
    for a in (45, -45): m.box((.92, -.52, 1.98), (.62, .14, .14), 'Dark', rot=(0, a, 0), bevel=0)
    m.box((0, -.95, .85), (1.75, 1.7, 1.15), 'Fur', rot=(4, 0, 0), bevel=.2, taper=(.8, .9)); m.stone((0, -1.85, 1.35), (.5, .36, .38), 'Dark', 3, 16, flat=-9); m.box((0, -1.83, .68), (.16, .1, .6), 'Dark', bevel=0); m.box((0, -.98, .36), (1.8, 1.72, .14), 'Dark', rot=(4, 0, 0), bevel=0)
    slab(m, [[(x * w, -1.45 - f, .42 - z) for x in (-.36, 0, .36)] for w, f, z in ((1, 0, 0), (1.1, .5, .12), (1.15, .75, .6), (.6, .75, 1.05))], .2, 'Red')
    m.turn(n0, rot=(-9, 0, 0), at=(0, -4.75, 2.55))
    # вязаный шарф на доске-шее
    tube(m, [(.9, -5.6, 2.8), (1.75, -5.35, 3.0), (2.1, -4.7, 3.15), (1.6, -4.15, 3.2), (0, -3.95, 3.15), (-1.6, -4.15, 3.2), (-2.1, -4.7, 3.15), (-1.75, -5.35, 3.0), (-.9, -5.6, 2.8)], .4, 'Red', 14, 6)
    m.stone((1.75, -4.0, 3.25), (.55, .5, .5), 'Red2', 5, 14, flat=-9); slab(m, [[(1.75 + x * (1 + .1 * i), y, z) for x in (-.42, .42)] for i, (y, z) in enumerate(((-3.8, 3.3), (-3.2, 3.4), (-2.6, 3.0), (-2.1, 2.88), (-1.5, 2.88)))], .3, lambda i, j, s: ('Red', 'Snow')[i % 2])
    tube(m, [(2.2, -5.75, 3.95), (1.5, -6.9, 2.9), (0, -7.6, 2.35), (-1.8, -7.2, 2.7), (-2.9, -6.2, 3.7)], .17, 'Rope', 9, 5)
    bind(m, (2.2, -5.95, 3.85), (0, 1, .5), .56, 2); bind(m, (-2.9, -6.2, 3.65), (-.6, 0, 1), .56, 2)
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
    slab(m, [[((j - 2) * (.98 + .02 * i) - .25, y + .12 * math.sin(j * 2.1 + i), z - .14 * abs(j - 2) + (.3 * math.sin(j * 1.9) if i == 5 else 0)) for j in range(5)] for i, (y, z) in enumerate(Z)], .3, lambda i, j, s: Q[C[i][j]] if s else 'Fur')
    m.box((-.25, 5.14, 4.4), (2.1, .26, 2.15), 'Snow', rot=(15, 0, 0), bevel=.08); pawmark(m, (-.25, 5.33, 4.4), (0, 1, .27), .98, 'Red', .34)
    for x, z in ((-1.13, 5.25), (-.25, 5.42), (.63, 5.25), (-1.18, 3.6), (-.25, 3.38), (.67, 3.6)): m.box((x, 5.3 - .27 * (z - 4.4), z), (.4, .16, .13), 'Gold', rot=(15, 40 * x, 0), bevel=0)
    # хвост: метла прутьями вверх
    b = dict(bone='FlagTail'); tube(m, [(2.2, 4.9, 1.7), (2.35, 5.4, 4.0), (2.5, 6.1, 6.0), (2.5, 6.5, 7.0)], .25, 'Wood', 6, 6, **b); bind(m, (2.22, 4.97, 2.45), (.05, .2, 1), .5, 4, .22)
    d = unit(A(.05, .4, 1)); o = A(2.47, 6.4, 6.8); bind(m, o + d * .15, d, .58, 3, .28, 'Red', **b)
    for r, (k, l, c) in enumerate(((7, 2.6, 'Rope'), (6, 3.1, 'Gold'), (1, 3.5, 'Rope'))):
        for i in range(k): a = 2 * math.pi * (i + .5 * r) / k; e = A(math.cos(a), math.sin(a) * .8, 0) * (1 - .45 * r) if k > 1 else A(0, 0, 0); m.lock([o + e * .3, o + e * .95 + d * l * .5, o + e * 1.5 + d * l + A(.1, .5, 0)], .42, .3, tuple(e + A(0, 0, .1)), [c], 'FlagTail', 'fur', n=3, w0=.6, peak=.5, mirror=False)
    # жестянки на верёвках
    for node, (x, z, c, a) in {'LampA': (-1.35, 1.15, 'Red', 14), 'LampB': (.55, .95, 'Leaf', -10)}.items():
        tube(m, [(x, 5.55, 2.45), (x, 5.95, 2.1), (x, 6.0, z + .5)], .1, 'Rope', 4, 5, bone=node); n0 = len(m.t)
        m.lathe([(.4, -.55), (.46, -.5), (.46, -.32), (.42, -.3), (.42, .3), (.46, .32), (.46, .5), (.4, .55)], ['Pale', 'Pale', 'Pale', c, 'Pale', 'Pale', 'Pale'], sides=9, bone=node); m.turn(n0, rot=(20, a, 0), at=(x, 6.05, z))
    m.stone((-1.9, -3.3, 2.8), (.7, .9, .3), 'Snow', 8, 14, flat=-.3); m.stone((2.0, 1.9, 2.75), (.5, .8, .28), 'Snow', 9, 14, flat=-.3)
    m.seat = (0, .6, 3.6)

def leaf(m, at, d, n, l, w, colors, bend=.3, fold=.35, nu=6, lobes=.2, bone='Body', mirror=False, t=.2):
    """Крупный лист: at черешок, d куда растёт, n куда смотрит лицо, l длина, w полуширина. colors: две половины лица, две половины изнанки, жилка. bend отгиб кончика назад."""
    d = unit(A(*d)); n = unit(A(*n) - d * (A(*n) @ d)); x = np.cross(d, n); G = []
    for i in range(nu + 1):
        s = i / nu; k = w * math.sin(math.pi * min(.999, .06 + .94 * s) ** .8) ** .8 * (1 - lobes * (i % 2)) if i < nu else 0; c = A(*at) + d * l * (s - .12 * bend * s * s) - n * bend * l * s * s
        G.append([c + x * v * k + n * fold * abs(v) * k + d * .1 * l * (.5 - abs(v)) * (s if 0 < i < nu else 0) for v in (-1, -.5, 0, .5, 1)])
    slab(m, G, t, lambda i, j, s: colors[(2 if s >= 0 else 0) + (j > 1)], bone, 'leaf', mirror)
    P = [G[i][2] for i in range(nu + 1)]; tube(m, P, lambda s: w * .15 * (1.25 - s), colors[4], 4, 4, bone, 'leaf', mirror, True)

def toadstool(m, at, h, r, cap, lean=(0, 0), dots='Snow', bone='Body', nd=5, mirror=False, seed=1):
    """Гриб с пухлой шляпкой: h высота ножки, r радиус шляпки."""
    n0 = len(m.t); o = dict(bone=bone, mirror=mirror); m.lathe([(r * .42, -.2), (r * .3, h * .5), (r * .36, h)], ['Fur'], sides=5, **o); m.lathe([(r * .38, -.05 * r), (r * .96, -.02 * r), (r * 1.02, .2 * r), (r * .72, .6 * r), (0, .82 * r)], ['Rope', cap, cap, cap], (0, 0, h), sides=8, **o)
    for i in range(nd):
        a, e = 2.4 * i + seed, (.5, .95, .62)[i % 3] if i else 1.45; q = A(math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)); c = A(0, 0, h) + q * A(r * .93, r * .93, r * .74); u = unit(np.cross(q, A(.2, .3, 1))); v = np.cross(q, u); V = [c - q * .06 + (u * math.cos(k * 1.2566) + v * math.sin(k * 1.2566)) * r * .24 for k in range(5)]; m.faces(V + [c + q * .13 * r], [(k, (k + 1) % 5, 5) for k in range(5)], dots, **o)
    m.turn(n0, rot=(lean[0], lean[1], 0), at=at)

def firefly(m, at, node, k=1.0, body='Glow'):
    """Банка со светлячком на верёвке: at точка подвеса."""
    x, y, z = at; n0 = len(m.t); b = dict(bone=node); m.cyl((0, 0, .05), (0, 0, -.6), .09, .09, 'Rope', 5, **b); m.lathe([(.4, -1.12), (.5, -.95), (.5, -.62), (.3, -.52)], ['Rope', 'Wood2', 'Wood'], sides=7, **b)
    m.lathe([(.5, -2.35), (.76, -2.1), (.74, -1.45), (.42, -1.1)], [body], sides=7, **b); m.lathe([(.5, -2.55), (.66, -2.42), (.62, -2.24)], ['Wood2'], sides=7, **b)
    for a in range(4): a = a * math.pi / 2 + math.pi / 4; q = A(math.cos(a), math.sin(a), 0); m.beam(q * .46 + A(0, 0, -1.05), q * .8 + A(0, 0, -1.5), .13, .13, 'Rope', bevel=0, **b); m.beam(q * .8 + A(0, 0, -1.45), q * .68 + A(0, 0, -2.4), .13, .13, 'Rope', bevel=0, **b)
    for q in (1, -1): m.badge('Dark', [[(-.12, -.3), (.12, -.3), (.16, .05), (0, .22), (-.16, .05)]], (0, q * .74, -1.8), (0, q, .05), thick=.16, bone=node); m.badge('Pale', [[(.08, 0), (.44, .1), (.4, .32), (.1, .12)], [(-.08, 0), (-.1, .12), (-.4, .32), (-.44, .1)]], (0, q * .76, -1.78), (0, q, .05), thick=.14, bone=node)
    m.turn(n0, k=k, at=(x, y, z))

@K.prop(nodes={'LampA': (0, -7.75, 5.3), 'LampB': (-2.35, 7.3, 9.0), 'FlagLeaf': (0, 4.0, 4.6)})
def sled_moss(m):
    """Лесной чёлн: поваленный ствол с выбранной серединой едет на собственных корнях. Нос: дупло, из которого смотрят два горящих глаза, над ним корень-завиток с банкой светлячков.
    Корма: спил с годовыми кольцами, над ним трон из пяти огромных листьев и ветка с фонарём, сбоку семейка мухоморов. Мох свисает с бортов языками. Силуэт: бревно, завиток, веер листьев."""
    h = lambda i, j: math.sin(i * 12.9898 + j * 78.233) * 43758.5453 % 1
    C, R = 3.35, lambda y: 2.5 + .018 * max(0, -y - 1) ** 2 + .02 * max(0, y - 1.5) ** 2; at = lambda y, a, r: A(r * math.sin(math.radians(a)), y, C - r * math.cos(math.radians(a)))
    bark = lambda i, j, s: ('Bark', 'Dark', 'Bark', 'Bark')[int(h(i // 2, j) * 4)] if s > 0 else ('Rope' if s == 0 else ('Wood2', 'Wood')[j % 2])
    # ствол: лодка с выбранной серединой и два целых кольца по концам
    slab(m, [[at(y, a, R(y) + .13 * (h(i, j) - .5)) for j, a in enumerate(np.linspace(-126, 126, 11))] for i, y in enumerate(np.linspace(-4.2, 4.2, 7))], .5, bark)
    slab(m, [[at(y + .25 * (h(i, j % 12) - .5) * (i == 0), a, R(y) - .06 + .16 * (h(i + 9, j % 12) - .5)) for j, a in enumerate(np.linspace(-180, 180, 13))] for i, y in enumerate((-5.5, -4.6, -3.6))], .56, lambda i, j, s: bark(i, j, 1) if s > 0 else ('Rope' if s == 0 else 'Dark'))
    m.cyl((0, -4.3, C), (0, -3.75, C), 2.5, 2.5, 'Dark', 12); m.cyl((0, -3.8, C), (0, -3.5, C), 2.35, 2.2, 'Wood2', 12); m.cyl((0, -3.6, C), (0, -3.38, C), 1.6, 1.5, 'Wood', 12)
    m.cyl((0, 3.7, C), (0, 5.0, C), 2.72, 2.9, 'Bark', 12, .1)
    for r, y, c in ((2.55, 5.12, 'Rope'), (2.12, 5.24, 'Wood2'), (1.68, 5.36, 'Rope'), (1.22, 5.48, 'Wood2'), (.76, 5.6, 'Rope'), (.36, 5.72, 'Wood')): m.cyl((.12 * (2.6 - r), 4.9, C - .1 * (2.6 - r)), (.12 * (2.6 - r), y, C - .1 * (2.6 - r)), r, r * .985, c, 12)
    for a, r0, r1 in ((205, .5, 2.6), (75, 1.3, 2.6), (318, 1.6, 2.6)): q = at(0, a, 1); m.faces([A(q[0] * r0, 5.2, C + (q[2] - C) * r0), A(q[0] * r1, 5.0, C + (q[2] - C) * r1) + A(.2, 0, .1), A(q[0] * r1, 5.0, C + (q[2] - C) * r1) - A(.2, 0, .1), A(q[0] * r0, 5.8, C + (q[2] - C) * r0), A(q[0] * r1, 5.32, C + (q[2] - C) * r1) + A(.2, 0, .1), A(q[0] * r1, 5.32, C + (q[2] - C) * r1) - A(.2, 0, .1)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], 'Dark')
    for i in range(12):      # полосы коры
        a = (-78, -58, -38, 38, 58, 78)[i % 6] + 9 * (i // 6); y = (-3.0, .6)[i // 6] + 1.2 * (h(i, 3) - .5); q = at(y, a, R(y) + .2); m.lock([q, at(y + 1.5, a + 2, R(y + 1.5) + .42), at(y + 3.0, a + 4, R(y + 3.0) + .2)], .4, .2, tuple(at(0, a, 1) - A(0, 0, C)), [('Bark', 'Dark')[i % 3 == 0]], 'Body', 'bark', n=2, w0=.6, mirror=False)
    # глаза в дупле
    for x, r in ((-.85, .56), (.8, .5)): m.cyl((x, -4.2, C + .1), (x, -4.6, C + .1), r, r * .9, 'Glow', 9); m.cyl((x * .92, -4.5, C + .05), (x * .92, -4.72, C + .05), r * .46, r * .4, 'Dark', 7)
    # корни-полозья и корни-ноги
    tube(m, [(2.6, 6.9, 2.6), (2.65, 6.7, 1.5), (2.65, 5.6, .6), (2.7, 3.0, .5), (2.7, 0, .5), (2.7, -3.4, .5), (2.75, -5.6, .85), (2.8, -7.1, 2.1), (2.75, -7.1, 3.7), (2.7, -5.9, 4.2), (2.7, -5.3, 3.4), (2.7, -5.8, 2.8)], lambda s: .56 * min(1, .55 + 5 * s) * (1 - .62 * max(0, s - .72) / .28), 'Wood', 20, 6, mirror=True, tip=True, wave=.05)
    for y, z, l, sd in ((-6.3, 1.75, .8, 1), (-1.9, .95, 1.1, 2), (2.0, .95, .9, 3), (6.0, 1.05, .8, 4)): m.stone((2.72, y, z), (.52, l, .3), 'Moss' if sd % 2 else 'Leaf', 90 + sd, 14, rot=((44, 0, 0, -30)[sd - 1], 0, 0), flat=-.3, mirror=True)
    for y, k in ((-3.6, -.9), (-.2, .5), (3.4, .9)): tube(m, [(1.5, y - k * .3, 1.9), (2.25, y, 1.75), (2.75, y + k * .7, .95), (2.7, y + k * 1.7, .5)], lambda s: .62 - .22 * s, 'Bark', 4, 5, mirror=True)
    tube(m, [(1.9, -4.6, 2.3), (2.0, -6.0, 1.7), (1.5, -7.0, 1.9), (1.2, -7.2, 2.7), (1.55, -6.8, 3.0)], lambda s: .42 * (1 - .6 * s), 'Bark', 6, 5, mirror=True, tip=True)
    # корень-завиток над дуплом
    tube(m, [(0, -3.4, 5.6), (0, -4.7, 6.4), (0, -6.1, 7.4), (0, -7.6, 7.5), (0, -8.5, 6.5), (0, -8.1, 5.4), (0, -7.1, 5.4), (0, -6.9, 6.2), (0, -7.4, 6.5)], lambda s: .82 * (1 - .72 * s), 'Wood', 18, 7, tip=True, wave=.05); tube(m, [(.9, -3.6, 5.5), (.9, -4.9, 6.0), (1.3, -6.0, 6.9), (2.0, -6.4, 7.2), (2.2, -5.9, 6.7)], lambda s: .42 * (1 - .6 * s), 'Bark', 6, 5, mirror=True, tip=True)
    firefly(m, (0, -7.75, 5.3), 'LampA', .95)
    # мох: языки через борт и шапки по концам
    for s in (1, -1):
        G = []
        for i, y in enumerate(np.linspace(-3.9, 3.9, 14)): dr = (10, 44, 26, 62, 34, 16, 40, 20)[(i + (s > 0) * 3) % 8] + 12 * h(i, s); r = R(y); G.append([at(y, s * 116, r - .5), at(y, s * 127, r - .25), at(y, s * 124, r + .4), at(y, s * (120 - dr * .5), r + .42), at(y, s * (120 - dr), r + .3)])
        for i, y in ((2, -2.7), (5, -.9), (8, .9), (11, 2.7)): m.stone(at(y, s * (127 - 6 * (i % 2)), R(y) + .22), (.62, .7 + .3 * h(i, 8), .42), 'Moss' if i % 3 else 'Leaf', 40 + i, 12, rot=(0, s * 50, 0), flat=-.4)
        slab(m, G if s < 0 else [g[::-1] for g in G], .34, lambda i, j, q: 'Leaf' if h(i // 2, 5) < .35 or (j if s < 0 else 3 - j) == 3 else 'Moss', group='moss')
    for y, a0, a1, k, w, sd in ((-4.6, 92, 268, 9, .95, 3), (4.4, 96, 264, 9, .9, 7)):
        for i in range(k): a = a0 + (a1 - a0) * i / (k - 1); q = at(y, a, R(y) + .2); m.stone(q, (.62 + .2 * h(i, sd), w, .5 + .14 * h(sd, i)), ('Leaf', 'Moss', 'Moss')[i % 3], sd * 10 + i, 12, rot=(0, 180 - a, 0), flat=-.5)
        for i in range(k - 1): a = a0 + (a1 - a0) * (i + .5) / (k - 1); y1 = y + (.85 if y > 0 else -.95); q = at(y1, a, R(y) + .25); m.lock([q, at(y1 + (.35 if y > 0 else -.35), a, R(y) - .1), at(y1 + (.3 if y > 0 else -.3), a, R(y) - .75 - .7 * h(i, sd))], .42, .2, (0, 1 if y > 0 else -1, .2), [('Leaf2', 'Leaf')[i % 2]], 'Body', 'moss', n=3, w0=.9, mirror=False)
    # сиденье: кочка с цветами
    m.stone((0, 1.0, 2.9), (1.95, 2.3, 1.15), 'Leaf', 5, 26, flat=-.6, top='Moss', topn=.72)
    for x, y, z in ((-1.35, -.4, 3.7), (1.4, .2, 3.7), (1.15, 5.35, 6.35), (-1.15, -3.9, 6.2)):
        for i in range(5): a = 2 * math.pi * i / 5 + x; q = A(math.cos(a), math.sin(a), 0); o = A(x, y, z); m.faces([o, o + q * .4 + A(-q[1], q[0], 0) * .28 + A(0, 0, .16), o + q * .72 + A(0, 0, .1), o + q * .4 - A(-q[1], q[0], 0) * .28 + A(0, 0, .16), o - A(0, 0, .25)], [(0, 1, 2, 3), (4, 1, 2), (4, 2, 3), (4, 3, 0), (4, 0, 1)], 'Pink')
        m.stone((x, y, z + .12), (.2, .2, .16), 'Gold', n=8, flat=-9)
    # трон из листьев
    b = dict(bone='FlagLeaf'); n0 = len(m.t)
    for a, l, w, y in ((58, 4.1, 1.25, .5), (-58, 4.1, 1.25, .5), (30, 5.6, 1.5, .25), (-30, 5.6, 1.5, .25), (0, 6.6, 1.75, -.05)): leaf(m, (.25 * math.sin(math.radians(a)), 3.95 + y, 4.6), (math.sin(math.radians(a)), .02, math.cos(math.radians(a))), (0, -1, .1), l, w, ('Moss', 'Leaf', 'Leaf', 'Leaf2', 'Moss'), bend=.14, lobes=.34, nu=7, **b)
    toadstool(m, (-2.15, -1.6, 5.1), .5, .5, 'Gold', (0, -20), nd=3, seed=2); toadstool(m, (2.2, 1.9, 5.1), .55, .6, 'Cap', (0, 20), nd=4, seed=3)
    # ветка с фонарём, мухоморы, трутовики
    tube(m, [(-1.5, 4.4, 5.6), (-2.3, 5.1, 7.0), (-2.6, 5.7, 8.6), (-2.5, 6.6, 9.5), (-2.35, 7.4, 9.2)], lambda s: .42 * (1 - .55 * s), 'Bark', 9, 6, tip=True); firefly(m, (-2.35, 7.3, 9.05), 'LampB', 1.1)
    leaf(m, (-2.6, 5.9, 8.9), (-.3, .7, .8), (.3, -.7, .6), 1.7, .55, ('Moss', 'Leaf', 'Leaf', 'Leaf2', 'Moss'), nu=4); leaf(m, (-2.5, 6.6, 9.4), (.5, .6, .8), (-.2, -.8, .6), 1.7, .55, ('Leaf', 'Moss', 'Moss', 'Leaf', 'Leaf2'), nu=4)
    toadstool(m, (1.75, 5.0, 5.0), 1.5, 1.25, 'Cap', (-14, 14), seed=1); toadstool(m, (2.75, 4.7, 4.0), 1.0, .85, 'Cap', (-14, 40), nd=4, seed=2); toadstool(m, (.75, 5.05, 5.7), .8, .62, 'Gold', (-24, -6), nd=3, seed=4)
    for x, z, r in ((-2.5, 3.9, .95), (-2.35, 2.7, .8), (-1.95, 1.75, .62)): m.lathe([(r * .5, -.16), (r, 0), (r * .86, .24), (0, .36)], ['Fur', 'GlowIce', 'Leaf2'], (x, 5.0, z), sides=9)
    toadstool(m, (1.1, -4.6, 6.0), .7, .7, 'Cap', (14, 20), nd=4, seed=5); toadstool(m, (-1.3, -4.4, 5.8), 1.0, .95, 'Cap', (16, -18), nd=5, seed=6)
    m.seat = (0, .9, 4.0)

HEART = [(0, .52), (.42, .92), (.9, .98), (1.28, .6), (1.3, .08), (.92, -.52), (0, -1.38), (-.92, -.52), (-1.3, .08), (-1.28, .6), (-.9, .98), (-.42, .92)]

def heart(m, at, k, d, colors, bone='Body'):
    """Гранёное сердце лицом вдоль Y. colors: скос, площадка; d полутолщина."""
    o = A(*at); g = lambda f, y: [o + A(x * f, 0, z * f + .05) * k + A(0, y, 0) for x, z in HEART]; m.loft([g(.6, -d), g(.96, -d * .3), g(.96, d * .3), g(.6, d)], [colors[0]] * 3, [{bone: 1.0}] * 4, 'gem', mirror=False)
    for y in (-1, 1): m.loft([g(.6, y * d * .96), g(.52, y * d * 1.12)], [colors[1]], [{bone: 1.0}] * 2, 'gem2', mirror=False)

def collar(m, a, d, r, h=.4, color='Gold', bone='Body', mirror=False, sides=7):
    """Золотой ободок у основания ребра или кристалла."""
    d = unit(A(*d)); a = A(*a); m.cyl(a - d * h / 2, a + d * h / 2, r, r, color, sides, .1, bone=bone, mirror=mirror)

@K.prop(nodes={'LampHeart': (0, 6.9, 7.6), 'SpinHalo': (0, 6.9, 6.2), 'LampL': (2.75, 5.3, 6.6), 'LampR': (-2.75, 5.3, 6.6)})
def sled_crystal(m):
    """Карета-друза: половинка жеоды в золотой оправе. По бортам четыре пары аметистовых рёбер, они растут от носа к корме и раскрыты, как бутон; за креслом корона из семи больших кристаллов.
    За кормой в золотых лапках парит гранёное сердце, вокруг него крутится венец осколков. Полозья из голубого льда с завитками. Нос: диадема с сапфиром. Силуэт: раскрытый бутон из шипов и сердце сзади."""
    h = lambda i, j: math.sin(i * 12.9898 + j * 78.233) * 43758.5453 % 1
    # ледяные полозья на золотых рессорах
    tube(m, [(2.75, 6.9, 3.2), (2.75, 7.0, 1.9), (2.75, 5.8, .7), (2.75, 3.5, .52), (2.75, 0, .52), (2.75, -3.6, .52), (2.75, -5.8, .95), (2.75, -7.2, 2.2), (2.75, -7.1, 3.9), (2.75, -5.9, 4.4), (2.75, -5.2, 3.6), (2.75, -5.7, 2.9)], lambda s: .54 * min(1, .6 + 5 * s) * (1 - .55 * max(0, s - .7) / .3), 'Ice', 20, 6, mirror=True, tip=True)
    m.box((2.75, -.1, .22), (1.3, 8.2, .44), 'Gold', bevel=.12, mirror=True)
    for y, l, w, a, c in ((-3.0, 1.5, .42, -.5, ('Ice2', 'Pale')), (-2.2, 1.0, .34, -.9, ('Ice', 'Pale')), (4.6, 1.7, .45, .6, ('Ice2', 'Pale')), (3.6, 1.1, .34, .3, ('Ice', 'Pale')), (5.6, 1.1, .34, .9, ('Ice', 'Pale'))): m.crystal((3.0, y, .7), (.55, a, 1), l, w, c, 'Body', sides=5)
    for y, k in ((-2.6, -1), (2.9, 1)): tube(m, [(1.2, y, 2.0), (2.2, y + .5 * k, 1.75), (3.0, y + .6 * k, 1.5), (2.75, y, .8)], .3, 'Gold', 7, 6, mirror=True)
    # чаша жеоды
    end = lambda y: 1 - (abs(y - .2) / 6.3) ** 2.6; Y = np.linspace(-4.9, 5.1, 8); sec = ((2.55, 5.0), (3.05, 4.2), (2.75, 3.0), (1.6, 2.0)); lift = lambda y: .05 * max(0, abs(y - .2) - 1.6) ** 2
    ring = lambda i, y: [(lambda k: A(x * end(y) * (1 + .07 * (h(i, k) - .5) * (0 < j < 3)), y + .5 * (h(i, k + 5) - .5) * (0 < i < 7), z + lift(y) * (1.1 - .22 * j)))(j) for j, (x, z) in enumerate(sec)]
    G = [[*[p * A(-1, 1, 1) for p in ring(i, y)], A(0, y, 1.7 + lift(y) * .5), *ring(i, y)[::-1]] for i, y in enumerate(Y)]
    slab(m, G, .5, lambda i, j, s: ('Vio', 'Vio2', 'Geode', 'Vio2')[int(h(i * 2, min(j, 7 - j)) * 4)] if s > 0 else 'Vio2')
    for x in (1, -1):
        P = [g[0 if x < 0 else 8] + A(0, 0, .12) for g in G]; tube(m, P, .32, 'Gold', 9, 6)
        for i in range(1, 7): m.stone(P[i] + A(.12 * x, 0, .3), (.3, .3, .26), ('GlowIce', 'Pink')[i % 2], 20 + i, 10, flat=-.4)
    for y, sg in ((-4.95, -1), (5.15, 1)): m.faces([A(*(G[0 if sg < 0 else 7][j] * A(.94, 0, 1))) + A(0, y + o, 0) for o in (0, .4 * sg) for j in range(9)], [tuple(range(9)), tuple(range(9, 18))] + [(j, (j + 1) % 9, 9 + (j + 1) % 9, 9 + j) for j in range(9)], 'Vio2' if sg > 0 else 'Geode')
    # щётка кристаллов по бортам, назад и наружу
    for i, (y, z, l, w) in enumerate(((-3.4, 3.2, 1.7, .5), (-2.0, 2.7, 1.9, .55), (-.5, 3.1, 2.0, .6), (1.0, 2.6, 1.9, .55), (2.5, 3.0, 2.1, .62), (3.9, 2.8, 2.0, .58))): m.crystal((2.3, y, z), (.8, .85, .25), l, w, (('Vio', 'Pink'), ('Vio2', 'Vio'), ('Pink', 'Pale'))[i % 3], 'Body', sides=6)
    for y, z in ((-2.7, 4.1), (-.4, 4.05), (2.0, 4.1)): m.badge('GlowPink', [[(-.75, .1), (-.3, -.12), (-.1, .16), (-.35, .2)], [(-.3, -.12), (.25, .05), (.1, .26), (-.1, .16)], [(.1, .26), (.25, .05), (.85, .3), (.5, .34)]], (3.27 * end(y), y, z), (1, .05, -.12), thick=.3, bone='Body', mirror=True)
    # рёбра кареты
    for i, (y, z, l) in enumerate(((-3.3, 5.0, 2.7), (-1.3, 5.0, 3.6), (.9, 5.0, 4.5), (3.0, 5.3, 5.5))):
        x = 2.75 * end(y) + .15; m.lock([(x, y, z), (x + 1.25, y + .15 * l, z + l * .45), (x + .5, y + .4 * l, z + l * .85), (x - .9, y + .42 * l, z + l)], .5 + .04 * i, .42 + .03 * i, (1, 0, .2), ['Vio', 'Pink'], 'Body', 'rib', n=5, sides=5, w0=.8, peak=.3, border=.62); collar(m, (x + .1, y + .02, z + .2), (.5, .1, 1), .62 + .03 * i, .46, mirror=True)
    # кресло
    pillow(m, (0, .5, 3.35), (3.9, 3.5, 1.3), ['Vio2', 'Rose', 'Rose', 'Pink']); m.box((0, .5, 2.75), (4.1, 3.7, .5), 'Gold', bevel=.14)
    m.faces([(-1.7, 2.35, 3.2), (1.7, 2.35, 3.2), (2.0, 2.75, 5.6), (1.1, 2.95, 6.9), (-1.1, 2.95, 6.9), (-2.0, 2.75, 5.6), (-1.7, 3.1, 3.2), (1.7, 3.1, 3.2), (2.0, 3.45, 5.6), (1.1, 3.6, 6.9), (-1.1, 3.6, 6.9), (-2.0, 3.45, 5.6)], [(0, 1, 2, 3, 4, 5), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], lambda c, n: 'Pink' if n[1] < -.5 else 'Vio2')
    tube(m, [(1.75, 2.7, 3.2), (2.15, 3.0, 5.4), (1.25, 3.25, 7.05), (0, 3.3, 7.35), (-1.25, 3.25, 7.05), (-2.15, 3.0, 5.4), (-1.75, 2.7, 3.2)], .3, 'Gold', 12, 6); heart(m, (0, 2.55, 5.75), .6, .24, ('Rose', 'GlowPink'))
    for x, z in ((-.9, 4.7), (.9, 4.7), (0, 4.4)): m.stone((x, 2.5 + .12 * (z - 4), z), (.2, .16, .2), 'Gold', n=8, flat=-9)
    # корона из больших кристаллов
    for a, l, w, c, y in ((0, 6.3, .95, ('Vio', 'Pale'), 3.9), (24, 5.5, .85, ('Pink', 'Pale'), 4.1), (-24, 5.5, .85, ('Pink', 'Pale'), 4.1), (46, 4.5, .78, ('Vio', 'Pink'), 4.0), (-46, 4.5, .78, ('Vio', 'Pink'), 4.0), (12, 4.0, .62, ('Vio2', 'Vio'), 4.7), (-12, 4.0, .62, ('Vio2', 'Vio'), 4.7), (36, 3.3, .6, ('Vio2', 'Pink'), 4.8), (-36, 3.3, .6, ('Vio2', 'Pink'), 4.8)):
        r = math.radians(a); m.crystal((1.1 * math.sin(r), y, 4.4), (math.sin(r), .1, math.cos(r)), l, w, c, 'Body', sides=6, mirror=False, neck=.66)
    # корма: золотые лапки держат сердце на весу
    tube(m, [(1.0, 5.2, 3.4), (1.7, 6.3, 2.9), (2.45, 7.0, 3.7), (2.5, 7.1, 5.0), (1.95, 7.0, 5.8)], lambda s: .34 * (1 - .45 * s), 'Gold', 9, 6, mirror=True, tip=True); m.stone((0, 5.55, 3.9), (.85, .6, .85), 'GlowIce', 31, 18, flat=-9); m.cyl((0, 5.3, 3.9), (0, 5.62, 3.9), 1.15, 1.05, 'Gold', 9, .1)
    for i, (x, l) in enumerate(((0, 1.7), (1.1, 1.5), (1.9, 1.2))): m.crystal((x, 5.2, 2.6 + .3 * x), (.4 * x, 1, -.35), l, .5, ('Vio2', 'Pink'), 'Body', sides=5, mirror=x > 0)
    heart(m, (0, 6.9, 6.2), 1.3, .62, ('Rose', 'GlowPink'), 'LampHeart')
    for i in range(8): a = math.pi * i / 4; q = A(math.sin(a), 0, math.cos(a)); m.crystal(A(0, 6.9, 6.2) + q * 2.0, q, 1.25 if i % 2 else .95, .36, (('Ice', 'Pale'), ('Vio', 'Pink'))[i % 2], 'SpinHalo', sides=4, mirror=False)
    m.pipe(lambda s: A(2.05 * math.sin(2 * math.pi * s), 6.9, 6.2 + 2.05 * math.cos(2 * math.pi * s)), lambda s: .13, ['Gold'], 'SpinHalo', 'hard', n=16, sides=4, tip=False)
    # фонари на кронштейнах
    tube(m, [(2.35, 4.6, 5.4), (2.8, 5.0, 6.8), (2.75, 5.4, 7.1)], .2, 'Gold', 5, 5, mirror=True); lantern(m, (2.75, 5.35, 6.95), 'LampL', .9, 'GlowIce', 'Gold', mirror=True)
    # нос: диадема с сапфиром
    for a, l, w, c in ((0, 3.6, .72, ('Ice', 'Pale')), (26, 3.0, .62, ('Vio', 'Pink')), (-26, 3.0, .62, ('Vio', 'Pink')), (52, 2.6, .55, ('Ice2', 'Pale')), (-52, 2.6, .55, ('Ice2', 'Pale')), (80, 2.1, .5, ('Vio', 'Pink')), (-80, 2.1, .5, ('Vio', 'Pink'))): r = math.radians(a); m.crystal((.9 * math.sin(r), -5.0, 4.6 + .4 * math.cos(r)), (math.sin(r), -.22, math.cos(r)), l, w, c, 'Body', sides=6, mirror=False)
    m.stone((0, -5.75, 4.5), (.95, .6, 1.1), 'GlowIce', 12, 20, flat=-9); m.cyl((0, -5.1, 4.5), (0, -5.75, 4.5), 1.4, 1.2, 'Gold', 9, .12)
    for i, x in enumerate((0, .95, 1.75)): m.crystal((x, -4.9, 2.9 + .25 * x), (.45 * x, -.7, -.8 + .2 * x), 1.6 - .2 * i, .5, ('Vio2', 'Vio'), 'Body', sides=5, mirror=x > 0)
    m.seat = (0, .5, 4.1)

K.done()
