"""Замер езды верхом по записи сцены mount: mountnum.py out/trailer/<имя>.jsonl [вид]. Натягивает сетку зверя на кости каждого кадра и мерит до неё, а не до костей.
Печатает: лапа (сдвиг опорной за кадр), земля (насколько лапа выше или ниже снега), таз (зазор над спиной и заход), кисти (до шерсти), тело (заход тела всадника в зверя), рывок (ускорение таза и костей)."""
import json, sys, numpy as np
from scipy.spatial import cKDTree
CREST = float(__import__('os').environ.get('CREST', 0)) # полуширина тонкого гребня посреди спины в мерке модели: он растёт из шеи, проходит сквозь таз нарочно и в замер таза не идёт (дракон 0.35)
FAST = bool(__import__('os').environ.get('FAST')) # без долгого обхода «в теле»
kind = sys.argv[2] if len(sys.argv) > 2 else 'storm_wolf'
skin = json.load(open('/home/user/robloxgame/out/models/%s.skin.json' % kind)); mesh = skin['meshes']['Skin']
P, N = np.array(mesh['p']).reshape(-1, 3), np.array(mesh['n']).reshape(-1, 3)
B, W = np.array(mesh['b']).reshape(-1, 4), np.array(mesh['w']).reshape(-1, 4)
W = W / W.sum(1)[:, None]
names = list(skin['bones']); home = np.array([skin['bones'][n] for n in names])
frames = [json.loads(l) for l in open(sys.argv[1])]; frames = [f for f in frames if f.get('m')]
hz = frames[0]['m'].get('hz', 30)
def cf(c): return np.array(c[3:12]).reshape(3, 3), np.array(c[:3])
def body(f):
    s = f['m']['s']; out, nor = np.zeros_like(P), np.zeros_like(N)
    for i, n in enumerate(names):
        R, t = cf(f['bones'][n]); w = np.where(B == i, W, 0).sum(1)[:, None]
        if w.any(): out += w * ((P - home[i]) * s @ R.T + t); nor += w * (N @ R.T)
    return out, nor / np.maximum(1e-6, np.linalg.norm(nor, axis=1))[:, None]
def box(part, k=5):
    R, t = cf(part[0]); z = np.array(part[1]) / 2; g = np.linspace(-1, 1, k)
    return np.array([[a, b, c] for a in g for b in g for c in g if max(abs(a), abs(b), abs(c)) == 1]) * z * .97 @ R.T + t
def off(c, T): # до поверхности, а не до вершины: на спине треугольники крупные
    a, ab, ac = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; best = 9.
    g = [(i / 6, j / 6) for i in range(7) for j in range(7 - i)]
    for u, v in g: best = min(best, np.linalg.norm(a + ab * u + ac * v - c, axis=1).min())
    return best
G3 = np.array([[a / 6, b / 6, 1 - a / 6 - b / 6] for a in range(7) for b in range(7 - a)])
worst = {}
def note(key, v, f):
    if key not in worst or v > worst[key][0]: worst[key] = (v, f)
sums = {}
prev, vel, was_pts, sole = None, {}, None, {}
floor = frames[0]['m'].get('floor', .5)
for i, f in enumerate(frames):
    m = f['m']; no = i + 1; m['legs'] = m['legs'] or {} # у змеи ног нет: луа отдаёт пустой список
    if prev:
        for l, q in m['legs'].items():
            p = prev['m']['legs'][l]
            if q[0] == 'on' and p[0] == 'on' and abs(q[4] - p[4]) < .9 and (q[4] >= 0) == (p[4] >= 0):
                d = np.hypot(q[5] - p[5], q[7] - p[7]); note('лапа', d, no); sums.setdefault('лапа', []).append(d)
    for l, q in m['legs'].items(): 
        if q[0] == 'on': note('лапа выше снега', q[6] - floor, no); note('лапа ниже снега', floor - q[6], no)
    man = f.get('man') or {}
    pts, nor = body(f); 
    if m['phase'] in ('ride', 'up', 'down') and man:
        if not m['legs']: # катится или лежит: низ тела на снегу, подошвы седока идут вместе с чешуёй под ними
            if m['state'] not in ('air', 'jump'): low = pts[:, 1].min() - floor; note('тело выше снега', low, no); note('тело ниже снега', -low, no); sums.setdefault('тело выше снега', []).append(low)
            whole = cKDTree(pts); now = {}
            for side in ('Left', 'Right'):
                h = man.get(side + 'Foot') or man.get(side + ' Leg')
                if not h: continue
                R, t = cf(h[0]); c = t - R[:, 1] * h[1][1] / 2; d, j = whole.query(c); T = pts.reshape(-1, 3, 3); T = T[(np.abs(T - c) < 2.5).all(2).any(1)]
                if len(T): d = min(d, off(c, T))
                now[side] = (c, j, d)
                if side in sole and was_pts is not None and d < .15 and sole[side][2] < .15 and m.get('roll', 1) > .98:
                    e = np.linalg.norm((c - sole[side][0]) - (pts[sole[side][1]] - was_pts[sole[side][1]])); note('подошва по колесу', e, no); sums.setdefault('подошва по колесу', []).append(e)
            if now and m['phase'] == 'ride' and m.get('roll', 0) > .98: d = min(v[2] for v in now.values()); note('подошва до колеса', d, no); sums.setdefault('подошва до колеса', []).append(d)
            sole, was_pts = now, pts
        near = pts[(np.abs(pts - np.array(m['seat'][:3])) < 4.5).all(1)]; nn = nor[(np.abs(pts - np.array(m['seat'][:3])) < 4.5).all(1)]
        tree = cKDTree(near)
        hipname = 'LowerTorso' if 'LowerTorso' in man else 'Torso'
        if m['phase'] == 'ride' and m.get('roll', 0) < .02:
            R, t = cf(man[hipname][0]); z = man[hipname][1]; T3 = pts.reshape(-1, 3, 3); at = (np.abs(T3 - t) < 2.5).all(2).any(1) # по граням, а не по вершинам: на спине треугольники крупные
            q = (np.einsum('gk,tkx->tgx', G3, T3[at]).reshape(-1, 3) - t) @ R; PX = np.einsum('gk,tk->tg', G3, P.reshape(-1, 3, 3)[at][:, :, 0]).ravel()
            under = q[(np.abs(q[:, 0]) < .35) & (np.abs(PX) >= CREST) & (np.abs(q[:, 2]) < .4) & (q[:, 1] < .4)]
            if len(under): 
                gap = -z[1] / 2 - under[:, 1].max(); sums.setdefault('таз', []).append(gap); note('таз зазор', gap, no); note('таз заход', -gap, no)
            for side, g in (('Left', 0), ('Right', 1)):
                h = man.get(side + 'Hand') or man.get(side + ' Arm')
                if h and m['hand'][g] > .98:
                    R, t = cf(h[0]); palm = t - R[:, 1] * h[1][1] / 2; d = off(palm, (T := pts.reshape(-1, 3, 3))[(np.abs(T - palm) < 2.5).all(2).any(1)]) if tree.query(palm)[0] > .08 else 0; sums.setdefault('кисть', []).append(d); note('кисть', d, no)
        if no % 5 == 0 and not FAST and (m['phase'] == 'ride' or m['w'] > .95): # внутри ли точка: обход сетки вокруг неё
            tri = pts.reshape(-1, 3, 3)
            for part in man:
                q = box(man[part], 3); q = q[tree.query(q)[0] < 1.5]; deep = 0
                for c in q:
                    A, B_, C = tri[:, 0] - c, tri[:, 1] - c, tri[:, 2] - c
                    la, lb, lc = (np.linalg.norm(x, axis=1) for x in (A, B_, C))
                    num = (A * np.cross(B_, C)).sum(1); den = la * lb * lc + (A * B_).sum(1) * lc + (B_ * C).sum(1) * la + (C * A).sum(1) * lb
                    if abs(np.arctan2(num, den).sum() / (2 * np.pi)) > .5: deep = max(deep, off(c, tri[(np.abs(tri - c) < 3).all(2).any(1)]))
                note('в теле ' + part, deep, no)
    if prev:
        dt = 1 / hz
        base = np.array(m['at']) - np.array(prev['m']['at'])
        for key, now, was in [('голова всадника', man.get('Head'), prev['man'].get('Head')), ('таз всадника', man.get('LowerTorso') or man.get('Torso'), prev['man'].get('LowerTorso') or prev['man'].get('Torso'))] + [('кость ' + n, [f['bones'][n]], [prev['bones'][n]]) for n in ('Body', 'Head')]:
            if now and was:
                v = np.array(now[0][:3]) - np.array(was[0][:3]) - base
                if key in vel: note('рывок ' + key, np.linalg.norm(v - vel[key]), no)
                vel[key] = v
    prev = f
for k, (v, n) in worst.items(): print('%-28s %7.3f  кадр %d%s' % (k, v, n, ('  среднее %.3f' % np.mean(sums[k])) if k in sums else ''))
if 'таз' in sums: print('таз средний %.3f, от %.3f до %.3f' % (np.mean(sums['таз']), min(sums['таз']), max(sums['таз'])))
