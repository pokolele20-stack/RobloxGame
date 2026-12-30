"""Крайние точки головы каждого зверя: морда, рога, бивни, грива, челюсть. По ним простая сцена двора держит голову над снегом (Beast). С сеток в out/lab (pack.py) -> src/client/play/Brow.luau. python3 -I tools/lab/brow.py
Самая далёкая точка в каждую из 60 сторон, у костей Head, Jaw, Horn отдельно. Записано по костям строкой: x y z в десятых долях от начала кости, меры модели."""
import pathlib, re, struct
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; lab = root / 'out/lab'; MANY = 60
i = np.arange(MANY) + 0.5; a = np.pi * (1 + 5 ** 0.5) * i; y = 1 - 2 * i / MANY; q = np.sqrt(1 - y * y); ways = np.stack([q * np.cos(a), y, q * np.sin(a)], 1)
rows = []
for s in sorted(re.findall(r'\n\t(\w+) = \{ [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+ \}', (root / 'src/shared/Walk.luau').read_text())):
    f = (lab / f'{s}.mesh').read_bytes(); n, t, b = struct.unpack('<3i', f[:12]); names, home = [], []
    for i in range(b): q = struct.unpack('<24s3f', f[12 + i * 36:48 + i * 36]); names.append(q[0].rstrip(b'\0').decode()); home.append(q[1:])
    o = 12 + b * 36; p = np.frombuffer(f, '<f4', n * 3, o).reshape(-1, 3); bi = np.frombuffer(f, '<i4', n * 4, o + n * 12).reshape(-1, 4); w = np.frombuffer(f, '<f4', n * 4, o + n * 28).reshape(-1, 4)
    own = bi[np.arange(n), w.argmax(1)]; by = []
    for i, name in enumerate(names):
        if not re.match('Head|Jaw|Horn', name) or not (own == i).any(): continue
        mine = p[own == i]
        at = sorted(set((mine @ ways.T).argmax(0).tolist()))
        keep = []
        for j in at:
            if all(np.linalg.norm(mine[j] - mine[k]) > 0.25 for k in keep): keep.append(j)
        by.append(f'{name} = "{" ".join(map(str, np.rint((mine[keep] - np.array(home[i])) * 10).astype(int).ravel().tolist()))}"')
    rows.append(f'\t{s} = {{ ' + ', '.join(by) + ' },'); print(s, sum(len(x.split('"')[1].split()) // 3 for x in by))
f = root / 'src/client/play/Brow.luau'
f.write_text('--!nonstrict\n-- Крайние точки головы: кость -> x y z в десятых долях от её начала, меры модели. Пишет tools/lab/brow.py, читает YardLife.\nreturn {\n' + '\n'.join(rows) + '\n} :: { [string]: { [string]: string } }\n'); print(f, len(rows), f.stat().st_size)
