"""Сводка касания: python3 -I tools/promo/trailer/touch.py <клип> [...]. Замер: node tools/promo/trailer/render.mjs <клип> 1 480 touch.
Печатает по каждому клипу: зазор рук и тела до хранителя, пока друг на нём, самый глубокий провал, вертикальное ускорение в полёте, самый низ тела над дорогой, самую долгую застывшую позу."""
import json, re, sys
for arg in sys.argv[1:]:  # клип или клип:fall, если друг висит не 1,46 с
    name, fall = (arg.split(':') + ['1.46'])[:2]; fall = float(fall); F = int((re.search(r'_f(\d+)', name) or [0, 30])[1])  # hop_1_start_f60: 60 кадров в секунду
    R = [r for r in json.load(open(f'out/trailer/{name}.check.json')) if r.get('at')]
    hang = [r for r in R if r.get('hit') is not None and 0 <= r['hit'] <= fall - .02]
    print(f'== {name}: {len(R)} кадров')
    if hang:
        hands = [min(r['gap'].get(k, 99) for k in ('LeftHand', 'RightHand')) for r in hang]; body = [min(r['gap'].values()) if r['gap'] else 99 for r in hang]
        deep = max((d, k, round(r['hit'], 2)) for r in hang for k, d in (r['deep'] or {'-': 0}).items())
        core = max((d, k, round(r['hit'], 2)) for r in hang for k, d in ({k: d for k, d in r['deep'].items() if k in ('Head', 'UpperTorso', 'LowerTorso')} or {'-': 0}).items())
        print(f'  удар: зазор {body[0]}; висит {len(hang)} кадров: зазор тела до {max(body)}, рук до {max(hands)}; провал до {deep}, голова и грудь {core}')
        for k in hang[len(hang) // 2].get('to', {}):
            print('   ', k, 'до поверхности (вправо, вверх, назад, внутри):', [hang[i]['to'][k] for i in (0, 6, 12, 18, 24, 30) if i < len(hang)])
    off = [(round(r['hit'] - fall - .01, 2), {k: d for k, d in r['deep'].items() if d > .15}) for r in R if fall + .01 < (r.get('hit') or 0) < fall + 1.44 and r.get('gap')]
    print('  бросок, сквозь хранителя:', [x for x in off if x[1]])
    # вертикаль: вторая разность высоты по трём кадрам
    ys = [r['at'][1] for r in R]; acc = [None] + [(ys[i + 1] - 2 * ys[i] + ys[i - 1]) * F * F for i in range(1, len(ys) - 1)] + [None]
    fly = [(r['t'], a) for r, a in zip(R, acc) if a is not None and r['low'] > 1.2 and (r['t'] > .9 and (r.get('hit') is None or r['hit'] > fall + .04))]
    if fly:
        g = sorted(a for _, a in fly); print(f'  полёт {len(fly)} кадров: ускорение от {g[0]:.0f} до {g[-1]:.0f}, середина {g[len(g) // 2]:.0f}; без тяжести (> -40) кадров {sum(a > -40 for a in g)}: {[round(t, 2) for t, a in fly if a > -40][:12]}')
    low = min((r['low'], r['foot'], round(r['t'], 2)) for r in R); print(f'  ниже всего {low}')
    # застывшая поза: сколько подряд ни одна часть не сдвинулась в осях груди больше 0,02 за кадр и грудь не повернулась
    best = run = 0; when = 0
    for a, b in zip(R, R[1:]):
        m = max(sum((x - y) ** 2 for x, y in zip(a['rig'][k], b['rig'][k])) ** .5 for k in a['rig']); turn = max(abs(x - y) for x, y in zip(a['sun'], b['sun']))
        run = run + 1 if m < .02 and turn < .01 else 0
        if run > best: best, when = run, b['t']
    print(f'  застыл дольше всего {best / F:.2f} с, к секунде {when:.2f}')
    jump = max((max(sum((x - y) ** 2 for x, y in zip(a['rig'][k], b['rig'][k])) ** .5 for k in a['rig']), round(b['t'], 2)) for a, b in zip(R, R[1:])); print(f'  самый резкий сдвиг части за кадр {jump[0]:.2f} в {jump[1]}')
