# По снимкам fit_* ставит последний кадр вылупления: зверь по середине, целиком, лапы над подписью. Пишет src/client/HatchFraming.luau.
import glob, math, re, json, sys
from PIL import Image
import numpy as np
from collections import defaultdict
box = defaultdict(list)
for f in sorted(glob.glob('out/preview/fit_*_[123].png')):
    im = np.asarray(Image.open(f).convert('RGB')).astype(int)
    back = np.median(im[:, :8], axis=1)[:, None]          # небо одинаково по строке
    m = np.abs(im - back).sum(2) > 60
    m[:, :8] = False
    # Одиночные искры не в счёт.
    ys, xs = np.where(m)
    cols, rows = m.sum(0) > 2, m.sum(1) > 2
    h, w = m.shape
    X, Y = np.where(cols)[0], np.where(rows)[0]
    box[re.match(r'.*fit_(.*)_\d', f)[1]].append((X[0] / w, X[-1] / w, Y[0] / h, Y[-1] / h, w / h))
if not box:
    sys.exit('нет снимков out/preview/fit_*: HatchFraming.luau не тронут')
json.dump({k: v for k, v in box.items()}, open('out/fit.json', 'w'))
for k, v in box.items():
    x0, x1, y0, y1 = min(b[0] for b in v), max(b[1] for b in v), min(b[2] for b in v), max(b[3] for b in v)
    print(f'{k:22} x {x0:.2f}-{x1:.2f} y {y0:.2f}-{y1:.2f}')
P = 'src/client/HatchFraming.luau'
src = open(P).read()
old = {m[1]: [float(x) for x in m[2].split(',')] for m in re.finditer(r'(\w+) = \{([-\d., ]+)\}', src)}
# Кого не снимали, тот остаётся при своих числах.
rows = {m[1]: m[0] for m in re.finditer(r'\t(\w+) = \{.*\},', src)}
for k, v in sorted(box.items()):
    dx, dy, far = old.get(k, [0, 0, 1])
    x0, x1, y0, y1 = min(b[0] for b in v), max(b[1] for b in v), min(b[2] for b in v), max(b[3] for b in v)
    wh = v[0][4]
    z = min(1.3, max(0.9, (y1 - y0) / 0.66, (x1 - x0) / 0.72)) * (1.1 if y0 < 0.005 else 1)
    if far > 1 or far < 1: z = max(z, 0.97) if z < 1 else z
    cx = 0.5 + ((x0 + x1) / 2 - 0.5) / z
    top, low = 0.5 + (y0 - 0.5) / z, 0.5 + (y1 - 0.5) / z
    fly = y1 < 0.725 and k not in ('leaf_pangolin',)
    want = 0.415 - (top + low) / 2 if fly else 0.745 - low
    if top + want < 0.05: want = 0.05 - top
    far *= z
    rows[k] = f'\t{k} = {{ {dx + (0.5 - cx) * wh * far:.3f}, {dy + want * far:.3f}, {far:.2f} }},'
head = src.split('return')[0]
open(P, 'w').write(head + 'return {\n' + '\n'.join(rows[k] for k in sorted(rows)) + '\n} :: { [string]: { number } }\n')
