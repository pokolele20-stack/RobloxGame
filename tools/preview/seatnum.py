"""Обычная посадка числами: python3 -I tools/preview/seatnum.py <запись swap_*_new_sit.jsonl>… Насколько каждая часть тел входит в сани: на ровном месте, в гору и на гребне. Норма 0,15."""
import sys, re, pathlib
import numpy as np
SRC = (pathlib.Path(__file__).parent/'swapnum.py').read_text().split('worst = {}')[0].replace('mv = moves()', '')
def load(path):
    sys.argv = ['swapnum.py', path]; g = {'__file__': str(pathlib.Path(__file__).parent/'swapnum.py'), '__name__': 'seat'}
    exec(compile(SRC, 'swapnum', 'exec'), g); return g
if __name__ == '__main__':
    for path in [a for a in sys.argv[1:] if a != '-v']:
        g = load(path); M, worst, low = g['M'], {}, {}
        for f in g['F']:
            g['advance'](f); P = f.get('p')
            if not isinstance(P, dict): continue
            p, r = M(P['sled']); W = g['world'](p); mood = 'гора' if (P.get('climb') or 0) > .05 else 'ровно'
            for n, b in enumerate(P['who']):
                near = g['close'](W, b)
                for k, (c, z) in b.items():
                    d = float(g['deep'](near, c, z).max()); key = (mood, 'ON'[n]+k)
                    if d > worst.get(key, 0): worst[key] = d
        bad = sorted(((v, *k) for k, v in worst.items() if v > .1), reverse=True)
        print(pathlib.Path(path).stem, g['sled'], 'худшее %.2f' % max(worst.values()), '; '.join(f'{m} {k} {v:.2f}' for v, m, k in bad))
