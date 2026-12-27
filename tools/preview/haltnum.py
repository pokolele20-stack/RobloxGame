"""Числа остановки саней: haltnum.py запись ... Запись делает SCENE=halt strip.sh. Худшее значение и секунда от поимки.
Ход саней, опоры, ладони на бортах, повороты суставов, неподвижность, проход тела сквозь сани и седоков, снег, камера."""
import json, sys, numpy as np
from scipy.spatial import ConvexHull
sys.path.insert(0, 'out')
T, STOP = .46, 1.31
W0RLD = int(sys.argv[1].split('_')[1]); ID = 'yeti_king forest_leshy crystal_dimetrodon dune_ammit candy_kraken inferno_dragon toxic_hydra void_tarasque'.split()[W0RLD - 1] # записи одного вызова из одного мира
SK = json.load(open(f'out/models/{ID}.skin.json')); N = list(SK['bones']); H = {k: np.array(v) for k, v in SK['bones'].items()}
m = SK['meshes']['Skin']; P = np.array(m['p']).reshape(-1, 3); B = np.array(m['b']).reshape(-1, 4); W = np.array(m['w']).reshape(-1, 4)
u = np.unique((P * 20).round().astype(int), axis=0, return_index=True)[1]; P, B, W = P[u], B[u], W[u] / W[u].sum(1, keepdims=True)
main = np.array(N)[B[np.arange(len(P)), W.argmax(1)]]
def cf(c): c = np.array(c, float); return c[:3], c[3:].reshape(3, 3)
def ang(a, b): return np.arccos(np.clip((np.trace(a.T @ b) - 1) / 2, -1, 1))
TRI0 = np.arange(len(np.array(m['p'])) // 3).reshape(-1, 3); P0 = np.array(m['p']).reshape(-1, 3); B0 = np.array(m['b']).reshape(-1, 4); W0 = np.array(m['w'], float).reshape(-1, 4); W0 /= W0.sum(1, keepdims=True)
def pose(b, S, P, B, W):
    X = np.zeros_like(P)
    for j in range(4):
        for i in np.unique(B[:, j]):
            k = (B[:, j] == i) & (W[:, j] > 0)
            if k.any(): p, R = b[N[i]][0]; X[k] += W[k, j:j + 1] * (((P[k] - H[N[i]]) * S) @ R.T + p)
    return X
def inside(c, T):  # глубина точек c в сетке T, 0 снаружи
    a, b, d = (T[None, :, i] - c[:, None] for i in range(3)); la, lb, ld = (np.linalg.norm(x, axis=2) for x in (a, b, d))
    w = 2 * np.arctan2((a * np.cross(b, d)).sum(2), la * lb * ld + (a * b).sum(2) * ld + (b * d).sum(2) * la + (d * a).sum(2) * lb).sum(1) / 4 / np.pi
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); l = np.linalg.norm(n, axis=1); n = n / np.maximum(l, 1e-9)[:, None]
    near = np.minimum(np.minimum(la, lb), ld); face = abs((a * n[None]).sum(2)); face = np.where(near < 2.5, np.maximum(face, 0), near)
    return np.where(abs(w) > .5, face.min(1), 0)
def depth(q, eq): return -(q @ eq[:, :3].T + eq[:, 3]).max(1)
try:
    import fit; CL = {k: (lambda c: c[np.unique((c * 2.5).round().astype(int), axis=0, return_index=True)[1]])(fit.cloud(k)) for k in fit.D}
except Exception: CL = {}
def run(name):
    L = [json.loads(x) for x in open(f'out/trailer/{name}.jsonl')]; F = [f for f in L if 'halt' in f]; n0 = next(i for i, f in enumerate(F) if f['halt']['t'] >= 0); F = F[max(0, n0 - 2):]; fps = F[0]['d']; sled = name.split('_')[2]
    w = {}
    def worst(key, v, t):
        if key not in w or v > w[key][0]: w[key] = (float(v), t)
    V, prev, still, back = [], None, 0, {}
    for nf, f in enumerate(F):
        h = f['halt']; t = round(h['t'], 3); s0, sR = cf(h['sled']); S = h['scale']; b = {k: (cf(v[0]), v[1]) for k, v in h['bones'].items()}
        X = pose(b, S, P, B, W)
        road = -9e9 if 'q' not in f else f['y']; low = X[:, 1] - road; q = (X - s0) @ sR
        for part in set(main):
            if t > .1 and ID == 'yeti_king': worst('под дорогой ' + part, -(low[main == part].min()), t)
        # седоки: коробки тела
        for i, who in enumerate(h['body'] or []):
            for nm, (c, size) in who.items():
                p, R = cf(c); d = (np.array(size) / 2 - abs((X - p) @ R)).min(1); k = d.argmax(); 
                if t > T: worst(f'в седока {i} телом {main[k]}', d[k], t)
        # сани: точки поверхности внутри выпуклых кусков хранителя
        if sled in CL and t > T and (len(F) < 120 or nf % 4 == 0):
            T0 = ((pose(b, S, P0, B0, W0) - s0) @ sR)[TRI0]; name0 = np.array(N)[B0[TRI0[:, 0], W0[TRI0[:, 0]].argmax(1)]]
            for part in set(name0):
                K = T0[name0 == part]; c = CL[sled]; c = c[(c > K.min((0, 1))).all(1) & (c < K.max((0, 1))).all(1)]
                if len(c): worst('в сани ' + part, inside(c, K).max(), t)
        if t > .1 and ID != 'yeti_king': worst('под дорогой ' + h['low'][1], -h['low'][0], t)
        if prev:
            h0, b0, t0, s00 = prev; v = (s00[2] - s0[2]) * fps; V.append((t, v))
            mx = 0
            for k, ((p, R), up) in b.items():
                r = R if not up else b[up][0][1].T @ R; r0 = b0[k][0][1] if not up else b0[up][0][1].T @ b0[k][0][1]; a = ang(r0, r); mx = max(mx, a); (worst('сустав за кадр ' + k, a * fps / 30, t) if t >= 0 else None)
            still = 0 if mx > .002 else still + 1 / fps; worst('замер, с', still, t)
            for k in ('Chest' if 'Chest' in b else 'Body', 'Head', 'ArmL1', 'ArmR1'):
                if k not in b: continue # дрожь: сдвинулся и через кадр вернулся
                p, p0 = b[k][0][0], b0[k][0][0]; o = np.array([0, 0, 1.]) * (s0[2] - s00[2]); s = p - p0 - o; a = back.get(k, s * 0); d0 = np.dot(a, s)
                if d0 < 0 and t > .6: worst('дрожь ' + k, min(np.linalg.norm(a), -d0 / max(np.linalg.norm(a), 1e-6)), t)
                back[k] = s
            for k in ('LegL', 'LegR'):
                if k not in h['feet'] or ID != 'yeti_king': continue
                c, l, sole = h['feet'][k]; c0, l0, sole0 = h0['feet'][k]
                if t > STOP + .22 and l < .12 and l0 < .12: worst('юз стоячей стопы ' + k, np.hypot(c[0] - c0[0], c[2] - c0[2]), t)
                if t > STOP + .75 and l <= min(h['feet'][q][1] for q in ('LegL', 'LegR')) + 1e-6: worst('опорная стопа над дорогой', l, t)
                if t > 1: worst('стопа под дорогой ' + k, -l, t)
            tc = h.get('touch') or {}; tc0 = h0.get('touch') or {}
            for k in tc:
                gap, *q, road = tc[k]; worst(('опора от дороги ' if road else 'хватка от саней ') + k, abs(gap), t)
            if ID == 'yeti_king':
                for k in ('ArmL3', 'ArmR3'):
                    p, R = b[k][0]; g = (p - s0) @ sR; p0, R0 = b0[k][0]; g0 = (p0 - s00) @ cf(h0['sled'])[1]
                    if t > .6 and t < 3.2: worst('ладонь едет по борту ' + k, np.linalg.norm(g - g0), t)
        cam = np.array(f['c'][:3]); worst('камера ближе к телу, минус studs', -np.linalg.norm(X - cam, axis=1).min(), t)
        if prev: t > .05 and worst('камера за кадр', np.linalg.norm(cam - pc) * fps / 30, t)
        pc = cam; prev = (h, b, t, s0)
    print(f'== {name}, {fps} к/с, {len(F)} кадров'); print('скорость саней:', ' '.join(f'{v:.0f}' for _, v in V[:50])); d = [abs(V[i + 1][1] - V[i][1]) for i in range(len(V) - 1)]; print('самый большой скачок скорости за кадр после хватки: %.1f' % max(d[i] for i in range(len(d)) if V[i][0] > T - .02))
    g = {}
    for k, (v, t) in w.items():
        if k.startswith('сустав') : g.setdefault('сустав за кадр', []).append((v, k.split()[-1], t))
        elif k.startswith('под дорогой'): g.setdefault('под дорогой', []).append((v, k.split()[-1], t))
        elif v > -90: print(f'  {k}: {v:.2f} на {t}')
    for k, l in g.items(): print(f'  {k}:', ', '.join(f'{b} {a:.2f} на {c}' for a, b, c in sorted(l, reverse=True)[:7]))
for n in sys.argv[1:]: run(n)
