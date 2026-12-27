"""Точки касания жителей обочины: крайние вершины каждой кости, по ним Roadside ставит зверя ровно на снег в любой позе.
python3 tools/sculpt/touch.py -> src/client/roadside/Touch.luau. Кости с подставкой и ношей (снег, рыба, сугроб) пропущены."""
import json, pathlib, itertools, numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; SKIP = {'Mound', 'Snow', 'Fish', 'Drift', 'EyeL', 'EyeR', 'LidL', 'LidR', 'Scarf', 'Shell', 'Prop', 'Ball', 'Mush', 'Plank', 'Log', 'Nut', 'Perch', 'Note', 'Bench', 'Wheel', 'Gemma', 'Board', 'Half', 'Half2'}
D = np.array([v for v in itertools.product((-1, 0, 1), repeat=3) if any(v)], float); D /= np.linalg.norm(D, axis=1)[:, None]
out = ['--!strict', '-- Собрано tools/sculpt/touch.py, руками не править: крайние точки костей относительно кости, x, y, z подряд.', 'return {']
for p in sorted((root / 'out/models').glob('arrive_*.skin.json')):
    d = json.loads(p.read_text()); N = list(d['bones']); m = d['meshes']['Skin']; P = np.array(m['p']).reshape(-1, 3); B = np.array(m['b']).reshape(-1, 4); W = np.array(m['w']).reshape(-1, 4); own = B[np.arange(len(B)), W.argmax(1)]
    out.append(f'\t{p.name[:-10]} = {{')
    for i, n in enumerate(N):
        q = P[(own == i) & (W.max(1) > .55)]
        if n in SKIP or not len(q): continue
        k = sorted({int(j) for j in (q @ D.T).argmax(0)}); keep = []
        for j in k:
            if all(np.linalg.norm(q[j] - q[o]) > (.2 if n.startswith(('Foot', 'Leg')) else .45) for o in keep): keep.append(j)
        out.append(f'\t\t{n} = {{ ' + ', '.join(f'{v:.2f}'.rstrip('0').rstrip('.') for j in keep for v in q[j] - np.array(d['bones'][n])) + ' },')
    out.append('\t},')
(root / 'src/client/roadside').mkdir(exist_ok=True); (root / 'src/client/roadside/Touch.luau').write_text('\n'.join(out + ['} :: { [string]: { [string]: { number } } }']) + '\n')
