"""Расстояние до дороги: все сценки, все кадры. python3 tools/preview/road.py [готово.txt] ; норма: не ближе 32 от оси (бордюр 31 + 1)."""
import sys, json, glob, os, re, importlib.util, io, contextlib
import numpy as np
from collections import defaultdict
src = open('tools/preview/sidenum.py').read().split('best, low')[0].replace("F = [json.loads(l) for l in open(sys.argv[1])]; ", "")
exec(src)
best = defaultdict(lambda: (999, '')); names = sys.argv[1:] or sorted(glob.glob('out/trailer/side_*_len4.6.jsonl'))
for f in names:
    m = re.match(r'.*side_([a-z]+)_world(\d)(.*?)_lead', f)
    if not m or 'close' in m[3]: continue
    k = (int(m[2]), m[1], m[3].strip('_') or 'справа')
    for i, l in enumerate(open(f)):
        s = json.loads(l)['side']
        if not s.get('road') or s.get('near') is None: continue
        o, Q = cf(s['road'])
        for j, a in enumerate(s['actors']):
            V, keep, own = verts(a); d = V - o; x = abs(d @ Q[:, 0]); y = d @ Q[:, 1]; x[(y < -.5) | (y < -100)] = 999
            if x.min() < best[k][0]: best[k] = (float(x.min()), f"{a['id'][7:]}{j+1}.{own[x.argmin()]} к{i}")
w0 = 0
for (w, a, v), (x, n) in sorted(best.items()): print(w, a, v, f'{x:.1f}', n, '' if x >= 32 else '  МАЛО')
