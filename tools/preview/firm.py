"""Сверяет видимое лагеря с опорами: сквозь что крупное можно пройти и где опора стоит на пустом месте.
Запуск: bash tools/preview/shoot.sh firm:8 firm:1 && python3 -I tools/preview/firm.py 8 1. Нужны out/preview/{geo,kits}.json.
Клетка в полстуда. Тело игрока занимает высоты от колена до головы: ниже он перешагивает, выше проходит под вещью."""
import json, sys, pathlib, collections, numpy as np
from scipy import ndimage as nd
root = pathlib.Path(__file__).resolve().parents[2]; pre = root / 'out/preview'
KITS, GEO = json.loads((pre / 'kits.json').read_text()), json.loads((pre / 'geo.json').read_text())
CELL, LOW, HIGH = .5, 2.6, 5.4     # над снегом: колено на настиле и на дороге чуть выше
X0, Z0, X1, Z1 = -380, -200, 380, 390; SHAPE = (int((X1 - X0) / CELL), int((Z1 - Z0) / CELL))
DEEP, EMPTY = 1.5, 2.75     # на сколько можно войти в вещь; на сколько опора шире видимого
TREES = 7.0     # ветки у ёлки мягкие, твёрдый ствол
AWAY = {'spring_bamboo', 'doze_bear', 'doze_cap', 'doze_basket', 'spring_capy', 'tower_cart', 'yard_ball', 'деталь b'}     # живое и то, что ждёт своей сцены в начале координат
box = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]); QUADS = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
BOX = np.concatenate([box[[q[0], q[1], q[2], q[0], q[2], q[3]]] for q in QUADS])
ring = [(np.cos(a) / 2, np.sin(a) / 2) for a in np.linspace(0, 2 * np.pi, 25)]
CYL = np.array([p for (a, b), (c, d) in zip(ring, ring[1:]) for p in ((-.5, a, b), (.5, a, b), (.5, c, d), (-.5, a, b), (.5, c, d), (-.5, c, d), (-.5, 0, 0), (-.5, a, b), (-.5, c, d), (.5, 0, 0), (.5, a, b), (.5, c, d))])
def tris(kind):
    """Треугольники вещи: сетка набора в своих мерках, остальное в единичном кубе."""
    if kind[1:2] == ':':
        n, m = kind[2:].split('/')
        if n in KITS and m in KITS[n]['m']: return np.array(KITS[n]['m'][m]['p'], float).reshape(-1, 3), True
        if f'{n}/{m}' in GEO: return np.array(GEO[f'{n}/{m}'], float).reshape(-1, 3), False
        return None, False
    return (CYL if kind == 'c' else BOX), False
def place(kind, c, size):
    V, real = tris(kind)
    if V is None: return None
    if real: V = V - (V.min(0) + V.max(0)) / 2
    k = np.array(size) / np.maximum(V.max(0) - V.min(0), 1e-6); R = np.array(c[3:]).reshape(3, 3)
    return ((V * k) @ R.T + np.array(c[:3])).reshape(-1, 3, 3)
def points(T):
    """Точки по треугольникам чаще клетки."""
    out = []; e = np.maximum(np.linalg.norm(T[:, 1] - T[:, 0], axis=1), np.linalg.norm(T[:, 2] - T[:, 0], axis=1)); n = np.minimum(np.ceil(e / .35).astype(int) + 1, 400)
    for k in np.unique(n):
        t = T[n == k]; u, v = np.meshgrid(np.linspace(0, 1, k + 1), np.linspace(0, 1, k + 1)); w = u + v <= 1.0001; u, v = u[w], v[w]
        for part in np.array_split(t, max(1, len(t) * len(u) // 2_000_000)): out.append((part[:, None, 0] + (part[:, None, 1] - part[:, None, 0]) * u[None, :, None] + (part[:, None, 2] - part[:, None, 0]) * v[None, :, None]).reshape(-1, 3))
    return np.concatenate(out)
def cells(P):
    i = ((P[:, [0, 2]] - (X0, Z0)) / CELL).astype(int); ok = (i >= 0).all(1) & (i < SHAPE).all(1); return i[ok]
def mask(P): m = np.zeros(SHAPE, bool); i = cells(P); m[i[:, 0], i[:, 1]] = True; return m
def solids(D):
    """Опоры: сплошные на высоте тела, и пол, на котором стоит что угодно."""
    m = np.zeros(SHAPE, bool); who = {}
    X, Z = np.meshgrid(X0 + CELL * (np.arange(SHAPE[0]) + .5), Z0 + CELL * (np.arange(SHAPE[1]) + .5), indexing='ij')
    for shape, c, s, clear, name in D['solid']:
        if max(s) > 500 and s[1] != 100: continue     # общий пол
        edge = s[1] == 100     # стена у края лагеря
        R = np.array(c[3:]).reshape(3, 3); o = np.array(c[:3]); r = np.linalg.norm(s) / 2; a = max(0, int((o[0] - r - X0) / CELL)); b = max(0, int((o[2] - r - Z0) / CELL)); sl = np.s_[a:int((o[0] + r - X0) / CELL) + 1, b:int((o[2] + r - Z0) / CELL) + 1]
        x, z = X[sl], Z[sl]; hit = np.zeros(x.shape, bool)
        for y in np.linspace(LOW, HIGH, 5):
            q = (np.stack([x, np.full(x.shape, y), z], -1) - o) @ R
            hit |= (abs(q[..., 0]) <= s[0] / 2) & ((q[..., 1] ** 2 + q[..., 2] ** 2 <= (min(s[1], s[2]) / 2) ** 2) if shape == 'Cylinder' else (abs(q[..., 1]) <= s[1] / 2) & (abs(q[..., 2]) <= s[2] / 2))
        m[sl] |= hit
        if clear >= 1 and not edge and hit.any(): who.setdefault(name, np.zeros(SHAPE, bool))[sl] |= hit
    return m, who
def groups(m, least): lab, n = nd.label(m, np.ones((3, 3))); return [(i + 1, k) for i, k in enumerate(np.bincount(lab.ravel())[1:]) if k >= least], lab
def world(lab, i): c = np.argwhere(lab == i).mean(0) * CELL + (X0, Z0); return f'({c[0]:.0f} {c[1]:.0f})'
# Проходимое нарочно: сугроб горки и трамплин, лунка (к ней не подпускает само озеро), ткань флага, мосток источника, задняя рама дорожки (по ней на полотно заходят), конец доски указателя.
FREE = {'mill_1', 'mill_2', 'mill_3', 'mill_4', 'spring_pool', 'hill_drift', 'hill_gate', 'hill_body', 'lake_hole', 'lake_rod', 'flag', 'sign', 'tower_end'}
BONES = [(-114, -192, -58, -138), (72, -178, 90, -142)]     # медведь Бо и спящий йети: они со скелетом, их сеток в списке нет
def survey(arg):
    """Что видно, где опоры, докуда доходит игрок."""
    D = json.loads((pre / f'firm{arg}.json').read_text())[0]; hard, who = solids(D); near = nd.distance_transform_edt(~hard) * CELL
    lab, _ = nd.label(~nd.binary_dilation(hard, iterations=1)); walk = nd.binary_dilation(lab == lab[int(-X0 / CELL), int((60 - Z0) / CELL)], iterations=2)     # куда доходит тело
    seen = np.zeros(SHAPE, bool); by = collections.defaultdict(lambda: np.zeros(SHAPE, bool)); lost = set()
    for p in D['parts']:
        kind = p[0]
        if kind not in ('b', 'c', 'w', 'k', 'o') and kind[1:2] not in ':' or kind[:2] == 's:' or p[4] >= .95: continue
        T = place(kind, p[1], p[2])
        if T is None: lost.add(kind); continue
        T = T[(T[..., 1].max(1) >= 1.5) & (T[..., 1].min(1) <= 9)]
        if not len(T): continue
        P = points(T); seen |= mask(P[(P[:, 1] >= 1.5) & (P[:, 1] <= 9)])     # для пустых мест годится и то, что ниже колена
        by[kind[2:].split('/')[0] if kind[1:2] == ':' else 'деталь ' + kind] |= mask(P[(P[:, 1] >= LOW) & (P[:, 1] <= HIGH)])
    for a, b, c, d in BONES: seen[int((a - X0) / CELL):int((c - X0) / CELL), int((b - Z0) / CELL):int((d - Z0) / CELL)] = True
    return D, near, walk, seen, by, who, lost
def deep(name): return TREES if name in ('snow_a', 'snow_c') else DEEP
def main():
    bad = 0
    for arg in sys.argv[1:]:
        D, near, walk, seen, by, who, lost = survey(arg); full = nd.binary_fill_holes(nd.binary_closing(seen, np.ones((3, 3)), 2)); far = nd.distance_transform_edt(~full) * CELL
        print(f'== firm:{arg}: опор {len(D["solid"])}, без сетки {sorted(lost)[:6]}')
        for name, m in sorted(by.items()):
            if name in AWAY | FREE: continue
            hole = m & walk & (near > deep(name)); g, lab = groups(nd.binary_dilation(hole, iterations=1), 14)
            if g: bad += len(g); print(f'  сквозь {name}: мест {len(g)}, до опоры {near[hole].max():.1f}', ', '.join(f'{world(lab, i)} {k * CELL ** 2:.0f}' for i, k in sorted(g, key=lambda x: -x[1])[:7]))
        for name, m in sorted(who.items()):
            g, lab = groups(m & (far > EMPTY) & nd.binary_dilation(walk, iterations=1), 4)
            if g: bad += len(g); print(f'  пусто в {name}: мест {len(g)}', ', '.join(f'{world(lab, i)} {k * CELL ** 2:.0f} до вещи {far[lab == i].max():.1f}' for i, k in sorted(g, key=lambda x: -x[1])[:12]))
    print('всего замечаний', bad)
if __name__ == '__main__': main()
