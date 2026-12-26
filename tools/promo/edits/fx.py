"""Вторая дорожка эдитов: музыка и поверх неё тише звуки самой игры. python3 tools/promo/edits/fx.py <dance|chase> <музыка.wav> <итог.wav> [папка звуков]
Папка звуков (out/snd) это те же файлы, что звучат в игре. Удар каждого звука ставится пиком ровно в кадр."""
import pathlib, subprocess, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'sound'))
from dsp import SR, T, noise, sweep, lp, hp
import soundfile as sf
from scipy.ndimage import uniform_filter1d
DROP, B, FPS = 3.0716, .38706, 30
CUTS = [124, 162, 185, 218, 256, 279, 312, 350, 373, 406]
fr = lambda b: (DROP + b * B) * FPS                                     # доля -> кадр
def beats(a, b, step=1, half=0): x = np.arange(np.ceil(((a / FPS - DROP) / B - half) / step - .02) * step + half, (b / FPS - DROP) / B - .12, step); return [fr(q) for q in x]
def steps(a, b, names, db, step=1, half=0, rate=1.): return [(f, names[i % len(names)], db - (0 if i % 2 == 0 else 2), .5, rate) for i, f in enumerate(beats(a, b, step, half))]
# (кадр удара, звук, громкость дБ, хвост после удара в секундах, скорость)
FX = {
  'dance': [(5, 'elgrowl', -5, 1.2, 1), (24, 'snarl1', -4, .7, .9), (45, 'snowst2', -4, .6, 1), (55, 'rock1', -6, .5, .8), (62, 'roarlow2', -4, 1., .85), (92.5, 'rockd', 0, 1.3, 1), (94, 'roar4', -2, 1.2, .9)]
    + steps(100, 124, ['rock2', 'snowst3'], -4) + [(125, 'snarl8', -4, .9, 1.1)] + steps(126, 162, ['rock1', 'snowst2'], -6) + [(150, 'snarl1', -6, .7, 1.2)]
    + steps(162, 185, ['rock3', 'rock2'], -3, rate=.8) + [(170, 'beast2', -6, .8, 1)] + [(188, 'thlion', -3, .9, 1)] + steps(186, 218, ['rock2', 'rock1'], -5) + [(206, 'flamel', -8, .6, 1)]
    + steps(218, 256, ['snowsm', 'snowst1'], -5, .5) + steps(256, 279, ['bubdeep', 'snowst2'], -2, rate=.85) + [(268, 'crab', -10, .7, 1)]
    + [(284, 'roar1', -4, .9, .85)] + steps(279, 312, ['rock2', 'snowst2'], -4) + steps(312, 350, ['snowst1', 'snowsm'], -5, .5, rate=1.15) + steps(350, 373, ['snowsm', 'snowst2'], -4)
    + [(380, 'roar4', -3, .9, .8)] + steps(373, 406, ['rock3', 'snowst3'], -3) + steps(406, 444, ['rockd', 'rock2'], -5) + [(418, 'beast1', -6, 1., 1)]
    + [(447, 'tired2', -3, .9, 1), (468, 'snowst1', -8, .3, .8), (475, 'rockd', -2, 1.1, .9)],
  'chase': [(3, 'elgrowl', -9, .7, 1), (24, 'snowsm', -8, .3, 1), (fr(-4.3), 'rock3', -5, .6, .75), (fr(-3.1), 'rock2', -5, .6, .75), (fr(-2.4), 'snarl1', -3, .9, .85), (86, 'roarlow2', -3, .25, .9), (92.5, 'rockd', 0, 1.2, 1), (96, 'roar4', -1, 1.3, .85), (112, 'snowbd2', -10, .8, 1),
      (126, 'woodcr', -8, .7, 1), (134, 'snowbd2', -7, .8, 1), (150, 'roar1', -4, .8, .8), (158, 'rockb7', -8, .7, 1), (166, 'wolf1', -4, .9, 1), (176, 'thlion', -5, .8, 1),
      (6.72 * FPS, 'snowbd2', -1, .7, 1.05), (6.72 * FPS, 'snowst2', -1, .5, 1), (208, 'snarl8', -4, .8, 1.15)] + steps(218, 256, ['rock2', 'snowst3'], -3) + [(224, 'roar1', -3, .9, .9), (246, 'snarl1', -4, .7, 1)]
    + [(277.9, 'rockd', -2, 1., .9), (284, 'beast1', -3, 1.1, 1), (301, 'rockb7', -6, .8, .8), (306, 'roar4', -6, .7, 1), (329, 'rockd', -2, .9, 1), (331, 'quake2', -5, 1., 1), (322, 'swing1', -3, .4, 1), (352, 'snowbd2', -8, .8, 1), (358, 'elroar', -5, .8, 1), (366, 'woodcr', -10, .5, 1)]
    + steps(373, 406, ['rock3', 'snowst3'], -3) + [(383, 'roar4', -5, .8, .85)] + steps(406, 444, ['rock3', 'rock2'], -3, rate=.8) + [(414, 'beast2', -5, .9, 1)] + [(462, 'roarlow2', -3, .5, .7), (447, 'elgrowl', -4, 1.1, .8), (475, 'rockd', -2, 1.1, .9)] }

def load(p, rate):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).astype(float)
    if rate != 1: x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    e = np.sqrt(np.abs(uniform_filter1d(x ** 2, 441))); i = int(e.argmax()); return x / (e.max() + 1e-9) * .3, i
if __name__ == '__main__':
    name, music, dst = sys.argv[1:4]; snd = sys.argv[4] if len(sys.argv) > 4 else 'out/snd'; M, sr = sf.read(music); M = M.T; assert sr == SR; n = M.shape[1]; Y = np.zeros((2, n)); used = {}
    for k, (f, s, db, tail, rate) in enumerate(FX[name]):
        x, i = used.setdefault((s, rate), load(f'{snd}/{s}.ogg', rate)); a = max(0, i - int(.16 * SR)); b = min(len(x), i + int(tail * SR)); y = x[a:b].copy(); r = int(.03 * SR); y[:r] *= np.linspace(0, 1, r); q = min(len(y), int(.35 * tail * SR)); y[-q:] *= np.linspace(1, 0, q) ** 1.5
        at = int(f / FPS * SR) - (i - a); j = max(0, -at); at = max(0, at); m = min(len(y) - j, n - at); pan = .5 + .12 * np.sin(k * 2.4)
        if m > 0: Y[0, at:at + m] += y[j:j + m] * 10 ** (db / 20) * np.sqrt(2 * (1 - pan)); Y[1, at:at + m] += y[j:j + m] * 10 ** (db / 20) * np.sqrt(2 * pan)
    for k, c in enumerate(CUTS):                                         # свист хлыста на склейке
        w = noise(.26); u = np.linspace(0, 1, len(w)); w = sweep(w, 500 + 3400 * np.sin(np.pi * u) ** 1.5, 2) * np.sin(np.pi * u) ** 2 * .16; at = int((c - 4) / FPS * SR); p = u if k % 2 else 1 - u; Y[0, at:at + len(w)] += w * (1 - p); Y[1, at:at + len(w)] += w * p
    Y = np.stack([hp(c, 45, 1) for c in Y]); Y = np.tanh(Y * 1.6) / 1.6; e = np.sqrt(np.abs(uniform_filter1d((Y ** 2).mean(0), int(.06 * SR))))
    gap = np.zeros(n); gap[:int((DROP - .15) * SR)] = 1; gap[int(444 / FPS * SR):int(474 / FPS * SR)] = 1; G = 1.6 - .45 * uniform_filter1d(gap, 2205)                  # до входа и в тишине шутки музыка сама тише
    duck = 1 - .34 * np.clip(e / .16, 0, 1); out = M * uniform_filter1d(duck, 1323) + Y * G; p = np.abs(out).max(0); from scipy.ndimage import minimum_filter1d
    g = 1 / np.maximum(1, p / .81); out *= uniform_filter1d(minimum_filter1d(g, 221), 221); sf.write(dst, out.T.astype(np.float32), SR, subtype='PCM_16')
    lv = lambda x, a, b: 20 * np.log10(np.sqrt((x[:, int(a * SR):int(b * SR)] ** 2).mean()) + 1e-9); print(name, 'звуков %d, после входа: музыка %.1f, звуки %.1f, вместе %.1f дБ; до входа: музыка %.1f, звуки %.1f' % (len(FX[name]), lv(M, DROP, 14.7), lv(Y * G, DROP, 14.7), lv(out, DROP, 14.7), lv(M, 0, 2.9), lv(Y * G, 0, 2.9)))
