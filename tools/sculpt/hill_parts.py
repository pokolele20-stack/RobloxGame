"""Общие приёмы больших тел горок (наборы kit_hill_*.py): листы с известным лицом, прижим под дорогу, срез, проверка просвета. s это расстояние от начала модели вперёд, y = -s."""
from hill_kit import *

EDGE = 31.4      # дорога с бортиком кончается на 30,9: всё, что ближе, лежит под плитами
B1 = [{'Body': 1.0}] * 3

def put(m, P, col, group): m.t.append([col, np.array(P, float), B1, group])
def nrm(P): return np.cross(P[1] - P[0], P[2] - P[0])

def sheet(m, G, col, out, group='hard', loop=False):
    """Лист по сетке точек G[i][j], лицом в сторону out (вектор или функция(точка)). col: имя, список по i или функция(i, j, центр, нормаль). Лицо выбирается сразу для всего листа."""
    T = []; n = len(G[0])
    for i in range(len(G) - 1):
        for j in range(n if loop else n - 1):
            k = (j + 1) % n; a, b, c, d = (A(*p) for p in (G[i][j], G[i + 1][j], G[i + 1][k], G[i][k]))
            T += [(i, j, np.array(q)) for q in (((a, b, c), (a, c, d)) if np.linalg.norm(a - c) <= np.linalg.norm(b - d) else ((a, b, d), (b, c, d)))]
    T = [t for t in T if np.linalg.norm(nrm(t[2])) > 1e-5]; f = out if callable(out) else (lambda c: A(*out)); s = sum(nrm(P) @ f(P.mean(0)) for _, _, P in T)
    for i, j, P in T:
        P = P if s > 0 else P[[0, 2, 1]]; m.t.append([col(i, j, P.mean(0), unit(nrm(P))) if callable(col) else col[min(i, len(col) - 1)] if isinstance(col, (list, tuple)) else col, P, B1, group])

def cut(T, o, n, keep=True):
    """Делит треугольники плоскостью (точка o, нормаль n): список с той стороны, куда смотрит -n, и список с другой."""
    o, n = A(*o), A(*n); lo, hi = [], []
    for t in T:
        d = (t[1] - o) @ n
        if d.max() <= 1e-6: lo.append(t); continue
        if d.min() >= -1e-6: hi.append(t); continue
        for sg, dst in ((1, lo), (-1, hi)):
            Q = []
            for i in range(3):
                a, b, da, db = t[1][i], t[1][(i + 1) % 3], d[i] * sg, d[(i + 1) % 3] * sg
                if da <= 0: Q.append(a)
                if da * db < 0: Q.append(a + (b - a) * da / (da - db))
            dst += [[t[0], np.array([Q[0], Q[i], Q[i + 1]]), t[2], t[3]] for i in range(1, len(Q) - 1)]
    ok = lambda L: [t for t in L if np.linalg.norm(nrm(t[1])) > 1e-4]; return ok(lo), ok(hi)

def trim(m, n0, o, n): m.t[n0:] = cut(m.t[n0:], o, n)[0]

def press(m, road, n0=0, gap=1.5, x0=EDGE, over=6.5, step=11.0, span=(-1e9, 1e9)):
    """Прижимает детали под дорогу: ближе x0 не выше road(s) - gap, снаружи не выше road(s) + over. Большие треугольники сперва делятся, иначе их середина осталась бы над дорогой."""
    T = m.t[n0:]; out = []
    if not T: return
    a, b = cut(T, (x0, 0, 0), (1, 0, 0)); c, a = cut(a, (-x0, 0, 0), (1, 0, 0))
    for part, inner in ((a, True), (b + c, False)):
        lim = lambda y: road(-y) + (-gap if inner else over); hot = [t for t in part if any(p[2] > lim(p[1]) for p in t[1]) and span[0] < -t[1][:, 1].mean() < span[1]]; ids = {id(t) for t in hot}; out += [t for t in part if id(t) not in ids]
        ys = [p[1] for t in hot for p in t[1]]
        if ys:
            for y in np.arange(math.ceil(min(ys) / step) * step, max(ys), step): lo, hi = cut(hot, (0, y, 0), (0, 1, 0)); hot = lo + hi
        for t in hot: t[1] = np.array([[p[0], p[1], min(p[2], lim(p[1]))] for p in t[1]])
        out += [t for t in hot if np.linalg.norm(nrm(t[1])) > 1e-4]
        if not inner:      # борт канавы: от края, поднятого над дорогой, вниз под плиты
            for t in [*out]:
                E = [p for p in t[1] if abs(abs(p[0]) - x0) < 1e-4 and span[0] < -p[1] < span[1]]
                if len(E) == 2 and max(p[2] - road(-p[1]) + gap for p in E) > .02:
                    a, b = E; c, d = (A(p[0], p[1], min(p[2], road(-p[1]) - gap)) for p in E)
                    for P in ((a, b, d), (a, d, c)):
                        P = np.array(P); v = nrm(P)
                        if np.linalg.norm(v) > 1e-4: out.append([t[0], P if v[0] * a[0] < 0 else P[[0, 2, 1]], t[2], t[3] + 'w'])
    m.t[n0:] = out

def check(m, road, span, gap=1.4, name=''):
    """Печатает, насколько модель вылезает в просвет дороги (должно быть <= 0) и наружные пределы."""
    worst = (-99, None); side = (-99, None)
    for t in m.t:
        for w in ((1 / 3,) * 3, (1, 0, 0), (0, 1, 0), (0, 0, 1), (.5, .5, 0), (.5, 0, .5), (0, .5, .5)):
            p = A(*w) @ t[1]; s = -p[1]
            if span[0] <= s <= span[1]:
                e = p[2] - road(s)
                if abs(p[0]) < 31: worst = max(worst, (round(e + gap, 2), tuple(p.round(1)), t[0], t[3]), key=lambda v: v[0])
                elif abs(p[0]) < 62: side = max(side, (round(e, 2), tuple(p.round(1)), t[0], t[3]), key=lambda v: v[0])
    P = np.concatenate([t[1] for t in m.t]); print('ПРОСВЕТ', name, worst, 'БОКА', side, 'x', P[:, 0].min().round(1), P[:, 0].max().round(1), 's', (-P[:, 1].max()).round(1), (-P[:, 1].min()).round(1), 'z', P[:, 2].min().round(1), 'треуг', len(m.t)); c = {}
    for t in m.t: c[t[3]] = c.get(t[3], 0) + 1
    print('ПРОСВЕТ части', dict(sorted(c.items(), key=lambda v: -v[1])))

def line(P, step):
    """Ломаная, пройденная ровным шагом: точки и направления."""
    P = np.array(P, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(2, round(d[-1] / step) + 1); q = np.linspace(0, d[-1], n); Q = np.stack([np.interp(q, d, P[:, k]) for k in range(P.shape[1])], 1); D = np.gradient(Q, axis=0); return Q, D / np.maximum(np.linalg.norm(D, axis=1), 1e-9)[:, None], q

def drips(n, seed, lo, hi, w=4, gap=.35):
    """Длины потёков глазури, лавы, мха вдоль края: n точек, у каждого потёка w точек, разная длина, между ними подтёк gap от короткого."""
    r = np.random.default_rng(seed); out = []
    while len(out) < n + w: L = r.uniform(lo, hi) * (1.35 if r.random() < .22 else 1); k = w if r.random() < .7 else w + 1; out += [lo * gap * r.uniform(.7, 1.3)] + [L * (.86 if j in (0, k - 2) and k > 3 else 1) for j in range(k - 1)]
    return np.array(out[:n])
