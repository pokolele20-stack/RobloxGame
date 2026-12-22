"""Помощник к lib.py для змеиных тел, панцирей и кристаллов: путь с рамкой, труба с узором по граням, чешуя, гранёные купола, проверка сгибов для Spine, Claw и ног-пауков."""
import lib
from lib import *

class Track:
    """Плавный путь через точки (Катмулл-Ром, равномерный по длине) с управляемым верхом: ups[i] куда смотрит спина у точки i."""
    def __init__(self, pts, ups, N=600):
        P = [A(*p) for p in pts]; U = [A(*u) for u in ups]; Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; V = [U[0]] + U + [U[-1]]; C, H, K = [], [], []
        for i in range(1, len(P)):
            for t in np.linspace(0, 1, 60, endpoint=i == len(P) - 1):
                w = (.5 * (-t + 2 * t * t - t ** 3), .5 * (2 - 5 * t * t + 3 * t ** 3), .5 * (t + 4 * t * t - 3 * t ** 3), .5 * (-t * t + t ** 3))
                C.append(sum(a * b for a, b in zip(w, Q[i - 1:i + 3]))); e = t * t * (3 - 2 * t); H.append(V[i] * (1 - e) + V[i + 1] * e); K.append(i - 1 + t)
        C, H = np.array(C), np.array(H); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; self.len = d[-1]; self.s = np.linspace(0, 1, N); d /= d[-1]
        self.c = np.stack([np.interp(self.s, d, C[:, i]) for i in range(3)], 1); self.h = np.stack([np.interp(self.s, d, H[:, i]) for i in range(3)], 1); self.k = np.interp(range(len(P)), K, d)      # k[i]: доля длины у точки i
    def at(self, s): return A(*(np.interp(s, self.s, self.c[:, i]) for i in range(3)))
    def fr(self, s):
        """Точка, направление вперёд по пути, бок, верх."""
        d = unit(self.at(min(1, s + .006)) - self.at(max(0, s - .006))); h = A(*(np.interp(s, self.s, self.h[:, i]) for i in range(3))); u = unit(h - d * (h @ d)); return self.at(s), d, np.cross(d, u), u

def hat(names, knots):
    """Плавный вес вдоль цепочки: у кости i полный вес в точке knots[i], между точками линейно."""
    def w(s):
        if s <= knots[0]: return {names[0]: 1.0}
        for i in range(len(names) - 1):
            if s <= knots[i + 1]: k = (s - knots[i]) / (knots[i + 1] - knots[i]); return {n: x for n, x in ((names[i], 1 - k), (names[i + 1], k)) if x > .02}
        return {names[-1]: 1.0}
    return w

def solid(m, V, faces, color, w, group, mirror=False):
    """Замкнутая фигура из вершин V и граней (любые выпуклые многоугольники). color: имя или функция номера грани. w: веса на всю фигуру или список по вершинам. Нормали наружу ставятся сами."""
    V = [A(*v) for v in V]; T = [(i, f[0], f[k], f[k + 1]) for i, f in enumerate(faces) for k in range(1, len(f) - 1)]; vol = sum(V[a] @ np.cross(V[b], V[c]) for _, a, b, c in T)
    W = w if isinstance(w, list) else [{w: 1.0} if isinstance(w, str) else w] * len(V)
    for s in ((1, -1) if mirror else (1,)):
        for i, a, b, c in T:
            if (vol < 0) != (s < 0): b, c = c, b
            m.t.append([color(i) if callable(color) else color, np.array([V[a], V[b], V[c]]) * A(s, 1, 1), [{side(n, s < 0): x for n, x in W[q].items()} for q in (a, b, c)], group])

def scale(m, p, d, o, w, l, lift, color, wt, group, mirror=False, low=.06, color2=None):
    """Чешуя: приподнятый ромб с гребнем, 6 треугольников. p корень на поверхности, d куда растёт, o наружу."""
    d = unit(d - o * (d @ o)); x = np.cross(d, o); c2 = color2 or color
    solid(m, [p - d * l * .15 - o * low, p + d * l * .38 - x * w - o * low, p + d * l * .42 + o * lift, p + d * l * .38 + x * w - o * low, p + d * l + o * lift * .7], [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3), (0, 3, 1), (1, 3, 4)], lambda i: c2 if i in (1, 3) else color, wt, group, mirror)

def tube(m, tr, r, S, sides, color, wt, group, shape=lambda a: 1.0, tip=True, cap=True):
    """Труба по пути Track с рисунком: color(i, j) цвет грани между кольцами i и i+1, j номер от спины по кругу; shape(угол от спины) форма сечения; S доли колец."""
    R = []
    for i, s in enumerate(S):
        c, d, x, u = tr.fr(s)
        if tip and i == len(S) - 1: R.append([c]); break
        R.append([c + (u * math.cos(a) + x * math.sin(a)) * r(s) * shape(a) for a in (2 * math.pi * (j + .5) / sides for j in range(sides))])
    V = [p for q in R for p in q]; W = [wt(s) for s, q in zip(S, R) for _ in q]; F, C = [], []; o = 0
    for i in range(len(R) - 1):
        n = len(R[i])
        for j in range(n):
            k = (j + 1) % n; F.append((o + j, o + k, o + n + k, o + n + j) if len(R[i + 1]) > 1 else (o + j, o + k, o + n)); C.append(color(i, k))
        o += n
    if cap: F.append(tuple(range(sides))[::-1]); C.append(C[0])
    solid(m, V, F, lambda i: C[i], W, group)

def gem(m, at, d, l, w, colors, bone, group='crystal', sides=5, neck=.6, spin=.4, mirror=False, lean=(0, 0, 0), base=.7, flat=1.0, x=None):
    """Кристалл с характером: грани через одну светлее (colors[0], colors[1]), верхушка скошена (colors[2]). flat сплющивает поперёк x."""
    d = unit(A(*d)); x = unit(np.cross(d, A(.3, 1, .2))) if x is None else unit(A(*x) - d * (A(*x) @ d)); u = np.cross(d, x); o = A(*at); L = A(*lean)
    ring = lambda t, k, z: [o + d * l * (t + z * math.cos(2 * math.pi * j / sides + spin)) + L * t * l + (x * math.cos(2 * math.pi * j / sides + spin) + u * flat * math.sin(2 * math.pi * j / sides + spin)) * w * k for j in range(sides)]
    V = ring(-.12, base, 0) + ring(neck, 1.0, .07) + [o + d * l + L * l + x * w * .22]; n = sides
    F = [(j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)] + [(n + j, n + (j + 1) % n, 2 * n) for j in range(n)] + [tuple(range(n))[::-1]]
    c = list(colors) + [colors[-1]] * 3; solid(m, V, F, lambda i: (c[0] if i % 2 else c[1]) if i < n else (c[2] if i % 2 else c[3]), bone, group, mirror)

def _split(Q, w, o, m):
    """Замена lib._split: вершина точно на плоскости разреза идёт в обе половины. В lib она уходит только внутрь, наружный кусок теряет треугольник и на рисунке остаётся дыра."""
    d = (Q - o) @ m; d = np.where(abs(d) < 1e-7, 0, d)
    if d.max() <= 0: return [(Q, w)], []
    if d.min() >= 0: return [], [(Q, w)]
    I, O = [], []
    for i in range(3):
        j = (i + 1) % 3; e = (Q[i], w[i])
        if d[i] <= 0: I.append(e)
        if d[i] >= 0: O.append(e)
        if d[i] * d[j] < 0: k = d[i] / (d[i] - d[j]); e = (Q[i] + (Q[j] - Q[i]) * k, {b: w[i].get(b, 0) * (1 - k) + w[j].get(b, 0) * k for b in {**w[i], **w[j]}}); I.append(e); O.append(e)
    fan = lambda R: [(np.array([R[0][0], R[i][0], R[i + 1][0]]), [R[0][1], R[i][1], R[i + 1][1]]) for i in range(1, len(R) - 1)]
    return fan(I), fan(O)
lib._split = _split

_bend = lib.bend
def bend(m):
    """Вид 7 для зверей без обычных четырёх ног: изгиб позвоночника, клешней, хвоста, ног-пауков."""
    from mathutils import Matrix
    _bend(m); rig = bpy.data.objects['Rig']
    for pb in rig.pose.bones:
        n = pb.name; r = None; num = int(n[-1]) if n[-1].isdigit() else 1; sd = -1 if n.rstrip('0123456789').endswith('R') else 1
        if n.startswith('Spine'): r = [9 * math.sin(num * 1.1), 0, 12 * math.cos(num * .9)]
        elif n.startswith('Claw'): r = [0, 0, 26 * sd] if num == 1 else [0, 0, -20 * sd]
        elif n.startswith('Arm'): r = [18, 0, -16 * sd] if num == 1 else [14, 0, 10 * sd]
        elif n[:4] in ('LegA', 'LegC') and n[4] in 'LR': r = [0, (-16 if num == 1 else 26) * sd, 14 * sd]
        elif n[:4] in ('LegB', 'LegD') and n[4] in 'LR' and any(k.startswith('LegA') for k in m.bones): r = [0, (12 if num == 1 else -18) * sd, -14 * sd]
        elif n.startswith(('Whisk', 'Mane', 'Tent', 'Hood', 'Wattle')): r = [12, 0, 10 * sd]
        if r is None: continue
        q = rotm(-r[0], r[1], r[2]); B = np.array(pb.bone.matrix_local.to_3x3()); pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = Matrix((B.T @ q @ B).tolist()).to_quaternion()
    bpy.context.view_layer.update()
lib.bend = bend

def fit(m, h=None, floor=0.0):
    """Ставит зверя на высоту floor и растягивает до роста h вместе с костями."""
    clean(m); P = np.concatenate([t[1] for t in m.t]); lo, hi = P[:, 2].min(), P[:, 2].max(); q = h / (hi - lo) if h else 1.0; o = A(0, 0, floor - lo * q)
    for t in m.t: t[1] = t[1] * q + o
    m.bones = {n: (p, a * q + o, b * q + o) for n, (p, a, b) in m.bones.items()}
    return q, o

def seg(m, a, b, ra, rb, up, color, wt, group, sides=6, bulge=1.18, flat=.8, mirror=True, mid=None, ends=(.72, .8)):
    """Членик ноги или руки: гранёный, толстый посередине, суженный у суставов. ra, rb радиусы у концов, mid точка изгиба, flat сплющивание вдоль up."""
    a, b = A(*a), A(*b); P = [a, a * .5 + b * .5 if mid is None else A(*mid), b]; R, W = [], []
    for s, q in ((0, ends[0]), (.16, 1.0), (.5, bulge), (.84, 1.0), (1.0, ends[1])):
        c = (1 - s) ** 2 * P[0] + 2 * s * (1 - s) * P[1] + s * s * P[2]; d = unit(2 * (1 - s) * (P[1] - P[0]) + 2 * s * (P[2] - P[1])); x = unit(np.cross(d, A(*up))); u = np.cross(x, d); r = (ra + (rb - ra) * s) * q
        R.append([c + (x * math.cos(t) + u * flat * math.sin(t)) * r for t in (2 * math.pi * (j + .5) / sides for j in range(sides))]); W.append(wt(s) if callable(wt) else ({wt: 1.0} if isinstance(wt, str) else wt))
    m.loft(R, color if isinstance(color, list) else [color], W, group, mirror=mirror)

def ball(m, c, r, color, wt, group, n=8, rows=4, rot=(0, 0, 0), mirror=False, jit=0.0, seed=1):
    """Гранёный шар или эллипсоид: rows поясов по n граней со сдвигом. color: имя или функция номера грани (верхняя шапка, пояса, нижняя шапка)."""
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); c = A(*c); g = np.random.default_rng(seed); V = [A(0, 0, 1)]; F = []
    for i in range(1, rows):
        t = math.pi * i / rows; V += [A(math.sin(t) * math.cos(p), math.sin(t) * math.sin(p), math.cos(t)) * (1 + jit * g.uniform(-1, 1)) for p in (2 * math.pi * (j + .5 * (i % 2)) / n for j in range(n))]
    V.append(A(0, 0, -1)); q = lambda i, j: 1 + (i - 1) * n + j % n
    F += [(0, q(1, j), q(1, j + 1)) for j in range(n)]
    for i in range(1, rows - 1):
        e = i % 2
        for j in range(n): F += [(q(i, j), q(i + 1, j + e), q(i, j + 1)), (q(i, j + 1), q(i + 1, j + e), q(i + 1, j + 1 + e))]
    F += [(len(V) - 1, q(rows - 1, j + 1), q(rows - 1, j)) for j in range(n)]
    solid(m, [c + R @ (v * r) for v in V], F, color, wt, group, mirror)

def hit(b, c, o, far=4.0):
    """Точка на поверхности тела b по лучу из c в сторону o (последний выход наружу)."""
    c, o = A(*c), unit(A(*o)); T = np.linspace(.02, far, 160); h = b.field(c + o * T[:, None]); j = np.where(h[:-1] < 0)[0]; return c + o * T[(j[-1] + 1) if len(j) else 0]

def normal(b, p, e=.12):
    p = A(*p); return unit(A(*(float(b.field((p + d)[None])[0] - b.field((p - d)[None])[0]) for d in np.eye(3) * e)))

def glass(m, q, color, h, wt, group, n, inset=.1):
    """Гранёное стёклышко витража: четырёхугольник q (4 точки по кругу), вершина приподнята вдоль n на h. wt: веса по точкам."""
    q = [A(*p) for p in q]; c = sum(q) / 4; r = [p + (c - p) * inset for p in q]; v = r + [c + A(*n) * h]; w = wt + [{k: sum(x.get(k, 0) for x in wt) / 4 for k in set().union(*wt)}]
    for i in range(4):
        j = (i + 1) % 4; P = np.array([v[i], v[j], v[4]]); W = [w[i], w[j], w[4]]
        if np.cross(P[1] - P[0], P[2] - P[0]) @ A(*n) < 0: P, W = P[[0, 2, 1]], [W[0], W[2], W[1]]
        m.t.append([color, P, W, group])

def tile(m, p, d, n, w0, w1, l, h, color, wt, group, mirror=False, top=None, inset=.16, base=.1):
    """Плашка: трапеция шириной w0 у корня и w1 у края, длина l вдоль d, приподнята на h вдоль n, скошенные бока. Ожерелья, щитки, пластины брони."""
    n = unit(A(*n)); d = unit(A(*d) - n * (A(*d) @ n)); x = np.cross(d, n); p = A(*p); q = [(-w0, 0), (w0, 0), (w1, l), (-w1, l)]; c = A(0, l / 2); r = [tuple(c + (A(*a) - c) * (1 - inset)) for a in q]
    V = [p + x * a + d * b_ - n * base for a, b_ in q] + [p + x * a + d * b_ + n * h for a, b_ in r]
    solid(m, V, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (3, 2, 1, 0)], lambda i: (top or color) if i == 0 else color, wt, group, mirror)

def fang(m, p, d, l, w, color, wt, group, mirror=True):
    """Зуб: четырёхгранная пирамидка, 6 треугольников."""
    d = unit(A(*d)); x = unit(np.cross(d, A(.2, 1, .1))); y = np.cross(d, x); p = A(*p) - d * .06; solid(m, [p + x * w, p + y * w, p - x * w, p - y * w, p + d * l], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (3, 2, 1, 0)], color, wt, group, mirror)

def cuff(m, a, b, r, colors, wt, group, sides=8, mirror=True, lip=1.12, flat=1.0, up=(0, 1, 0)):
    """Браслет или обруч на лапе, шее, хвосте: два бортика и пояс между ними. colors: бортик, пояс."""
    a, b = A(*a), A(*b); d = unit(b - a); x = unit(np.cross(d, A(*up))); u = np.cross(x, d); R = []
    for s, k in ((0, .8), (0, lip), (.25, lip), (.3, 1.0), (.7, 1.0), (.75, lip), (1, lip), (1, .8)): R.append([a + (b - a) * s + (x * math.cos(t) + u * flat * math.sin(t)) * (r[0] + (r[1] - r[0]) * s) * k for t in (2 * math.pi * (j + .5) / sides for j in range(sides))])
    c = colors; m.loft(R, [c[0], c[0], c[0], c[1], c[0], c[0], c[0]], [{wt: 1.0} if isinstance(wt, str) else wt] * 8, group, mirror=mirror)

def _ears(c, n):
    """Отсечение ушей: треугольники контура c (номера точек), самое толстое ухо первым. Пусто, если контур пересекает сам себя."""
    k = max(range(3), key=lambda i: abs(n[i])); u, v = (k + 1) % 3, (k + 2) % 3; g = 1 if n[k] > 0 else -1; p = [(q[u], q[v] * g) for q in c]; I = list(range(len(p))); T = []
    x = lambda a, b, d: (p[b][0] - p[a][0]) * (p[d][1] - p[a][1]) - (p[b][1] - p[a][1]) * (p[d][0] - p[a][0])
    while len(I) > 3:
        best = None
        for i in range(len(I)):
            a, b, d = I[i - 1], I[i], I[(i + 1) % len(I)]; w = x(a, b, d)
            if w <= 1e-9 or any(x(a, b, q) >= -1e-9 and x(b, d, q) >= -1e-9 and x(d, a, q) >= -1e-9 for q in I if q not in (a, b, d)): continue
            r = w / max(math.dist(p[a], p[b]), math.dist(p[b], p[d]), math.dist(p[d], p[a])) ** 2
            if best is None or r > best[0]: best = (r, i, (a, b, d))
        if best is None: return []
        T.append(best[2]); I.pop(best[1])
    return T + [tuple(I)] if x(*I) > 0 else []

def clean(m, groups=('body', 'head')):
    """После рисунков decal сливает обратно только обрезки одной плоскости и защищает группу от упрощения в objects(): иначе на крупной огранке большие грани складываются в лоскуты."""
    for g in groups:
        T = [t for t in m.t if t[3] == g]
        if not T: continue
        idx, V, W, F, C = {}, [], [], [], []; names = sorted({t[0] for t in T})
        for c, P, w, _ in T:
            f = []
            for p, x in zip(P, w):
                k = tuple(np.round(p, 4))
                if k not in idx: idx[k] = len(V); V.append(p); W.append(x)
                f.append(idx[k])
            if len(set(f)) == 3: F.append(f); C.append(names.index(c))
        me = bpy.data.meshes.new('c'); me.from_pydata([v.tolist() for v in V], [], F); bm = bmesh.new(); bm.from_mesh(me); L = bm.verts.layers.int.new('i'); bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
        for i, v in enumerate(bm.verts): v[L] = i
        for f, c in zip(bm.faces, C): f.material_index = c
        bmesh.ops.dissolve_limit(bm, angle_limit=.0015, verts=bm.verts, edges=bm.edges, delimit={'MATERIAL'}); out = []; tri = lambda a, b, c: np.linalg.norm(np.cross(b - a, c - a)) / 2
        Q = np.array([V[i] for f in F for i in f]).reshape(-1, 3, 3); mid = Q.mean(1); C = np.array(C)
        for f in bm.faces:      # контур, который не разбивается без перекрытий, заменяется исходными треугольниками под ним
            P = np.array([V[v[L]] for v in f.verts]); n = np.array(f.normal); K = [v[L] for v in f.verts]; S = _ears(P, n) if len(K) > 3 else [(0, 1, 2)]; a = f.calc_area()
            if abs(sum(tri(*P[list(t)]) for t in S) - a) < 1e-3 * max(a, .02): out += [(f.material_index, [K[i] for i in t]) for t in S]; continue
            k = np.argmax(abs(n)); u, w = [(1, 2), (2, 0), (0, 1)][k]; near = np.where((C == f.material_index) & (abs((mid - P[0]) @ n) < .004))[0]
            for i in near:
                x, y = mid[i][u], mid[i][w]; odd = False
                for p, q in zip(P, np.roll(P, -1, 0)):
                    if (p[w] > y) != (q[w] > y) and x < (q[u] - p[u]) * (y - p[w]) / (q[w] - p[w]) + p[u]: odd = not odd
                if odd and np.cross(Q[i][1] - Q[i][0], Q[i][2] - Q[i][0]) @ n > 0: out.append((f.material_index, F[i]))
        bm.free(); bpy.data.meshes.remove(me); m.solid = getattr(m, 'solid', set()) | {g}; m.t = [t for t in m.t if t[3] != g] + [[names[c], np.array([V[i] for i in t]), [W[i] for i in t], g] for c, t in out if tri(*(V[i] for i in t)) > 1e-7]

_objects = lib.Model.objects
def objects(self, *a, **k):
    """Группы после clean на время сборки зовутся web_*, чтобы lib их не упрощала; потом имена возвращаются (export.py считает по body и head размер тела)."""
    s = getattr(self, 'solid', set())
    for t in self.t: t[3] = 'web_' + t[3] if t[3] in s else t[3]
    r = _objects(self, *a, **k)
    for t in self.t: t[3] = t[3][4:] if t[3][:4] == 'web_' and t[3][4:] in s else t[3]
    return r
lib.Model.objects = objects

def cast(b, lo, hi, h=.1, tris=1000):
    """Замена Body.mesh для малого числа граней: упрощает одну половину и отражает её. У симметричного упрощения Blender на грубой сетке одна нога складывается лоскутами."""
    lo, hi = A(*lo), A(*hi); lo[0] = -2 * h; ax = [np.arange(lo[i], hi[i] + h, h) for i in range(3)]; g = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    d = np.concatenate([b.field(c) for c in np.array_split(g.reshape(-1, 3), 24)]).reshape(g.shape[:3]); v, f, _, _ = marching_cubes(d, 0, spacing=(h, h, h)); v += lo
    me = bpy.data.meshes.new('h'); me.from_pydata(v.tolist(), [], f[:, ::-1].tolist()); bm = bmesh.new(); bm.from_mesh(me)
    for isl in lib._islands(bm)[1:]: bmesh.ops.delete(bm, geom=isl, context='VERTS')
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_inner=True); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=h * .02); bmesh.ops.triangulate(bm, faces=bm.faces); n = len(bm.faces); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new('h', me); bpy.context.scene.collection.objects.link(ob); q = ob.modifiers.new('d', 'DECIMATE'); q.ratio = min(1, tris / 2 / n); q.use_collapse_triangulate = True
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); bm = bmesh.new(); bm.from_mesh(e); bpy.data.objects.remove(ob)
    for x in bm.verts:
        if x.is_boundary or x.co.x < 1e-3: x.co.x = 0
    bm.verts.index_update(); H = np.array([x.co[:] for x in bm.verts]); T = [tuple(x.index for x in t.verts) for t in bm.faces]; bm.free(); mir, V = {}, list(H)
    for i, p in enumerate(H):
        if p[0] < 1e-6: mir[i] = i
        else: mir[i] = len(V); V.append(p * A(-1, 1, 1))
    F = [t for t in T if len({*t}) == 3 and max(H[i][0] for i in t) > 1e-6]; F += [(mir[a], mir[c], mir[b_]) for a, b_, c in F]; V = np.array(V); vol = sum(V[a] @ np.cross(V[b_], V[c]) for a, b_, c in F)
    return V, (F if vol > 0 else [(a, c, b_) for a, b_, c in F])

def twin(m, *groups):
    """Зеркальная правая копия групп, слепленных и раскрашенных только слева (глаза с узором, ступни)."""
    m.t += [[c, (P * A(-1, 1, 1))[[0, 2, 1]], [{side(n, True): x for n, x in w[i].items()} for i in (0, 2, 1)], g] for c, P, w, g in m.t if g in groups]
