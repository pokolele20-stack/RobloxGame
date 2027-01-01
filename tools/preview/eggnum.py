"""Горячее яйцо числами: python3 tools/preview/eggnum.py out/trailer/<клип> [full]. Запись делает strip.sh со SCENE=egg.
По настоящим сеткам: зазор кистей и скорлупы, проникновение в скорлупу и сани, рывки суставов, застывшая поза, баллистика яйца."""
import json, sys, pathlib
import numpy as np
sys.path.insert(0, 'tools/preview')
from divenum import JOINT, SHORT, angle, runs
KITS = json.load(open('out/preview/kits.json'))
R6 = {'Torso': [('UpperTorso', 0.2, 0.8), ('LowerTorso', -0.8, 0.2)], **{f'{s} Arm': [(s + 'UpperArm', 0.5, 0.5), (s + 'LowerArm', -0.35, 0.35), (s + 'Hand', -0.85, 0.15)] for s in ('Left', 'Right')},
    **{f'{s} Leg': [(s + 'UpperLeg', 0.5, 0.5), (s + 'LowerLeg', -0.35, 0.35), (s + 'Foot', -0.85, 0.15)] for s in ('Left', 'Right')}}
STAND = ('step', 'aside', 'far', 'ledge', 'edge', 'brace', 'prop', 'hook', 'perch')  # опоры стоп
def dense(T, step):
    out = [T.reshape(-1, 3)]
    for a, b, c in T:
        n = int(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / step)
        if n > 1:
            u, v = np.meshgrid(np.arange(n + 1) / n, np.arange(n + 1) / n); u, v = u.ravel(), v.ravel(); k = u + v <= 1
            out.append(a + u[k, None] * (b - a) + v[k, None] * (c - a))
    X = np.concatenate(out); return X[np.unique(np.round(X / (step / 4)) @ [1, 1e4, 1e8], return_index=True)[1]].astype(np.float32)  # одна точка на клетку
def firm(v):  # моховые сани: листья трона и ветки гнутся, тело их раздвигает. Лист: кусок только из зелёных граней тоньше 0,12 studs. Кора, грибы, мох и ветка остаются твёрдыми
    P = np.array(v['p'], float).reshape(-1, 3); C = v['c']; key, up = {}, []
    def root(a):
        while up[a] != a: up[a] = up[up[a]]; a = up[a]
        return a
    idx = []
    for q in np.round(P, 4).tolist():
        k = tuple(q)
        if k not in key: key[k] = len(up); up.append(len(up))
        idx.append(key[k])
    for i in range(0, len(idx), 3): up[root(idx[i])] = root(idx[i + 1]); up[root(idx[i + 1])] = root(idx[i + 2])
    piece = np.array([root(a) for a in idx]).reshape(-1, 3)[:, 0]; keep = np.ones(len(piece), bool); size = np.array([5.84, 8.27, 13.42])
    for g in np.unique(piece):
        on = piece == g; Q = P.reshape(-1, 3, 3)[on].reshape(-1, 3) * size
        thin = np.linalg.svd(Q - Q.mean(0), full_matrices=False)[1][2] / len(Q) ** 0.5
        if thin < 0.12 and {C[3 * t + k] for t in np.flatnonzero(on) for k in range(3)} <= {11, 12, 13}: keep[on] = False
    return P.reshape(-1, 3, 3)[keep].reshape(-1, 3)
def cf(x):
    return np.array(x[:3], float), np.array(x[3:12], float).reshape(3, 3)
def load(name):
    kind, size, at, rows, memo, far = {}, {}, {}, [], {}, {}
    def cloud(i, seat, step=0.2):
        key = (kind[i], tuple(size[i]), step)
        if key not in memo:
            m, part = kind[i][2:].split('/'); v = KITS[m.replace('hot_', '')]['m'][part]
            memo[key] = dense(((firm(v) if kind[i] == 'm:sled_moss/Body__Skin' else np.array(v['p'], float).reshape(-1, 3)) * size[i]).reshape(-1, 3, 3), step)
        p, R = at[i]; X = memo[key]
        if seat is not None and np.linalg.norm(p - seat) > 8 + far.setdefault(key, np.linalg.norm(X, axis=1).max() if len(X) else 0): return X[:0]
        X = X @ R.T.astype(np.float32) + p.astype(np.float32)
        return X if seat is None else X[np.abs(X - seat).max(1) < 8]
    for n, line in enumerate(open(name + '.jsonl')):
        f = json.loads(line)
        if 'cut' in f: continue
        for a in f['ad']:
            if isinstance(a[2], list): kind[a[0]], at[a[0]], size[a[0]] = a[1], cf(a[2]), a[3]
        for a in f['mv']:
            if isinstance(a[1], list): at[a[0]] = cf(a[1])
        for i in f['rm']: at.pop(i, None)
        q = f.get('q')
        if q: q['hold'] = q['hold'] or {}
        if not q or not q['body']: continue
        body = {b: (*at[i], np.array(size[i], float) / 2) for b, i in q['body'].items() if i in at and (b in SHORT or b in R6)}
        for old in [b for b in body if b in R6]:  # R6: одна кость делится на те же части, что у R15
            p, R, h = body.pop(old)
            for b, y, k in R6[old]: body[b] = (p + R @ [0, y * h[1], 0], R, h * [1, k, 1])
        if len(body) < 15: continue
        seat = np.array(q['seat'][:3]); near = lambda i: np.linalg.norm(at[i][0] - seat) < 14
        shell = [i for i in at if kind[i].startswith('m:hot_shell') and '/V' not in kind[i] and '/Core' not in kind[i]]
        sled = [i for i in at if kind[i].startswith('m:hill_tube2' if q.get('tow') else 'm:sled_') and 'Flag' not in kind[i] and 'Flame' not in kind[i] and near(i)]  # флаг тряпочный, огонь не твёрдый
        def deep(P):  # на сколько точки поверхности ушли в части тела, и ближайший зазор
            out = {}
            for b, (p, R, h) in body.items():
                c = np.abs(P - p.astype(np.float32)).max(1) < 2.6; Q = P[c] if c.any() else P[:1]
                L = np.abs((Q - p) @ R) - h; inside = L.max(1)
                out[b] = (-inside.min(), np.linalg.norm(np.maximum(L, 0), axis=1).min())
            return out
        whole = q['mode'] in ('grab', 'hold', 'air', 'catch', 'lost') or q['mode'] == 'hatch' and len(shell) > 25
        egg = deep(np.concatenate([cloud(i, None) for i in shell])) if shell and whole and not q.get('pop') else None
        for b in ('LeftHand', 'RightHand', 'LeftLowerArm', 'RightLowerArm') if egg else ():  # зазор меряется мелкой сеткой: крупная врёт на 0.1
            if egg[b][1] > 0.02 and egg[b][1] < 0.5:
                p, R, h = body[b]; L = np.concatenate([cloud(i, None, 0.05) for i in shell if np.linalg.norm(at[i][0] - p) < 2.5] or [np.zeros((1, 3)) + 99])
                egg[b] = (egg[b][0], min(egg[b][1], np.linalg.norm(np.maximum(np.abs((L - p) @ R) - h, 0), axis=1).min()))
        S = np.concatenate([cloud(i, seat) for i in sled]) if sled else None; inside = None
        if S is not None and shell and whole:  # яйцо в санях: точка саней ближе к середине яйца, чем скорлупа в ту же сторону
            e = np.array(q['egg'][:3]); C = np.concatenate([cloud(i, None) for i in shell]) - e; r = np.linalg.norm(C, axis=1); C, r = C[r > 0.6] / r[r > 0.6, None], r[r > 0.6]
            X = S - e; d = np.linalg.norm(X, axis=1); X, d = X[(d < 2) & (d > 1e-3)], d[(d < 2) & (d > 1e-3)]
            inside = max((float(r[c > 0.985].mean() if (c > 0.985).any() else 0) - k for k, c in zip(d, (X / d[:, None]) @ C.T)), default=-1.0) if len(X) else -1.0
        hull = next((at[i] for i in sled if kind[i].endswith('/Body__Skin')), None)
        on = deep(S) if S is not None else None
        for b in ('LeftFoot', 'RightFoot', 'LeftHand', 'RightHand', 'LowerTorso', 'LeftUpperLeg', 'RightUpperLeg') if on else ():  # опора: точки саней через 0.2 завышают просвет, рядом меряется мелко
            if 0.1 < on[b][1] < 0.35 and min(on[k][1] for k in ('LeftFoot', 'RightFoot', 'LeftHand', 'RightHand')) > 0.1:
                p, R, h = body[b]; L = np.concatenate([X[np.abs(X - p).max(1) < 2] for X in (cloud(i, seat, 0.06) for i in sled)] or [np.zeros((1, 3)) + 99])
                if len(L): on[b] = (on[b][0], min(on[b][1], np.linalg.norm(np.maximum(np.abs((L - p) @ R) - h, 0), axis=1).min()))
        rows.append(dict(n=n, inside=inside, hull=hull, q=q, body=body, egg=egg, sled=on))
    return rows
def report(name, full):
    F = load(name); n = np.array([f['n'] for f in F]); q = [f['q'] for f in F]; t = np.array([x['t'] for x in q]); dt = np.median(np.diff(t))
    mode = [x['mode'] for x in q]; bad = []
    print(f"== {pathlib.Path(name).name}: кадров {len(F)}, {1 / dt:.0f} в секунду, части " + ' '.join(f"{mode[a]}:{n[a]}-{n[b]}" for m in dict.fromkeys(mode) for a, b in runs([x == m for x in mode])))
    def worst(title, rows, lim, unit=''):
        rows = sorted(rows, reverse=True)
        if rows: print(f"{title}: хуже всего {rows[0][0]:.2f}{unit}, {rows[0][2]}, кадр {rows[0][1]}; не в норме {sum(r[0] > lim for r in rows)} из {len(rows)}" + (' | ' + ', '.join(f'{r[1]} {r[2]} {r[0]:.2f}' for r in rows[:9999] if r[0] > lim) if full else ''))
        else: print(title + ': нечего мерить')
    KEY = {'LH': ('LeftHand', 'LeftLowerArm'), 'RH': ('RightHand', 'RightLowerArm')}
    TOUCH = ('shell', 'toss', 'tips')
    on = [(i, l) for i, f in enumerate(F) if f['egg'] for l in KEY if q[i]['hold'].get(l) in TOUCH]
    def holds(i, l): return q[i]['hold'][l] != 'toss' or q[i].get('own') == l
    worst('зазор кисти и скорлупы', [(min(F[i]['egg'][b][1] for b in KEY[l]), n[i], l) for i, l in on if holds(i, l)], 0.08)
    lone = [x['mode'] in ('grab', 'hold', 'catch') and not set(x['hold'].values()) & {'toss', 'loft', 'wait'} and not any(h in TOUCH for h in x['hold'].values()) for x in q]
    print('яйцо в руках, а не держит ни одна: ' + (', '.join(f'{n[a]}-{n[b]}' for a, b in runs(lone)) or 'таких кадров нет'))
    worst('тело в скорлупе', [(d[0], f['n'], SHORT[b]) for f in F if f['egg'] for b, d in f['egg'].items()], 0.15)
    early = lambda f: f['q']['mode'] == 'roll' and f['q']['u'] < 0.4  # позу ещё ведёт обычный код игры, с 0.3 с он передаёт её сцене
    base = {b: np.median([f['sled'][b][0] for f in F[-4:]]) for b in SHORT} if F[-1]['sled'] else {}
    worst('тело в санях сверх обычной посадки', [(f['sled'][b][0] - max(0, base.get(b, 0)), f['n'], SHORT[b]) for f in F if f['sled'] and not early(f) for b in SHORT], 0.15)
    print('  обычная посадка: ' + ', '.join(f'{SHORT[b]} {v:.2f}' for b, v in base.items() if v > 0.05) + '; до начала сцены худшее ' + f"{max((f['sled'][b][0] for f in F if f['sled'] and early(f) for b in SHORT), default=0):.2f}")
    worst('яйцо в санях', [(f['inside'], f['n'], 'яйцо') for f in F if f['inside'] is not None], 0.15)
    feet = {'LF': 'LeftFoot', 'RF': 'RightFoot'}; slide, hang = [], []
    for l, b in feet.items():
        air = 0  # переступает: пока стопа в воздухе к новой опоре, она не скользит и не висит, но не дольше 0.3 с
        for i in range(1, len(F)):
            a, z = [F[j]['hull'][1].T @ (F[j]['body'][b][0] - F[j]['hull'][0]) if F[j]['hull'] else np.zeros(3) for j in (i - 1, i)]
            if q[i]['hold'].get(l) != q[i - 1]['hold'].get(l): air = round(0.3 / dt)
            elif air and air < round(0.2 / dt) and F[i]['sled'] and F[i]['sled'][b][1] <= 0.08 and np.linalg.norm(z - a) <= 0.08: air = 0
            air = max(0, air - 1)
            if air: continue
            if all(str(q[j]['hold'].get(l)).startswith(STAND) and F[j]['hull'] for j in (i - 1, i)):
                a, z = [F[j]['hull'][1].T @ (F[j]['body'][b][0] - F[j]['hull'][0]) for j in (i - 1, i)]
                slide.append((np.linalg.norm(z - a), n[i], l)); hang.append((F[i]['sled'][b][1], n[i], l))
    worst('стопа скользит за кадр', slide, 0.08); worst('стопа висит', hang, 0.08)
    # Ни одного кадра без опоры: на возврате с яйцом хоть одна стопа или кисть касается саней, в ловлях ещё годится таз на сиденье.
    LIMB = {'LF': 'LeftFoot', 'RF': 'RightFoot', 'LH': 'LeftHand', 'RH': 'RightHand'}
    span = [f for f in F if f['sled'] and 98 <= f['n'] * 30 * dt <= 178]
    # В ловлях, когда таз уже на месте пассажира, он просто сидит: эта посадка общая для всех поездок вдвоём, её просвет идёт отдельной строкой.
    more = {'таз': 'LowerTorso', 'бедро': 'LeftUpperLeg', 'бедро ': 'RightUpperLeg'}
    def sits(f): p0, R0 = cf(f['q']['seat']); return f['q']['mode'] not in ('roll', 'grab') and np.linalg.norm((f['body']['LowerTorso'][0] - p0) @ R0 - [0, -0.8, 0]) < 0.45
    def prop(f, B): k, b = min(B.items(), key=lambda x: f['sled'][x[1]][1]); return f['sled'][b][1], f['n'], k.strip()
    P = [prop(f, LIMB if f['q']['mode'] in ('roll', 'grab') else LIMB | more) for f in span if not sits(f)]
    worst('просвет от ближайшей стопы или кисти до саней', P, 0.10)
    if P: print('  держится: ' + ', '.join(f"{P[a][1]}-{P[b][1]} {k}" for k in dict.fromkeys(p[2] for p in P) for a, b in runs([p[2] == k and p[0] <= 0.10 for p in P])))
    worst('  сидит на своём месте: просвет', [prop(f, LIMB | more) for f in span if sits(f)], 0.10)
    R = {b: np.array([f['body'][b][1] for f in F]) for b in SHORT}
    rel = {b: np.swapaxes(R[p], 1, 2) @ R[b] for b, p in JOINT.items()}
    turn = {b: angle(np.swapaxes(r[:-1], 1, 2) @ r[1:]) for b, r in rel.items()}
    worst('сустав за кадр', [(turn[b][i], n[i + 1], SHORT[b]) for b in turn for i in range(len(F) - 1)], 0.35 * dt * 30, ' рад')
    move = np.max([turn[b] for b in turn], 0); still = [(b - a + 1) * dt for a, b in runs(move < 0.004)]
    print(f"застывшая поза: дольше всего {max(still, default=0):.2f} с")
    # Полёт: высота яйца над сиденьем в мире, ускорение по часам сцены.
    P = np.array([x['egg'][:3] for x in q]); k = np.array([x['k'] for x in q]); arc = np.array([x['arc'] for x in q])
    for a, b in runs([m == 'air' and 0.03 < u < 0.97 for m, u in zip(mode, arc)]):
        if b - a > 6:
            y = P[a:b + 1, 1]; s = np.cumsum(dt * k[a:b + 1]); c = np.polyfit(s, y, 2); g = -2 * c[0]
            acc = -np.diff(y, 2) / (dt * k[a + 1:b]) ** 2
            print(f"полёт яйца кадры {n[a]}-{n[b]}: ускорение {g:.1f}, по кадрам {acc.min():.1f}..{acc.max():.1f}, от параболы отходит на {np.abs(np.polyval(c, s) - y).max():.2f}")
    v = np.diff(P, axis=0) / dt; J = np.linalg.norm(np.diff(v, axis=0), axis=1)
    if full:
        for i, f in enumerate(F):
            e = f['egg']; print(n[i], mode[i], f"{q[i]['u']:.2f}", q[i]['hold'], ' '.join(f"{SHORT[b]} {e[b][0]:.2f}" for b in SHORT if e[b][0] > 0.1) if e else '', '| сани', ' '.join(f"{SHORT[b]} {f['sled'][b][0]:.2f}" for b in SHORT if f['sled'][b][0] > 0.1) if f['sled'] else '', '| зазор', ' '.join(f"{e[b][1]:.2f}" for b in ('LeftHand', 'RightHand')) if e else '')
if __name__ == '__main__': report(sys.argv[1], len(sys.argv) > 2)
