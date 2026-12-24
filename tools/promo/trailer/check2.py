"""Замеры ролика: python3 tools/promo/trailer/check2.py <папка кадров> [видео]. Йети вбок, камера внутри тел и под землёй, пустой горизонт, скольжение лап, вспышки, длина и громкость."""
import json, pathlib, re, subprocess, sys
import numpy as np
ROOT = pathlib.Path(__file__).resolve().parents[3]; O = ROOT / 'out/trailer'; LOG = {int(k): v for k, v in enumerate(json.loads((O / f'{sys.argv[1]}.json').read_text())) if v} if (O / f'{sys.argv[1]}.json').read_text().startswith('[') else {int(k): v for k, v in json.loads((O / f'{sys.argv[1]}.json').read_text()).items()}
plan = json.loads(subprocess.run(['node', '--input-type=module', '-e', 'const m=await import(process.argv[1]);console.log(JSON.stringify(m.SHOTS.map(s=>({id:s.id,clip:s.clip,a:s.a,b:s.b,t:s.t,sec:s.sec}))))', str(ROOT / 'tools/promo/trailer/shots.mjs')], capture_output=True, text=True, check=True).stdout)
def tape(n): L = [json.loads(x) for x in open(O / f'{n}.jsonl')]; F = [f for f in L if 'cut' not in f]; t0 = F[0].get('t') or 0; [f.__setitem__('t', f['t'] - t0 if 't' in f else i / 30) for i, f in enumerate(F)]; return F
T = {n: tape(n) for n in {s['clip'] for s in plan}}; bad = 0
print('план       сек   йети вбок за кадр  за план | вблизи макс | камера над дорогой | пустой горизонт макс')
for s in plan:
    R = [LOG[n] for n in range(s['a'], s['b']) if n in LOG]; step = min(np.diff(sorted(n for n in LOG)) if len(LOG) > 1 else [1]); g = [r['gx'] for r in R] if R and R[0]['up'] is not None else []
    d = max(map(abs, np.diff(g))) / step if len(g) > 1 else 0; near = max((r['near'] for r in R), default=0); up = min((r['up'] for r in R if r['up'] is not None), default=9); gap = max((r.get('gap') or 0 for r in R), default=0)
    flag = ' <-- йети' if d > .9 else ''; flag += ' <-- близко' if near > .3 else ''; flag += ' <-- земля' if up < .4 else ''; flag += ' <-- пусто' if gap > .5 else ''; bad += bool(flag)
    print(f"{s['id']:9} {s['sec']:5.2f} {d:12.2f} {abs(g[-1] - g[0]) if g else 0:12.2f}   | {near:6.2f} | {up:6.1f} | {gap:5.2f}{flag}")
step = [r['step'] for r in LOG.values() if 'step' in r]
if step: print(f'копии одного предмета за выдержку расходятся не больше чем на {max(step):.2f} точки в 1080p')
# Лапа на земле: берётся подошва (низ кожи на последней кости ноги). В каждом касании ищется самый медленный миг: на нём лапа стоит.
def feet(clip, skin, names, t):
    F = [f for f in T[clip] if t[0] <= f['t'] <= t[1]]; ids = {a[0]: a[3] for f in T[clip] for a in f['ad'] if a[1][2:] == skin and a[1][0] == 's'}; D = json.loads((ROOT / f'out/models/{skin}.skin.json').read_text()); bones = list(D['bones']); g = D['meshes']['Skin']; p = np.array(g['p']).reshape(-1, 3); B, Wt = np.array(g['b']).reshape(-1, 4), np.array(g['w'], float).reshape(-1, 4); out = []
    for id, k in ids.items():
        for n in names:
            own = p[((B == bones.index(n)) * Wt).sum(1) > .6 * Wt.sum(1)]
            if not len(own): continue
            sole = own[own[:, 1] < own[:, 1].min() + .12 * np.ptp(own[:, 1])].mean(0) - np.array(D['bones'][n]); C = [(f['t'], next((m[1].get(n) for m in f['mv'] if m[0] == id and isinstance(m[1], dict)), None)) for f in F]; C = [(a, np.array(c[:3]) + np.array(c[3:]).reshape(3, 3) @ sole * k) for a, c in C if c]
            if len(C) < 20 or abs(C[0][1][1]) > 300: continue
            q = np.array([a for a, _ in C]); X = np.array([x for _, x in C]); v = np.linalg.norm(np.diff(X, axis=0)[:, [0, 2]], axis=1) / np.diff(q); run = np.hypot(*(X[-1] - X[0])[[0, 2]]) / (q[-1] - q[0]); y = X[1:, 1]; m = 12
            if run > 20: out += [v[i:i + m][y[i:i + m] <= np.percentile(y, 40)].min(initial=9e9) / run for i in range(0, len(v) - m, m)]
    out = [o for o in out if o < 1e3]; return np.median(out) if out else None
for clip in ('chase', 'worlds6') if 'chase' in T else sorted(T):
    for skin, names in (('sun_lion', ['LegFL3', 'LegFR3', 'LegBL3', 'LegBR3']), ('storm_wolf', ['LegFL3', 'LegFR3', 'LegBL3', 'LegBR3']), ('yeti_king', ['LegL3', 'LegR3', 'ArmL3', 'ArmR3'])):
        r = feet(clip, skin, names, (0, T[clip][-1]['t']))
        if r is not None: print(f'опорная лапа {clip:8} {skin:11} движется {r:.0%} от хода')
if len(sys.argv) > 2:
    v = O / sys.argv[2]; raw = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(v), '-vf', 'scale=16:9:flags=area', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True, check=True).stdout, 'u1').reshape(-1, 9, 16, 3) / 255.; lin = np.where(raw <= .04, raw / 12.92, ((raw + .055) / 1.055) ** 2.4) @ [.2126, .7152, .0722]
    # Вспышка: пара встречных перепадов яркости от 10% на четверти кадра и больше (правило WCAG 2.3.1), считаются по окну в секунду. Кадр сведён к 16×9 клеткам: мелькание мелких деталей на бегу вспышкой не считается, яркость площади считается.
    ref = lin[0].copy(); way = np.zeros((9, 16)); hits = np.zeros((len(lin), 9, 16), bool)
    for n in range(1, len(lin)):
        d = lin[n] - ref; hi = np.maximum(lin[n], ref); lo = np.minimum(lin[n], ref); go = (np.abs(d) >= .1) & (lo < .8); opp = go & (np.sign(d) != way); hits[n] = opp & (way != 0); way = np.where(go, np.sign(d), way); same = (np.sign(d) == way) | go; ref = np.where(same, lin[n], ref)
    m = lin.mean((1, 2)); ref, w, turns = m[0], 0, []
    for n in range(1, len(m)):
        d = m[n] - ref; go = abs(d) >= .1 and min(m[n], ref) < .8; turns += [n] if go and np.sign(d) != w else []; w = np.sign(d) if go else w; ref = m[n] if go or np.sign(d) == w else ref
    print(f'вспышки всего кадра: не больше {max(sum(i <= t < i + 30 for t in turns) for i in range(len(m))) / 2:.1f} в секунду (предел 3)')
    part = [np.mean(hits[i:i + 30].sum(0) >= 7) for i in range(max(1, len(lin) - 29))]; print(f'клеток 16×9, где яркость меняется туда и обратно чаще трёх раз в секунду (мелькают предметы на бегу): до {max(part):.0%} на {np.argmax(part) / 30:.1f} с')
    log = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', str(v), '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; print(re.search(r'Duration: [\d:.]+', log)[0], re.search(r'Video: .*', log)[0][:110], '|', re.search(r'Audio: .*', log)[0][:60]); print('LUFS', re.findall(r'I:\s+(-?[\d.]+)', log)[-1], 'пик', re.findall(r'Peak:\s+(-?[\d.]+)', log)[-1])
print('помечено планов:', bad)
