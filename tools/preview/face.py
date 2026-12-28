"""Карта морды хранителя для прыжка друга (Fling.luau). Смотрит на голову спереди и сверху под 45 градусов: u вдоль морды вверх и назад, h наружу.
face.py рисует out/dive/face_<id>.jpg (сетка: x вправо, u вверх, числа h) и печатает линию середины, x берётся из MID."""
import json, sys
import numpy as np
from PIL import Image, ImageDraw
H = {'yeti_king': 1.89394, 'forest_leshy': 1.75439, 'crystal_dimetrodon': 4.17827, 'dune_ammit': 4.09836, 'candy_kraken': 2.22883, 'inferno_dragon': 1.54083, 'toxic_hydra': 2.21893, 'void_tarasque': 2.30061}
HEAD = {'toxic_hydra': 'HeadA', 'candy_kraken': 'Mantle'}
SKIP = ('Jaw', 'Leg', 'Arm', 'Body', 'Chest', 'Tail', 'Wing', 'Sail', 'Tent', 'Cape', 'NeckB', 'HeadB')
S, R = 0.1, 11 # шаг и размах
W = int(2 * R / S)
def grid(id):
    d = json.load(open(f'out/models/{id}.skin.json')); names = list(d['bones']); base = np.array(d['bones'][HEAD.get(id, 'Head')])
    top, eye = np.full((W, W), -99.0), np.zeros((W, W), bool)
    for n, g in d['meshes'].items():
        P = ((np.array(g['p'], float).reshape(-1, 3) - base) * H[id]).reshape(-1, 3, 3); B = np.array(g['b']).reshape(-1, 4)[::3, 0]
        for t, b in zip(P, B):
            if names[b].startswith(SKIP): continue
            q = np.stack([t[:, 0], (t[:, 1] + t[:, 2]) / 2 ** .5, (t[:, 1] - t[:, 2]) / 2 ** .5], 1)
            a = np.clip(np.floor((q[:, :2].min(0) + R) / S).astype(int), 0, W); z = np.clip(np.ceil((q[:, :2].max(0) + R) / S).astype(int) + 1, 0, W)
            if (z <= a).any(): continue
            X, U = np.meshgrid(np.arange(a[0], z[0]) * S - R, np.arange(a[1], z[1]) * S - R)
            v0, v1 = q[1] - q[0], q[2] - q[0]; det = v0[0] * v1[1] - v0[1] * v1[0]
            if abs(det) < 1e-9: continue
            i = ((X - q[0, 0]) * v1[1] - (U - q[0, 1]) * v1[0]) / det; j = ((U - q[0, 1]) * v0[0] - (X - q[0, 0]) * v0[1]) / det
            h = np.where((i >= 0) & (j >= 0) & (i + j <= 1), q[0, 2] + i * v0[2] + j * v1[2], -99)
            old = top[a[1]:z[1], a[0]:z[0]]; new = h > old
            old[new] = h[new]; eye[a[1]:z[1], a[0]:z[0]][new] = n == 'GlowEye'
    return top, eye
def line(top, x, wide=0.8): # самая высокая точка под телом шириной 2 * wide
    c = int((x + R) / S); w = int(wide / S)
    return [round(float(top[max(0, int((u + R) / S) - 5):int((u + R) / S) + 5, c - w:c + w].max()), 1) for u in np.arange(-8, 8.01, 1)]
K = {'candy_kraken': 34 / 30, 'inferno_dragon': 1.2, 'toxic_hydra': 34 / 30, 'void_tarasque': 1.2}
# Где друг на морде, (x, u): шлёпнулся, сполз, подтянулся к глазу. x меньше нуля слева на карте. eye: глаз, который он закрывает.
SPOT = {
    'yeti_king': [(-.3, -2.6), (0, -6.4), (-1.5, -6.3)], 'forest_leshy': [(.4, -4.6), (.4, -6.8), (2.0, -4.9)],
    'crystal_dimetrodon': [(-.8, -4.6), (-1.5, -6.6), (-2.9, -4.2)], 'dune_ammit': [(-.3, -3), (-.6, -5.4), (-2.3, -3.2)],
    'candy_kraken': [(-1.5, -4.2), (-1.6, -7.4), (-3.3, -9)], 'inferno_dragon': [(0, -1.2), (0, -3.4), (-.4, -2.9)],
    'toxic_hydra': [(0, -2.2), (0, -4.6), (-.8, -3.3)], 'void_tarasque': [(-.4, -3), (-.6, -6.4), (-1.5, -5.8)],
}
SIDE = {'forest_leshy': 1} # какой глаз: у остальных левый на карте
def eyes(id, side): # середина глаза на голове: в мерках карты
    d = json.load(open(f'out/models/{id}.skin.json')); names = list(d['bones']); h = HEAD.get(id, 'Head'); base = np.array(d['bones'][h]); g = d['meshes']['GlowEye']
    P = (np.array(g['p'], float).reshape(-1, 3) - base) * H[id]; B = [names[b] for b in np.array(g['b']).reshape(-1, 4)[:, 0]]
    T = P.reshape(-1, 3, 3); m = T.mean(1); w = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1); Bt = np.array(B)[::3]
    ok = np.isin(Bt, (h, 'Head')) & (m[:, 0] * side > 1) & (m[:, 2] < 0); q = (m[ok] * w[ok, None]).sum(0) / w[ok].sum(); q[2] = m[ok][:, 2].min() * .5 + q[2] * .5; print('  глаз по x', m[ok][:, 0].min().round(1), m[ok][:, 0].max().round(1))
    return np.array([q[0], (q[1] + q[2]) / 2 ** .5, (q[1] - q[2]) / 2 ** .5])
def sample(top, x, u, r=1):
    i, j = int(round((u + R) / S)), int(round((x + R) / S)); a = top[max(0, i - r):i + r + 1, max(0, j - r):j + r + 1]
    return float(a.max()) if a.size else -99.
def fit(top, x, u, k): # плоскость под грудью, животом и головой: наклон по сетке, высота по самому высокому месту
    P = [(a / k, b / k, sample(top, x + a / k, u + b / k)) for a in np.arange(-1, 1.01, .25) for b in np.arange(-1.6, 2.3, .25) if abs(a) < .7 or b < 1.1]
    P = np.array([q for q in P if q[2] > -50]); m = np.median(P[:, 2]); Q = P[np.abs(P[:, 2] - m) < 2.5]
    c = np.linalg.lstsq(np.c_[Q[:, :2], np.ones(len(Q))], Q[:, 2], rcond=None)[0]; c[:2] = np.clip(c[:2], -1.2, 1.2)
    n = np.array([-c[0], -c[1], 1]); n /= np.linalg.norm(n); far = np.sort(P @ n)[-max(1, len(P) // 25):].min()
    up = np.array([0, 1, c[1]]); up /= np.linalg.norm(up); return np.array([x, u, far / n[2]]), up - n * (up @ n), n # точка поверхности, вверх, наружу
def back(v): return np.array([v[0], (v[1] + v[2]) / 2 ** .5, (v[1] - v[2]) / 2 ** .5]) # с карты в оси головы: само себе обратное
def place(id, top):
    k = K.get(id, 1); side = SIDE.get(id, -1); out = []
    for i, (x, u) in enumerate(SPOT[id]):
        c, up, n = fit(top, x, u, k); right = np.cross(up, n); hands = []
        for s in (-1, 1): # друг смотрит в морду: его правая рука там, где x меньше
            w, h = [(1.75, 1.7), (.85, 2.75), (.75, 2.5)][i]; q = c + (right * s * w + up * h) / k; hands.append(np.array([q[0], q[1], sample(top, q[0], q[1], 2)]))
        out.append((c, up, n, hands))
    return out, eyes(id, side), side
if __name__ == '__main__':
    lua = []
    for id in sys.argv[1:] or H:
        top, eye = grid(id); f = np.clip((top + 4) / 18, 0, 1); gy, gx = np.gradient(np.where(top < -50, -4, top)); shade = np.clip(0.75 - 0.25 * gx / S * .5 + 0.25 * gy / S * .5, .2, 1)
        im = np.stack([f * 255 * shade, 200 * shade, (1 - f) * 255 * shade], 2); im[top < -50] = 20; im[eye] = (255, 0, 0)
        k = 4; im = Image.fromarray(im[::-1].astype('uint8')).resize((W * k, W * k), 0); o = ImageDraw.Draw(im)
        for v in range(-10, 11):
            p = (v + R) / S * k; o.line((p, 0, p, W * k), fill=(90, 90, 90)); o.line((0, W * k - p, W * k, W * k - p), fill=(90, 90, 90)); o.text((p + 2, 2), str(v), fill=(255, 255, 0)); o.text((2, W * k - p), str(v), fill=(255, 255, 0))
            for w in range(-10, 11):
                h = top[int((w + R) / S), int((v + R) / S)]
                if h > -50: o.text((p + 2, W * k - (w + R) / S * k - 11), f'{h:.0f}', fill=(0, 0, 0))
        if id in SPOT:
            out, e, side = place(id, top); k2 = K.get(id, 1); P = lambda v: ((v[0] + R) / S * k, W * k - (v[1] + R) / S * k)
            for (c, up, n, hands), col in zip(out, ('white', 'orange', 'magenta')):
                rt = np.cross(up, n); o.polygon([P(c + (rt * a + up * b) / k2) for a, b in ((-1, -1), (1, -1), (1, 1), (.6, 1), (.6, 2.2), (-.6, 2.2), (-.6, 1), (-1, 1))], outline=col, width=3)
                for q in hands: o.ellipse((P(q)[0] - 6, P(q)[1] - 6, P(q)[0] + 6, P(q)[1] + 6), outline=col, width=3)
            o.ellipse((P(e)[0] - 8, P(e)[1] - 8, P(e)[0] + 8, P(e)[1] + 8), fill='red')
            f3 = lambda v: 'V3(' + ', '.join(f'{x:.2f}'.rstrip('0').rstrip('.').replace('-0.', '-0.') or '0' for x in back(v)) + ')'
            lua.append(f'\t{id} = {{\n\t\tside = {side}, eye = {f3(e + np.array([.4 * side, 0, 0]))},\n' + ''.join('\t\t{ ' + ', '.join(f3(v) for v in (c, up, n, *hs)) + ' },\n' for c, up, n, hs in out) + '\t},')
            print(id, 'глаз', e.round(1), 'наклон', [n.round(2) for _, _, n, _ in out], 'руки h', [[round(float(q[2] - c[2]), 1) for q in hs] for c, _, _, hs in out])
        im.save(f'out/dive/face_{id}.jpg', quality=88)
    open('out/dive/face.txt', 'w').write('\n'.join(lua)) # таблица для Fling.luau
