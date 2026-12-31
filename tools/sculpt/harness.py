"""Ремень упряжи для тренировки: петля вокруг груди каждого зверя, снятая с его сетки.
Плоскость петли ставится у основания шеи (у двуногих вокруг груди, у рыб и змей вокруг тела), точки ложатся на шкуру.
Точки лежат от начала кости, на которой держится ремень: она двигается, и ремень с ней. Итог: src/client/Harness.luau.
Запуск после export.py: python3 -I tools/sculpt/harness.py"""
import sys, json, math, pathlib
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]
N = 12
# вид: кость ремня, сдвиг петли вперёд вдоль оси тела (в долях роста), наклон верха назад в градусах, чьи точки считать
OWN = json.loads((pathlib.Path(__file__).with_suffix('.json')).read_text())
BODY = ('Body', 'Chest', 'Neck', 'Spine', 'Mantle')

def loop(i):
    d = json.loads((root / f'assets/models/{i}.json').read_text()); s = json.loads((root / f'out/models/{i}.skin.json').read_text())
    B = {k: np.array(v) for k, v in s['bones'].items()}; names = list(B); tall = (d.get('core') or d['size'])[1]
    o = OWN.get(i, {}); gait = d['gait']; up = gait in ('biped', 'bird', 'hop', 'ape')
    bone = o.get('bone') or ('Chest' if 'Chest' in B else 'Body')
    neck = B.get('Neck', B.get('Head'))
    c = B[bone] if up or neck is None else (B[bone] + neck) / 2
    tilt = math.radians(o.get('tilt', 62 if up else 18))
    axis = np.array([0, math.sin(tilt), -math.cos(tilt)])  # ось тела: вперёд и вверх
    side, high = np.array([1., 0, 0]), np.array([0, math.cos(tilt), math.sin(tilt)])
    c = c + axis * o.get('ahead', 0) * tall + np.array([0, o.get('up', 0) * tall, 0])
    keep = tuple(o.get('keep', BODY)); P = []
    m = s['meshes']['Skin']; p = np.array(m['p']).reshape(-1, 3); w = np.array(m['w']).reshape(-1, 4); b = np.array(m['b']).reshape(-1, 4)
    own = np.array([n.startswith(keep) for n in names])[b[np.arange(len(b)), w.argmax(1)]]
    # Треугольники режутся плоскостью: берутся рёбра, которые её пересекают.
    h = (p - c) @ axis
    for t in range(0, len(p), 3):
        if not own[t:t + 3].any(): continue
        for x, y in ((t, t + 1), (t + 1, t + 2), (t + 2, t)):
            if h[x] * h[y] < 0: P.append(p[x] + (p[y] - p[x]) * h[x] / (h[x] - h[y]))
    P = np.array(P); u, v = (P - c) @ side, (P - c) @ high
    v0 = (np.percentile(v, 4) + np.percentile(v, 96)) / 2; v = v - v0; c = c + high * v0
    a, r = np.arctan2(u, v), np.hypot(u, v); R = []
    for k in range(N):
        t = k / N * 2 * math.pi
        near = np.abs((a - t + math.pi) % (2 * math.pi) - math.pi) < math.pi / N
        near |= np.abs((-a - t + math.pi) % (2 * math.pi) - math.pi) < math.pi / N  # левая и правая сторона одинаковы
        R.append(np.percentile(r[near], o.get('tight', 90)) if near.any() else np.nan)
    R = np.array(R)
    for k in range(N):
        if np.isnan(R[k]): R[k] = np.nanmean([R[k - 1], R[(k + 1) % N]])
    # Впадины ремень перепрыгивает: точка не глубже прямой между соседями.
    for _ in range(3):
        for k in range(N): R[k] = max(R[k], (R[k - 1] + R[(k + 1) % N]) / 2 * .97)
    pts = [c + side * math.sin(k / N * 2 * math.pi) * (R[k] + .05) + high * math.cos(k / N * 2 * math.pi) * (R[k] + .05) - B[bone] for k in range(N)]
    return bone, [[round(float(x), 2) + 0. for x in q] for q in pts]

if __name__ == '__main__':
    have = (root / 'src/client/Harness.luau').read_text(); rows = []
    for f in sorted((root / 'assets/models').glob('*.json')):
        d = json.loads(f.read_text())
        if 'gait' not in d or f'\t{d["id"]} = ' not in have and d['id'] not in sys.argv: continue      # кто уже в списке и кого назвали: python3 -I tools/sculpt/harness.py <id>
        bone, pts = loop(d['id'])
        rows.append(f'\t{d["id"]} = {{ "{bone}", ' + ', '.join('{ %g, %g, %g }' % tuple(q) for q in pts) + ' },')
    (root / 'src/client/Harness.luau').write_text('--!strict\n-- Собрано tools/sculpt/harness.py: ремень упряжи на каждом звере. Кость и точки петли от её начала, первая на загривке, дальше через правый бок.\nreturn {\n' + '\n'.join(rows) + '\n} :: { [string]: { any } }\n')
    print(len(rows), 'зверей')
