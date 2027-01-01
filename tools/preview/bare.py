"""Ноги без меха: bare.py <вид> out/trailer/<имя>.jsonl <лист.jpg> [с какого кадра] [по какой]. Без номеров берёт один полный цикл левой задней. Слева красная, справа синяя, стопы настоящие, тело тенью."""
import json, sys, numpy as np
from PIL import Image, ImageDraw
kind, src, out = sys.argv[1:4]
skin = json.load(open('/home/user/robloxgame/out/models/%s.skin.json' % kind)); M = skin['meshes']['Skin']
P = np.array(M['p']).reshape(-1, 3); B = np.array(M['b']).reshape(-1, 4); W = np.array(M['w']).reshape(-1, 4); W = W / W.sum(1)[:, None]
names = list(skin['bones']); home = np.array([skin['bones'][n] for n in names])
if src.endswith('.json'): # прогон tools/local/ride.sh: вместо номеров кадров имя состояния (walk: «шаг», бег, прыжок…) и, если надо, от:до:через
    F = []; S = 1
    for i, f in enumerate(json.load(open(src))['frames']):
        S = f.get('s') or S
        if 'rig' in f and 'at' in f: F.append((i, {'bones': f['rig'], 'mark': f['mark'], 'm': {'s': S, 'at': f['at'][:3], 'floor': 0, 'state': f['mark'] + ' ' + f['state'], 'ph': f['ph'], 'legs': {}}}))
    F = [x for x in F if x[1]['mark'] == sys.argv[4]]
    if len(sys.argv) > 5: a, b, c = map(int, sys.argv[5].split(':')); F = F[a:b:c]
    else: one = sum(((F[i][1]['m']['ph'] - F[i - 1][1]['m']['ph']) % 1) for i in range(len(F) - 9, len(F))) / 9; F = F[-int(1 / one + 1.5):]
    F = F[::2] if len(F) > 40 else F; sys.argv = sys.argv[:4] + ['local']
else: F = [json.loads(l) for l in open(src)]; F = [(i + 1, f) for i, f in enumerate(F) if f.get('m') and f.get('bones')]
legs = [n[:-1] for n in names if n.startswith('Leg') and n.endswith('1')]
if sys.argv[-1] == 'local': pass
elif len(sys.argv) > 5: a, b = map(int, sys.argv[4:6]); F = [x for x in F if a <= x[0] <= b]
else:
    k = next(l for l in legs if l.endswith('BL')); on = [x[1]['m']['legs'][k][0] == 'on' for x in F]
    down = [i for i in range(len(F) // 3, len(F)) if on[i] and not on[i - 1]] or [len(F) // 2]; F = F[down[0]:(down + [len(F) - 1])[1] + 1]
def pose(f):
    o = np.zeros_like(P); s = f['m']['s']
    for i, n in enumerate(names):
        c = f['bones'][n]; w = np.where(B == i, W, 0).sum(1)[:, None]
        if w.any(): o += w * ((P - home[i]) * s @ np.array(c[3:12]).reshape(3, 3).T + np.array(c[:3]))
    return o
foot = {l: names.index(l + '3' if l + '3' in names else l + '2') for l in legs}
own = {l: (np.where(B == foot[l], W, 0).sum(1) > .5).reshape(-1, 3).all(1) for l in legs}
CW, CH = 420, 360; cols = 6; sheet = Image.new('RGB', (CW * cols, CH * -(-len(F) // cols)), '#dfe9f7')
# мерка одна на весь лист
at0 = np.array(F[0][1]['m']['at'])
span = np.ptp(pose(F[0][1])[~np.isin(B[:, 0], [names.index(n) for n in names if n.startswith('Tail') or n == 'Fan'])], axis=0); scale = float(__import__('os').environ.get('ZOOM', 1)) * .66 * CW / max(span[0], span[2])
for n, (no, f) in enumerate(F):
    v = pose(f); m = f['m']; at = np.array(m['at']); R = np.array(f['bones']['Body'][3:12]).reshape(3, 3); fwd = -R[:, 2] * [1, 0, 1]; fwd /= np.linalg.norm(fwd); right = np.array([-fwd[2], 0, fwd[0]])
    q = lambda p: ((p - at) @ fwd * scale + CW * (.56 if 'ZOOM' not in __import__('os').environ else .6), CH - 34 - (p[..., 1] - m['floor']) * scale)
    im = Image.new('RGB', (CW, CH), '#dfe9f7'); d = ImageDraw.Draw(im); d.rectangle((0, CH - 34, CW, CH), fill='#f5f8ff')
    x, y = q(v); tri = np.stack([x, y], 1).reshape(-1, 3, 2); depth = (v @ right).reshape(-1, 3).mean(1)
    for t in tri: d.polygon([tuple(p) for p in t], fill='#cad6e8')
    for l in sorted(legs, key=lambda l: l[-1] == 'L' and 1 or 0, reverse=True): # дальняя (левая) раньше
        c = '#c23b3b' if l[-1] == 'L' else '#3f57c4'; J = [np.array(f['bones'][l + str(i)][:3]) for i in (1, 2, 3) if l + str(i) in names]
        if len(J) == 2: z = v[np.where(B[:, 0] == foot[l])[0]]; low = z[np.argsort((z - J[1]) @ np.array(f['bones'][l + '2'][3:12]).reshape(3, 3)[:, 1])[:60]].mean(0); J.append(low) # стопы отдельно нет: до подошвы
        idx = np.where(own[l])[0]; idx = idx[np.argsort(depth[idx])]
        nor = np.cross(v.reshape(-1, 3, 3)[idx, 1] - v.reshape(-1, 3, 3)[idx, 0], v.reshape(-1, 3, 3)[idx, 2] - v.reshape(-1, 3, 3)[idx, 0]); nor /= np.maximum(1e-9, np.linalg.norm(nor, axis=1))[:, None]
        base = np.array([0xc2, 0x3b, 0x3b] if l[-1] == 'L' else [0x3f, 0x57, 0xc4])
        for i, t in enumerate(idx): d.polygon([tuple(p) for p in tri[t]], fill=tuple((base * (.45 + .25 * abs(nor[i, 1]) + .15 * abs(nor[i] @ right))).astype(int)))
        pts = [tuple(float(u) for u in q(j)) for j in J]
        if len(J) < 3: continue
        d.line(pts, fill=c, width=9, joint='curve')
        for p in pts: d.ellipse((p[0] - 6, p[1] - 6, p[0] + 6, p[1] + 6), fill=c)
    L = ' '.join('%s:%s' % (l[3:], m['legs'][l][0]) for l in legs if l in m['legs']); d.text((4, 3), '%d  %s  ph%.2f' % (no, m['state'], m['ph']), fill='#c00000'); d.text((4, 15), L, fill='#505a70')
    sheet.paste(im, (n % cols * CW, n // cols * CH))
sheet.save(out, quality=88); print(out, sheet.size, 'кадров', len(F))
