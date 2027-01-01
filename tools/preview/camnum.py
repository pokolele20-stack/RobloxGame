"""Камера игрока на посадке и сходе: camnum.py out/trailer/<sit|down>_film_<вид>.jsonl. Расстояние от камеры до игрока не быстрее 4 % за кадр при 30 в секунду, поворот не быстрее 6 градусов, без ступеньки в скорости."""
import json, sys, numpy as np
for p in sys.argv[1:]:
    F = [json.loads(l) for l in open(p)]; D, H, Y, X = [], [], [], []
    for f in F:
        c = f['c']; d = np.array(f['who']) - c[:3]; D.append(f.get('dist') or np.linalg.norm(d)); H.append(np.linalg.norm(d)); Y.append(np.degrees(np.arctan2(-c[5], -c[11]))); R = np.array(c[3:12]).reshape(3, 3); q = R.T @ d; X.append(np.hypot(q[0], q[1]) / max(1, -q[2]) * 50 / .7)
    D, H, Y, X = map(np.array, (D, H, Y, X)); r = np.abs(np.diff(D)) / D[:-1] * 100; y = np.abs((np.diff(Y) + 180) % 360 - 180); a = np.abs(np.diff(np.diff(D))) / D[1:-1] * 100
    k = lambda v: (round(float(np.nanmax(v)), 1), int(np.nanargmax(v)) + 2)
    h = np.abs(np.diff(H)) / H[:-1] * 100
    print(p.split('/')[-1], 'отъезд %%/кадр %s, до головы (вместе с прыжком игрока) %s, ступенька %% %s, поворот %s, игрок от середины %% %s, всего %.1f..%.1f' % (k(r), k(h), k(a), k(y), k(X), np.nanmin(D), np.nanmax(D)))
