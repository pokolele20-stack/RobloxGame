"""Звук ролика из живых записей: python3 tools/promo/trailer/sound.py <видео> <итог> [promo2|promo3]
Музыка Slav Wedding из каталога Roblox, удары и голоса из библиотеки ProSoundEffects там же. Сами записи лежат в out/snd, в репозиторий не попадают: bash tools/promo/trailer/snd.sh
Картинка берётся из готового видео без пережатия. Время в долях ролика (152 в минуту), где удобнее, в секундах."""
import json, pathlib, re, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 48000; BEAT = 60 / 152; SRC = 60 / 140; HEAD = .1 # доля трека 0,42857 с, первая на 0,1 с
SND = pathlib.Path(__file__).resolve().parents[3] / 'out/snd'; rng = np.random.default_rng(7); memo = {}

def raw(name):
    if name not in memo:
        x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(SND / f'{name}.ogg'), '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout, 'f4').reshape(-1, 2).T.astype(float)
        assert x.shape[1] > 999, name
        memo[name] = x
    return memo[name]
def filt(x, kind, f): return sosfilt(butter(2, f, kind, fs=SR, output='sos'), x)
def faded(x, a, b):
    n = x.shape[1]; a, b = min(n, int(a * SR)), min(n, int(b * SR)); x = x.copy()
    if a: x[:, :a] *= np.linspace(0, 1, a) ** .5
    if b: x[:, -b:] *= np.linspace(1, 0, b) ** 1.4
    return x
def cut(name, frm=None, dur=None, pitch=1., lo=None, hi=None, out=.12, back=False):
    """Кусок записи. frm=None: с самого удара (первое место громче четверти пика). Громкость приведена к пику 1."""
    x = raw(name)
    if frm is None: e = np.abs(x).max(0); frm = max(0, np.argmax(e > .25 * e.max()) / SR - .004)
    x = x[:, int(frm * SR):]
    if dur: x = x[:, :int(dur * pitch * SR)]
    if pitch != 1: q = np.arange(0, x.shape[1] - 1, pitch); i = np.arange(x.shape[1]); x = np.stack([np.interp(q, i, c) for c in x])
    if hi: x = filt(x, 'low', hi)
    if lo: x = filt(x, 'high', lo)
    if back: x = x[:, ::-1]
    return faded(x / (np.abs(x).max() + 1e-9), .25 if back else .002, .01 if back else out)

class Mix:
    def __init__(self, sec): self.n = int(sec * SR); self.fx = np.zeros((2, self.n)); self.mu = np.zeros((2, self.n)); self.log = []
    def put(self, x, sec, gain=1., pan=0., bus=None, end=False):
        """end: кусок кончается в этот миг, а не начинается."""
        bus = self.fx if bus is None else bus; i = int(sec * SR) - (x.shape[1] if end else 0); x = x * np.array([[min(1, 1 - pan)], [min(1, 1 + pan)]]) * gain
        if i < 0: x, i = x[:, -i:], 0
        m = min(x.shape[1], self.n - i)
        if m > 0: bus[:, i:i + m] += x[:, :m]
    def music(self, beat, src, beats, fall=.03):
        """Кусок трека с доли src на долю ролика beat. Ускорен до 152 простым пересчётом: оркестр играет чуть выше и злее."""
        x = raw('music'); a = (HEAD + src * SRC) * SR; r = SRC / BEAT; n = int(beats * BEAT * SR); q = a + np.arange(n) * r; i = np.arange(x.shape[1])
        self.put(faded(np.stack([np.interp(q, i, c, right=0) for c in x]), .004, fall), beat * BEAT, bus=self.mu); self.log.append((beat, src, beats))
    def tail(self, beat, gain=.5):
        """Музыка оборвана: остаётся отзвук зала, чтобы обрыв не звучал как ошибка."""
        i = int(beat * BEAT * SR); d = self.mu[:, max(0, i - int(.35 * SR)):i]; t = np.arange(int(1.1 * SR)) / SR; ir = rng.normal(size=(2, len(t))) * np.exp(-t * 5.5); ir = filt(filt(ir, 'low', 4200), 'high', 220)
        w = np.stack([fftconvolve(c, k)[d.shape[1]:] for c, k in zip(d, ir)]); w *= np.sqrt((d ** 2).mean() / ((w[:, :SR // 5] ** 2).mean() + 1e-12)); self.put(faded(w, 0, .3), beat * BEAT, gain)
    def dull(self, a, b, f=320, back=.35):
        """С a по b секунды музыка глухая, как под водой, потом возвращается за back."""
        i, j, k = (int(v * SR) for v in (a, b, b + back)); w = np.zeros(self.n); w[i:j] = 1; w[j:k] = np.linspace(1, 0, k - j); w[max(0, i - 200):i] = np.linspace(0, 1, min(i, 200)); y = filt(filt(self.mu, 'low', f), 'low', f) * 1.5; self.mu = self.mu * (1 - w) + y * w
    def level(self, a, b, g):
        i, j = int(a * SR), int(b * SR); w = np.ones(self.n); w[i:j] = g; k = int(.02 * SR); w = np.convolve(np.pad(w, k, 'edge'), np.ones(k) / k, 'same')[k:-k]; self.mu *= w

    # --- составные звуки
    def stomp(self, t, g=1., pan=0.):
        """Шаг йети: низ от «шага динозавра», поверх удар в плотный снег."""
        self.put(cut(['dino1', 'dino2'][int(t * 100) % 2], dur=.3, pitch=rng.uniform(1.1, 1.4), lo=45, out=.22), t, .6 * g, pan); self.put(cut(['snowst1', 'snowst2', 'snowsm'][int(t * 37) % 3], dur=.22, pitch=rng.uniform(.85, 1.05), lo=120, out=.12), t, .4 * g, pan)
    def slam(self, t, g=1., rock=True):
        """Кулак или туша в землю: провал, камень, снег, осыпь."""
        self.put(cut('deep2', dur=.9, pitch=1.35, lo=38, out=.7), t, .7 * g); self.put(cut('dino2', dur=.7, pitch=1, lo=40, out=.45), t, .9 * g); self.put(cut('snowst3', frm=.87, dur=.7, pitch=.8), t, .6 * g)
        if rock: self.put(cut('rockb11', dur=.9, pitch=1, lo=70, out=.6), t, .65 * g)
        self.put(cut('quakeb1', dur=1.2, lo=150, out=.9), t + .05, .2 * g)
    def king(self, t, dur, g=1., pitch=.8):
        """Голос йети: лев ниже обычного, под ним уставший лев и слон."""
        self.put(cut('roarlow', dur=dur, pitch=pitch, out=.35), t, .75 * g); self.put(cut('beast2', dur=dur, pitch=pitch * .85, out=.35), t + .02, .6 * g, -.2); self.put(cut('elroar', dur=dur, pitch=pitch * .7, hi=2600, out=.35), t + .04, .35 * g, .2)
    def egg(self, t, g=1., k=0):
        """Удар по яйцу: скорлупа, под ней камень и глухой толчок."""
        self.put(cut(['egg4', 'egg9', 'egg11', 'egg13', 'egg6'][k % 5], dur=.7, pitch=.72), t, .8 * g, .15 * (-1) ** k); self.put(cut(['rock1', 'rock2', 'rock3'][k % 3], dur=.5, pitch=1.1), t, .45 * g); self.put(cut('dino2', dur=.45, pitch=1.5, out=.3), t, .6 * g)
    def whoosh(self, t, g=1., pitch=1., pan=0.): self.put(cut('flag', frm=1.05, dur=.4, pitch=1.4 * pitch, out=.25), t - .1, .2 * g, pan); self.put(cut('flamel', frm=.1, dur=.6, pitch=1.5 * pitch, lo=250, out=.4), t - .16, .4 * g, pan)
    def heart(self, t, g=1.): self.put(cut('swh38', dur=.3, pitch=1.6, out=.2), t, .9 * g); self.put(cut('swh38', dur=.35, pitch=1.4, out=.25), t + .17, .65 * g)
    def paws(self, a, b, g=1., step=BEAT / 4):
        """Бег упряжки: копыта в снегу россыпью и бубенцы на сбруе."""
        hits = [('donk7', .81), ('donk7', 1.2), ('donk7', 1.4), ('donk7', 1.61), ('donk8b', .9), ('donk8b', 1.23)]; t, k = a, 0
        while t < b: n, at = hits[int(rng.integers(6))]; self.put(cut(n, frm=at, dur=.13, pitch=rng.uniform(.8, 1.1), out=.08), t + rng.uniform(-.008, .008), (.13 if k % 4 == 0 else .07) * g, rng.uniform(-.4, .4)); t += step; k += 1
        x = cut('bells', frm=.2, dur=min(4.8, b - a), out=.3); self.put(x, a, .13 * g, .15)

def opening(m, heard):
    """До 20,13 с обе копии одинаковы."""
    B = BEAT; smash = lambda a, b, g: [m.stomp(t, g, .12 * (-1) ** i) for i, t in enumerate(heard('smash')) if a <= t < b]
    # Музыка. 13: вступление с ударными на взрыве яйца. 20: место без баса под тренировку, оно само входит в погоню на 25.
    m.music(13, 20, 7); m.music(20, 67, 17); m.tail(37); m.level(15.2 * B, 17.6 * B, .62); m.level(17.7 * B, 19.6 * B, .7) # рёв льва и огонь дракона
    m.dull(13.51, 13.51 + .42)
    # крючок без музыки: лёд, дыхание, удар лап, рёв
    m.put(cut('ice1', frm=.29, dur=1.1, pitch=.7), .04, .5); m.put(cut('ice2', frm=1.38, dur=.7, pitch=.85), .5, .35, .3); m.put(cut('tired2', dur=.95, pitch=.62, hi=900, out=.3), 0, .6)
    m.put(cut('whomp6', pitch=.8), 1.35, .5, end=True); m.slam(1.35, 1.1); m.king(1.4, 1.15, 1.25, .74); m.put(cut('thlion', dur=1, pitch=.8, out=.5), 1.42, .25)
    # яйцо: ритм держат удары, каждый сильнее
    for k, (t, g) in enumerate(((2.37, .55), (2.78, .75), (3.77, .8), (3.95, 1.05), (4.33, .95), (4.51, 1.2))): m.egg(t, g, k)
    m.put(cut('glassd', dur=.6, pitch=1.2, lo=1500), 2.82, .16, .4); m.put(cut('elgrowl', dur=.65, pitch=.9, hi=700, out=.3), 3.15, .8); m.put(cut('snarl1', dur=.5, pitch=1), 3.95, .5); m.heart(4.0 - .85, .4)
    m.put(cut('egg3', frm=.84, dur=.25, pitch=1), 4.76, .3) # одна трещинка, дальше тишина до 5,13
    m.slam(5.13, 1.15); m.put(cut('pyro2', dur=1.6, out=1), 5.13, .7); m.put(cut('icebr', frm=.5, dur=1.4, pitch=.8, out=.6), 5.15, .4, .3); m.put(cut('egg2', dur=.8, pitch=.6), 5.14, .5, -.3)
    m.put(cut('roar2', dur=.9), 5.2, .5); m.stomp(5.76, 1.1); m.put(cut('snarl8', dur=.45, pitch=.9, out=.2), 5.95, .5); m.put(cut('lunge1', dur=1.0, pitch=.88, out=.3), 6.40, 1.1); m.put(cut('roar4', dur=.9, pitch=.9, out=.3), 6.42, .8)
    # дракон: вдох и огонь
    m.put(cut('revsuck', pitch=1.6), 7.3, .7, end=True); m.put(cut('fire5', frm=.25, dur=.85, pitch=.9, out=.35), 7.3, .9); m.put(cut('beast1', dur=.8, pitch=.62, out=.3), 7.3, .7); m.slam(7.3, .45, False); m.stomp(7.46, .7)
    # лапы на дорожке: шаг за шагом становятся барабаном
    for k in range(9): t = (20 + k / 2) * B; m.put(cut('dino2', dur=.3, pitch=1.9 - .06 * k, out=.2), t, .35 + .06 * k, .2 * (-1) ** k); m.put(cut('snowst1', dur=.25, pitch=1.1), t, .3, .2 * (-1) ** k)
    for k in range(4): m.stomp((24 + k / 4) * B, .55 + .12 * k, .2 * (-1) ** k)
    # погоня
    m.whoosh(25 * B, .9); m.put(cut('snowbd2', frm=1.05, dur=.9, out=.5), 25 * B, .3); m.paws(25 * B, 37 * B); smash(9.9, 13.45, .3)
    m.king(11.45, .85, .85); m.whoosh(12.6, .7, .9, .4); m.put(cut('swing1', pitch=.8), 13.38, .5); m.slam(13.51, 1.25); m.put(cut('beast1', dur=.6, pitch=.7, out=.3), 13.62, .5); smash(13.75, 14.55, .3)
    # прыжок в замедлении: ветер и сердце
    m.whoosh(14.67, 1.1, .7); m.put(cut('flag', frm=2.7, dur=1.25, pitch=.75, hi=1500, out=.3), 14.62, .35)
    for t, g in ((14.72, .8), (15.12, .9), (15.5, 1)): m.heart(t, g)
    m.put(cut('snowbd', frm=.15, dur=.8), 40 * B, .55); m.slam(16.03, .75); m.put(cut('icebr', dur=1.2, pitch=.75, out=.6), 16.03, .6); m.put(cut('icech1', dur=.9, pitch=.7), 16.05, .45, -.3); m.paws(16.1, 17.4); smash(16.3, 17.5, .28)
    # рывок и преграда
    m.put(cut('flamel', dur=1.1, pitch=.9, out=.6), 16.57, .8); m.whoosh(16.79, 1, 1.1); m.put(cut('woodcr', dur=1.3, pitch=.75, out=.7), 17.8, .6); m.put(cut('icebr', frm=.5, dur=1, pitch=.6), 17.82, .4, .3); m.slam(17.82, .7, False); m.whoosh(18.45, 1, .8, -.4)
    m.paws(18.4, 51 * B); smash(18.5, 20.1, .3); m.slam(18.99, .7, False); m.king(19.4, .7, .8, .78)

def world(m, name, t):
    """Въезд в мир: у каждого свой удар."""
    if name == 'crystal': m.put(cut('glassd', dur=1.2, pitch=.8), t, .55); m.put(cut('icefr', frm=.2, dur=.8), t, .3, .3); m.stomp(t, .8)
    if name == 'desert': m.put(cut('sandimp', dur=.7, pitch=.7), t, .7); m.put(cut('burstdirt', dur=.7), t, .35, -.3); m.stomp(t, .7)
    if name == 'candy': m.put(cut('bubdeep', pitch=.8), t, .9); m.put(cut('elgrowl', frm=1, dur=.5, pitch=1.1), t, .6); m.stomp(t, .6)
    if name == 'lava': m.put(cut('fire5', frm=.25, dur=.9, pitch=1.1, out=.4), t, .7); m.put(cut('rockd', dur=1, pitch=.9), t, .7); m.put(cut('snarl8', dur=.6, pitch=.8), t + .1, .5)
    if name == 'shroom':
        for k, p in enumerate((1, 1.2, .85)): m.put(cut('wolf1', frm=.1, dur=.35, pitch=p), t + .07 * k, .4, .5 * (k - 1))
        m.stomp(t, .7)
    if name == 'space': m.put(cut('magicb', dur=1.2, pitch=.8, out=.6), t, .55); m.put(cut('deep3', dur=1.2, pitch=1.2, out=.7), t, .7)
WORLDS = 'crystal', 'desert', 'candy', 'lava', 'shroom', 'space'

def promo2(m, heard):
    # 40: последняя громкая часть. 67: обрыв, «та-та» и финальный удар на 69.
    B = BEAT; opening(m, heard); m.music(40, 152, 27); m.music(67.35, 298.3 - 69 + 67.35, 6, .5); m.tail(67); m.dull(17.62, 18.25, 500, .2)
    smash = lambda a, b, g: [m.stomp(t, g, .12 * (-1) ** i) for i, t in enumerate(heard('smash')) if a <= t < b]
    m.paws(51 * B, 67 * B, .9); m.whoosh(20.55, 1, .8); smash(20.1, 20.9, .25); smash(20.9, 67 * B, .2)
    for n, b in zip(WORLDS, (53, 55, 56, 57, 59, 60)): world(m, n, b * B)
    # трамплин
    m.whoosh(24.55, 1.1, .85); m.put(cut('snowbd', frm=.15, dur=.6), 24.5, .4); m.whoosh(25.5, 1.2, .6, .3); m.king(25.4, .75, .7, .8); m.slam(26.21, .8, False)
    # финал: музыка встала, йети в воздухе, удар под название
    m.put(cut('whomp6', pitch=.7), 26.6, .5); m.king(26.5, .85, 1.3, .72); m.slam(69 * B, 1.35); m.put(cut('boom1', dur=2.2, pitch=.8, out=1.4), 69 * B, .6); m.put(cut('ice3', frm=1.96, dur=1.2, pitch=.7), 69 * B + .12, .3, .3)

def promo3(m, heard):
    # 40: громкая часть, её протяжный аккорд попадает на поимку (57) и глохнет под тенью Бо. Тишина на лице короля. 63,5: оркестр врывается вслед за Бо, последний удар трека на 70,5, когда встало название.
    B = BEAT; opening(m, lambda what: heard(what, 'promo2')); at = lambda what, k=0: heard(what)[k]; T = heard
    m.music(40, 167, 20.6, .25); m.dull(17.62, 18.25, 500, .2); m.dull(at('shadow_start'), 60.7 * B, 420, 0); m.music(63.5, 291.3, 9.5, .5)
    m.paws(51 * B, 57 * B, .9)
    for i, t in enumerate(T('king_step')): m.stomp(t, .22, .12 * (-1) ** i)
    for k, n in enumerate(WORLDS): world(m, n, at(f'world_{k + 3}'))
    # поймал
    t = at('king_land'); m.whoosh(at('king_leap') + .1, .8, .8); m.slam(t, 1.1); m.put(cut('woodcr', dur=.7, pitch=.9), t, .55, -.2); m.put(cut('bells', frm=.2, dur=.4), t, .25, -.2); m.king(at('king_growl'), .55, .75, .85)
    # тень: два далёких удара, свет ушёл, ветер стих
    for t, g in zip(T('far_thud'), (.8, 1.15)): m.put(cut('deep2', dur=1.1, pitch=1.2, out=.9), t, g); m.put(cut('dino9', dur=.6, pitch=.8, hi=300, out=.4), t, .8 * g); m.put(cut('snowbd', frm=.15, dur=.35), t + .05, .16 * g)
    m.put(cut('wind3', dur=1.25, pitch=.7, hi=700, out=.5), at('shadow_start'), .22)
    # лицо: взгляд, ещё взгляд, глаза, щелчок пастью, глоток
    m.put(cut('snarl1', dur=.22, pitch=1.15), at('king_look_up'), .32); m.whoosh(at('king_double_take'), .45, 1.5); m.put(cut('icefr', frm=.2, dur=.35, pitch=1.3), at('king_bristle'), .22, .2)
    t = at('king_jaw_snap'); m.put(cut('rock1', dur=.18, pitch=1.3), t, .8); m.put(cut('donk7', frm=.81, dur=.14, pitch=.9), t, .6); m.put(cut('bubdeep', dur=.2, pitch=1.7), at('king_gulp'), .75)
    # Бо
    t = at('bo_land'); m.put(cut('flamel', dur=.42, pitch=.7, lo=120, back=True), t, .7, end=True); m.slam(t, 1.5); m.put(cut('boom1', dur=1.6, pitch=.75, out=1.1), t, .7); m.put(cut('thcr', dur=.9, pitch=.8, out=.6), t, .45); m.put(cut('snowbd2', frm=.2, dur=1, pitch=.8, out=.7), t + .02, .5); m.stomp(at('king_body_hit'), .6, .3)
    t = at('bo_roar_start'); d = at('bo_roar_end') - t + .2
    m.put(cut('elroar', dur=d, pitch=.52, out=.3), t, 1); m.put(cut('beast1', dur=d, pitch=.5, out=.3), t, .9); m.put(cut('eltrum', dur=d, pitch=.6, hi=3000, out=.3), t + .02, .4); m.put(cut('wind3', dur=d, pitch=1.1, out=.25), t, .4); m.put(cut('snowbd', frm=.1, dur=.55), at('king_slide_start'), .35, .3)
    m.stomp(at('bo_step'), .9); m.whoosh(at('bo_swing') + .04, 1.2, .8, -.3); t = at('bo_palm_hit'); m.slam(t, 1.25, False); m.put(cut('whhit', dur=.5, pitch=.8), t, .8); m.put(cut('icebr', frm=.5, dur=.6, pitch=1), t, .3, .3); m.put(cut('eltrum', dur=.3, pitch=1.5), at('king_fly'), .5, .3); m.whoosh(at('king_fly') + .1, .7, 1.2, .5)
    # испуг и бегство
    m.slam(at('king_body_hit', 1), .95, False); m.put(cut('snowbd2', frm=1.05, dur=.4, pitch=.8), at('king_furrow_start'), .5); m.put(cut('lunge2', dur=.22, pitch=1.6), at('king_gasp'), .4)
    a, b = at('king_tremble_start'), at('king_tremble_end') - .02; k = 0
    while a < b: m.put(cut('donk7', frm=.81, dur=.035, pitch=1.9, out=.02), a, .42, .2 * (-1) ** k); a += .045; k += 1 # зубы
    for t in T('bo_stomp'): m.slam(t, .85, False)
    m.put(cut('eltrum', dur=.42, pitch=1.75, out=.2), at('king_yelp'), .75); a, b = at('king_spin_start'), at('king_spin_end')
    while a < b: m.put(cut('snowsm', dur=.09, pitch=rng.uniform(1, 1.3)), a, .35, rng.uniform(-.3, .3)); a += .055 # лапы буксуют
    m.stomp(at('king_gallop'), .5)
    for i, t in enumerate(T('king_gallop_far')): m.stomp(t, .12 - .02 * i, .5)
    # название и прощание
    t = at('title_set'); m.slam(t, 1); m.put(cut('ice3', frm=1.96, dur=.9, pitch=.8), t + .05, .25, .3)
    for t in T('bo_pat'): m.put(cut('snowst1', dur=.25, pitch=.8, hi=1500), t, .5); m.put(cut('woodcr', dur=.2, pitch=1.1), t, .2)
    t = at('sled_dash'); m.whoosh(t + .05, .9, 1.1); m.put(cut('bells', frm=.2, dur=1, out=.6), t, .4); m.paws(t, t + .85, 1.6); m.whoosh(at('sled_pass'), .9, 1, -.5)

def finish(m, video, out, fall=.45):
    # ударам освобождается место: музыка приседает под громкими звуками и сразу встаёт
    e = np.abs(m.fx).max(0); b = 512; e = np.repeat([e[i:i + b].max() for i in range(0, m.n, b)], b)[:m.n]; k = int(.07 * SR); e = np.convolve(np.pad(e, k, 'edge'), np.ones(k) / k, 'same')[k:-k]
    y = 1.25 * m.mu / (1 + .5 * e) + .5 * np.tanh(m.fx * .8) / .8; t = int(fall * SR); y[:, -t:] *= np.linspace(1, 0, t) ** 1.2
    f = pathlib.Path(out).with_suffix('.f32'); y.T.astype('f4').tofile(f); src = ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', str(f)]; gain = 0
    for _ in range(8):
        chain = f'volume={gain:.2f}dB,alimiter=limit=0.8:attack=3:release=70:level=0'; log = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *src, '-af', chain + ',ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; I = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', log)[-1])
        if abs(I + 14) < .1: break
        gain += -14 - I
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', video, *src, '-map', '0:v', '-map', '1:a', '-af', chain, '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-ar', str(SR), '-shortest', '-map_metadata', '-1', '-movflags', '+faststart', out], check=True); f.unlink()
    print(out, 'усиление %.1f дБ' % gain, 'LUFS', I, 'пик', re.findall(r'Peak:\s+(-?[\d.]+)', log)[-1])

if __name__ == '__main__':
    video, out = sys.argv[1:3]; which = sys.argv[3] if len(sys.argv) > 3 else 'promo2'
    def heard(what, cut=which): return [e['t'] for e in json.loads((SND.parent / 'trailer' / f'{cut}.events.json').read_text()) if e['what'] == what]
    sec = float(subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'stream=duration', '-of', 'csv=p=0', video], capture_output=True, text=True, check=True).stdout.strip().rstrip(','))
    m = Mix(sec); globals()[which](m, heard); finish(m, video, out)
