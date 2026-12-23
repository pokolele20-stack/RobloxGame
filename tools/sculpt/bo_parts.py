"""Приёмы лепки Большого Бо (bo.py) и того, что живёт на его плечах (bo_rowan.py, bo_finch.py): шерсть крупной лепкой, живой глаз с веками, ладонь с пальцами, гладкая кривая через точки."""
from lib import *
from lib import _bez, _chain

def spline(pts):
    """Гладкая кривая ровно через точки: функция доли длины 0..1."""
    P = [A(*p) for p in pts]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(P), axis=0), axis=1))]; d /= d[-1]
    def at(s):
        i = max(0, min(int(np.searchsorted(d, s, 'right')) - 1, len(P) - 2)); t = (s - d[i]) / (d[i + 1] - d[i]); a, b, c, e = Q[i:i + 4]
        return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
    return at

def wisp(m, path, w, t, up, colors, bone, group='fur', border=None, mirror=True, T=(0, .16, .42, .7, .92, 1), groove=.72, root=.75, tip=.3, flat=.35):
    """Мягкая прядь: плоская снизу, сверху два валика с ложбинкой между ними, конец круглый. По ней шерсть читается прядями, а не чешуёй.
    path: 3-5 точек Безье, w полуширина, t высота валиков, up куда смотрит лицо пряди, border доля длины, где начинается второй цвет."""
    P = [A(*p) for p in path]; up = unit(A(*up)); G, W, C = [], [], []; pr = lambda s: root + (1 - root) * math.sin(math.pi / 2 * s / .4) if s < .4 else tip + (1 - tip) * (1 - ((s - .4) / .6) ** 1.8)
    for s in T:
        c = _bez(P, s); W.append(_chain(bone, s)); C.append(colors[-1] if border is not None and s >= border - .02 else colors[0])
        if s == 1: G.append([c]); break
        d = unit(_bez(P, min(1, s + .02)) - _bez(P, max(0, s - .02))); x = unit(np.cross(d, up)); u = np.cross(x, d); f = pr(s); z = .16 * w * (1 if border is not None and C[-1] != C[max(0, len(C) - 2)] else 0)
        G.append([c + x * w * f * a + u * t * f * h + d * z * k for a, h, k in ((-1, -flat * .3, 1), (-.52, 1, -1), (0, groove, 1), (.52, 1, -1), (1, -flat * .3, 1))])
    m.loft(G, C, W, group, mirror=mirror)

class Coat:
    """Тело b как опора для шерсти: hit находит лучом точку и нормаль на поверхности, rnd даёт повторяемый разброс."""
    def __init__(self, m, b, seed=5): self.m, self.b, self.rnd = m, b, np.random.default_rng(seed)
    def hit(self, o, d, far=24):
        o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); h = self.b.field(o + d * T[:, None])
        if not (h < 0).any(): return None, None
        p = o + d * T[np.argmax(h < 0)]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = self.b.field(q); return p, unit(f[:3] - f[3:])

def strata(m, bands, group='body', jag=.35, seed=2):
    """Красит тело под шерстью по высоте в цвет прядей, что лежат сверху: просветы читаются тенью, а не дырой. bands: [(верх, цвет)...] снизу вверх."""
    r = np.random.default_rng(seed)
    for t in m.t:
        if t[3] == group: z = t[1][:, 2].mean() + r.uniform(-jag, jag); t[0] = next((q for top, q in bands if z < top), bands[-1][1])

def eye(m, c, r, look, tilt=8, open_=26, low=-36, iris='Iris', skin='Skin', lash='Dark', sides=10, big=(22, 40)):
    """Живой глаз (только левый, правый зеркалом): яблоко на EyeL, верхнее веко на LidL, нижнее на LowL. Веко это долька сферы:
    поворот кости вокруг оси X закрывает глаз ровно, без щелей. open_: край верхнего века в градусах над взглядом, tilt: насколько внешний угол ниже внутреннего."""
    c, f = A(*c), unit(A(*look)); x = unit(np.cross(A(0, 0, 1), f)); x = x if x[0] > 0 else -x; u = np.cross(f, x); u = u if u[2] > 0 else -u; R = lambda th, n=sides: [c + r * (f * math.cos(math.radians(th)) + (x * math.cos(2 * math.pi * (j + .5) / n) + u * math.sin(2 * math.pi * (j + .5) / n)) * math.sin(math.radians(th))) for j in range(n)]
    m.loft([[c + f * r * 1.0], R(big[0]), R(big[1]), R(66), R(100)], ['Dark', iris, 'White', 'White'], [{'EyeL': 1.0}] * 5, 'eyes')
    g = c + r * 1.0 * unit(f + (u * .62 - x * .5) * .52); n = unit(g - c); a = unit(np.cross(n, u)); b = np.cross(n, a); m.loft([[g - n * .04 * r + (a * p + b * q) * r for p, q in ((-.17, -.13), (.13, -.17), (.17, .13), (-.13, .17))], [g + n * .07 * r + (a * p + b * q) * r * .8 for p, q in ((-.17, -.13), (.13, -.17), (.17, .13), (-.13, .17))]], ['White'], [{'EyeL': 1.0}] * 2, 'eyes')
    t = math.radians(tilt); h = unit(A(math.cos(t), 0, -math.sin(t))); F = unit(f - h * (f @ h)); U = np.cross(F, h); U = U if U[2] > 0 else -U
    def lune(p0, p1, k0, k1, bone, n=8, rows=5):
        G = []
        for i in range(rows):
            s = p0 + (p1 - p0) * (0 if i == 0 else .1 + .9 * (i - 1) / (rows - 2)); k = k0 + (k1 - k0) * (i > 0); G.append([c + r * k * (h * math.sin(q) + (F * math.cos(math.radians(s)) + U * math.sin(math.radians(s))) * math.cos(q)) for q in np.linspace(-1.5, 1.5, n)])
        I = [[c + (p - c) * .93 for p in q] for q in (G[0],)]; Q = I + G
        for sx in (1, -1):
            for i in range(len(Q) - 1):
                for j in range(n - 1):
                    a, b, d, e = Q[i][j], Q[i][j + 1], Q[i + 1][j + 1], Q[i + 1][j]
                    for tri in ((a, b, d), (a, d, e)):
                        P = np.array(tri)
                        if np.linalg.norm(np.cross(P[1] - P[0], P[2] - P[0])) < 1e-7: continue
                        if np.cross(P[1] - P[0], P[2] - P[0]) @ (P.mean(0) - c) < 0: P = P[[0, 2, 1]]
                        P = P * A(sx, 1, 1); P = P if sx > 0 else P[[0, 2, 1]]; m.t.append([lash if i < 2 and bone == 'LidL' else skin, P, [{side(bone, sx < 0): 1.0}] * 3, 'lids'])
    lune(open_, 150, 1.13, 1.17, 'LidL'); lune(low, -120, 1.1, 1.14, 'LowL')

def joints(w, d, palm, k=1.0, fl=(1.75, 2.05, 1.95, 1.55), thumb=62):
    """Суставы ладони hand с теми же w, d, palm, k: костяшки, вторые суставы пальцев, основание и кончик большого."""
    w, d = A(*w), unit(A(*d)); q = A(*palm); q = unit(q - d * (q @ d)); t = np.cross(q, d); a = math.radians(thumb); kn = w + d * 1.95 * k; b0 = w + d * .62 * k + t * .95 * k
    return [tuple(p) for p in (kn, kn + d * .35 * sum(fl) / 4 * k + q * .08 * k, kn + d * .9 * sum(fl) / 4 * k + q * .4 * k, b0, b0 + (d * math.cos(a) + t * math.sin(a)) * 1.7 * k)]

def hand(m, w, d, palm, k=1.0, curl=(10, 20, 26), spread=9, skin='Skin', pad='SkinL', nail='Nail', fl=(1.75, 2.05, 1.95, 1.55), thumb=62):
    """Открытая левая ладонь: w запястье, d куда смотрят пальцы, palm куда смотрит ладонь. Пальцы гнутся в двух местах, FingersL и FingersL2, большой на ThumbL. Где суставы, считает joints."""
    w, d = A(*w), unit(A(*d)); q = A(*palm); q = unit(q - d * (q @ d)); t = np.cross(q, d); S = lambda c, a, b, n=8, sq=.72: [c + t * a * math.copysign(abs(math.cos(x)) ** sq, math.cos(x)) + q * b * math.copysign(abs(math.sin(x)) ** sq, math.sin(x)) for x in [2 * math.pi * (j + .5) / n for j in range(n)]]
    m.loft([S(w - d * .5 * k, .95 * k, .72 * k), S(w + d * .35 * k, 1.12 * k, .68 * k), S(w + d * 1.2 * k + t * .04 * k, 1.42 * k, .64 * k), S(w + d * 2.05 * k, 1.42 * k, .56 * k), S(w + d * 2.35 * k, 1.3 * k, .42 * k)], [skin], [{'ArmL3': 1.0}] * 5, 'hand')
    kn = w + d * 2.0 * k
    for i, L in enumerate(fl):
        z = (1.5 - i) / 1.5; r = (.42, .45, .44, .38)[i] * k; a = math.radians(spread * z); e = unit(d * math.cos(a) + t * math.sin(a)); c = kn + t * z * 1.02 * k - d * .12 * k * abs(z); ang = 0; R = []; W = []
        for j, (s, g) in enumerate(((0, .96), (.36, 1.04), (.40, .96), (.24, .62))):
            if j: ang += curl[j - 1]; b = math.radians(ang); c = c + (e * math.cos(b) + q * math.sin(b)) * s * L * k
            b = math.radians(ang + (curl[j] * .5 if j < 3 else 0)); v = e * math.cos(b) + q * math.sin(b); y = unit(np.cross(v, t)); R.append([c + t * r * g * math.cos(x) + y * r * g * .95 * math.sin(x) for x in [math.pi * (h + .5) / 3 for h in range(6)]]); W.append([{'ArmL3': .5, 'FingersL': .5}, {'FingersL': .5, 'FingersL2': .5}, {'FingersL2': 1.0}, {'FingersL2': 1.0}][j])
        m.loft(R, [skin], W, 'hand'); v = unit(R[3][0] + R[3][3] - R[2][0] - R[2][3]); y = -unit(np.cross(v, t)) * (1 if np.cross(v, t) @ q > 0 else -1)
        o = (sum(R[2]) / 6 * .35 + sum(R[3]) / 6 * .65) + y * r * .66; m.loft([[o + t * a * r + v * b * r + y * h * r for a, b in ((-.5, -.5), (.5, -.5), (.42, .62), (-.42, .62))] for h in (-.1, .16)], [nail], [{'FingersL2': 1.0}] * 2, 'nails')
    b0 = w + d * .62 * k + t * .95 * k; a = math.radians(thumb); e = unit(d * math.cos(a) + t * math.sin(a) + q * .35); c = b0 - e * .5 * k; R = []; e2 = unit(e + d * .9 + q * .2)
    for s, g, v in ((0, .56, e), (.95, .56, e), (.8, .5, e2), (.45, .32, e2)):
        c = c + v * s * k; x = unit(np.cross(v, q)); y = np.cross(x, v); R.append([c + (x * math.cos(h) + y * math.sin(h)) * g * k for h in [math.pi * (n + .5) / 3 for n in range(6)]])
    m.loft(R, [skin], [{'ArmL3': .6, 'ThumbL': .4}] + [{'ThumbL': 1.0}] * 3, 'hand')
    # светлая подушечка: всё, что смотрит туда же, куда ладонь
    for x in m.t:
        if x[3] == 'hand' and x[0] == skin:
            n = unit(np.cross(x[1][1] - x[1][0], x[1][2] - x[1][0])); s = 1 if x[1][:, 0].mean() > 0 else -1
            if n @ (q * A(s, 1, 1)) > .62: x[0] = pad

def foot(m, c, w, l, h, skin='Skin', nail='Nail', toes=4, spread=13, yaw=8):
    """Широкая голая ступня: толстые пальцы и плоские ногти, без когтей."""
    n0 = len(m.t); m.paw('LegL3', (0, 0), w, l, h, skin, None, toes=toes, spread=spread, group='feet'); R = rotm(0, 0, yaw)
    for x in m.t[n0:]:
        s = 1 if 'LegL3' in x[2][0] else -1; x[1] = (x[1] * A(s, 1, 1)) @ R.T * A(s, 1, 1) + A(c[0] * s, c[1], 0)

def torso(b):
    """То же тело без рук: по нему ложится шерсть туловища. Иначе ряд садится на рукав снаружи и не идёт за рукой."""
    t = Body(); t.p, t.cut = [x for x in b.p if not x[0].startswith('Arm')], b.cut; return t

class Mass(Body):
    """Шерсть крупной лепкой: толстые локоны срастаются у корня в одну форму и расходятся концами. Вместо сотни отдельных прядей даёт чистые большие грани."""
    def __init__(self): super().__init__(); self.lobes = []
    def lobe(self, bone, pts, r, k=.4, n=4, fat=(.8, 1.0, .95, .62, .22), flat=None):
        """Локон по точкам pts: r наибольшая полутолщина, fat её доли от корня к концу. bone: имя или [(имя, доля)...]."""
        f = spline(pts) if len(pts) > 2 else (lambda s, a=A(*pts[0]), b=A(*pts[1]): a + (b - a) * s); n = len(fat) - 1; P = [f(i / n) for i in range(n + 1)]
        for i in range(n):
            w = _chain(bone, (i + .5) / n); self.limb(max(w, key=w.get), P[i], P[i + 1], r * fat[i], r * fat[i + 1], k)
        self.lobes.append(np.array([f(t) for t in np.linspace(0, 1, 13)])); return self
    def build(self, m, color, tip=None, border=.7, h=.22, tris=1500, group='fur', soft=.4, pad=1.6, jag=.05, keep=None):
        """keep: функция центра грани, False убирает грань (изнанка под телом)."""
        P = np.concatenate(self.lobes); lo, hi = P.min(0) - pad, P.max(0) + pad; lo[0] = 0; lo[2] = max(lo[2], -.3) if h > .1 else lo[2]; V, F = self.mesh(lo, hi, h, tris, 99); W = self.weights(V, soft); r = np.random.default_rng(1); S = np.linspace(0, 1, 13)
        for f in F:
            c = V[list(f)].mean(0)
            if keep and not keep(c * A(np.sign(c[0]) or 1, 1, 1)): continue
            col = color
            if tip:
                q = A(abs(c[0]), c[1], c[2]); s = min(((np.linalg.norm(L - q, axis=1).min(), S[np.linalg.norm(L - q, axis=1).argmin()]) for L in self.lobes), key=lambda x: x[0])[1]; col = tip if s + r.uniform(-jag, jag) > border else color
            m.t.append([col, V[list(f)], [W[i] for i in f], group])
        return self

    def fan(self, bone, o, ax, count, r0, L, r, out=.9, half=0, up=(0, -1, 0), k=.35):
        """Венец локонов вокруг оси: наручи, сапоги, воротник."""
        o, ax = A(*o), unit(A(*ax)); e = unit(A(*up) - ax * (A(*up) @ ax)); x = np.cross(ax, e)
        for i in range(count):
            g = 2 * math.pi * (i + .5 * half) / count; q = e * math.cos(g) + x * math.sin(g); l = L * (1.12 if i % 2 else .92); self.lobe(bone, [o + q * r0, o + q * (r0 + out * .55) + ax * l * .42, o + q * (r0 + out) + ax * l], r, k)
        return self

def drape(b, rnd, z, angles, L, r, cy=0.0, out=.45, wave=.4, bone='Body', k=.32, flick=.7, dz=.35):
    """Ряд тяжёлых локонов вокруг туловища b на высоте z: лежат на теле, концы наружу. angles: 0 спереди, 180 сзади. Длина и высота у соседей разные, иначе ряд читается поясом."""
    M = Mass(); T = np.linspace(.4, 9, 150)
    for i, g in enumerate(angles):
        q = math.radians(g); mid = g < 1 or g > 179; o = A(0 if mid else math.sin(q), -math.cos(q), 0); x = A(-o[1], o[0], 0) * (0 if mid else wave * (1 if i % 2 else -1)); l = L * rnd.uniform(.8, 1.2); h = z + rnd.uniform(-dz, dz)
        s = lambda d, e: A(0, cy, h - d) + o * (T[np.argmax(b.field(A(0, cy, h - d) + o * T[:, None]) > 0)] + e); p = s(0, 0)
        M.lobe(bone(p) if callable(bone) else bone, [p - o * .3 + A(0, 0, .3), s(l * .33, out) + x, s(l * .68, out * .8) - x * .8, s(l, out + flick) + x * .3], r * rnd.uniform(.88, 1.12), k)
    return M

def ball(m, p, r, col, bone, group='ball', mirror=True, n=7, rows=(.8, 1.57, 2.34)):
    """Гранёный шарик: бубенец, ягода, голова птицы. r: число или (rx, ry, rz)."""
    p = A(*p); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); m.loft([[p + A(0, 0, r[2])]] + [[p + A(math.sin(a) * math.cos(q), math.sin(a) * math.sin(q), math.cos(a)) * r for q in [2 * math.pi * i / n for i in range(n)]] for a in rows] + [[p - A(0, 0, r[2])]], [col] if isinstance(col, str) else col, [{bone: 1.0} if isinstance(bone, str) else bone] * (len(rows) + 2), group, mirror=mirror)

def line(m, h, pts, w, color='Dark', bone='Head', n=9, group='head', lift=.012):
    """Тонкая линия по лицу (улыбка, морщинка): ломаная pts [(x, z)...] спереди ложится на поверхность h, концы сходят на нет."""
    f = spline([(x, 0, z) for x, z in pts]); C = []
    for i in range(n + 1):
        q = f(i / n); T = np.linspace(-2.2, .6, 280); d = h.field(np.stack([T * 0 + q[0], T, T * 0 + q[2]], 1)); C.append(A(q[0], T[np.argmax(d < 0)] if (d < 0).any() else -.5, q[2]))
    R = []
    for i, p in enumerate(C):
        t = unit(C[min(n, i + 1)] - C[max(0, i - 1)]); e = np.eye(3) * .04; q = np.concatenate([p + e, p - e]); g = h.field(q); u = unit(g[:3] - g[3:]); s = unit(np.cross(t, u)); k = w * (1 if pts[0][0] == 0 and i == 0 else math.sin(math.pi * (.12 + .86 * i / n)) ** .6)
        R.append([p + u * lift] if i == n else [p - s * k - u * .05, p + u * lift - s * k * .5, p + u * lift + s * k * .5, p + s * k - u * .05])
    m.loft(R, [color], [{bone: 1.0}] * (n + 1), group)
