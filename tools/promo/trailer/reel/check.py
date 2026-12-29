"""Замеры ролика reel по костям: python3 -I tools/promo/trailer/reel/check.py (сначала reel/bones.mjs). По планам: скольжение стоящей лапы хранителя, рывки костей, застывание, камера внутри зверя, рывки рук и ног героев."""
import json, math, re
B = json.load(open('out/reel/bones.json')); d = lambda a, b: math.dist(a[:3], b[:3])
def turn(a, b):  # угол между двумя осями одной кости, рад
    t = sum(a[3 + i] * b[3 + i] for i in range(9)); return math.acos(max(-1, min(1, (t - 1) / 2)))
for s in B:
    F = s['F']; dt = [b['t'] - a['t'] for a, b in zip(F, F[1:])]; out = []
    names = {k for f in F for k in f['beasts'] if not re.match(r'arrive|bo_|big_bo|giant_walrus', k)}
    for k in sorted(names):
        L = [(i, f['beasts'][k]) for i, f in enumerate(F) if k in f['beasts']]
        if len(L) < 8: continue
        run = [(i, a, b) for (i, a), (j, b) in zip(L, L[1:]) if j == i + 1 and dt[i] > 1e-4]
        if not run: continue
        tips = [n for n in L[0][1] if re.search(r'^(Arm|Leg)[LR]3$|^Leg[FBM]?[LR][23]$', n)]
        slip = []
        for n in tips:
            low = min(b[n][1] for _, b in L)
            for i, a, b in run:
                if a[n][1] < low + .35 and b[n][1] < low + .35 and abs(a[n][1] - b[n][1]) < .05: slip.append((math.hypot(a[n][0] - b[n][0], a[n][2] - b[n][2]) / dt[i], n, F[i]['n']))
        spin = max(((turn(a[n], b[n]) / dt[i], n, F[i]['n']) for i, a, b in run for n in a if n in b), default=(0, '', 0))
        still, best = 0, 0
        for i, a, b in run:
            still = still + dt[i] if max(d(a[n], b[n]) for n in a if n in b) < .004 else 0; best = max(best, still)
        near = min(d(b[n], F[i]['eye']) for i, b in L for n in b)
        slip.sort(reverse=True); med = slip[len(slip) // 2][0] if slip else 0
        out.append(f"  {k.split(':')[0]}: опора {len(slip)}, скольжение медиана {med:.1f} наибольшее {slip[0][0] if slip else 0:.1f} ({slip[0][1:] if slip else ''}); поворот кости до {spin[0]:.0f} рад/с ({spin[1]}, кадр {spin[2]}); замер {best:.2f} с; до камеры {near:.1f}")
    fast = []; hold = {}
    for i, (a, b) in enumerate(zip(F, F[1:])):
        if dt[i] < 1e-4: continue
        for k in a['men']:
            if k in b['men'] and len(a['men'][k]) >= 12 and 'Lower' not in k.replace('LowerTorso', ''):
                fast.append((turn(a['men'][k], b['men'][k]) / dt[i], k, a['n']))
    fast.sort(reverse=True); eye = [d(a['eye'] + [0], b['eye'] + [0]) for a, b in zip(F, F[1:])]; acc = max((abs(b - a), F[i]['n']) for i, (a, b) in enumerate(zip(eye, eye[1:]))) if len(eye) > 2 else (0, 0)
    print(s['id'], f"кадры {s['a']}-{s['a'] + len(F)}; герои до {fast[0][0]:.0f} рад/с {fast[0][1:]}; рывок камеры {acc[0]:.2f} студа за кадр (кадр {acc[1]})"); print('\n'.join(out))
