# Сколько источников частиц живёт разом в записи раскадровки: погода мира и залпы Fx.burst. Предел для телефона 14.
import json, sys
live, peak, at = [], 0, 0
for i, line in enumerate(open(sys.argv[1])):
    f = json.loads(line)
    if 'b' not in f:
        continue
    t = i / 30
    live = [x for x in live if x > t] + [t + b[7] for b in f['b']]
    n = len(live) + len(f['em'])
    if n > peak:
        peak, at = n, t
print(f'источников частиц разом {peak}, на {at:.1f} с')
