"""Воздушный шар и стройка лагеря: на какой день строится каждая ступень. Запуск: python3 -I tools/test/trek.py
Цены, порядок и мешок читаются из src/shared/Trek.luau. Числа отсюда же стоят в docs/trek.md."""
import pathlib
import re

SRC = (pathlib.Path(__file__).resolve().parents[2] / 'src/shared/Trek.luau').read_text(encoding='utf-8')
num = lambda name: float(re.search(rf'\b{name} = ([\d.]+)', SRC).group(1))
FULL, CURVE, STONE, STONES, CURIO, SURE = (num(n) for n in ('FULL', 'CURVE', 'STONE', 'STONES', 'CURIO', 'SURE'))
TIME = 8 * 60                              # минут до полного мешка
ORDER = [(i, int(s), int(c)) for i, s, c in re.findall(r'id = "(\w+)", stage = (\d), cost = (\d+)', SRC.split('Trek.ORDER = {')[1].split(':: { Step }')[0])]
NAME = {'stove': 'печь', 'home': 'дом', 'wheel': 'карусель', 'kettle': 'котёл', 'horn': 'рог', 'scope': 'труба', 'stand': 'памятник'}

def load(minutes): return int(FULL * min(1, minutes / TIME) ** CURVE + 1e-6)

def play(entries, skip=0, days=120):
    """entries: входы за день, (минута дня, сколько минут играет). На входе зовут шар и сразу отправляют, перед уходом ещё раз."""
    step = have = stones = miss = finds = 0; chance = 0.0; log = []; sent = None; got = 0
    for day in range(1, days + 1):
        if skip and (day - 1) % 7 >= 7 - skip: continue
        built = []
        for at, long in entries:
            start = day * 1440 + at
            for now in (start, start + long):
                if sent is None:
                    sent = now; n = FULL if step == 0 else 0   # первый полёт полон за минуту, его ждут на месте
                    if not n: continue
                else: n = load(now - sent); sent = now
                got += n; have += n
                while have >= (cost := ORDER[step][2] if step < len(ORDER) else STONE):
                    have -= cost
                    if step < len(ORDER): built.append(f'{NAME[ORDER[step][0]]} {ORDER[step][1]}'); step += 1
                    else: stones += 1
        log.append((day, built, step, stones, got))
    return log

if __name__ == '__main__':
    print(f'ступеней {len(ORDER)}, ящиков на всё {sum(c for *_, c in ORDER)}')
    print('в мешке: ' + ', '.join(f'{t} {load(m)}' for t, m in (('10 минут', 10), ('30 минут', 30), ('час', 60), ('2 часа', 120), ('4 часа', 240), ('8 часов', 480))))
    KIND = {'30 минут, один вход': ([(600, 30)], 0), '30 минут, 5 дней из 7': ([(600, 30)], 2), '90 минут подряд': ([(600, 90)], 0), 'утром и вечером по 45': ([(480, 45), (1140, 45)], 0)}
    for name, (entries, skip) in KIND.items():
        log = play(entries, skip)
        when = {b: d for d, bs, *_ in log for b in bs}
        last = max(when.values()); days = sorted(set(when.values()))
        full = next((d for d, *_, s, _ in log if s >= STONES), None)
        per = (log[-1][4] - log[0][4]) / (log[-1][0] - 1)
        print(f'\n{name}: всё построено на {last}-й день, дольше всего ждать {max(b - a for a, b in zip(days, days[1:]))} дней, {int(STONES)} камней на {full}-й день, находка примерно раз в {1 / (CURIO * per):.0f} дней')
        print('  ' + ', '.join(f'{b} день {d}' for b, d in when.items()))
