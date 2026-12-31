"""Делит готовый предмет на подвижные узлы: ярусы кроны, шляпки, головы, фонари, полотнища, осколки препятствий. Формы и файлы наборов не меняются:
предметы и так слеплены из отдельных кусков, здесь только решается, какой кусок за каким узлом едет. Зовёт export.py перед выгрузкой.
Имена узлов читает src/client/Alive.luau: Sway сидит на Body и запаздывает, Stack цепочкой друг на друге, Cloth полосы полотнища от древка, Drape от перекладины вниз, Float парит сам по себе,
Look голова, Lamp и Flag висят на петле, Wing машет, Spin крутится, Flame и Ember огонь и искры, Run бегущий огонь, Glint свет по рёбрам кристалла, Cap макушка яйца, Puff дым, Bit осколок (до удара неподвижен).
Посмотреть деление: OUT=папка python3 -I tools/sculpt/split.py kit_pine pine_a,pine_b   (каждый узел своим цветом; третьим словом x части раздвинуты)"""
import math, bpy, numpy as np
from collections import Counter
from scipy.cluster.hierarchy import linkage, fcluster
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt
A = lambda *v: np.array(v, float)

class Piece:
    """Связный кусок: номера треугольников, центр x y z, размер s, цвет, группа лепки."""
    def __init__(self, m, ids):
        self.ids = ids; self.P = np.concatenate([m.t[i][1] for i in ids]); self.lo, self.hi = self.P.min(0), self.P.max(0); self.s = self.hi - self.lo; self.x, self.y, self.z = (self.lo + self.hi) / 2
        self.vol = float(np.prod(self.s + .1)); self.col = Counter(m.t[i][0] for i in ids).most_common(1)[0][0]; self.g = m.t[ids[0]][3]; self.bone = next(iter(m.t[ids[0]][2][0])); self.V = np.unique(self.P.round(3), axis=0)
        self.tree = BVHTree.FromPolygons(self.P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(self.P), 3)])
    def near(self, o):
        """Расстояние до другого куска."""
        if self.tree.overlap(o.tree): return 0.0
        return min(min(o.tree.find_nearest(p)[3] for p in self.V[:: max(1, len(self.V) // 60)]), min(self.tree.find_nearest(p)[3] for p in o.V[:: max(1, len(o.V) // 60)]))

def pieces(m, loose=None):
    """Связные куски. loose: (центр, радиус), внутри этого шара вершины куски не связывают: листья пальмы сварены только серединой."""
    par = list(range(len(m.t))); seen = {}
    def root(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for i, t in enumerate(m.t):
        for p in t[1]:
            if loose and np.linalg.norm(p - A(*loose[0])) < loose[1]: continue
            k = tuple(np.round(p, 3)); j = seen.setdefault(k, i); par[root(i)] = root(j)
    out = {}
    for i in range(len(m.t)): out.setdefault(root(i), []).append(i)
    return [Piece(m, v) for v in out.values()]

def bind(m, name, at, group):
    m.bones[name] = ('Body', A(*at), A(*at) + A(0, 0, 1))
    for p in group:
        for i in p.ids: m.t[i][2] = [{name: 1.0}] * 3

def groups(rest, k, share, fixed=(), heads=()):
    """k близких групп. Крупные куски (или названные в heads группы лепки) делятся по центрам, мелочь едет с тем, чего касается; fixed: к ним она тоже может пристать."""
    top = max(p.vol for p in rest); big = [p for p in rest if (p.g in heads if heads else p.vol > share * top)]; k = min(k, len(big))
    n = fcluster(linkage([(p.x, p.y, p.z) for p in big], 'average'), k, 'maxclust') if len(big) > 1 else [1]; out = [[p for p, a in zip(big, n) if a == i + 1] for i in range(max(n))]
    home = {id(p): g for g in out for p in g}
    for p in rest:
        if id(p) in home: continue
        q = min([*big, *fixed], key=lambda q: p.near(q) + .001 * math.dist((p.x, p.y, p.z), (q.x, q.y, q.z)))
        if id(q) in home: home[id(q)].append(p)
    return [g for g in out if g]

def crown(m, k, keep=(), share=.03, loose=None, ground=.1, heads=()):
    """Крона: ствол, корни и всё от земли остаются в Body, остальное k ветвей. Ось ветви там, где она касается ствола."""
    C = pieces(m, loose); H = max(p.hi[2] for p in C); body = [p for p in C if p.lo[2] < ground * H or p.col in keep or p.g in keep]; rest = [p for p in C if p not in body]
    for i, g in enumerate(groups(rest, k, share, body, heads)):
        P = np.concatenate([p.V for p in g]); d = np.array([min(b.tree.find_nearest(v)[3] for b in body) for v in P]); bind(m, f'Sway{i + 1}', P[d <= np.quantile(d, .12)].mean(0), g)

def fan(m, k, keep=(), share=.05, heads=()):
    """Куст: листья растут из земли, ось каждого в самом низу."""
    for i, g in enumerate(groups([p for p in pieces(m) if p.col not in keep and p.g not in keep], k, share, heads=heads)):
        P = max(g, key=lambda p: p.vol).V; bind(m, f'Sway{i + 1}', P[P[:, 2] <= P[:, 2].min() + .6].mean(0), g)

def stack(m, k, keep=()):
    """Ель: ярусы один над другим, ось каждого на стволе у своего низа."""
    C = pieces(m); H = max(p.hi[2] for p in C); trunk = max((p for p in C if p.lo[2] < .1 * H and p.col in keep), key=lambda p: p.hi[2]); rest = [p for p in C if p.col not in keep and p.z > .22 * H]
    cut = np.quantile([p.z for p in rest], np.linspace(0, 1, k + 1)[1:-1])
    for i in range(k):
        g = [p for p in rest if np.searchsorted(cut, p.z) == i]; z = min(p.z for p in g); q = trunk.V[np.argsort(np.abs(trunk.V[:, 2] - z))[:8]].mean(0); bind(m, f'Stack{i + 1}', (q[0], q[1], z), g)

def drift(m, k=5):
    """Что ни на чём не держится, парит: каждый такой кусок отдельно, крупные первыми."""
    C = pieces(m); down = [p for p in C if p.lo[2] < .6]; todo = [p for p in C if p not in down]
    while True:     # от земли вверх: кто касается стоящего, тоже стоит
        up = [p for p in todo if any(p.near(q) < .12 for q in down)]
        if not up: break
        down += up; todo = [p for p in todo if p not in up]
    out = []
    for p in sorted(todo, key=lambda p: -p.vol):
        g = next((g for g in out if any(p.near(q) < .35 for q in g)), None); g.append(p) if g else out.append([p])
    for i, g in enumerate(out[:k]): lo, hi = np.min([p.lo for p in g], 0), np.max([p.hi for p in g], 0); bind(m, f'Float{i + 1}', (lo + hi) / 2, g)

def shards(m, k=7, sect=5):
    """Препятствие: осколки, ось каждого в его середине. Цельный кусок больше трети предмета режется на дольки (бревно и шар вокруг своей оси качения, пень вокруг вертикали), иначе разлетается одна мелочь."""
    C = pieces(m); total = sum(p.vol for p in C); big = max(C, key=lambda p: p.vol)
    if big.vol < .33 * total:
        for i, g in enumerate(groups(C, k, .05)): bind(m, f'Bit{i + 1}', (np.min([p.lo for p in g], 0) + np.max([p.hi for p in g], 0)) / 2, g)
        return
    home = {f'Bit{i + 1}': [g] for i, g in enumerate(slab(m, big, sect, 1 if m.id.endswith('_r') else 2))}; m.free = set(home)
    for p in sorted((p for p in C if p is not big), key=lambda p: -p.vol):     # крупное летит само, мелочь остаётся на той дольке, которой касается
        if p.vol > .1 * total and len(home) < k: home[f'Bit{len(home) + 1}'] = [p]
        else: home[min(home, key=lambda n: min(p.near(q) + .001 * math.dist((p.x, p.y, p.z), (q.x, q.y, q.z)) for q in home[n]))].append(p)
    for n, g in home.items(): bind(m, n, (g[0].lo + g[0].hi) / 2, g)

def slab(m, big, n, ax):
    """Режет кусок big на n долек плоскостями через ось ax (1 вдоль Y, 2 вверх) и закрывает срезы."""
    o = (big.lo + big.hi) / 2; u, v = (0, 2) if ax == 1 else (0, 1); T = [m.t[j][1] for j in big.ids]; ids, out, off = list(big.ids), [[] for _ in range(n)], 2 * math.pi * .2 / n; up = np.eye(3)[ax]; bone = m.t[big.ids[0]][2]
    for i in range(n):
        a = 2 * math.pi * i / n + off; d, w = np.zeros(3), np.zeros(3); d[u], d[v], w[u], w[v] = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
        part = [j for j in ids if ((m.t[j][1] - o) @ d).max() > 0]; rest = set(part); ids = [j for j in ids if j not in rest] + cut(m, part, o, w)
        for P in section(T, o, d, up, w):
            if np.cross(P[1] - P[0], P[2] - P[0]) @ w > 0: P = P[::-1]
            for q, side in ((P.copy(), i), (P[::-1].copy(), i - 1)): m.t.append([CORE.get(m.id, big.col), q, bone, 'cut']); out[side].append(len(m.t) - 1)
    for j in ids: c = m.t[j][1].mean(0) - o; out[int(((math.atan2(c[v], c[u]) - off) % (2 * math.pi)) / (2 * math.pi / n)) % n].append(j)
    return [Piece(m, g) for g in out if g]

def lid(m):
    """Яйцо: макушка отделена наклонной плоскостью. Когда она приподнимается, из щели бьёт свет (Alive.nest)."""
    big = max((p for p in pieces(m) if p.g == 'shell'), key=lambda p: p.vol); T = [m.t[j][1] for j in big.ids]; o = big.lo + (big.hi - big.lo) * A(.5, .5, .6); w = A(.1, -.16, 0); w[2] = math.sqrt(1 - w @ w); d = np.cross(w, A(1, 0, 0)); d /= np.linalg.norm(d); e = np.cross(w, d); bone = m.t[big.ids[0]][2]
    ids = cut(m, list(range(len(m.t))), o, w); up = [j for j in ids if (m.t[j][1].mean(0) - o) @ w > 0]
    for k in (1, -1):
        for P in section(T, o, d * k, e, w):
            if np.cross(P[1] - P[0], P[2] - P[0]) @ w < 0: P = P[::-1]
            m.t.append(['GlowGold', P.copy(), bone, 'cut']); m.t.append(['GlowGold', P[::-1].copy(), bone, 'cut']); up.append(len(m.t) - 1)
    bind(m, 'Cap', o, [Piece(m, up)])

def section(T, o, d, up, w):
    """Сечение тела T полуплоскостью (o, d вбок, up вдоль оси, w нормаль): треугольники среза, дыры остаются дырами."""
    seg = []
    for P in T:
        h = (P - o) @ w; h[np.abs(h) < 1e-5] = 1e-5; q = [P[a] + (P[(a + 1) % 3] - P[a]) * h[a] / (h[a] - h[(a + 1) % 3]) for a in range(3) if h[a] * h[(a + 1) % 3] < 0]
        if len(q) == 2: seg.append([((x - o) @ d, (x - o) @ up) for x in q])
    if not seg: return
    S = np.array(seg); lo, hi = S.reshape(-1, 2).min(0), S.reshape(-1, 2).max(0); V = [Vector(p) for s in seg for p in s] + [Vector((0, lo[1] - 1)), Vector((0, hi[1] + 1))]
    v, _, f, *_ = delaunay_2d_cdt(V, [(i, i + 1) for i in range(0, len(V), 2)], [], 0, 1e-4)
    for t in f:
        q = np.array([v[i][:] for i in t]); x, y = q.mean(0)
        if x > 0 and sum((a[1] > y) != (b[1] > y) and x < a[0] + (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) for a, b in S) % 2: yield np.array([o + d * a + up * b for a, b in q])

def cut(m, ids, at, n):
    """Разрезает треугольники ids плоскостью через at с нормалью n. Отдаёт номера получившихся."""
    out = []
    for i in list(ids):
        c, P, w, g = m.t[i]; d = (P - at) @ n
        if d.max() < 1e-3 or d.min() > -1e-3: out.append(i); continue
        sides = [[], []]
        for a in range(3):
            b = (a + 1) % 3; sides[int(d[a] > 0)].append(P[a])
            if d[a] * d[b] < 0: q = P[a] + (P[b] - P[a]) * d[a] / (d[a] - d[b]); sides[0].append(q); sides[1].append(q)
        new = [[c, np.array([s[0], s[j], s[j + 1]]), w, g] for s in sides for j in range(1, len(s) - 1)]
        m.t[i] = new[0]; out += [i, *range(len(m.t), len(m.t) + len(new) - 1)]; m.t += new[1:]
    return out

def cloth(m, tag, pick, n=4, down=False):
    """Полотнище: n полос от древка к краю (down: от перекладины вниз), каждая висит на предыдущей, поэтому волна бежит. Старый узел флага больше не нужен.
    Полосы жёсткие, на изгибе между ними открывалась щель. Поэтому каждая заходит под предыдущую на lap и там чуть утоплена, а ось лежит на самой складке.
    Длиннее и глубже нельзя: конец нахлёста вылезет на изгибе планкой, а утопленный глубже толщины ткани (.02) сам себя затенит."""
    lap = .13 if down else .05     # шов висячего флага волнистый, ось на нём не везде
    g = [p for p in pieces(m) if pick(p)]; lo, hi = np.min([p.lo for p in g], 0), np.max([p.hi for p in g], 0); ids = [i for p in g for i in p.ids]; mid = (lo + hi) / 2; ax = 2 if down else 0
    a, b = (hi[2], lo[2]) if down else (lo[0], hi[0]) if mid[0] > 0 else (hi[0], lo[0]); nrm = np.eye(3)[ax]; way = math.copysign(1, b - a); names = [f"{'Drape' if down else 'Cloth'}{tag}{i + 1}" for i in range(n)]
    for i in range(1, n): ids = cut(m, ids, nrm * (a + (b - a) * i / n), nrm)
    S = [[j for j in ids if min(n - 1, int((m.t[j][1][:, ax].mean() - a) / (b - a) * n)) == i] for i in range(n)]; drop = set()
    for i, q in enumerate(S):
        at = mid.copy(); at[ax] = edge = a + (b - a) * i / n; under = []
        if i:
            P = np.concatenate([m.t[j][1] for j in q]); at[1] = P[np.abs(P[:, ax] - edge) < 2e-3][:, 1].mean()
            for j in S[i - 1]: c, P, w, u = m.t[j]; k = np.cross(P[1] - P[0], P[2] - P[0]); m.t.append([c, P - .012 * k / max(np.linalg.norm(k), 1e-9), w, u]); under.append(len(m.t) - 1)
            under = cut(m, under, nrm * (edge - way * lap), nrm); keep = [j for j in under if (m.t[j][1][:, ax].mean() - edge) * way > -lap]; drop |= set(under) - set(keep); under = keep
        bind(m, names[i], at, [Piece(m, q + under)])
    m.free = getattr(m, 'free', set()) | set(names); m.t[:] = [t for j, t in enumerate(m.t) if j not in drop]     # тень у полос своя: спрятанный нахлёст иначе вышел бы чёрным

def petals(m, n=6):
    """Хрустальный лотос: лепестки по секторам, ось каждого у серёдки цветка, поэтому он дышит, приоткрываясь."""
    g = [p for p in pieces(m) if p.g == 'petal']; S = [[p for p in g if int((math.atan2(p.y, p.x) / (2 * math.pi) % 1) * n) == i] for i in range(n)]
    for i, q in enumerate(S): a = 2 * math.pi * (i + .5) / n; bind(m, f'Sway{i + 1}', (.9 * math.cos(a), .9 * math.sin(a), 2.4), q)

def glint(m, n=4):
    """Кристалл: светлые фаски на рёбрах становятся полосами света, n поясов снизу вверх. По ним бежит волна (Alive, Glint)."""
    for t in m.t: t[0] = 'Glow' if t[3] == 'glint' else t[0]
    ids = [i for i, t in enumerate(m.t) if t[3] == 'glint' and next(iter(t[2][0])) == 'Body']; P = np.concatenate([m.t[i][1] for i in ids]); lo, hi = P[:, 2].min(), P[:, 2].max(); up = A(0, 0, 1)
    for i in range(1, n): ids = cut(m, ids, up * (lo + (hi - lo) * i / n), up)
    for i in range(n):
        q = [j for j in ids if min(n - 1, int((m.t[j][1][:, 2].mean() - lo) / (hi - lo) * n)) == i]
        bind(m, f'Glint{i + 1}', (0, 0, lo + (hi - lo) * i / n), [Piece(m, q)])

def pick(m, rows):
    """Узлы вручную: имя, ось, условие на кусок. Без оси берётся верх середины куска (подвес), у огня низ, 'mid' середина."""
    C = pieces(m)
    for name, at, f in rows:
        g = [p for p in C if f(p)]
        if not g: print('НЕТ КУСКА', m.id, name); continue
        lo, hi = np.min([p.lo for p in g], 0), np.max([p.hi for p in g], 0); bind(m, name, (lo + hi) / 2 if at == 'mid' else at or ((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2] if name[:5] == 'Flame' else hi[2]), g)

near = lambda x, y, z, r: lambda p: math.dist((p.x, p.y, p.z), (x, y, z)) < r
group = lambda *g: lambda p: p.g in g

# Что и как делить. Препятствия миров (<мир>_o1, o2, r, s) все делятся на осколки, их перечислять не нужно.
PLAN = {
    'snow_a': lambda m: stack(m, 4, ('Bark', 'FirD')),
    'snow_c': lambda m: pick(m, [('Look', (.5, 0, 7.4), lambda p: p.z > 8.6 and abs(p.x) < 3), ('Wing1', (2.4, 0, 6.6), lambda p: p.x > 3 and p.z > 5), ('Wing2', (-2, 0, 6.6), lambda p: p.x < -2.5 and 3 < p.z < 8 and p.vol < 40)]),
    'snow_bit2': lambda m: fan(m, 1, ('Snow',)),
    'snow_gate': lambda m: pick(m, [('Look', (0, 0, 34.5), lambda p: p.z > 36.5 and abs(p.x) < 9.6)]),
    'snow_big': lambda m: pick(m, [(f'Flag{i + 1}', q, lambda p, z=q[2]: p.col == 'Red' and abs(p.z - z) < 3) for i, q in enumerate(((-1, 0, 135), (17, -8, 121), (-10.5, -14, 113)))]),
    'pine_a': lambda m: crown(m, 5, ('Bark', 'BarkL', 'BarkD', 'Rock')),
    'pine_b': lambda m: fan(m, 8, ('Moss',), heads=('stem', 'curl')),
    'pine_c': lambda m: fan(m, 4, ('RockD', 'Moss')),
    'pine_side': lambda m: fan(m, 3, ('Moss', 'Rock', 'hard', 'disc')), 'pine_bit1': lambda m: fan(m, 2), 'pine_bit2': lambda m: fan(m, 2, ('PineL', 'Lime')),
    'pine_gate': lambda m: pick(m, [('Look', (0, 0, 31), group('stag', 'antler', 'ruff', 'eyes', 'gem'))]
        + [(f'Sway{i + 1}', (x, 0, 33), lambda p, x=x: p.g.startswith('leaf') and abs(p.x - x) < 5.2) for i, x in enumerate((36.5, 26, -26, -36.5))]
        + [(f'Lamp{i + 1}', None, lambda p, x=x: abs(p.x - x) < 2.6 and abs(p.y) < 1.4 and 23 < p.z < 33.6 and max(p.s) < 7) for i, x in enumerate((28, 16, -16, -28))]),
    'pine_big': lambda m: crown(m, 8, ('Bark', 'BarkL', 'BarkD', 'Wood', 'hard', 'limb', 'roof46', 'roof56', 'roof62', 'Glow'), heads=[f'leaf{i}' for i in range(30, 80)]),
    'pine_arch': lambda m: crown(m, 6, ('BarkL', 'Bark', 'BarkD'), heads=('leaf50', 'leaf51', 'leaf61', 'leaf60', 'leaf71', 'leaf70')),
    'desert_a': lambda m: crown(m, 7, ('TrunkD', 'Sand'), loose=((3.2, 0, 23), 3.2)),
    'desert_b': lambda m: crown(m, 3, ('Sand', 'TerraD')),
    'desert_c': lambda m: pick(m, [('Ear1', (3.2, .8, 7), near(4, 1, 8, 1.6)), ('Ear2', (-1.6, .8, 8.6), near(-2, 1, 10, 1.6))]),
    'desert_side': lambda m: fan(m, 1, ('TerraM', 'Terra', 'hard')), 'desert_bit1': lambda m: fan(m, 2, ('TerraL',)),
    'desert_gate': lambda m: pick(m, [('Rock1', (0, 0, 30), lambda p: abs(p.x) < 10 and p.z > 33 and p.g in ('sun', 'hard', 'sign'))]
        + [(f'Ear{i + 1}', (x, y, 35), lambda p, x=x, y=y: p.g == 'ear' and p.x * x > 0 and p.y * y > 0) for i, (x, y) in enumerate(((38, 3), (38, -3), (-38, 3), (-38, -3)))]),
    'desert_big': lambda m: pick(m, [('Rock1', (0, 0, 125), lambda p: p.z > 119 and p.g in ('sun', 'sign'))]),
    'candy_a': lambda m: crown(m, 3, ('Choc',)),
    'candy_b': lambda m: crown(m, 3, ('MintD', 'cane')),
    'candy_gate': lambda m: pick(m, [('Look', (9, 2, 34.6), near(9, 3, 40, 6.5))]),
    'candy_big': lambda m: pick(m, [('Flame1', None, near(10, -11, 116, 2)), ('Flame2', None, near(-22, -1, 95, 2))]),
    'lava_a': lambda m: pick(m, [(f'Flame{i + 1}', None, near(*q, 1.6)) for i, q in enumerate(((0, -3, 5), (-3, 3, 5), (2, -2, 11)))]),
    'lava_b': lambda m: crown(m, 4, ('CharL', 'Char')),
    'lava_gate': lambda m: pick(m, [('Look', (0, 7, 37), lambda p: p.y > 9 and p.z > 28 and abs(p.x) < 14)]),
    'lava_big': lambda m: pick(m, [(f'Puff{i + 1}', 'mid', near(*q, 3)) for i, q in enumerate(((27, 1, 148), (16, -3, 137), (5, 6, 143), (3, 0, 128), (14, -3, 152), (41, 0, 155), (-7, 4, 133), (53, 1, 160)))]
        + [(f'Float{i + 1}', 'mid', near(*q, 4)) for i, q in enumerate(((27, 6, 112), (3, -25, 112), (-26, 3, 117)))]),
    'shroom_a': lambda m: crown(m, 3, ('Stem', 'Stem2'), heads=('cap',)), 'shroom_b': lambda m: crown(m, 5, ('Root', 'Stem2', 'Stem'), heads=('cap',)),
    'shroom_c': lambda m: fan(m, 6, ('MossD',)), 'shroom_bit1': lambda m: fan(m, 3), 'shroom_bit2': lambda m: fan(m, 2),
    'shroom_side': lambda m: fan(m, 3, ('MossD', 'RootL', 'MossL'), heads=('gill',)),
    'shroom_gate': lambda m: pick(m, [('Sway3', (-4, 0, 31), lambda p: math.hypot(p.x + 4, p.y) < 9 and p.g in ('orb', 'leaf')), ('Sway1', (19, 0, 30), lambda p: p.x > 3 and p.z > 24 and p.g in ('cap', 'gill', 'wart', 'bead')),
        ('Sway2', (-22, 0, 27), lambda p: p.x < -12 and p.z > 24 and p.g in ('cap', 'gill', 'wart', 'bead'))]),
    'space_a': drift, 'space_b': lambda m: crown(m, 1, ('stem', 'Gold', 'hard'), heads=('dish',)), 'space_c': drift,
    'crystal_a': lambda m: (drift(m), glint(m)), 'crystal_b': lambda m: (drift(m), glint(m)), 'crystal_c': lambda m: (drift(m), petals(m)),
    'space_gate': lambda m: pick(m, [('Float1', 'mid', near(39, 0, 40, 2))] + [(f'Lamp{i + 1}', None, lambda p, x=x: abs(p.x - x) < 1 and 25 < p.z < 33 and p.g in ('star', 'hard')) for i, x in enumerate((0, -11, 11, -21, 21))]),
    'space_big': lambda m: pick(m, [('Wing1', (40, 36, 88), lambda p: p.y > 40 and p.g in ('leaf', 'fin')), ('Wing2', (40, -36, 88), lambda p: p.y < -40 and p.g in ('leaf', 'fin')), ('Tail', (-93, 0, 124), near(-100, 0, 139, 3))]),
    'crystal_gate': lambda m: pick(m, [('Eye1', 'mid', lambda p: p.x < -35 and p.y < -3 and 33 < p.z < 38), ('Eye2', 'mid', lambda p: p.x < -35 and p.y > 3 and 33 < p.z < 38), ('Sway1', (27, 0, 30), group('tail'))]),
    'crystal_big': lambda m: pick(m, [('Float1', 'mid', group('heart'))] + [(f'Float{i + 2}', 'mid', near(*q, 2)) for i, q in enumerate(((-51, 12, 115), (35, 14, 141), (57, 10, 106), (-36, -14, 134), (-16, 10, 160), (22, -12, 158)))]),
    'start_gate': lambda m: (cloth(m, 'A', lambda p: p.bone == 'FlagL'), cloth(m, 'B', lambda p: p.bone == 'FlagR'),
        pick(m, [('Look', (0, 0, 42), lambda p: p.z > 46.5 and abs(p.x) < 23 or p.z > 39.5 and max(p.s) < 20 and abs(p.x) < 9.5 or p.g == 'beast' or p.col == 'Dark' and abs(p.y) > 12)]
        + [(f'Swag{i + 1}', (x, -3, 33), lambda p, x=x: p.g in ('garland', 'bulb') and p.x * x > 0) for i, x in enumerate((19, -19))])),
    'lodge': lambda m: pick(m, [('Look', (0, -16.5, 38), lambda p: p.y < -15 and p.z > 35.5 and abs(p.x) < 6 and p.g != 'hard' and p.col != 'Snow'), ('Lamp1', None, near(5.3, -23, 11, 1.8)), ('Lamp2', None, near(-5.3, -23, 11, 1.8))]),
    'cabin': lambda m: pick(m, [('Look', (0, -9.5, 22.5), lambda p: p.y < -10 and p.z > 21.5 and abs(p.x) < 5 and p.col != 'Snow')] + [(f'Lamp{i + 1}', None, lambda p, x=x: math.dist((p.x, p.y, p.z), (x, -9.3, 8)) < 1.7 and p.s[0] > .6) for i, x in enumerate((5, -5))]),
    'garage': lambda m: pick(m, [(f'Lamp{i + 1}', None, lambda p, x=x, y=y: math.dist((p.x, p.y, p.z), (x, y, 13)) < 1.7 and p.s[0] > .9) for i, (x, y) in enumerate(((9, -2.5), (9, 2.6), (-9, -2.5), (-9, 2.6)))]),
    'stall': lambda m: pick(m, [('Look', (0, -5.5, 13.2), lambda p: p.z > 12.4 and abs(p.x) < 3 and p.y < -6.4 and p.col != 'Snow' and p.g != 'roof'), ('Lamp3', None, lambda p: abs(p.x) < 1.6 and p.y < -8.4 and p.z < 13.2 and p.g != 'roof'),
        ('Swag1', None, lambda p: p.g == 'roof' and p.vol < 100), ('Lamp1', None, near(7, -6, 10.4, 1.9)), ('Lamp2', None, near(-7, -6, 10.4, 1.9))]),
    'board': lambda m: pick(m, [('Look', (0, 1, 17), lambda p: p.z > 17.4 and abs(p.x) < 5 and p.col != 'Snow'), ('Lamp1', None, near(12, -1.8, 12.3, 1.4)), ('Lamp2', None, near(-12, -1.8, 12.3, 1.4))]),
    'sign': lambda m: pick(m, [('Look', (0, 0, 7.8), lambda p: p.z > 7.65)]
        + [(f'Rock{i + 1}', (0, 0, z), lambda p, z=z: abs(p.z - z) < .75 and p.y < 0 and p.z < 7.65 and p.g not in ('log', 'hoop')) for i, z in enumerate((6.9, 5.2, 3.5))]),
    'podium': lambda m: (cloth(m, 'A', lambda p: p.g == 'flag' and p.x > 0), cloth(m, 'B', lambda p: p.g == 'flag' and p.x < 0)),
    'flag': lambda m: cloth(m, 'A', lambda p: p.bone == 'Flag', down=True), 'flag_gold': lambda m: cloth(m, 'A', lambda p: p.bone == 'Flag', down=True),
    'boost': lambda m: [bind(m, f'Run{i + 1}', (p.x, p.y, p.z), [p]) or [m.t[j].__setitem__(0, 'GlowIce') for j in p.ids] for i, p in enumerate(sorted((p for p in pieces(m) if p.g == 'mark'), key=lambda p: p.y))],
    'potion_speed': lambda m: pick(m, [('Wing1', (1.3, 0, 1.6), lambda p: p.g == 'wing' and p.x > 0), ('Wing2', (-1.3, 0, 1.6), lambda p: p.g == 'wing' and p.x < 0)]),
}

CORE = {'pine_o1': 'Wood2', 'pine_r': 'Wood', 'candy_r': 'Cream', 'crystal_r': 'PinkL', 'crystal_s': 'PinkL', 'shroom_o1': 'Spot', 'shroom_r': 'Spot', 'shroom_s': 'Spot', 'lava_s': 'GlowRed', 'snow_s': 'Ice2', 'snow_r': 'Ice2', 'space_r': 'Rock'}     # цвет сердцевины на срезе

def split(m):
    """Точка входа для export.py. Один общий узел Sway или Spin из файла набора сначала возвращается в Body: здесь крона делится мельче."""
    for t in m.t:
        if next(iter(t[2][0])) in ('Sway', 'Spin'): t[2] = [{'Body': 1.0}] * 3
    plan = PLAN.get(m.id) or PLAN.get(m.id.removesuffix('2'))     # второй вид вала делится так же, как первый
    if plan: plan(m)
    elif m.id.startswith('egg_'): 'Cap' in m.bones or lid(m)     # счастливые яйца приходят уже с макушкой
    elif m.id[-3:] in ('_o1', '_o2') or m.id[-2:] in ('_r', '_s'): shards(m)
    live = {next(iter(t[2][0])) for t in m.t}; m.bones = {n: b for n, b in m.bones.items() if n == 'Body' or n in live}     # прежний узел, который разобрали на части, не остаётся пустым

if __name__ == '__main__':
    import sys, os, pathlib; here = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(here)); import lib; from PIL import Image, ImageDraw
    HUE = [(.35, .36, .38), (.9, .2, .2), (.2, .75, .3), (.2, .4, .95), (.95, .8, .1), (.8, .25, .85), (.1, .8, .85), (.95, .5, .1), (.55, .9, .5), (.5, .3, .9), (.95, .6, .75), (.4, .6, .1), (.1, .5, .5)]; out = os.environ.get('OUT', 'out/sculpt'); os.makedirs(out, exist_ok=True)
    def view(K):
        for name, f, nodes in K.list:
            if len(sys.argv) > 2 and name not in sys.argv[2].split(','): continue
            m = K.make(name, f, nodes); split(m)
            if len(sys.argv) > 3:     # третий аргумент: раздвинуть части и увидеть срезы
                for t in m.t: t[1] = t[1] + (m.bones[next(iter(t[2][0]))][1] - A(0, 0, 4)) * .6
            N = list(m.bones); print(name, {n: sum(next(iter(t[2][0])) == n for t in m.t) for n in N})
            for t in m.t: t[0] = 'N%d' % (N.index(next(iter(t[2][0]))) % len(HUE)); t[2] = [{'Body': 1.0}] * 3
            q = type(m)(name, {f'N{i}': '%02x%02x%02x' % tuple(int(255 * v) for v in c) for i, c in enumerate(HUE)}); q.t = m.t; old = set(bpy.data.objects); q.objects(); mine = [o for o in bpy.data.objects if o not in old and o.type == 'MESH']
            for n, b in m.bones.items():
                if n != 'Body': bpy.ops.mesh.primitive_ico_sphere_add(radius=.018 * max(np.concatenate([t[1] for t in m.t]).max(0)), location=b[1]); o = bpy.context.object; mt = bpy.data.materials.new('p'); mt.use_nodes = True; mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0, 0, 0, 1); o.data.materials.append(mt)
            lib.render(f'{out}/split_{name}.png', 38, 12, (420, 420), objs=mine); im = Image.open(f'{out}/split_{name}.png').convert('RGB'); ImageDraw.Draw(im).text((8, 6), name, fill=(255, 255, 255)); im.save(f'{out}/split_{name}.png')
            for o in [o for o in bpy.data.objects if o not in old]: bpy.data.objects.remove(o)
    lib.kit_export = view; p = here / f'{sys.argv[1]}.py'; exec(compile(p.read_text(), str(p), 'exec'), {'__file__': str(p), '__name__': '__main__'})
