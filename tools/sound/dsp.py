"""Кирпичи синтеза: генераторы, фильтры, огибающие, эхо зала. Всё в numpy, моно float64, 44100 Гц."""
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, lfilter

SR = 44100
R = np.random.default_rng(5)

def T(d): return np.arange(int(d * SR)) / SR
def glide(d, pts):
    """Кривая по точкам [(доля времени, значение)...] с плавными переходами."""
    x = np.linspace(0, 1, int(d * SR)); P = np.array(pts, float); y = np.empty_like(x)
    for (a, u), (b, v) in zip(P[:-1], P[1:]):
        m = (x >= a) & (x <= b); k = (x[m] - a) / max(b - a, 1e-9); y[m] = u + (v - u) * (k * k * (3 - 2 * k))
    return y
def osc(f, d=None, kind='sin', ph=0.0):
    """f: число или кривая частоты. saw и sq собраны из гармоник сглаживанием PolyBLEP, без свиста."""
    f = np.full(int(d * SR), float(f)) if np.isscalar(f) else f
    p = (np.cumsum(f) / SR + ph) % 1; dt = f / SR
    if kind == 'sin': return np.sin(2 * np.pi * p)
    if kind == 'tri': return 4 * np.abs(p - .5) - 1
    def blep(p):
        y = np.zeros_like(p); a = p < dt; b = p > 1 - dt; t = p[a] / dt[a]; y[a] = t + t - t * t - 1; t = (p[b] - 1) / dt[b]; y[b] = t * t + t + t + 1; return y
    if kind == 'saw': return 2 * p - 1 - blep(p)
    q = (p + .5) % 1; return np.where(p < .5, 1., -1.) + blep(p) - blep(q)
def noise(d): return R.uniform(-1, 1, int(d * SR))
def env(d, a=.004, h=0, r=None, curve=5.0):
    """Удар: быстрая атака a, полка h, спад экспонентой до конца."""
    t = T(d); r = r or max(d - a - h, .001); return np.minimum(t / a, 1) * np.exp(-curve * np.clip((t - a - h) / r, 0, None)) * np.clip((d - t) / .008, 0, 1)
def filt(x, kind, f, order=2): return sosfilt(butter(order, np.clip(np.atleast_1d(f) / (SR / 2), 1e-4, .98) if not np.isscalar(f) else min(f / (SR / 2), .98), kind, output='sos'), x)
def lp(x, f, o=2): return filt(x, 'low', f, o)
def hp(x, f, o=2): return filt(x, 'high', f, o)
def bp(x, a, b, o=2): return filt(x, 'band', np.array([a, b]), o)
def sweep(x, f, q=2.0, kind='band', block=128):
    """Резонансный фильтр с бегущей частотой f (кривая): вой ветра, рык, открывающийся тембр."""
    y = np.empty_like(x); z = np.zeros(2)
    for i in range(0, len(x), block):
        w = 2 * np.pi * min(max(f[i], 20), SR * .45) / SR; c, s = np.cos(w), np.sin(w); al = s / (2 * q); a0 = 1 + al
        b = np.array([s / 2, 0, -s / 2]) * (1 / q * 2 if q > 1 else 1) if kind == 'band' else np.array([(1 - c) / 2, 1 - c, (1 - c) / 2])
        y[i:i + block], z = lfilter(b / a0, [1, -2 * c / a0, (1 - al) / a0], x[i:i + block], zi=z)
    return y
def mix(n, *parts):
    """parts: (начало в секундах, громкость, звук)."""
    y = np.zeros(int(n * SR))
    for at, g, x in parts: i = int(at * SR); k = min(len(x), len(y) - i); y[i:i + k] += g * x[:k]
    return y
_ir = {}
def hall(x, wet=.25, size=1.6, bright=5000, pre=.012):
    """Зал: свёртка с угасающим шумом, стерео. x моно или стерео (2, n). Возвращает (2, n)."""
    x = np.stack([x, x]) if x.ndim == 1 else x; key = (size, bright)
    if key not in _ir:
        t = T(size); G = np.random.default_rng(9); ir = []
        for _ in range(2):
            v = G.normal(0, 1, len(t)) * np.exp(-6.2 * t / size); v = hp(.6 * lp(v, bright) + .4 * lp(v, bright * .35), 180); e = np.zeros(len(t))
            for k in range(9): j = int((.004 + .055 * G.random()) * SR); e[j] += G.choice([-1, 1]) * (1 - k / 12)
            ir.append(v / np.sqrt((v ** 2).sum()) + .25 * e / 3)
        _ir[key] = ir
    n = x.shape[1] + int(size * SR); out = np.zeros((2, n + int(pre * SR)))
    for c in range(2): out[c, :x.shape[1]] += x[c] * (1 - wet * .4); w = fftconvolve(x[c], _ir[key][c]); j = int(pre * SR); out[c, j:j + len(w)] += wet * w[:out.shape[1] - j]
    return out
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def norm(x, peak=.89): return x * peak / max(np.abs(x).max(), 1e-9)
def midi(n): return 440 * 2 ** ((n - 69) / 12)
