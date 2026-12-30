"""Точки тела зверей для сцен двора: чем трогают вещь. С сеток в out/lab (pack.py) -> src/client/play/Points.luau. python3 -I tools/lab/points.py
Точка: кость, место от её начала в мерах модели. Умножить на rig.scale и поставить в систему кости."""
import pathlib, re, struct
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; lab = root / 'out/lab'
pets = re.findall(r'\n\t(\w+) = \{ [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+ \}', (root / 'src/shared/Walk.luau').read_text())
rows = []
for s in sorted(pets):
    f = (lab / f'{s}.mesh').read_bytes(); n, t, b = struct.unpack('<3i', f[:12]); names, home = [], []
    for i in range(b): q = struct.unpack('<24s3f', f[12 + i * 36:48 + i * 36]); names.append(q[0].rstrip(b'\0').decode()); home.append(q[1:])
    o = 12 + b * 36; p = np.frombuffer(f, '<f4', n * 3, o).reshape(-1, 3); bi = np.frombuffer(f, '<i4', n * 4, o + n * 12).reshape(-1, 4); w = np.frombuffer(f, '<f4', n * 4, o + n * 28).reshape(-1, 4)
    own = bi[np.arange(n), w.argmax(1)]; home = np.array(home); tall = p[:, 1].max()
    def of(pat): return np.isin(own, [i for i, x in enumerate(names) if re.fullmatch(pat, x)])
    out = {}
    def put(key, bone, spot): i = names.index(bone); out[key] = (bone, spot - home[i])
    def tip(key, bone, d): # самая дальняя по направлению точка кости
        m = of(re.escape(bone))
        if m.any(): q = p[m]; k = (q @ np.array(d)).argmax(); near = q[(q @ np.array(d)) > (q @ np.array(d)).max() - 0.03 * tall]; put(key, bone, near.mean(0))
    head = next(x for x in ('Head', 'HeadA') if x in names); i = names.index(head)
    m = of(f'{head}'); q = p[m]; mid = q[np.abs(q[:, 0]) < max(0.35, 0.25 * np.abs(q[:, 0]).max())]
    if len(mid) < 4: mid = q
    front = mid[mid[:, 2] < mid[:, 2].min() + 0.02 * tall]; put('nose', head, front.mean(0))
    for x in names: # остальные головы гидры
        if re.fullmatch('Head[B-Z]\\w*', x): q2 = p[of(x)]; put('nose' + x[4:], x, q2[q2[:, 2] < q2[:, 2].min() + 0.02 * tall].mean(0))
    score = mid[:, 1] * .75 - mid[:, 2] * .65; put('brow', head, mid[score > score.max() - 0.02 * tall].mean(0))
    jaw = [x for x in names if re.fullmatch('Jaw(A)?', x)]
    if jaw: tip('chin', jaw[0], (0, -1, -.25))
    else: put('chin', head, mid[mid[:, 1].argmin()])
    face = of(r'Head(A)?|Jaw(A)?|(Horn|Tusk|Beak|Brow|Crown|Nose|Snout)\w*'); q = p[face]; g = own[face]; seen = set() # крайние снизу точки морды: ими она не уходит в снег
    for d in ((0, -1, 0), (0, -1, -.7), (0, -.5, -1), (.6, -1, -.5), (-.6, -1, -.5), (0, -1, .6), (0, .4, -1)):
        k = (q @ np.array(d)).argmax()
        if k not in seen: seen.add(k); put(f'low{len(seen)}', names[g[k]], q[k])
    def end(key, pat, far): # кончик цепочки: дальше всего от её корня
        chain = [x for x in names if re.fullmatch(pat, x)]
        if not chain: return
        last = chain[-1]; m = of(re.escape(last)); base = home[names.index(chain[0])]
        while not m.any() and len(chain) > 1: chain.pop(); last = chain[-1]; m = of(re.escape(last))
        if m.any(): q = p[m]; put(key, last, q[np.linalg.norm(q - base, axis=1).argmax()])
    end('trunk', r'Trunk\d?', 0); end('tail', next((x for x in (r'Tail\d?', r'TailA\d?', r'TailAL\d?', r'TailL\d?', r'Spine\d', r'Abdo\d') if any(re.fullmatch(x, y) for y in names)), 'none'), 0)
    for side in 'LR':
        for key, pats in (('arm', (rf'Arm{side}\d', rf'Claw{side}\d') + ((rf'LegF{side}\d',) if s == 'candy_hippocampus' else ())), ('fin', (rf'FinA{side}\d', rf'Fin{side}\d', rf'FinA{side}', rf'WingF{side}\d', rf'Wing{side}\d', rf'FinB{side}\d')), ('horn', (rf'Horn{side}',))):
            pat = next((x for x in pats if any(re.fullmatch(x, y) for y in names)), None)
            if pat: end(key + side, pat, 0)
        if f'fin{side}' in out and of(re.escape(out[f'fin{side}'][0])).any(): # нижний край того же крыла: им оно ложится на снег
            bone = out[f'fin{side}'][0]; q = p[of(re.escape(bone))]
            had = [out[f'fin{side}'][1]]
            for d in ((0, -1, .3), (1, -.5, .2), (1, .2, .2), (1, .6, .8), (1, .6, -.5)):
                v = q[(q @ (np.array(d) * (1 if side == 'R' else -1, 1, 1))).argmax()] - home[names.index(bone)]
                if min(np.linalg.norm(v - x) for x in had) > 0.02 * tall: had.append(v); out[f'hem{side}{len(had) - 1}'] = (bone, v)
        for letter in 'ABCD': end(f'tent{letter}{side}', rf'Tent{letter}{side}\d?', 0)
    body = of('Body|Chest|Mantle|Hump|Spine1'); q = p[body]; c = q[np.abs(q[:, 0]) < 0.3 * np.abs(q[:, 0]).max()]
    if not len(c): c = q
    bone = 'Body'; put('belly', bone, c[c[:, 1] < c[:, 1].min() + 0.02 * tall].mean(0)); put('back', bone, c[c[:, 1] > c[:, 1].max() - 0.02 * tall].mean(0)); put('rump', bone, c[c[:, 2] > c[:, 2].max() - 0.02 * tall].mean(0))
    r = q[q[:, 0] > q[:, 0].max() - 0.02 * tall].mean(0); put('sideR', bone, r); put('sideL', bone, r * (-1, 1, 1))
    # Низ туловища: на чём оно лежит и сидит. Нижняя огибающая сбоку: туловище и толщина бёдер и плеч, ноги вытянуты.
    low = [(v[2], v[1]) for v in p[of('Body|Chest|Mantle|Hump|Spine1')]]
    for x in names:
        if re.fullmatch(r'Leg[FBM]?L1?', x) and of(x).any():
            j = home[names.index(x)]; q = p[of(x)]; near = q[np.linalg.norm(q - j, axis=1) < np.percentile(np.linalg.norm(q - j, axis=1), 45)]
            if len(near): low.append((j[2], j[1] - 0.8 * np.abs(near[:, 0] - j[0]).max()))
    low.sort(); hull = []
    for v in low:
        while len(hull) > 1 and (hull[-1][0] - hull[-2][0]) * (v[1] - hull[-2][1]) - (hull[-1][1] - hull[-2][1]) * (v[0] - hull[-2][0]) <= 0: hull.pop()
        hull.append(v)
    while len(hull) > 6: # самые пологие изломы лишние
        c = [abs((hull[i][0] - hull[i - 1][0]) * (hull[i + 1][1] - hull[i - 1][1]) - (hull[i][1] - hull[i - 1][1]) * (hull[i + 1][0] - hull[i - 1][0])) for i in range(1, len(hull) - 1)]; hull.pop(1 + int(np.argmin(c)))
    for i, (z, y) in enumerate(hull): put(f'bed{i + 1}', 'Body', np.array((0, y, z)))
    rows.append(f'\t{s} = {{ ' + ', '.join(f'{k} = {{ "{b}", {v[0]:.2f}, {v[1]:.2f}, {v[2]:.2f} }}' for k, (b, v) in out.items()) + ' },')
f = root / 'src/client/play/Points.luau'; f.parent.mkdir(exist_ok=True)
f.write_text('--!nonstrict\n-- Чем зверь трогает вещь: кость и точка от её начала в мерах модели (умножить на rig.scale). Сняты с сеток, пишет tools/lab/points.py.\nreturn {\n' + '\n'.join(rows) + '\n} :: { [string]: { [string]: { any } } }\n'); print(f, len(rows))
