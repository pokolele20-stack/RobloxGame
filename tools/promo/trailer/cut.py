"""Монтаж ролика: python3 tools/promo/trailer/cut.py <папка кадров в out/trailer> [итог] [ширина]. Кадры рисует shoot.mjs, порядок, надписи и звуки в shots.mjs, музыка в score.py.
Если кадры сняты с шагом (черновик), пропущенные повторяют прошлый."""
import json, os, pathlib, re, subprocess, sys
import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parents[3]; sys.path[:0] = [str(ROOT / 'tools/sound'), str(ROOT / 'tools/promo/trailer')]
from dsp import SR, lp, hp, noise, env, osc, glide
from effects import whoosh, thump
from score import score
DIR = ROOT / 'out/trailer' / sys.argv[1]; FILE = ROOT / 'out/trailer' / (sys.argv[2] if len(sys.argv) > 2 else sys.argv[1] + '.mp4'); W = int(sys.argv[3]) if len(sys.argv) > 3 else 1920; H = W * 9 // 16; FPS = 30; TMP = FILE.with_suffix('')
P = json.loads(subprocess.run(['node', '--input-type=module', '-e', '''import { readFileSync } from 'fs'; const m = await import(process.argv[1]); const out = m.SHOTS.map(s => { const L = readFileSync('out/trailer/' + s.clip + '.jsonl', 'utf8').split('\\n').map(x => JSON.parse(x)).filter(f => !f.cut), t0 = L[0].t || 0, a = []; L.forEach((f, i) => { const t = f.t === undefined ? i / 30 : f.t - t0; if (t >= s.t[0] && t <= s.t[1]) for (const q of f.a || []) a.push([m.when(s, t), ...q]); }); return { id: s.id, a: s.a, b: s.b, beats: s.beats, heard: a }; }); console.log(JSON.stringify({ shots: out, say: m.SAY, cues: m.CUES, title: m.TITLE, beat: 60 / m.BPM, frames: m.FRAMES }));''', str(ROOT / 'tools/promo/trailer/shots.mjs')], cwd=ROOT, capture_output=True, text=True, check=True).stdout)
SHOT = {s['id']: s for s in P['shots']}; N = P['frames']; b = 0; AT = {}
for s in P['shots']: AT[s['id']] = b; b += s['beats']
BEATS = b; AT.setdefault('jump1', AT.get('caught')) # во второй копии прыжков нет, перелом музыки на поимке
FONT = os.environ['WEB'] + '/node_modules/@fontsource/fira-sans/files/fira-sans-latin-900-normal.woff'; INK = '#22194A'
TILT, HOP = (-4, 3, -2, 4, -3, 2), (0, -2, 1, -1, 2)

def letters(text, px, color):
    font = ImageFont.truetype(FONT, px); out, x = [], 0
    for i, c in enumerate(text):
        w = font.getlength(c); s = px * 2; im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); edge = round(px * .085)
        for dy, f in ((px * .06, INK), (0, color(i))): d.text((s / 2, s / 2 + dy), c, font=font, fill=f, anchor='ms', stroke_width=edge, stroke_fill=INK)
        if c != ' ': out.append((im.rotate(-TILT[(i + 1) % 6], Image.BICUBIC), x + w / 2, HOP[(i + 1) % 5] * px / 60))
        x += w
    return [(im, cx - x / 2, y) for im, cx, y in out]
def plate(text, back, ink):
    """Плита игры: сочный цвет, белый кант, тёмный низ."""
    k = 3; px = round(78 * W / 1920) * k; font = ImageFont.truetype(FONT, px); w, h = round(font.getlength(text) + px * 1.1), round(px * 1.55); m = round(px * .35); im = Image.new('RGBA', (w + 2 * m, h + 2 * m)); d = ImageDraw.Draw(im); r = round(px * .36); e = round(px * .085)
    d.rounded_rectangle((m - e, m - e + px * .13, m + w + e, m + h + e + px * .13), r + e, fill=INK); d.rounded_rectangle((m - e, m - e, m + w + e, m + h + e), r + e, fill=INK); d.rounded_rectangle((m, m, m + w, m + h), r, fill='#FFFFFF'); d.rounded_rectangle((m + e, m + e, m + w - e, m + h - e), r - e, fill='#' + back)
    d.text((m + w / 2, m + h / 2 + px * .03), text, font=font, fill='#' + ink, anchor='mm'); return im.resize((im.width // k, im.height // k), Image.LANCZOS)
back = lambda u: 1 + 2.70158 * (u - 1) ** 3 + 1.70158 * (u - 1) ** 2 # с перелётом, как в игре
def paste(im, g, x, y, big, turn=0, fade=1):
    g = g.resize((max(1, round(g.width * big)), max(1, round(g.height * big))), Image.BICUBIC)
    if turn: g = g.rotate(turn, Image.BICUBIC, expand=True)
    if fade < 1: g.putalpha(g.getchannel('A').point(lambda a: int(a * fade)))
    im.paste(g, (round(x - g.width / 2), round(y - g.height / 2)), g)

def picture():
    plates = [(plate(t, c, i), SHOT[a]['a'], SHOT[z]['b']) for t, c, i, a, z in P['say']]; s = SHOT[P['title'][0]]; hang = s['a'] + (s['b'] - s['a']) * P['title'][1] - 5; title = letters('Race a Yeti', round(178 * W / 1920), lambda i: '#FFE23D' if i > 6 else '#FFFFFF')
    enc = lambda out, crf: subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'slow' if W == 1920 else 'fast', '-crf', str(crf), *(['-maxrate', '28M', '-bufsize', '40M'] if crf > 12 else []), '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-threads', '2', out], stdin=subprocess.PIPE)
    ff, raw = enc(str(TMP) + '.v.mp4', 16), enc(str(TMP) + '.new.mp4', 10); last = None # вторая без надписей: из неё hatch.sh берёт нетронутые кадры
    for n in range(N):
        f = DIR / f'{n:05}.jpg'
        if f.exists(): last = Image.open(f).convert('RGB'); last = last if last.size == (W, H) else last.resize((W, H), Image.LANCZOS)
        im = last.copy(); raw.stdin.write(im.tobytes())
        for g, a, z in plates:
            if a <= n < z: u, o = min(1, (n - a + 1) / 8), max(0, (n - z + 5) / 5); paste(im, g, W * .5, H * (.855 + .3 * o * o), max(.05, back(u)), 2.5 * (1 if a % 2 else -1), min(1, (n - a + 1) / 2))
        step, drop = P['title'][2:] or (.8, 9)
        for k, (g, x, y) in enumerate(title):
            q = (n - hang - k * step) / drop
            if q > 0: u = min(1, q); paste(im, g, W * .5 + x, H * .84 + y, max(.05, 1.9 - .9 * back(u)), 0, min(1, q * 4))
        ff.stdin.write(im.tobytes())
    for p in (ff, raw): p.stdin.close(); assert p.wait() == 0
    os.replace(str(TMP) + '.new.mp4', str(TMP) + '.clean.mp4')

def load(path): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(path), '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout, 'f4').reshape(-1, 2).T.astype(float)
def sound():
    n = int(N / FPS * SR); fx, air = np.zeros((2, n)), np.zeros((2, n)); clips = {}; beat = P['beat']
    volume = dict((k, float(v)) for k, v in re.findall(r'(\w+) = ([\d.]+)', re.search(r'VOLUME[^{]*{ \[.*?= {(.*?)}', (ROOT / 'src/client/Sound.luau').read_text())[1]))
    def put(to, x, sec, g):
        i = int(sec * SR); x = np.atleast_2d(x)
        if i < 0: x, i = x[:, -i:], 0
        m = min(x.shape[1], n - i); to[:, i:i + max(0, m)] += g * x[:, :max(0, m)]
    def play(name, pitch, loud, sec):
        if name not in clips: clips[name] = load(ROOT / 'out/sound' / f'{name}.mp3')
        x = clips[name]; q = np.arange(0, x.shape[1] - 1, pitch); put(fx, np.stack([np.interp(q, np.arange(x.shape[1]), c) for c in x]), sec, loud * volume.get(name, .7))
    skip = {'roar', 'near', 'egg', 'caught', 'coin', 'crack'}; was = {} # крупные звуки расставлены вручную в CUES, из записи берутся удары, шаги, прыжки
    for s in P['shots']:
        for sec, name, pitch, loud in s['heard']:
            if name in skip or sec - was.get(name, -9) < (.3 if name == 'smash' else .12): continue
            was[name] = sec; play(name, pitch, loud * (.35 if name == 'smash' else .8), sec)
    for id, u, name, pitch, loud in P['cues']: s = SHOT[id]; play(name, pitch, loud, (s['a'] + u * (s['b'] - s['a'])) / FPS)
    # свист на склейках: короткий, упирается в склейку
    for k, s in enumerate(P['shots'][1:]):
        d = .34; w = whoosh(d, [(0, 500), (.75, 5200), (1, 1500)], 1.1, .8); pan = .35 * (-1) ** k; put(air, np.stack([w * (1 - pan), w * (1 + pan)]), s['a'] / FPS - d * .8, .2)
    # замедление: низкий провал
    for id in ('lion1', 'leap1', 'rush2', 'title'): put(air, thump(110, 34, .9, 1.4), SHOT[id]['a'] / FPS + .25, .55)
    x = score(BEATS, AT)[:, :n]; x = np.pad(x, ((0, 0), (0, n - x.shape[1]))) if x.shape[1] < n else x
    loud = np.abs(fx).max(0); b = 1024; e = np.repeat(np.array([loud[i:i + b].max() for i in range(0, n, b)]), b)[:n]; k = int(.1 * SR); e = np.convolve(np.pad(e, (k, k), 'edge'), np.ones(k) / k, 'same')[k:-k]
    y = .95 * x / (1 + .7 * e) + .8 * fx + .8 * air; t = int(.7 * SR); y[:, -t:] *= np.linspace(1, 0, t) ** 1.3; return y
def finish(y):
    raw = pathlib.Path(str(TMP) + '.f32'); y.T.astype('f4').tofile(raw); src = ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', str(raw)]; gain = 0
    for _ in range(6):
        chain = f'volume={gain:.2f}dB,alimiter=limit=0.78:attack=2:release=60:level=0'; log = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *src, '-af', chain + ',ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; I = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', log)[-1])
        if abs(I + 14) < .1: break
        gain += -14 - I
    v = pathlib.Path(str(TMP) + '.v.mp4'); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(v), *src, '-af', chain, '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-ar', '48000', '-shortest', '-map_metadata', '-1', '-movflags', '+faststart', str(FILE)], check=True); raw.unlink(); v.unlink()
    log = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', str(FILE), '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; print(FILE.name, f'{N / FPS:.2f} с', 'LUFS', re.findall(r'I:\s+(-?[\d.]+)', log)[-1], 'пик', re.findall(r'Peak:\s+(-?[\d.]+)', log)[-1])
picture(); finish(sound())
