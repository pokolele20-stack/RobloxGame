"""Сцены окна «Вдвоём»: настоящее движение из заезда, записанное костями, а не картинками. Окно проигрывает его живыми моделями (src/client/DuoFilm.luau).
python3 -I tools/ui/duotape.py rec throw      снять запись в облаке по черновику из out/draft (нужен RBX_KEY_FILE)
python3 -I tools/ui/duotape.py pack           собрать src/client/DuoTape.luau из всех записей out/trailer/duo_*.jsonl
Стык круга: из записи берётся отрезок, концы которого похожи, и последние кадры плавно переводятся в позу первых, сустав за суставом.
Каждая дорожка хранит только те кадры, без которых поза ушла бы дальше допуска."""
import base64, json, math, os, pathlib, re, struct, subprocess, sys
import numpy as np
START_Z = -190
# scene, arg: сцена tools/preview/scenes и её слова. rigs: чьи кости пишем, first: какой по счёту с таким именем (упряжка каюра стоит раньше чужих).
# loop: где искать начало и конец круга, кадры. cut: один отрезок, стык в игре закрывает снег. after: переводить начало круга (запись после конца есть, до начала нет).
# pin: хранитель стоит, а сани уже едут, и в заезде его в это время отодвигает назад со стоящими лапами: на сколько studs, через кадр, с какого кадра. Здесь это снимается.
# lift: друг приземляется на голову дракона и в заезде на треть секунды уходит в неё до плеч; здесь он приподнят, (кадр круга, studs).
# origin: где стоит дорога этого места, x и y. still: неподвижные куски мира из записи. climb: камера поднимается вместе с санями. flip: цвета людей наоборот, друг всегда синий.
SCENES = {
    'invite': dict(scene='pair', arg='film_1_husky', rigs=['yeti_king'], sled='sled_husky', cut=(34, 172), loose=r'm:snowball/', pin=(63, [.0, 1.4, 2.7, 3.9, 5.2, 6.1, 6.6, 7.2, 7.8, 8.3, 8.8, 9.4, 9.9, 10.3, 10.8, 11.2, 11.6, 12.0, 12.4, 12.7, 13.0, 13.3, 13.5, 13.7, 13.9, 14.1, 14.3, 14.35, 14.4, 14.5]), still=r'm:start_gate/'),
    'throw': dict(scene='pair', arg='stun_1_husky_tidy_laneC', rigs=['yeti_king'], sled='sled_husky', loop=((30, 62), (160, 250)), loose=r'm:snowball/', melt=12),
    'bat': dict(scene='pair', arg='foe_2_moss_face_tidy', rigs=['forest_leshy'], sled='sled_moss', loop=((0, 7), (132, 137)), loose=r'm:mate_|t:snowball', melt=20, after=True),
    'swap': dict(scene='pair', arg='swap_3_crystal_new_tidy', rigs=['crystal_dimetrodon'], sled='sled_crystal', cut=(20, 160), loose=r'm:mate_pan|t:snowball', still=r'm:hill_crystal_', climb=True),
    'save': dict(scene='dive', arg='6:0:330:1:d6:me:film', rigs=['inferno_dragon'], sled='sled_husky', cut=(28, 190), loose=r'm:mate_pan', flip=True, lift=((50, 0), (52, .6), (53, 1.3), (54, 1.9), (55, 1.85), (56, 1.6), (57, 1.75), (60, 1.75), (61, .3), (62, 0), (65, 0), (66, .3), (67, .7), (69, .5), (72, 0), (75, 0), (77, .5), (79, .35), (82, .25), (122, .25), (128, 0)), origin=(-20, -8.4)),
}
TOL = dict(bone=.022, leg=.006, turn=.004, pos=.05) # радианы, радианы, studs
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

class Track:
    """pos (N,3) и rot (N,4) в осях саней; любое может отсутствовать"""
    def __init__(self, pos=None, rot=None): self.pos, self.rot = pos, rot
    def melt(self, a, b, k, after=False): # отрезок a..b, последние k кадров переводятся в те, что стоят перед a. after: первые k в те, что стоят за b
        if after:
            u = Track(None if self.pos is None else self.pos[::-1], None if self.rot is None else self.rot[::-1]); n = len(self.rot if self.pos is None else self.pos) - 1
            u = u.melt(n - b, n - a, k); return Track(None if u.pos is None else u.pos[::-1], None if u.rot is None else smooth(u.rot[::-1]))
        w = np.array([0. if i < b - a - k else (lambda u: u*u*(3-2*u))((i - (b - a - k)) / k) for i in range(b - a + 1)])[:, None]
        idx = np.arange(a, b + 1); back = np.clip(idx - (b - a), 0, None)
        def mix(x, turn):
            p, q = x[idx].copy(), x[back].copy()
            if turn:
                s = np.sign((p * q).sum(-1, keepdims=True)); s[s == 0] = 1; r = unit(p * (1 - w) + q * s * w); return smooth(r)
            return p * (1 - w) + q * w
        return Track(None if self.pos is None else mix(self.pos, False), None if self.rot is None else mix(self.rot, True))
def keys(x, tol, turn):
    n, out, i = len(x), [0], 0
    while i < n - 1:
        j = i + 1
        while j + 1 < n and j + 1 - i <= 60:
            u = (np.arange(1, j + 1 - i) / (j + 1 - i))[:, None]; g = x[i] * (1 - u) + x[j + 1] * u; w = x[i + 1:j + 1]
            err = 2 * np.arccos(np.clip(np.abs((unit(g) * w).sum(-1)), 0, 1)) if turn else np.linalg.norm(g - w, axis=-1)
            if err.max() > tol: break
            j += 1
        out.append(j); i = j
    if len(out) == 2 and (2 * math.acos(min(1, abs(float((x[0] * x[-1]).sum())))) if turn else np.linalg.norm(x[0] - x[-1])) < tol: out = [0]
    return out
class Out:
    def __init__(self): self.b = bytearray()
    def u8(self, v): self.b.append(v)
    def f(self, *v): self.b += struct.pack(f'<{len(v)}f', *map(float, v))
    def s(self, t): self.u8(len(t)); self.b += t.encode()
    def turn(self, q, tol):
        k = keys(q, tol, True); self.u8(len(k)); self.b += bytes(k)
        for i in k:
            v = q[i] if q[i][3] >= 0 else -q[i]; self.b += struct.pack('<3h', *[round(float(c) * 32767) for c in v[:3]])
    def move(self, p, tol):
        k = keys(p, tol, False); self.u8(len(k)); self.b += bytes(k)
        for i in k: self.b += struct.pack('<3h', *[max(-32767, min(32767, round(float(c) * 128))) for c in p[i]])

def scene(name, o):
    F = load(name); n = len(F); d = np.array([f['sd'][0] for f in F])
    def home(p, i=None): p = np.array(p, float) - [*o.get('origin', (0, 0)), 0]; p[:, 2] -= START_Z - (d if i is None else d[i]); return p
    # звери
    def ids(kind): return [t[5] for t in F[0]['tb'] if t[0] == kind]
    rigs = []
    for kind in o['rigs']:
        kind, _, nth = kind.partition('#')
        all_ = [i for i in ids(kind) if abs(next(t for t in F[0]['tb'] if t[5] == i)[3][2] - (START_Z - d[0])) < 200]
        one = all_[int(nth or 0)]
        rows = [next(t for t in f['tb'] if t[5] == one) for f in F]
        root = Track(home([r[3][:3] for r in rows]), smooth([r[3][3:] for r in rows]))
        if o.get('pin'): root.pos[:, 2] -= np.interp(np.arange(n) - o['cut'][0] - o['pin'][0], np.arange(len(o['pin'][1])) * 2, o['pin'][1])
        bones = {b: Track(None, smooth([r[4][b][-4:] for r in rows])) for b in rows[0][4]}
        rigs.append((kind, rows[0][1], rows[0][2], root, bones))
    # люди: каюр и друг, у друга синяя куртка
    men = []
    for h in F[0]['hb']:
        if h[0] != 'Double': continue
        rows = [next((x for x in f['hb'] if x[1] == h[1]), None) for f in F]
        if None in (rows[o['cut'][0]:o['cut'][1] + 1] if o.get('cut') else rows): continue
        some = next(r for r in rows if r); rows = [r or some for r in rows]
        g = {p: (np.array([r[2][p][:3] for r in rows], float), smooth([r[2][p][3:] for r in rows])) for p in MEN}
        blue = F[0]['hs'][h[1] + '/UpperTorso'][3] == '1d74d8'
        joints = {}
        for p in MEN[1:]:
            (pa, qa), (pb, qb) = g[UP[p]], g[p]; rel = smooth(mul(inv(qa), qb)); far = rot(inv(qa), pb - pa)
            # сустав: точка a у родителя и b у детали, a = far + rel*b во всех кадрах
            A = np.zeros((3 * n, 6)); A[:, :3] = np.tile(np.eye(3), (n, 1))
            for k in range(3): A[:, 3 + k] = -rot(rel, np.eye(3)[k][None].repeat(n, 0)).reshape(-1)
            x, *_ = np.linalg.lstsq(np.vstack([A, np.eye(6) * .02]), np.concatenate([far.reshape(-1), np.zeros(6)]), rcond=None)
            miss = np.abs(A @ x - far.reshape(-1)).max(); joints[p] = (x[:3], x[3:], miss); g[p + '~'] = rel
        spot = home(g['LowerTorso'][0])
        if o.get('lift') and blue != bool(o.get('flip')): spot[:, 1] += np.interp(np.arange(n) - o['cut'][0], *zip(*o['lift']))
        men.append(dict(blue=blue, id=h[1], root=Track(spot, g['LowerTorso'][1]), limbs=[Track(None, g[p + '~']) for p in MEN[1:]], joints=joints, g=g))
    men.sort(key=lambda m: m['blue'])
    # сани
    big = next(l[3][2] for l, _ in F[0]['parts'].values() if l[1] == f"m:{o['sled']}/Body__Skin")
    sled = [next((v for l, v in f['parts'].values() if l[1] == f"m:{o['sled']}/Body__Skin"), None) for f in F]
    sled = Track(home([v[:3] for v in sled]), smooth([quat(v[3:]) for v in sled]))
    # стык
    a, b = o.get('cut') or (None, None)
    if a is None:
        def pose(i): return np.concatenate([np.concatenate([t.rot[i] for _, _, _, _, bs in rigs for t in bs.values()]), np.concatenate([t.rot[i] for m in men for t in m['limbs']]), np.concatenate([r[3].pos[i] for r in rigs]) * .1])
        P = np.array([pose(i) for i in range(n)]); (a0, a1), (b0, b1) = o['loop']; V = np.gradient(P, axis=0) * 6
        best = min((float(np.linalg.norm(P[i] - P[j]) + np.linalg.norm(V[i] - V[j])), i, j) for i in range(a0 if o.get('after') else max(a0, o['melt']), a1) for j in range(b0, min(b1, n - 1 - (o['melt'] if o.get('after') else 0))))
        _, a, b = best; print(name, 'круг', a, b, 'кадров', b - a, f'разница поз {best[0]:.2f}')
    cut = (lambda t: Track(None if t.pos is None else t.pos[a:b + 1], None if t.rot is None else t.rot[a:b + 1])) if o.get('cut') else (lambda t: t.melt(a, b, o['melt'], o.get('after')))
    w = Out(); N = b - a; assert N < 256
    way = np.zeros((N + 1, 3)); way[:, 2] = -(d[a:b + 1] - d[a]) / 4
    if o.get('climb'):
        y = sled.pos[:, 1]; k = np.exp(-(np.arange(-24, 25) / 7.) ** 2); y = np.convolve(np.pad(y, 24, mode='edge'), k / k.sum(), 'valid'); way[:, 1] = (y[a:b + 1] - 4.4) / 4
    w.f(N, d[b] - d[a]); w.move(way, .012)
    w.u8(len(rigs)); size = {}
    for kind, look, k, root, bones in rigs:
        at = len(w.b); w.s(kind); w.s((look or kind).split(':')[0]); w.f(k); r = cut(root); w.move(r.pos, TOL['pos']); w.turn(r.rot, TOL['turn']); w.u8(len(bones))
        for bone, t in bones.items(): w.s(bone); w.turn(cut(t).rot, TOL['leg' if re.match('Leg|Body|Chest|Neck|Head', bone) else 'bone']) # лапы держатся дороги, на голове стоит друг: им допуск меньше
        size[kind] = len(w.b) - at
    w.u8(len(men))
    for m in men:
        w.u8(1 if m['blue'] != bool(o.get('flip')) else 2); r = cut(m['root']); w.move(r.pos, .03); w.turn(r.rot, TOL['turn'])
        for t in m['limbs']: w.turn(cut(t).rot, .018)
    size['люди'] = len(w.b) - sum(size.values())
    w.s(o['sled']); w.f(big); r = cut(sled); w.move(r.pos, .03); w.turn(r.rot, TOL['turn'])
    if not o.get('cut'): # стык: шаг через него против обычных шагов
        def turn(q): return np.degrees(2 * np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(-1)), 0, 1)))
        T = np.array([turn(cut(t).rot) for t in [*(t for r in rigs for t in r[4].values()), *(t for m in men for t in m['limbs'])]]); R = np.linalg.norm(np.diff(cut(rigs[0][3]).pos, axis=0), axis=1)
        gap = max(1 - abs((cut(t).rot[0] * cut(t).rot[-1]).sum()) for t in rigs[0][4].values())
        near = [N - 2, N - 1, 0, 1]; print(name, f'стык: начало и конец разошлись на {gap:.5f}; шаг костей у стыка {T[:, near].mean():.2f} град (в сцене в среднем {T.mean():.2f}, самый большой {T.mean(0).max():.2f}); шаг хранителя у стыка {R[near].max():.2f} studs (в сцене до {R.max():.2f}); перевод {T.mean(0)[-12:].max():.2f} град')
    # мелочь: снежки, брызги, сковорода, глыба. Живёт с кадра по кадр, тает уменьшением
    loose = {}
    if o.get('loose'):
        for i in range(a, b + 1):
            for k, (l, v) in F[i]['parts'].items():
                if re.match(o['loose'], l[1]): loose.setdefault(k, []).append((i, l, v))
    rows, whole = [], []
    for k, L in loose.items():
        if len(L) < 3: continue
        if not o.get('cut') and all(k in f['parts'] for f in F): # вещь есть всё время, как сковорода: переводится вместе со всеми
            v = [f['parts'][k][1] for f in F]; t = cut(Track(home([x[:3] for x in v]), smooth([quat(x[3:]) for x in v]))); whole.append([L[0][1], 0, N, np.array(L[0][1][3], float), t.pos, t.rot, np.ones(N + 1)]); continue
        big = np.array(max((l[3] for _, l, _ in L), key=lambda s: s[0]), float)
        scale = np.array([(l[3][0] / big[0]) * max(0, 1 - l[5]) ** .5 for _, l, _ in L]); i0 = L[0][0] - a; idx = [x[0] for x in L]
        if big.max() < .22 or scale.max() < .1 or idx[-1] - idx[0] != len(idx) - 1: continue
        p = home([v[:3] for _, _, v in L], idx)
        rows.append([L[0][1], i0, L[-1][0] - a, big, p, smooth([quat(v[3:]) for _, _, v in L]), scale])
    # что живо на обоих концах круга, должно совпасть: снежок в руке. Остальное на концах вырастает и тает
    def ramp(k): return np.array([(lambda u: u*u*(3-2*u))((i + 1) / (k + 1)) for i in range(k)])
    for r in rows if not o.get('cut') else []:
        if r[2] == N and r[1] > 0:
            twin = next((q for q in rows if q[1] == 0 and q[2] < N and np.linalg.norm(q[4][0] - r[4][-1]) < 2.5 and abs(q[3][0] - r[3][0]) < .3), None)
            k = min(8, len(r[4])); u = ramp(k)
            if twin: twin.append(1); r[4][-k:] += (twin[4][0] - r[4][-1]) * u[:, None]
            else: r[6][-k:] *= 1 - u
    for r in rows if not o.get('cut') else []:
        if r[1] == 0 and len(r) < 8 and r[2] < N: k = min(6, len(r[4])); r[6][:k] *= ramp(k)
    rows += whole; w.b += struct.pack('<H', len(rows)); at = len(w.b)
    for l, i0, i1, big, p, q, k, *_ in rows:
        w.s(l[1] if l[1][0] == 't' else l[1][2:]); w.b += bytes.fromhex(l[4]); w.f(*big); w.u8(i0); w.u8(i1)
        few = big.max() < .6; w.move(p, .25); w.turn(q[:1] if few else q, .3); w.move(np.stack([k, k * 0, k * 0], -1) * 8, .8)
    size['мелочь'] = len(w.b) - at; at = len(w.b)
    still = {}
    if o.get('still'):
        for f in F[:b + 1]:
            for x in f['ad']:
                if isinstance(x[2], list) and re.match(o['still'], x[1]) and abs(x[2][2] - (START_Z - d[a])) < 420: still.setdefault((x[1], round(x[2][0]), round(x[2][2] / 6)), x)
    w.u8(len(still))
    for x in still.values(): w.s(x[1][2:]); w.b += bytes.fromhex(x[4]); w.f(*x[3], x[2][0], x[2][1], x[2][2] - START_Z + d[a], *quat(x[2][3:]))
    size['мир'] = len(w.b) - at
    print(name, f'{N / 30:.2f} с, путь {d[b] - d[a]:.1f}, {len(w.b)} байт', size, 'мелочи', len(rows), 'суставы разошлись на', round(max(j[2] for m in men for j in m['joints'].values()), 3))
    return bytes(w.b), men, F

def lua(v): return '{ ' + ', '.join(f'{x:g}' for x in v) + ' }'
def pack():
    out, body = [], None
    for name, o in SCENES.items():
        if not pathlib.Path(f'out/trailer/duo_{name}.jsonl').exists(): print('нет записи', name); continue
        raw, men, F = scene(name, o); out.append((name, raw))
        if not body: body = (men, F[0]['hs'], F[0])
    men, hs, f0 = body; m = men[1]; lines = []
    for p in MEN:
        a, b, _ = m['joints'].get(p, ((0, 0, 0), (0, 0, 0), 0)); s = hs[m['id'] + '/' + p][:3]
        lines.append(f"\t{{ {json.dumps(p)}, {MEN.index(UP[p]) + 1 if p in UP else 0}, {lua(np.round(a, 3))}, {lua(np.round(b, 3))}, {lua(s)} }},")
    text = '--!strict\n-- Собрано tools/ui/duotape.py: движение сцен окна «Вдвоём», записанное в настоящем заезде. Руками не править.\nlocal T = {}\n-- Тело R15: деталь, к какой крепится, точка сустава у неё и у себя, размер.\nT.body = {\n' + '\n'.join(lines) + '\n} :: { any }\nT.films = {\n'
    for name, raw in out: text += f'\t{name} = "{base64.b64encode(raw).decode()}",\n'
    pathlib.Path('src/client/DuoTape.luau').write_text(text + '} :: { [string]: string }\nreturn T\n'); print('DuoTape.luau', len(text) // 1024, 'КБ')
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
    else: pack()
