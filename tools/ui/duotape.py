"""Сцены окна «Вдвоём»: моменты из нынешней игры, записанные целиком: кости, люди, сани, дорога, мелочь, брызги и камера. Окно проигрывает их живыми моделями (src/client/DuoFilm.luau).
python3 -I tools/ui/duotape.py rec throw      снять запись в облаке по черновику из out/draft (нужен RBX_KEY_FILE)
python3 -I tools/ui/duotape.py pack [throw]   собрать src/client/tapes/Duo<Сцена>.luau из записей out/trailer/duo_<сцена>.jsonl
Ровный ход: путь саней и камера сглажены, поворот быстрее сустава (TAME) размазан на соседние кадры, одиночный перескок убран.
Дорожка хранит только те кадры, без которых кубическая кривая ушла бы дальше допуска. После сборки проверка: скачок скорости дороги и камеры, угол каждой кости за кадр."""
import base64, json, math, os, pathlib, re, struct, subprocess, sys
import numpy as np
START_Z, FPS = -190, 30
KEEP = r'm:(fri|mate|sled|hill)_' # вещи друга и саней, сама горка
NEAR = 12 # studs: что ближе к камере, в момент не берётся, кроме саней, людей и хранителя
# scene, arg: сцена tools/preview/scenes и её слова. cut: кадры записи. rigs: чьи кости пишем, число это радиус от саней. still: без неё живёт поза одного кадра.
# back: зверь стоит дальше на столько studs до такого-то кадра, к другому возвращается на место. haze: брызги крупнее не берём. hill: камера едет по горке вместе с санями. later=(с какого кадра, на сколько позже, когда трогаются; в записи они срываются с места за один кадр, здесь разгон 10 кадров): сани, упряжка и ездоки из другого куска записи.
# cam: свои ключи камеры { кадр отрезка: глаз x y z, точка x y z, угол }, от точки stand, в осях саней (x вправо, y вверх, z назад); нет её, камера игры. hits: кадры удара о землю, там скачок законный.
SCENES = {
    # Левый нижний угол кадра занят подписью и картинками окна: сани и друг держатся в середине и справа. Камера всех сцен стоит справа от саней (x > 0) и смотрит на хранителя.
    'invite': dict(scene='pair', arg='film_1_husky', cut=(16, 152), world=1, sled='sled_husky', haze=3, back=('yeti_king', 5, 36, 50), # пыль приземления и морда закрывали друга
        cam={0: (5.5, 2.8, 10, -1, 5.8, 21, 56), 24: (5.8, 2.6, 9.2, -1, 6.5, 21, 56), 44: (9, 5, 5, -.5, 7.5, 15.5, 56), 56: (10, 6, 0, 0, 10.5, 12, 58), 66: (10.5, 7.5, -6, .5, 12, 9, 58), 76: (10.5, 8.5, -10, 1, 9, 8, 54), 90: (9.5, 9, -12, 1.5, 8.5, 9, 52), 104: (8.5, 10, -12.5, 2, 8, 10, 54), 136: (8, 11, -12.5, 2.5, 8, 12, 56)}),
    'throw': dict(scene='pair', arg='stun_1_husky_tidy_laneC', cut=(36, 156), world=1, sled='sled_husky',
        cam={0: (13.5, 11.5, -13, 0, 9.2, 14, 52), 62: (12.5, 11, -11.5, 0, 9.6, 17, 50), 104: (11, 10.5, -8.5, 0, 10.5, 24, 48), 120: (11.3, 10.7, -9, 0, 10.5, 23, 48)}),
    'bat': dict(scene='pair', arg='foe_2_moss_face_tidy', cut=(14, 142), world=2, sled='sled_moss', away=('giant_mole',), # крот вылезает у самой камеры
        cam={0: (8, 13, -10, 2.5, 10, 12, 60), 48: (9, 12.5, -9, 2, 11, 14, 60), 64: (12.5, 11, -4, 1.5, 11.5, 9, 56), 84: (13, 11.5, -5, 2, 13, 12, 58), 104: (13, 13, -8, 2.5, 14, 18, 60), 128: (9, 13.5, -11, 3, 11.5, 18, 60)}),
    'swap': dict(scene='pair', arg='swap_3_crystal_new_tidy', cut=(4, 136), world=3, sled='sled_crystal', drop='b5e2f17|^m:tr', tiny=.014, hill=True, # вожжи, 144 куска верёвки, и следы: на горке они висят в воздухе
        cam={0: (12, 9, -9, 1.5, 5, 10, 58), 24: (13, 7, -8, 1.5, 7, 9, 54), 48: (12.5, 5.5, -7, .6, 8.5, 5.5, 50), 80: (13, 5, -5, .6, 8.5, 4, 50), 96: (14.5, 7, 0, 0, 6.5, 4.5, 54), 112: (15, 9, 5, -1, 5, 5, 58), 132: (15.5, 10.5, 9, -3, 4, 5, 58)}),
    'save': dict(scene='dive', arg='6:0:330:1:d6:me:film', cut=(6, 168), world=6, sled='sled_husky', stand=(170.5, 0, 164.6), later=(70, 150, 142), # пока камера у головы дракона, сани берутся из более позднего куска записи, где они уезжают
        cam={0: (13, 9, -13, 2, 4.5, 8, 60), 18: (13.5, 9.5, -13, 2, 5, 8.5, 60), 36: (15, 13, -11, 3, 16, 15, 58), 54: (15, 20, -8, 3, 24.5, 20, 56), 80: (13, 32, -4, 4, 28.5, 24, 50), 108: (13, 33, -3, 4, 29, 25, 46), 140: (28, 22, -52, 1, 7, -4, 58), 162: (29, 20, -56, 0, 5, -8, 58)}),
}
TOL = dict(bone=.014, root=.004, limb=.012, pos=.03, loose=.06, turn=.03) # радианы и studs
HEAR = {'roar', 'smash', 'crash', 'land', 'near', 'snow_hit', 'snow_throw', 'snow_kick', 'snow_shake', 'bong', 'oops', 'bo_fly', 'whoosh', 'creak', 'flap', 'fire'} # звуки момента, шаги и монеты не берём
TAME = 26 # градусов за кадр в 1/30 с
MEN = ['LowerTorso', 'UpperTorso', 'Head', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand', 'RightUpperArm', 'RightLowerArm', 'RightHand', 'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot']
UP = {'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso', 'LeftUpperArm': 'UpperTorso', 'LeftLowerArm': 'LeftUpperArm', 'LeftHand': 'LeftLowerArm', 'RightUpperArm': 'UpperTorso', 'RightLowerArm': 'RightUpperArm', 'RightHand': 'RightLowerArm',
      'LeftUpperLeg': 'LowerTorso', 'LeftLowerLeg': 'LeftUpperLeg', 'LeftFoot': 'LeftLowerLeg', 'RightUpperLeg': 'LowerTorso', 'RightLowerLeg': 'RightUpperLeg', 'RightFoot': 'RightLowerLeg'}

# --- повороты: x, y, z, w
def mul(a, b):
    ax, ay, az, aw = np.moveaxis(a, -1, 0); bx, by, bz, bw = np.moveaxis(b, -1, 0)
    return np.stack([aw*bx + ax*bw + ay*bz - az*by, aw*by - ax*bz + ay*bw + az*bx, aw*bz + ax*by - ay*bx + az*bw, aw*bw - ax*bx - ay*by - az*bz], -1)
def inv(a): return a * np.array([-1, -1, -1, 1.])
def rot(q, v):
    t = 2 * np.cross(q[..., :3], v); return v + q[..., 3:] * t + np.cross(q[..., :3], t)
def unit(q): return q / np.linalg.norm(q, axis=-1, keepdims=True)
def smooth(q): # соседние кадры на одной полусфере
    q = unit(np.array(q, float))
    for i in range(1, len(q)):
        if (q[i] * q[i - 1]).sum() < 0: q[i] = -q[i]
    return q
def quat(m): # строки матрицы 3x3
    m = np.array(m, float).reshape(3, 3); t = np.trace(m)
    if t > 0: s = math.sqrt(t + 1) * 2; return [(m[2,1]-m[1,2])/s, (m[0,2]-m[2,0])/s, (m[1,0]-m[0,1])/s, s/4]
    i = int(np.argmax(np.diag(m))); j, k = (i+1) % 3, (i+2) % 3; s = math.sqrt(max(1e-9, 1 + m[i,i] - m[j,j] - m[k,k])) * 2
    q = [0, 0, 0, (m[k,j]-m[j,k])/s]; q[i], q[j], q[k] = s/4, (m[j,i]+m[i,j])/s, (m[k,i]+m[i,k])/s; return q

# --- запись
def load(name):
    out, now, look = [], {}, {}
    for line in open(f'out/trailer/duo_{name}.jsonl'):
        f = json.loads(line)
        if 'cut' in f: continue
        for a in f['ad']: look[a[0]] = a; now[a[0]] = a[2]
        for m in f['mv']: now[m[0]] = m[1]
        for r in f['rm']: now.pop(r, None)
        f['parts'] = {k: (look[k], v) for k, v in now.items() if isinstance(v, list)}
        out.append(f)
    return out


def blur(x, s, turn=False):
    """сглаживание по кадрам; повороты складываются как четвёрки на одной полусфере"""
    r = int(3 * s + 1); k = np.exp(-(np.arange(-r, r + 1) / s) ** 2 / 2); k /= k.sum(); p = np.pad(x, ((r, r), (0, 0)), mode='reflect', reflect_type='odd') # за краями движение идёт дальше, а не замирает
    y = np.stack([np.convolve(p[:, i], k, 'valid') for i in range(x.shape[1])], 1); return unit(y) if turn else y
def steps(q): return np.degrees(2 * np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(-1)), 0, 1)))
def tame(q):
    """одиночный перескок (кость мигнула в другую позу и вернулась) убирается, быстрый поворот раскладывается на соседние кадры"""
    q = smooth(q); n = len(q)
    if steps(q).max(initial=0) <= TAME: return q
    fix = q.copy()
    for i in np.nonzero(steps(q) > TAME)[0]:
        for j in range(max(0, i - 2), min(n, i + 4)):
            w = q[max(0, j - 2):j + 3]; d = 2 * np.arccos(np.clip(np.abs(w @ w.T), 0, 1)); fix[j] = w[d.sum(1).argmin()]
    q = smooth(fix); s = .8
    while steps(q).max() > TAME and s < 5:
        mask = np.zeros(n); mask[:-1][steps(q) > TAME * .7] = 1; mask = np.minimum(1, blur(mask[:, None], 2.5)[:, 0] * 2.5)[:, None]; b = blur(q, s, True); q = smooth(q * (1 - mask) + b * mask); s += .3
    return q
def curve(k, v, n):
    """кубическая кривая по ключам, как её считает DuoFilm: касательная по соседям"""
    k = np.array(k); t = np.arange(n)
    if len(k) == 1: return np.repeat(v[:1], n, 0)
    m = np.empty_like(v); m[0] = (v[1] - v[0]) / (k[1] - k[0]); m[-1] = (v[-1] - v[-2]) / (k[-1] - k[-2])
    if len(k) > 2: m[1:-1] = (v[2:] - v[:-2]) / (k[2:] - k[:-2])[:, None]
    i = np.clip(np.searchsorted(k, t, 'right') - 1, 0, len(k) - 2); h = (k[i + 1] - k[i])[:, None]; u = (t - k[i])[:, None] / h
    return v[i] * (2*u**3 - 3*u**2 + 1) + m[i] * h * (u**3 - 2*u**2 + u) + v[i + 1] * (3*u**2 - 2*u**3) + m[i + 1] * h * (u**3 - u**2)
def keys(x, tol, turn):
    n = len(x)
    def miss(y): return 2 * np.arccos(np.clip(np.abs((unit(y) * x).sum(-1)), 0, 1)) if turn else np.linalg.norm(y - x, axis=-1)
    if miss(np.repeat(x[:1], n, 0)).max() <= tol: return [0]
    k = [0, n - 1]
    while True:
        e = miss(curve(k, x[k], n))
        if e.max() <= tol or len(k) == n: return k
        for a, b in list(zip(k[:-1], k[1:])):
            if b - a > 1 and e[a:b + 1].max() > tol: k.append(a + 1 + int(e[a + 1:b].argmax()))
        k = sorted(set(k))
class Out:
    def __init__(self): self.b, self.n = bytearray(), 0
    def u8(self, *v): self.b += bytes(v)
    def u16(self, v): self.b += struct.pack('<H', v)
    def f(self, *v): self.b += struct.pack(f'<{len(v)}f', *map(float, v))
    def s(self, t): self.u8(len(t)); self.b += t.encode()
    def quat(self, v): v = v if v[3] >= 0 else -v; self.b += struct.pack('<3h', *[round(float(c) * 32767) for c in v[:3]])
    def turn(self, q, tol):
        q = smooth(q); k = keys(q, tol, True); self.u8(len(k), *k); self.n += len(k)
        for i in k: self.quat(q[i])
    def move(self, p, tol, unit=128): # unit: долей в одном stud
        k = keys(p, tol, False); self.u8(len(k), *k); self.n += len(k)
        for i in k: self.b += struct.pack('<3h', *[max(-32767, min(32767, round(float(c) * unit))) for c in p[i]])

def late(F, o):
    if 'later' not in o: return
    t, by, go = o['later']; a = o['cut'][0] + t; body = f"m:{o['sled']}/Body__Skin"; at = next(v for l, v in F[a]['parts'].values() if l[1] == body)
    far = lambda k, i: F[i]['parts'][k][1][:3] if k in F[i]['parts'] else None
    mine = [k for k, (l, v) in F[a]['parts'].items() if math.dist(v[:3], at[:3]) < 40 and far(k, a + by) and far(k, len(F) - 1) and math.dist(far(k, a + by), far(k, len(F) - 1)) > 20]
    crew = [h[1] for h in F[a + by]['hb'] if 'Head' in h[2] and math.dist(h[2]['Head'][:3], at[:3]) < 12]; end = {x[5]: x[3] for x in F[-1]['tb']}; team = {x[5] for x in F[a + by]['tb'] if math.dist(x[3][:3], at[:3]) < 45 and x[5] in end and math.dist(x[3][:3], end[x[5]][:3]) > 20}
    def mix(x, y, u, q): # место и поворот между двумя кадрами записи; q: с какого числа кватернион
        x, y = np.array(x, float), np.array(y, float)
        if q is not None and (x[q:] * y[q:]).sum() < 0: y[q:] = -y[q:]
        z = x * (1 - u) + y * u
        if q is not None: z[q:] /= np.linalg.norm(z[q:])
        return z.tolist()
    new = []
    for i in range(a, o['cut'][1] + 1):
        n = max(0, i - o['cut'][0] - go); w = (o['cut'][0] + go + by if n else i + by) + (n * n / 20 if n < 10 else n - 5); j, u = int(w), w % 1; f, g, h = dict(F[i]), F[j], F[j + 1]
        f['parts'] = {**f['parts'], **{k: (g['parts'][k][0], mix(g['parts'][k][1], h['parts'][k][1], u, None)) for k in mine}}; man = {x[1]: x[2] for x in h['hb']}; pet = {x[5]: x for x in h['tb']}
        f['hb'] = [x for x in f['hb'] if x[1] not in crew] + [[*x[:2], {p: mix(v, man[x[1]][p], u, None) for p, v in x[2].items()}, *x[3:]] for x in g['hb'] if x[1] in crew]
        f['tb'] = [x for x in f['tb'] if x[5] not in team] + [[*x[:3], mix(x[3], pet[x[5]][3], u, 3), {q: mix(v[-4:], pet[x[5]][4][q][-4:], u, 0) for q, v in x[4].items()}, *x[5:]] for x in g['tb'] if x[5] in team]; new.append(f)
    F[a:o['cut'][1] + 1] = new; print('   сани позже:', len(mine), 'деталей, ездоки', crew, 'звери', len(team))

def scene(name, o):
    F = load(name); a, b = o['cut']; late(F, o); d = np.array([f['sd'][0] for f in F]); N = b - a; n = N + 1; G = F[a:b + 1]; assert N < 256
    def home(p): p = np.array(p, float); p[:, 2] -= START_Z - d[a:b + 1]; return p # оси саней: место саней на дороге это ноль
    e = d[a:b + 1]; ends = np.concatenate([2 * e[0] - e[30:0:-1], e, 2 * e[-1] - e[-2:-32:-1]]) # за краями отрезка сани едут с той же скоростью
    path = blur(ends[:, None], o.get('ride', 4.5))[30:30 + n, 0]; path -= path[0]
    v0 = np.diff(d[a:b + 1]) * FPS; v1 = np.diff(path) * FPS; way = np.stack([path * 0, path * 0, -path], 1)
    # камера
    raw = np.array([f['c'] for f in G], float); eye = home(raw[:, :3]); turn = smooth([quat(c[3:]) for c in raw]); fov = np.array([[f['v']] for f in G])
    if o.get('cam'):
        k = sorted(o['cam']); v = np.array([o['cam'][i] for i in k], float); c = curve(k, v, n); spot = np.array(o.get('stand', (0, 0, 0)), float); eye, look, fov = c[:, :3] + spot, c[:, 3:6] + spot, c[:, 6:]
        z = unit(eye - look); x = unit(np.cross(np.array([[0, 1., 0]]), z)); y = np.cross(z, x); turn = smooth([quat(np.stack([x[i], y[i], z[i]], 1)) for i in range(n)])
        if o.get('hill'):
            on = home([next(v for l, v in f['parts'].values() if l[1] == f"m:{o['sled']}/Body__Skin")[:3] for f in G]); eye = eye + blur(blur(on, 4), 4)
    s = o.get('soft', 3.2); eye, turn, fov = blur(blur(eye, s), s), blur(blur(turn, s, True), s, True), blur(blur(fov, s), s)
    # звери: хранитель, упряжка и кто ещё стоит рядом
    rigs = []
    for id_ in dict.fromkeys(t[5] for f in G for t in f['tb']):
        rows = [next((x for x in f['tb'] if x[5] == id_), None) for f in G]; t = next(r for r in rows if r)
        if t[0].startswith('arrive_') or t[0] in o.get('away', ()): continue
        runs = []; [runs[-1].append(i) if runs and runs[-1][-1] == i - 1 else runs.append([i]) for i, r in enumerate(rows) if r]; run = max(runs, key=len); i0, i1 = run[0], run[-1] # игра прячет зверя за краем кадра: вне своих кадров его нет и здесь
        if len(run) < 8: continue
        rows = [rows[min(i1, max(i0, i))] for i in range(n)]; root = np.array([r[3][:3] for r in rows], float); root[:, 2] -= START_Z - d[[a + min(i1, max(i0, i)) for i in range(n)]]
        if o.get('back', [0])[0] == t[0]: _, by, t0, t1 = o['back']; u = np.clip((np.arange(n) - t0) / (t1 - t0), 0, 1); root[:, 2] += by * (1 - u * u * (3 - 2 * u))
        if root[i0:i1 + 1, 1].max() < -50 or np.linalg.norm(root - eye, axis=1)[i0:i1 + 1].min() > 30 + 130 * t[2]: continue
        rigs.append(dict(kind=t[0], look=(t[1] or t[0]).split(':')[0], k=t[2], i0=i0, i1=i1, root=root, turn=tame([r[3][3:] for r in rows]), raw={q: smooth([r[4][q][-4:] for r in rows]) for q in t[4]}))
        rigs[-1]['bones'] = {q: tame(x) for q, x in rigs[-1]['raw'].items()}
    # люди
    men = []; hs = {}
    for f in F: hs.update(f.get('hs') or {})
    for h in G[N // 2]['hb']:
        rows = [next((x for x in f['hb'] if x[1] == h[1]), None) for f in G]
        if None in rows or not all(p in rows[0][2] for p in MEN) or np.abs(home([r[2]['LowerTorso'][:3] for r in rows])).max() > 200: continue
        g = {p: (home([r[2][p][:3] for r in rows]), smooth([r[2][p][3:] for r in rows])) for p in MEN}; joints, limbs = {}, []
        for p in MEN[1:]:
            (pa, qa), (pb, qb) = g[UP[p]], g[p]; rel = smooth(mul(inv(qa), qb)); far = rot(inv(qa), pb - pa)
            # сустав: точка a у родителя и b у детали, far = a + rel*b во всех кадрах
            A = np.zeros((3 * n, 6)); A[:, :3] = np.tile(np.eye(3), (n, 1))
            for k in range(3): A[:, 3 + k] = -rot(rel, np.eye(3)[k][None].repeat(n, 0)).reshape(-1)
            x, *_ = np.linalg.lstsq(np.vstack([A, np.eye(6) * .02]), np.concatenate([far.reshape(-1), np.zeros(6)]), rcond=None)
            joints[p] = (x[:3], x[3:], np.abs(A @ x - far.reshape(-1)).max()); limbs.append(tame(rel))
        men.append(dict(id=h[1], g=g, root=g['LowerTorso'][0], turn=tame(g['LowerTorso'][1]), limbs=limbs, joints=joints))
    # детали. Якорь 0: стоит в мире, 1: едет с дорогой саней, 2: сани, дальше детали людей. Что держится за якорь неподвижно, дорожек не требует
    body = f"m:{o['sled']}/Body__Skin"; list_ = {}
    for i, f in enumerate(G):
        for k, (l, v) in f['parts'].items(): list_.setdefault(k, []).append((i, l, v))
    sl = next(L for L in list_.values() if L[0][1][1] == body); assert len(sl) == n; sled = dict(pos=home([v[:3] for _, _, v in sl]), turn=tame([quat(v[3:]) for _, _, v in sl]))
    hang = [(2, sled['pos'], sled['turn'])] + [(3 + j * 15 + k, m['g'][p][0], m['g'][p][1]) for j, m in enumerate(men) for k, p in enumerate(MEN)]
    aim = -np.stack([2 * (turn[:, 0] * turn[:, 2] + turn[:, 1] * turn[:, 3]), 2 * (turn[:, 1] * turn[:, 2] - turn[:, 0] * turn[:, 3]), 1 - 2 * (turn[:, 0] ** 2 + turn[:, 1] ** 2)], 1)
    lens = eye + way; cone = np.radians(fov[:, 0] / 2); cone = np.arctan(np.tan(cone) * math.hypot(1, 2.25)) # экран телефона 2,16
    def seen(p, r, idx): # видна ли в кадре шаром, с запасом на тень
        v = p - lens[idx]; far = np.linalg.norm(v, axis=1); ang = np.arccos(np.clip((v * aim[idx]).sum(1) / np.maximum(far, 1e-6), -1, 1)); side = np.arcsin(np.clip((r + 7) / np.maximum(far, r + 7), 0, 1))
        return bool(((ang < cone[idx] + side) & (r / np.maximum(far, 1) > o.get('tiny', .0045))).any())
    things, gone = [], dict(вне=0, миг=0, близко=0); close = []; rigs = [r for r in rigs if seen((r['root'] + way)[r['i0']:r['i1'] + 1], 9 * r['k'], np.arange(r['i0'], r['i1'] + 1))] # упряжка за спиной камеры не нужна
    def seen_at(p, r, i): v = p - lens[i]; far = np.linalg.norm(v); return math.acos(np.clip((v * aim[i]).sum() / max(far, 1e-6), -1, 1)) < cone[i] + math.asin(min(1, r / max(far, r)))
    rows = []
    for L in list_.values(): # след на снегу это одна деталь, которую игра кладёт то тут, то там: каждое место отдельно
        if not re.match(r'm:tr\d_', L[0][1][1]): rows.append(L); continue
        cut_ = [0] + [i for i in range(1, len(L)) if math.dist(L[i][2][:3], L[i - 1][2][:3]) > 1.5] + [len(L)]
        rows += [L[x:y] for x, y in zip(cut_[:-1], cut_[1:]) if L[x][2][1] > -40]
    for L in rows:
        l = L[-1][1]; kind = l[1]
        if re.search(r'Double/|Player/|Me/', kind) or kind == 'h' or o.get('drop') and re.search(o['drop'], kind + l[4]): continue
        idx = np.array([x[0] for x in L]); i0, i1 = int(idx[0]), int(idx[-1])
        if len(L) < 3 or len(idx) != i1 - i0 + 1: gone['миг'] += 1; continue
        world = np.array([v[:3] for _, _, v in L], float); world[:, 2] -= START_Z - d[a]; q = smooth([quat(v[3:]) for _, _, v in L]); size = np.array([x[1][3] for x in L], float); r = np.linalg.norm(size, axis=1).max() / 2
        pos = world.copy(); pos[:, 2] += d[a + i0:a + i1 + 1] - d[a]; on = None
        for at, hp, hq in hang:
            if np.linalg.norm(hp[i0] - pos[0]) > 16: continue
            rel = rot(inv(hq[idx]), pos - hp[idx]); rq = smooth(mul(inv(hq[idx]), q)); far, off = (.16, 7) if ':fri_' in kind else (.05, 3) # одежда друга чуть отстаёт от тела
            if np.linalg.norm(rel - rel.mean(0), axis=1).max() < far and np.degrees(2 * np.arccos(np.clip(np.abs(rq @ rq[0]), 0, 1))).max() < off: on = (at, rel.mean(0), rq[0]); break
        if on: p, q, at = np.array([on[1]]), np.array([on[2]]), on[0]
        else:
            at = 0 if np.abs(np.diff(world, axis=0)).sum() <= np.abs(np.diff(pos, axis=0)).sum() else 1; p = world if at == 0 else pos
            if np.linalg.norm(p - p[0], axis=1).max() < .5 and 'Flame' not in kind or re.search('/(Sway|Float|Glint|Look|Wing|Stack)', kind): p, q = p[:1], q[:1] # ветки у дороги качаются едва, в кадре не видно
            if not seen((world if at == 0 else pos + way[idx]), r, idx): gone['вне'] += 1; continue
            m = np.array([rot(q, np.eye(3)[k][None].repeat(len(q), 0)) for k in range(3)]); c = world[:len(idx)]; v = lens[idx] - c; half = size / 2 # ближе NEAR к камере вещь закрывает сцену: клин во весь край кадра
            out = np.stack([np.maximum(np.abs((v * m[k][:len(v)] if len(m[k]) == len(v) else v * m[k][:1]).sum(1)) - half[:, k], 0) for k in range(3)], 1); far = np.linalg.norm(out, axis=1)
            tall = c[:, 1] + sum(np.abs(m[k][:len(v), 1] if len(m[k]) == len(v) else m[k][:1, 1]) * half[:, k] for k in range(3))
            if not re.search(KEEP, kind) and any(seen_at(c[j], r, idx[j]) for j in np.where((far < NEAR) & (tall > 1))[0]): gone['близко'] += 1; close.append((kind, round(float(far.min()), 1), int(idx[far.argmin()]))); continue
        alpha = np.array([x[1][5] for x in L]); big = size.max(0)
        if re.match(r'm:tr\d_', kind) and at == 0: # ложится сразу целым, таять ему здесь некогда
            j = len(p) // 2 if len(p) > 1 else 0; p, q, big, size, alpha = p[j:j + 1], q[min(j, len(q) - 1):][:1], size[len(size) // 2], size[:1] * 0 + size[len(size) // 2], alpha[:1] * 0 + np.median(alpha)
        things.append(dict(kind=kind, color=l[4], big=big, grow=size / np.maximum(big, 1e-3), alpha=alpha, neon=l[6], at=at, i0=i0, i1=i1, p=p, q=tame(q) if len(q) > 2 else q))
    still = [t for t in things if len(t['p']) == 1 and t['at'] == 0 and t['i0'] <= 1 and t['i1'] >= N - 1]; live = [t for t in things if not any(t is x for x in still)]
    # брызги: что, где и в каком кадре
    puffs, sorts = [], []
    for i, f in enumerate(G):
        for x in f['b']:
            p = np.array(x[:3], float); p[2] -= START_Z - d[a + i]; rest = x[3:14] + ([0, 1, 0] if x[9] >= 90 else [round(c, 1) for c in x[14:17]])
            if not 7 < np.linalg.norm(p - eye[i]) < 110 or i == 0 or rest[3] > o.get('haze', 99): continue
            if rest not in sorts: sorts.append(rest)
            puffs.append((i, sorts.index(rest), p))
    # упаковка
    w = Out(); size = {}; last = [0]; art = sorted({re.split('[:/]', t['kind'])[1] for t in things if ':' in t['kind']} | {r['kind'] for r in rigs}); w.u16(len(art)); [w.s(x) for x in art]
    def mark(t): size[t] = len(w.b) - last[0]; last[0] = len(w.b)
    w.f(N, path[-1], o['world']); w.move(way / 4, .006); w.move(eye, .012); w.turn(turn, .0015); w.move(np.concatenate([fov, fov * 0, fov * 0], 1), .02); mark('камера')
    w.u8(len(rigs))
    for r in rigs:
        w.s(r['kind']); w.s(r['look']); w.f(r['k']); w.u8(r['i0'], r['i1']); w.move(r['root'], TOL['pos']); w.turn(r['turn'], TOL['root']); w.u8(len(r['bones']))
        for q, x in r['bones'].items(): w.s(q); w.turn(x, TOL['root' if re.match('Body|Chest|Neck', q) else 'bone'])
    mark('звери'); w.u8(len(men))
    for m in men:
        for p in MEN:
            x = hs[m['id'] + '/' + p]; A, B, _ = m['joints'].get(p, ((0, 0, 0), (0, 0, 0), 0)); w.f(*x[:3], *A, *B); w.b += bytes.fromhex(x[3])
        w.move(m['root'], .02); w.turn(m['turn'], TOL['root'])
        for q in m['limbs']: w.turn(q, TOL['limb'])
    mark('люди'); w.move(sled['pos'], .02); w.turn(sled['turn'], TOL['root']); names = sorted({t['kind'] for t in things}); w.u16(len(names)); [w.s(x) for x in names]
    def look(t): w.u16(names.index(t['kind'])); w.b += bytes.fromhex(t['color']); w.u8(round(255 * float(t['alpha'].min()))); w.f(*t['big'])
    w.u16(len(still))
    for t in still: look(t); w.f(*t['p'][0]); w.quat(t['q'][0])
    mark('мир'); w.u16(len(live))
    cost = {}
    for t in live:
        was_ = len(w.b); look(t); w.u8(t['at'], t['i0'], t['i1']); w.f(*t['p'][0]); hide = 1 - t['alpha']; fade = (hide / max(1e-3, hide.max()))[:, None]
        rows = [(w.move, t['p'] - t['p'][0], TOL['loose'], 64), (w.turn, t['q'], TOL['turn']), (w.move, t['grow'], .03, 16000), (w.move, np.concatenate([fade, fade * 0, fade * 0], 1), .06, 16000)]
        on = [len(keys(x, tol, f == w.turn)) > 1 for f, x, tol, *_ in rows]; w.u8(sum(1 << j for j, v in enumerate(on) if v)) # что меняется, у того дорожка
        for v, (f, x, tol, *more) in zip(on, rows):
            if v: f(x, tol, *more)
            elif f == w.turn: w.quat(x[0])
        q = cost.setdefault((t['kind'], t['color'], t['at'] if t['at'] < 2 else 2), [0, 0]); q[0] += 1; q[1] += len(w.b) - was_
    if os.environ.get('COST'): print(sorted(((v[1], v[0], k) for k, v in cost.items()), reverse=True)[:14])
    mark('живое'); w.u8(len(sorts))
    for x in sorts:
        w.u8(min(255, int(x[0]))); w.b += bytes.fromhex(x[1]) + bytes.fromhex(x[2]); w.f(*x[3:14])
    w.u16(len(puffs))
    for i, k, p in puffs: w.u8(i, k); w.f(*p)
    loud = [(i, x) for i, f in enumerate(G) if i for x in f['a'] if x[0] in HEAR]; w.u16(len(loud))
    for i, x in loud: w.u8(i); w.s(x[0]); w.f(x[1], x[2])
    mark('брызги')
    print("   вплотную к камере:", sorted(set(close)))
    print(f"== {name}: {N / FPS:.2f} с, {len(w.b) // 1024} КБ {size}, ключей {w.n}; звери {[r['kind'] for r in rigs]}, людей {len(men)}, мир {len(still)}, живое {len(live)} (якоря {sum(t['at'] > 1 for t in live)}), убрано {gone}, брызг {len(puffs)}; суставы разошлись на {max([j[2] for m in men for j in m['joints'].values()], default=0):.3f}")
    if os.environ.get('COUNT'): # чего в кадре больше: в самом заезде, с которого снято, или здесь
        kits, geo = (json.load(open(f'out/preview/{x}.json')) for x in ('kits', 'geo'))
        def tri(kind): q = re.split('[:/]', kind); m = kits.get(q[1], {}).get('m', {}).get(q[2]) if len(q) == 3 else None; return len(m['p']) // 9 if m else 12
        def body(kind): return sum(len(v) // 9 for k, v in geo.items() if k.split('/')[0] == kind)
        ride = [(len(f['parts']), sum(':' in l[1] for l, _ in f['parts'].values()), sum(tri(l[1]) for l, _ in f['parts'].values()) + sum(body(x[0]) for x in f['tb'] if x[3][1] > -60), len(f['tb'])) for f in G[::10]]
        here = [(len(on), sum(':' in t['kind'] for t in on), sum(tri(t['kind']) for t in on) + sum(body(r['kind']) for r in rigs if r['i0'] <= i <= r['i1']), sum(r['i0'] <= i <= r['i1'] for r in rigs)) for i in range(0, n, 10) for on in [[t for t in things if t['i0'] <= i <= t['i1']]]]
        for what, x in (('заезд', ride), ('момент', here)): print('  ', what, 'деталей, из них мешей, треугольников, зверей:', [round(float(v)) for v in np.mean(x, 0)], 'больше всего', [int(v) for v in np.max(x, 0)])
    # проверка ровного хода
    def jump(x): return np.linalg.norm(x[2:] - 2 * x[1:-1] + x[:-2], axis=1) * FPS
    gaze = eye + aim * 20
    print(f"   дорога: скорость {v1.min():.0f}..{v1.max():.0f}, скачок за кадр {np.abs(np.diff(v1)).max():.1f} (в записи {np.abs(np.diff(v0)).max():.1f}) studs/с; камера {jump(eye).max():.1f} и {jump(gaze).max():.1f} (в записи {jump(home(raw[:, :3])).max():.1f}) на кадрах {jump(eye).argmax() + 1}, {jump(gaze).argmax() + 1}")
    def worst(set_): return sorted(((round(float(steps(x).max())), q, int(steps(x).argmax()) + 1) for q, x in set_), reverse=True)[:5]
    was = worst([(r['kind'] + '.' + q, x) for r in rigs for q, x in r['raw'].items()]); now = worst([(r['kind'] + '.' + q, x) for r in rigs for q, x in r['bones'].items()] + [(f'человек{j}.{p}', x) for j, m in enumerate(men) for p, x in zip(MEN[1:], m['limbs'])])
    print('   угол кости за кадр:', now, 'в записи', was); print('   скачок места:', sorted([(round(float(jump(r['root']).max())), r['kind'], int(jump(r['root']).argmax()) + 1) for r in rigs] + [(round(float(jump(m['root']).max())), f'человек{j}', int(jump(m['root']).argmax()) + 1) for j, m in enumerate(men)], reverse=True)[:4])
    return bytes(w.b)

def pack(list_):
    pathlib.Path('src/client/tapes').mkdir(exist_ok=True)
    for name in list_:
        t = base64.b64encode(scene(name, SCENES[name])).decode(); p = f'src/client/tapes/Duo{name.capitalize()}.luau'
        assert len(t) < 199000, f'{name}: сценарий Roblox не длиннее 200000 букв, здесь {len(t)}'
        pathlib.Path(p).write_text(f'--!strict\n-- Собрано tools/ui/duotape.py: момент окна «Вдвоём», записанный в настоящем заезде. Руками не править.\nreturn "{t}"\n'); print('  ', p, len(t) // 1024, 'КБ')
def rec(name):
    o = SCENES[name]; read = lambda p: pathlib.Path(p).read_text()
    src = read('tools/preview/dress.luau') + '\n'.join(map(read, ['tools/preview/head.luau', 'tools/promo/trailer/rec.luau', 'tools/ui/duotape.luau'])) + read(f"tools/preview/scenes/{o['scene']}.luau").replace('--ARG', o['arg'])
    real = 'game:GetService("Players"):CreateHumanoidModelFromDescription('
    src = src.replace(real, 'Dressed(').replace('local m = Dressed(...)', f'local m = {real}...)', 1)
    p = f'out/trailer/duo_{name}'; pathlib.Path(p + '.luau').write_text(src)
    env = {**os.environ, 'RBX_VERSION': os.environ.get('RBX_VERSION') or read('out/draft').strip()}
    with open(p + '.log', 'w') as log: subprocess.run(['bash', 'tools/roblox/run_luau.sh', p + '.luau'], stdout=log, stderr=subprocess.STDOUT, env=env)
    subprocess.run(['python3', '-I', 'tools/promo/trailer/tape.py', p], check=True)
if __name__ == '__main__':
    if sys.argv[1] == 'rec': [rec(n) for n in sys.argv[2:]]
    else: pack(sys.argv[2:] or list(SCENES))
