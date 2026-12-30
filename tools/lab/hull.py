"""Точки шкуры зверей: по ним вещь двора чувствует тело и отъезжает ровно от касания. С сеток в out/lab (pack.py) -> src/client/play/Hull.luau. python3 -I tools/lab/hull.py
Равномерно по всей сетке: 110 точек, каждая у своей главной кости. Записано по костям строкой: x y z в десятых долях от начала кости, меры модели."""
import pathlib, re, struct
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; lab = root / 'out/lab'; MANY = 110
rows = []
for s in sorted(re.findall(r'\n\t(\w+) = \{ [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+ \}', (root / 'src/shared/Walk.luau').read_text())):
    f = (lab / f'{s}.mesh').read_bytes(); n, t, b = struct.unpack('<3i', f[:12]); names, home = [], []
    for i in range(b): q = struct.unpack('<24s3f', f[12 + i * 36:48 + i * 36]); names.append(q[0].rstrip(b'\0').decode()); home.append(q[1:])
    o = 12 + b * 36; p = np.frombuffer(f, '<f4', n * 3, o).reshape(-1, 3); bi = np.frombuffer(f, '<i4', n * 4, o + n * 12).reshape(-1, 4); w = np.frombuffer(f, '<f4', n * 4, o + n * 28).reshape(-1, 4)
    own = bi[np.arange(n), w.argmax(1)]; home = np.array(home); mid = (p.min(0) + p.max(0)) / 2
    at = [int(np.linalg.norm(p - mid, axis=1).argmax())]; d = np.linalg.norm(p - p[at[0]], axis=1)
    while len(at) < MANY: at.append(int(d.argmax())); d = np.minimum(d, np.linalg.norm(p - p[at[-1]], axis=1))
    by = {}
    for i in at: by.setdefault(names[own[i]], []).extend(np.rint((p[i] - home[own[i]]) * 10).astype(int).tolist())
    rows.append(f'\t{s} = {{ ' + ', '.join(f'{k} = "{" ".join(map(str, v))}"' for k, v in by.items()) + ' },')
f = root / 'src/client/play/Hull.luau'
f.write_text('--!nonstrict\n-- Шкура зверя точками: кость -> x y z в десятых долях от её начала, меры модели. Пишет tools/lab/hull.py, читает Touch.\nreturn {\n' + '\n'.join(rows) + '\n} :: { [string]: { [string]: string } }\n'); print(f, len(rows), f.stat().st_size)
