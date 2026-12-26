"""Вторая дорожка эдитов: музыка и поверх неё тише звуки самой игры. python3 tools/promo/edits/fx.py <dance|chase> <музыка.wav> <итог.wav> [папка звуков]
Папка звуков (out/snd) это те же файлы, что звучат в игре. Удар каждого звука ставится пиком ровно в долю."""
import pathlib, subprocess, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'sound'))
from dsp import SR, T, noise, sweep, lp, hp
import soundfile as sf
from scipy.ndimage import uniform_filter1d
from song import DROP, FPS, JOKE, TITLE, NUDGE, beat, cut, fr
CUTS = {'dance': [3, 6, 8, 11, 14, 16, 19, 22, 24, 27], 'chase': [3, 6, 8, 11, 14, 19, 22, 24, 27]}
def beats(a, b, step=1, half=0): a, b = NUDGE.get(a, a), NUDGE.get(b, b); return np.arange(np.ceil((a - half) / step - .02) * step + half, b - .12, step)
def steps(a, b, names, db, step=1, half=0, rate=1.): return [(f, names[i % len(names)], db - (0 if i % 2 == 0 else 2), .5, rate) for i, f in enumerate(beats(a, b, step, half))]
# (доля удара, звук, громкость дБ, хвост после удара в секундах, скорость)
FX = {
  'dance': [(-7.51, 'elgrowl', -5, 1.2, 1), (-5.87, 'snarl1', -4, .7, .9), (-4.06, 'snowst2', -4, .6, 1), (-3.2, 'rock1', -6, .5, .8), (-2.6, 'roarlow2', -4, 1., .85), (0.03, 'rockd', 0, 1.3, 1), (0.16, 'roar4', -2, 1.2, .9)]
    + steps(0.68, 3, ['rock2', 'snowst3'], -4) + [(2.83, 'snarl8', -4, .9, 1.1)] + steps(3, 6, ['rock1', 'snowst2'], -6) + [(4.98, 'snarl1', -6, .7, 1.2)]
    + steps(6, 8, ['rock3', 'rock2'], -3, rate=.8) + [(6.7, 'beast2', -6, .8, 1)] + [(8.25, 'thlion', -3, .9, 1)] + steps(8.1, 11, ['rock2', 'rock1'], -5) + [(9.8, 'flamel', -8, .6, 1)]
    + steps(11, 14, ['snowsm', 'snowst1'], -5, .5) + steps(14, 16, ['bubdeep', 'snowst2'], -2, rate=.85) + [(15.14, 'crab', -10, .7, 1)]
    + [(16.52, 'roar1', -4, .9, .85)] + steps(16, 19, ['rock2', 'snowst2'], -4) + steps(19, 22, ['snowst1', 'snowsm'], -5, .5, rate=1.15) + steps(22, 24, ['snowsm', 'snowst2'], -4)
    + [(24.79, 'roar4', -3, .9, .8)] + steps(24, 27, ['rock3', 'snowst3'], -3) + steps(27, 30, ['rockd', 'rock2'], -5) + [(28.06, 'beast1', -6, 1., 1)]
    + [(30.56, 'tired2', -3, .9, 1), (32.37, 'snowst1', -8, .3, .8), (32.97, 'rockd', -2, 1.1, .9)],
  'chase': [(-7.68, 'elgrowl', -9, .7, 1), (-5.87, 'snowsm', -8, .3, 1), (-4.3, 'rock3', -5, .6, .75), (-3.1, 'rock2', -5, .6, .75), (-2.4, 'snarl1', -3, .9, .85), (-0.53, 'roarlow2', -3, .25, .9), (0.03, 'rockd', 0, 1.2, 1), (0.33, 'roar4', -1, 1.3, .85), (1.71, 'snowbd2', -10, .8, 1),
      (2.95, 'woodcr', -6, .7, 1), (3.35, 'swing1', -5, .5, .8), (5, 'rockb7', -3, .5, 1.1), (5.1, 'roar1', -3, .8, .8),
      (6, 'rockd', -4, .6, 1), (6.5, 'rock2', -5, .4, .9), (6.1, 'roarlow2', -3, .7, 1), (7, 'rockd', -2, .6, .95), (7.5, 'rock3', -4, .4, .9), (7.55, 'roar4', -2, .5, .9),
      (9.43, 'snowbd2', -1, .7, 1.05), (9.43, 'snowst2', -1, .5, 1), (9.98, 'snarl8', -4, .8, 1.15)] + steps(11, 14, ['rock2', 'snowst3'], -3) + [(11.36, 'roar1', -3, .9, .9), (13.25, 'snarl1', -4, .7, 1)]
    + [(14.7, 'elgrowl', -7, .6, 1.1), (16, 'rockd', 0, 1.1, .85), (16.05, 'snowbd2', -4, .9, .9), (17, 'beast1', -3, 1., 1), (17.5, 'snowst2', -8, .3, 1), (18.2, 'tired2', -6, .6, 1.2)]
    + [(19, 'snowbd2', -2, .8, 1.1), (19.5, 'swing1', -4, .4, 1), (20, 'rockd', -2, .7, 1), (20.15, 'roar4', 0, 1., .8), (22.4, 'snowbd2', -7, .8, 1), (22.7, 'woodcr', -9, .5, 1), (23.2, 'roar1', -3, .7, .85)]
    + steps(24, 27, ['rock3', 'snowst3'], -3) + [(25.05, 'roar4', -5, .8, .85)] + steps(27, 30, ['rock3', 'rock2'], -3, rate=.8) + [(27.72, 'beast2', -5, .9, 1)] + [(31.85, 'roarlow2', -3, .5, .7), (30.56, 'elgrowl', -4, 1.1, .8), (32.97, 'rockd', -2, 1.1, .9)] }

def load(p, rate):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).astype(float)
    if rate != 1: x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    e = np.sqrt(np.abs(uniform_filter1d(x ** 2, 441))); i = int(e.argmax()); return x / (e.max() + 1e-9) * .3, i
if __name__ == '__main__':
    name, music, dst = sys.argv[1:4]; snd = sys.argv[4] if len(sys.argv) > 4 else 'out/snd'; M, sr = sf.read(music); M = M.T; assert sr == SR; n = M.shape[1]; Y = np.zeros((2, n)); used = {}
    for k, (b0, s, db, tail, rate) in enumerate(FX[name]):
        x, i = used.setdefault((s, rate), load(f'{snd}/{s}.ogg', rate)); a = max(0, i - int(.16 * SR)); b = min(len(x), i + int(tail * SR)); y = x[a:b].copy(); r = int(.03 * SR); y[:r] *= np.linspace(0, 1, r); q = min(len(y), int(.35 * tail * SR)); y[-q:] *= np.linspace(1, 0, q) ** 1.5
        at = int(fr(b0) / FPS * SR) - (i - a); j = max(0, -at); at = max(0, at); m = min(len(y) - j, n - at); pan = .5 + .12 * np.sin(k * 2.4)
        if m > 0: Y[0, at:at + m] += y[j:j + m] * 10 ** (db / 20) * np.sqrt(2 * (1 - pan)); Y[1, at:at + m] += y[j:j + m] * 10 ** (db / 20) * np.sqrt(2 * pan)
    for k, c in enumerate(map(cut, CUTS[name])):                                         # свист хлыста на склейке
        w = noise(.26); u = np.linspace(0, 1, len(w)); w = sweep(w, 500 + 3400 * np.sin(np.pi * u) ** 1.5, 2) * np.sin(np.pi * u) ** 2 * .16; at = int((c - 4) / FPS * SR); p = u if k % 2 else 1 - u; Y[0, at:at + len(w)] += w * (1 - p); Y[1, at:at + len(w)] += w * p
    Y = np.stack([hp(c, 45, 1) for c in Y]); Y = np.tanh(Y * 1.6) / 1.6; e = np.sqrt(np.abs(uniform_filter1d((Y ** 2).mean(0), int(.06 * SR))))
    gap = np.zeros(n); gap[:int((DROP - .15) * SR)] = 1; gap[int(JOKE / FPS * SR):int((TITLE - 1) / FPS * SR)] = 1; G = 1.6 - .45 * uniform_filter1d(gap, 2205)                  # до входа и в тишине шутки музыка сама тише
    duck = 1 - .34 * np.clip(e / .16, 0, 1); out = M * uniform_filter1d(duck, 1323) + Y * G; p = np.abs(out).max(0); from scipy.ndimage import minimum_filter1d
    g = 1 / np.maximum(1, p / .81); out *= uniform_filter1d(minimum_filter1d(g, 221), 221); sf.write(dst, out.T.astype(np.float32), SR, subtype='PCM_16')
    lv = lambda x, a, b: 20 * np.log10(np.sqrt((x[:, int(a * SR):int(b * SR)] ** 2).mean()) + 1e-9); print(name, 'звуков %d, после входа: музыка %.1f, звуки %.1f, вместе %.1f дБ; до входа: музыка %.1f, звуки %.1f' % (len(FX[name]), lv(M, DROP, JOKE / FPS - .1), lv(Y * G, DROP, JOKE / FPS - .1), lv(out, DROP, JOKE / FPS - .1), lv(M, 0, 2.9), lv(Y * G, 0, 2.9)))
