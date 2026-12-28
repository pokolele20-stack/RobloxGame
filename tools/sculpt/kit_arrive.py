"""Обстановка сцен въезда (src/client/arrives). Рост настоящий, в studs.
statue каменный Аммат в той же позе и того же роста, что и живой хранитель пустыни, на постаменте; plinth тот же постамент, на нём сидит настоящий."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
import bpy

K = Kit('arrive', {'Stone': '#E0A35C', 'StoneM': '#C98A48', 'StoneL': '#EDBB78', 'StoneD': '#A86C38', 'StoneX': '#6B4326', 'Sand': '#FFE7AE', 'SandM': '#EBA24A', 'Lapis': '#2F63EA', 'Turq': '#24CFBD', 'Gold': '#FFC72C', 'Cream': '#FFF7E2', 'GlowCrack': '#FFF27A'})
AMMIT = 30 / 7.32       # рост хранителя пустыни в игре: Zones guardSize к росту тела
SKIN = dict(Main='Stone', Second='StoneM', Cream='StoneL', Croc='Stone', CrocD='StoneD', CrocL='StoneL', Mane='StoneD', Mane2='StoneM', Tip='Stone', Hippo='StoneM', HippoD='StoneD', Gold='StoneL', Lapis='StoneD', Dark='StoneX', Glow='StoneL', GlowEye='StoneD')

def plinth(m):
    """Постамент с поясом росписи, верх на высоте 6. Под лапами песок."""
    m.box((0, 2, 1.1), (27, 46, 2.6), 'StoneM', bevel=.5); m.box((0, 2, 3.6), (23.5, 42, 3.2), 'Stone', bevel=0, taper=(.97, .985)); m.box((0, 2, 3.7), (23.7, 42.2, 1.3), 'Lapis', bevel=0, taper=(.985, .99)); m.box((0, 2, 5.5), (25.5, 44, 1.2), 'StoneL', bevel=.35)
    for i in range(5): x = -8.6 + 4.3 * i; m.box((x, -19.2, 3.7), (1.5, .7, 1.5), ('Gold', 'Turq')[i % 2], rot=(0, 45, 0), bevel=0)
    for s in (1, -1):
        for i in range(7): m.box((s * 11.85, -14 + 5.3 * i, 3.7), (.7, 1.5, 1.5), ('Gold', 'Turq')[i % 2], rot=(45, 0, 0), bevel=0)
    for x, y, r, h, k in ((-12, -14, 8, 2.4, 3), (12.5, 10, 9, 3.0, 5), (-11, 20, 7, 2.2, 7), (4, -22, 6, 1.5, 9)): m.stone((x, y, 0), (r, r * .8, h), 'SandM', k, 14, flat=0, top='Sand', topn=.5)

@K.prop
def arrive_plinth(m): plinth(m)

def stone(ratio):
    """Аммат, прорежённый до ratio, в цветах камня: вершины, треугольники, цвет и группа костей каждого треугольника. Рост как в игре, ноги на нуле."""
    import ammit
    from scipy.spatial import cKDTree
    me = bpy.data.meshes.new('st'); cols = sorted(set(SKIN.values())); T = ammit.m.t; P = np.concatenate([t[1] for t in T]); me.from_pydata(P.tolist(), [], [(i, i + 1, i + 2) for i in range(0, len(P), 3)])
    for c in cols: me.materials.append(bpy.data.materials.new(c))
    for p, t in zip(me.polygons, T): p.material_index = cols.index(SKIN[t[0]])
    o = bpy.data.objects.new('st', me); bpy.context.collection.objects.link(o)
    w = o.modifiers.new('w', 'WELD'); w.merge_threshold = .004; d = o.modifiers.new('d', 'DECIMATE'); d.ratio = ratio; d.use_collapse_triangulate = True
    q = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V = np.array([v.co for v in q.vertices]) * AMMIT; F, C = [], []
    for p in q.polygons:
        i = list(p.vertices)
        for k in range(1, len(i) - 1): F.append((i[0], i[k], i[k + 1])); C.append(cols[p.material_index])
    bpy.data.objects.remove(o); F = np.array(F); near = cKDTree(np.array([t[1].mean(0) for t in T]) * AMMIT).query(V[F].mean(1))[1]
    return V, F, C, [max(T[i][2][0], key=T[i][2][0].get) for i in near]

@K.prop
def arrive_statue(m):
    V, F, C, _ = stone(.3)
    for f, c in zip(F, C): m.t.append([c, V[f] + A(0, 0, 6), [{'Body': 1.0}] * 3, 'statue'])
    plinth(m)

# ---------- корка: 14 крупных кусков и сеть трещин на теле спящего. Начало каждого предмета в его середине, места печатает centres() для src/client/arrives/desert.luau ----------
PART = [('Head', ('Head', 'Jaw', 'Crown'), 2, 5), ('Neck', ('Neck', 'ManeL', 'ManeR'), 3, 7), ('Chest', ('Chest', 'LegFL1', 'LegFR1'), 4, 7), ('Body', ('Body', 'LegBL1', 'LegBR1'), 3, 7), ('LegFL2', ('LegFL2', 'LegFL3'), 1, 3), ('LegFR2', ('LegFR2', 'LegFR3'), 1, 3)]

def cut(P, f, w, keep):
    """Часть многоугольника, где линейная f выше (keep=1) или ниже (keep=-1) порога w."""
    out = []; n = len(P); g = [(x - w) * keep for x in f]
    for i in range(n):
        j = (i + 1) % n
        if g[i] >= 0: out.append(P[i])
        if (g[i] >= 0) != (g[j] >= 0): u = g[i] / (g[i] - g[j]); out.append(P[i] + (P[j] - P[i]) * u)
    return out
def cells(X, n, seed):
    from scipy.cluster.vq import kmeans2
    return kmeans2(X, n, seed=seed, minit='++')[0] if n > 1 else X.mean(0)[None]
_made = {}
def crust():
    if _made: return _made
    V, F, C, B = stone(.16); N = np.zeros_like(V); T = V[F]; n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    for k in range(3): np.add.at(N, F[:, k], n)
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    wob = lambda p: p + .75 * A(math.sin(p[1] * .9 + p[2] * 1.3), math.sin(p[2] * 1.1 + p[0]), math.sin(p[0] * 1.2 + p[1] * .8))
    def share(S, i, a, w, out):      # доля треугольника i в ячейке a: до границы w. out: полоса у границы вместо середины. Точка: место, нормаль
        P = [np.concatenate([V[v], N[v]]) for v in F[i]]; res = []; line = lambda b: (lambda p: (np.sum((wob(p[:3]) - S[b]) ** 2) - np.sum((wob(p[:3]) - S[a]) ** 2)) / (2 * np.linalg.norm(S[a] - S[b])))
        for b in range(len(S)):
            if b != a and len(P) > 2: P = cut(P, [line(b)(p) for p in P], 0 if out else w, 1)
        if not out: return [P] if len(P) > 2 else []
        for b in range(len(S)):
            if b != a and len(P) > 2 and abs(N[F[i]].mean(0) @ (S[a] - S[b])) < .8 * np.linalg.norm(S[a] - S[b]): q = cut(P, [line(b)(p) for p in P], w, -1); res += [q] if len(q) > 2 else []
        return res
    k = 0
    for bone, names, big, small in PART:
        idx = [i for i, b in enumerate(B) if b in names]; X = V[F[idx]].mean(1)
        S = cells(X, big, 3)
        for a in range(big):
            L = [(C[i], q) for i in idx for q in share(S, i, a, .12, False)]; k += 1; _made[f'arrive_crust{k}'] = (bone, solid(L, 9))
        S = cells(X, small, 5); _made['arrive_crack_' + bone] = (bone, solid([('GlowCrack', q) for i in idx for a in range(small) for q in share(S, i, a, .26 if bone != 'Head' else .2, True)], 1.6))
    return _made

def solid(L, low):
    """Без мелких осколков: связные части площадью меньше low убираются."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    at, I = {}, []
    for k, (_, q) in enumerate(L): I += [(k, at.setdefault(tuple(p[:3].round(2)), len(at))) for p in q]
    I = np.array(I); n = len(L); g = coo_matrix((np.ones(len(I)), (I[:, 0], n + I[:, 1])), (n + len(at),) * 2); lab = connected_components(g, False)[1][:n]
    size = np.zeros(lab.max() + 1); area = [sum(np.linalg.norm(np.cross(q[i][:3] - q[0][:3], q[i + 1][:3] - q[0][:3])) / 2 for i in range(1, len(q) - 1)) for _, q in L]; np.add.at(size, lab, area); return [x for x, l in zip(L, lab) if size[l] >= low]

def shell(m, name):
    bone, L = crust()[name]; mid = np.concatenate([[p[:3] for p in q] for _, q in L]); mid = (mid.min(0) + mid.max(0)) / 2; put = lambda c, P, g: [m.t.append([c, np.array([P[0], P[i], P[i + 1]]) - mid, [{'Body': 1.0}] * 3, g]) for i in range(1, len(P) - 1) if np.linalg.norm(np.cross(P[i] - P[0], P[i + 1] - P[0])) > 1e-5]
    if 'crack' in name: [put(c, [p[:3] + p[3:] * .4 for p in q], 'crack') for c, q in L]; return
    edge = {}
    for c, q in L:
        o, i = [p[:3] + p[3:] * .2 for p in q], [p[:3] - p[3:] * 1.1 for p in q]; put(c, o, 'crust'); put('StoneX', i[::-1], 'inner')
        for j in range(len(q)): a, b = j, (j + 1) % len(q); ka, kb = tuple(q[a][:3].round(3)), tuple(q[b][:3].round(3)); edge.pop((kb, ka), None) or edge.__setitem__((ka, kb), (o[a], o[b], i[b], i[a]))
    for a, b, d, e in edge.values(): put('StoneL', [b, a, e, d], 'rim')

NAMES = [f'arrive_crust{i + 1}' for i in range(sum(p[2] for p in PART))] + ['arrive_crack_' + p[0] for p in PART]
for _n in NAMES:
    def _f(m, n=_n): shell(m, n)
    _f.__name__ = _n; K.prop(_f)

def centres():
    """Кость и середина каждого куска в осях игры, в долях роста лепки: точка на теле = кость * CF(p * rig.scale - home)."""
    for n in NAMES:
        bone, L = crust()[n]; P = np.concatenate([[p[:3] for p in q] for _, q in L]); c = (P.min(0) + P.max(0)) / 2 / AMMIT; print(f'\t{{ "{n}", "{bone}", V3({-c[0]:.3f}, {c[2]:.3f}, {c[1]:.3f}) }},')
if len(sys.argv) > 1 and sys.argv[1] == 'centres': centres(); sys.exit()

K.done()
