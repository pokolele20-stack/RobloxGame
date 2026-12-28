"""Числа въезда из записи сцены arrive: python3 tools/preview/arrivenum.py out/trailer/<имя>.jsonl
Камера: шаг, скачок шага, поворот за кадр. Хранитель: поворот сустава за кадр, стопы от земли, пока стоит у дороги."""
import sys, json, numpy as np
F = [json.loads(l) for l in open(sys.argv[1])]; fps = round(1 / F[0]['d']) if F[0].get('d', 1) < 1 else F[0]['d']
M = lambda c: np.array(c[3:12]).reshape(3, 3)
def turn(a, b): return float(np.arccos(np.clip((np.trace(a.T @ b) - 1) / 2, -1, 1)))
A = [f['arrive'] for f in F]; T = np.array([a['film'] for a in A]); on = [i for i, t in enumerate(T) if t >= 0]
P = np.array([f['c'][:3] for f in F]); R = [M(f['c']) for f in F]; S = np.array([a['sled'][:3] for a in A])
step = np.linalg.norm(np.diff(P, axis=0), axis=1); jerk = np.linalg.norm(np.diff(P, 2, axis=0), axis=1); yaw = np.array([turn(R[i], R[i + 1]) for i in range(len(R) - 1)])
a, b = (max(0, on[0] - 3), min(on[-1] + 15, len(F) - 3)) if on else (0, len(F) - 3)
print(f'{sys.argv[1]}: {fps} к/с, сцена {T.max():.2f} с, кадры {a}..{b}')
print(f'камера: шаг до {step[a:b].max():.1f} studs, скачок шага до {jerk[a:b].max():.2f} (кадр {a + int(jerk[a:b].argmax()) + 1}), поворот до {np.degrees(yaw[a:b].max()):.1f} град за кадр (кадр {a + int(yaw[a:b].argmax()) + 1})')
if on: print(f'стыки: начало скачок {jerk[max(0, on[0] - 2):on[0] + 2].max():.2f}, конец {jerk[on[-1] - 2:on[-1] + 3].max():.2f}; сани за сцену {np.linalg.norm(S[on[-1]] - S[on[0]]):.0f} studs')
best = []; feet = []
for i in range(a + 4, b):
    p, q = A[i - 1].get('bones'), A[i].get('bones')
    if not p or not q: continue
    for n, (c, up) in q.items():
        if up and up in p and n in p: best.append((turn(M(p[up][0]).T @ M(p[n][0]), M(q[up][0]).T @ M(c)), n, i))
    if T[i] >= 0: feet += [(v[1], n, i, round(T[i], 2)) for n, v in A[i].get('feet', {}).items() if n.startswith('Leg')]
best.sort(reverse=True); print('суставы, рад за кадр:', ', '.join(f'{v:.2f} {n} к{i}' for v, n, i in best[:8]), f'| у дороги, до 2,4 с: {max([v for v, _, i in best if 0 <= T[i] < 2.4] or [0]):.2f} | больше 0,35:', sum(v > .35 for v, _, _ in best))
if feet: feet.sort(); print('стопы у дороги: ниже всего', feet[:3], 'выше', [f for f in feet if f[3] < 2.9][-3:])

# Место хранителя в кадре: сколько высоты занимает и где низ, доли кадра сверху вниз. python3 arrivenum.py запись frame
if len(sys.argv) > 2:
    for i in range(on[0], on[-1] + 1, 5):
        fov = F[i]['v']; W = np.array([v[0][:3] for v in A[i]['bones'].values()]) - P[i]; q = W @ R[i]; k = np.tan(np.radians(fov / 2))
        Y = .5 + q[:, 1] / q[:, 2] / k / 2; X = .5 - q[:, 0] / q[:, 2] / k / 2 * 9 / 16
        print(f'к{i + 1} t {T[i]:.2f} угол {fov:.0f}: верх {Y.min():.2f} низ {Y.max():.2f} высота {Y.max() - Y.min():.2f} слева {X.min():.2f} справа {X.max():.2f}')
