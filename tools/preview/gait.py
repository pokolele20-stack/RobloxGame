"""Живой шаг для look.stride: подбирает опору, толчок и вынос ноги к настоящему пути таза зверя.
   bash tools/preview/gaitdump.sh <вид>; python3 tools/preview/gait.py <вид> <походка> <B|F> [назад=0.45] [секунд=60] [доля опоры]
   Печатает строку для файла вида и рисует out/gait_<вид>_<походка>_<нога>.png: каждый кадр при 60 к/с. Оси: x вперёд, y вверх, мерки модели."""
import json, sys, random, time, numpy as np
from math import pi, atan2
from multiprocessing import Pool
N = 120
def ease(u): u = np.clip(u, 0, 1); return u * u * (3 - 2 * u)
def herm1(a, sa, b, sb, v): return a * (2 * v**3 - 3 * v * v + 1) + sa * (v**3 - 2 * v * v + v) + b * (3 * v * v - 2 * v**3) + sb * (v**3 - v * v)
def keys(T, V, u): # как Kit.keys: наклон по соседям, крайние отрезки не нужны
    i = np.clip(np.searchsorted(T, u, 'right') - 1, 1, len(T) - 3); lo = (T[i + 1] - T[i])[:, None]; v = ((u - T[i]) / (T[i + 1] - T[i]))[:, None]
    s = np.zeros_like(V); s[1:-1] = (V[2:] - V[:-2]) / (T[2:] - T[:-2])[:, None]
    return herm1(V[i], s[i] * lo, V[i + 1], s[i + 1] * lo, v)
class Leg:
    def __init__(z, kind, gait, leg):
        d = json.load(open('out/gait_%s.json' % kind)); g = [q for q in d['gaits'] if q['name'] == gait][-1]; name = [n for n in g['names'] if n[3] == leg][0]; i = g['names'].index(name); z.g = g; z.name = name
        q = d['legs'][name]; z.l1 = np.hypot(*q['v1']); z.l2 = np.hypot(*q['v2']); z.full = z.l1 + z.l2; z.ay = q['a'][0]; z.tip = q['tip']; z.side = -1 if q['front'] else 1; z.az = q['a'][1]
        z.long = g['long']; z.v = g['v']; z.D = g['duty']; z.L = z.full + z.tip; z.three = q['a'][0] > .5
        r = np.array(g['rows']); p = (r[:, 0] - g['off'][name]) % 1; o = np.argsort(p); p = p[o]; h = np.stack([-r[o, 2 + 2 * i], r[o, 1 + 2 * i]], 1)
        f = 2 * pi * p[:, None] * np.arange(1, 7); M = np.concatenate([np.ones((len(p), 1)), np.cos(f), np.sin(f)], 1); z.fit = np.linalg.lstsq(M, h, rcond=None)[0]
        rest = np.array([-q['v1'][1], q['v1'][0]]); z.calm = atan2(rest[1], rest[0])
    def hip(z, p): f = 2 * pi * np.asarray(p)[:, None] * np.arange(1, 7); return np.concatenate([np.ones((len(f), 1)), np.cos(f), np.sin(f)], 1) @ z.fit
    def ankle(z, toe, r): c, s = np.cos(r), np.sin(r); return toe + np.stack([-c * z.tip + s * z.ay, s * z.tip + c * z.ay], 1)
    def stance(z, c, q):
        trav = z.v * z.long * z.D; toe = np.stack([c['off'] + trav * (.5 - q), 0 * q], 1); h = z.hip(q * z.D)
        flat = c['roll0'] * (1 - ease(q / c['flat'])); d = lambda r: np.linalg.norm(z.ankle(toe, r) - h, axis=1) / z.full
        qs = np.array([c['from']]); es = np.linalg.norm(z.ankle(np.stack([c['off'] + trav * (.5 - qs), 0 * qs], 1), c['roll0'] * (1 - ease(qs / c['flat']))) - z.hip(qs * z.D)) / z.full
        w = (q - c['from']) / (1 - c['from']); want = np.where(q < c['from'], .985, herm1(es, c['sl'], c['ext'], 0, np.clip(w, 0, 1)))
        line = h - toe; a0 = flat.copy(); a1 = np.maximum(flat, pi - atan2(z.ay, z.tip) - np.arctan2(line[:, 1], line[:, 0])); need = d(flat) > want
        for _ in range(10): m = (a0 + a1) / 2; far = d(m) > want; a0 = np.where(far, m, a0); a1 = np.where(far, a1, m)
        r = np.where(need, a1, flat); return toe, r, h
    def cyc(z, c, n=N):
        p = np.arange(n) / n; D = z.D; on = p < D; e = .01; qs = np.array([0, e, 1 - e, 1.])
        t, r, h = z.stance(c, qs); K = np.concatenate([r[:, None], z.ankle(t, r) - h], 1); A0 = z.ankle(t, r)[0]; k = (1 - D) / D / e
        V0, V1 = (K[1] - K[0]) * k, (K[3] - K[2]) * k; T = np.array([q[0] for q in c['swing']]); S = np.array([q[1] for q in c['swing']])
        T = np.concatenate([[-.1, 0], T, [1, 1.1]]); S = np.concatenate([[S[0] - V1 * (T[2] + .1), K[3]], S, [K[0], S[-1] + V0 * (1.1 - T[-3])]]); z.T, z.S = T, S
        toe, rr, hh = z.stance(c, p[on] / D); an = z.ankle(toe, rr)
        u = (p[~on] - D) / (1 - D); q = keys(T, S, u); h2 = z.hip(p[~on]); nr = ease((u - .6) / .4)[:, None]; r2 = q[:, 0] + (c['roll0'] - q[:, 0]) * nr[:, 0]; a2 = (h2 + q[:, 1:]) * (1 - nr) + A0 * nr
        cs, sn = np.cos(r2), np.sin(r2); toe2 = a2 + np.stack([cs * z.tip - sn * z.ay, -sn * z.tip - cs * z.ay], 1)
        return p, on, np.concatenate([hh, h2]), np.concatenate([an, a2]), np.concatenate([rr, r2]), np.concatenate([toe, toe2])
    def ik(z, h, a):
        d = a - h; L = np.linalg.norm(d, axis=1); f = np.clip(L, abs(z.l1 - z.l2) + .12 * z.l1, z.full * .999); b = np.arctan2(d[:, 1], d[:, 0]); g = z.side * np.arccos(np.clip((z.l1**2 + f * f - z.l2**2) / (2 * z.l1 * f), -1, 1)) + b
        k = h + z.l1 * np.stack([np.cos(g), np.sin(g)], 1); return k, h + d / L[:, None] * f[:, None], g, L / z.full
    def rates(z, c):
        p, on, h, a, r, toe = z.cyc(c); k, a2, th, e = z.ik(h, a); sh = np.arctan2(*(a2 - k).T[::-1]); J = [th, sh - th] + ([-r - sh] if z.three else [])
        w = lambda x: np.abs((np.roll(x, -1) - x + pi) % (2 * pi) - pi) * N / z.long / 60; R = np.degrees(np.array([w(j) for j in J])); m = max(1, round(N / z.long / 60))
        R = np.array([np.convolve(np.concatenate([j, j[:m]]), np.ones(m) / m, 'valid')[:N] for j in R]); return p, on, h, a, r, toe, th, e, R
    def cost(z, c, back):
        try: p, on, h, a, r, toe, th, e, R = z.rates(c)
        except Exception: return 1e9
        end = np.where(on)[0][-1]; hind = z.side > 0; sw = ~on; fast = z.v * z.long * z.D / z.L; L = z.L
        up = np.sin(th) # бедро: 0 горизонтально
        f = max(R.max(), 12) + .4 * R.max(1).mean() + .3 * np.sqrt((R**2).mean()) + 12 * np.abs(np.diff(R, axis=1)).mean()
        f += 250 * max(0, back - (h[end, 0] - toe[end, 0]) / L) + 200 * max(0, (.92 if fast > .45 else .86) - e[end]) + 400 * max(0, e.max() - .985)
        f += 120 / z.full * max(0, .22 * z.full - (h[:, 1] - a[:, 1]).min()) + 400 / L * max(0, .012 * L - toe[sw][2:-2, 1].min() if sw.sum() > 6 else 0) + 120 * max(0, .5 - e.min())
        f += 150 * max(0, np.where(z.side > 0, up, up).max() - .1) + 60 * max(0, e[sw][len(e[sw]) // 3: 3 * len(e[sw]) // 4].min() - .78)
        f += 60 * max(0, .74 - e[0]) + 200 * max(0, r.max() - 2.3) + 200 * max(0, -r.min() - .5) + 120 / L * max(0, (toe[sw][:, 1].max() - .42 * L)) + 40 * abs(min(0, toe[0, 0] - h[0, 0] - .05 * L)) / L
        return f
def start(z, back):
    c = dict(off=-.2 * z.L + z.hip(np.array([z.D / 2]))[0, 0], roll0=.1, flat=.4, ext=.94, sl=.2, **{'from': .3}); return z.seed(c)
def seed(z, c):
    c['swing'] = [[.18, [1.2, -.55 * z.full, .0]], [.42, [1.2, -.55 * z.full, 0]], [.66, [.7, -.65 * z.full, 0]], [.85, [.2, -.75 * z.full, 0]]]; H = z.cyc(c); p, on, h, a, r, toe = H; A1 = (a - h)[np.where(on)[0][-1]]; A0 = (a - h)[0]
    for q in c['swing']: u = ease(q[0]); q[1] = [q[1][0], float(A1[0] + (A0[0] - A1[0]) * u), q[1][1]]
    return c
Leg.seed = seed
def mut(c, k, L):
    c = json.loads(json.dumps(c)); g = lambda x, s, a, b: min(b, max(a, x + random.gauss(0, s * k)))
    for _ in range(random.randint(1, 4)):
        w = random.choice(['off', 'off', 'roll0', 'flat', 'ext', 'sl', 'from'] + ['sw'] * 7)
        if w == 'sw':
            j = random.randrange(4); q = c['swing'][j]; i = random.randrange(4)
            if i == 3: q[0] = g(q[0], .03, (c['swing'][j - 1][0] if j else 0) + .09, (c['swing'][j + 1][0] if j < 3 else 1) - .09)
            else: q[1][i] = g(q[1][i], .12 if i == 0 else .035 * L, -99, 99)
        else:
            s, lo, hi = {'off': (.03 * L, -99, 99), 'roll0': (.05, .02, .45), 'flat': (.05, .25, .6), 'ext': (.02, .8, .975), 'sl': (.15, -.6, 1.5), 'from': (.05, .15, .65)}[w]; c[w] = g(c[w], s, lo, hi)
    return c
def job(a):
    kind, gait, leg, back, sec, duty, s = a; random.seed(s); z = Leg(kind, gait, leg); z.D = duty or z.D; c = start(z, back); f = z.cost(c, back); t = time.time(); n = 0
    while time.time() - t < sec:
        x = (time.time() - t) / sec; m = mut(c, max(.1, 1 - x), z.L); g = z.cost(m, back); n += 1
        if g < f or random.random() < np.exp(-(g - f) / (1.5 * (1 - x) + 1e-3)) * (x < .5): c, f = m, g
    return f, c, n
def draw(z, c, path):
    from PIL import Image, ImageDraw
    n = max(8, round(z.long * 60)); p, on, h, a, r, toe = z.cyc(c, n); k, a2, th, e = z.ik(h, a); S = 110 / (h[:, 1].max()); W = int(S * z.L * 1.5); C = min(16, 2400 // W); im = Image.new('RGB', (W * C, 150 * ((n - 1) // C + 1)), 'white'); d = ImageDraw.Draw(im)
    for i in range(n):
        ox, oy = (i % C) * W + W // 2 - S * h[i, 0], (i // C) * 150 + 140; P = lambda q: (ox + q[0] * S, oy - q[1] * S); cx = (i % C) * W
        d.line([cx + 4, oy, cx + W - 4, oy], fill='#aaa'); d.line([P(h[i]), P(k[i])], fill='blue', width=4); d.line([P(k[i]), P(a2[i])], fill='#39c', width=4); d.line([P(a[i]), P(toe[i])], fill='red', width=4); d.text((cx + 3, (i // C) * 150 + 2), '%d e%.2f%s' % (i, e[i], ' *' if on[i] else ''), fill='black')
    im.save(path)
if __name__ == '__main__':
    kind, gait, leg = sys.argv[1:4]; back = float(sys.argv[4]) if len(sys.argv) > 4 else .45; sec = float(sys.argv[5]) if len(sys.argv) > 5 else 60; duty = float(sys.argv[6]) if len(sys.argv) > 6 else None
    with Pool(3) as q: best = sorted(q.map(job, [(kind, gait, leg, back, sec, duty, s) for s in (1, 2, 3)]), key=lambda x: x[0])
    f, c, n = best[0]; z = Leg(kind, gait, leg); z.D = duty or z.D; p, on, h, a, r, toe, th, e, R = z.rates(c); end = np.where(on)[0][-1]; z.cyc(c)
    print('# цена', [round(b[0], 1) for b in best], 'проб', n, 'сустав/кадр', R.max(1).round(0), 'на отрыве: длина %.2f, стопа позади %.2f; касание: длина %.2f, стопа впереди %.2f; пятка ниже таза %.2f' % (e[end], (h[end, 0] - toe[end, 0]) / z.L, e[0], (toe[0, 0] - h[0, 0]) / z.L, (h[:, 1] - a[:, 1]).min() / z.full))
    print('%s = { roll0 = %.3g, flat = %.3g, from = %.3g, sl = %.3g, ext = %.3g, swing = { %s } }, -- duty %.3g, o.%s.Z = %.3g' % (leg, c['roll0'], c['flat'], c['from'], c['sl'], c['ext'], ', '.join('{ %.3g, V3(%.3g, %.3g, %.3g) }' % (t, s[0], s[2], -s[1]) for t, s in zip(z.T, z.S)), z.D, leg, -z.az + z.tip - c['off']))
    json.dump(c, open('out/gait_%s_%s_%s.json' % (kind, gait, leg), 'w')); draw(z, c, 'out/gait_%s_%s_%s.png' % (kind, gait, leg))
