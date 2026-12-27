"""Каюр спрыгивает, в числах: python3 tools/preview/bailnum.py <запись> [...] (out/trailer/<запись>.jsonl, пишет strip.sh со SCENE=pair pair:bail_...).
Зазор кистей и стоп до саней, тело сквозь сани, ускорение в полёте, высота над снегом, скорость суставов, застывшая поза, рывки камеры."""
import json, sys, numpy as np
kits = json.load(open('out/preview/kits.json')); rng = np.random.default_rng(1)
UP = {'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso', 'LeftUpperArm': 'UpperTorso', 'RightUpperArm': 'UpperTorso', 'LeftLowerArm': 'LeftUpperArm', 'RightLowerArm': 'RightUpperArm', 'LeftUpperLeg': 'LowerTorso', 'RightUpperLeg': 'LowerTorso',
      'LeftLowerLeg': 'LeftUpperLeg', 'RightLowerLeg': 'RightUpperLeg', 'Left Arm': 'Torso', 'Right Arm': 'Torso', 'Left Leg': 'Torso', 'Right Leg': 'Torso'}
def M(c): return np.array(c[3:12]).reshape(3, 3), np.array(c[:3])
def turn(a): return np.arccos(np.clip((np.trace(a) - 1) / 2, -1, 1))
for name in sys.argv[1:]:
    obj, F, cloud, dt = {}, [], None, 1 / 30
    for l in open(f'out/trailer/{name}.jsonl'):
        f = json.loads(l)
        for a in f.get('ad', []): obj[a[0]] = list(a)
        for m in f.get('mv', []):
            if isinstance(m[1], list) and m[0] in obj: obj[m[0]][2] = m[1]
        p = f.get('p')
        if not p or not p.get('sled') or not isinstance(p.get('list'), list): continue
        p['cam'] = f['c']; F.append(p)
        if cloud is None and len(F) == 3:
            R, c = M(p['sled']); P = []
            for a in obj.values():
                if not str(a[1]).startswith('m:sled_') or np.linalg.norm(np.array(a[2][:3]) - c) > 14: continue
                r, o = M(a[2]); n, m = a[1][2:].split('/')
                v = (np.array(kits[n]['m'][m]['p']).reshape(-1, 3) * np.array(a[3]) @ r.T + o - c) @ R; t = v.reshape(-1, 3, 3)
                k = np.maximum(3, (np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) * 120).astype(int)); i = np.repeat(np.arange(len(t)), k)
                u = rng.random((len(i), 2)); z = u.sum(1) > 1; u[z] = 1 - u[z]
                P.append(t[i, 0] + u[:, :1] * (t[i, 1] - t[i, 0]) + u[:, 1:] * (t[i, 2] - t[i, 0]))
            cloud = np.concatenate(P)
    dt = F[-1]['t'] / (len(F) - 1) if len(F) > 1 else dt
    T = [p['t'] for p in F]; S = [p.get('clock', p['t']) for p in F]; B = [{x[0]: (*M(x[1]), np.array(x[2])) for x in p['list']} for p in F]
    def low(i): return min(o[1] - np.abs(r[1]) @ s / 2 for r, o, s in B[i].values()) - F[i]['road']
    lows = [low(i) for i in range(len(F))]; Y = [p['root'][1] - p['road'] for p in F]
    print(f'== {name}: {len(F)} кадров, {T[-1]:.2f} с на экране, {S[-1]:.2f} с по часам сцены')
    # на санях
    off = next((i for i in range(len(F)) if S[i] >= (0.9 if 'clock' in F[0] else 0.68)), 0); rows, worst, deep = [], (0, '', 0), []
    for i in range(off):
        R, c = M(F[i]['sled']); near = {}
        for n, (r, o, s) in B[i].items():
            q = ((cloud @ R.T + c) - o) @ r; h = s / 2; inn = (h - np.abs(q)).min(1); d = max(0, inn.max())
            if i > 2 and d > worst[0]: worst = (d, n, S[i])
            if i > 2 and d > .15: deep.append(f'{n} {S[i]:.2f}:{d:.2f}')
            if n.endswith(('Hand', 'Foot', ' Arm', ' Leg')): near[n] = np.linalg.norm(np.maximum(0, np.abs(q) - h), axis=1).min()
        rows.append((S[i], near))
    for n in rows[-1][1]: print(f'  до саней {n}:', ' '.join(f'{a:.2f}:{x[n]:.2f}' for a, x in rows[::3]))
    print(f'  сквозь сани до {worst[0]:.2f} ({worst[1]}, {worst[2]:.2f})' + (', глубже .15: ' + ', '.join(sorted(deep)) if deep else ''))
    # полёт: ускорение по часам сцены
    land = next((i for i in range(off, len(F)) if lows[i] < 0.12), None); air = range(off + 1, land - 1) if land else []
    if len(air) > 4:
        q = np.polyfit([S[i] for i in air], [Y[i] for i in air], 2); d = max(abs(np.polyval(q, S[i]) - Y[i]) for i in air)
        print(f'  полёт {len(air)} кадров: ускорение {2 * q[0]:.0f}, от дуги отходит до {d:.3f} studs')
    if land: print(f'  снега коснулся в {S[land]:.2f}; потом низ тела от {min(lows[land:]):.2f} до {max(lows[land:]):.2f}, кадров выше 0,15: {sum(x > .15 for x in lows[land:])} из {len(F) - land}')
    # суставы: по кадру на экране, рад
    fast = []
    for i in range(1, len(F)):
        for n, u in UP.items():
            if n in B[i] and u in B[i]:
                fast.append((turn((B[i - 1][u][0].T @ B[i - 1][n][0]).T @ (B[i][u][0].T @ B[i][n][0])) , n, round(S[i], 2)))
    fast.sort(reverse=True); print('  сустав за кадр, рад:', [(round(a, 2), n, s) for a, n, s in fast[:6]], 'больше 0,35:', sum(a > .35 for a, _, _ in fast))
    best = run = when = 0
    for i in range(1, len(F)):
        m = max([turn((B[i - 1][u][0].T @ B[i - 1][n][0]).T @ (B[i][u][0].T @ B[i][n][0])) for n, u in UP.items() if n in B[i] and u in B[i]] + [np.linalg.norm(np.array(F[i]['root']) - F[i - 1]['root']) / 4])
        run = run + 1 if m < .02 else 0
        if run > best: best, when = run, S[i]
    G = {round(S[i], 2): p['miss'] for i, p in enumerate(F) if p.get('miss') is not None}
    if G: print('  удару не хватило до цели:', ' '.join(f'{s}:{g:.2f}' for s, g in G.items() if .98 < s < 1.1 or 2.5 < s < 2.68))
    print(f'  поза стоит дольше всего {best * dt:.2f} с, к {when:.2f}')
    C = np.array([p['cam'][:3] for p in F]); d = np.diff(C, axis=0); j = np.linalg.norm(np.diff(d, axis=0), axis=1); W = [turn(M(F[i - 1]['cam'])[0].T @ M(F[i]['cam'])[0]) for i in range(1, len(F))]
    print(f'  камера: рывок до {j[1:].max():.2f} studs в {S[2 + int(j[1:].argmax())]:.2f}, поворот до {max(W[1:]):.3f} рад за кадр в {S[2 + int(np.argmax(W[1:]))]:.2f}')
