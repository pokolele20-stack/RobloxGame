"""Карта поверхности хранителя вокруг кости: где у друга могут стоять ноги и держаться руки.
surf.py <id> <кость> [размер] рисует out/dive/surf_<id>_<кость>.jpg: сверху, спереди, слева; сетка в мерках Kit.on (рост 30) от кости.
surf.py <id> <кость> ray x,y,z:dx,dy,dz ... что встретит луч. surf.py <id> <кость> at x,y,z ... печатает ближайшую точку поверхности и нормаль."""
import json, sys
import numpy as np
from PIL import Image, ImageDraw
H = {'yeti_king': 1.89394, 'forest_leshy': 1.75439, 'crystal_dimetrodon': 4.17827, 'dune_ammit': 4.09836, 'candy_kraken': 2.22883, 'inferno_dragon': 1.54083, 'toxic_hydra': 2.21893, 'void_tarasque': 2.30061}
def load(id, bone):
    d = json.load(open(f'out/models/{id}.skin.json')); names = list(d['bones']); P, I = [], []
    for g in d['meshes'].values(): P.append(np.array(g['p'], float).reshape(-1, 3)); I.append(np.array(g['b']).reshape(-1, 4)[:, 0])
    return (np.concatenate(P) - np.array(d['bones'][bone])) * H[id], np.concatenate(I)[::3], names
def nearest(T, p):
    a, b, c = T[:, 0], T[:, 1], T[:, 2]; best = None
    for u in np.linspace(0, 1, 9):
        for v in np.linspace(0, 1 - u, max(1, int(9 * (1 - u)))):
            q = a + (b - a) * u + (c - a) * v; d = ((q - p) ** 2).sum(1); i = d.argmin()
            if best is None or d[i] < best[0]: best = (d[i], i, q[i])
    n = np.cross(b[best[1]] - a[best[1]], c[best[1]] - a[best[1]]); return best[0] ** .5, best[1], best[2], n / np.linalg.norm(n)
if __name__ == '__main__':
    id, bone = sys.argv[1:3]; P, B, names = load(id, bone); T = P.reshape(-1, 3, 3)
    if len(sys.argv) > 3 and sys.argv[3] == 'at':
        for a in sys.argv[4:]:
            d, i, q, n = nearest(T, np.array([float(x) for x in a.split(',')])); print(a, '->', np.round(q, 2), 'нормаль', np.round(n, 2), f'в {d:.2f}', names[B[i]])
        sys.exit()
    if len(sys.argv) > 3 and sys.argv[3] == 'ray': # из точки по направлению: x,y,z:dx,dy,dz
        for a in sys.argv[4:]:
            o, d = (np.array([float(x) for x in v.split(',')]) for v in a.split(':')); e1, e2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; h = np.cross(d, e2); det = (e1 * h).sum(1); det[abs(det) < 1e-12] = 1e-12
            f = o - T[:, 0]; u = (f * h).sum(1) / det; g = np.cross(f, e1); v = (g @ d) / det; t = (e2 * g).sum(1) / det; ok = (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0)
            hits = sorted((t[i], i) for i in np.where(ok)[0])[:3]
            print(a, '->', ' | '.join(f"{np.round(o + d * k, 2)} n {np.round((lambda n: n / np.linalg.norm(n) * (1 if n @ d < 0 else -1))(np.cross(e1[i], e2[i])), 2)} {names[B[i]]}" for k, i in hits) or 'мимо')
        sys.exit()
    R = float(sys.argv[3]) if len(sys.argv) > 3 else 12; c = np.array([float(x) for x in sys.argv[4].split(',')]) if len(sys.argv) > 4 else np.zeros(3)
    S = 620; k = S / (2 * R); sheet = Image.new('RGB', (S * 3, S), 'white')
    rng = np.random.RandomState(4); tint = rng.uniform(.55, 1, (len(names), 3))
    for j, (ax, ay, az, name) in enumerate([((1, 0, 0), (0, 0, -1), (0, 1, 0), 'сверху: x вправо, -z вверх'), ((-1, 0, 0), (0, 1, 0), (0, 0, -1), 'спереди: x влево, y вверх'), ((0, 0, -1), (0, 1, 0), (-1, 0, 0), 'слева: -z вправо, y вверх')]):
        M = np.array([ax, ay, az], float); Q = (T - c) @ M.T; col = np.zeros((S, S, 3)); buf = np.full((S, S), -1e9)
        N = np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
        X = (Q[..., 0] + R) * k; Y = (R - Q[..., 1]) * k
        for t in np.where((X.max(1) > 0) & (X.min(1) < S) & (Y.max(1) > 0) & (Y.min(1) < S))[0]:
            x0, x1, y0, y1 = max(0, int(X[t].min())), min(S - 1, int(X[t].max()) + 1), max(0, int(Y[t].min())), min(S - 1, int(Y[t].max()) + 1)
            if x1 < x0 or y1 < y0: continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); (xa, xb, xc), (ya, yb, yc) = X[t], Y[t]
            den = (yb - yc) * (xa - xc) + (xc - xb) * (ya - yc)
            if abs(den) < 1e-9: continue
            u = ((yb - yc) * (gx - xc) + (xc - xb) * (gy - yc)) / den; v = ((yc - ya) * (gx - xc) + (xa - xc) * (gy - yc)) / den; w = 1 - u - v
            z = u * Q[t, 0, 2] + v * Q[t, 1, 2] + w * Q[t, 2, 2]; sub = buf[y0:y1 + 1, x0:x1 + 1]; m = (u >= 0) & (v >= 0) & (w >= 0) & (z > sub)
            sub[m] = z[m]; col[y0:y1 + 1, x0:x1 + 1][m] = tint[B[t]] * (.35 + .65 * abs(N[t, 2]))
        img = Image.fromarray((np.where(buf[..., None] < -1e8, 1, col) * 255).astype(np.uint8)); dr = ImageDraw.Draw(img)
        cx, cy = c @ np.array(ax), c @ np.array(ay)
        for g in range(int(-R) - 40, int(R) + 41):
            for v in (0, 1):
                p = (g - (cx if v == 0 else cy) + R) * k
                if v: p = S - p
                if 0 <= p < S and g % 2 == 0:
                    dr.line([(p, 0), (p, S)] if v == 0 else [(0, p), (S, p)], fill=(255, 0, 0) if g == 0 else (120, 120, 120)); lab = str(g * (int(sum(ax)) if v == 0 else int(sum(ay))) * (1))
                    dr.text((p + 2, 2) if v == 0 else (2, p + 1), lab, fill=(200, 0, 0), font_size=13)
        for gx in range(int(-R), int(R) + 1, 2):
            for gy in range(int(-R), int(R) + 1, 2):
                x, y = int((gx + R + (-cx % 2)) * k), int((R - gy - (-cy % 2)) * k)
                if 0 <= x < S and 0 <= y < S and buf[y, x] > -1e8: h = (buf[y, x] + c @ np.array(az)) * sum(az) if False else buf[y, x] + c @ np.array(az); dr.text((x + 2, y + 2), f'{h:.0f}', fill=(0, 0, 0), font_size=11)
        dr.text((60, S - 18), name + ', число: ближе к зрителю', fill=(0, 0, 120), font_size=14); sheet.paste(img, (S * j, 0))
    sheet.save(f'out/dive/surf_{id}_{bone}.jpg', quality=88); print(f'out/dive/surf_{id}_{bone}.jpg')
