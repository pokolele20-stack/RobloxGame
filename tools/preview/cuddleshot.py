"""Кадр сцены поглаживания по записи: python3 -I tools/preview/cuddleshot.py wolf_film storm_wolf
кадр: сколько секунд подряд голова зверя или игрока срезана краем либо закрыта чужим телом (норма 0,4). спиной: сколько подряд не видно лица игрока (норма 2)."""
import json, sys
import numpy as np
HEADS = ('HeadA', 'HeadBL', 'HeadBR') # гидра: в счёт все три
def mat(k): k = np.array(k, float); return k[3:].reshape(3, 3), k[:3]
def shot(clip, pet, root='out'):
    d = json.load(open(f'{root}/models/{pet}.skin.json')); names = list(d['bones']); rest = np.array([d['bones'][n] for n in names], float)
    P, B, W = [np.concatenate([np.array(m[k], t).reshape(-1, c) for m in d['meshes'].values()]) for k, t, c in (('p', float, 3), ('b', int, 4), ('w', float, 4))]
    W /= W.sum(1, keepdims=True); dom = B[np.arange(len(B)), W.argmax(1)]
    skulls = [n for n in HEADS if n in names] or ['Head']; sk = [np.where(np.isin(dom, [names.index(b) for b in names if b == n or b.startswith(('Jaw', 'Crest', 'Horn', 'Ear', 'Eye')) and 'Cloud' not in b and (pet, b) != ('crystal_nautilus', 'Crest') and (n == 'Head' or b.endswith(n[4:]))]))[0] for n in skulls]; sk = [i[::max(1, len(i) // 60)] for i in sk]
    rows = []
    for line in open(f'{root}/trailer/{clip}.jsonl'):
        f = json.loads(line).get('p')
        if not f or not f.get('cam') or 'Head' not in f['parts']: continue
        RT = [mat(f['bones'][n]) for n in names]; Rm = np.stack([r for r, _ in RT]); T = np.stack([t for _, t in RT]); M = np.zeros_like(P)
        for j in range(4):
            on = W[:, j] > 0; b = B[on, j]; M[on] += W[on, j, None] * (np.einsum('nij,nj->ni', Rm[b], (P[on] - rest[b]) * f['scale']) + T[b])
        C, c0 = mat(f['cam']); fy = np.tan(np.radians(f['fov'] / 2)); fx = fy * 16 / 9
        def out(p): # доля точек за краем
            q = (p - c0) @ C; z = -q[:, 2]; return ((z < .1) | (abs(q[:, 0]) > z * fx) | (abs(q[:, 1]) > z * fy)).mean()
        A, e1, e2 = M[::3], M[1::3] - M[::3], M[2::3] - M[::3]; s0 = c0 - A; qv = np.cross(s0, e1); te = (e2 * qv).sum(1)
        def byPet(p, slack): # доля точек, закрытых зверем
            n = 0
            for x in p:
                D = x - c0; far = np.linalg.norm(D); D = D / far; h = np.cross(D, e2); a = (e1 * h).sum(1); a = np.where(abs(a) < 1e-9, 1e-9, a); u = (s0 * h).sum(1) / a; v = (qv @ D) / a; k = te / a
                n += ((u >= 0) & (v >= 0) & (u + v <= 1) & (k > .2) & (k < far - slack)).any()
            return n / len(p)
        boxes = {n: (*mat(k), np.array(s) / 2) for n, (k, s) in f['parts'].items()}
        def byMan(p, slack, only=None):
            hit = np.zeros(len(p), bool); D = p - c0; far = np.linalg.norm(D, axis=1); D = D / far[:, None]
            for n, (Q, o, h) in boxes.items():
                if only and not only(n): continue
                a = (c0 - o) @ Q; e = D @ Q; e = np.where(abs(e) < 1e-9, 1e-9, e); l, r = np.minimum((-h - a) / e, (h - a) / e).max(1), np.maximum((-h - a) / e, (h - a) / e).min(1); hit |= (r > np.maximum(l, 0)) & (l < far - slack)
            return hit.mean()
        Q, o, h = boxes['Head']; g = (-.8, 0, .8); w = {}
        disk = np.array([o + C @ np.array([x * h[0], y * h[1], 0]) for x in g for y in g]); cube = np.array([o + Q @ (h * [x, y, z]) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
        if out(cube) > .2: w['игрок за краем'] = 1
        elif byPet(disk, .7) > .55: w['игрока закрыл зверь'] = 1
        for n, ix in zip(skulls, sk):
            tag = '' if n == 'Head' else ' ' + n[4:]
            if M[ix, 1].max() < 0: continue # феникс в пепле
            if out(M[ix]) > .05: w['зверь за краем' + tag] = 1
            elif byMan(M[ix], .3) > .4: w['зверя закрыл игрок' + tag] = 1
        face = np.array([o + Q @ np.array([x * h[0], y * h[1], -h[2] * 1.02]) for x, y in ((-.45, .2), (.45, .2), (0, 0), (-.4, -.45), (.4, -.45))]); v = c0 - face.mean(0); v /= np.linalg.norm(v)
        seen = -Q[:, 2] @ v > .15 and out(face) < .3 and byPet(face, .05) < .5 and byMan(face, .02, lambda n: 'Arm' in n or 'Hand' in n) < .5
        rows.append((f['t'], w, seen))
    def runs(test): # все отрезки подряд, короткий просвет в два кадра не прерывает
        r = []; dt = (rows[-1][0] - rows[0][0]) / max(1, len(rows) - 1)
        for t, w, s in rows:
            if test(w, s):
                if r and t - r[-1][1] < 3.2 * dt: r[-1][1] = t
                else: r.append([t, t])
        return sorted(((b - a + dt, a, b) for a, b in r), reverse=True)
    bad = []
    for k in {k for _, w, _ in rows for k in w}: bad += [(*r, k) for r in runs(lambda w, s: k in w)]
    return sorted(bad, reverse=True), runs(lambda w, s: not s)
def say(clip, pet):
    bad, back = shot(clip, pet)
    return f'кадр: {bad[0][0] if bad else 0:.2f} с' + ''.join(f' | {k} {a:.1f}-{b:.1f}' for n, a, b, k in bad if n > .4) + f'\nспиной: {back[0][0] if back else 0:.2f} с' + ''.join(f' | {a:.1f}-{b:.1f}' for n, a, b in back if n > 2)
if __name__ == '__main__': print(say(*sys.argv[1:3]))
