"""Одна запись, много камер: out/trailer/<имя>.jsonl -> out/trailer/<имя>.<камера>.jsonl с чужой камерой в каждом кадре (поле cams кладёт сцена).
Запуск: python3 -I tools/preview/cams.py <имя> <камера>"""
import sys, json, pathlib
root = pathlib.Path(__file__).resolve().parents[2] / 'out/trailer'; name, cam = sys.argv[1:3]
with open(root / f'{name}.{cam}.jsonl', 'w') as out:
    for line in open(root / f'{name}.jsonl'):
        f = json.loads(line)
        if cam in f.get('cams', {}): f['c'], f['v'] = f['cams'][cam]
        out.write(json.dumps(f, separators=(',', ':')) + '\n')
