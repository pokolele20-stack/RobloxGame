"""Чем зверь касается земли, по весам сетки: feet — длина ступни вперёд и назад от щиколотки, low — крайние точки каждой низкой кости (в осях модели от начала кости), wing — пределы взмаха.
Анимация катит ступню через носок и не пускает хвосты, плавники и живот под землю. Поля лежат в assets/models/<id>.json, игра берёт их из src/shared/Ground.luau.
Запуск после export.py: python3 -I tools/sculpt/feet.py [id ...]"""
import sys, json, pathlib
from math import sin, cos, pi
root = pathlib.Path(__file__).resolve().parents[2]
WAYS = [(0, -1, 0)] + [(sin(e) * sin(k * pi / 6), -cos(e), sin(e) * cos(k * pi / 6)) for e in (.4, .8, 1.2, 1.5, 2, 2.6) for k in range(12)]  # первые 49 вниз и вбок, дальше вверх: поднятый хвост и колено на бегу переворачиваются

def ground(view, d):
    names = list(view['bones']); nodes = d['nodes']; H = d['size'][1]; own = {n: [] for n in names}; feet, low = {}, {}
    fist = [next((k for k, c in enumerate(names) if n.startswith('Fingers') and c == 'Arm' + n.rstrip('0123456789')[-1] + '3'), i) if d.get('gait') == 'ape' else i for i, n in enumerate(names)]  # кто бежит на кулаках, у того пальцы это часть опоры
    for m in view['meshes'].values():
        for i in range(len(m['p']) // 3):
            w, b = max(zip(m['w'][i * 4:i * 4 + 4], m['b'][i * 4:i * 4 + 4])); b = fist[b]; a = view['bones'][names[b]]; own[names[b]].append([m['p'][i * 3 + k] - a[k] for k in range(3)])
    for n, P in own.items():
        a = view['bones'][n]
        if not P or (min(p[1] for p in P) + a[1] > H * .5 and not n.startswith(('Tail', 'Fluke', 'Arm'))): continue  # хвост на бегу опускается, руки с когтями в приседе
        far = lambda S, w: max(p[0] * w[0] + p[1] * w[1] + p[2] * w[2] for p in S)
        top = {w: [round(c, 2) for c in max(P, key=lambda p: p[0] * w[0] + p[1] * w[1] + p[2] * w[2])] for w in (WAYS if n.startswith(('Tail', 'Fluke', 'Leg')) else WAYS[:49])}; q = [top[WAYS[0]]]
        flat = WAYS[:13] if n.startswith('Leg') else []  # подошва стоит на земле плашмя и на виду, ей хватит ошибки в 0,4 %
        while True:  # добавляю самую нужную точку, пока при любом повороте под землю не уходит больше 1,5 % роста
            gap, w = max(((far([top[w]], w) - far(q, w)) / (.004 if w in flat else .015), w) for w in top)
            if gap < H: break
            q.append(top[w])
        low[n] = q
        if n.startswith('Leg') and n.endswith('3') and n[:-1] + '2' in names:
            up = [c for c in names if nodes[c].get('parent') == n]; z = [p[2] for p in P if p[1] + a[1] < max(.12, a[1] * .15)] + [p[2] + view['bones'][c][2] - a[2] for c in up for p in own[c]]
            if z: feet[n[:-1]] = [round(max(0, -min(z)), 2), round(max(0, max(z)), 2)]
    return {'feet': feet, 'low': low, 'wing': wings(view, d, own)}

def wings(view, d, own):
    # wing — пределы взмаха вниз и вверх, сумма углов по суставам: дальше сетка крыла больше чем на 3 % роста заходит за середину тела на второе крыло
    H = d['size'][1]; out = {}
    for n in own:
        if not (n.startswith('Wing') and n.endswith('1')): continue
        chain = [c for c in (n, n[:-1] + '2', n[:-1] + '3') if c in own]; side = 1 if view['bones'][n][0] > 0 else -1; part = [1 / (1 + .45 * k) ** 2 for k in range(len(chain))]  # корень крыла идёт впереди концов
        at = [(view['bones'][c][0] * side, view['bones'][c][1]) for c in chain]; P = [(k, p[0] * side, p[1]) for k, c in enumerate(chain) for p in own[c][::2]]
        def inside(u):  # докуда к середине тела доходит крыло, поднятое на u
            x, a, turn = at[0][0], 0, []
            for k, p in enumerate(part):
                a += u * p / sum(part); turn.append((x, cos(a), sin(a)))
                if k + 1 < len(at): x += (at[k + 1][0] - at[k][0]) * cos(a) - (at[k + 1][1] - at[k][1]) * sin(a)
            return min(turn[k][0] + px * turn[k][1] - py * turn[k][2] for k, px, py in P)
        out[n] = []
        for s in (-1, 1):
            u = .3
            while u < 2.5 and inside(s * u) > -.03 * H: u += .05
            out[n].append(round(u, 2))
    return out

def module():
    lua = lambda v: '{' + ','.join(f'{k}=' + lua(x) for k, x in v.items()) + '}' if isinstance(v, dict) else '{' + ','.join(map(lua, v)) + '}' if isinstance(v, list) else f'{v:g}'
    rows = []
    for f in sorted((root / 'assets/models').glob('*.json')):
        d = json.loads(f.read_text())
        if 'low' in d and d.get('assetId'): rows.append(f"\t{d['id']} = {lua({'feet': d['feet'], 'low': d['low'], 'wing': d['wing']})},")
    (root / 'src/shared/Ground.luau').write_text('--!strict\n-- Собрано tools/sculpt/feet.py: ступни, крайние точки низких костей и пределы взмаха крыльев каждого зверя.\nlocal Ground: { [string]: { feet: { [string]: { number } }, low: { [string]: { { number } } }, wing: { [string]: { number } } } } = {\n' + '\n'.join(rows) + '\n}\n\nreturn Ground\n'); return len(rows)

if __name__ == '__main__':
    for f in sorted((root / 'out/models').glob('*.skin.json')):
        i = f.name.split('.')[0]; jf = root / f'assets/models/{i}.json'
        if i.startswith('kit_') or (sys.argv[1:] and i not in sys.argv[1:]) or not jf.exists(): continue
        d = json.loads(jf.read_text())
        if not d['gait']: continue      # рябина и снегирь Большого Бо не ходят
        d.update(ground(json.loads(f.read_text()), d)); jf.write_text(json.dumps(d, ensure_ascii=False, indent=1))
    print('зверей в Ground.luau', module())
