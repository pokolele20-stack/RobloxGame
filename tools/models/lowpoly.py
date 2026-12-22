"""Гранёный low-poly для 3D Builds: формы задаются кольцами точек, грани плоские и лежат там, где их поставили.
Пишет .part (Partdown), рецепт .json и раскраску .paint.json для build.py. Единицы: studs, Z вверх, зверь смотрит в -Y."""
import json, math, os

def V(*a): return tuple(float(x) for x in a)
def add(a, b, k=1): return tuple(x + k * y for x, y in zip(a, b))
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def dot(a, b): return sum(x*y for x, y in zip(a, b))
def norm(a):
    l = math.sqrt(dot(a, a)) or 1; return tuple(x / l for x in a)

def sym(y, *half):
    """Кольцо поперёк Y, симметричное по x. half: точки (x, z) или (x, z, dy) сверху вниз при x >= 0."""
    h = [(p[0], y + (p[2] if len(p) > 2 else 0), p[1]) for p in half]
    return h + [(-x, a, b) for x, a, b in reversed(h) if x > 1e-6]

def symz(z, *half):
    """То же поперёк Z. half: (x, y) или (x, y, dz) от спины (+y) к груди (-y)."""
    h = [(p[0], p[1], z + (p[2] if len(p) > 2 else 0)) for p in half]
    return h + [(-x, a, b) for x, a, b in reversed(h) if x > 1e-6]

def ngon(c, u, v, ru, rv, n=6, turn=0.0, zig=0.0, w=None):
    """Кольцо из n точек вокруг c в плоскости u, v. zig сдвигает точки через одну вдоль w."""
    r = []
    for i in range(n):
        a = math.radians(turn) + 2 * math.pi * i / n
        p = add(add(c, u, ru * math.cos(a)), v, rv * math.sin(a))
        if zig: p = add(p, w or cross(u, v), zig * (1 if i % 2 else -1))
        r.append(p)
    return r

def along(path, radii, n=6, turn=0.0, up=(0, 0, 1), zig=None):
    """Кольца вдоль ломаной path. radii: (в сторону, вверх) для каждой точки."""
    rs = []; s = None
    for i, p in enumerate(path):
        t = norm(sub(path[min(i + 1, len(path) - 1)], path[max(i - 1, 0)]))
        s = norm(cross(t, up)) if s is None else norm(add(s, t, -dot(s, t))); u = cross(s, t)
        r = radii[i]; r = r if isinstance(r, tuple) else (r, r)
        rs.append(ngon(p, s, u, r[0], r[1], n, turn, (zig or {}).get(i, 0), t))
    return rs

def tube(rings, slot='Main', paint=None, tip0=None, tip1=None):
    """Замкнутое тело через кольца. paint(i, j, центр, нормаль) -> слот или None. tip0/tip1: острие вместо плоской крышки."""
    C = [tuple(sum(p[k] for p in r) / len(r) for k in range(3)) for r in rings]
    if tip0 is not None: rings, C = [tip0] + rings, [tip0] + C
    if tip1 is not None: rings, C = rings + [tip1], C + [tip1]
    T = []
    def put(i, j, *q):
        m = tuple(sum(p[k] for p in q) / 3 for k in range(3)); n = norm(cross(sub(q[1], q[0]), sub(q[2], q[0])))
        T.append([i, j, q, m, n])
    single = lambda r: isinstance(r, tuple)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        if single(a): [put(i, j, a, b[j], b[(j + 1) % len(b)]) for j in range(len(b))]; continue
        if single(b): [put(i, j, a[j], b, a[(j + 1) % len(a)]) for j in range(len(a))]; continue
        N = len(a)
        for j in range(N):
            k = (j + 1) % N; p, q, r, s = a[j], a[k], b[k], b[j]     # p-r или q-s: берём диагональ, которая лежит снаружи
            ax = tuple((x + y) / 2 for x, y in zip(C[i], C[i + 1]))
            d1 = sum((x + y - 2 * c) ** 2 for x, y, c in zip(p, r, ax)); d2 = sum((x + y - 2 * c) ** 2 for x, y, c in zip(q, s, ax))
            if abs(d1 - d2) < 1e-6 and j >= N / 2: d1, d2 = 0, 1
            if d1 >= d2: put(i, j, p, s, r); put(i, j, p, r, q)
            else: put(i, j, p, s, q); put(i, j, q, s, r)
    if not single(rings[0]): r = rings[0]; fan(r, C[0], lambda *q: put(-1, 0, *q), False, paint)
    if not single(rings[-1]): r = rings[-1]; fan(r, C[-1], lambda *q: put(len(rings) - 1, 0, *q), True, paint)
    vol = sum(dot(q[0], cross(q[1], q[2])) for _, _, q, _, _ in T)
    res = []
    for i, j, q, m, n in T:
        if vol < 0: q = (q[0], q[2], q[1]); n = tuple(-x for x in n)
        res.append(((paint and paint(i, j, m, n)) or slot, q))
    return res

def fan(r, c, put, flip, centre=None):
    flat = len(r) == 3
    n = norm(cross(sub(r[1], r[0]), sub(r[2], r[0])))
    planar = all(abs(dot(sub(p, r[0]), n)) < 1e-4 for p in r)
    convex = all(dot(cross(sub(r[i], r[0]), sub(r[i + 1], r[0])), n) > -1e-6 for i in range(1, len(r) - 1))
    if flat or (planar and convex and not centre):
        for i in range(1, len(r) - 1): put(*((r[0], r[i], r[i + 1]) if not flip else (r[0], r[i + 1], r[i])))
    else:
        for i in range(len(r)): a, b = r[i], r[(i + 1) % len(r)]; put(*((c, a, b) if not flip else (c, b, a)))

def disc(c, n, rx, ry, depth, k=8, slot='Eye', up=(0, 0, 1), turn=None, bevel=0.72, lift=0.0, tilt=0.0, pts=None):
    """Плоская гранёная линза на поверхности: глаз, пятно, пуговица. pts: свой контур (u, v) вместо многоугольника."""
    n = norm(n); u = norm(cross(up, n)); v = cross(n, u)
    ca, sa = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    u, v = add(tuple(x * ca for x in u), v, sa), add(tuple(x * ca for x in v), u, -sa)
    if pts is None:
        t = 180 / k if turn is None else turn
        pts = [(rx * math.cos(math.radians(t + 360 * i / k)), ry * math.sin(math.radians(t + 360 * i / k))) for i in range(k)]
    else: pts = [(a * rx, b * ry) for a, b in pts]
    at = lambda s, h: [add(add(add(c, u, a * s), v, b * s), n, h) for a, b in pts]
    return tube([at(1, -depth), at(1, lift), at(bevel, lift + depth * 0.5)], slot)

def mirror(solid): return [(s, tuple((-x, y, z) for x, y, z in (q[0], q[2], q[1]))) for s, q in solid]
def move(solid, d): return [(s, tuple(add(p, d) for p in q)) for s, q in solid]
def paint(solid, f): return [(f(tuple(sum(p[k] for p in q) / 3 for k in range(3)), s) or s, q) for s, q in solid]

def hit(solids, o, d):
    """Луч: ближайшая точка поверхности и нормаль. Чтобы сажать глаза и пятна точно на грань."""
    best = None
    for sol in solids:
        for _, (a, b, c) in sol:
            e1, e2 = sub(b, a), sub(c, a); h = cross(d, e2); det = dot(e1, h)
            if abs(det) < 1e-9: continue
            s = sub(o, a); u = dot(s, h) / det; q = cross(s, e1); w = dot(d, q) / det; t = dot(e2, q) / det
            if u < -1e-6 or w < -1e-6 or u + w > 1 + 1e-6 or t < 0: continue
            if best is None or t < best[0]:
                n = norm(cross(e1, e2)); best = (t, add(o, d, t), n if dot(n, d) < 0 else tuple(-x for x in n))
    assert best, ('луч мимо', o, d)
    return best[1], best[2]

class Model:
    def __init__(self, mid, slots, title=None):
        self.id, self.slots, self.title, self.nodes, self.scale, self.markers = mid, slots, title or mid, {}, 1.0, {}
    def node(self, name, pivot, parent=None):
        self.nodes[name] = {'pivot': pivot, 'parent': parent, 'solids': []}; return self
    def add(self, node, *solids):
        for s in solids: self.nodes[node]['solids'].append(s)
        return self
    def pair(self, name, pivot, parent, *solids):
        """Парный узел: solids описаны для левой стороны зверя (x > 0), правая получается зеркалом."""
        self.node(name + 'L', pivot, parent).add(name + 'L', *solids)
        self.node(name + 'R', (-pivot[0], pivot[1], pivot[2]), parent).add(name + 'R', *map(mirror, solids)); return self
    def leg(self, end, pivot, *solids):
        self.node('Leg' + end + 'L', pivot, 'Body').add('Leg' + end + 'L', *solids)
        self.node('Leg' + end + 'R', (-pivot[0], pivot[1], pivot[2]), 'Body').add('Leg' + end + 'R', *map(mirror, solids)); return self
    def both(self, node, *solids):
        for s in solids: self.add(node, s, mirror(s))
        return self
    def resize(self, k, *nodes, about=None):
        """Увеличить узлы (и всё, что на них висит) вокруг точки поворота первого."""
        c = about or self.nodes[nodes[0]]['pivot']; k = k if isinstance(k, tuple) else (k, k, k)
        f = lambda p: tuple(b + (a - b) * q for a, b, q in zip(p, c, k))
        todo = [n for n in self.nodes if self._under(n, nodes)]
        for n in todo:
            nd = self.nodes[n]; nd['solids'] = [[(s, tuple(map(f, q))) for s, q in sol] for sol in nd['solids']]; nd['pivot'] = f(nd['pivot'])
        return self
    def _under(self, n, tops):
        while n:
            if n in tops: return True
            n = self.nodes[n]['parent']
        return False
    def shift(self, d, *nodes):
        for n in self.nodes:
            if self._under(n, nodes): nd = self.nodes[n]; nd['solids'] = [move(x, d) for x in nd['solids']]; nd['pivot'] = add(nd['pivot'], d)
        return self
    def solids(self, *nodes): return [s for n in nodes for s in self.nodes[n]['solids']]
    def face(self, node, x, z, y=-50): return hit(self.solids(node), (x + 1.3e-4, y, z + 1.7e-4), (0, 1, 0))
    def save(self, folder):
        os.makedirs(folder, exist_ok=True); k = self.scale; rec = {'slots': {}, 'nodes': {}}; used = set()
        for n, nd in self.nodes.items():
            f = f'{self.id}_{n.lower()}'; L = ['partdown 2', f'part "{self.title}: {n}" {{', '  // Гранёная модель: каждая грань задана тремя точками. 10 мм = 1 stud, морда смотрит в -Y.', '  material "PLA"', '  made by mold']
            P = []; colors = []; main = {}
            for s in nd['solids']:
                for sl, _ in s: main[sl] = main.get(sl, 0) + 1
            main = 'Main' if 'Main' in main else max(main, key=main.get); L.append(f'  color "{self.slots[main]}"')
            g = lambda p: '[' + ', '.join('%g' % round(c * k * 10, 2) for c in p) + ']'
            for i, s in enumerate(nd['solids']):
                nm = f's{i}'; rows = [f'[[{g(a)}, {g(b)}], [{g(c)}, {g(c)}]]' for _, (a, b, c) in s]
                L += [f'  {nm} = sew([', '    ' + ',\n    '.join(rows), '  ])']; by = {}
                for j, (sl, q) in enumerate(s): by.setdefault(sl, []).append(j); used.add(sl); P.append([sl, [[round(c * k, 4) for c in p] for p in q]])
                for sl, js in by.items():
                    if sl != main: colors += [f'  color {nm} "{self.slots[sl]}"'] if len(by) == 1 else [f'  color {nm}.side(patch[{j}]) "{self.slots[sl]}"' for j in js]
            pv = nd['pivot']; L += colors + [f'  frame pivot = place(origin: {g(pv)}, z: [0, 0, 1])', '  frame seat = place(origin: [0, 0, 0], z: [0, 0, 1])', '}', '']
            wr(f'{folder}/{f}.part.txt', '\n'.join(L)); wr(f'{folder}/{f}.paint.json', json.dumps(P))
            rec['nodes'][n] = {**({'parent': nd['parent']} if nd['parent'] else {}), 'pivot': [round(c * k, 3) for c in pv], 'pieces': [{'part': f + '.part', 'slot': main, 'paint': f + '.paint.json'}]}
        rec['slots'] = {s: c for s, c in self.slots.items() if s in used}
        if self.markers: rec['markers'] = {m: [c * k for c in p] for m, p in self.markers.items()}
        wr(f'{folder}/{self.id}.json', json.dumps(rec, ensure_ascii=False, indent=1))
        print(self.id, 'граней', sum(len(s) for nd in self.nodes.values() for s in nd['solids']))

def wr(p, s):
    if not os.path.exists(p) or open(p).read() != s: open(p, 'w').write(s)
