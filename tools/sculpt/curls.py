"""Помощник поверх lib.py: кривые-завитки, щупальца и рога с косыми карамельными полосами, объёмные глаза. Пользуются kraken, unicorn, axolotl, gecko, jelly и другие."""
import math
import numpy as np
from lib import A, unit, _chain, _bez, side

wt = _chain      # веса в доле s цепочки костей

class Curl:
    """Черепашья кривая: идёт от p0 на длину L, направление задано ключами el (подъём над полом) и az (поворот: 0 вперёд, 90 влево, 180 назад), в градусах.
    at(s) даёт точку, направление и нормаль спинки (сторона, противоположная присоскам)."""
    def __init__(self, p0, L, el, az, n=240):
        S = np.linspace(0, 1, n); k = np.exp(-.5 * (np.linspace(-2.5, 2.5, n // 9 | 1)) ** 2); k /= k.sum(); h = len(k) // 2
        sm = lambda K: np.convolve(np.pad(np.interp(S, *zip(*K)) if hasattr(K, '__len__') else np.full(n, float(K)), h, mode='edge'), k, 'valid')
        e, a = np.radians(sm(el)), np.radians(sm(az)); H = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); Z = A(0, 0, 1)
        self.S, self.L = S, L; self.D = H * np.cos(e)[:, None] + Z * np.sin(e)[:, None]; self.U = -H * np.sin(e)[:, None] + Z * np.cos(e)[:, None]
        self.P = A(*p0) + np.concatenate([[A(0, 0, 0)], np.cumsum((self.D[1:] + self.D[:-1]) / 2, 0)]) * L / (n - 1)
    def __call__(self, s): return A(*(np.interp(s, self.S, self.P[:, i]) for i in range(3)))
    def at(self, s): f = lambda M: unit(A(*(np.interp(s, self.S, M[:, i]) for i in range(3)))); return self(s), f(self.D), f(self.U)
    def bones(self, name, parent, cuts, end=1.0):
        """Кости вдоль кривой: name, name2, ... от долей cuts."""
        nm = lambda i: name if i == 0 else f'{name}{i + 1}'; c = list(cuts) + [end]
        return {nm(i): (parent if i == 0 else nm(i - 1), tuple(self(c[i])), tuple(self(c[i + 1]))) for i in range(len(cuts))}
    def chain(self, name, cuts): return [(name if i == 0 else f'{name}{i + 1}', c) for i, c in enumerate(cuts)]

class Path(Curl):
    """То же по точкам Безье: up задаёт сторону спинки."""
    def __init__(self, pts, up=(0, 0, 1), n=240):
        self.S = np.linspace(0, 1, n); Q = [A(*p) for p in pts]; self.P = np.array([_bez(Q, s) for s in self.S]); self.L = np.linalg.norm(np.diff(self.P, axis=0), axis=1).sum()
        d = np.gradient(self.P, axis=0); self.D = d / np.linalg.norm(d, axis=1)[:, None]; u = A(*up) - self.D * (self.D @ A(*up))[:, None]; self.U = u / np.linalg.norm(u, axis=1)[:, None]

def steps(L, r, pitch, lo=0.0, hi=1.0, most=60):
    """Доли пути, где шаг колец пропорционален радиусу: косые полосы сохраняют угол, завиток на кончике остаётся гладким."""
    S = np.linspace(lo, hi, 400); w = np.array([1 / max(r(s), .02) for s in S]); c = np.concatenate([[0], np.cumsum((w[1:] + w[:-1]) / 2)]) * (hi - lo) / 399 * L / pitch
    n = min(most, max(3, round(c[-1]))); return np.interp(np.linspace(0, c[-1], n + 1), c, S)

def cane(m, c, r, color, bones, group, sides=8, pitch=.9, flat=.75, wide=1.0, lo=0.0, hi=1.0, tip=True, mirror=True, most=60, turn=.5, bump=0.0, chev=False):
    """Щупальце, рог, завиток: труба вдоль кривой c. color(ph, j, s): ph номер косой полосы, j номер грани (0 у спинки по кругу, sides // 2 брюшко), s доля длины.
    Полосы идут ровно по рёбрам сетки, поэтому края чистые. flat сплющивает брюшко, wide ширина к высоте, bump чередует толщину колец.
    chev: полосы ёлочкой, зеркально по обе стороны хребта (чешуя, рыбий хвост)."""
    if chev: turn = 0
    T = steps(c.L, r, pitch, lo, hi, most); R, W = [], []
    for i, s in enumerate(T):
        p, d, u = c.at(s); x = np.cross(d, u); W.append(_chain(bones, s))
        if tip and i == len(T) - 1: R.append(None); end = p; break
        k = r(s) * (1 + bump * (1 if i % 2 else -1)); q = []
        for j in range(sides): a = 2 * math.pi * (j - turn) / sides; q.append(p + x * k * wide * math.sin(a) + u * k * math.cos(a) * (flat if math.cos(a) < 0 else 1))
        R.append(q)
    tr = []
    for i in range(len(T) - 1):
        a, b = R[i], R[i + 1]
        for j in range(sides):
            k = (j + 1) % sides
            if b is None: tr.append((color(i - j, j, T[i]), (a[j], a[k], end), (i, i, i + 1))); continue
            if chev and j >= sides // 2: q = sides - 1 - j; tr.append((color(i - q - 1, j, T[i]), (a[j], a[k], b[j]), (i, i, i + 1))); tr.append((color(i - q, j, T[i]), (a[k], b[k], b[j]), (i, i + 1, i + 1))); continue
            tr.append((color(i - j - 1, j, T[i]), (a[j], a[k], b[k]), (i, i, i + 1))); tr.append((color(i - j, j, T[i]), (a[j], b[k], b[j]), (i, i + 1, i + 1)))
    cap = [(0, R[0])] + ([] if tip else [(len(R) - 1, R[-1])])
    for i, q in cap:
        o = sum(q) / len(q)
        for j in range(sides): v = (o, q[(j + 1) % sides], q[j]) if i == 0 else (o, q[j], q[(j + 1) % sides]); tr.append((color(i - j, j, T[i]), v, (i, i, i)))
    vol = sum(np.dot(p[0], np.cross(p[1], p[2])) for _, p, _ in tr)
    for s in ((1, -1) if mirror else (1,)):
        for co, p, w in tr:
            q = np.array(p) * A(s, 1, 1); ws = [{side(b, s < 0): x for b, x in W[k].items()} for k in w]
            if (vol < 0) != (s < 0): q, ws = q[[0, 2, 1]], [ws[0], ws[2], ws[1]]
            m.t.append([co, q, ws, group])

def gum(m, o, n, r, h, color, bone, group, sides=5, top=.62, dip=None, mirror=True, up=(0, 0, 1)):
    """Мармеладка: гранёный бугорок на поверхности. dip: цвет верхней площадки (присоска)."""
    n = unit(A(*n)); x = np.cross(A(*up), n); x = unit(x if np.linalg.norm(x) > .05 else np.cross(A(0, 1, 0), n)); y = np.cross(n, x); o = A(*o)
    ring = lambda k, z: [o + (x * math.cos(2 * math.pi * (j + .5) / sides) + y * math.sin(2 * math.pi * (j + .5) / sides)) * r * k + n * z for j in range(sides)]
    m.loft([ring(.92, -h * .5), ring(1.0, h * .35), ring(top, h)], [color, color, dip or color], [{bone: 1.0} if isinstance(bone, str) else bone] * 3, group, mirror=mirror)

def eye(m, o, n, k, dark, iris, spark=None, bone='Head', group='eye', up=(0, 0, 1), rim=((-1.25, -.62), (-.72, .16), (.1, .66), (1.3, .98), (1.22, .42), (.5, -.42), (-.35, -.66)),
        ball=((-.62, -.34), (-.52, .1), (.05, .42), (.8, .58), (.78, .2), (.36, -.26), (-.2, -.44)), slit=((-.02, -.4), (-.17, .04), (.05, .44), (.24, .06)), t=.07, glint=((.3, .2), (.38, .42), (.56, .47), (.5, .26)), surf=None, dome=.1, mirror=True):
    """Объёмный глаз из слоёв: тёмная обводка, выпуклая радужка, зрачок, блик. Точки (к виску, вверх) в долях k; o центр на теле, n куда смотрит. surf: слои ложатся на поверхность тела."""
    n = unit(A(*n)); o = A(*o); X = unit(np.cross(A(*up), n)); Y = np.cross(n, X)
    def on(x, y):
        p = o + (X * x + Y * y) * k
        if surf is None: return p
        T = np.linspace(1.6 * k, -1.6 * k, 160); h = surf.field(p + n * T[:, None]); i = np.argmax(h < 0) if (h < 0).any() else 80; return p + n * T[i]
    D = dome * k * .6
    for pts, col, lay in ((rim, dark, 0), (ball, iris, 1), (slit, dark, 2), (glint if spark else None, spark, 3)):
        if not pts: continue
        c = np.mean(pts, 0); f = lambda s, h: [on(*(c + (np.array(p) - c) * s)) + n * h for p in pts]
        if lay == 0: G = [f(1, -.04 - .3 * k), f(1, t), f(.55, t + .02), [on(*c) + n * (t + .03)]]
        elif lay == 1: G = [f(1, -.04), f(1, t * 2), f(.84, t * 2 + D), [on(*c) + n * (t * 2 + D)]]
        else: h = t * 2 + D + .008 + .014 * k * (lay - 1); G = [f(1, h - .05 - .1 * k), f(1, h), [on(*c) + n * h]]
        m.loft(G, [col], [{bone: 1.0}] * 4, group, mirror=mirror)

def icing(m, b, c, axis, base, drips, color, bone, group='glaze', rows=4, thick=.22, rim=None):
    """Глазурь с потёками, налитая на тело b. c точка внутри, axis куда смотрит макушка, base угол от макушки до края между потёками, drips длины потёков в градусах по кругу от переда (0) влево.
    Ровная сетка по лучам: без складок. rim цвет нижней кромки. Возвращает on(th, ph) точку на глазури."""
    c, Z = A(*c), unit(A(*axis)); X = unit(np.cross(A(0, -1, 0), Z)); X = X if X[0] > 0 else -X; Y = np.cross(X, Z); Y = Y if Y[1] < 0 else -Y; T = np.linspace(9, .3, 500)
    def on(th, ph, off):
        t, p = math.radians(th), math.radians(ph); d = Z * math.cos(p) + (Y * math.cos(t) + X * math.sin(t)) * math.sin(p); h = b.field(c + d * T[:, None]); i = np.argmax(h < 0) if (h < 0).any() else -1; return c + d * (T[i] + off)
    n = len(drips); col = [(360 * (i + f) / n, base + drips[i] * g) for i in range(n) for f, g in ((-.36, .52), (-.14, .95), (.14, .95), (.36, .52), (.5, 0))]
    R = [[on(0, 0, thick)]] + [[on(th, e * k ** .9, thick * (1.0 if k < 1 else 1.15)) for th, e in col] for k in np.linspace(0, 1, rows + 1)[1:]] + [[on(th, e + 1.5, -.12) for th, e in col]]
    m.loft(R, [color] * rows + [rim or color], [{bone: 1.0} if isinstance(bone, str) else bone] * len(R), group, mirror=False); return lambda th, ph, off=thick: on(th, ph, off)

def fit(m, k=1.0, floor=0.0):
    """Масштаб всего зверя с костями; низ ставится на высоту floor (для летящих можно больше нуля)."""
    lo = min(t[1][:, 2].min() for t in m.t) * k; d = A(0, 0, floor - lo)
    for t in m.t: t[1] = t[1] * k + d
    m.bones = {n: (p, a * k + d, b * k + d) for n, (p, a, b) in m.bones.items()}; return d

def tally(m):
    """Сколько треугольников в каждой группе: видно, где экономить."""
    d = {}
    for t in m.t: d[t[3]] = d.get(t[3], 0) + 1
    print('TRIS по группам', dict(sorted(d.items(), key=lambda x: -x[1])))

def ray(m, P, w, cols, bones, border=(), group='ray', up=(0, 1, 0), mirror=True, tip=.12, n=5, thick=.9):
    """Луч плавника по кривой P (Curl или Path): толстый у корня, острый у края."""
    m.lock([P(s) for s in (0, .33, .66, 1.0)], w, w * thick, up, cols, bones, group, n=n, border=list(border) or None, zig=0, mirror=mirror, prof=lambda s: 1 - (1 - tip) * s)

def fins(m, rays, bones, colors, w, cols, dip=.22, nu=4, nv=4, sag=.2, border=(.8,), group='fin', mirror=True, face=(0, 1, 0), up=(0, 1, 0), thick=.9, saw=0.0, lo=0.0, edge=.13):
    """Плавник: лучи rays (кривые) и перепонки между соседними. colors перепонки от корня к краю, cols цвета луча. bones: список цепочек костей на каждый луч."""
    for i, r in enumerate(rays): ray(m, r, w * (1 - .3 * i / max(1, len(rays) - 1)), cols, bones[i], border, group + 'ray', up, mirror, thick=thick)
    for i in range(len(rays) - 1): drape(m, rays[i], rays[i + 1], bones[i], bones[i + 1], lo, .94, dip, colors, group, nu, nv, sag, mirror, face=face, saw=saw, edge=edge)

def skin(b, o, d, far=9.0, n=400):
    """Точка поверхности тела b и нормаль к ней: луч идёт снаружи к точке o против направления d."""
    o, d = A(*o), unit(A(*d)); T = np.linspace(far, -1, n); h = b.field(o + d * T[:, None]); i = np.argmax(h < 0) if (h < 0).any() else n - 1; p = o + d * (T[i] + (T[0] - T[1]) * .5)
    e = .04; g = b.field(np.array([p + A(*v) * e for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))])); return p, unit(A(g[0] - g[1], g[2] - g[3], g[4] - g[5]))

def clip(poly, box):
    """Пересечение двух выпуклых многоугольников (точки 2D, против часовой)."""
    P = [np.array(p, float) for p in poly]
    for i in range(len(box)):
        a, c = np.array(box[i], float), np.array(box[(i + 1) % len(box)], float); e = c - a; d = [e[0] * (p[1] - a[1]) - e[1] * (p[0] - a[0]) for p in P]; Q = []
        for k in range(len(P)):
            j = (k + 1) % len(P)
            if d[k] >= 0: Q.append(P[k])
            if (d[k] > 0) != (d[j] > 0) and abs(d[k] - d[j]) > 1e-9: Q.append(P[k] + (P[j] - P[k]) * d[k] / (d[k] - d[j]))
        P = Q
        if len(P) < 3: return []
    return P

def drape(m, c1, c2, w1, w2, lo, hi, dip, colors, group='skirt', nu=4, nv=5, sag=.5, mirror=True, off1=(0, 0, 0), off2=(0, 0, 0), saw=0.0, face=(0, 0, 1), edge=None):
    """Перепонка между двумя кривыми (щупальцами, пальцами): от доли lo до hi у краёв, посередине короче на dip. colors от корня к краю, saw зубцы края, sag провис против face, edge доля последнего ряда (тонкая светящаяся кромка)."""
    G, W = [], []
    for i in range(nu + 1):
        r, q = [], []
        for j in range(nv + 1):
            v = j / nv; e = math.sin(math.pi * v); s = lo + (hi - lo) * (i / nu if edge is None else 1 if i == nu else i / (nu - 1) * (1 - edge)) * (1 - dip * e) - (saw * (j % 2) * (i == nu)); p = (c1(s) + A(*off1)) * (1 - v) + (c2(s) + A(*off2)) * v; r.append(p - A(*face) * sag * e * i / nu)
            a, b = wt(w1, s), wt(w2, s); q.append({k: x for k in {**a, **b} if (x := a.get(k, 0) * (1 - v) + b.get(k, 0) * v) > .03})
        G.append(r); W.append(q)
    for sx in ((1, -1) if mirror else (1,)):
        for of in (1, -1):
            for i in range(nu):
                for j in range(nv):
                    k = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; fl = j % 2
                    for t in (((0, 1, 2), (0, 2, 3)) if fl else ((0, 1, 3), (1, 2, 3))):
                        P = np.array([G[k[a][0]][k[a][1]] for a in t]); n = np.cross(P[1] - P[0], P[2] - P[0]); L = np.linalg.norm(n)
                        if L < 1e-6: continue
                        n = n / L; n = n if n @ A(*face) > 0 else -n; P = (P + n * .03 * of) * A(sx, 1, 1); w = [{side(z, sx < 0): x for z, x in W[k[a][0]][k[a][1]].items()} for a in t]
                        if (np.cross(P[1] - P[0], P[2] - P[0]) @ (n * A(sx, 1, 1))) * of < 0: P, w = P[[0, 2, 1]], [w[0], w[2], w[1]]
                        m.t.append([colors[min(i, len(colors) - 1)], P, w, group + str(of)])

def scute(m, b, c, poly, h, colors, bone, group='plates', gap=.88, top=.66, sink=.12, lift=(0, 0), mirror=True, far=7.0):
    """Каменная плитка по кривизне тела: углы poly [(поворот от переда влево, подъём)] в градусах из точки c внутри тела. Между плитками остаётся щель gap, в ней видно тело (лаву). colors: бок, скос, верх."""
    c = A(*c); P = np.array(poly, float); o = P.mean(0); T = np.linspace(far, .1, 420)
    def on(q, off):
        a, e = np.radians(q); d = A(math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)); s = b.field(c + d * T[:, None]); i = np.argmax(s < 0) if (s < 0).any() else -1; return c + d * (T[i] + off)
    r = lambda k, off, sh=(0, 0): [on(o + (p - o) * k + np.array(sh), off * (1 + .16 * ((i * 5) % 3 - 1) * (off > 0))) for i, p in enumerate(P)]
    m.loft([r(gap, -sink), r(gap, h * .55), r(gap * top, h, lift)], list(colors), [{bone: 1.0} if isinstance(bone, str) else bone] * 3, group, mirror=mirror)

def flame(m, p, q, z, w, cols, bone, border, up=(1, 0, 0), n=6, mirror=True, thick=.42, group='flame', zig=.1):
    """Язык пламени: узкий корень, живот на трети, загнутый кончик; цвета по длине."""
    m.lock([p, q, z], w, w * thick, up, cols, bone, group, n=n, w0=.45, peak=.34, border=border, zig=zig * w * 2, mirror=mirror)
