#!/usr/bin/env bash
# Каждая кнопка игры на живой логике (buttons.luau), двадцать четыре части сразу, около трёх минут. RBX_VERSION=<номер> для черновика.
cd "$(dirname "$0")/../.."
for half in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do
  sed "s/^local HALF = 1$/local HALF = $half/" tools/test/buttons.luau > "out/buttons$half.luau"
  bash tools/roblox/run_luau.sh "out/buttons$half.luau" > "out/buttons$half.log" 2>&1 &
done
wait
python3 -I - <<'PY'
import re
bad, seen, count = 0, {}, 0
for half in range(1, 25):
    text = open(f'out/buttons{half}.log', encoding='utf-8').read().replace('\\\\n', '\n').replace('\\n', '\n')
    done = re.search(r'^ошибок (\d+)', text, re.M)
    print(re.sub(r'^кнопка .*\n', '', text, flags=re.M))
    bad += int(done[1]) if done else 1
    count = max(count, int((re.search(r'^всего (\d+)', text, re.M) or [0, 0])[1]))
    for ok, line, full in re.findall(r'^кнопка (\d) (\S+) (.+)$', text, re.M): seen.setdefault(line, {}).setdefault(full, []).append(ok == '1')
for line, all in seen.items():
    for full, was in all.items():
        # Та же кнопка, созданная заново после сворачивания панели, уже нажата другим путём. То же с крестом новости, которая вышла сама посреди сценария, и с окном, которое открыл сам тест (TaskScript).
        if not any(was) and not (('<Hud:' in full or '<Guide:' in full or '<TaskScript:' in full) and any(any(w) for f, w in all.items())): bad += 1; print('FAIL не нажата кнопка из', full)
if len(seen) != count: bad += 1; print('FAIL на экране побывало кнопок', len(seen), 'из', count)
print('ошибок всего', bad)
PY
