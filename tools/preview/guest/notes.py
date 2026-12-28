"""Пометки черновой сцены по кадрам: python3 -I tools/preview/guest/notes.py PantherTreat_bare"""
import json, sys
for l in open(f'out/trailer/{sys.argv[1]}.jsonl'):
    n = json.loads(l).get('p', {}); n = n.get('note') if isinstance(n, dict) else None
    if n: print(n)
