"""Лепка существ: тело из мышц с плавным слиянием (SDF), огранка, острые детали, раскраска с чёткими краями, веса костей.
Единицы: studs. Z вверх, зверь смотрит в -Y, левая сторона зверя это +X. Всё с x > 0 зеркалится само."""
import math
import numpy as np
from skimage.measure import marching_cubes
import bpy, bmesh

bpy.ops.wm.read_factory_settings(use_empty=True)
A = lambda *v: np.array(v, float)
unit = lambda v: v / (np.linalg.norm(v) or 1)

# ---------- формы ----------
def _rcone(p, a, b, r1, r2):
    ba = b - a; l2 = ba @ ba; rr = r1 - r2; a2 = l2 - rr * rr; il2 = 1 / l2
    pa = p - a; y = pa @ ba; z = y - l2
    q = pa * l2 - y[:, None] * ba; x2 = np.einsum('ij,ij->i', q, q)
    y2, z2 = y * y * l2, z * z * l2; k = np.sign(rr) * rr * rr * x2
    d = (np.sqrt(np.maximum(x2 * a2 * il2, 0)) + y * rr) * il2 - r1
    c1 = np.sign(z) * a2 * z2 > k; c2 = np.sign(y) * a2 * y2 < k
    d = np.where(c2, np.sqrt(x2 + y2) * il2 - r1, d)
    return np.where(c1, np.sqrt(x2 + z2) * il2 - r2, d)

def rotm(rx=0, ry=0, rz=0):
    a, b, c = (math.radians(t) for t in (rx, ry, rz))
    X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X

def _ell(p, c, r, R):
    q = (p - c) @ R; k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / (r * r), axis=1)
    return np.where(k0 < 1e-6, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))

def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25

def smax(a, b, k): return -smin(-a, -b, k)

class Body:
    """Набор мышц. Каждая принадлежит кости; из расстояний до мышц потом считаются веса."""
    def __init__(self): self.p, self.cut = [], []
    def limb(self, bone, a, b, ra, rb, k=0.35, flat=None):
        self.p.append((bone, k, lambda q, a=A(*a), b=A(*b): _rcone(q, a, b, ra, rb))); return self
    def chain(self, bone, pts, radii, k=0.35):
        for i in range(len(pts) - 1):
            self.limb(bone if isinstance(bone, str) else bone[i], pts[i], pts[i + 1], radii[i], radii[i + 1], k)
        return self
    def ball(self, bone, c, r, rot=(0, 0, 0), k=0.35):
        R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r)))
        self.p.append((bone, k, lambda q, c=A(*c): _ell(q, c, r, R))); return self
    def carve(self, c, r, rot=(0, 0, 0), k=0.15):
        R = rotm(*rot); r = A(*r); self.cut.append((k, lambda q, c=A(*c): _ell(q, c, r, R))); return self
    def slab(self, o, n, k=0.12):
        """Срезает всё, что выше плоскости (o, n): даёт жёсткую грань."""
        n = unit(A(*n)); self.cut.append((k, lambda q, o=A(*o): -((q - o) @ n))); return self
    def field(self, q):
        q = q.copy(); q[:, 0] = np.abs(q[:, 0]); d = None
        for _, k, f in self.p: v = f(q); d = v if d is None else smin(d, v, k)
        for k, f in self.cut: d = smax(d, -f(q), k)
        return d
    def weights(self, q, soft=0.22):
        s = q[:, 0] < 0; m = q.copy(); m[:, 0] = np.abs(m[:, 0])
        ds = {}
        for b, _, f in self.p: v = f(m); ds[b] = np.minimum(ds[b], v) if b in ds else v
        names = list(ds); D = np.stack([ds[n] for n in names], 1); W = np.exp(-(D - D.min(1, keepdims=True)) / soft)
        W[W < 0.04] = 0; out = []
        for i in range(len(q)):
            top = np.argsort(-W[i])[:4]; t = W[i][top].sum()
            out.append({side(names[j], s[i]): W[i][j] / t for j in top if W[i][j] > 0})
        return out
    def mesh(self, lo, hi, h=0.09, tris=4000, isles=1):
        """Половина тела (x >= 0) считается, зеркалится и огранивается. Возвращает вершины и треугольники. isles: сколько самых крупных отдельных кусков оставить (парные рукава это 2)."""
        lo, hi = A(*lo), A(*hi); lo[0] = -2 * h
        ax = [np.arange(lo[i], hi[i] + h, h) for i in range(3)]
        g = np.stack(np.meshgrid(*ax, indexing='ij'), -1); d = np.concatenate([self.field(c) for c in np.array_split(g.reshape(-1, 3), 24)]).reshape(g.shape[:3])
        full = np.concatenate([d[:2:-1], d[2:]], 0)          # d[2] лежит на x = 0
        v, f, _, _ = marching_cubes(full, 0, spacing=(h, h, h)); v += A(-(d.shape[0] - 3) * h, lo[1], lo[2])
        me = bpy.data.meshes.new('b'); me.from_pydata(v.tolist(), [], f[:, ::-1].tolist()); ob = bpy.data.objects.new('b', me); bpy.context.scene.collection.objects.link(ob)
        bm = bmesh.new(); bm.from_mesh(me); parts = _islands(bm)
        for isl in parts[isles:]: bmesh.ops.delete(bm, geom=isl, context='VERTS')
        bm.to_mesh(me); bm.free(); me.calc_loop_triangles()
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tris / len(me.loop_triangles)); m.use_symmetry = True; m.symmetry_axis = 'X'; m.use_collapse_triangulate = True
        e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
        V = np.array([x.co[:] for x in e.vertices]); F = [tuple(t.vertices) for t in e.loop_triangles]
        bpy.data.objects.remove(ob); vol = sum(V[a] @ np.cross(V[b], V[c]) for a, b, c in F)
        return V, (F if vol > 0 else [(a, c, b) for a, b, c in F])

    def tidy(self, V, F, rounds=30, low=.45):
        """Расправляет складки и щепки огранки на больших гладких телах: грань, чья нормаль спорит с поверхностью, разглаживается, вершины садятся обратно на тело."""
        V, F = V.copy(), np.array(F); e = np.eye(3) * .05
        near = [set() for _ in V]
        for a, b, c in F: near[a] |= {b, c}; near[b] |= {a, c}; near[c] |= {a, b}
        grad = lambda q: np.stack([self.field(q + d) - self.field(q - d) for d in e], 1)
        for i in range(rounds):
            P = V[F]; n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); L = np.linalg.norm(n, axis=1); g = grad(P.mean(1)); g /= np.linalg.norm(g, axis=1)[:, None] + 1e-9
            long = np.max([np.linalg.norm(P[:, k] - P[:, (k + 1) % 3], axis=1) for k in range(3)], 0); bad = ((n / (L[:, None] + 1e-9) * g).sum(1) < low) | (L < long * long * .1)
            if i == 0: print('СКЛАДКИ', int(bad.sum()), 'из', len(F))
            if not bad.any(): break
            for v in set(F[bad].ravel()):
                m = np.mean([V[k] for k in near[v]], 0)
                if abs(V[v][0]) < 1e-6: m[0] = 0
                V[v] = V[v] * .4 + m * .6
            if i > rounds * .6: continue      # складка в самой впадине: на тело её вершины не сажаем, иначе она вернётся
            q = np.array(sorted(set(F[bad].ravel()))); g = grad(V[q]); V[q] -= g / (np.linalg.norm(g, axis=1)[:, None] + 1e-9) * self.field(V[q])[:, None] * .9
        print('ОСТАЛОСЬ', int(bad.sum())); return V, [tuple(f) for f in F]

def _islands(bm):
    seen, out = set(), []
    for v in bm.verts:
        if v in seen: continue
        st, isl = [v], []; seen.add(v)
        while st:
            x = st.pop(); isl.append(x)
            for e in x.link_edges:
                y = e.other_vert(x)
                if y not in seen: seen.add(y); st.append(y)
        out.append(isl)
    return sorted(out, key=len, reverse=True)

def side(name, right):
    """LegFL -> LegFR для правой стороны. Узлы без стороны не меняются. Сторона: буква L в конце или перед цифрой."""
    if not right: return name
    import re
    m = re.match(r'^(.*)L(\d*)$', name)
    return m.group(1) + 'R' + m.group(2) if m and m.group(1) else name

# ---------- модель: треугольники с цветом и весами ----------
class Model:
    def __init__(self, mid, colors, bones, gait='gallop'):
        """gait: как двигается (docs/sculpt.md). bones: имя -> (родитель, голова, хвост); у левых костей правая пара создаётся сама."""
        self.id, self.colors, self.t, self.bones, self.gait, self.lit, self.tall = mid, colors, [], {}, gait, None, None      # tall: рост, если он не по верху тела. lit: наименьший тон в точке. Бок под рукой в позе лепки запекается чёрным, а в игре рука поднята
        for n, (p, a, b) in bones.items():
            self.bones[n] = (p, A(*a), A(*b)); r = side(n, True)
            if r != n: self.bones[r] = (side(p, True) if p else p, A(-a[0], *a[1:]), A(-b[0], *b[1:]))
    # треугольник: [цвет, 3 точки (np 3x3), 3 словаря весов, группа]
    def body(self, V, F, W, color, group='body'):
        for f in F: self.t.append([color, V[list(f)], [W[i] for i in f], group])
    def paint(self, color, planes, group='body', face=None, only=None):
        """Красит часть группы внутри выпуклого тела planes = [(точка, нормаль наружу)]. Треугольники режутся точно по границе.
        face: направление взгляда, задние грани не красятся. only: перекрашивать лишь эти цвета."""
        planes = [(A(*o), unit(A(*n))) for o, n in planes]; out = []
        for t in self.t:
            if t[3] != group or (only and t[0] not in only): out.append(t); continue
            P = t[1]; n = np.cross(P[1] - P[0], P[2] - P[0])
            if face is not None and n @ A(*face) > 0: out.append(t); continue
            if any(((P - o) @ m).min() > -1e-6 for o, m in planes): out.append(t); continue
            inside = [(P, t[2])]
            for o, m in planes:
                nxt = []
                for Q, w in inside:
                    a, b = _split(Q, w, o, m)
                    out += [[t[0], q, x, group] for q, x in b]; nxt += a
                inside = nxt
            out += [[color, q, x, group] for q, x in inside]
        self.t = out
    def poly(self, color, pts, view, group='body', near=-99, far=99, only=None, both=True):
        """Рисунок: выпуклый многоугольник pts на виде. view: 'side' точки (y, z), 'front' (x, z), 'top' (x, y), 'back' (x, z)."""
        ax = {'side': (1, 2, 0, 1), 'front': (0, 2, 1, -1), 'back': (0, 2, 1, 1), 'top': (0, 1, 2, 1)}[view]
        for sgn in ((1, -1) if both else (1,)):
            q = [np.array(p, float) for p in pts]
            if view != 'side': q = [np.array((p[0] * sgn, p[1])) for p in q]
            c = sum(q) / len(q); pl = []
            for i in range(len(q)):
                a, b = q[i], q[(i + 1) % len(q)]; e = b - a; n = np.array((e[1], -e[0]))
                if n @ (a - c) < 0: n = -n
                o, m = np.zeros(3), np.zeros(3); o[ax[0]], o[ax[1]] = a; m[ax[0]], m[ax[1]] = n; pl.append((o, m))
            d = np.zeros(3); d[ax[2]] = ax[3] * (sgn if view == 'side' else 1)
            for lim, s in ((near, -1), (far, 1)):
                if abs(lim) < 90: o = np.zeros(3); o[ax[2]] = lim * (sgn if view == 'side' else 1); m = np.zeros(3); m[ax[2]] = s * (sgn if view == 'side' else 1); pl.append((o, m))
            if view == 'side': pl.append((np.zeros(3), A(-sgn, 0, 0)))
            self.paint(color, pl, group, face=-d, only=only)
    def decal(self, color, o, view, pts, group='body', depth=9, only=None, up=(0, 0, 1), both=True):
        """Рисунок с любой стороны: o точка на теле, view откуда смотрим, pts многоугольник (вправо, вверх) от o глазами смотрящего."""
        for s in ((1, -1) if both else (1,)):
            O, d = A(*o) * A(s, 1, 1), unit(A(*view)) * A(s, 1, 1); r = unit(np.cross(A(*up), d)); u = np.cross(d, r)
            q = [np.array((p[0] * s, p[1]), float) for p in pts]; c = sum(q) / len(q); pl = [(O - d * depth, -d)]
            for i in range(len(q)):
                a, b = q[i], q[(i + 1) % len(q)]; e = b - a; n = np.array((e[1], -e[0])); n = -n if n @ (a - c) < 0 else n
                pl.append((O + r * a[0] + u * a[1], r * n[0] + u * n[1]))
            self.paint(color, pl, group, face=-d, only=only)
    def under(self, color, line, box, group='body', only=None):
        """Носки и подпалины: всё ниже ломаной line [(y, z)...] внутри box (x0, x1, y0, y1), глазами сбоку."""
        for s in (1, -1):
            for (a, za), (b, zb) in zip(line, line[1:]):
                self.paint(color, [(A(0, a, 0), (0, -1, 0)), (A(0, b, 0), (0, 1, 0)), (A(0, a, za), (0, -(zb - za), b - a)), (A(s * box[0], 0, 0), (-s, 0, 0)), (A(s * box[1], 0, 0), (s, 0, 0))], group, only=only)
    # ---------- острые детали ----------
    def loft(self, rings, colors, weights, group, mirror=True):
        """Кольца точек (последнее может быть одной точкой). colors[i] цвет пояса i, weights[i] веса кольца i."""
        tr = []
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]; n = max(len(a), len(b)); c = colors[min(i, len(colors) - 1)]
            for j in range(n):
                k = (j + 1) % n
                if len(b) == 1: tr.append((c, (a[j], a[k], b[0]), (i, i, i + 1)))
                elif len(a) == 1: tr.append((c, (a[0], b[k], b[j]), (i, i + 1, i + 1)))
                else:
                    if np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-9: tr += [(c, (a[j], a[k], b[k]), (i, i, i + 1)), (c, (a[j], b[k], b[j]), (i, i + 1, i + 1))]
                    else: tr += [(c, (a[j], a[k], b[j]), (i, i, i + 1)), (c, (a[k], b[k], b[j]), (i, i + 1, i + 1))]
        for q, i, fl in ((rings[0], 0, True), (rings[-1], len(rings) - 1, False)):
            if len(q) > 2:
                m = sum(q) / len(q)
                for j in range(len(q)): a, b = q[j], q[(j + 1) % len(q)]; tr.append((colors[0 if fl else -1], (m, b, a) if fl else (m, a, b), (i, i, i)))
        vol = sum(np.dot(p[0], np.cross(p[1], p[2])) for _, p, _ in tr)
        for s in ((1, -1) if mirror else (1,)):
            for c, p, w in tr:
                q = np.array(p) * A(s, 1, 1); ws = [{side(b, s < 0): x for b, x in weights[k].items()} for k in w]
                if (vol < 0) != (s < 0): q, ws = q[[0, 2, 1]], [ws[0], ws[2], ws[1]]
                self.t.append([c, q, ws, group])
    def lock(self, path, w, t, up, colors, bone, group='lock', n=5, sides=4, prof=None, border=None, zig=0.0, mirror=True, w0=0.55, peak=0.35, bend=None):
        """Прядь меха, коготь, рог, хвост. path: 2-4 точки (кривая Безье), w полуширина, t полутолщина, up куда смотрит плоская сторона.
        border: доля длины, где цвет меняется с colors[0] на colors[1]; zig: зубцы на границе. bone: имя или [(имя, доля начала)...]."""
        P = [A(*p) for p in path]; T = np.linspace(0, 1, n + 1)
        if border is not None:
            for b in (border if hasattr(border, '__len__') else [border]): T[np.argmin(np.abs(T[1:-1] - b)) + 1] = b
        B = [0.0] if border is None else (list(border) if hasattr(border, '__len__') else [border])
        C = [_bez(P, s) for s in T]; rings, cols, ws = [], [], []; up = unit(A(*up))
        prof = prof or (lambda s: w0 + (1 - w0) * math.sin(math.pi / 2 * min(1, s / peak)) if s < peak else (math.cos(math.pi / 2 * ((s - peak) / (1 - peak)) ** 1.15)) ** 0.9)
        for i, s in enumerate(T):
            d = unit(_bez(P, min(1, s + .02)) - _bez(P, max(0, s - .02))); x = unit(np.cross(d, up)); u = np.cross(x, d)
            ws.append(_chain(bone, s))
            if i == n: rings.append([C[i]]); break
            f = prof(s); r = []
            for j in range(sides):
                a = 2 * math.pi * j / sides
                r.append(C[i] + x * w * f * math.cos(a) + u * t * f * math.sin(a) + (d * zig * (1 if j % 2 else -1) if border is not None and any(abs(s - b) < 1e-9 for b in B) else 0))
            rings.append(r)
        for s in T[:-1]: cols.append(colors[sum(1 for b in B if s >= b - 1e-9)] if border is not None else colors[0])
        self.loft(rings, cols, ws, group, mirror)
    def paw(self, bone, c, w, l, h, color, claw, toes=4, group='paws', spread=16, claw_l=.55):
        """Лапа из отдельных гранёных пальцев с когтями. c: центр пятки на полу (x, y), w ширина, l длина вперёд, h высота. Только левая, правая зеркалом."""
        x0, y0 = c
        for i in range(toes):
            t = (i / (toes - 1) - .5) * 2 if toes > 1 else 0; a = math.radians(spread * t); d = A(math.sin(a), -math.cos(a), 0); u = A(0, 0, 1); s = np.cross(d, u); L = l * (1 - .16 * abs(t)); r = w / toes * .62
            o = A(x0 + t * w * .36, y0, 0); R = []
            for f, k, z in ((0, .75, .62), (.42, 1.0, .66), (.74, 1.0, .5), (1.0, .55, .28)):
                q = o + d * L * f; hh = h * z
                R.append([q + s * r * k * a_ + u * (hh * b_) for a_, b_ in ((-1, .18), (-.72, .8), (0, 1.0), (.72, .8), (1, .18), (.6, 0), (-.6, 0))])
            self.loft(R, [color], [{bone: 1.0}] * 4, group)
            if claw: e = o + d * L * .93; self.lock([e + u * h * .34, e + d * claw_l * h * .75 + u * h * .5, e + d * claw_l * h * 1.15 - u * h * 0 + u * .01], r * .5, r * .62, tuple(s), [claw], bone, 'claws', n=3, w0=.95, peak=.15)
    def badge(self, color, polys, o, n, up=(0, 0, 1), thick=.14, bone='Head', group='mark', mirror=False):
        """Выпуклый знак: каждый выпуклый многоугольник из polys [(вправо, вверх)...] выдавливается вдоль нормали n из точки o."""
        N = unit(A(*n)); X = unit(np.cross(A(*up), N)); Y = np.cross(N, X)
        for q in polys: r = [A(*o) + X * x + Y * y for x, y in q]; self.loft([[p - N * thick * .6 for p in r], [p + N * thick * .4 for p in r]], [color], [{bone: 1.0}] * 2, group, mirror=mirror)
    def pipe(self, path, r, colors, bones, group, n=12, sides=8, border=(), zig=0.0, wave=0.0, tip=True, mirror=False, squash=1.0):
        """Труба вдоль кривой без перекрута: змея, щупальце, рог, хобот, шея. r(s) радиус, border доли смены цвета, zig зубцы на границе, wave кольца (рога), squash сплющивание вдоль второй оси. path: 2-7 точек Безье или плотная ломаная функцией path(s)."""
        at = path if callable(path) else (lambda s, P=[A(*p) for p in path]: _bez(P, s)); T = np.linspace(0, 1, n + 1); R, W, C = [], [], []; x = A(1, 0, 0)
        for b in border: T[np.argmin(np.abs(T[1:-1] - b)) + 1] = b
        for i, s in enumerate(T):
            c = at(s); d = unit(at(min(1, s + .01)) - at(max(0, s - .01))); x = x - d * (x @ d); x = unit(x if np.linalg.norm(x) > 1e-3 else np.cross(d, A(0, .3, 1))); u = np.cross(x, d); k = r(s) * (1 + wave * (1 if i % 2 else -1)); z = zig if any(abs(s - b) < 1e-9 for b in border) else 0
            R.append([c] if tip and i == n else [c + x * k * math.cos(2 * math.pi * (j + .5) / sides) + u * k * squash * math.sin(2 * math.pi * (j + .5) / sides) + d * z * (1 if j % 2 else -1) for j in range(sides)]); W.append(_chain(bones, s)); C.append(colors[sum(s >= b - 1e-9 for b in border)])
        self.loft(R, C, W, group, mirror=mirror)
    def rock(self, ring, h, at, rot, bone, group, colors=('Stone', 'Stone', 'Light'), k=1.0, top=.55, peak=(0, 0), base=.35, mirror=True):
        """Глыба, щиток, пластина брони, кристаллическая плита: контур ring [(x, y)...], скошенные бока, смещённая неровная верхняя грань. h высота, base уход в тело, rot поворот в градусах."""
        R = rotm(*rot); G = [[A(x, y, -base) for x, y in ring], [A(x * 1.04, y * 1.04, h * .45) for x, y in ring], [A(x * top + peak[0], y * top + peak[1], h * (1 + .25 * ((i % 3) - 1))) for i, (x, y) in enumerate(ring)]]
        self.loft([[(p * k) @ R.T + A(*at) for p in g] for g in G], list(colors), [{bone: 1.0} if isinstance(bone, str) else bone] * 3, group, mirror=mirror)
    def crystal(self, at, d, l, w, colors, bone, group='crystal', sides=6, neck=.72, mirror=True, spin=0.0):
        """Кристалл: призма с острой скошенной верхушкой. at основание, d направление, l длина, w радиус. colors: бока, верхушка."""
        d = unit(A(*d)); x = unit(np.cross(d, A(.3, 1, .2))); u = np.cross(d, x); o = A(*at); ring = lambda t, k: [o + d * l * (t + .05 * (j % 2)) + (x * math.cos(2 * math.pi * j / sides + spin) + u * math.sin(2 * math.pi * j / sides + spin)) * w * k for j in range(sides)]
        self.loft([ring(-.12, .8), ring(neck, 1.0), [o + d * l + x * w * .25]], list(colors), [{bone: 1.0} if isinstance(bone, str) else bone] * 3, group, mirror=mirror)
    def web(self, root, a, b, wr, wa, wb, colors, scallop=.24, sag=.5, nu=4, nv=4, bow_a=(0, 0, 0), bow_b=(0, 0, 0), group='web', mirror=True, face=(0, 1, 0)):
        """Перепонка крыла или плавника между лучами root-a и root-b. scallop вырез края дугой, sag надутость в сторону face, bow_a/bow_b выгиб лучей (как у костей пальцев), wr/wa/wb веса в трёх углах, colors от корня к краю."""
        R, a, b = A(*root), A(*a), A(*b); G = np.zeros((nu + 1, nv + 1, 3)); n0 = unit(np.cross(a - R, b - R)); n0 = n0 if n0 @ A(*face) > 0 else -n0
        mix = lambda u, v: {k: x for k, x in ((k, wr.get(k, 0) * (1 - u) + u * (wa.get(k, 0) * (1 - v) + wb.get(k, 0) * v)) for k in {**wr, **wa, **wb}) if x > .02}
        for i in range(nu + 1):
            for j in range(nv + 1): u, v = i / nu, j / nv; q = math.sin(math.pi * v); G[i, j] = R + ((a - R) * (1 - v) + (b - R) * v) * u * (1 - scallop * q * u) + n0 * sag * q * u + (A(*bow_a) * (1 - v) + A(*bow_b) * v) * 2 * u * (1 - u)
        for sx in ((1, -1) if mirror else (1,)):
            g, n1 = G * A(sx, 1, 1), n0 * A(sx, 1, 1)
            for off in (1, -1):
                for i in range(nu):
                    for j in range(nv):
                        q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                        for t in ((0, 1, 2), (0, 2, 3)):
                            if i == 0 and t == (0, 2, 3): continue
                            P = np.array([g[q[k]] + n1 * .025 * off for k in t]); w = [{side(z, sx < 0): x for z, x in mix(q[k][0] / nu, q[k][1] / nv).items()} for k in t]
                            if (np.cross(P[1] - P[0], P[2] - P[0]) @ n1) * off < 0: P, w = P[[0, 2, 1]], [w[0], w[2], w[1]]
                            self.t.append([colors[min(i, len(colors) - 1)], P, w, group + str(off)])
    def sheet(self, outline, thick, color, weights, group='sheet', mirror=True):
        """Перепонка: веер треугольников по точкам outline с толщиной вдоль нормали."""
        O = [A(*p) for p in outline]
        for s in ((1, -1) if mirror else (1,)):
            for i in range(1, len(O) - 1):
                tri = [O[0], O[i], O[i + 1]]; w = [weights[0], weights[i], weights[i + 1]]; n = unit(np.cross(tri[1] - tri[0], tri[2] - tri[0])) * thick / 2
                for sg in (1, -1):
                    q = np.array([p + n * sg for p in tri]) * A(s, 1, 1); ws = [{side(b, s < 0): x for b, x in k.items()} for k in w]
                    if (sg < 0) != (s < 0): q, ws = q[[0, 2, 1]], [ws[0], ws[2], ws[1]]
                    self.t.append([color, q, ws, group])
    def head(self, rings, color='Main', bone='Head', group='head', nose=None):
        """Голова из плоскостей. rings: [(вперёд, [(x, z)...])] от затылка к носу, точки от макушки к низу, x >= 0."""
        R = [[A(x, -f, z) for x, z in h] + [A(-x, -f, z) for x, z in reversed(h) if x > 1e-6] for f, h in rings]
        if nose: R.append([A(0, -nose[0], nose[1])])
        self.loft(R, [color], [{bone: 1.0}] * len(R), group, mirror=False)
    def place(self, groups, at, rot=(0, 0, 0), k=1.0):
        """Переносит группы, слепленные около нуля (морда в -Y), на место."""
        R = rotm(*rot)
        for t in self.t:
            if t[3] in groups: t[1] = (t[1] * k) @ R.T + A(*at)
    def fur(self, path, radii, rows, count, length, width, colors, bone, arc=(0, 180), out=.45, sweep=(0, 0, 0), group='fur', tip=None, border=None, n=4, thick=.38, flip=False, up=(0, 0, 1), bend=0.0, lenf=None, skip=None, surf=None, follow=0.0):
        """Мех ровными рядами вдоль кривой path (Безье). Пряди растут от начала пути к концу. arc: углы вокруг оси, 0 = сторона up, 180 = обратная.
        rows: доли пути для рядов; length, width: числа или функции доли; colors: цвет на ряд; tip: цвет кончика с границей border."""
        P = [A(*p) for p in path]; val = lambda v, s: v(s) if callable(v) else (v[0] + (v[1] - v[0]) * s if isinstance(v, tuple) else v)
        for i, s in enumerate(rows):
            c = _bez(P, s); d = unit(_bez(P, min(1, s + .02)) - _bez(P, max(0, s - .02))); e = unit(A(*up) - d * (A(*up) @ d)); x = unit(np.cross(d, e)); x = x if x[0] >= 0 else -x
            r = val(radii, s); L = val(length, s); w = val(width, s); cnt = count[i] if hasattr(count, '__len__') else count
            for q in range(cnt):
                full = abs(arc[0]) < 1e-6; a0, a1 = arc; st = (a1 - a0) / max(1, cnt - (0 if i % 2 else 1)) if cnt > 1 else 0
                a = math.radians(a0 + st * (q + (.5 if i % 2 else 0)));
                if a > math.radians(a1) + 1e-6 or (skip and skip(s, math.degrees(a))): continue
                o = e * math.cos(a) + x * math.sin(a); mid = abs(math.sin(a)) < 1e-3; l = L * (lenf(math.degrees(a)) if lenf else 1)
                if surf is not None:   # корень пряди сажается на поверхность тела
                    T = np.linspace(.1, r * 1.8, 60); h = surf.field(c + o * T[:, None]); j = np.argmax(h > 0) if (h > 0).any() else -1; b = c + o * (T[j] - .06)
                else: b = c + o * r * .8
                sw = A(*sweep) * l; ou = val(out, s)
                pts = [b - d * l * .12, b + o * ou * l * 1.1 + d * l * .38 + sw * .3, b + o * (ou - bend) * l + d * l + sw]
                if follow:   # прядь повторяет изгиб пути (хвост); follow: доля радиуса у кончика
                    ln = sum(np.linalg.norm(_bez(P, (k + 1) / 12) - _bez(P, k / 12)) for k in range(12)); g = lambda v: _bez(P, min(1, v)) + (d * max(0, v - 1) * ln)
                    pts = [b - d * l * .1, g(s + l * .5 / ln) + o * (r * .85 + ou * l), g(s + l / ln) + o * r * val(follow, s)]
                if mid: pts = [p * A(0, 1, 1) for p in pts]
                bb = bone(s) if callable(bone) else bone; col = colors[i % len(colors)]
                self.lock(pts, w, w * thick, tuple(o), [col, tip or col], bb, group, n=n, w0=.72, peak=.35, border=border, zig=.12 * w if border else 0, mirror=not mid)
    # ---------- выход ----------
    def _shade(self, me, order, bake):
        """Запечённый свет: угол грани хранит тон 0..1 (складки темнее, верх светлее, соседние грани чуть разные). Цвет = ramp(цвет, тон)."""
        from mathutils.bvhtree import BVHTree
        from mathutils import Vector
        nl = len(me.loops); sh = np.full(nl, .6); slot = np.array([a.value for a in me.attributes['Slot'].data])
        if bake:
            if not hasattr(self, '_bvh'):
                P = np.concatenate([t[1] for t in self.t]); self._bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); self._lo, self._hi = P[:, 2].min(), P[:, 2].max(); self._sz = np.linalg.norm(P.max(0) - P.min(0))
            rnd = np.random.default_rng(7); D = rnd.normal(size=(20, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; reach = self._sz * .09; memo = {}; jit = rnd.uniform(-1, 1, len(me.polygons))
            for f in me.polygons:
                fn = f.normal
                for l in f.loop_indices:
                    v = me.vertices[me.loops[l].vertex_index].co; key = (round(v.x, 3), round(v.y, 3), round(v.z, 3), round(fn.x, 1), round(fn.y, 1), round(fn.z, 1))
                    if key not in memo:
                        o = v + (f.center - v) * .12 + fn * .03; occ = 0
                        for d in D:
                            w = Vector((d + A(*fn) * 1.05).tolist()); h = self._bvh.ray_cast(o, w, reach)
                            if h[0] is not None: occ += 1 - h[3] / reach * .7
                        memo[key] = 1 - occ / len(D)
                    ao = memo[key]; z = (v.z - self._lo) / max(self._hi - self._lo, .01)
                    sh[l] = .6 * ao ** 1.25 + .1 * fn.z + .12 * (z - .45) + .035 * jit[f.index] + .03
                    if self.lit: sh[l] = max(sh[l], self.lit(v) + .1 * fn.z + .035 * jit[f.index])
        sh = np.clip(sh, 0, 1); a = me.attributes.new('Shade', 'FLOAT', 'CORNER'); a.data.foreach_set('value', sh)
        col = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
        for f in me.polygons:
            for l in f.loop_indices: col.data[l].color_srgb = (*(ramp(self.colors[order[slot[f.index]]], sh[l]) if bake else ramp(self.colors[order[slot[f.index]]], .6)), 1)
    def objects(self, smooth=34, glow='Glow'):
        """Два объекта Blender: тело с цветом вершин и свечение. Скелет Rig, веса в группах."""
        arm = bpy.data.armatures.new(self.id); rig = bpy.data.objects.new('Rig', arm); bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
        for n, (p, a, b) in self.bones.items(): e = arm.edit_bones.new(n); e.head, e.tail = a, b
        for n, (p, a, b) in self.bones.items():
            if p: arm.edit_bones[n].parent = arm.edit_bones[p]
        bpy.ops.object.mode_set(mode='OBJECT'); res = []
        for name, pick in [(self.id, lambda c: not c.startswith(glow))] + [(f'{self.id}_{g}', lambda c, g=g: c == g) for g in self.colors if g.startswith(glow)]:
            T = [t for t in self.t if pick(t[0])]
            if not T: continue
            key, V, W, F, C, G, S = {}, [], [], [], [], [], []
            for c, q, w, g in T:
                f = []
                for p, x in zip(q, w):
                    k = (tuple(np.round(p, 4)), g)
                    if k not in key: key[k] = len(V); V.append(p); W.append(x)
                    f.append(key[k])
                if len(set(f)) == 3: F.append(f); C.append(c); G.append(g.startswith('web')); S.append(g.startswith(('round', 'web_round')))
            me = bpy.data.meshes.new(name); me.from_pydata([v.tolist() for v in V], [], F); me.update()
            ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
            for i, w in enumerate(W):
                for b, x in w.items():
                    assert b in self.bones, b
                    (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([i], x, 'REPLACE')
            me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); ang = math.radians(smooth)
            bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); names = sorted(set(C))
            soft = bm.faces.layers.int.new('Soft')     # группа round...: круглое при малом числе граней (снег, ягоды, пламя)
            for f, c, g in zip(bm.faces, C, S): f.material_index = names.index(c); f[soft] = g
            keep = {v for f, g in zip(bm.faces, G) if g for v in f.verts}     # перепонки не упрощать: иначе при сгибе расходятся швы
            bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.004)
            bmesh.ops.dissolve_limit(bm, angle_limit=getattr(self, 'flat', .03), verts=[v for v in bm.verts if v not in keep], edges=[e for e in bm.edges if not (e.verts[0] in keep and e.verts[1] in keep)], delimit={'MATERIAL'}); bmesh.ops.triangulate(bm, faces=bm.faces)
            for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(4) < (1.15 if all(f[soft] for f in e.link_faces) else ang) and e.link_faces[0].material_index == e.link_faces[1].material_index
            sl = bm.faces.layers.int.new('Slot'); order = list(self.colors)
            for f in bm.faces: f.smooth = True; f[sl] = order.index(names[f.material_index]); f.material_index = 0
            bm.to_mesh(me); bm.free(); self._shade(me, order, name == self.id); self.tris = getattr(self, 'tris', []) + [len(me.polygons)]
            ob.parent = rig; m = ob.modifiers.new('Armature', 'ARMATURE'); m.object = rig
            mt = bpy.data.materials.new(name); mt.use_nodes = True; nt = mt.node_tree; b = nt.nodes['Principled BSDF']; a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'
            nt.links.new(a.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .7
            if name != self.id: nt.links.new(a.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .7
            me.materials.append(mt); res.append(ob)
        return rig, res

def ramp(h, v):
    """Цвет палитры с тоном v: .6 исходный, ниже темнее и насыщеннее со сдвигом оттенка к фиолетовому (жёлтый через оранжевый, голубой через синий), выше светлее и теплее. Этой же функцией красит palette.py."""
    import colorsys
    c = np.array([int(h.lstrip('#')[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    if v < .6:
        k = (.6 - v) / .6; hh, ss, vv = colorsys.rgb_to_hsv(*c); to = (.75 - hh + .5) % 1 - .5
        return np.array(colorsys.hsv_to_rgb((hh + max(-.085, min(.085, to * .5)) * k) % 1, min(1, ss * (1 + .3 * k) + .05 * k), vv * (1 - .6 * k)))
    k = (v - .6) / .4; return c * (1 - k) + (c + (A(1, .98, .93) - c) * .42) * k

def _bez(P, t):
    P = list(P)
    while len(P) > 1: P = [a * (1 - t) + b * t for a, b in zip(P, P[1:])]
    return P[0]

def _chain(bone, s):
    if isinstance(bone, str): return {bone: 1.0}
    if isinstance(bone, dict): return bone
    for i in range(len(bone) - 1, -1, -1):
        if s >= bone[i][1] or i == 0:
            if i + 1 < len(bone):
                a, b = bone[i][1], bone[i + 1][1]; k = max(0, (s - a) / (b - a)); k = k * k * (3 - 2 * k) * 0.5 if k < 1 else .5
                return {bone[i][0]: 1 - k, bone[i + 1][0]: k} if k > .02 else {bone[i][0]: 1.0}
            if i: k = min(1, (s - bone[i][1]) / max(.01, .5 * (1 - bone[i][1]))); return {bone[i][0]: .5 + .5 * k, bone[i - 1][0]: .5 - .5 * k} if k < .98 else {bone[i][0]: 1.0}
            return {bone[i][0]: 1.0}

def _split(Q, w, o, m):
    d = (Q - o) @ m; inn, out = [], []
    if d.max() <= 1e-7: return [(Q, w)], []
    if d.min() >= -1e-7: return [], [(Q, w)]
    I, O = [], []
    for i in range(3):
        j = (i + 1) % 3; (I if d[i] <= 0 else O).append((Q[i], w[i]))
        if (d[i] < 0) != (d[j] < 0) and abs(d[i]) > 1e-9 and abs(d[j]) > 1e-9:
            k = d[i] / (d[i] - d[j]); p = Q[i] + (Q[j] - Q[i]) * k; x = {}
            for b in set(w[i]) | set(w[j]): x[b] = w[i].get(b, 0) * (1 - k) + w[j].get(b, 0) * k
            I.append((p, x)); O.append((p, x))
    fan = lambda R: [(np.array([R[0][0], R[i][0], R[i + 1][0]]), [R[0][1], R[i][1], R[i + 1][1]]) for i in range(1, len(R) - 1)]
    return fan(I), fan(O)

def render(path, az=35, el=16, size=(1000, 800), objs=None, lens=60, pad=1.06, bg=(.42, .57, .8), near=None):
    from mathutils import Vector
    sc = bpy.context.scene
    for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]: bpy.data.objects.remove(o)
    dg = bpy.context.evaluated_depsgraph_get(); pts = []
    for o in (objs or [o for o in bpy.data.objects if o.type == 'MESH' and o.name != 'fl']): e = o.evaluated_get(dg); pts += [o.matrix_world @ v.co for v in e.data.vertices]
    P = np.array([p[:] for p in pts])
    if near: P = P[np.linalg.norm(P - A(*near[0]), axis=1) < near[1]]     # крупный план
    c = (P.min(0) + P.max(0)) / 2; a, b = math.radians(az), math.radians(el)
    d = A(math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)); r = unit(np.cross(A(0, 0, 1), d)); u = np.cross(d, r); q = P - c
    fx, fy = 18 / lens, 18 / lens * size[1] / size[0]; dist = max((np.abs(q @ r) / fx + q @ d).max(), (np.abs(q @ u) / fy + q @ d).max()) * pad
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); cam.data.lens = lens; cam.data.clip_end = 9999; cam.location = c + d * dist
    cam.rotation_euler = Vector(-d).to_track_quat('-Z', 'Y').to_euler(); sc.camera = cam
    for rot, en, cl in (((.75, 0.1, a + .7), 3.6, (1, .97, .9)), ((1.2, 0, a - 1.4), 1.0, (.7, .82, 1))):
        l = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); l.data.energy = en; l.data.color = cl; l.data.angle = .02; l.rotation_euler = rot; sc.collection.objects.link(l)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; n = w.node_tree.nodes['Background']; n.inputs[0].default_value = (*bg, 1); n.inputs[1].default_value = .75
    fl = bpy.data.meshes.new('fl'); R_ = np.abs(P[:, :2] - c[:2]).max() * 1.05; fl.from_pydata([(c[0] + R_ * math.cos(i * math.pi / 32), c[1] + R_ * math.sin(i * math.pi / 32), P[:, 2].min()) for i in range(64)], [], [list(range(64))]); fo = bpy.data.objects.new('fl', fl); sc.collection.objects.link(fo); fm = bpy.data.materials.new('fl'); fm.use_nodes = True; fm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.3, .4, .56, 1); fm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1; fl.materials.append(fm)
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 10; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.cycles.use_adaptive_sampling = False; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.filepath = str(path); bpy.ops.render.render(write_still=True); bpy.data.objects.remove(fo)

def bend(m):
    """Проверка весов: зверь в позе бега, хвосты и крылья согнуты. Вид 7."""
    from mathutils import Matrix
    rig = bpy.data.objects['Rig']
    for pb in rig.pose.bones:
        n = pb.name; r = [0, 0, 0]; num = int(n[-1]) if n[-1].isdigit() else 1; sd = -1 if n.rstrip('0123456789').endswith('R') else 1
        if n.startswith('LegF') or n.startswith('LegM'): r[0] = (35, -45, -20)[min(num, 3) - 1] if sd > 0 else (-35, -5, 20)[min(num, 3) - 1]
        elif n.startswith('Leg'): r[0] = (-35, 10, -20)[min(num, 3) - 1] if sd > 0 else (35, -50, 40)[min(num, 3) - 1]
        elif n.startswith('Neck'): r = [12, 0, 18]
        elif n.startswith('Head'): r = [-6, 0, 22]
        elif n.startswith('Jaw'): r[0] = -28
        elif n.startswith('Tail'): r = [14, 0, 14]
        elif n.startswith('Wing'): r[1] = -22 * sd
        elif n.startswith('Arm'): r[0] = 40
        q = rotm(-r[0], r[1], r[2]); B = np.array(pb.bone.matrix_local.to_3x3()); pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = Matrix((B.T @ q @ B).tolist()).to_quaternion()
    bpy.context.view_layer.update()

def shots(m, views=((38, 14), (90, 6), (4, 8), (150, 28)), size=(900, 720), face=None):
    """Собирает модель и лист из видов: OUT/<id>.jpg. Номера видов можно передать аргументом: `python3 wolf.py 02`."""
    import os, sys, time
    from PIL import Image
    out = os.environ.get('OUT', 'out/sculpt'); os.makedirs(out, exist_ok=True); m.objects(); pick = sys.argv[1] if len(sys.argv) > 1 else '0123'
    P = np.concatenate([t[1] for t in m.t]); print('TRIS', m.id, m.tris, 'SIZE', (P.max(0) - P.min(0)).round(2), 'FLOOR', P[:, 2].min().round(2), 'BONES', len(m.bones))
    sh = Image.new('RGB', (size[0] * min(2, len(pick)), size[1] * ((len(pick) + 1) // 2)))
    for i, k in enumerate(pick):
        if k == '7': bend(m)
        f = f'{out}/{m.id}_{k}.png'; render(f, *(views[int(k)] if int(k) < 4 else ((38, 10), (0, 8), (90, 4), (55, 12))[int(k) - 4]), size, near=face if k in '456' else None); sh.paste(Image.open(f).convert('RGB'), (i % 2 * size[0], i // 2 * size[1]))
    sh.save(f'{out}/{m.id}.jpg', quality=90)

def fan(P, a, b, n, f):
    """n раз вызывает f(i, t) с t от a до b."""
    for i in range(n): f(i, a + (b - a) * (i / (n - 1) if n > 1 else .5))
