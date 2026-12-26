"""Свой трек для двух эдитов: python3 tools/promo/edits/phonk.py <dance|chase> <итог.wav>. Темп и вход из song.mjs, всё синтезировано (кирпичи tools/sound/dsp.py).
Доля b от входа стоит на DROP + b * B. Склейки образца ложатся на 2.75, 6, 8 каждой восьмидольной фразы, на них же стоят удары баса и колокольчика."""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'sound'))
from dsp import *
import soundfile as sf
import song
BPM = round(60 / song.BEAT, 1); DROP, B = round(song.DROP, 2), 60 / BPM   # сетка в tools/promo/trailer/song.mjs
# riff: [доля, ступень в полутонах, сила, длина]; low: [доля, ступень баса, длина]. Мелодии свои, фригийский лад.
GRID = {'dance': .5, 'chase': .66}
TRACKS = {
    'dance': dict(root=29, top=65, stop=song.STOP, end=song.SEC, words=[0, .5, 1, 2, 2.5, 3, 3.8, 5, 5.5, 6.25],
        riff=[(0, 0, 1, .5), (.5, 0, .6, .2), (.75, 1, .8, .5), (1.5, -2, .7, .4), (2, 0, .75, .5), (2.75, 7, 1, .7), (3.5, 5, .7, .3), (3.75, 3, .7, .3), (4.25, 1, .8, .5), (5, -2, .7, .3), (5.25, 1, .7, .5), (6, 8, 1, .5), (6.5, 7, .7, .3), (6.75, 3, .8, .5), (7.5, 1, .7, .4)],
        low=[(0, 0, 1.3), (1.5, 0, .5), (2.75, 0, 1.1), (4, 1, 1.2), (5.25, 1, .6), (6, -2, 1.0), (7.25, -2, .7)]),
    'chase': dict(root=31, top=67, stop=song.STOP, end=song.SEC, words=[0, .5, 1.25, 2, 2.75, 3.75, 4.5, 5.5],
        riff=[(0, 12, 1, .25), (.25, 0, .6, .25), (.75, 0, .7, .25), (1, 3, .8, .4), (1.5, 1, .8, .25), (1.75, 0, .6, .5), (2.75, 8, 1, .5), (3.25, 7, .7, .25), (3.5, 3, .7, .4), (4, 12, .9, .25), (4.25, 0, .6, .25), (4.75, 0, .7, .25), (5, 5, .8, .5), (5.5, 3, .7, .25), (6, 10, 1, .4), (6.5, 8, .8, .25), (6.75, 7, .7, .25), (7, 1, .8, .5), (7.5, 0, .7, .4)],
        low=[(0, 0, .7), (.75, 0, .6), (1.75, 0, .8), (2.75, 1, 1.1), (4, 0, .7), (4.75, 0, .6), (6, -4, .9), (7, -2, .9)]) }

def bell(n, d, g=1):
    """Колокольчик: два квадрата в квинту с металлическим щелчком, перегружен."""
    f = midi(n); L = d * B + .16; t = T(L)
    x = .62 * osc(f, L, 'sq') + .5 * osc(f * 1.4826, L, 'sq', .3) + .16 * osc(f * 2.02, L, 'sq', .1); x = bp(x, f * .75, 6200, 1) * np.minimum(t / .0015, 1) * (.62 * np.exp(-t * 26) + .38 * np.exp(-t * 6.5)) * np.clip((L - t) / .02, 0, 1)
    c = hp(noise(.012), 2500) * np.exp(-T(.012) * 420) * .35; x[:len(c)] += c; return drive(x * 1.9, 2.0) * g
def bass(n, d, prev=None):
    """808: падение высоты в начале, долгая тень, перегруз даёт слышимый на телефоне верх."""
    L = d * B; t = T(L); f = midi(n) * (1 + 2.6 * np.exp(-t * 46)); 
    if prev is not None and prev != n: f = f * 2 ** ((prev - n) / 12 * np.exp(-t * 30))
    x = osc(f) * np.minimum(t / .002, 1) * np.exp(-t * .9) * np.clip((L - t) / .03, 0, 1); y = drive(x + .12 * osc(f * 2), 4.6); return .66 * lp(y, 1500, 1) + .52 * drive(osc(f * 2) * np.minimum(t / .003, 1) * np.exp(-t * .6) * np.clip((L - t) / .02, 0, 1), 1.6) + .12 * bp(drive(x, 11), 190, 1500, 1)
def kick():
    t = T(.2); x = osc(48 + 170 * np.exp(-t * 42)) * np.exp(-t * 15); c = hp(noise(.006), 1800); x[:len(c)] += .5 * c * np.exp(-T(.006) * 500); return drive(x, 3)
def clap():
    t = T(.3); x = np.zeros_like(t)
    for a in (0, .009, .019): i = int(a * SR); x[i:] += np.exp(-(t[:len(t) - i]) * (150 if a < .019 else 17))
    x *= noise(.3); y = bp(x, 750, 7800, 1) + .5 * bp(x, 1100, 2100, 2); y += .5 * osc(196, .3) * np.exp(-t * 48); return drive(y * 1.7, 2.4)
def hat(d=.05, g=1): t = T(d); g = g * .5; s = sum(osc(f, d, 'sq') for f in (3170, 4210, 5383, 6120, 7433)) / 5; return lp(hp(.6 * s + .7 * noise(d), 5200, 2), 7600, 3) * np.exp(-t * 4.2 / d) * g
def scream(n, d):
    """Свистящая вторая линия вверху: пила с вибрато через резонанс."""
    L = d * B; t = T(L); f = midi(n) * (1 + .006 * np.sin(2 * np.pi * 5.6 * t)); x = osc(f, kind='saw') + osc(f * 1.007, kind='saw', ph=.4); return drive(bp(x, 500, 3200, 1) * np.minimum(t / .01, 1) * np.clip((L - t) / .05, 0, 1), 2)

def vox(f0=150, up=.8, d=.24, g=1.):
    """Голосовая атака без слов и без чьего-либо тембра: хриплый выкрик «ха» из пилы и шума через три форманты."""
    t = T(d); f = f0 * (1 + up * np.exp(-t * 14)) * (1 + .02 * np.sin(2 * np.pi * 31 * t)); src = .8 * osc(f, kind='saw') + .55 * osc(f * 1.505, kind='saw', ph=.3) + 1.0 * noise(d); y = np.zeros_like(t)
    for a, b, k in ((620, 1050, 1), (1150, 1900, 1.5), (2300, 3500, 1.3)): y += k * bp(src, a, b, 1)
    return drive(y * np.minimum(t / .006, 1) * np.exp(-t * 11) * np.clip((d - t) / .03, 0, 1) * .8, 3) * g
def rim(f=1750): t = T(.06); return drive((osc(f, .06) + .7 * osc(f * 1.47, .06)) * np.exp(-t * 95) + bp(noise(.06), 1400, 4200, 1) * np.exp(-t * 70), 2)
def shaker(d=.07): t = T(d); return bp(noise(d), 1500, 4300, 2) * np.minimum(t / .012, 1) * np.exp(-t * 42)
def level(st, win=.012, k=.72, lo=-24):
    """Плотность: быстрый компрессор по громкости обоих каналов, k доля выравнивания."""
    from scipy.ndimage import uniform_filter1d
    e = np.sqrt(uniform_filter1d((st ** 2).mean(0), int(win * SR)) + 1e-12); m = np.sqrt((st ** 2).mean()); u = 20 * np.log10(e / m + 1e-9); g = -k * np.clip(u, lo, 12); g[u < -40] = 0; return st * 10 ** (uniform_filter1d(g, int(win * .6 * SR)) / 20)

def LV(st, a, b): st = st.copy(); w = st[:, a:b]; st[:, a:b] = level(w, k=.06); return st
def build(name):
    S = TRACKS[name]; end = S['end']; n = int(end * SR); L = lambda: np.zeros(n); R0 = np.random.default_rng(3)
    def put(y, x, t, g=1.):
        i = int(round(t * SR)); j = max(0, -i); i = max(i, 0); k = min(len(x) - j, n - i)
        if k > 0: y[i:i + k] += g * x[j:j + k]
    at = lambda b: DROP + b * B
    drums, low, tune, high, pre, clp = L(), L(), L(), L(), L(), L(); stop = S['stop']; kicks = []
    # завязка: гул на той же ноте, глухой удар и рык на каждое слово, далёкий колокольчик, вдох перед входом
    f0 = midi(S['root']); t = T(DROP - .13); hum = osc(f0 + .35 * np.sin(2 * np.pi * .7 * t)) * (.8 - .1 * t / DROP) + .22 * lp(osc(f0 * 1.005, len(t) / SR, 'saw'), 150)[:len(t)]
    put(pre, lp(hum, 210) * np.minimum(t / .02, 1) * np.clip((DROP - .13 - t) / .05, 0, 1), 0, .54)
    put(pre, lp(noise(DROP), 420) * .11, 0)
    for i, b in enumerate(S['words']):
        tt = T(.42); th = drive(osc(38 + 95 * np.exp(-tt * 30)) * np.exp(-tt * 9), 2.6); gr = sweep(osc((52 + 5 * (i % 3)) * (1 + .25 * np.sin(2 * np.pi * 27 * tt) * np.exp(-tt * 3)), kind='saw'), 520 * np.exp(-tt * 3.4) + 130, 3) * np.exp(-tt * 6); put(pre, th * .62 + gr * .5, b * B, .95 - .012 * i)
        put(pre, hp(noise(.16), 900) * np.exp(-T(.16) * 26), b * B, .16); put(pre, bp(noise(.4), 1400, 4200, 1) * np.exp(-tt[:int(.4 * SR)] * 9), b * B, .09)
    grid = L(); fill = DROP - .13
    for i in range(16):
        b = i / 2; q = b * B
        if q < fill - .1: put(grid, shaker(), q, (.9, .5)[i % 2]); put(grid, shaker(.05), q + .25 * B, .32)
    for b in ((.75, 1.5, 2.75, 3.5, 4.75, 5.5, 6.75) if name == 'dance' else (.25, 1.5, 2.25, 3.25, 4.25, 5.25, 6.5)): put(grid, rim(1750 if name == 'dance' else 2050), b * B, .75)
    for i, b in enumerate(S['words']): put(grid, vox(138 + 9 * (i % 4) if name == 'dance' else 168 - 8 * (i % 3), .8, .24), b * B, 1.0)
    for i in range(12): q = fill - 1.5 * B + i * B / 8; put(grid, clap()[:int(.09 * SR)] * np.exp(-T(.09) * 24), q, .18 + .05 * i)
    for b in (0, 3, 6): put(grid, bp(noise(.9), 1200, 3600, 1) * np.exp(-T(.9) * 5), b * B, .5)
    far = L()
    for b, s, g, d in S['riff'][:9]: put(far, bell(S['top'] + s - 12, d, g), DROP - 8 * B + b * B + 4 * B - .0, .8)
    for b, s, g, d in S['riff'][:7]: put(far, bell(S['top'] + s - 12, d, g), b * B, .45)
    far = hall(lp(far, 640, 3), .75, 2.2, 1600)[:, :n]; far[:, int((DROP - .1) * SR):] = 0
    rise = noise(.95); k = np.linspace(0, 1, len(rise)); suck = sweep(rise, 300 + 5200 * k ** 2.4, 3) * k ** 2.6; put(pre, suck, DROP - .13 - .95, .34)
    # вход и дальше восьмидольные фразы
    pat_k = [0, 1.5, 2.75, 4, 5.25, 6, 7.25] if name == 'dance' else [0, .75, 1.75, 2.75, 4, 4.75, 6, 7]
    for p in range(5):
        for b in pat_k:
            if p * 8 + b < stop: kicks.append(at(p * 8 + b)); put(drums, kick(), at(p * 8 + b), 1.0)
        for b in (1, 3, 5, 7):
            if p * 8 + b < stop: put(clp, clap(), at(p * 8 + b), .8)
        if p % 2 and p * 8 + 7.75 < stop: put(clp, clap(), at(p * 8 + 7.75), .5); put(clp, clap(), at(p * 8 + 7.5), .35)
        for i in range(32):
            b = p * 8 + i / 4
            if b >= stop: break
            put(high, hat(.05, (.9, .4, .65, .45)[i % 4]), at(b), .5)
            if i % 4 == 2: put(high, hat(.17), at(b), .52)
            if i in (10, 11, 22, 30, 31):
                for q in range(1, 3): put(high, hat(.035, .5), at(b + q / 12), .5)
        prev = None
        for b, s, d in S['low']:
            m = S['root'] + s; lift = -2 if p == 2 and b >= 4 and name == 'dance' else 0
            j = [q[0] for q in S['low']].index(b); d = (S['low'][j + 1][0] if j + 1 < len(S['low']) else 8) - b  # без дыр до следующей ноты
            if p * 8 + b < stop: put(low, bass(m + lift, min(d, stop - p * 8 - b), prev), at(p * 8 + b)); prev = m + lift
        for i, (b, s, g, d) in enumerate(S['riff']):
            if p * 8 + b >= stop: break
            up = 12 if p in (1, 3) and b >= 6 else 0; m = S['top'] + s + up
            put(tune, bell(m, d, g), at(p * 8 + b), .8)
            if p >= 2: put(tune, bell(m + 12, d * .7, g), at(p * 8 + b), .22)
        hit = {round(b * 4) for b, *_ in S['riff']}
        for i in range(32):
            if i not in hit and p * 8 + i / 4 < stop: c = max((q for q in S['riff'] if q[0] * 4 <= i), key=lambda q: q[0]); put(tune, bell(S['top'] + (c[1] if i % 2 else 0) - 12, .22, 1), at(p * 8 + i / 4), .24 if i % 2 else .32)
        if p in (1, 3):
            for b, s, d in ((0, 0, 2.6), (2.75, 1, 3), (6, -2, 2)):
                if p * 8 + b < stop: put(tune, scream(S['top'] + s + 12, min(d, stop - p * 8 - b)), at(p * 8 + b), .15)
    # толчок входа
    t = T(1.4); put(drums, drive(osc(30 + 90 * np.exp(-t * 9)) * np.exp(-t * 3.2), 3), DROP, .55); cr = hp(noise(1.6), 3200) * np.exp(-T(1.6) * 2.6); put(high, cr, DROP, .4); put(high, cr, at(16), .3); put(high, cr * .7, at(8), .3); put(high, cr * .7, at(24), .3)
    # бас и мелодия приседают под каждым ударом
    duck = np.ones(n)
    for q in kicks: i = int(q * SR); w = T(.19); k = min(len(w), n - i); duck[i:i + k] = np.minimum(duck[i:i + k], .1 + .9 * np.clip(w[:k] / .13, 0, 1) ** 1.2)
    body = drive(1.05 * drums + .92 * low * duck, 1.6); mid = tune * (.45 + .55 * duck) + clp
    wet = hall(hp(tune * .5 + clp * .3, 300), .5, .9, 4200)[:, :n]; st = np.stack([body + mid, body + mid]) + wet * .42 + np.stack([(high * .95 + np.roll(high, 260) * .1) * .62, (high * .8 + np.roll(high, 420) * .3) * .62])
    # обрыв: лента встаёт за 0.16 с, дальше тишина для шутки, последний удар под название
    i = int(at(stop) * SR); w = int(.16 * SR); src = st[:, i - w:i].copy(); k = np.linspace(0, 1, w); idx = (np.cumsum(1 - k) / np.sum(1 - k) * (w * .55)).astype(int); st[:, i - w:i] = src[:, idx] * (1 - k * .85); st[:, i:] = 0
    tail = L(); q = at(stop) + 1.045; tt = T(end - q); boom = drive(osc(f0 * (1 + 3 * np.exp(-tt * 30))) * np.exp(-tt * 2.6), 5) * np.clip((end - q - tt) / .25, 0, 1); put(tail, boom, q, .85); put(tail, kick(), q, .9); put(tail, clap(), q, .6); put(tail, bell(S['top'], 1.6, 1), q, .6); put(tail, bell(S['top'] + 7, 1.6, 1), q, .3); st += np.stack([tail, tail]) + hall(hp(tail, 250), .5, 1.2, 3500)[:, :n] * .3
    a = int((DROP - .001) * SR); out = np.zeros((2, n)); quiet = np.stack([pre, pre]) + .75 * far + hall(grid, .22, .7, 3600)[:, :n] * GRID[name]; r = np.sqrt((quiet[:, :a] ** 2).mean()); out[:, :a] = drive(quiet[:, :a] * 10 ** (-16.6 / 20) / r, 1.1)
    i0 = int(at(0) * SR); i1 = int(at(stop) * SR); r = np.sqrt((st[:, i0:i1] ** 2).mean()); loud = st * 10 ** (-8.1 / 20) / r; loud = LV(loud, i0, i1); r = np.sqrt((loud[:, i0:i1] ** 2).mean()); loud = np.tanh(loud * 10 ** (-9.1 / 20) / r * 1.25) / 1.12; loud = np.stack([c - .72 * hp(c, 4800, 1) + .2 * bp(c, 62, 118, 1) for c in loud]);  # верх мягче, грудь баса плотнее
    loud[:, i0:i1] = level(loud[:, i0:i1], k=-.95)  # насыщение съело удары: возвращаем им размах до 4,7 дБ, как на образце
    out += loud[:, :n]
    # потолок: мгновенный ограничитель с отпусканием 60 мс
    p = np.abs(out).max(0); from_ = np.maximum(1, p / .81); g = 1 / from_; from scipy.ndimage import minimum_filter1d, uniform_filter1d; g = uniform_filter1d(minimum_filter1d(g, 221), 221); return out * g
def rms(x, a, b): x = x[:, int(a * SR):int(b * SR)]; return 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
if __name__ == '__main__':
    y = build(sys.argv[1]); sf.write(sys.argv[2], y.T.astype(np.float32), SR, subtype='PCM_16'); print(sys.argv[1], 'до входа %.1f дБ, после %.1f дБ, пик %.3f, длина %.2f' % (rms(y, 0, 2.9), rms(y, DROP, DROP + 10), np.abs(y).max(), y.shape[1] / SR))
