"""Место съёмки из готового дубля: один снимок без саней, зверей, игроков и монет. python3 tools/promo/edits/deco.py worlds5 deco5 [кадр]"""
import json, re, sys, pathlib
O = pathlib.Path('out/trailer'); src, dst, at = sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 0
F = [json.loads(x) for x in (O / f'{src}.jsonl').read_text().split('\n') if x]; F = [f for f in F if 'cut' not in f]
live, moved = {}, set()
for i, f in enumerate(F):
    if i <= at:
        for k in f['rm']: live.pop(k, None)
        for d in f['ad']: live[d[0]] = d
    moved |= {m[0] for m in f['mv']}
drop = re.compile(r'^(s:|h$|m:(Me|coin|sled|boost|gob|egg_|potion|ramp|shield|bo_|snow_man))'); f = dict(F[at]); keep = [d for k, d in live.items() if not drop.match(d[1]) and k not in moved and d[4] not in ('ff4d5e', 'd93a4c')]  # два последних цвета: верёвки и дышло упряжи
f.update(ad=keep, mv=[], rm=[], ed=[], em=[], b=[], a=[]); f.pop('x', None); f.pop('sl', None); f['t'] = 0; (O / f'{dst}.jsonl').write_text(json.dumps(f)); print(dst, len(keep), 'вещей, дорога', f.get('z', ['лагерь'])[0])
