"""Две мелодии по кругу: лагерь (ре мажор, маримба, свирель, бубенцы) и заезд (ми минор, барабаны, струнные, медь).
Ноты записаны строками «F#5:1» = нота и доли, r это пауза. Эхо считается по кругу, поэтому стыка не слышно."""
from dsp import *
from effects import bell, horn, thump, whoosh
from functools import lru_cache
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def num(s): return NOTE[s[0]] + s.count('#') - s[1:].count('b') + 12 * (int(s[-1]) + 1)
CH = {'D': 'D3 F#3 A3 D4', 'A': 'C#3 E3 A3 C#4', 'Bm': 'B2 F#3 B3 D4', 'G': 'B2 D3 G3 B3', 'Em': 'B2 E3 G3 B3', 'F#m': 'C#3 F#3 A3 C#4', 'C': 'C3 E3 G3 C4', 'B': 'B2 D#3 F#3 B3', 'Am': 'C3 E3 A3 C4'}
ROOT = {'D': 38, 'A': 33, 'Bm': 35, 'G': 31, 'Em': 28, 'F#m': 30, 'C': 36, 'B': 35, 'Am': 33}

@lru_cache(None)
def marimba(n, d): f = midi(n); d = max(d, .5); return osc(f, d) * env(d, .002, 0, None, 6) + .3 * osc(f * 3.98, d) * env(d, .001, 0, None, 16) + .12 * osc(f * 9.8, d) * env(d, .001, 0, None, 40) + .1 * lp(noise(d), 1500) * env(d, .001, 0, .03, 5)
@lru_cache(None)
def pluck(n, d, c=.994, tone=3200):
    N = int(SR / midi(n)); m = int(d * SR); x = np.zeros(m); x[:N] = lp(noise(N / SR + .001)[:N], tone); a = np.zeros(N + 2); a[0] = 1; a[N] = a[N + 1] = -c / 2; return lfilter([1], a, x) * env(d, .001, d * .4, None, 3) * 1.6
@lru_cache(None)
def flute(n, d):
    f = midi(n); m = int(d * SR); v = 1 + .006 * np.sin(2 * np.pi * 5.4 * T(d)) * np.clip((T(d) - .18) / .25, 0, 1); f = f * v * (1 - .03 * np.exp(-T(d) / .03))
    return (osc(f) + .22 * osc(f * 2) + .09 * osc(f * 3) + .05 * bp(noise(d), 2000, 6000)) * np.clip(T(d) / .045, 0, 1) * np.clip((d - T(d)) / .07, 0, 1) * glide(d, [(0, .9), (.5, 1), (1, .75)])
@lru_cache(None)
def pad(n, d): x = sum(osc(midi(n) * k, d, 'saw', p) for k, p in ((1, 0), (1.006, .4), (.994, .7))) / 3; return lp(x, 1100) * np.clip(T(d) / .35, 0, 1) * np.clip((d - T(d)) / .4, 0, 1)
@lru_cache(None)
def strings(n, d, bright=3400): x = sum(osc(midi(n) * k, d, 'saw', p) for k, p in ((1, 0), (1.005, .3), (.995, .6), (2.003, .1))) / 3.4; return lp(x, bright) * np.clip(T(d) / .012, 0, 1) * np.exp(-2.2 * T(d) / d) * np.clip((d - T(d)) / .03, 0, 1)
@lru_cache(None)
def bass(n, d): return drive(lp(osc(midi(n), d, 'saw') * .7 + osc(midi(n), d) * .9, 520), 1.6) * env(d, .006, d * .6, None, 3.5)
@lru_cache(None)
def brass(n, d): return horn(midi(n), d, .03, (900, 3600, 1700), .003) + .5 * horn(midi(n - 12), d, .03, (700, 2400, 1200), .003)
@lru_cache(None)
def drum(k):
    if k == 'kick': return thump(165, 44, .32, 2.2) + .15 * hp(noise(.32), 3000) * env(.32, .0005, 0, .02, 5)
    if k == 'snare': return .5 * thump(240, 170, .22) + .8 * bp(noise(.22), 1200, 8000) * env(.22, .001)
    if k == 'taiko': return thump(120, 58, .7, 2.6) + .4 * lp(noise(.7), 900) * env(.7, .001, 0, .08, 5)
    if k == 'tom': return thump(190, 96, .4, 2) + .25 * lp(noise(.4), 1600) * env(.4, .001, 0, .05, 5)
    if k == 'hat': return hp(noise(.06), 7500) * env(.06, .001)
    if k == 'open': return hp(noise(.3), 6500) * env(.3, .001)
    if k == 'shake': return bp(noise(.09), 4500, 11000) * env(.09, .03)
    if k == 'bells': return (sum(osc(f, .16) for f in (5230, 6110, 6890, 7740, 8630)) / 5 + .5 * hp(noise(.16), 6000)) * env(.16, .002)
    if k == 'clap': return sum(np.roll(bp(noise(.2), 900, 5200) * env(.2, .001, 0, .09, 5), i * 420) for i in range(3)) * .6
    if k == 'crash': return hp(noise(2.2), 3800) * env(2.2, .002, 0, None, 5)
    if k == 'rise': return whoosh(3.2, [(0, 300), (1, 7000)], 1.3, .96)

class Song:
    def __init__(s, bpm, bars): s.q = 60 / bpm; s.n = int(round(bars * 4 * s.q * SR)); s.dry = np.zeros((2, s.n)); s.wet = np.zeros((2, s.n)); s.pump = np.ones(s.n); s.duck = np.zeros((2, s.n))
    def put(s, beat, x, g=1.0, pan=0.0, send=.2, duck=False):
        i = (int(beat * s.q * SR) + np.arange(len(x))) % s.n; l, r = np.cos((pan + 1) * np.pi / 4) * 1.41, np.sin((pan + 1) * np.pi / 4) * 1.41; B = s.duck if duck else s.dry
        for c, k in ((0, l), (1, r)): B[c][i] += x * g * k; s.wet[c][i] += x * g * k * send
    def line(s, beat, text, inst, g=1.0, pan=0.0, send=.25, up=0, legato=1.0):
        """Мелодия строкой; чётные доли чуть громче, начало ноты слегка живое."""
        for tok in text.split():
            if tok == '|': continue
            n, d = tok.split(':') if ':' in tok else (tok, '1'); d = float(d)
            if n != 'r': s.put(beat + R.normal(0, .006), inst(num(n) + up, round(d * legato * s.q, 3)), g * (1.08 if beat % 1 == 0 else .92), pan, send)
            beat += d
    def kick(s, beat, k='kick', g=1.0, depth=.45):
        s.put(beat, drum(k), g, 0, .06); i = (int(beat * s.q * SR) + np.arange(int(.22 * SR))) % s.n; s.pump[i] = np.minimum(s.pump[i], 1 - depth * np.linspace(1, 0, len(i)) ** 1.4)
    def master(s, size=1.9, wet=.9):
        x = s.dry + s.duck * s.pump; t = T(size); G = np.random.default_rng(3)
        for c in range(2):
            ir = G.normal(0, 1, len(t)) * np.exp(-6.2 * t / size); ir = hp(lp(ir, 5200), 260); ir /= np.sqrt((ir ** 2).sum()); x[c] += wet * np.fft.irfft(np.fft.rfft(s.wet[c]) * np.fft.rfft(np.roll(np.pad(ir, (0, s.n - len(ir))), 600)), s.n)
        x = np.stack([hp(np.tile(c, 2), 32)[s.n:] + 1.3 * hp(np.tile(c, 2), 2200, 1)[s.n:] for c in x])     # воздух сверху: на телефоне слышно только верх и середину
        return drive(x / (np.sqrt((x ** 2).mean()) * 5.2), 1.3)

def camp():
    s = Song(92, 24); A = 'D A Bm G D Em G A'.split(); B = 'Bm F#m G D Bm F#m G A'.split(); bars = A + B + A
    mA = ('F#5:1 A5:.5 F#5:.5 D5:1 E5:.5 F#5:.5 | E5:1 C#5:.5 E5:.5 A4:1.5 r:.5 | D5:1 F#5:.5 D5:.5 B4:1 D5:.5 F#5:.5 | G5:1 F#5:.5 E5:.5 D5:1.5 r:.5 | '
          'F#5:1 A5:.5 F#5:.5 D5:1 F#5:.5 A5:.5 | B5:1 A5:.5 G5:.5 E5:1.5 r:.5 | G5:1 F#5:.5 E5:.5 D5:1 B4:.5 D5:.5 | E5:1.5 C#5:.5 A4:1 r:1')
    mB = ('B5:1.5 A5:.5 F#5:2 | A5:1.5 F#5:.5 C#5:2 | D5:1 E5:.5 G5:.5 B5:1 A5:.5 G5:.5 | F#5:3 r:1 | B5:1 C#6:.5 D6:.5 C#6:1 B5:1 | A5:1.5 F#5:.5 A5:2 | G5:.5 A5:.5 B5:1 G5:.5 E5:.5 D5:1 | E5:2 A5:1 r:1')
    s.line(0, mA, marimba, .55, -.15); s.line(32, mB, flute, .3, .1, .4); s.line(64, mA, flute, .27, .12, .4); s.line(64, mA, marimba, .42, -.2, .25); s.line(80, 'r:2 F#5:1 A5:1 | r:2 G5:1 B5:1 | r:2 B4:1 D5:1 | r:2 C#5:2', lambda n, d: bell(midi(n + 12), 1.0), .1, .4, .5)
    for b, c in enumerate(bars):
        t = b * 4; N = [num(x) for x in CH[c].split()]; mid = 8 <= b < 16; full = b >= 4
        s.put(t, bass(ROOT[c], 1.5 * s.q), .42, 0, .05); s.put(t + 2, bass(ROOT[c] + 7 if ROOT[c] < 36 else ROOT[c] - 5, .9 * s.q), .34, 0, .05); s.put(t + 3.5, bass(ROOT[c] + 12, .45 * s.q), .22, 0, .05)
        for k, n in enumerate(N[1:]):
            for o in (1, 3): s.put(t + o + .015 * k, pluck(n + 12, .5), .26, .35 - .2 * k, .25)
            if full: s.put(t + 2.5 + .012 * k, pluck(n + 12, .4), .15, .3 - .2 * k, .25)
        for k, n in enumerate(N): s.put(t, pad(n + (12 if mid else 0), 4.3 * s.q), .07 if not mid else .085, (-.5, .5, -.2, .2)[k], .4, True)
        if mid:
            for k in range(8): s.put(t + k * .5, marimba(N[(0, 1, 2, 3, 2, 1, 2, 1)[k]] + 12, .4), .2, -.4 + .1 * k, .3)
        s.kick(t, g=.5, depth=.25); s.kick(t + 2.5 if b % 2 else t + 2, g=.36, depth=.2)
        for o in (1, 3): s.put(t + o, drum('clap'), .1 if full else 0, .1, .35)
        for k in range(8):
            s.put(t + k * .5, drum('bells'), (.085 if k % 2 == 0 else .05), .25, .2)
            if full: s.put(t + k * .5 + .25, drum('shake'), .035, -.35, .1)
        if b in (7, 15): [s.put(t + 3 + k * .25, drum('tom'), .2 + .05 * k, -.3 + .2 * k, .3) for k in range(4)]
    return s.master(1.7, .8)

def run():
    s = Song(152, 32); A = 'Em Em C D Em Em C B'.split(); B = 'C D Em Em C D G B'.split(); C = 'Am Em C G Am Em B B'.split(); bars = A + B + A + C
    mA = ('E5:.75 E5:.25 G5:.5 A5:.5 B5:1 A5:.5 G5:.5 | A5:.5 G5:.5 E5:1 D5:.5 E5:1.5 | C5:.75 C5:.25 E5:.5 G5:.5 A5:1 G5:.5 E5:.5 | F#5:.5 G5:.5 A5:1 F#5:.5 D5:1.5 | '
          'E5:.75 E5:.25 G5:.5 A5:.5 B5:1 D6:.5 B5:.5 | A5:.5 B5:.5 G5:1 E5:2 | C6:1 B5:.5 A5:.5 G5:1 A5:.5 G5:.5 | F#5:1 D#5:1 B4:1 r:1')
    mB = ('G5:1.5 E5:.5 G5:1 C6:1 | A5:1.5 F#5:.5 A5:1 D6:1 | B5:2 G5:1 E5:1 | B4:.5 E5:.5 G5:.5 B5:.5 E6:2 | G5:1.5 E5:.5 C6:1 B5:1 | A5:1.5 F#5:.5 D6:1 C6:1 | B5:2 D6:1 B5:1 | F#5:1 A5:1 D#6:2')
    mC = ('C6:3 B5:1 | B5:3 G5:1 | E5:1 G5:1 C6:1 E6:1 | D6:3 r:1 | C6:1 A5:1 E5:1 A5:1 | B5:1 G5:1 E5:1 G5:1 | F#5:1 D#5:1 B4:1 D#5:1 | F#5:.5 A5:.5 B5:.5 D#6:.5 F#6:2')
    s.line(0, mA, strings, .5, -.1, .3); s.line(0, mA, flute, .13, .2, .4); s.line(32, mB, brass, .3, 0, .35, -12); s.line(32, mB, strings, .26, .25, .35); s.line(64, mA, brass, .26, -.1, .3, -12); s.line(64, mA, strings, .42, .1, .3); s.line(64, mA, flute, .17, .25, .4, 12); s.line(96, mC, flute, .24, .1, .5); s.line(112, ' '.join(mC.split()[21:]), brass, .22, -.1, .35, -12)
    for b, c in enumerate(bars):
        t = b * 4; N = [num(x) for x in CH[c].split()]; r = ROOT[c] + (12 if ROOT[c] < 34 else 0); calm = 24 <= b < 28; build = 28 <= b < 32; hot = 8 <= b < 24
        third = N[1] if (N[1] - r) % 12 in (3, 4) else next(n for n in N if (n - r) % 12 in (3, 4))
        pat = [r + 12, r + 12, r + 19, r + 12, third + (12 if third < r + 12 else 0), r + 12, r + 19, r + 12, r + 12, r + 12, r + 19, r + 12, r + 24, r + 19, r + 12, r + 19]
        for k, n in enumerate(pat):
            if calm and k % 2: continue
            s.put(t + k * .25, strings(n, .3 * s.q, 2600), (.27 if k % 4 == 0 else .17) * (.6 if calm else 1), -.45 if k % 2 else .45, .15, True)
        for k in range(8 if not calm else 1): s.put(t + k * .5, bass(r - 12 if r > 40 else r, (.45 if not calm else 3.8) * s.q), .5 if k % 2 == 0 else .36, 0, .03, True)
        for k, n in enumerate(N): s.put(t, pad(n + 12, 4.2 * s.q), .06 if not calm else .1, (-.6, .6, -.3, .3)[k], .4, True)
        if hot or build:
            for k, n in enumerate(N[1:]): s.put(t, brass(n + 12, .5 * s.q), .1, (-.4, 0, .4)[k], .3); s.put(t + 2.5, brass(n + 12, .4 * s.q), .08, (-.4, 0, .4)[k], .3)
        if calm:
            s.kick(t, 'taiko', .7); s.put(t + 2.5, drum('taiko'), .4, -.2, .3)
        else:
            for k in range(4): s.kick(t + k, g=.72)
            for k, g in ((0, .55), (.75, .3), (1.5, .42), (2.5, .5), (3, .3), (3.5, .42)): s.put(t + k, drum('taiko'), g * .8, -.25 if k % 1 else .25, .25)
            for o in (1, 3): s.put(t + o, drum('snare'), .4, .05, .25)
            for k in range(16): s.put(t + k * .25, drum('hat'), (.12 if k % 4 == 2 else .055), .3, .05)
            for k in range(4): s.put(t + k + .5, drum('bells'), .07, -.4, .2)
        if b % 8 == 7: [s.put(t + 2 + k * .25, drum('tom'), .25 + .06 * k, -.5 + .14 * k, .3) for k in range(8)]
        if build and b >= 30: [s.put(t + k * .25, drum('snare'), .1 + .022 * (k + 16 * (b - 30)) * .7, 0, .2) for k in range(16)]
        if b in (0, 8, 16, 24): s.put(t, drum('crash'), .2, .2, .3)
        if b == 30: s.put(t, drum('rise'), .22, 0, .2)
    return s.master(1.6, .75)

def rescue():
    """Вставка на сцену спасения: из тишины в мелодию заезда. Доли сетки заезда отсчитаны назад от толчка на 6,6 с: b=0 это 0,284 с, прыжок Бо на 5, удар на 7, падения на 9 и 10, толчок на 16."""
    s = Song(152, 5); o = 6.6 / s.q - 16; at = lambda b, x, g, pan=0.0, send=.3: s.put(o + b, x, g, pan, send); q = s.q
    # Гул земли нарастает, скачки всё ближе.
    at(1, lp(pad(28, 4 * q), 400), .5, 0, .2); at(1, pad(40, 4 * q), .12, .3); at(1, pad(47, 4 * q), .08, -.3)
    for k, g in enumerate((.16, .24, .34, .3, .46)): at(2 + k * .75, drum('taiko'), g, -.3 + .15 * k)
    for k in range(8): at(3 + k * .25, strings(52 if k % 2 == 0 else 59, .3 * q, 1800 + 200 * k), .08 + .022 * k, .45 if k % 2 else -.45, .2)
    # Полёт: барабаны молчат, держится один звук и ветер.
    at(5, whoosh(2 * q, [(0, 300), (1, 5200)], 1.3, .95), .2); [at(5, strings(n, 2.1 * q, 2600) * glide(2.1 * q, [(0, .35), (1, 1)]), .14, p) for n, p in ((64, -.4), (71, .4), (75, 0))]
    # Удар, потом медь встаёт в полный рост: до, ре.
    for x, g in ((drum('taiko'), .9), (drum('kick'), .9), (drum('crash'), .26), (bass(28, 2 * q), .7)): at(7, x, g, 0, .35)
    for n, p in ((40, 0), (47, -.4), (52, .4)): at(7, brass(n, 1.6 * q), .2, p)
    for b, g in ((9, .55), (9.5, .2), (10, .45), (10.5, .2), (10.75, .25)): at(b, drum('taiko'), g, .3 if b % 1 else -.3)
    s.line(o + 9, 'E4:.75 G4:.25 C5:1', brass, .28, 0, .4); s.line(o + 11, 'B4:.5 A4:.5 G4:1.5', brass, .24, 0, .4)
    for b, c, d in ((9, 'C', 2), (11, 'G', 2)):
        at(b, bass(ROOT[c] + (12 if ROOT[c] < 34 else 0), d * q * .95), .5, 0, .05)
        for k, n in enumerate(CH[c].split()): at(b, pad(num(n) + 12, (d + .4) * q), .12, (-.6, .6, -.3, .3)[k], .4)
    # Добрый взгляд: свирель и маримба, под ними уже собирается доминанта.
    s.line(o + 11.5, 'D5:.5 G5:.5 B5:1', flute, .2, .15, .5); s.line(o + 11.5, 'D5:.5 G5:.5 B5:1', marimba, .22, -.15, .4)
    at(13, bass(35, 2.9 * q), .5, 0, .05); [at(13, pad(num(n) + 12, 3 * q), .13, p, .4) for n, p in zip(CH['B'].split(), (-.6, .6, -.3, .3))]
    s.line(o + 13.5, 'D#5:.5 F#5:.5 A5:.5 B5:.5 D#6:.4', strings, .34, 0, .3)
    for k in range(12): at(13 + k * .25, drum('snare'), .05 + .022 * k, 0, .2)
    for k in range(4): at(15 + k * .25 - .06, drum('tom'), .25 + .07 * k, -.45 + .3 * k)
    at(13, whoosh(2.95 * q, [(0, 400), (1, 6500)], 1.3, .97), .22)
    x = s.master(1.2, .8); return x[:, :int(7.1 * SR)] * np.interp(np.arange(int(7.1 * SR)) / SR, [0, .02, 6.6, 7.1], [0, 1, 1, 0])
