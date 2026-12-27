"""Прыжок хранителя вдогонку числами: python3 -I tools/preview/chasenum.py <запись.jsonl>… Запись делает сцена swap_*, время на экране, путь по часам игры."""
import json, sys
import numpy as np
def rot(e):
    (a, b, c), (d, f, g) = np.cos(e), np.sin(e)
    X = np.array([[1, 0, 0], [0, a, -d], [0, d, a]]); Y = np.array([[b, 0, f], [0, 1, 0], [-f, 0, b]]); Z = np.array([[c, -g, 0], [g, c, 0], [0, 0, 1]])
    return X@Y@Z
ang = lambda a, b: float(np.arccos(np.clip((np.trace(a.T@b)-1)/2, -1, 1)))
V = '-v' in sys.argv
def show(path):
    G = []
    for i, l in enumerate(open(path)):
        f = json.loads(l)
        if isinstance(f.get('p'), dict) and f['p'].get('foe'): G.append((i, f['p']['foe'], f['p']['t'], f['d']))
    name = path.split('/')[-1][:-6]
    if not G: return print(name, 'хранителя в записи нет')
    fps = G[0][3]; fr = [g[0] for g in G]; F = [g[1] for g in G]
    R = [{k: rot(v) for k, v in f['turn'].items()} for f in F]
    B = [np.array(f['at'][3:]).reshape(3, 3) for f in F]
    T = np.array([f['T'] for f in F]); g = np.array([f['g'] for f in F])
    out = lambda s, v, i, what='', bad=False: print(f"  {'ПЛОХО' if bad else 'ok':5} {s}: {v:.3f} кадр {fr[i]} (T {T[i]:.2f}) {what}")
    print(f'{name}: кадров {len(F)} по {fps}, рост {F[0]["h"]:.1f}')
    # поза стоит: ни один сустав не ушёл дальше 0,1 рад
    best = (0, 0)
    for i in range(len(F)):
        if not -1 <= T[i] <= 1.9: continue
        j = i
        while j+1 < len(F) and T[j+1] < 1.9 and max([ang(R[i][k], R[j+1][k]) for k in R[i]]+[ang(B[i], B[j+1])]) < .1: j += 1
        best = max(best, ((j-i)/fps, i))
    out('поза стоит, с экрана', best[0], best[1], '', best[0] > .15)
    # пара соседних кадров: шаг сустава
    s = max((ang(R[i-1][k], R[i][k]), i, k) for i in range(1, len(F)) if T[i] > -2 and fr[i]-fr[i-1] == 1 for k in R[i])
    out('шаг сустава, рад', s[0]*fps/30, s[1], s[2], s[0]*fps/30 > .35)
    if V:
        for i in range(1, len(F)):
            a = sorted(((round(ang(R[i-1][k], R[i][k])*fps/30, 2), k) for k in R[i]), reverse=True)[:5]
            if a[0][0] > .35 and T[i] > -2: print('         ', fr[i], f'T {T[i]:.2f}', *(f'{k} {x}' for x, k in a if x > .3))
    s = max((ang(B[i-1], B[i]), i) for i in range(1, len(F)) if fr[i]-fr[i-1] == 1)
    out('поворот тела за кадр', s[0], s[1])
    # падение: ускорение против саней, по кускам полёта
    C = np.array([(np.array(f['tip']['Body'])+f['tip'][ 'Chest' if 'Chest' in f['tip'] else 'Head'])/2 for f in F]) # туловище вместо центра тяжести
    air = (T > .02) & (T < .98)
    if air.sum() > 6:
        # путь по первой дуге: до касания или до раскрытых крыльев. Поза (наклон, кувырок) сюда не входит
        y = np.array([f['y'] for f in F]); arc = air & np.array([bool(f['arc']) for f in F])
        c = np.polyfit(g[arc], y[arc], 2); fall, pull = -2*c[0], F[0]['pull']
        print(f"  {'ПЛОХО' if abs(fall/pull-1) > .1 else 'ok':5} падение {fall:.1f}, у саней {pull:.1f}; туловище в кадре выше всего на T {T[air][C[air, 1].argmax()]:.2f}, полёт {g[air][-1]-g[air][0]:.2f} с игры, {air.sum()/fps:.2f} с экрана")
    d = -C[:, 2]; v = np.diff(d)/np.maximum(np.diff(g), 1e-4); ok = (np.diff(fr) == 1) & (np.diff(g) > .003)
    i = np.where(ok, np.abs(np.append(np.diff(v), 0)), 0)[:-1].argmax(); print(f'        ход вперёд {v[ok].min():.0f}…{v[ok].max():.0f}, самый резкий перепад {np.abs(np.diff(v))[i]:.0f} в кадре {fr[i+1]} (T {T[i+1]:.2f})')
for a in sys.argv[1:]:
    if a != '-v': show(a)
