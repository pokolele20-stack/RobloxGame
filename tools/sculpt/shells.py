"""Режет каждое яйцо из kit_eggs.py на куски скорлупы для сцены вылупления (src/client/HatchEgg.luau). Нужен shapely (pip install shapely).
Запуск: python3 -I tools/sculpt/shells.py [egg_snow egg_lucky_snow ...]   без имён все девять и восемь счастливых. После правки kit_eggs.py или kit_lucky.py запустить снова.
Счастливое яйцо режется по тем же сотам, что обычное своего мира; ноги и хвост (узлы LegL, LegR, Tail) цельные, сидят как в гнезде: позу печатает tools/test/luckywalk.luau rest.
Пишет: out/models/kit_shell_<имя>.fbx и .skin.json, assets/models/kit_shell_<имя>.json (дальше upload.py и embed.py, как у наборов) и src/client/Shells.luau.

Как режется. Лучи из середины яйца делят его на соты, края сот ломаные: это линии излома. Скорлупа и всё, что её обтягивает (снег, глазурь, пояс), режется точно по ним,
а чешуя, клочья меха, плиты и украшения остаются целыми и едут с тем куском, на котором сидят: поэтому край пробоины идёт по граням самой скорлупы.
У каждого куска есть толщина: излом по кромке и тёмная изнанка. Узлы модели: F<номер> кусок, Cap макушка, Ring кольцо космического яйца, Core нутро (видно только изнутри),
V<вариант>L<степень> трещины: Dark сама щель, Hot свет у пробоины, Far свет дальше. Трещина вырезана из граней яйца, поэтому лежит на них и в воздухе не висит.
Степеней шесть: 1 пробный удар, 2 первый кусок, 3 дыра шире, 4 вторая дыра (её пробивает зверь изнутри), 5 дыры слились, 6 трещины по всему яйцу. Вариантов три: какие куски падают и откуда смотрит яйцо."""
import sys, pathlib, math, json, heapq, runpy, re; root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/sculpt'))
import numpy as np, lib, bpy, shapely
from shapely.geometry import Polygon, Point
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.spatial import SphericalVoronoi
from split import pieces
argv = sys.argv[1:]; got = {}
lib.kit_export = lambda K: got.update(kit=K); sys.argv = ['kit_eggs.py']; G = runpy.run_path(str(root / 'tools/sculpt/kit_eggs.py')); K, EGG, raw = got['kit'], G['EGG'], G['make']
import kit_lucky as L
sys.argv = ['export.py']; X = runpy.run_path(str(root / 'tools/sculpt/export.py')); corners = X['corners']
A, unit = lib.A, lib.unit; C = EGG.C; out = root / 'out/models'
FULL = {n: p['size'] for n, p in json.loads((root / 'assets/models/kit_eggs.json').read_text())['props'].items()}

# face: где лицо яйца (угол, высота, радиус): его берегут до последнего. cut: излом снаружи и глубже, изнанка (цвет, тон). cap: выше этой высоты всё едет макушкой. whole: группы лепки, что не режутся и едут с макушкой.
EGGS = {
    'egg_snow': dict(face=(14, 3.2, .9), cut=(('Pale', .8), ('Ice', .55), ('Ice2', .3)), cap=4.35, top=('swirl',), seed=3),
    'egg_pine': dict(tight=True, face=(14, 2.9, .5), cut=(('Straw', .62), ('Wood', .5), ('Bark', .3)), cap=4.45, top=(), seed=4),
    'egg_crystal': dict(face=(16, 2.75, 1.25), cut=(('Lilac', .75), ('Pink', .5), ('Vio2', .3)), cap=4.35, top=(), seed=7, whole=('rim',)),
    'egg_desert': dict(face=(14, 2.5, 1.0), cut=(('Straw', .7), ('Gold2', .5), ('Bark', .35)), cap=4.3, top=('horn',), seed=5),
    'egg_candy': dict(face=(9, 2.3, .8), cut=(('Cream', .75), ('Gold2', .6), ('Red', .22)), cap=4.4, top=('stem',), seed=6, first=(((31, 2.4), (12, 3.75)), ((0, 2.6), (-25, 3.45)), ((0, 2.6), (31, 2.4)))),
    'egg_lava': dict(face=(12, 2.8, .4), cut=(('Obs2', .7), ('Red', .55), ('Obs', .3)), cap=4.3, top=('flame', 'horn'), seed=8),
    'egg_shroom': dict(face=(14, 1.9, .6), cut=(('Cream', .7), ('Lilac', .5), ('Teal2', .25)), cap=3.75, top=('cap', 'gill'), seed=9),
    'egg_space': dict(face=(12, 3.1, 1.2), cut=(('Lilac', .7), ('GlowPink', .45), ('Night', .3)), cap=4.4, top=(), seed=10),
    'egg_yeti': dict(face=(0, 3.05, 1.25), cut=(('Snow', .62), ('Ice', .5), ('Ice2', .25)), cap=4.45, top=('horn',), seed=11),
    'egg_radiant': dict(face=(0, 3.2, 1.0), cut=(('Snow', .8), ('Pink', .55), ('Vio2', .3)), cap=4.3, top=('veil',), seed=12),
}
base_ = lambda name: name.replace('lucky_', '')
ALL = [*EGGS, *(n for n, _, _ in L.K.list)]; SIT = json.loads((root / 'tools/sculpt/lucky_sit.json').read_text())
def lucky(name, m):
    """Счастливое яйцо сидит: корпус на полу до чистки граней, как обычный, и отдельно его ноги и хвост в позе покоя."""
    f, nodes = next((f, n) for q, f, n in L.K.list if q == name); l = L.K.make(name, f, nodes); m.t = l.egg; ax = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float); out_ = {}
    for t in l.t:
        n = next(iter(t[2][0]))
        if n in ('Body', 'Cap'): continue
        q = SIT[name[10:]][n]; P = (t[1] - l.bones[n][1]) @ (ax.T @ np.array(q[3:]).reshape(3, 3) @ ax).T + ax.T @ np.array(q[:3]); out_.setdefault(n.replace('Foot', 'Leg'), []).append([t[0], P, t[2], t[3]])
    return out_
INNER, CORE = .86, .8 # изнанка и нутро в долях радиуса

def rad(d):
    """Расстояние от середины до голой скорлупы вдоль направления d."""
    h = EGG.up if d[2] > 0 else EGG.lo; return 1 / math.sqrt((d[0] ** 2 + d[1] ** 2) / EGG.r ** 2 + (d[2] / h) ** 2)
dirof = lambda a, z: unit(EGG.at(a, z) - C)
def frame(c):
    x = unit(np.cross(A(0, 0, 1) if abs(c[2]) < .95 else A(0, -1, 0), c)); return x, np.cross(c, x), c

# ---------- соты ----------
def cells(cfg):
    """Семена на скорлупе: спереди чаще, сзади реже; края сот ломаются дважды. Возвращает соты: имя -> список многоугольников направлений, и рёбра между ними."""
    rnd = np.random.default_rng(cfg['seed']); f = cfg['face']; S = []; N = 1500; i = np.arange(N) + .5; ph = np.arccos(1 - 2 * i / N); th = math.pi * (1 + 5 ** .5) * i
    P = [C + d * rad(d) for d in np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)]; rnd.shuffle(P); ang = lambda p: abs((math.degrees(math.atan2(p[0], -p[1])) - f[0] + 180) % 360 - 180)
    far = lambda p: (1.22 if ang(p) < 62 else 1.5 if ang(p) < 100 else 1.95) * (1.25 if p[2] < 1.0 else 1)
    for k in np.linspace(1, .8, 5):
        for p in P:
            if all(np.linalg.norm(p - q) > min(far(p), far(q)) * k for q in S): S.append(p)
    D = np.array([unit(p - C) for p in S]); sv = SphericalVoronoi(D); sv.sort_vertices_of_regions(); V = sv.vertices; edge = {}
    def broken(a, b):
        key = (min(a, b), max(a, b))
        if key not in edge:
            r = np.random.default_rng(key[0] * 1009 + key[1]); L = [V[key[0]], V[key[1]]]
            for amp in (.2, .13):
                n = [L[0]]
                for p, q in zip(L, L[1:]):
                    t = r.uniform(.36, .64); s = np.cross(p, q); l = np.linalg.norm(q - p); s = unit(s)
                    if l > .09: n.append(unit(p + (q - p) * t + s * l * amp * r.choice((-1, 1)) * r.uniform(.45, 1)))
                    n.append(q)
                L = n
            edge[key] = L
        return edge[key] if a < b else edge[key][::-1]
    ring, near = [], {}
    for c, reg in enumerate(sv.regions):
        q = []
        for a, b in zip(reg, reg[1:] + reg[:1]): q += broken(a, b)[:-1]; near.setdefault((min(a, b), max(a, b)), []).append(c)
        q = np.array(q); ring.append(q if np.cross(q[0] - D[c], q[1] - D[c]) @ D[c] > 0 else q[::-1])
    # какая сота в каком куске
    zf = lambda p: p[2] - .12 * math.sin(3 * math.atan2(p[0], p[1])); home = {}
    fd = EGG.at(f[0], f[1]); n = 0
    for c, p in enumerate(S):
        if zf(p) > cfg['cap']: home[c] = 'Cap'
        elif cfg.get('whole') and np.linalg.norm(p - fd) < f[2]: home[c] = 'Face'
        else: n += 1; home[c] = f'F{n}'
    return S, D, V, ring, edge, near, home

def flat(P, F):
    """Точки (направления) в плоскость перед взглядом F."""
    q = P @ np.stack(F, 1); return q[:, :2] / q[:, 2:3]

def halve(T, n, off):
    """Часть треугольника, где n·x > off."""
    d = T @ n - off; q = []
    for i in range(len(T)):
        j = (i + 1) % len(T)
        if d[i] > 0: q.append(T[i])
        if (d[i] > 0) != (d[j] > 0): q.append(T[i] + (T[j] - T[i]) * d[i] / (d[i] - d[j]))
    return np.array(q)

def tris(g):
    for q in getattr(g, 'geoms', [g]):
        if q.geom_type != 'Polygon' or q.area < 1e-7: continue
        for t in shapely.constrained_delaunay_triangles(q).geoms: yield np.array(t.exterior.coords)[:3]

class Cone:
    """Кусок как конус из середины: многоугольник в плоскости перед ним."""
    def __init__(self, rings):
        self.c = unit(sum(r.mean(0) for r in rings)); self.F = frame(self.c); self.g = shapely.unary_union([shapely.make_valid(Polygon(flat(r, self.F))).buffer(1e-6) for r in rings])
        if self.g.geom_type != 'Polygon': self.g = max(self.g.geoms, key=lambda q: q.area)
        self.g = Polygon(self.g.exterior); self.fat = self.g.buffer(.004, join_style='mitre'); shapely.prepare(self.g); self.low = .12     # соседи заходят друг на друга на волос: у целого яйца швов не видно
        self.cos = min((r @ self.c).min() for r in rings) - .03
    def has(self, d): return d @ self.c > self.low and self.g.contains(Point(flat(d[None], self.F)[0]))
    def clip(self, T):
        """Куски треугольника T внутри конуса, в его же плоскости."""
        R = T - C
        if max(unit(p) @ self.c for p in (*R, R.mean(0))) < self.cos - .35: return []
        q = halve(R, self.c, self.low)
        if len(q) < 3: return []
        p = Polygon(flat(q, self.F)); n = np.cross(T[1] - T[0], T[2] - T[0]); n = unit(n); h = n @ R[0]
        if not p.is_valid or p.area < 1e-8 or not p.intersects(self.g): return []
        res = []
        for t in tris(p.intersection(self.fat)):
            w = np.array([self.F[0] * x + self.F[1] * y + self.c for x, y in t]); w = w * (h / (w @ n))[:, None] + C
            res.append(w if np.cross(w[1] - w[0], w[2] - w[0]) @ n > 0 else w[::-1])
        return res

def tree(T): P = np.concatenate(T); return BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)])

# ---------- яйцо ----------
def build(name, f, nodes):
    cfg = EGGS[base_(name)]; m = raw(name, f, nodes); extra = lucky(name, m) if name != base_(name) else {}
    for t in m.t: t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    m.t = [t for t in m.t if np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) > 1e-7]
    S, D, V, ring, edge, near, home = cells(cfg); names = sorted(set(home.values()), key=lambda n: (n[0] != 'F', int(n[1:]) if n[1:].isdigit() else 0)); cone = {n: Cone([ring[c] for c in home if home[c] == n]) for n in names}
    own = lambda p: next((n for n in names if cone[n].has(unit(p - C))), None) or home[int(np.argmax(D @ unit(p - C)))]
    parts = {n: [] for n in names}; skin, whole = [], []     # skin: (кусок, треугольник) того, что обтягивает яйцо; по нему идут трещины и толщина излома
    for p in pieces(m):
        T = [m.t[i] for i in p.ids]; g = p.g; dirs = np.array([unit(q - C) for q in p.V]); mid = unit(dirs.mean(0)); wide = math.degrees(math.acos(max(-1, min(1, (dirs @ mid).min())))); high = max(np.linalg.norm(q - C) - rad(unit(q - C)) for q in p.V)
        if g == 'ring': parts.setdefault('Ring', []).extend(T); continue
        if g in cfg['top']: parts['Cap'] += T; continue
        if g in cfg.get('whole', ()): parts['Face'] += T; continue
        if wide > 34 and g not in ('bow',):
            for t in T:
                n = np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]); r = t[1].mean(0) - C; edgeon = abs(unit(n) @ unit(r)) < .1
                whole.append((None, t[1]))
                if edgeon: o = own(t[1].mean(0)); parts[o].append(t); continue
                for q in names:
                    for w in cone[q].clip(t[1]): u = [t[0], w, t[2], t[3]]; parts[q].append(u); skin.append((q, w))
        else:
            o = own(p.P.mean(0)) if g != 'mark' or p.V[:, 2].mean() < cfg['cap'] + .3 else 'Cap'; parts[o] += T
            if high < .85: skin += [(o, t[1]) for t in T]; whole += [(o, t[1]) for t in T]
    # толщина: излом по кромке и изнанка
    base = tree([w for _, w in skin]); full = tree([t[1] for q in parts.values() for t in q]); wall = {n: [] for n in names}
    def outer(d):
        r = rad(d); h = base.ray_cast(C + d * (r + .9), -d, 1.6); return max(r - .05, r + .9 - h[3]) if h[0] is not None else r
    memo = {}; ro = lambda d: memo.setdefault(tuple(d.round(5)), min(outer(d), rad(d) + .5))
    (c0, s0), (c1, s1), (c2, s2) = cfg['cut']
    for n in names:
        E = np.array(cone[n].g.exterior.coords)[:-1]; E = E if Polygon(E).exterior.is_ccw else E[::-1]; B = [unit(cone[n].F[0] * x + cone[n].F[1] * y + cone[n].c) for x, y in E]; B2 = []
        for a, b in zip(B, B[1:] + B[:1]): B2 += [a] + ([unit(a + b)] if np.linalg.norm(a - b) > .2 else [])
        for a, b in zip(B2, B2[1:] + B2[:1]):
            if np.linalg.norm(a - b) < 1e-4: continue
            R = [(ro(a), ro(b)), None, (rad(a) * INNER, rad(b) * INNER)]; R[1] = tuple(o * .62 + i * .38 for o, i in zip(R[0], R[2]))
            for k, (col, s) in enumerate(((c0, s0), (c1, s1))):
                q = [C + a * R[k][0], C + b * R[k][1], C + b * R[k + 1][1], C + a * R[k + 1][0]]
                for t in ((0, 2, 1), (0, 3, 2)): wall[n].append((col, np.array([q[i] for i in t]), s))
        for c in home:
            if home[c] == n:
                q = ring[c]; o = C + D[c] * rad(D[c]) * INNER
                for a, b in zip(q, np.roll(q, -1, 0)): wall[n].append((c2, np.array([o, C + b * rad(b) * INNER, C + a * rad(a) * INNER]), s2))
    # нутро: вывернутая гранёная чаша
    core = []; rnd = np.random.default_rng(5); i = np.arange(46) + .5; ph = np.arccos(1 - 2 * i / 46); th = math.pi * (1 + 5 ** .5) * i; Q = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1); Q = np.array([C + d * rad(d) * CORE * rnd.uniform(.9, 1) for d in Q])
    from scipy.spatial import ConvexHull
    for s in ConvexHull(Q).simplices: q = Q[s]; core.append(q if np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - C) < 0 else q[::-1])
    return dict(m=m, cfg=cfg, S=S, D=D, V=V, ring=ring, edge=edge, near=near, home=home, names=names, cone=cone, parts=parts, skin=whole, wall=wall, core=core, full=full, base=base, extra=extra)

# ---------- какие куски падают ----------
def script(e, k, was=()):
    """Вариант k: поворот яйца и что отлетает на каждой степени. was: первые куски прошлых вариантов, повторять их не надо."""
    cfg = e['cfg']; f = cfg['face']; rnd = np.random.default_rng(cfg['seed'] * 31 + k); side = (1, -1, 1)[k]; turn = f[0] + (15, -15, 20)[k]; names = [n for n in e['names'] if n[0] == 'F' and n != 'Face']; mid, size = {}, {}
    for n in e['names']: c = e['cone'][n]; mid[n] = C + c.c * rad(c.c); size[n] = math.sqrt(c.g.area) * rad(c.c)
    link = {n: set() for n in e['names']}
    for (a, b), cs in e['near'].items():
        x, y = (e['home'][c] for c in cs)
        if x != y: link[x].add(y); link[y].add(x)
    fp = EGG.at(f[0], f[1]); face = {n: max(0, 1 - np.linalg.norm(mid[n] - fp) / (f[2] + .55)) for n in e['names']}
    def shut(n):
        """Какая доля дыры закрыта снаружи грибом, бантом или кольцом: глаза за ними не видно."""
        d = unit(mid[n] - C); u = unit(np.cross(d, A(0, 0, 1))); v = np.cross(u, d); w = unit(d * A(1, 1, .3)); P = [mid[n] + d * .5 + (u * math.cos(t) + v * math.sin(t)) * .4 * i for i in (0, 1) for t in np.linspace(0, 5.2, 6)]
        return np.mean([e['full'].ray_cast(Vector(p.tolist()), Vector(q.tolist()), 5)[0] is not None for p in P for q in (w, unit(w + u * .45), unit(w - u * .45))])
    hid = {n: shut(n) for n in names}
    def pick(a, z, pool, miss=2.2, big=0, open=0):
        t = EGG.at(turn + a, z); return min(pool, key=lambda n: np.linalg.norm(mid[n] - t) + miss * face[n] + open * hid[n] + big * max(0, 1.4 - size[n]) + (1.3 if open and n in was else 0) + (.07 * max(0, far(n) - 42) if open else 0) + rnd.uniform(0, .15))
    ok = [n for n in names if mid[n][2] > 1.45]     # far: на сколько градусов кусок отвёрнут от зрителя
    far = lambda n: abs((math.degrees(math.atan2(mid[n][0], -mid[n][1])) - turn + 180) % 360 - 180)
    one = pick(side * (30, 28, 34)[k], (3.0, 2.85, 2.75)[k], ok, big=1.5, open=3); first = [one]
    if size[one] < 1.6 or cfg.get('tight'):      # маленький кусок откалывается вместе с соседом сверху: иначе глазу тесно
        near = [n for n in link[one] if n in ok and far(n) < 60 and size[n] < 1.9]
        if near: first.append(min(near, key=lambda n: np.linalg.norm(mid[n] - mid[one] - A(0, 0, .5)) + 2.2 * face[n] + .04 * max(0, far(n) - 30)))
    if 'first' in cfg:      # бант: рвётся первым, иначе он закрывает любую дыру вместе с глазом
        first = [min(ok, key=lambda n: np.linalg.norm(mid[n] - EGG.at(a, z))) for a, z in cfg['first'][k]]; one = first[0]
    more = [n for n in {q for w in first for q in link[w]} if n in ok and n not in first and far(n) < 66]; two = pick(side * (32, 24, 20)[k], (3.6, 3.4, 3.0)[k], more or [n for n in ok if n not in first], big=.6)
    used = [*first, two]; pool = [n for n in ok if n not in used and not any(n in link[q] for q in used)] or [n for n in ok if n not in used]; three = pick(-side * (32, 36, 30)[k], (2.0, 2.3, 3.0)[k], pool, big=1)
    # мост между дырами: дешевле в обход лица
    best, prev, heap = {q: 0 for q in used}, {}, [(0, q) for q in used]
    while heap:
        d, n = heapq.heappop(heap)
        for q in link[n]:
            if q not in ok and q != three: continue
            c = d + 1 + 2.5 * face[q] + (far(q) > 60) * 3
            if c < best.get(q, 1e9): best[q] = c; prev[q] = n; heapq.heappush(heap, (c, q))
    four, n = [], prev.get(three)
    while n and n not in used: four.append(n); n = prev.get(n)
    if not four: four = [pick(0, 1.9, [n for n in ok if n not in (*used, three)])]
    # островок между дырами не держится: падает вместе с перемычкой
    gone = {*used, three, *four[:2]}; lone = sorted((n for n in ok if n not in gone and len(link[n] & gone) >= .55 * len(link[n]) and face[n] < .45), key=lambda n: -len(link[n] & gone) / len(link[n]))[:1]
    drop = [[], first, [two], [three], four[:2] + lone, []]; lost, lev = [], []
    for i, q in enumerate(drop):
        lost += q; hit = q or ([one] if i == 0 else [n for n in link[lost[-1]] if n in ok and n not in lost][:1] or [one]); p = sum(mid[n] for n in hit) / len(hit); d = unit(p - C)
        lev.append(dict(drop=q, at=C + d * rad(d), out=unit(EGG.on(C + d, .1) - EGG.on(C + d)), r=math.sqrt(sum(size[n] ** 2 for n in hit)) * .5))
    return dict(turn=turn, levels=lev, lost=lost, mid=mid, link=link)

# ---------- трещины ----------
W0 = (.12, .15, .16, .17, .19, .21); REACH = (1.7, 1.6, 1.9, 2.0, 2.4, 3.4)
def cracks(e, s, k, L):
    """Трещины степени L (с нуля): сеть по краям сот от пробоины и волосяные ветки внутрь кусков."""
    cfg, V, home, near, edge = e['cfg'], e['V'], e['home'], e['near'], e['edge']; lost = {n for l in s['levels'][:L + 1] for n in l['drop']}; soon = {n for l in s['levels'][L + 1:] for n in l['drop']}; at = lambda d: C + d * rad(d); link = {}
    for (a, b), cs in near.items():
        x, y = home[cs[0]], home[cs[1]]; gone = (x in lost) + (y in lost)
        if gone == 2 or 'Cap' in (x, y) and L < 5 or x == y and x in ('Cap', 'Face'): continue
        l = sum(np.linalg.norm(at(p) - at(q)) for p, q in zip(edge[(a, b)], edge[(a, b)][1:])); link.setdefault(a, []).append((b, l, gone, (x, y))); link.setdefault(b, []).append((a, l, gone, (x, y)))
    if lost: src = {a for a in link for q in link[a] if q[2]}
    else: hit = s['levels'][0]['at']; src = {min(link, key=lambda a: np.linalg.norm(at(V[a]) - hit))}
    dist = {a: 0.0 for a in src}; heap = [(0.0, a) for a in src]
    while heap:
        d, a = heapq.heappop(heap)
        if d > dist.get(a, 9e9): continue
        for b, l, g, _ in link.get(a, ()):
            if d + l < dist.get(b, 9e9): dist[b] = d + l; heapq.heappush(heap, (d + l, b))
    D, w0 = REACH[L], W0[L]; lines = []; rnd = np.random.default_rng(cfg['seed'] * 7 + k * 100); wd = lambda d: w0 * max(.0, 1 - d / D) ** .9
    for (a, b), cs in sorted(near.items()):
        r, r2 = rnd.random(), rnd.random(); hit = next((q for q in link.get(a, ()) if q[0] == b), None)
        if not hit or hit[2]: continue
        if not (set(hit[3]) & soon) and r > (.6 if L < 5 else .7): continue
        pts = edge[(a, b)]
        if dist.get(a, 9e9) > dist.get(b, 9e9): a, b, pts = b, a, pts[::-1]
        d = dist.get(a, 9e9)
        if d > D * .93: continue
        q, ws = [pts[0]], [wd(d)]
        for u, v in zip(pts, pts[1:]):
            l = np.linalg.norm(at(v) - at(u))
            if d + l > D: q.append(unit(u + (v - u) * (D - d) / l)); ws.append(0); break
            d += l; q.append(v); ws.append(wd(d))
        lines.append((q, ws, dist[a]))
    # волосяные ветки: от вершин сети и от края дыры внутрь куска, с изломами
    for a in sorted(dist):
        r = rnd.random(); th = rnd.uniform(0, 6.28); st = rnd.uniform(.16, .26, 6); bend = rnd.uniform(-.75, .75, 6); cnt = 2 + int(rnd.random() * 3)
        if dist[a] > D * .7 or r > (.75 if dist[a] == 0 else .5): continue
        p = V[a]; x, y, _ = frame(p); d = x * math.cos(th) + y * math.sin(th); q, ws, w = [p], [wd(dist[a]) * .55], dist[a]; bad = False
        for i in range(cnt):
            d = unit(d - p * (d @ p)); d = unit(d * math.cos(bend[i]) + np.cross(p, d) * math.sin(bend[i])); p = unit(p + d * st[i]); o = home[int(np.argmax(e['D'] @ p))]
            if o in lost or o == 'Cap' or C[2] + p[2] * rad(p) < .7: break
            q.append(p); ws.append(wd(dist[a]) * .55 * (1 - (i + 1) / cnt) ** .8)
        if len(q) > 1: ws[-1] = 0; lines.append((q, ws, dist[a] + .3))
    lay = {'Dark': [], 'Hot': [], 'Far': []}; soup = [(n, T, unit(np.cross(T[1] - T[0], T[2] - T[0]))) for n, T in e['skin'] if n not in lost and (n != 'Cap' or L == 5)]; mids = np.array([unit(T.mean(0) - C) for _, T, _ in soup]); ext = np.array([min(1, max(np.linalg.norm(unit(p - C) - unit(T.mean(0) - C)) for p in T)) for _, T, _ in soup]); fr = np.array([n @ unit(T.mean(0) - C) for _, T, n in soup])
    def paint(q, ws, width, slot, lift):
        n = len(q); side = []
        for i in range(n):
            t = unit(q[min(i + 1, n - 1)] - q[max(i - 1, 0)]); b = unit(np.cross(q[i], t)); h = max(ws[i] * width, .004) / 2 / rad(q[i]); side.append((unit(q[i] + b * h), unit(q[i] - b * h)))
        for (a, b), (c, d) in zip(side, side[1:]):
            r = np.array([a, b, d, c]); mid = unit(r.mean(0)); F = frame(mid); g = Polygon(flat(r, F))
            if not g.is_valid: g = g.convex_hull
            size = max(np.linalg.norm(x - mid) for x in r)
            for j in np.nonzero((np.linalg.norm(mids - mid, axis=1) < ext + size) & (fr > .12))[0]:
                T, no = soup[j][1], soup[j][2]; R = T - C; z = halve(R, mid, .2)
                if len(z) < 3: continue
                p = Polygon(flat(z, F))
                if not p.is_valid or not p.intersects(g): continue
                for t in tris(p.intersection(g)):
                    v = np.array([F[0] * x + F[1] * y + mid for x, y in t]); v = v * ((no @ R[0]) / (v @ no))[:, None]; o = v.mean(0); l = np.linalg.norm(o); h = e['base'].ray_cast(C + o / l * (l + 1.2), -o / l, 2)
                    if h[0] is not None and h[3] < 1.2 - .03: continue
                    v = v + C + no * lift; v = v if np.cross(v[1] - v[0], v[2] - v[0]) @ no > 0 else v[::-1]
                    if np.linalg.norm(np.cross(v[1] - v[0], v[2] - v[0])) > 1e-6: lay[slot].append(v)
    for q, ws, d in lines: paint(q, ws, 1, 'Dark', .012); paint(q, ws, .42, 'Hot' if d < D * .4 else 'Far', .024)
    return lay

# ---------- выгрузка ----------
def flush(name, node, slot, T, view, keep, shade=None, cols=None):
    """Простая сетка без палитры или с ней: плоские грани."""
    P = np.concatenate(T); me = bpy.data.meshes.new('x'); me.from_pydata(P.tolist(), [], [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); me.update(); keep.append((name, node, slot, me, shade, cols))
def put(ob, name, node, slot, view, keep):
    V = corners(ob.data, 32); ob.modifiers.clear(); ob.parent = None; ob.vertex_groups.clear(); ob.data.materials.clear(); ob.data.materials.append(bpy.data.materials.new('m')); ob.name = ob.data.name = f'{name}__{node}__{slot}'; keep.append(ob)
    a = np.array(V['p']); l, h = a.min(0), a.max(0); V['p'] = ((a - (l + h) / 2) / np.maximum(h - l, 1e-6)).round(4).ravel().tolist(); V['mid'], V['size'] = ((l + h) / 2).round(4).tolist(), (h - l).round(4).tolist(); view[f'{node}__{slot}'] = V
def plain(T, slot, shade):
    """Сетка с ровным цветом палитры slot и тоном на грань."""
    P = np.concatenate(T); me = bpy.data.meshes.new('x'); me.from_pydata(P.tolist(), [], [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); me.update(); ob = bpy.data.objects.new('x', me); bpy.context.scene.collection.objects.link(ob)
    a = me.attributes.new('Slot', 'INT', 'FACE'); a.data.foreach_set('value', slot if hasattr(slot, '__len__') else [slot] * len(T)); s = me.attributes.new('Shade', 'FLOAT', 'CORNER'); s.data.foreach_set('value', np.repeat(shade, 3) if hasattr(shade, '__len__') else [shade] * (3 * len(T))); me.attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); return ob
def clean(T):
    """Без граней, которых не видно и у отдельно летящего куска."""
    if len(T) < 40: return T
    P = np.concatenate([t[1] for t in T]); bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); i = np.arange(90) + .5; z = 1 - 2 * i / 90; a = math.pi * (1 + 5 ** .5) * i; D = np.stack([np.cos(a) * np.sqrt(1 - z * z), np.sin(a) * np.sqrt(1 - z * z), z], 1); res = []
    for t in T:
        a, u, v = t[1][0], t[1][1] - t[1][0], t[1][2] - t[1][0]; n = unit(np.cross(u, v)); E = D[D @ n > .05]; seen = False
        for x, y in ((.33, .33), (.05, .05), (.9, .05), (.05, .9), (.48, .48), (.48, .04), (.04, .48)):
            p = Vector((a + u * x + v * y + n * .004).tolist())
            if any(bvh.ray_cast(p, d.tolist(), 12)[0] is None for d in E): seen = True; break
        if seen: res.append(t)
    return res

FLAT = {'GlowGold': 'Gold', 'GlowFire': 'Gold', 'GlowPink': 'Pink'}
def export(name):
    f, nodes = next((f, n) for q, f, n in K.list if q == base_(name)); e = build(name, f, nodes); m = e['m']; view, keep, order = {}, [], list(K.colors); P = np.concatenate([t[1] for t in m.t]); lo, hi = P.min(0), P.max(0); total = 0; prop = 'shell_' + name[4:]
    for node, T in [*e['parts'].items(), *e['extra'].items()]:
        s = type(m)(name, K.colors, None); s.t = clean([[c, w, [{'Body': 1.0}] * 3, g] for c, w, _, g in T])
        if node in e['extra']: s.lit = lambda v: .62
        s._bvh, s._lo, s._hi, s._sz = e['full'], lo[2], hi[2], np.linalg.norm(hi - lo)
        glow = {}
        for t in s.t:
            if t[0].startswith('Glow'): glow[t[0]] = glow.get(t[0], 0) + np.linalg.norm(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])) / 2
        back = node[0] == 'F' and unit(e['cone'][node].c * A(1, 1, 0)) @ A(0, -1, 0) < (-.45 if base_(name) in ('egg_pine', 'egg_lava') else -.2) if node in e['cone'] else False
        keepglow = sorted(glow, key=glow.get, reverse=True)[:0 if back else 1]     # светится самое большое пятно куска, остальное цветом: так деталей меньше
        s.colors = {(c if not c.startswith('Glow') or c in keepglow else c): v for c, v in K.colors.items()}; dull = {c for c in glow if c not in keepglow}
        for t in s.t:     # светящихся цветов в отпечатанной палитре яиц нет (кроме голубого), берём ближайший матовый
            if t[0] in dull: t[0] = FLAT.get(t[0], 'dull' + t[0])
        s.colors = {('dull' + c if c in dull else c): v for c, v in K.colors.items()}
        _, obs = s.objects(); skin = next((o for o in obs if '_Glow' not in o.name), None)
        if e['wall'].get(node):
            w = e['wall'][node]; ob = plain([q for _, q, _ in w], [order.index(FLAT.get(c, c)) for c, _, _ in w], np.array([q for _, _, q in w]))
            if skin is None: skin = ob; obs.append(ob)
            else:
                skin.modifiers.clear(); bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); skin.select_set(True); bpy.context.view_layer.objects.active = skin
                for q in (skin, ob): [q.data.attributes.remove(q.data.attributes[i]) for i in [x.name for x in q.data.attributes if x.name not in ('position', 'Slot', 'Shade', 'Col', '.edge_verts', '.corner_vert', '.corner_edge', 'sharp_edge', 'sharp_face', 'material_index')]]
                bpy.ops.object.join()
        for o in obs:
            slot = 'Skin' if o is skin else o.name.split('.')[0].split('_')[-1]; total += len(o.data.polygons); put(o, prop, node, slot, view, keep)
    V = []; put(plain(e['core'], 0, .5), prop, 'Core', 'Core', view, keep); lines = {}
    for k in range(3):
        s = script(e, k, [q['lost'][0] for q in V]); V.append(s)
        for L in range(6):
            for slot, T in cracks(e, s, k, L).items():
                if T: put(plain(T, 0, .5), prop, f'V{k + 1}L{L + 1}', slot, view, keep); lines[k, L] = lines.get((k, L), 0) + len(T)
    for o in [o for o in bpy.data.objects if o not in keep]: bpy.data.objects.remove(o)
    bpy.ops.export_scene.fbx(filepath=str(out / f'kit_{prop}.fbx'), object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL', bake_anim=False, axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', colors_type='NONE')
    rb = lambda p: [round(float(-p[0]), 3), round(float(p[2]), 3), round(float(p[1]), 3)]; size = FULL[base_(name)]
    jf = root / f'assets/models/kit_{prop}.json'; old = json.loads(jf.read_text()) if jf.exists() else {}; dyn = {'Dark': '#141020', 'Hot': '#FFF0C0', 'Far': '#FFD27A', 'Core': '#201830'}
    nodes = {'Body': [0, 0, 0]}     # узлы скорлупы двигает HatchEgg, точек вращения им не нужно
    jf.write_text(json.dumps({'id': 'kit_' + prop, 'kit': True, 'look': 'kit_eggs', 'assetId': old.get('assetId'), 'mark': old.get('mark'), 'slots': {**K.colors, **dyn}, 'props': {prop: {'size': size, 'nodes': nodes, 'tris': total}}}, ensure_ascii=False, indent=1))
    (out / f'kit_{prop}.skin.json').write_text(json.dumps({prop: view}, separators=(',', ':')))
    # для игры: какие куски нижние (из них чаша) и как разбивается каждый вариант
    mid = {n: C + c.c * rad(c.c) for n, c in e['cone'].items()}; low = [n for n in e['names'] if n != 'Cap' and mid[n][2] < 2.95]; v3 = lambda p: 'V3(%s)' % ', '.join('%g' % x for x in rb(p)); row = []
    for s in V: row.append('\t\t\t{ turn = %g, levels = {\n' % round(math.radians(s['turn']), 3) + ''.join('\t\t\t\t{ at = %s, out = %s, r = %.2f, drop = { %s } },\n' % (v3(l['at']), v3(l['out']), l['r'], ', '.join(f'"{n}"' for n in l['drop'])) for l in s['levels']) + '\t\t\t} },\n')
    text = f'\t{name} = {{\n\t\tlow = {{ ' + ', '.join(f'"{n}"' for n in low) + ' },\n\t\tways = {\n' + ''.join(row) + '\t\t},\n\t},\n'; (out / f'{prop}.part.luau').write_text(text)
    sizes = sorted(round(math.sqrt(c.g.area) * rad(c.c), 2) for n, c in e['cone'].items()); vis = sum(1 for q in view if q[0] in 'FCR' and q != 'Core__Core')
    print(name, 'кусков', len(e['names']), 'деталей', vis, 'сеток', len(view), 'треугольников', total, 'трещины', max(lines.values()), 'выпадает', [s['lost'] for s in V], 'размеры', sizes, flush=True)

if __name__ == '__main__':
    todo = argv or ALL
    if len(todo) > 1:     # каждое яйцо в своём процессе: Blender держит одну сцену
        import subprocess, concurrent.futures as cf, os
        def one(n): r = subprocess.run([sys.executable, '-I', __file__, n], capture_output=True, text=True); return '\n'.join(l for l in (r.stdout + r.stderr[-1500:] * (r.returncode != 0)).split('\n') if l.startswith('egg_') or r.returncode)
        with cf.ThreadPoolExecutor(int(os.environ.get('JOBS', 2))) as ex: [print(x) for x in ex.map(one, todo)]
    else: export(todo[0])
    if all((out / f'shell_{n[4:]}.part.luau').exists() for n in ALL):
        (root / 'src/client/Shells.luau').write_text('--!strict\n-- Пишет tools/sculpt/shells.py: как разбивается скорлупа каждого яйца. Размеры в мерках лепки, оси Roblox.\n-- low: нижние куски, из них остаётся чаша. ways: три варианта, turn какой стороной яйцо стоит к камере, levels шесть степеней: место, наружу, радиус и какие куски отлетают.\nlocal V3 = Vector3.new\nexport type Level = { at: Vector3, out: Vector3, r: number, drop: { string } }\nreturn {\n' + ''.join((out / f'shell_{n[4:]}.part.luau').read_text() for n in ALL) + '} :: { [string]: { low: { string }, ways: { { turn: number, levels: { Level } } } } }\n')
