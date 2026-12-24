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

def normal(b, p, e=.06):
    """Наружная нормаль тела b в точке p и расстояние до поверхности."""
    q = np.eye(3) * e; f = b.field(np.concatenate([p + q, p - q, [p]])); return unit(f[:3] - f[3:6]), f[6]

def tress(m, b, p, d, L, w, t, colors, bone=None, group='fur', border=.66, sway=0.0, flick=.5, lift=.16, hug=.4, sag=.16, root=.7, tip=.1, n=5, groove=0.0, skew=0.0, mirror=True, soft=.6, floor=-99):
    """Тяжёлый локон ложится на тело b: от точки p идёт в сторону d длиной L, огибает выпуклости, во впадины провисает, конец круглый и чуть отогнут.
    w полуширина, t толщина, colors [цвет, цвет конца с доли border], sway изгиб вбок, flick насколько отходит конец, groove глубина ложбинки (0: один плоский верх), skew сдвиг верха вбок.
    bone: None берёт веса у тела под корнем и концом; имя или [(кость, доля)...] как у lock; функция f(доля, веса тела)."""
    p, v = A(*p), unit(A(*d)); u, f = normal(b, p); p = p - u * f; C, U = [p - u * t * .35 - v * L * .06], [u]; c, W = p, []; T = [i / n for i in range(n)] + [1]
    g = 1.0      # g: насколько близко тело; свободный конец висит сам и к телу не липнет
    for s, q in zip(T, T[1:]):
        v = unit(v - u * (v @ u) * .85 * g - A(0, 0, 1) * sag * (q - s) * n * .5); c = c + v * L * (q - s); k, f = normal(b, c); o = lift * math.sin(math.pi * min(1, q * 1.2) * .5) + flick * L * .25 * max(0, (q - .45) / .55) ** 2
        g = max(0, 1 - max(0, f - o) / w); c = c + k * (o - f) * (1 if f < o else hug * g); c = c * A(1, 1, 0) + A(0, 0, max(c[2], floor)); u = unit(u * (1 - .65 * g) + k * .65 * g); C.append(c); U.append(u)
    X = [unit(np.cross(unit(C[min(n, i + 1)] - C[max(0, i - 1)]), U[i])) for i in range(n + 1)]; C = [q + x * sway * L * math.sin(math.pi * (.15 + 1.2 * s)) for q, x, s in zip(C, X, T)]; C[0] = C[0] - X[0] * sway * L * math.sin(math.pi * .15)
    base = b.weights(np.array([q - x * f for q, (x, f) in ((q, normal(b, q)) for q in C)]), soft) if bone is None or callable(bone) else None
    for i, s in enumerate(T): W.append(base[i] if bone is None else bone(s, base[i]) if callable(bone) else _chain(bone, s))
    G, K = [], []
    for i, s in enumerate(T):
        v = unit(C[min(n, i + 1)] - C[max(0, i - 1)]); x = unit(np.cross(v, U[i])); q = np.cross(x, v); last = s >= border - .5 / n; K.append(colors[-1] if last else colors[0])
        if i == n: G.append([C[i] - q * t * .1]); break
        f = root + (1 - root) * math.sin(math.pi / 2 * s / .3) if s < .3 else tip + (1 - tip) * (1 - ((s - .3) / .7) ** 1.6); h = f ** .7; z = .2 * w if last and i and K[i - 1] != K[i] else 0
        G.append([C[i] + x * w * f * a + q * t * h * k + v * z * g for a, k, g in (((-1, -.3, 1), (-.46 + skew, 1, -.6), (skew, 1 - groove, .2), (.46 + skew, 1, -.6), (1, -.3, 1)) if groove else ((-1, -.3, 1), (-.4 + skew, 1, -.5), (.4 + skew, 1, -.5), (1, -.3, 1)))])
    m.loft(G, K, W, group, mirror=mirror)

def ring(b, o, ax, angles, up=(0, -1, 0), far=9):
    """Точки поверхности вокруг оси ax из точки o внутри тела: угол 0 со стороны up, 90 наружу (+X). Возвращает [(точка, направление от оси)...]."""
    o, ax = A(*o), unit(A(*ax)); e = unit(A(*up) - ax * (A(*up) @ ax)); x = np.cross(ax, e); x = x if x[0] >= 0 else -x; T = np.linspace(.2, far, 200); R = []
    for g in angles: q = e * math.cos(math.radians(g)) + x * math.sin(math.radians(g)); R.append((o + q * T[np.argmax(b.field(o + q * T[:, None]) > 0)], q))
    return R

def drift(m, b, o, ax, base, tongues, t, bone, n=26, rows=4, peak=0.0, chips=(), up=(0, -1, 0), lip=.6, rough=.06, seed=1, group='snow', color='Snow', mirror=True, far=8, folds=()):
    """Сугроб лежит на теле b: лучи из точки o внутри тела расходятся от оси ax, стороны считаются от up через +X, все углы в градусах.
    base докуда он доходит от оси: 4 числа спереди, снаружи, сзади, изнутри. tongues языки [(сторона, ширина, длина)...]. t толщина, peak насколько выше вершина, край lip от толщины. chips сколы [(сторона, от оси, глубина)...]: плоские грани, без них сугроб читается подушкой. folds складки поперёк [(от оси, ширина, высота)...].
    Кромка заворачивается внутрь тела на .45: когда тело под снегом поворачивается, изнанка не открывается."""
    o, ax = A(*o), unit(A(*ax)); e = unit(A(*up) - ax * (A(*up) @ ax)); x = np.cross(ax, e); x = x if x[0] >= 0 else -x; r = np.random.default_rng(seed); T = np.linspace(.05, far, 260); G = []
    def way(a, th): a, th = math.radians(a), math.radians(th); return ax * math.cos(th) + (e * math.cos(a) + x * math.sin(a)) * math.sin(th)
    def at(a, th, h): q = way(a, th); return o + q * (T[np.argmax(b.field(o + q * T[:, None]) > 0)] + h)
    def ext(a):
        k = int(a // 90) % 4; f = (1 - math.cos(math.pi * (a % 90) / 90)) / 2; d = lambda c: abs((a - c + 180) % 360 - 180); return base[k] * (1 - f) + base[(k + 1) % 4] * f + max([0] + [l * (1 - (d(c) / w) ** 2) ** .8 for c, w, l in tongues if d(c) < w])
    S = [360 * i / n for i in range(n)]; E = [ext(a) for a in S]; high = lambda th: t + peak * math.exp(-(th / 30) ** 2) + sum(h * math.exp(-((th - c) / w) ** 2) for c, w, h in folds)
    G.append([at(0, 0, high(0))])
    for k in range(1, rows + 1):
        j = .3 * (k < rows); G.append([at(a + 360 / n * r.uniform(-j, j), th, high(th) * (1 + r.uniform(-rough, rough))) for i, a in enumerate(S) for th in [E[i] * (k + r.uniform(-j, j)) / rows]])
    for a, th, h in chips:
        q = way(a, th); lim = (at(a, th, high(th)) - o) @ q - h; G = [[p - q * max(0, (p - o) @ q - lim) for p in g] for g in G]
    G += [[at(a, E[i] + 3, t * lip) for i, a in enumerate(S)], [at(a, E[i] - 4, -.45) for i, a in enumerate(S)]]
    n0 = len(m.t); m.loft(G, [color], [{bone: 1.0}] * len(G), group, mirror=mirror)
    if group == 'snow':      # каждая грань со своими вершинами: снег гранёный, без гладких переходов
        for i, x in enumerate(m.t[n0:]): x[3] = f'snow{n0 + i}'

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
            s = p0 + (p1 - p0) * (0 if i == 0 else .1 + .9 * (i - 1) / (rows - 2)); k = k0 + (k1 - k0) * (i > 0); G.append([c + r * k * (h * math.sin(q) + (F * math.cos(math.radians(s)) + U * math.sin(math.radians(s))) * math.cos(q)) for q in np.linspace(-1.565, 1.565, n)])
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

def hand(m, w, d, palm, k=1.0, curl=(10, 20, 26), spread=9, skin='Skin', pad='SkinL', nail='Nail', fl=(1.75, 2.05, 1.95, 1.55), thumb=62, long=None):
    """Открытая левая ладонь: w запястье, d куда смотрят пальцы, palm куда смотрит ладонь. Пальцы гнутся в двух местах, FingersL и FingersL2, большой на ThumbL. Где суставы, считает joints.
    long: длина пальцев, если она больше fl: суставы остаются на месте, растёт всё, что за вторым."""
    w, d = A(*w), unit(A(*d)); q = A(*palm); q = unit(q - d * (q @ d)); t = np.cross(q, d); long = long or fl; S = lambda c, a, b, n=8, sq=.72: [c + t * a * math.copysign(abs(math.cos(x)) ** sq, math.cos(x)) + q * b * math.copysign(abs(math.sin(x)) ** sq, math.sin(x)) for x in [2 * math.pi * (j + .5) / n for j in range(n)]]
    m.loft([S(w - d * .5 * k, .95 * k, .72 * k), S(w + d * .35 * k, 1.12 * k, .68 * k), S(w + d * 1.2 * k + t * .04 * k, 1.42 * k, .64 * k), S(w + d * 1.85 * k, 1.42 * k, .56 * k), S(w + d * 2.12 * k, 1.28 * k, .36 * k)], [skin], [{'ArmL3': 1.0}] * 5, 'hand')
    kn = w + d * 2.0 * k
    def plate(a, b, y, r):
        """Ноготь на тыльной стороне между точками a и b, за кончик не выходит."""
        v = b - a; x = unit(np.cross(v, y)); n = unit(np.cross(x, v)); n = n if n @ y > 0 else -n; m.loft([[a + v * s + x * c * r + n * h * r for s, c in ((.06, -.44), (.06, .44), (.8, .38), (.98, 0), (.8, -.38))] for h in (-.2, .1)], [nail], [bone] * 2, 'nails')
    for i, (L0, L) in enumerate(zip(fl, long)):
        z = (1.5 - i) / 1.5; r = (.42, .45, .44, .38)[i] * k; a = math.radians(spread * z); e = unit(d * math.cos(a) + t * math.sin(a)); c = c0 = kn + t * z * 1.02 * k - d * .12 * k * abs(z); ang = 0; R = []; W = []; C = []; near = .36 * L0; rest = L - near
        for j, (s, g, bend) in enumerate(((0, .98, 0), (near, 1.08, curl[0]), (rest * .44, .97, curl[1]), (rest * .34, .84, curl[2]), (rest * .18, .52, curl[2] * .4), (rest * .04, 0, 0))):
            ang += bend; b = math.radians(ang); v = e * math.cos(b) + q * math.sin(b); c = c + v * s * k; b = math.radians(ang + (curl[j] * .5 if j < 3 else 0)); v = e * math.cos(b) + q * math.sin(b); y = unit(np.cross(v, t)); y = y if y @ q < 0 else -y; C.append((c, y))
            R.append([c + t * r * g * math.cos(x) + y * r * g * .95 * math.sin(x) for x in [math.pi * (h + .5) / 3 for h in range(6)]] if g else [c]); W.append([{'ArmL3': .5, 'FingersL': .5}, {'FingersL': .5, 'FingersL2': .5}][j] if j < 2 else {'FingersL2': 1.0})
        m.loft(R, [skin], W, 'hand'); bone = {'FingersL2': 1.0}; (p, y), (o, y2) = C[3], C[4]; plate(p + y * r * .8 - unit(o - p) * r * .12, o + y2 * r * .5, y, r)
        # костяшка с гребнем к запястью: между соседними остаётся канавка, в кулаке спереди видно четыре бугра
        m.loft([[c0 + d * s * k + t * x * u * k - q * (.4 + h * f) * k for x, f in ((-1, -.4), (-.62, .7), (0, 1), (.62, .7), (1, -.4))] for s, u, h in ((-1.0, .13, .16), (-.45, .22, .27), (-.02, .3, .4), (.28, .3, .33), (.5, .21, 0))], [skin], [{'ArmL3': 1.0}] * 5, 'knuckle')
    b0 = w + d * .62 * k + t * .95 * k; a = math.radians(thumb); e = unit(d * math.cos(a) + t * math.sin(a) + q * .35); c = b0 - e * .75 * k; R = []; C = []; e2 = unit(e + d * .9 + q * .2)
    for s, g, v in ((0, .66, e), (.75, .68, e), (.62, .56, e), (.72, .52, e2), (.5, .4, e2), (.24, .2, e2), (.05, 0, e2)):
        c = c + v * s * k; x = unit(np.cross(v, q)); y = np.cross(x, v); y = y if y @ q < 0 else -y; C.append((c, y)); R.append([c + (x * math.cos(h) + y * math.sin(h)) * g * k for h in [math.pi * (n + .5) / 3 for n in range(6)]] if g else [c])
    m.loft(R, [skin], [{'ArmL3': 1.0}, {'ArmL3': .6, 'ThumbL': .4}] + [{'ThumbL': 1.0}] * 5, 'hand'); bone = {'ThumbL': 1.0}; plate(C[3][0] + C[3][1] * .47 * k + e2 * .16 * k, C[5][0] + C[5][1] * .2 * k, C[4][1], .5 * k)
    # подушки ладони выше кожи: под пальцами и под большим, эта тянется до запястья
    for c, a0, b0, h, turn in ((w + d * 1.55 * k - t * .1 * k, .98, .46, .62, 0), (w + d * .62 * k + t * .56 * k, .5, .86, .7, -24)):
        u, v = (t * math.cos(math.radians(turn)) + d * math.sin(math.radians(turn)), d * math.cos(math.radians(turn)) - t * math.sin(math.radians(turn))); m.loft([[c + u * a0 * f * k * math.cos(a) + v * b0 * f * k * math.sin(a) + q * z * k for a in [math.pi / 4 * (i + .5) for i in range(8)]] for f, z in ((1.0, h - .3), (.98, h), (.7, h + .13))], [pad], [{'ArmL3': 1.0}] * 3, 'pad')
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
    def __init__(self): super().__init__(); self.lobes, self.box = [], []
    def ball(self, bone, c, r, **a): self.box += [A(*c) - A(*r), A(*c) + A(*r)]; return super().ball(bone, c, r, **a)
    def lobe(self, bone, pts, r, k=.4, n=4, fat=(.8, 1.0, .95, .62, .22), flat=None):
        """Локон по точкам pts: r наибольшая полутолщина, fat её доли от корня к концу. bone: имя или [(имя, доля)...]."""
        f = spline(pts) if len(pts) > 2 else (lambda s, a=A(*pts[0]), b=A(*pts[1]): a + (b - a) * s); n = len(fat) - 1; P = [f(i / n) for i in range(n + 1)]
        for i in range(n):
            w = _chain(bone, (i + .5) / n); self.limb(max(w, key=w.get), P[i], P[i + 1], r * fat[i], r * fat[i + 1], k)
        self.lobes.append(np.array([f(t) for t in np.linspace(0, 1, 13)])); return self
    def build(self, m, color, tip=None, border=.7, h=.22, tris=1500, group='fur', soft=.4, pad=1.6, jag=.05, keep=None):
        """keep: функция центра грани, False убирает грань (изнанка под телом)."""
        P = np.concatenate(self.lobes + [np.array(self.box)] * bool(self.box)); lo, hi = P.min(0) - pad, P.max(0) + pad; lo[0] = 0; lo[2] = max(lo[2], -.3) if h > .1 else lo[2]; V, F = self.mesh(lo, hi, h, tris, 99); W = self.weights(V, soft); r = np.random.default_rng(1); S = np.linspace(0, 1, 13)
        for f in F:
            c = V[list(f)].mean(0)
            if keep and not keep(c * A(np.sign(c[0]) or 1, 1, 1)): continue
            col = color
            if tip:
                q = A(abs(c[0]), c[1], c[2]); s = min(((np.linalg.norm(L - q, axis=1).min(), S[np.linalg.norm(L - q, axis=1).argmin()]) for L in self.lobes), key=lambda x: x[0])[1]; col = tip if s + r.uniform(-jag, jag) > border else color
            m.t.append([col, V[list(f)], [W[i] for i in f], group])
        return self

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
