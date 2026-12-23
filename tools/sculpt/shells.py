"""Рельеф скорлупы каждого яйца для трещин и дырок (src/client/HatchEgg.luau): на сколько мех, пластины и обода выступают над голой формой EGG.
Запуск: python3 -I tools/sculpt/shells.py   пишет src/client/Shells.luau. После правки kit_eggs.py запустить снова."""
import sys, pathlib, math; root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/sculpt'))
import numpy as np, lib
got = {}
def export(K): got['kit'] = K
lib.kit_export = export
import runpy; sys.argv = ['kit_eggs.py']; G = runpy.run_path(str(root / 'tools/sculpt/kit_eggs.py')); K, EGG = got['kit'], G['EGG']
ROWS, COLS, STEP = 14, 24, .03; ABC = '0123456789abcdefghijklmnopqrstuvwxyz'; out = []
for name, f, nodes in K.list:
    if not name.startswith('egg_'): continue
    m = K.make(name, f, nodes); T = np.array([t[1] for t in m.t]); e1, e2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; H = np.zeros((ROWS, COLS))
    for i in range(ROWS):
        for j in range(COLS):
            a = 2 * math.pi * j / COLS; z = .35 + (5.3 - .35) * i / (ROWS - 1); P = EGG.at(math.degrees(a) * 1, z); n = lib.unit(EGG.at(math.degrees(a), z, .1) - P); o = P + n * 1.05; d = -n
            h = np.cross(d, e2); q = (e1 * h).sum(1); q = np.where(abs(q) < 1e-9, 1e-9, q); s = o - T[:, 0]; u = (s * h).sum(1) / q; w = np.cross(s, e1); v = (w @ d) / q; t = (e2 * w).sum(1) / q; ok = (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0); H[i, j] = max(0, 1.05 - t[ok].min()) if ok.any() else 0
    P = np.pad(np.concatenate([H[:, -1:], H, H[:, :1]], 1), ((1, 1), (0, 0)), 'edge'); S = np.stack([P[1 + a:ROWS + 1 + a, 1 + b:COLS + 1 + b] for a in (-1, 0, 1) for b in (-1, 0, 1)]); H = np.maximum(np.sort(S, 0)[-3], H)     # сглажено по соседям, одиночный шип не в счёт
    out.append(f'\t{name} = "' + ''.join(ABC[min(35, round(x / STEP))] for x in H.ravel()) + '",'); print(name, H.mean(1).round(2))
(root / 'src/client/Shells.luau').write_text(f'''--!strict
-- Пишет tools/sculpt/shells.py: насколько мех, пластины и обода яйца выступают над голой скорлупой. {ROWS} поясов снизу вверх по {COLS} мест вокруг, знак это {STEP} высоты лепки.
return {{
''' + '\n'.join(out) + '\n} :: { [string]: string }\n')
