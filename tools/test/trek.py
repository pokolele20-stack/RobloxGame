"""Походы и стройка: за сколько дней строится лагерь. Запуск: python3 -I tools/test/trek.py
Числа отсюда же стоят в docs/trek.md. Меняются аргументами: python3 -I tools/test/trek.py PRICE=10,40,120 NIGHT=10 HOUR=3
Игрок покупает самую дешёвую ступень, на которую открыт мир, Тропу раньше остального. Звери идут туда, где не хватает на ближайшие покупки."""
import sys

OPT = dict(a.split('=') for a in sys.argv[1:])
nums = lambda k, d: [float(x) for x in OPT.get(k, d).split(',')]
PRICE = nums('PRICE', '10,40,120')          # штук за ступень 1, 2, 3
NIGHT, HOUR = nums('NIGHT', '10')[0], nums('HOUR', '3')[0]   # приносит один зверь за 8 часов и за час
HOME = nums('HOME', '0.4')[0]              # зверь из этого же мира: на столько больше
OWN = nums('OWN', '0.5')[0]                # доля походов, где у игрока нашёлся зверь этого мира
RIDE, CAP = 1, nums('CAP', '4')[0]         # штук за заезд и сколько раз в день
# На какой минуте игры открывается мир: активный игрок, половину времени отдыхает (docs/game-design.md, «Темп»).
OPEN = [0, 7, 36, 68, 128, 203, 313, 505]
WORLD = ['Лёд', 'Бревно', 'Кристалл', 'Кирпич', 'Карамель', 'Уголёк', 'Светогриб', 'Звезда']
# Постройка: из какого мира нужна вещь на каждой ступени. Тропа даёт первое место даром.
BUILD = {'Тропа': (None, 2, 5), 'Печь': (2, 4, 6), 'Дом': (2, 3, 7), 'Карусель': (2, 5, 8), 'Котёл': (1, 4, 6), 'Рог': (1, 3, 8), 'Труба': (1, 3, 8), 'Памятник': (1, 4, 7)}
TROPA = [0, 10, 40]                        # своя цена у Тропы: она окупает остальное

def cost(name, step): return TROPA[step] if name == 'Тропа' else PRICE[step]
TOTAL = sum(cost(n, s) for n, w in BUILD.items() for s in range(3) if w[s])

def play(minutes, trips, days=60, skip=0):
    """trips: сколько раз в день звери успевают сходить на 8 часов и на час. skip: каждый седьмой день столько дней пропущено."""
    have, built, log, played = [0.0] * 9, {n: (1 if n == 'Тропа' else 0) for n in BUILD}, [], 0
    for day in range(1, days + 1):
        if skip and (day - 1) % 7 >= 7 - skip: continue
        worlds = sum(played + minutes >= m for m in OPEN); got = []
        def want():
            # Чего не хватает: по очереди покупок, одна вещь на всех зверей.
            for name, step in order(built, worlds):
                w = BUILD[name][step]
                if have[w] < cost(name, step): return w
            return worlds
        def buy():
            while True:
                for name, step in order(built, worlds):
                    w, c = BUILD[name][step], cost(name, step)
                    if have[w] >= c: have[w] -= c; built[name] += 1; got.append(f'{name} {built[name]}'); break
                else: return
        rides = min(CAP, minutes / 5)
        for i in range(int(rides)): have[min(worlds, want())] += RIDE
        for many, load in ((trips[0] if day > 1 else 0, NIGHT), (trips[1], HOUR)):
            for _ in range(many * built['Тропа']): have[want()] += load * (1 + HOME * OWN)
        buy(); played += minutes
        log.append((day, worlds, got, sum(built.values()) - 1, sum(have)))
    return log, built

def order(built, worlds):
    out = [(n, built[n]) for n in BUILD if built[n] < 3 and BUILD[n][built[n]] <= worlds]
    return sorted(out, key=lambda x: (x[0] != 'Тропа', cost(*x), list(BUILD).index(x[0])))

# Постройки по 3 ступени, у Тропы первая даром: всего 23 покупки.
if __name__ == '__main__':
    print(f'всего нужно {TOTAL:.0f} штук, покупок {sum(1 for w in BUILD.values() for s in w if s)}')
    KIND = {'30 минут, один вход': (30, (1, 0), 0), '30 минут, 5 дней из 7': (30, (1, 0), 2), '90 минут подряд': (90, (1, 1), 0), '90 минут, утро и вечер': (90, (2, 1), 0)}
    done = {}
    for name, (m, trips, skip) in KIND.items():
        log, built = play(m, trips, skip=skip); done[name] = log
        end = next((d for d, _, _, n, _ in log if n == 23), None); first = [next((d for d, _, _, n, _ in log if n >= k), None) for k in (1, 3, 7, 12, 18)]
        q = [d for d, _, g, _, _ in log if g]; gaps = [b - a for a, b in zip(q, q[1:])]
        print(f'{name:26} всё построено: день {end}; 1, 3, 7, 12, 18 покупок: дни {first}; самое долгое ожидание {max(gaps)} дней')
    if 'DAYS' in OPT or len(sys.argv) == 1:
        a, b = done['30 минут, один вход'], done['90 минут подряд']
        print('\nдень | 30 минут в день | 90 минут в день')
        for x, y in zip(a, b):
            if x[2] or y[2]: print(f"{x[0]:>4} | {', '.join(x[2]) or '·'} | {', '.join(y[2]) or '·'}")
        print('\nлежит без дела на 60-й день:', round(a[-1][4]), 'и', round(b[-1][4]))
