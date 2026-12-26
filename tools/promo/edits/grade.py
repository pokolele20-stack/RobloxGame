#!/usr/bin/env python3
"""Обработка эдитов: почти чёрно-белое, жёсткий контраст, свечение белого, зерно, мягкие края, толчок и смаз на доли, хлыст на склейках.
grade.py <папка кадров> <куда> [--cut edance] [--frames 0-10,40] [--plain] : кадры NNNNN.jpg -> NNNNN.jpg"""
import argparse, json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, uniform_filter1d
DROP, BEAT, FPS = 3.0716, .38706, 30
WEB = os.environ.get('WEB', '')

def curve(x, lo, hi, g=1.0):
    u = np.clip((x - lo) / (hi - lo), 0, 1) ** g
    return u * u * (3 - 2 * u) * .75 + u * .25

def tone(im, lo=.10, hi=.70, g=1.0, col=.16, mix=(.32, .44, .24), sat=0):
    """im 0..1 rgb -> почти ч/б"""
    L = im @ np.array(mix, np.float32); C = im - L[..., None]
    if sat: L = L + sat * np.clip(im.max(-1) - im.min(-1) - .3, 0, 1)      # цветная одежда игрока светлее тёмного зверя
    t = curve(L, lo, hi, g)
    warm = np.clip(im[..., 0] - np.maximum(im[..., 1], im[..., 2]), 0, 1); green = np.clip(im[..., 1] - np.maximum(im[..., 0], im[..., 2]), 0, 1)
    k = col * (.35 + 3.2 * warm + 1.6 * green)                       # грязный бордовый и серо-зелёный остаются, синева почти уходит
    k *= np.clip(t * 4, 0, 1) * np.clip((1.06 - t) * 4, 0, 1)
    return np.clip(t[..., None] + C * k[..., None], 0, 1)

def glow(im, S, k=.5):
    """мягкое свечение вокруг белого, S = ширина / 1080"""
    h = np.clip(im.mean(2) - .72, 0, 1) / .28; q = max(1, int(4 * S)); d = h[::q, ::q]
    a = gaussian_filter(d, 9 * S / q) * .55 + gaussian_filter(d, 34 * S / q) * .5
    a = np.asarray(Image.fromarray(a.astype(np.float32)).resize((im.shape[1], im.shape[0]), Image.BICUBIC))
    return 1 - (1 - im) * (1 - np.clip(a * k, 0, 1))[..., None]

def floor(im, y0):
    """пол ниже сцены уходит в черноту, как на образце"""
    if not y0: return im
    y = np.arange(im.shape[0], dtype=np.float32) / im.shape[0]; return im * (1 - .985 * np.clip((y - y0 + .05) / .07, 0, 1))[:, None, None]

def edges(im, S, soft=1.0, vig=.55):
    H, W = im.shape[:2]; y, x = np.mgrid[0:H, 0:W].astype(np.float32); u, v = (x / W - .5) * 2, (y / H - .5) * 2
    r = np.clip((np.maximum(np.abs(u) ** 2.6, np.abs(v) ** 5) * 1.0 + .25 * (u * u + v * v) - .62) / .6, 0, 1)
    q = max(1, int(3 * S)); b = np.stack([gaussian_filter(im[::q, ::q, c], 9 * S * soft / q) for c in range(3)], 2)
    b = np.stack([np.asarray(Image.fromarray(b[..., c].astype(np.float32)).resize((W, H), Image.BICUBIC)) for c in range(3)], 2)
    im = im + (b - im) * (r * .9)[..., None]
    return im * (1 - vig * np.clip((u * u * .55 + v * v * .6) - .42, 0, 1) ** 1.2)[..., None]

def grain(im, n, S, k=.035):
    r = np.random.default_rng(n * 7 + 1); H, W = im.shape[:2]; q = max(1., 1.6 * S); g = r.normal(0, 1, (int(H / q) + 1, int(W / q) + 1)).astype(np.float32)
    g = np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC)); L = im.mean(2); return np.clip(im + (g * k * (.35 + 1.3 * L * (1.15 - L) * 2))[..., None], 0, 1)

def look(im, n, S, o):
    im = tone(im, o.get('lo', .10), o.get('hi', .70), o.get('g', 1.), o.get('col', .16), o.get('mix', (.32, .44, .24)), o.get('sat', 0)); im = floor(im, o.get('floor')); im = glow(im, S, o.get('glow', .5)); im = edges(im, S, vig=o.get('vig', .55)); return grain(im, n, S, o.get('grain', .035))

# ---------- монтаж: толчок и смаз на доли, хлыст на склейках, вспышка, слова
CUTS = [92, 124, 162, 185, 218, 256, 279, 312, 350, 373, 406, 444]
def beat(n): return (n / FPS - DROP) / BEAT
def warp(im, z=1., dx=0., dy=0., rot=0.):
    """увеличение z вокруг центра и сдвиг в долях кадра"""
    H, W = im.shape[:2]; c, s = math.cos(rot) / z, math.sin(rot) / z; cx, cy = W / 2, H * .5; a, b, d, e = c, s, -s, c
    P = Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)); x0 = cx - a * (cx + dx * W) - b * (cy + dy * H); y0 = cy - d * (cx + dx * W) - e * (cy + dy * H)
    return np.asarray(P.transform((W, H), Image.AFFINE, (a, b, x0, d, e, y0), Image.BICUBIC), np.float32) / 255
def push(n, shots):
    """толчок кадра на долю: (увеличение, сила радиального смаза, сдвиг, боковой хлыст)"""
    b = beat(n); z, sm, dy, dx, wh = 1., 0., 0., 0., 0.
    if 0 <= b < 30.25:
        q = (b % 1) * BEAT * FPS; k = 1. if int(b) % 2 == 0 else .7; z += .04 * k * math.exp(-q / 3.2); sm = .05 * k * math.exp(-q / 1.5); dy = .010 * k * math.exp(-q / 3) * math.cos(q * 1.9)
        h = ((b + .5) % 1) * BEAT * FPS; z += .018 * math.exp(-h / 2.5)
    for i, c in enumerate(c for c in shots if c > 92):
        s = 1 if i % 2 else -1
        if c <= n < c + 4: u = (n - c) / 4; wh = .16 * (1 - u) ** 2; dx = s * .11 * (1 - u) ** 2.2
        elif c - 2 <= n < c: u = (n - c + 3) / 3; wh = .14 * u; dx = -s * .07 * u ** 2
    return z, sm, dx, dy, wh
def smear(im, k, axis):
    """смаз: боковой (axis x, k доля ширины) или от центра (axis z, k доля увеличения)"""
    if k < .004: return im
    if axis == 'x': return uniform_filter1d(uniform_filter1d(im, max(1, int(k * im.shape[1])), axis=1, mode='nearest'), max(1, int(k * .5 * im.shape[1])), axis=1, mode='nearest')
    m = 7; return sum(warp(im, 1 + k * i / (m - 1)) for i in range(m)) / m
_f = {}
def font(px, name='/usr/share/fonts/opentype/inter/InterDisplay-Black.otf'): return _f.setdefault((px, name), ImageFont.truetype(name, px))
def plate(W, H, text, px, y, wide=1.22, tilt=0, fill=(255, 255, 255), shadow=1., pad=0, box=None):
    """слово: широкие жирные буквы, чёрная обводка и мягкая чёрная тень. Возвращает цвет и прозрачность"""
    S = W / 1080; f = font(int(px * S)); l, t, r, b = f.getbbox(text); w, h = r - l, b - t; m = int(60 * S); a = Image.new('L', (w + 2 * m, h + 2 * m)); ImageDraw.Draw(a).text((m - l, m - t), text, 255, f)
    a = a.resize((int(a.width * wide), a.height), Image.LANCZOS)
    if a.width - 2 * m * wide > W * .76: k = W * .76 / (a.width - 2 * m * wide); a = a.resize((int(a.width * k), int(a.height * k)), Image.LANCZOS)
    if tilt: a = a.rotate(tilt, Image.BICUBIC, expand=True)
    L = Image.new('L', (W, H)); L.paste(a, ((W - a.width) // 2, int(y * H - a.height / 2))); A = np.asarray(L, np.float32) / 255
    from scipy.ndimage import maximum_filter
    q = max(1, int(3 * S)); e = np.asarray(Image.fromarray(maximum_filter(A[::q, ::q], int(18 * S / q) * 2 + 1)).resize((W, H), Image.BICUBIC)); g = np.clip(gaussian_filter(e[::q, ::q], 9 * S / q) * 1.5, 0, 1); g = np.asarray(Image.fromarray(g.astype(np.float32)).resize((W, H), Image.BICUBIC))
    return A, np.clip(np.roll(g, int(7 * S), 0), 0, 1) * .94 * shadow
def word(im, text, age, px=150, y=.715, left=9):
    """слово вбивается за 3 кадра: крупнее, потом отдача"""
    H, W = im.shape[:2]; k = 1 + .55 * math.exp(-age / .9) - .05 * math.exp(-age / 3) * math.sin(age * 1.1); A, G = plate(W, H, text, px * k, y, tilt=2.2 * math.exp(-age / 2)); o = min(1, .55 + age * .3)
    im = im * (1 - G * o)[..., None]; return im * (1 - A * o)[..., None] + (A * o)[..., None] * .985
def post(raw, n, S, o, E, shots):
    """готовый кадр: свет и цвет, толчок, смаз, вспышка, слова"""
    H, W = raw.shape[:2]; b = beat(n); z, sm, dx, dy, wh = push(n, shots); im = tone(raw, o.get('lo', .10), o.get('hi', .70), o.get('g', 1.), o.get('col', .16), o.get('mix', (.32, .44, .24)), o.get('sat', 0)); im = floor(im, o.get('floor'))
    if n >= 475: im = im * max(0., .5 - (n - 475) * .05)
    if z > 1.0005 or dx or dy: im = warp(im, z + abs(dx) * 2.2, dx, dy)
    im = smear(im, sm, 'z'); im = smear(im, wh, 'x'); im = glow(im, S, o.get('glow', .5) + (.35 * math.exp(-(b % 1) * 5) if 0 <= b < 30.25 else 0)); im = edges(im, S, vig=o.get('vig', .55))
    if 0 <= n - 92 < 7: f = [1, .78, .5, .3, .17, .08, .03][n - 92]; im = im + (1 - im) * f
    if n == 91: im = im * .1
    for b0, t, b1 in E.get('words', []) + E.get('joke', []):
        if b0 <= b < b1: im = word(im, t, (b - b0) * BEAT * FPS)
    if E.get('sign') and 1 <= n - 92 < 13: im = sign(im, E['sign'], n - 92, E.get('signy', .36))
    if n >= 479: im = title(im, n - 479)
    return grain(im, n, S, o.get('grain', .035))
def sign(im, text, age, y, hold=8):
    """табличка на лице: бумага с бордовыми буквами, сквозь неё чуть видны глаза и зубы; держится hold кадров и срывается вбок-вверх со смазом"""
    H, W = im.shape[:2]; S = W / 1080; u = max(0, age - hold) / 5; k = 1 + .5 * math.exp(-age / 1.1) + .25 * u; f = font(int(170 * S)); l, t, r, b = f.getbbox(text); w, h = r - l, b - t; p = int(56 * S)
    T = Image.new('RGBA', (w + 2 * p, h + 2 * p), (232, 228, 222, 235)); ImageDraw.Draw(T).text((p - l, p - t), text, (104, 18, 30, 255), f); ww = min(W * .76, T.width * 1.12) * k
    T = T.resize((int(ww), int(T.height * ww / T.width * 1.25)), Image.LANCZOS).rotate(-3 + 3 * math.exp(-age / 2) - 38 * u ** 1.3, Image.BICUBIC, expand=True)
    L = Image.new('RGBA', (W, H)); L.paste(T, (int((W - T.width) / 2 + W * .75 * u ** 1.6), int(y * H - T.height / 2 - H * .34 * u ** 1.3))); a = np.asarray(L, np.float32) / 255
    if u: a = smear(a, .10 * u + .03, 'x')
    A = a[..., 3:] * min(1, age / 1.2) * .9; hot = np.clip((im.mean(2, keepdims=True) - .8) * 4, 0, 1) * .35; return im * (1 - A * (1 - hot)) + a[..., :3] * A * (1 - hot)
def title(im, age):
    H, W = im.shape[:2]; o = min(1, age / 2); k = 1 + .5 * math.exp(-age / 1.1); im = im * (1 - .5 * o)
    for t, px, y in [('RACE', 250, .40), ('A YETI', 250, .53)]:
        A, G = plate(W, H, t, px * k, y); im = im * (1 - G * o)[..., None]; im = im * (1 - A * o)[..., None] + (A * o)[..., None]
    if age > 6: A, G = plate(W, H, 'on Roblox', 84, .64, wide=1.1); q = min(1, (age - 6) / 3); im = im * (1 - A * q)[..., None] + (A * q)[..., None] * .86
    return im

def load(p): return np.asarray(Image.open(p).convert('RGB'), np.float32) / 255
def save(im, p): Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).save(p, quality=95)
def script(cut):
    if not cut: return {'shots': []}
    import subprocess
    return json.loads(subprocess.run(['node', '--input-type=module', '-e', "const m = await import(process.cwd() + '/tools/promo/trailer/shots.mjs'), o = await import(process.cwd() + '/tools/promo/trailer/' + process.env.CUT + '.mjs'); console.log(JSON.stringify({ shots: m.SHOTS.map(s => ({ id: s.id, a: s.a, b: s.b, g: s.g || {} })), edit: o.EDIT || {} }))"], env={**os.environ, 'CUT': cut}, capture_output=True, text=True, check=True).stdout)
def shot(plan, n): return next((s for s in plan['shots'] if s['a'] <= n < s['b']), {})
if __name__ == '__main__':
    a = argparse.ArgumentParser(); a.add_argument('src'); a.add_argument('dst'); a.add_argument('--cut', default=''); a.add_argument('--plain', action='store_true'); a.add_argument('--o', default='{}'); q = a.parse_args(); plan = script(q.cut); os.makedirs(q.dst, exist_ok=True)
    for f in sorted(os.listdir(q.src)):
        if f.endswith('.jpg'): im = load(f'{q.src}/{f}'); n = int(f[:5]); o = {**shot(plan, n).get('g', {}), **json.loads(q.o)}; S = im.shape[1] / 1080; save(post(im, n, S, o, plan['edit'], [s['a'] for s in plan['shots']]) if plan['shots'] and not q.plain else look(im, n, S, o), f'{q.dst}/{f}')
