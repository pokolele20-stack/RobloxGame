"""Прыжок друга на хранителя числами: контакт по настоящей сетке, полёт, зависания, рывки, застывшие позы, лапы хранителя.
Запись: сцена dive в режиме trace, затем divenum.py out/dive/<имя> [full]. С full печатает по отрезкам, чем друг держится."""
import json, subprocess, sys, struct, pathlib
import numpy as np
SHORT = {'LeftHand': 'лкисть', 'RightHand': 'пкисть', 'LeftFoot': 'лстопа', 'RightFoot': 'пстопа', 'LowerTorso': 'таз', 'UpperTorso': 'спина', 'Head': 'голова', 'LeftLowerLeg': 'лголень', 'RightLowerLeg': 'пголень', 'LeftUpperLeg': 'лбедро', 'RightUpperLeg': 'пбедро', 'LeftLowerArm': 'лпредп', 'RightLowerArm': 'ппредп', 'LeftUpperArm': 'лплечо', 'RightUpperArm': 'пплечо'}
PARTS = list(SHORT)
JOINT = {'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso', 'LeftUpperArm': 'UpperTorso', 'RightUpperArm': 'UpperTorso', 'LeftLowerArm': 'LeftUpperArm', 'RightLowerArm': 'RightUpperArm', 'LeftHand': 'LeftLowerArm', 'RightHand': 'RightLowerArm', 'LeftUpperLeg': 'LowerTorso', 'RightUpperLeg': 'LowerTorso', 'LeftLowerLeg': 'LeftUpperLeg', 'RightLowerLeg': 'RightUpperLeg', 'LeftFoot': 'LeftLowerLeg', 'RightFoot': 'RightLowerLeg'}
HIT, TOUCH = 1.95, 0.45

def load(name):
    L = [json.loads(x) for x in open(name + '.jsonl')]
    return L[0], L[1:]
def rot(A):
    return A[..., 3:12].reshape(A.shape[:-1] + (3, 3))
def angle(R):
    return np.arccos(np.clip((np.trace(R, axis1=-2, axis2=-1) - 1) / 2, -1, 1))

def measure(name):
    head, F = load(name)
    d = json.load(open(f"out/models/{head['id']}.skin.json"))
    names = list(d['bones']); rest = np.array([d['bones'][n] for n in names], float)
    P, I, W = [], [], []
    for m, g in d['meshes'].items():
        P.append(np.array(g['p'], np.float32).reshape(-1, 3)); I.append(np.array(g['b'], np.int32).reshape(-1, 4)); W.append(np.array(g['w'], np.float32).reshape(-1, 4))
    P, I, W = np.concatenate(P), np.concatenate(I), np.concatenate(W)
    n = len(F); B = np.zeros((n, len(names), 12), np.float32); Q = np.zeros((n, len(PARTS), 15), np.float32)
    k = head['scale']
    for t, f in enumerate(F):
        for i, b in enumerate(names):
            m = np.array(f['b'][b], float); R = m[3:].reshape(3, 3) * k
            B[t, i, :3], B[t, i, 3:] = m[:3] - R @ rest[i], R.reshape(9)
        for i, p in enumerate(PARTS):
            if p in f['p']: Q[t, i, :12], Q[t, i, 12:] = f['p'][p][0], f['p'][p][1][:3]
    road = np.array(head['road']); order = np.argsort(road[:, 0])
    legs = [i for i, b in enumerate(names) if b.startswith('Leg') and b.endswith('3')] or [i for i, b in enumerate(names) if b[:5] in ('TentA', 'TentC', 'TentD') and b.endswith('3')]
    y = np.interp([[f['b'][names[l]][2] for l in legs] for f in F], road[order, 0], road[order, 1]).astype(np.float32)
    raw = struct.pack('5i', len(P), len(names), n, len(PARTS), len(legs)) + P.tobytes() + I.tobytes() + W.tobytes() + B.tobytes() + Q.tobytes() + y.tobytes() + np.array(legs, np.int32).tobytes()
    pathlib.Path(name + '.bin').write_bytes(raw)
    subprocess.run(['out/bin/gap', name + '.bin', name + '.gap'], check=True)
    o = np.fromfile(name + '.gap', np.float32); cut = n * len(PARTS) * 6
    return head, F, names, legs, B, Q, y, o[:cut].reshape(n, len(PARTS), 6), o[cut:].reshape(n, len(legs), 2)

def runs(mask):
    out, a = [], None
    for i, x in enumerate(list(mask) + [False]):
        if x and a is None: a = i
        if not x and a is not None: out.append((a, i - 1)); a = None
    return out

def report(name, full=False):
    head, F, names, legs, B, Q, y, G, feet = measure(name)
    t = np.array([f['t'] for f in F]); q = t - HIT; fps = head['fps']; throw = head['throw']
    hid = np.array([f['hid'] for f in F]); gap = np.abs(np.where(G[..., 0] > 0, G[..., 0], 0)); deep = np.maximum(0, -G[..., 0])
    vol = Q[..., 12] * Q[..., 13] * Q[..., 14]; com = (Q[..., :3] * vol[..., None]).sum(1) / np.maximum(vol.sum(1), 1e-6)[:, None]
    near = gap.min(1); fight = (q > 0) & (q < throw) & ~hid
    print(f"== {pathlib.Path(name).name} {head['id']} K={head['K']:.2f} бросок {throw}")
    dt = np.maximum(np.diff(t, prepend=t[0]), 1e-6)
    # Полёт: ничего не касается. Ускорение по времени сцены, стоп-кадры не считаются.
    air = (near > TOUCH) & fight; hang = 0; flights = []
    for a, b in runs(air):
        if t[b] - t[a] < 0.05: continue
        s = slice(a, b + 1); T, Y = t[s], com[s]
        ok = np.concatenate([[True], np.diff(T) > 1e-3]); T, Y = T[ok], Y[ok]
        if len(T) >= 6:
            fit = [np.polyfit(T, Y[:, j], 2) for j in range(3)]; g = 2 * fit[1][0]
            miss = max(np.abs(np.polyval(fit[j], T) - Y[:, j]).max() for j in range(3)); side = 2 * np.hypot(fit[0][0], fit[2][0])
        else: g, miss, side = 0, 0, 0
        bad = len(T) < 6 or g > -30 or miss > 1.2
        if bad: hang += t[b] - t[a]
        flights.append(f"{q[a]:.2f}..{q[b]:.2f} g={g:.0f} вбок={side:.0f} мимо дуги {miss:.1f}" + (' ВИСИТ' if bad else ''))
    dive = (deep.max(1) > 0.9) & fight
    who = {}
    for i in np.where(dive)[0]:
        j = int(deep[i].argmax()); o = who.setdefault(SHORT[PARTS[j]], [0, 0, 0]); o[0] += 1 / fps
        if deep[i, j] > o[1]: o[1], o[2] = deep[i, j], q[i]
    core = [PARTS.index(p) for p in ('Head', 'UpperTorso', 'LowerTorso')]
    inside = (G[:, core, 5].max(1) > 0) & fight
    print('  в воздухе без опоры и не в полёте: %.2f с; полёты: %s' % (hang, '; '.join(flights) or 'нет'))
    print('  провал в тело: ' + ('; '.join(f'{a} {v[1]:.1f} studs ({v[0]:.2f} с, хуже всего q={v[2]:.2f})' for a, v in sorted(who.items(), key=lambda x: -x[1][1])[:6]) or 'нет') + f'; туловище или голова внутри {inside.sum() / fps:.2f} с')
    # Скачки позы: поворот сустава за кадр и рывок середины тела.
    R = rot(Q); turn = np.zeros((len(F), len(JOINT) + 1))
    for i, (a, b) in enumerate(JOINT.items()):
        L = np.swapaxes(R[:, PARTS.index(b)], 1, 2) @ R[:, PARTS.index(a)]; turn[1:, i] = angle(np.swapaxes(L[:-1], 1, 2) @ L[1:])
    lt = R[:, PARTS.index('LowerTorso')]; turn[1:, -1] = angle(np.swapaxes(lt[:-1], 1, 2) @ lt[1:])
    lab = [SHORT[a] for a in JOINT] + ['всё тело']
    k = fps / 60; seen = ~hid & ~np.roll(hid, 1); top = np.where(seen[:, None], turn, 0)
    worst = sorted(((top[:, i].max(), i) for i in range(len(lab))), reverse=True)[:4]
    print('  поза за кадр, градусов: ' + ', '.join(f'{lab[i]} {np.degrees(v):.0f} (q={q[top[:, i].argmax()]:.2f})' for v, i in worst))
    move = np.linalg.norm(np.diff(com, axis=0, prepend=com[:1]), axis=1); move[~seen] = 0
    v = np.diff(com, axis=0, prepend=com[:1]) * fps; jerk = np.linalg.norm(np.diff(v, axis=0, prepend=v[:1]), axis=1); jerk[~seen | ~np.roll(seen, 1)] = 0
    ev = [i for i in np.argsort(-jerk)[:40] if jerk[i] > 45]; keep = []
    for i in ev:
        if all(abs(i - j) > 3 for j in keep): keep.append(i)
    print('  рывки тела, studs/с за кадр: ' + (', '.join(f'q={q[i]:.2f} {jerk[i]:.0f}' for i in sorted(keep[:9])) or 'нет'))
    # Застывшее: ни один сустав и ни тело не движутся.
    calm = (turn.max(1) * fps < 0.35) & ~hid & (move * fps < 1.5) & (q < throw + 1.9)
    print('  застыл друг: ' + (', '.join(f'{q[a]:.2f}..{q[b]:.2f}' for a, b in runs(calm) if (b - a) / fps > 0.12) or 'нет'))
    BR = rot(B); BR = BR / head['scale']; bt = np.zeros((len(F), len(names))); bt[1:] = angle(np.swapaxes(BR[:-1], 2, 3) @ BR[1:])
    calm = (bt.max(1) * fps < 0.25) & (q < throw + 1); print('  застыл хранитель: ' + (', '.join(f'{q[a]:.2f}..{q[b]:.2f}' for a, b in runs(calm) if (b - a) / fps > 0.2) or 'нет'))
    big = sorted(((bt[:, i].max(), i) for i in range(len(names))), reverse=True)[:4]; print('  кость хранителя за кадр, градусов: ' + ', '.join(f'{names[i]} {np.degrees(v):.0f} (q={q[bt[:, i].argmax()]:.2f})' for v, i in big))
    span = (q > -1.9) & (q < throw + 1)
    low = [feet[span, l, 0] for l in range(len(legs))]; slip = [feet[span, l, 1] for l in range(len(legs))]
    print('  лапы: ' + ' '.join(f'{names[legs[l]]} низ {low[l].min():.2f} скольжение {slip[l].max() * fps:.0f}/с всего {slip[l].sum():.1f}' for l in range(len(legs))) + f'; все оторваны {(np.array(low).min(0) > 0.6).sum() / fps:.2f} с ' + ', '.join(f'{q[span][a]:.2f}..{q[span][b]:.2f} до {np.array(low).min(0)[a:b + 1].max():.1f}' for a, b in runs(np.array(low).min(0) > 0.6)))
    if full:
        step = max(1, round(fps / 15))
        for i in range(0, len(F), step):
            if q[i] < -1 or q[i] > throw + 0.5: continue
            o = sorted((G[i, j, 0], SHORT[p], names[int(G[i, j, 1])] if G[i, j, 1] >= 0 else '') for j, p in enumerate(PARTS))
            print(f"  {i:3d} q={q[i]:5.2f} {'СПРЯТАН ' if hid[i] else ''}" + ' '.join(f'{b}:{a:.1f}/{c}' for a, b, c in o[:8]), 'кисти %.1f %.1f стопы %.1f %.1f' % tuple(G[i, PARTS.index(p), 0] for p in ('LeftHand', 'RightHand', 'LeftFoot', 'RightFoot')))
    return dict(hang=hang)

if __name__ == '__main__':
    for n in sys.argv[1:]:
        if n != 'full': report(n if '/' in n else 'out/dive/' + n, 'full' in sys.argv)
