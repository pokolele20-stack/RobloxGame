"""Числа сцены спасения на каждом кадре: python3 -I tools/promo/trailer/save.py <клип> [кадр-кадр]
Клип пишет clip.sh save:<мир>, сетки берутся из out/models. Без кадров печатает худшее по каждому правилу и норму, с кадрами все числа этих кадров.
python3 -I tools/promo/trailer/save.py top <модель> <рост>: точки верха тела для таблицы KIND в src/client/Foes.luau (в мерках земли верха нет)."""
import json, pathlib, re, sys
import numpy as np
from scipy.spatial import cKDTree
PALM = {s: (f'Arm{s}3', f'Fingers{s}', f'Fingers{s}2') for s in 'LR'}; LIMB = {'ArmL3': PALM['L'], 'ArmR3': PALM['R'], 'LegL3': ('LegL3',), 'LegR3': ('LegR3',)}
CUTS = (.8, 5.42); STILL = (3.05, 3.085, 3.135) # склейки с перестановкой Бо и намеренный стоп-кадр: скорость там не сравнивается
memo = {}
def mesh(m): # имена костей, сгибы, вершины без повторов, их кости и веса, нормали, главная кость
    if m not in memo:
        d = json.load(open(f'out/models/{m}.skin.json')); q = lambda k, n: np.concatenate([np.array(v[k], float).reshape(-1, n) for v in d['meshes'].values()])
        P, N, J, W = q('p', 3), q('n', 3), q('b', 4).astype(int), q('w', 4)
        _, u, inv = np.unique(np.round(np.c_[P, J[:, :2]], 3), axis=0, return_index=True, return_inverse=True); S = np.zeros((len(u), 3)); np.add.at(S, inv.ravel(), N)
        names = list(d['bones']); memo[m] = names, np.array([d['bones'][n] for n in names]), P[u], J[u], W[u] / np.maximum(W[u].sum(1, keepdims=True), 1e-6), S, J[u][np.arange(len(u)), W[u].argmax(1)]
    return memo[m]
def pose(m, bones, k):
    names, B, P, J, W, N, top = mesh(m); C = np.array([bones.get(n, [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]) for n in names]); A = C[:, 3:].reshape(-1, 3, 3)
    V = sum(W[:, j:j + 1] * (np.einsum('nij,nj->ni', A[J[:, j]], (P - B[J[:, j]]) * k) + C[J[:, j], :3]) for j in range(J.shape[1])); N = np.einsum('nij,nj->ni', A[top], N)
    return V, N / np.maximum(np.linalg.norm(N, axis=1)[:, None], 1e-6)
def road(V): # высота над полотном, src/client/Path.luau
    d = -190 - V[:, 2]; k = np.clip((d - 150) / 400, 0, 1); return V[:, 1] - (np.sin(d / 240 + .6) * 9 + np.sin(d / 97) * 2.5) * k
def depth(V, Q, N): # зазор до поверхности, внутри минус: знак по нормалям четырёх ближних вершин
    d, i = cKDTree(Q).query(V, k=4); w = 1 / np.maximum(d, 1e-3); return (np.einsum('nki,nki->nk', V[:, None] - Q[i], N[i]) * w).sum(1) / w.sum(1)
def tops(m, H):
    names, B, P, J, W, N, top = mesh(m); s = pathlib.Path('src/shared/Ground.luau').read_text(); line = s[s.index(f'\t{m} ='):].split('\n')[0]; d = json.load(open(f'assets/models/{m}.json')); k = H / (d.get('core') or d['size'])[1]
    D = np.random.default_rng(1).normal(size=(600, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; out = []
    for i, b in enumerate(names):
        Q = P[top == i] - B[i]; x = re.search(r'[{,]' + b + r'=\{(\{.*?\})\}', line); have = [[float(v) for v in y.split(',')] for y in re.findall(r'\{([^{}]*)\}', x[1])] if x else [[0, 0, 0]]; new = []
        while len(Q) and len(new) < 6:
            gap = (D @ Q.T).max(1) - (D @ np.array(have + new).T).max(1); j = gap.argmax()
            if gap[j] * k < .5: break
            new.append(Q[(Q @ D[j]).argmax()].round(2).tolist())
        if new: out.append(f'{b} = {{ ' + ', '.join('V(%g, %g, %g)' % tuple(p) for p in new) + ' }')
    print('top = { ' + ', '.join(out) + ' },')
if sys.argv[1] == 'top': tops(sys.argv[2], float(sys.argv[3])); sys.exit()
F = [json.loads(l) for l in open(f'out/trailer/{sys.argv[1]}.jsonl')]; pick = [int(x) for x in sys.argv[2].split('-')] if len(sys.argv) > 2 else None
ids, parts, worst, last, hist = {}, {}, {}, {}, []
FOES = pathlib.Path('src/client/Foes.luau').read_text() # рядом бывают и великаны крупнее хранителя
guard = max(((a[3], a[1][2:]) for a in F[0]['ad'] if a[1][:2] == 's:' and a[1] != 's:big_bo' and a[1][:5] != 's:bo_' and '\n\t' + a[1][2:] + ' = {' in FOES))[1] if F else ''
scale = max(a[3] for a in F[0]['ad'] if a[1] == 's:' + guard); H = scale * (lambda d: (d.get('core') or d['size'])[1])(json.load(open(f'assets/models/{guard}.json')))
# Чем и когда Бо касается хранителя (src/client/BoWays.luau): по умолчанию ладонь до конца стоп-кадра, таран плечом, хват до броска, подбивка двумя ладонями.
WAY = {'crystal_dimetrodon': ('Shoulder', 3.05, 3.13), 'dune_ammit': ('Shoulder', 3.05, 3.13), 'yeti_king': ('Arm', 3.05, 3.83), 'candy_kraken': ('Arm', 3.05, 3.83), 'toxic_hydra': ('Arm', 3.43, 3.56), 'void_tarasque': ('Arm', 3.43, 3.56)}
# Из Foes: когда кончается последний полёт (дальше хранитель лежит, а не висит) и что ему можно погрузить в снег.
kind = re.search(r'\n\t' + guard + r' = \{(.*?)\n\t\},', pathlib.Path('src/client/Foes.luau').read_text(), re.S)[1]
LAND = float(re.findall(r'\{ [\d.]+, ([\d.]+), [\d.]+ \}', re.search(r'arcs = (.*)', kind)[1])[-1]) + .1; sink = re.search(r'sink = \{(.*?)\}', kind); SINK = max(map(float, re.findall(r'= ([\d.]+)', sink[1]))) if sink else 0
HOLD = 5 # столько вершин сетки должно быть ближе stud к дороге: на одной зверь стоит, как на гвозде
SHOULDER = [('SnowL', 'ArmL1', 'ArmL2'), ('SnowR', 'ArmR1', 'ArmR2')]
RULE = {'Бо под дорогой': 1.44, f'{guard} под дорогой': (.03 + SINK) * H, f'{guard} висит над дорогой': .5, f'{guard} лёжа: туловище над дорогой': 2, f'{guard} лёжа: мало опоры, не хватает точек до {HOLD}': 0, 'камера внутри или ближе 6 к Бо': 0, f'камера ближе 6 к {guard}': 0, 'касание снаружи тела': 1 if guard == 'candy_kraken' else .5, 'касание внутри тела': 3 if guard in ('yeti_king', 'candy_kraken') else 1.5, 'Бо сквозь игрока': 0, 'Бо сквозь сани': .3, 'Бо сквозь упряжку': .3}
for i, f in enumerate(F):
    t = (i + 1) / 60; row = {}
    def note(k, v, where=''):
        row[k] = round(float(v), 2)
        if k not in worst or v > worst[k][0]: worst[k] = (float(v), i, where)
    for a in f['ad']:
        if a[1][:2] == 's:': ids[a[0]] = (a[1][2:], a[3])
        elif a[1] == 'h' or a[1][:6] == 'm:sled': parts[a[0]] = [a[1], np.array(a[2]), np.array(a[3])]
    for r in f['rm']: ids.pop(r, None); parts.pop(r, None)
    now = [(*ids[m[0]], m[1]) for m in f['mv'] if m[0] in ids and isinstance(m[1], dict)]
    for m in f['mv']:
        if m[0] in parts and not isinstance(m[1], dict): parts[m[0]][1] = np.array(m[1])
    bo = next((x for x in now if x[0] == 'big_bo'), None)
    if not bo: continue
    names, *_, top = mesh('big_bo'); V, _ = pose('big_bo', bo[2], bo[1]); bone = lambda j: names[top[j]]; group = lambda g: np.isin(top, [names.index(x) for x in g]); eye = np.array(f['c'][:3]); h = road(V)
    note('Бо под дорогой', -h.min(), bone(h.argmin())); note('камера внутри или ближе 6 к Бо', 6 - np.linalg.norm(V - eye, axis=1).min())
    for b, g in LIMB.items(): # скользят ли точки, которые на дороге и в этом кадре, и в прошлом
        k = np.where(group(g))[0]
        if b in last and not any(abs(t - c) < .04 for c in CUTS):
            low = (h[k] < .35) & (last[b][1] < .35)
            if low.sum() > 2: note('скользит ' + b, np.percentile(np.linalg.norm((V[k] - last[b][0])[low][:, [0, 2]], axis=1), 30))
        last[b] = V[k], h[k]
    cloud = {'Бо': (V[::7], [bone(j) for j in range(0, len(V), 7)])}
    for m, k, c in now:
        if m[:3] in ('big', 'bo_'): continue
        Q, N = pose(m, c, k); mine = m == guard and k == scale
        if mine:
            hq = road(Q); gn, *_, gt = mesh(m); note(f'{guard} под дорогой', -hq.min(), gn[gt[hq.argmin()]]); 
            if LAND < t < 5.4: note(f'{guard} висит над дорогой', hq.min())
            if LAND + .1 < t < 4.8: note(f'{guard} лёжа: туловище над дорогой', hq[np.isin(gt, [gn.index('Body'), gn.index('Chest') if 'Chest' in gn else 0])].min()); note(f'{guard} лёжа: мало опоры, не хватает точек до {HOLD}', HOLD - (hq < 1).sum())
            note(f'камера ближе 6 к {guard}', 6 - np.linalg.norm(Q - eye, axis=1).min()); cloud[guard] = (Q[::7], [gn[x] for x in gt[::7]])
            kind, a, b = WAY.get(guard, ('Arm', 3.05, 3.13))
            if a < t < b: s = min((depth(V[group(g)], Q, N).min() for g in (PALM.values() if kind == 'Arm' else SHOULDER)), key=abs); note('касание снаружи тела', s); note('касание внутри тела', -s) # сцена бывает зеркальной: сторона та, что ближе
        near = ((V > Q.min(0) - .5) & (V < Q.max(0) + .5)).all(1)
        if near.any(): s = depth(V[near], Q, N); note(f'Бо касается {guard} глубиной' if mine else 'Бо сквозь упряжку', -s.min(), bone(np.where(near)[0][s.argmin()]))
    for name, c, z in parts.values():
        if name == 'h': d = np.linalg.norm(V - c[:3], axis=1) - max(z) / 2; note('Бо сквозь игрока', -d.min(), bone(d.argmin()))
        elif name.endswith('/Body__Skin'): d = (z / 2 - np.abs((V - c[:3]) @ c[3:].reshape(3, 3))).min(1); note('Бо сквозь сани', d.max(), bone(d.argmax()))
    hist = (hist + [cloud])[-4:]
    for c in CUTS: # первый шаг нового плана против следующего: пружина или локоть, не забывшие прошлый план, дёрнулись бы здесь
        if 2.5 / 60 < t - c < 3.5 / 60 and all(x.keys() == cloud.keys() for x in hist[-3:]):
            s = [np.linalg.norm(hist[j + 1]['Бо'][0] - hist[j]['Бо'][0], axis=1) for j in (-3, -2)]; e = s[0] - 1.8 * s[1]; note('рывок Бо после склейки', e.max(), cloud['Бо'][1][e.argmax()])
    if len(hist) == 4 and all(x.keys() == cloud.keys() for x in hist) and not any(abs(t - 1 / 60 - c) < .04 for c in CUTS + STILL):
        for k in cloud: # шаг точки против соседних кадров: больше чем в 1,8 раза длиннее обоих, это рывок
            s = [np.linalg.norm(hist[j + 1][k][0] - hist[j][k][0], axis=1) for j in range(3)]; e = s[1] - 1.8 * np.maximum(s[0], s[2]); note('рывок ' + k, e.max(), cloud[k][1][e.argmax()])
    if pick and pick[0] <= i <= pick[1]: print(i, round(t, 3), row)
if not pick:
    for k, (v, i, where) in worst.items():
        norm = RULE.get(k, .3 if k[:3] == 'ско' else 1.5 if k[:3] == 'рыв' else None); print('  ' if norm is None or v <= norm else '! ', f'{k}: {v:.2f}' + ('' if norm is None else f' при норме {norm:.2f}') + f', кадр {i} ({(i + 1) / 60:.2f} с) {where}')
