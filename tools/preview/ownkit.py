"""Сетки аватара владельца для съёмки с OWN=1: python3 -I tools/preview/ownkit.py <папка с *.mesh> → out/preview/kits_own.json. Сами сетки в репозиторий не кладутся."""
import re, struct, json, sys, pathlib, numpy as np
def read(b):
    head, rest = b.split(b'\n', 1); v = head.decode().split()[1]
    if v[0] == '1':
        a = np.array([float(x) for x in re.findall(rb'-?[\d.]+(?:e-?\d+)?', rest.split(b'\n', 1)[1])]).reshape(-1, 9)
        return a[:, :6], np.arange(len(a)).reshape(-1, 3)
    if v[0] in '23':
        size, vs, fs = struct.unpack_from('<HBB', rest); lod = 0
        if v[0] == '2': nv, nf = struct.unpack_from('<II', rest, 4)
        else: _, nlod, nv, nf = struct.unpack_from('<HHII', rest, 4)
        at, skin = size, 0
    else:
        size, _, nv, nf, nlod, bones = struct.unpack_from('<HHIIHH', rest); vs, at, skin = 40, size, 8 if bones else 0
    p = np.array([struct.unpack_from('<6f', rest, at + i * vs) for i in range(nv)]); f = at + nv * (vs + skin)
    tri = np.frombuffer(rest, '<u4', nf * 3, f).reshape(-1, 3)
    if v[0] in '45' and nlod: tri = tri[:struct.unpack_from('<II', rest, f + nf * 12)[1] or nf]
    return p, tri
kit = {}
for m in pathlib.Path(sys.argv[1]).glob('*.mesh'):
    p, t = read(m.read_bytes()); lo, hi = p[:, :3].min(0), p[:, :3].max(0)
    q = p[t.reshape(-1)]; q[:, :3] = (q[:, :3] - (lo + hi) / 2) / (hi - lo)
    q = q.reshape(-1, 3, 6)[:, [0, 2, 1]].reshape(-1, 6)  # обход вершин у съёмки обратный
    kit[m.stem] = {'p': q[:, :3].round(4).reshape(-1).tolist(), 'n': q[:, 3:].round(3).reshape(-1).tolist()}
    print(m.stem, len(p), len(t), (hi - lo).round(2))
k = json.load(open('out/preview/kits.json')); 
for name in ['Me', 'Double', 'Walker'] + [f'Друг{i}' for i in range(1, 6)]: k[name] = {'kit': '', 'm': kit}
k['Pal Hair'] = {'kit': '', 'm': {'Handle': kit['Handle']}}
json.dump(k, open('out/preview/kits_own.json', 'w'))
