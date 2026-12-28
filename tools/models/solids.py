"""Подбирает невидимые опоры крупных вещей лагеря по их сеткам: круги и прямоугольники в мерках модели -> src/client/Solids.luau.
Запуск: bash tools/preview/shoot.sh firm:8 firm:1 && python3 -I tools/models/solids.py. Проверка: python3 -I tools/preview/firm.py 8 1.
WHOLE: опоры вещи целиком. PATCH: у вещи уже есть свои, добавляется только то, сквозь что ещё можно пройти (снимать сцену с пустым списком)."""
import sys, pathlib, numpy as np
from scipy import ndimage as nd
root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/preview')); import firm
WHOLE = ['snow_bit1', 'snow_bit2', 'snow_b', 'cabin', 'lodge', 'garage', 'stall', 'podium', 'board', 'cave']
PATCH = ['sign', 'lantern', 'mill_1', 'mill_2', 'mill_3', 'mill_4', 'court_1', 'court_2', 'court_3', 'tower_body', 'tower_end', 'hill_body', 'hill_gate', 'spring_pool', 'lake_bank']
HOLLOW = {'garage': 45, 'cave': 45}     # внутри сани или йети, заходить некуда: проём шириной до стольких клеток с обеих сторон закрыт
# У мест лагеря дороги для своих сцен остаются свободными: ступени и съезд горки, мосток источника, сугроб под колоколом.
KEEP = {'hill_body': lambda x, z: abs(x) > 16.5 or z < -79, 'spring_pool': lambda x, z: z > -8, 'tower_end': lambda x, z: abs(x) > 6, 'hill_gate': lambda x, z: False}
# У дорожки игрока полотно свободно, на него заходят сзади.
CUT = {f'mill_{i}': lambda x, z: (abs(x) < 3.9) & (z > -6.6) for i in range(1, 5)}
C = .4
def best(V):
    """Прямоугольник с наибольшей суммой: снаружи вещи клетки штрафуются, поэтому опора не выступает."""
    n, m = V.shape; top = (0, None); S = np.vstack([np.zeros((1, m)), V.cumsum(0)])
    for a in range(n):
        L = S[a + 1:] - S[a]; c = np.hstack([np.zeros((len(L), 1)), L.cumsum(1)]); low = np.minimum.accumulate(c, 1); g = c - low; j = g.argmax(1); r = g[np.arange(len(L)), j]; k = r.argmax()
        if r[k] > top[0]: top = (r[k], (a, a + k + 1, int(np.where(c[k, :j[k] + 1] == low[k, j[k]])[0][-1]), int(j[k])))
    return top
def fit(P, most, least, wide=3):
    """P: точки x, z. Возвращает фигуры x, z, ширина, глубина или None у круглой, поворот."""
    lo = P.min(0) - 2; n = np.ceil((P.max(0) + 2 - lo) / C).astype(int) + 1; M = np.zeros(n, bool); i = ((P - lo) / C).astype(int); M[i[:, 0], i[:, 1]] = True
    M = np.pad(M, 50); M = nd.binary_fill_holes(nd.distance_transform_edt(nd.distance_transform_edt(~M) <= wide) > wide); lo = lo - 50 * C; left = M.copy(); out = []; X, Z = [lo[k] + C * (np.arange(M.shape[k]) + .5) for k in (0, 1)]; X, Z = np.meshgrid(X, Z, indexing='ij'); mid = np.array([X.mean(), Z.mean()])
    while len(out) < most and left.any():
        V = np.where(left, 1.0, np.where(M, 0, -1.6 if wide < 9 else -5)); found = (0, None)
        for a in range(0, 90, 15):     # сетка поворачивается вокруг середины
            t = np.radians(a); r = np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]]); h = int(np.hypot(*M.shape) / 2) + 1; u = np.arange(-h, h + 1); U, W = np.meshgrid(u, u, indexing='ij'); c = np.array(M.shape) / 2 - .5
            Q = nd.map_coordinates(V, [c[0] + r[0, 0] * U + r[0, 1] * W, c[1] + r[1, 0] * U + r[1, 1] * W], order=0, cval=-1.6, mode='constant'); s, b = best(Q)
            if b and s > found[0] * 1.03:
                p = np.array([(b[0] + b[1] - 1) / 2 - h, (b[2] + b[3] - 1) / 2 - h]) * C; found = (s, (*(mid + r @ p), (b[1] - b[0]) * C, (b[3] - b[2]) * C, -a))
        D = nd.distance_transform_edt(M) * C; spots = np.argwhere((D == nd.maximum_filter(D, 5)) & (D > .6))
        for q in sorted(spots, key=lambda q: -D[tuple(q)])[:40]:
            x, z = X[tuple(q)], Z[tuple(q)]; d = np.hypot(X - x, Z - z)
            for rad in D[tuple(q)] + np.array([0, .3, .6]):
                s = V[d <= rad].sum()
                if s > found[0] * .96: found = (s, (x, z, 2 * rad, None, 0))
        if not found[1] or found[0] * C * C < least: break
        x, z, w, d, a = found[1]; out.append(found[1])
        if d is None: left &= np.hypot(X - x, Z - z) > w / 2 + .3
        else: t = np.radians(-a); px, pz = X - x, Z - z; left &= ~((abs(np.cos(t) * px + np.sin(t) * pz) <= w / 2 + .3) & (abs(-np.sin(t) * px + np.cos(t) * pz) <= d / 2 + .3))
    return out
def main():
    rows = {}; surveys = {a: firm.survey(a) for a in ('8', '1')}
    for name in WHOLE + PATCH:
        for arg, (D, near, walk, *_) in surveys.items():
            many = [m for m in D['models'] if m[0] == name]
            if name in rows: continue
            most = None
            for one in many if name in PATCH else many[:1]:     # у зверя на дорожке опора своя: берётся та вещь, сквозь которую проходят больше
                P = np.concatenate([firm.points(firm.place('m:' + n, c, s)) for n, c, s in one[3]]); body = P[(P[:, 1] >= firm.LOW - .4) & (P[:, 1] <= firm.HIGH + .6)]
                if name in PATCH:
                    i = np.clip(((body[:, [0, 2]] - (firm.X0, firm.Z0)) / firm.CELL).astype(int), 0, np.array(firm.SHAPE) - 1); body = body[(near > firm.deep(name) - .5)[i[:, 0], i[:, 1]] & nd.binary_dilation(walk, iterations=2)[i[:, 0], i[:, 1]]]
                if len(body) and (not most or len(body) > len(most[1])): most = one, body, P
            if not most: continue
            one, body, P = most; o, R, k = np.array(one[1][:3]), np.array(one[1][3:]).reshape(3, 3), one[2]
            Q, All = (body - o) @ R, (P - o) @ R
            if name in CUT: Q = Q[~CUT[name](Q[:, 0] / k, Q[:, 2] / k)]
            lab, n = nd.label(*(lambda b: (b, np.ones((3, 3))))(raster(Q))); rows[name] = []
            for g in range(1, n + 1):
                part = Q if name in HOLLOW else Q[pick(Q, lab) == g]
                if name in HOLLOW and g > 1: break
                for x, z, w, d, a in fit(part[:, [0, 2]], 9 if name in HOLLOW else 6 if name in WHOLE else 3, 1.2 if name not in WHOLE else 2, HOLLOW.get(name, 3)):
                    if name in KEEP and not KEEP[name](x, z): continue
                    t = np.radians(-a); px, pz = All[:, 0] - x, All[:, 2] - z; inside = np.hypot(px, pz) <= w / 2 if d is None else (abs(np.cos(t) * px + np.sin(t) * pz) <= w / 2) & (abs(-np.sin(t) * px + np.cos(t) * pz) <= d / 2)
                    high = min(np.percentile(All[inside, 1], 92), 12) if inside.any() else 4; rows[name].append([x / k, z / k, w / k, max(high, 3.3) / k] + ([] if d is None else [d / k] + ([a] if a else [])))
    text = '--!strict\n-- Опоры крупных вещей лагеря в мерках модели: x, z, ширина, высота, глубина, поворот в градусах. Без глубины круглая.\n-- Файл пишет tools/models/solids.py по сеткам самих вещей, руками не правится.\nlocal list: { [string]: { { number } } } = {\n'
    for n, l in rows.items():
        if l: text += f'\t{n} = {{\n' + ''.join('\t\t{ ' + ', '.join(f'{v:.2f}'.rstrip('0').rstrip('.') for v in s) + ' },\n' for s in l) + '\t},\n'; print(n, len(l))
    (root / 'src/client/Solids.luau').write_text(text + '}\nreturn list\n')
def kit(name):
    """Набор построек лагеря прямо из лепки, без сцены: solids.py kit_trek. Нужны out/models/<набор>.skin.json и out/parts.txt (RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh tools/models/parts.luau > out/parts.txt)."""
    import json, re
    kits = json.loads((root / f'out/models/{name}.skin.json').read_text()); at = {}
    for l in (root / 'out/parts.txt').read_text().replace("\\n", '\n').split('\n'):
        f = re.sub(r"^.*\['", '', l).split()
        if len(f) >= 8 and f[0] in kits: at[f[0], f[1]] = np.array([float(re.sub(r"[^\d.e-].*", '', v)) for v in f[2:8]])
    path = root / 'src/client/Solids.luau'; text = path.read_text()
    for n in [n for n in KITS[name] if n in kits]:
        P = np.concatenate([(lambda v, c: np.concatenate([v[a] * (1 - u - w) + v[b] * u + v[d] * w for u, w in GRID for a, b, d in [(slice(0, None, 3), slice(1, None, 3), slice(2, None, 3))]]) * c[3:] + c[:3])(np.array(m['p']).reshape(-1, 3), at[n, q]) for q, m in kits[n].items() if (n, q) in at])
        low = P[(P[:, 1] >= 1.4) & (P[:, 1] <= 6)]; rows = []
        for x, z, w, d, a in fit(low[:, [0, 2]], 6, 2):
            t = np.radians(-a); px, pz = P[:, 0] - x, P[:, 2] - z; inside = np.hypot(px, pz) <= w / 2 if d is None else (abs(np.cos(t) * px + np.sin(t) * pz) <= w / 2) & (abs(-np.sin(t) * px + np.cos(t) * pz) <= d / 2)
            rows.append([x, z, w, max(min(np.percentile(P[inside, 1], 92), 14), 3.3)] + ([] if d is None else [d] + ([a] if a else [])))
        new = f'\t{n} = {{\n' + ''.join('\t\t{ ' + ', '.join(f'{v:.2f}'.rstrip('0').rstrip('.') for v in r) + ' },\n' for r in rows) + '\t},\n'; print(n, len(rows))
        text = re.sub(rf'\t{n} = \{{\n(?:\t\t.*\n)*\t\}},\n', '', text); text = text.replace('\n}\nreturn list', '\n' + new.rstrip('\n') + '\n}\nreturn list') if rows else text
    path.write_text(text)
KITS = {'kit_trek': [f'{n}_{i}' for n in ('stove', 'trail', 'home', 'kettle', 'horn', 'scope', 'stand') for i in (1, 2, 3)]}
GRID = [(u / 6, w / 6) for u in range(7) for w in range(7 - u)]
def grid(Q): lo = Q[:, [0, 2]].min(0); return lo, ((Q[:, [0, 2]] - lo) / .8).astype(int)
def raster(Q): lo, i = grid(Q); m = np.zeros(i.max(0) + 1, bool); m[i[:, 0], i[:, 1]] = True; return m
def pick(Q, lab): lo, i = grid(Q); return lab[i[:, 0], i[:, 1]]
kit(sys.argv[1]) if len(sys.argv) > 1 else main()
