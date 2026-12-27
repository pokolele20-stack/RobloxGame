"""Докуда скорлупа горячего яйца доходит в каждую сторону: по этой мерке ладони ложатся на настоящую лепку. Пишет src/client/EggGrip.luau.
Нужны out/preview/kits.json (сетки) и src/client/Shells.luau (какой стороной яйцо стоит)."""
import json, re, pathlib
import numpy as np
TALL, MID, PALM = 2.1, 3.2, 0.52  # как в EggShell.luau; PALM: полширины кисти
HIGH = dict(snow=6.75, pine=6.64, crystal=6.39, desert=6.5, candy=6.8, lava=6.75, shroom=6.38, space=6.52)  # атрибут Size моделей shell_*
kits = json.load(open('out/preview/kits.json')); shells = open('src/client/Shells.luau').read()
def dense(T, step=0.09):
    out = [T.reshape(-1, 3)]
    for a, b, c in T:
        n = int(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / step)
        if n > 1:
            u, v = np.meshgrid(np.arange(n + 1) / n, np.arange(n + 1) / n); u, v = u.ravel(), v.ravel(); k = u + v <= 1
            out.append(a + u[k, None] * (b - a) + v[k, None] * (c - a))
    return np.concatenate(out)
def cloud(egg):
    P = []
    for name, v in kits['shell_' + egg]['m'].items():
        T = np.array(v['p'], float).reshape(-1, 3) * v['size'] + v['mid']
        if name[0] != 'V': P.append(T)
    return np.concatenate(P)
def main():
    out = ['--!strict', '-- Пишет tools/preview/egggrip.py: докуда доходит скорлупа под ладонью. 13 поясов снизу вверх через 15 градусов, в каждом 24 стороны, по две цифры: сотые доли studs сверх 0.4.', '-- skin: сама скорлупа, 25 поясов через 7,5 градуса, 48 сторон.', 'return {']
    for egg, height in HIGH.items():
        turn = float(re.search(r'egg_' + egg + r' = \{.*?turn = ([-\d.]+)', shells, re.S).group(1))
        P = cloud(egg)
        k = TALL / height; P = (dense(P.reshape(-1, 3, 3), 0.25) - [0, MID, 0]) * k
        c, s = np.cos(turn), np.sin(turn); P = P @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
        rows = []
        for i in range(13):
            el = np.radians(-90 + 15 * i); row = ''
            for j in range(24):
                az = np.radians(15 * j); d = np.array([np.cos(el) * np.sin(az), np.sin(el), np.cos(el) * np.cos(az)])
                along = P @ d; off = np.linalg.norm(P - along[:, None] * d, axis=1)
                row += f'{int(np.clip(round((along[off < PALM].max() - 0.4) * 100), 0, 99)):02d}'
            rows.append(row)
        out.append(f'\tegg_{egg} = "{"".join(rows)}",'); print(egg, k, rows[0][:4], rows[6], rows[12][:4])
        # Сама скорлупа, без ширины ладони: 25 поясов через 7,5 градуса, 48 сторон.
        P = (dense(cloud(egg).reshape(-1, 3, 3), 0.1) - [0, MID, 0]) * k @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
        r = np.linalg.norm(P, axis=1); i = np.round(np.degrees(np.arcsin(P[:, 1] / r)) / 7.5 + 12).astype(int); j = np.round(np.degrees(np.arctan2(P[:, 0], P[:, 2])) / 7.5).astype(int) % 48
        skin = np.zeros((25, 48)); np.maximum.at(skin, (i, j), r)
        # Середина между самой острой точкой клетки и обычной: по одному острию ладонь висела бы над гранью.
        near = r > 0.85 * skin[i, j]; total, count = np.zeros((25, 48)), np.zeros((25, 48)); np.add.at(total, (i[near], j[near]), r[near]); np.add.at(count, (i[near], j[near]), 1)
        skin = (skin + total / np.maximum(count, 1)) / 2; skin[0], skin[24] = skin[0].max(), skin[24].max()
        for a in range(1, 24):
            for b in np.where(skin[a] == 0)[0]: skin[a, b] = max(skin[a - 1:a + 2, [b - 1, b, (b + 1) % 48]].max(), 0.4)
        out.append(f'\tskin_{egg} = "{"".join(f"{int(np.clip(round((x - 0.4) * 100), 0, 99)):02d}" for x in skin.ravel())}",')
    out.append('}'); pathlib.Path('src/client/EggGrip.luau').write_text('\n'.join(out) + '\n')
if __name__ == '__main__': main()
