"""Морды зверей для малинника (src/client/AskWood.luau): где у каждого рот и куда ложатся пятна сока. С сеток зверей в out/models главной папки (SKIN) -> src/client/Muzzle.luau.
python3 -I tools/lab/muzzle.py
Пятно ищется на самой коже: место у рта, где она почти ровная, ничем не закрыта и видна спереди или сбоку. С аргументами: только эти звери, файл не пишется."""
import json, os, pathlib, re, subprocess, sys
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; main = pathlib.Path(subprocess.run(['git', '-C', str(root), 'rev-parse', '--git-common-dir'], capture_output=True, text=True).stdout.strip()).resolve().parent
SKIN = pathlib.Path(os.environ.get('SKIN', main / 'out/models'))
pets = re.findall(r'\n\t(\w+) = \{ [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+ \}', (root / 'src/shared/Walk.luau').read_text())
unit = lambda v: v / max(1e-9, np.linalg.norm(v))
def cast(tri, o, d): # ближнее пересечение луча с треугольниками
    a, e, f = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]; h = np.cross(d, f); k = (e * h).sum(1); ok = np.abs(k) > 1e-9; k = np.where(ok, k, 1); s = o - a
    u = (s * h).sum(1) / k; q = np.cross(s, e); v = (d * q).sum(1) / k; t = (f * q).sum(1) / k; ok &= (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0); t = np.where(ok, t, 1e9); i = t.argmin(); return (i, t[i]) if t[i] < 1e8 else (None, 0)
# У кого рот прячется за бивнями, задано руками: место от кости головы и ширина.
HAND = { 'frost_mammoth': ((0, -2.5, -2.3), 2.6), 'lava_babirusa': ((0, -1.15, -2.25), 1.5), 'nebula_quetzal': ((0, -.75, -3.3), 1.1) } # у кетцаля клюв тоньше пятна: пятна надеты на него по длине
# Радужка у всех в сетке GlowEye, у этих в другой. Пятно держится от неё подальше, чтобы сок не залепил глаз.
EYE = { 'sand_moloch': 'Glow', 'frost_jerboa': 'Glow', 'leaf_pangolin': 'Glow', 'nebula_quetzal': 'GlowStar', 'astral_leviathan': 'GlowStar', 'star_anomalocaris': 'GlowStar' }
def near_bones(names, hi, ji): return [i for i, x in enumerate(names) if i in (hi, ji) or re.match(r'(Horn|Tusk|Beak|Brow|Crown|Nose|Snout|Trunk|Tooth|Fang|Ear|Neck)', x)]
rows = []
for s in sys.argv[1:] or sorted(pets):
    d = json.loads((SKIN / f'{s}.skin.json').read_text()); J = lambda k: [x for m in d['meshes'].values() for x in m[k]]; names, home = list(d['bones']), list(d['bones'].values())
    p = np.array(J('p'), float).reshape(-1, 3); n = len(p); bi, w = np.array(J('b'), int).reshape(-1, 4), np.array(J('w'), float).reshape(-1, 4); tr = np.arange(n).reshape(-1, 3)[:, ::-1]     # обход в файле обратный
    own = bi[np.arange(n), w.argmax(1)]; home = np.array(home); heads = []
    iris = d['meshes'].get(EYE.get(s, 'GlowEye')); iris = np.array(iris['p'], float).reshape(-1, 3, 3) if iris else np.zeros((0, 3, 3)); iris = np.concatenate([iris.reshape(-1, 3), iris.mean(1)])
    for head in [x for x in names if re.fullmatch(r'Head([A-Z]+)?', x)]:
        jaw = 'Jaw' + head[4:]; hi = names.index(head); ji = names.index(jaw) if jaw in names else None; axis = home[hi][0]
        q = p[own == ji] if ji is not None and (own == ji).sum() > 3 else p[own == hi]
        mid = q[np.abs(q[:, 0] - np.median(q[:, 0])) < max(.3, .3 * np.ptp(q[:, 0]))]
        mid = mid if len(mid) > 3 else q; lip = mid[mid[:, 2] <= mid[:, 2].min() + .12 * np.ptp(mid[:, 2])]; lip = np.array([np.median(lip[:, 0]), lip[:, 1].max(), lip[:, 2].min()]) # верх переднего края челюсти
        T = tr[np.isin(own[tr[:, 0]], [i for i in (hi, ji) if i is not None])]; tri = p[T]
        # ширина морды: лучи с боков чуть глубже губ
        wide = []
        for back in (.1, .2, .3):
            c = lip + (0, 0, back * np.ptp(q[:, 2])); hit = [cast(tri, c + np.array((k * 40, 0, 0)), np.array((-k, 0, 0.))) for k in (1, -1)]
            if all(h[0] is not None for h in hit): wide.append(80 - hit[0][1] - hit[1][1])
        if s in HAND: lip = home[hi] + np.array(HAND[s][0])
        width = HAND[s][1] if s in HAND else float(np.clip(np.median(wide) if wide else np.ptp(q[:, 0]) * .5, .3, 6)); full = np.ptp(np.clip(p[own == hi][:, 0] - home[hi][0], -3, 3)); side = max(width, .32 * full); spots = [] # у клюва пятна заходят на щёки
        T0 = tr[np.isin(own[tr[:, 0]], near_bones(names, hi, ji))]; all_ = p[T0]; n0 = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(n0, axis=1); ok = area > 1e-6
        rnd = np.random.default_rng(7); pick = rnd.choice(np.flatnonzero(ok), 700, p=area[ok] / area[ok].sum()); u = rnd.random((700, 2)); u = np.where(u.sum(1, keepdims=True) > 1, 1 - u, u)
        P = tri[pick, 0] + (tri[pick, 1] - tri[pick, 0]) * u[:, :1] + (tri[pick, 2] - tri[pick, 0]) * u[:, 1:]; N = n0[pick] / area[pick][:, None]
        for lid in (.16, .08, 0): # сперва дальше от глаза на толщину века; у кого глаза во всё лицо, ближе, но не на радужку
            found, thin, spots = [], [], []
            for at, norm, ti in zip(P, N, pick):
                gap = (at - lip) / side
                if gap[2] > 1.05 or gap[1] > .4 or gap[1] < -.8 or abs(gap[0]) > 1 or norm[2] > .55: continue # только вокруг рта, ниже глаз, и не изнанка
                if cast(all_, at + norm * .02, norm)[1]: continue # закрыто губой, зубом или шерстью
                seen = max((unit(np.array(v)) @ norm, cast(all_, at + norm * .02, unit(np.array(v)))[1] == 0) for v in ((0, .3, -1), (1, .3, -.3), (-1, .3, -.3)))
                if not seen[1] or seen[0] < .3: continue # ни спереди, ни сбоку не видно
                free = np.linalg.norm(iris - at, axis=1).min() - lid * side if len(iris) else 9
                if free < .12 * side: continue
                x = unit(np.cross(norm, (0, 1, .01))); y = np.cross(norm, x); best = 0
                for r in np.array((.3, .25, .2, .16, .12)) * side: # самое большое пятно, под которым кожа почти ровная
                    if r > free: continue
                    bad = 0
                    for k in range(10):
                        q = at + (x * np.cos(k * .628) + y * np.sin(k * .628)) * r * .85; far = cast(all_, q + norm * 1.5 * r, -norm)[1]; bad += not far or abs(far / r - 1.5) > .3
                    if bad <= (1 if r > .2 * side else 3): best = r; break
                thin.append((1 - .5 * np.linalg.norm(gap), at, norm, min(.2 * side, free), ti)) # узкий клюв: пятно просто надето на него
                if best: found.append((best / side * max(.05, 1.3 - np.linalg.norm(gap * (.5, 1, .8))) * (1.15 if norm[2] < -.3 else 1), at, norm, best, ti))
            found = found if len(found) > 12 else found + thin
            while found and len(spots) < 6: # по одному, чтобы не ложились друг на друга
                _, at, norm, r, ti = max(found, key=lambda q: q[0]); bone = own[T[ti][0]]; spots.append(f'{{ "{names[bone]}", {", ".join(f"{v:.2f}" for v in (*(at - home[bone]), *norm, r))} }}')
                found = [q for q in found if np.linalg.norm(q[1] - at) > .85 * (r + q[3])]
            if len(spots) > 4: break
        m = lip - home[hi]; heads.append(f'{{ bone = "{head}", at = {{ {m[0]:.2f}, {m[1]:.2f}, {m[2]:.2f} }}, wide = {side:.2f}, {", ".join(spots)} }}')
        print(f'{s:22} {head:7} рот {m.round(2)} ширина {width:.2f} {side:.2f} пятен {len(spots)}')
    rows.append(f'\t{s} = {{ ' + ', '.join(heads) + ' },')
if not sys.argv[1:]: (root / 'src/client/Muzzle.luau').write_text('--!nonstrict\n-- Рот зверя и пятна ягодного сока на морде в мерах модели (умножить на rig.scale), от начала кости: место, куда смотрит, радиус. Пишет tools/lab/muzzle.py.\nreturn {\n' + '\n'.join(rows) + '\n}\n')
