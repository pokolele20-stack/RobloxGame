"""Где на звере растёт сияние ступени (src/client/Aura.luau): восемь точек хребта от темени до корня хвоста, верх головы и корень хвоста.
Берётся срез сетки по середине тела: из середины груди лучи идут от головы назад, крайняя точка на луче и есть спина. Точки лежат от начала своей кости, в мерках модели.
Запуск после export.py: python3 -I tools/sculpt/crest.py. Итог: src/client/Crest.luau"""
import sys, json, math, pathlib
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]
BODY = ('Body', 'Chest', 'Neck', 'Spine', 'Mantle', 'Head', 'Abdo'); N = 8

def crest(i):
    d = json.loads((root / f'assets/models/{i}.json').read_text()); s = json.loads((root / f'out/models/{i}.skin.json').read_text())
    B = {k: np.array(v) for k, v in s['bones'].items()}; names = list(B); H = (d.get('core') or d['size'])[1]
    m = s['meshes']['Skin']; p = np.array(m['p']).reshape(-1, 3); w = np.array(m['w']).reshape(-1, 4); b = np.array(m['b']).reshape(-1, 4); own = b[np.arange(len(b)), w.argmax(1)]
    body = np.array([n.startswith(BODY) for n in names]); near = max(.12 * H, .3)
    # Точки поверхности: вершины и середины рёбер, иначе на крупных гранях луч проходит мимо.
    T = p.reshape(-1, 3, 3); O = own.reshape(-1, 3); Q = np.concatenate([p, *[(T[:, a] + T[:, (a + 1) % 3]) / 2 for a in range(3)], T.mean(1)]); q_own = np.concatenate([own, *[O[:, a] for a in range(3)], O[:, 0]])
    keep = (np.abs(Q[:, 0]) < near) & body[q_own]; Q, q_own = Q[keep], q_own[keep]
    chest = B.get('Chest', B['Body']); c = np.array([0, (B['Body'][1] + chest[1]) / 2, (B['Body'][2] + chest[2]) / 2]); c[1] = min(c[1], np.percentile(Q[:, 1], 70))
    ang = np.arctan2(Q[:, 1] - c[1], Q[:, 2] - c[2]); r = np.hypot(Q[:, 1] - c[1], Q[:, 2] - c[2])      # 0 назад, 90 вверх, 180 вперёд
    head = B.get('Head', B.get('Neck', chest)); hq = Q[[names[k].startswith('Head') for k in q_own]] if 'Head' in B else Q
    top = hq[hq[:, 1].argmax()] if len(hq) else Q[Q[:, 1].argmax()]
    a0 = min(math.radians(160), max(math.radians(80), math.atan2(top[1] - c[1], top[2] - c[2])))
    tail = next((B[n] for n in ('Tail', 'TailA', 'Tail1', 'Abdo1') if n in B), None); a1 = math.radians(12) if tail is None else max(math.radians(2), min(math.radians(50), math.atan2(tail[1] + .06 * H - c[1], max(.01, tail[2] - c[2]))))
    out = []; R = []
    for k in range(N):
        a = a0 + (a1 - a0) * k / (N - 1); near_ = np.abs(ang - a) < math.radians(9); j = np.where(near_)[0]
        if not len(j): j = np.array([np.abs(ang - a).argmin()])
        j = j[r[j].argmax()]; R.append((Q[j] * np.array([0, 1, 1]), q_own[j]))
    for k in range(N):
        a, b_ = R[max(0, k - 1)][0], R[min(N - 1, k + 1)][0]; t = b_ - a; n = np.array([0, t[2], -t[1]]); n = n / (np.linalg.norm(n) or 1)     # наружу от спины
        if n @ (R[k][0] - c) < 0: n = -n
        q, o = R[k]; lean = math.atan2(n[2], n[1]); out.append((names[o], *(q - B[names[o]]), max(-1.2, min(1.45, lean))))
    rear = Q[np.abs(ang - a1) < math.radians(14)]; rp = tail if tail is not None else rear[rear[:, 2].argmax()] * np.array([0, 1, 1])
    hb = 'Head' if 'Head' in B else R[0][1] and names[R[0][1]]
    return out, (hb, *((top - B[hb]) * np.array([0, 1, 1]))), ('Body', *(rp * np.array([0, 1, 1]) - B['Body']))

OWN = {'prism_ceratops': ('Head', 0, 3.1, -1.9)}      # рог на носу выше темени: верх головы назван руками

if __name__ == '__main__':
    have = (root / 'src/client/Crest.luau').read_text(); rows = []; f = lambda q: '{ "%s", %s }' % (q[0], ', '.join('%g' % (round(float(x), 2) + 0.) for x in q[1:]))
    for j in sorted((root / 'assets/models').glob('*.json')):
        d = json.loads(j.read_text())
        if 'gait' not in d or f'\t{d["id"]} = ' not in have and d['id'] not in sys.argv: continue      # кто уже в списке и кого назвали: python3 -I tools/sculpt/crest.py <id>
        line, head, tail = crest(d['id']); o = OWN.get(d['id']); line, head = ([(*o, .15), *line[1:]], o) if o else (line, head); rows.append(f'\t{d["id"]} = {{ {", ".join(map(f, line))}, head = {f(head)}, tail = {f(tail)} }},')
    (root / 'src/client/Crest.luau').write_text('--!strict\n-- Собрано tools/sculpt/crest.py: хребет каждого зверя от темени до хвоста. Кость, место от её начала и наклон наружу (0 вверх, больше назад); head верх головы, tail корень хвоста.\nreturn {\n' + '\n'.join(rows) + '\n} :: { [string]: any }\n')
    print(len(rows), 'зверей')
