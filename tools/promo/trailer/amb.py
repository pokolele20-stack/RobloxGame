"""Подложка места для роликов с сюжетом: тихий ветер, чтобы между звуками не было пустоты."""
import numpy as np
from scipy.signal import butter, sosfilt
from sound import SR
def wind(m, a, b, gain=.02, lo=180, hi=900, seed=4, rise=.4, fall=.6):
    """Шум ветра с медленными порывами от секунды a до b."""
    n = int((b - a) * SR); r = np.random.default_rng(seed); x = sosfilt(butter(2, [lo, hi], 'band', fs=SR, output='sos'), r.standard_normal((2, n + SR)))[:, SR:]; x /= np.abs(x).std() * 3
    t = np.arange(n) / SR; g = .65 + .25 * np.sin(2 * np.pi * t / 3.7 + seed) + .1 * np.sin(2 * np.pi * t / 1.3); u = np.clip(t / rise, 0, 1) * np.clip((t[-1] - t) / fall, 0, 1); m.put(x * g * u, a, gain)
def song(m, name, at, a, b, gain=1., rise=.004, fall=.03):
    """Кусок трека с секунды a по b ставится на секунду ролика at."""
    from sound import raw, faded
    m.put(faded(raw(name)[:, int(a * SR):int(b * SR)], rise, fall), at, gain, bus=m.mu)
def hush(m, t, gain=.5): m.tail(t / (60 / 152), gain) # музыка оборвана, остаётся отзвук зала
