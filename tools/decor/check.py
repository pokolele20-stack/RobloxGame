"""Влезает ли вещь в свой след: зазор 0,2 с каждой стороны, не больше 1500 треугольников и 5 деталей. python3 -I tools/decor/check.py"""
import json, re, pathlib
root = pathlib.Path(__file__).resolve().parents[2]; box = json.loads((root / 'out/models/kit_decor.box.json').read_text()); props = json.loads((root / 'assets/models/kit_decor.json').read_text())['props']; bad = 0
for id, w, d, h in re.findall(r'\t(\w+) = \{ n = \d+.*? w = (\d+), d = (\d+), h = ([\d.]+)', (root / 'src/shared/Decor.luau').read_text()):
    n = 'decor_' + id
    if n not in box: print(n, 'НЕТ'); bad += 1; continue
    lo, hi = ([f(c[i] + s * z[i] / 2 for c, z in box[n].values()) for i in range(3)] for f, s in ((min, -1), (max, 1))); over = [round(max(-lo[i], hi[i]) - (int(k) * 1.75 - .2), 2) for i, k in ((0, w), (2, d))]; t = props[n]['tris']
    if max(over) > .02 or t > 1500 or len(box[n]) > 5: bad += 1; print(n, 'вылез x, z на', over, 'треугольников', t, 'деталей', len(box[n]))
print('не прошли:', bad)
