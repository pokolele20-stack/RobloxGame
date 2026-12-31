"""Чем зверь берёт ящик: конец морды, пасть и середина спины, от костей. python3 -I tools/sculpt/carry.py -> src/client/Carry.luau
Нужны out/models/*.skin.json. На спину грузят только тех, у кого она ровная."""
import json, pathlib, re, numpy as np
root = pathlib.Path(__file__).resolve().parents[2]
BACK = {'snow_markhor', 'storm_wolf', 'night_panther', 'sun_lion', 'frost_mammoth', 'lava_babirusa', 'candy_baku', 'dune_ammit', 'spirit_stag', 'shatter_bull', 'prism_ceratops', 'celestial_qilin', 'grove_tortoise'}
names = [n for n in re.findall(r'^\t(\w+) = \{', (root / 'src/shared/Ground.luau').read_text(), re.M) if not n.startswith(('giant_', 'big_bo', 'yeti_king'))]
names = [n for n in names if (root / f'out/models/{n}.skin.json').exists()]
num = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.').replace('-0', '0') if abs(v) < .005 else f'{v:.2f}'.rstrip('0').rstrip('.')
out = ['--!strict', '-- Собрано tools/sculpt/carry.py, руками не править: кость головы, конец морды и пасть от неё, спина от своей кости.', 'return {']
for n in names:
    d = json.loads((root / f'out/models/{n}.skin.json').read_text()); a = json.loads((root / f'assets/models/{n}.json').read_text())
    bones = list(d['bones']); piv = {b: np.array(d['bones'][b]) for b in bones}; M = list(d['meshes'].values())
    P = np.concatenate([np.array(m['p'], float).reshape(-1, 3) for m in M]); I = np.concatenate([np.array(m['b']).reshape(-1, 4) for m in M]); W = np.concatenate([np.array(m['w'], float).reshape(-1, 4) for m in M])
    own = np.array(bones)[I[np.arange(len(I)), W.argmax(1)]]
    head = next(b for b in ('Head', 'HeadA') if b in piv); jaw = next((b for b in ('Jaw', 'JawA') if b in piv), None)
    near = np.abs(P[:, 0] - piv[head][0]) < .1 * a['core'][0] + .15
    face = P[np.isin(own, [head, jaw or head]) & near]; face = face[face[:, 2].argmin()]
    bite = P[(own == jaw) & near] if jaw else face[None]
    bite = face if not len(bite) else np.array([0, np.percentile(bite[:, 1], 70), bite[:, 2].min()])
    row = f"\t{n} = {{ head = '{head}', face = {{ {num(face[1]-piv[head][1])}, {num(face[2]-piv[head][2])} }}, bite = {{ {num(bite[1]-piv[head][1])}, {num(bite[2]-piv[head][2])} }}, front = {{ {num(face[1])}, {num(-face[2])} }}".replace("'", '"')
    if n in BACK:
        # Где ящик ляжет ровнее: под его шириной спина почти без уклона. half: пол-ящика в мерках модели при росте зверя в игре.
        half = 1.26 * a['core'][1] / 6; q = P[np.isin(own, ['Body', 'Chest', 'Spine']) & (np.abs(P[:, 0]) < .22 * a['core'][0])]
        edge = np.arange(piv['Body'][2] - 1.1 * abs(piv['Body'][2] - piv[head][2]) * .6, piv['Body'][2] + half, half / 4)
        high = lambda z: max((v for v in q[np.abs(q[:, 2] - z) < half / 4][:, 1]), default=0)
        best = min((np.ptp([high(z + d) for d in np.linspace(-half, half, 7)]) + .15 * abs(z - piv['Body'][2]), z) for z in edge)[1]
        line = [high(best + d) for d in np.linspace(-half, half, 7)]
        row += f", back = {{ {num(max(line) - .3 * (max(line) - np.mean(line)) - piv['Body'][1])}, {num(best - piv['Body'][2])} }}"
    out.append(row + ' },')
(root / 'src/client/Carry.luau').write_text('\n'.join(out + ['} :: { [string]: { head: string, face: { number }, bite: { number }, front: { number }, back: { number }? } }']) + '\n')
