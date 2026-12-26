"""Горячее яйцо: сидит ли друг на санях, а не в них. Ключевые позы EggRide против настоящих сеток двенадцати саней.
Записи: KEEP записей strip.sh со SCENE=egg в out/trailer (catch1_1_<сани>). python3 tools/preview/eggfit.py seat печатает таблицу SEAT,
python3 tools/preview/eggfit.py pose <имя> подбирает позу ближе всего к задуманной (KEY) без проникновений."""
import sys, json, glob, pathlib
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import eggnum as E
PAIR = {'UpperTorso': 'LowerTorso', 'LeftUpperLeg': 'LowerTorso', 'RightUpperLeg': 'LowerTorso', 'LeftLowerLeg': 'LeftUpperLeg', 'RightLowerLeg': 'RightUpperLeg', 'LeftFoot': 'LeftLowerLeg', 'RightFoot': 'RightLowerLeg', 'LeftUpperArm': 'UpperTorso', 'RightUpperArm': 'UpperTorso', 'LeftLowerArm': 'LeftUpperArm', 'RightLowerArm': 'RightUpperArm', 'LeftHand': 'LeftLowerArm', 'RightHand': 'RightLowerArm', 'Head': 'UpperTorso'}
LOW = ['LowerTorso', 'UpperTorso', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg', 'LeftFoot', 'RightFoot']
def walk(name):
    kind, size, at = {}, {}, {}
    for line in open(name):
        f = json.loads(line)
        if 'cut' in f: continue
        for a in f['ad']:
            if isinstance(a[2], list): kind[a[0]], at[a[0]], size[a[0]] = a[1], E.cf(a[2]), a[3]
        for a in f['mv']:
            if isinstance(a[1], list): at[a[0]] = E.cf(a[1])
        for i in f['rm']: at.pop(i, None)
        if f.get('q') and len(f['q']['body']) >= 15: yield f['q'], kind, size, at
def skeleton(name):  # где суставы: общая точка двух частей во всех кадрах
    rows = [{b: (*at[i], np.array(size[i]) / 2) for b, i in q['body'].items()} for q, _, size, at in walk(name)][::3]
    J = {}
    for c, p in PAIR.items():
        A = np.concatenate([np.hstack([r[p][1], -r[c][1]]) for r in rows]); B = np.concatenate([r[c][0] - r[p][0] for r in rows])
        x = np.linalg.lstsq(A, B, rcond=1e-6)[0]; J[c] = (p, x[:3], x[3:])
    return J, {b: rows[0][b][2] for b in [*PAIR, 'LowerTorso']}
def tail(name):  # сани вокруг сиденья в его осях. Мотающиеся флаги не считаются
    for q, kind, size, at in walk(name): last = q, kind, size, dict(at)
    q, kind, size, at = last; p0, R0 = E.cf(q['seat']); out = []
    for i in at:
        if kind[i].startswith('m:sled_') and '/Flag' not in kind[i] and np.linalg.norm(at[i][0] - p0) < 16:
            m, part = kind[i][2:].split('/'); X = E.dense((np.array(E.KITS[m]['m'][part]['p'], float).reshape(-1, 3) * size[i]).reshape(-1, 3, 3), .13)
            X = ((X @ at[i][1].T + at[i][0]) - p0) @ R0; out.append(X[(abs(X[:, 0]) < 2.6) & (abs(X[:, 1]) < 2.6) & (X[:, 2] > -3) & (X[:, 2] < 2)])
    X = np.concatenate(out); return X[np.unique((X / .17).round().astype(int) @ [1, 1000, 10 ** 6], return_index=True)[1]]
def rot(axis, a):
    c, s = np.cos(a), np.sin(a); return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]], 'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])
def body(J, put, pose):  # то же, что Film.put
    out = {'LowerTorso': (np.array(put[:3], float) + (R0 := rot('y', put[3]) @ rot('z', put[4])) @ [0, -.8, 0], R0)}
    turn = {'UpperTorso': rot('x', -pose[10]) @ rot('y', pose[13]), 'Head': rot('x', pose[11]) @ rot('y', pose[12] - pose[13])}
    for i, side in enumerate(('Left', 'Right')):
        hip, knee = pose[i], pose[2 + i]
        turn |= {side + 'UpperLeg': rot('x', hip), side + 'LowerLeg': rot('x', -knee), side + 'Foot': rot('x', np.clip(knee - hip, -.8, .8)), side + 'UpperArm': rot('x', pose[4 + i]) @ rot('z', (2 * i - 1) * pose[8 + i]), side + 'LowerArm': rot('x', pose[6 + i]), side + 'Hand': np.eye(3)}
    for c, (p, a, b) in J.items():
        at, R = out[p]; out[c] = (at + R @ a - R @ turn[c] @ b, R @ turn[c])
    return out
def deep(S, parts, cloud, names=LOW):
    out = []
    for b in names:
        p, R = parts[b]; q = cloud[(np.abs(cloud - p) < S[b].max() * 1.8).all(1)]
        out.append(-(np.abs((q - p) @ R) - S[b]).max(1).min() if len(q) else 0)
    return max(out)
def flat(hip, knee, lean, twist): return [*hip, *knee, 1, 1, 1, 1, .2, .2, lean, 0, 0, twist, 0, 0]
KEY = {  # как задумано: поза, место тела (x, y, z, поворот, крен), куда должны доставать руки
    'point': (flat((1.38, 1.28), (1.3, 1.2), .1, .75), [-.35, .05, 0, .45, .12], None), 'back': (flat((1.38, 1.28), (1.3, 1.2), -.1, .95), [-.1, .05, 0, .45, -.1], None),
    'over': (flat((1.2, 1.45), (1.4, 1.2), .75, 1.0), [-1, .1, 0, .5, .55], [-3.4, -.3, 0]), 'deep': (flat((1.1, 1.5), (1.5, 1.1), .95, 1.0), [-1.15, .05, -.1, .5, .65], [-3.5, -.5, -.3]),
    'heave': (flat((1.4, 1.3), (1.3, 1.1), -.15, .3), [-.35, .12, 0, .2, -.1], None), 'crouch': (flat((1.6, 1.5), (1.5, 1.3), .35, 0), [.12, 0, 0, 0, 0], None),
}
FREE, WEIGHT = [0, 1, 2, 3, 10, 13], np.array([1.2, .6, .6, 1.2, 1.6, .5, .5, .4, .4, .8, .8])
SIT = flat((1.45, 1.38), (1.25, 1.12), .1, 0)
def main():
    clips = {f.split('_')[-1][:-6]: f for f in glob.glob('out/trailer/catch1_1_*.jsonl')}
    J, S = skeleton(next(iter(clips.values()))); sleds = {n: tail(f) for n, f in sorted(clips.items())}
    if sys.argv[1] == 'seat':
        parts = body(J, [0] * 5, SIT)
        for n, P in sleds.items():
            best = min(((20 * max(0, w - .1) ** 2 + (.6 if w <= 0 else 0) + .25 * y * y + .15 * z * z, y, z, w) for z in np.arange(-.9, .61, .1) for y in np.arange(-.4, 1, .1) for w in [deep(S, parts, P - [0, y, z])]))
            _, y, z, w = best; Q = P - [0, y, z]; step = []
            for f in np.arange(-.3, .21, .1):
                h = [X.max() for X in [Q[(abs(Q[:, 2] - f) < .45) & (abs(Q[:, 0] - k * .48) < .45) & (Q[:, 1] < 1.6), 1] for k in (-1, 1)] if len(X)]
                if len(h) == 2: step.append((max(h) + .5 * abs(h[0] - h[1]) + .3 * abs(f) + (3 if max(h) < -1.7 else 0), max(h), f))
            near = P[(abs(P[:, 2]) < 1) & (P[:, 1] > -1.6) & (P[:, 1] < .8), 0]
            print(f"sled_{n} = {{ {y:.1f}, {z:.1f}, {min(step)[1]:.2f}, {min(step)[2]:.1f}, {np.percentile(abs(near), 99.5):.2f} }}, -- в санях на {w:.2f}")
        return
    want, put, reach = KEY[sys.argv[2]]; want, put, rng = np.array(want, float), np.array(put, float), np.random.default_rng(0)
    import re
    seat = {n: [float(x) for x in v.split(',')[:2]] for n, v in re.findall(r'sled_(\w+) = \{ ([^}]+)\}', open('src/client/EggRide.luau').read())}
    sleds = {n: P - [0, *seat[n]] for n, P in sleds.items()}
    def cost(v):
        pose = want.copy(); pose[FREE] = v[5:]; parts = body(J, v[:5], pose); w = [deep(S, parts, P) for P in sleds.values()]
        c = sum(40 * max(0, x - .08) ** 2 + (.25 if x <= 0 else 0) for x in w) + (((v - start) * WEIGHT) ** 2).sum()
        if reach: p, R = parts['UpperTorso']; c += sum(8 * max(0, np.linalg.norm(p + R @ [x, .6, 0] - reach) - 2.2) ** 2 for x in (-1.16, 1.16))
        return c, max(w)
    start = np.concatenate([put, want[FREE]]); m, C, best = start.copy(), np.eye(11) * .18 ** 2, (cost(start), start)
    for _ in range(40):
        X = rng.multivariate_normal(m, C, 28); X[0] = best[1]; X[:, 5:7] = np.clip(X[:, 5:7], -.5, 2.3); X[:, 7:9] = np.clip(X[:, 7:9], 0, 2.3); X[:, 10] = np.clip(X[:, 10], -1.1, 1.1)
        f = [cost(v) for v in X]; o = np.argsort([a[0] for a in f]); best = min(best, (f[o[0]], X[o[0]]), key=lambda a: a[0][0])
        top = X[o[:8]]; m = .3 * m + .7 * top.mean(0); C = .4 * C + .6 * (np.cov(top.T) + np.eye(11) * 1e-5)
    v = best[1]; print(f"{sys.argv[2]}: в санях было {cost(start)[1]:.2f}, стало {best[0][1]:.2f}. место {v[:5].round(2)}, hip {v[5:7].round(2)}, knee {v[7:9].round(2)}, lean {v[9]:.2f}, twist {v[10]:.2f}")
if __name__ == '__main__': main()
