"""Препятствия миров: наборы kit_ob_<мир>.py. Палитра и приёмы лепки берутся из набора мира (kit_<мир>.py), поэтому препятствие и деревья рядом одного цвета, а новая палитра не нужна.
W = world('snow') даёт набор W.K и все помощники файла мира (W.icy, W.bough, ...). Размеры, оси и правила: docs/obstacles.md.
Игрок подъезжает со стороны +Y (в Roblox +Z), пассажир смотрит назад и видит сторону -Y: обе стороны лицевые. Полосы: x = -18, 0, 18."""
import pathlib, types
from props import *

def world(name):
    src = (pathlib.Path(__file__).resolve().parent / f'kit_{name}.py').read_text(); src = src[:src.rindex('K.done()')]; ns = {'__file__': str(pathlib.Path(__file__).resolve()), '__name__': 'kit'}; exec(compile(src, f'kit_{name}.py', 'exec'), ns)
    W = types.SimpleNamespace(**{k: v for k, v in ns.items() if not k.startswith('__')}); W.K = Kit('ob_' + name, W.K.colors); W.K.look = 'kit_' + name; return W

def floor(m, z=0.0, n0=0):
    """Всё, что ушло под дорогу, прижимается к ней: щели снизу нет, лишних граней под полом нет."""
    for t in m.t[n0:]: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], z)], 1)
    m.t[n0:] = [t for t in m.t[n0:] if np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) > 1e-6 and not (np.ptp(t[1][:, 2]) < 1e-6 and t[1][0][2] <= z + 1e-6)]

TAU = 2 * math.pi
def orb(m, at, r, color, n=4, bump=None, group='round', bone='Body'):
    """Ком: сфера из ровных треугольников (20·n²). bump(единичный вектор) множитель радиуса, color имя или функция(единичный вектор центра, нормаль)."""
    g = (1 + 5 ** .5) / 2; V = [unit(A(*p)) for p in [(a, b * g, 0) for a in (-1, 1) for b in (-1, 1)] + [(0, a, b * g) for a in (-1, 1) for b in (-1, 1)] + [(b * g, 0, a) for a in (-1, 1) for b in (-1, 1)]]
    R = A(*r) if hasattr(r, '__len__') else A(r, r, r); o = A(*at)
    def P(v): v = unit(v); return v * (bump(v) if bump else 1) * R + o
    for f in ConvexHull(np.array(V)).simplices:
        a, b, c = (V[i] for i in f)
        if np.cross(b - a, c - a) @ a < 0: b, c = c, b
        Q = lambda i, j: a + (b - a) * i / n + (c - a) * j / n
        for i in range(n):
            for j in range(n - i):
                for tr in ([(i, j), (i + 1, j), (i, j + 1)], [(i + 1, j), (i + 1, j + 1), (i, j + 1)] if i + j < n - 1 else None):
                    if tr: q = np.array([P(Q(*k)) for k in tr]); d = unit(q.mean(0) - o); m.t.append([color(d, unit(np.cross(q[1] - q[0], q[2] - q[0]))) if callable(color) else color, q, [{bone: 1.0}] * 3, group])

def clip(P, o, n):
    """Отрезает от выпуклого многоугольника [(x, y)...] то, что по сторону n от точки o."""
    out = []
    for i, a in enumerate(P):
        b = P[(i + 1) % len(P)]; da, db = (np.array(a) - o) @ n, (np.array(b) - o) @ n
        if da <= 0: out.append(tuple(a))
        if da * db < 0: t = da / (da - db); out.append(tuple(np.array(a) + (np.array(b) - np.array(a)) * t))
    return out

def cells(P, S, gap=0.0):
    """Делит выпуклый контур P на осколки вокруг точек S (ячейки Вороного), gap щель между ними."""
    out = []
    for i, s in enumerate(S):
        q = [tuple(p) for p in P]; s = np.array(s, float)
        for j, t in enumerate(S):
            if j != i and len(q) > 2: d = np.array(t, float) - s; l = np.linalg.norm(d); q = clip(q, s + d / 2 - d / l * gap / 2, d / l)
        out.append(q)
    return out

def area(P): return sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(P, [*P[1:], P[0]])) / 2

def flat(m, P, c, z=.4, group='mark', bone='Body'):
    """Плоский рисунок на горизонтали: выпуклый многоугольник [(x, y)...] лицом вверх."""
    if area(P) < 0: P = P[::-1]
    m.t += [[c, np.array([A(*P[0], z), A(*P[i], z), A(*P[i + 1], z)]), [{bone: 1.0}] * 3, group] for i in range(1, len(P) - 1)]

def plate(m, ring, z0, z1, top, side, rim=None, bevel=.18, tilt=(0, 0), group='plate', bone='Body', bottom=True):
    """Плита с фаской по контуру ring [(x, y)...] от z0 до z1. rim цвет фаски, tilt наклон верха (dz/dx, dz/dy)."""
    R = np.array(ring, float); c = R.mean(0); d = np.linalg.norm(R - c, axis=1).mean(); k = 1 - bevel / d; h = lambda p, z: A(p[0], p[1], z + (p[0] - c[0]) * tilt[0] + (p[1] - c[1]) * tilt[1])
    if area(R) < 0: R = R[::-1]
    G = [[A(*p, z0) for p in R], [h(p, z1 - bevel * .7) for p in R], [h(c + (p - c) * k, z1) for p in R]]; n = len(R)
    for a, b, col in ((G[0], G[1], side), (G[1], G[2], rim or side)):
        for i in range(n):
            j = (i + 1) % n
            for q in ((a[i], a[j], b[j]), (a[i], b[j], b[i])): m.t.append([col, np.array(q), [{bone: 1.0}] * 3, group])
    o = h(c, z1)
    for i in range(n):
        j = (i + 1) % n; m.t.append([top, np.array([o, G[2][i], G[2][j]]), [{bone: 1.0}] * 3, group])
        if bottom: m.t.append([side, np.array([A(*c, z0), G[0][j], G[0][i]]), [{bone: 1.0}] * 3, group])

def ragged(w, l, n, jit, seed=1, sq=4.0):
    """Контур плиты w на l со скруглёнными рваными краями, n точек."""
    r = np.random.default_rng(seed); out = []
    for i in range(n): a = TAU * (i + .5) / n; c, s = math.cos(a), math.sin(a); k = (abs(c) ** sq + abs(s) ** sq) ** (-1 / sq) * (1 + jit * r.uniform(-1, .25)); out.append((w / 2 * c * k, l / 2 * s * k))
    return out

def cord(m, at, r, color, n=16, sides=8, ridge=.14, turns=1.0, cap=True, group='cord', bone='Body', squash=1.0, seed=0, up=(0, 0, 1)):
    """Витой ствол, корень, лиана: труба по кривой at(s) с рёбрами, которые закручены вдоль неё. r(s) радиус, color имя или функция(s, центр, нормаль), squash сплющивание по up."""
    T = np.linspace(0, 1, n + 1); G = []; rnd = np.random.default_rng(seed); w = 1 + ridge * np.array([1 if j % 2 else -1 for j in range(sides)]) + ridge * .4 * rnd.uniform(-1, 1, sides); x = None
    for s in T:
        c = at(s); d = unit(at(min(1, s + .01)) - at(max(0, s - .01))); u = A(*up) if x is None else np.cross(x, d); x = unit(np.cross(d, u) if x is None else x - d * (x @ d)); u = np.cross(x, d); a0 = turns * TAU * s
        G.append([c + (x * math.cos(a) + u * squash * math.sin(a)) * r(s) * w[j] for j in range(sides) for a in (a0 + TAU * j / sides,)])
    def put(P, s, o, q=None):      # q: направление от оси к середине четырёхугольника, цвет один на обе его половины
        P = np.array(P); v = np.cross(P[1] - P[0], P[2] - P[0])
        if np.linalg.norm(v) < 1e-6: return
        if v @ (P.mean(0) - o) < 0: P, v = P[[0, 2, 1]], -v
        m.t.append([color(s, P.mean(0), unit(v) if q is None else q) if callable(color) else color, P, [{bone: 1.0}] * 3, group])
    for i in range(n):
        o = (at(T[i]) + at(T[i + 1])) / 2; s = (T[i] + T[i + 1]) / 2
        for j in range(sides): k = (j + 1) % sides; q = unit((G[i][j] + G[i + 1][j] + G[i + 1][k] + G[i][k]) / 4 - o); put((G[i][j], G[i + 1][j], G[i + 1][k]), s, o, q); put((G[i][j], G[i + 1][k], G[i][k]), s, o, q)
    if cap:
        for q, s, d in ((G[0], 0, at(0) - at(.03)), (G[-1], 1, at(1) - at(.97))): c = sum(q) / sides; [put((c, q[j], q[(j + 1) % sides]), s, c - d) for j in range(sides)]

def pane(m, ring, t, face, side, rim, bevel=.25, y=0.0, group='pane', bone='Body', swell=0.0, back=None, inner=None):
    """Стоячая плитка: выпуклый контур ring [(x, z)...], толщина t вдоль Y, фаски с обеих сторон. swell выпуклость лица (0: плоское), inner цвет светлой середины."""
    R = np.array(ring, float); R = R[::-1] if area(R) < 0 else R; c = R.mean(0); d = np.linalg.norm(R - c, axis=1).mean(); n = len(R); k = 1 - bevel / d; e = t / 2 - min(bevel * .6, t * .3); V = lambda p, yy: A(p[0], y + yy, p[1])
    def tr(col, a, b, q, out):
        P = np.array([a, b, q]); P = P[[0, 2, 1]] if np.cross(P[1] - P[0], P[2] - P[0]) @ out < 0 else P; m.t.append([col, P, [{bone: 1.0}] * 3, group])
    for i in range(n):
        a, b = R[i], R[(i + 1) % n]; ia, ib = c + (a - c) * k, c + (b - c) * k; w = V((a + b) / 2 - c, 0) - A(0, y, 0)
        tr(side, V(a, -e), V(b, -e), V(b, e), w); tr(side, V(a, -e), V(b, e), V(a, e), w)
        for s in (1, -1):
            f = (back or face) if s < 0 else face; o = A(0, s, 0) + w * .1; tr(rim, V(a, s * e), V(b, s * e), V(ib, s * t / 2), o); tr(rim, V(a, s * e), V(ib, s * t / 2), V(ia, s * t / 2), o)
            if inner:
                ja, jb = c + (a - c) * k * .55, c + (b - c) * k * .55; sw = s * (t / 2 + swell); tr(f, V(ia, s * t / 2), V(ib, s * t / 2), V(jb, sw), o); tr(f, V(ia, s * t / 2), V(jb, sw), V(ja, sw), o); tr(inner, V(c, sw), V(ja, sw), V(jb, sw), o)
            else: tr(f, V(c, s * (t / 2 + swell)), V(ia, s * t / 2), V(ib, s * t / 2), o)
