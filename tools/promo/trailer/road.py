"""Монтаж роликов про трассу и погоню: CUT=villain|duel|gate|five|last python3 tools/promo/trailer/road.py <папка кадров> [ширина].
Планы и надписи в <CUT>.mjs, кадры рисует shoot.mjs, звук пишется здесь же. Выходят <папка>.mp4 с музыкой и <папка>_fx.mp4 только со звуками.
Меры в точках 1080×1920; важное держится между 200 и 1500 по высоте и не правее 940. NOFX=1: быстрый черновик без звука."""
import json, os, pathlib, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parents[3]; O = ROOT / 'out/trailer'; sys.path.insert(0, str(pathlib.Path(__file__).parent))
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import lfilter, resample_poly
from sound import Mix, cut, faded, filt, raw, rng, SR, BEAT
CUT, NAME, W = os.environ['CUT'], sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1080; H = W * 16 // 9; K = W / 1080; CX = 505
P = json.loads(subprocess.run(['node', '--input-type=module', '-e', '''import { readFileSync, existsSync } from 'fs'; const m = await import(process.argv[1]), r = await import(process.argv[2]), c = process.env.CUT, tapes = {};
const tape = n => tapes[n] ??= (() => { const L = readFileSync('out/trailer/' + n + '.jsonl', 'utf8').split('\\n').filter(Boolean).map(x => JSON.parse(x)).filter(f => !f.cut), t0 = L[0].t || 0; L.forEach(f => f.t -= t0); return L; })();
const at = []; for (let n = 0; n < m.FRAMES; n++) at.push(m.frameOf(n).T0);
const shots = m.SHOTS.map(s => ({ id: s.id, a: s.a, b: s.b, t: s.t, heard: tape(s.clip).flatMap(f => f.t >= s.t[0] && f.t <= s.t[1] ? (f.a || []).map(q => [m.when(s, f.t), q[0]]) : []) }));
console.log(JSON.stringify({ shots, at, frames: m.FRAMES, say: r.TT[c].say || [], end: r.TT[c].end }));''', str(ROOT / 'tools/promo/trailer/shots.mjs'), str(ROOT / 'tools/promo/trailer/road.mjs')], cwd=ROOT, stdout=subprocess.PIPE, text=True, check=True).stdout)
SHOT = {s['id']: s for s in P['shots']}; N = P['frames']; INK = '#22194A'; FONT = os.environ['WEB'] + '/node_modules/@fontsource/fira-sans/files/fira-sans-latin-900-normal.woff'
def at(id, u=0): s = SHOT[id]; return (s['a'] + u * (s['b'] - s['a'])) / 30
def when(id, T):
    """Секунда ролика, когда в плане идёт секунда T дубля."""
    s = SHOT[id]; return next((n for n in range(s['a'], s['b']) if P['at'][n] >= T), s['b']) / 30
def heard(what, *ids): return [t for i in ids for t, n in SHOT[i]['heard'] if n == what]

def plate(lines, back='FFFFFF', ink=INK[1:], size=96, tail=False):
    """Наклейка игры: сочный цвет, белый кант, тёмный низ. tail: две точки-мысли под наклейкой."""
    k = 2; px = round(size * K * k); font = ImageFont.truetype(FONT, px); w = [round(font.getlength(t) + px * .9) for t in lines]; h = round(px * 1.4); m = round(px * .4); gap = round(h * .96); r, e = round(px * .34), round(px * .08); low = round(px * .9) if tail else 0
    im = Image.new('RGBA', (max(w) + 2 * m, gap * (len(w) - 1) + h + 2 * m + low)); d = ImageDraw.Draw(im); box = [((im.width - x) // 2 + (0 if len(w) == 1 else (-1) ** (i + 1) * round(px * .22)), m + i * gap) for i, x in enumerate(w)]
    dots = [(im.width * .5, box[-1][1] + h + px * .38, px * .24), (im.width * .5 + px * .35, box[-1][1] + h + px * .86, px * .14)] if tail else []
    for x, y, q in dots: d.ellipse((x - q - e, y - q - e, x + q + e, y + q + e + px * .08), fill=INK)
    for (x, y), q in zip(box, w): d.rounded_rectangle((x - e, y - e, x + q + e, y + h + e + px * .13), r + e, fill=INK)
    for (x, y), q in zip(box, w): d.rounded_rectangle((x, y, x + q, y + h), r, fill='#FFFFFF'); d.rounded_rectangle((x + e, y + e, x + q - e, y + h - e), r - e, fill='#' + back)
    for x, y, q in dots: d.ellipse((x - q, y - q, x + q, y + q), fill='#FFFFFF')
    for (x, y), q, t in zip(box, w, lines): d.text((x + q / 2, y + h / 2 + px * .03), t, font=font, fill='#' + ink, anchor='mm')
    return im.resize((im.width // k, im.height // k), Image.LANCZOS)
def bare(text, size, fill='#FFFFFF', gold=99):
    """Буквы без плашки: толстый тёмный контур. Каждая отдельно, чтобы прыгали по одной."""
    px = round(size * K); font = ImageFont.truetype(FONT, px); out, x = [], 0
    for i, c in enumerate(text):
        w = font.getlength(c); s = px * 2; im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); edge = round(px * .085)
        for dy, f in ((px * .06, INK), (0, '#FFE23D' if i > gold else fill)): d.text((s / 2, s / 2 + dy), c, font=font, fill=f, anchor='ms', stroke_width=edge, stroke_fill=INK)
        if c != ' ': out.append((im.rotate((4, -3, 2, -4, 3, -2)[(i + 1) % 6], Image.BICUBIC), x + w / 2, (0, -2, 1, -1, 2)[(i + 1) % 5] * px / 60))
        x += w
    return [(im, cx - x / 2, y) for im, cx, y in out]
over = lambda u: 1 + 2.70158 * (u - 1) ** 3 + 1.70158 * (u - 1) ** 2
ease = lambda u: (lambda q: q * q * (3 - 2 * q))(max(0, min(1, u)))
def paste(im, g, x, y, big=1, turn=0, fade=1):
    if big != 1: g = g.resize((max(1, round(g.width * big)), max(1, round(g.height * big))), Image.BICUBIC)
    if turn: g = g.rotate(turn, Image.BICUBIC, expand=True)
    if fade < 1: g = g.copy(); g.putalpha(g.getchannel('A').point(lambda a: int(a * fade)))
    im.paste(g, (round(x * K - g.width / 2), round(y * K - g.height / 2)), g)
DRAW = {} # своё поверх кадра: счётчики, цифры

# ---------- 04 duel: полоска гонки. Двое едут к кубку, цифра между ними растёт, после стены тает
def head(skin, glasses):
    s = round(86 * K) * 3; im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); p = lambda *q: [v * s for v in q]
    d.rounded_rectangle(p(.04, .04, .96, .96), s * .26, fill=INK); d.rounded_rectangle(p(.1, .1, .9, .9), s * .2, fill=skin)
    if glasses: d.rounded_rectangle(p(.1, .1, .9, .32), s * .12, fill='#7A2E12'); d.rounded_rectangle(p(.17, .4, .47, .6), s * .05, fill=INK); d.rounded_rectangle(p(.53, .4, .83, .6), s * .05, fill=INK); d.rectangle(p(.12, .4, .88, .45), fill=INK); d.arc(p(.32, .52, .74, .8), 20, 130, fill=INK, width=round(s * .05))
    else: [d.ellipse(p(x - .06, .36, x + .06, .54), fill=INK) for x in (.34, .66)]; d.arc(p(.3, .42, .7, .76), 20, 160, fill=INK, width=round(s * .055))
    return im.resize((s // 3, s // 3), Image.LANCZOS)
def goblet():
    s = round(92 * K) * 3; im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); p = lambda *q: [v * s for v in q]
    for g, f in ((.05, INK), (0, '#FFC229')): w = round(s * (.07 + 2 * g)); d.arc(p(.08 - g, .16 - g, .42 + g, .5 + g), 60, 300, fill=f, width=w); d.arc(p(.58 - g, .16 - g, .92 + g, .5 + g), 240, 120, fill=f, width=w); d.pieslice(p(.22 - g, -.18 - g, .78 + g, .64 + g), -g * 60, 180 + g * 60, fill=f); d.rectangle(p(.45 - g, .6, .55 + g, .8), fill=f); d.rounded_rectangle(p(.3 - g, .78 - g, .7 + g, .9 + g), s * .03, fill=f)
    d.rectangle(p(.22, .23, .78, .3), fill='#FFE88A'); return im.resize((s // 3, s // 3), Image.LANCZOS)
RACE = {}
def duel_bar(im, n):
    t = n / 30; a, z = at('go', .06), at('cup')
    if not a < t < z + .15: return
    if not RACE:
        RACE.update(he=head('#E9A36B', 1), me=head('#F5CD30', 0), cup=goblet())
        k = lambda *q: (np.array([at(i, u) for i, u, _ in q]), np.array([v for *_, v in q]))
        RACE['hx'] = k(('go', .3, 0), ('go', 1, .06), ('wave', 1, .2), ('pose', 1, .4), ('nap', 1, .6), ('bonk', .05, .74), ('cup', 1, .74)); RACE['mx'] = k(('go', .3, 0), ('go', 1, .02), ('hop1', 1, .1), ('hop2', 1, .24), ('look', 1, .4), ('cover', 1, .56), ('pass', .8, .74), ('bye', 1, 1))
        RACE['gap'] = k(('go', .35, 0), ('go', 1, 18), ('wave', .5, 40), ('hop1', 1, 60), ('pose', .6, 90), ('nap', .6, 140), ('look', 1, 152), ('bonk', .05, 152), ('cover', 1, 70), ('pass', .8, 0))
    u = ease((t - a) / .3) * (1 - ease((t - z) / .15)); drop = -170 * (1 - u); y = 235 + drop; x0, x1 = 150, 800; d = ImageDraw.Draw(im); box = lambda a, b, c, e: [v * K for v in (a, b, c, e)]
    hx, mx, gap = [float(np.interp(t, *RACE[q])) for q in ('hx', 'mx', 'gap')]; X = lambda u: x0 + (x1 - x0) * u; out = t > at('bonk', .1)
    d.rounded_rectangle(box(x0 - 22, y - 21, x1 + 30, y + 21), 21 * K, fill=INK); d.rounded_rectangle(box(x0 - 14, y - 13, x1 + 22, y + 13), 13 * K, fill='#FFFFFF')
    if X(hx) > X(mx) + 4: d.rectangle(box(X(mx), y - 13, X(hx), y + 13), fill='#FF7A3D')
    elif X(mx) > X(hx) + 4: d.rectangle(box(X(hx), y - 13, X(mx), y + 13), fill='#FFD52E')
    paste(im, RACE['cup'], x1 + 62, y - 4, 1 + .06 * np.sin(t * 6)); shake = 10 * np.sin(t * 50) * max(0, 1 - (t - at('bonk', .1)) / .5) if out else 0
    paste(im, RACE['he'], X(hx) + shake, y, 1, 90 * ease((t - at('bonk', .1)) / .25) if out else 5 * np.sin(t * 9)); paste(im, RACE['me'], X(mx), y, 1, 4 * np.sin(t * 7))
    if gap >= 1 and t > at('go', .4):
        g = plate([f'{gap:.0f} m'], back='FF7A3D' if not out else 'FFD52E', ink='FFFFFF' if not out else INK[1:], size=54); paste(im, g, max(210, (X(hx) + X(mx)) / 2), y + 78)
DRAW['duel'] = duel_bar

# ---------- 03 gate: полоса скорости на тренировке
def gate_bar(im, n):
    t = n / 30
    for id, a, b in (('t1', 3000, 6200), ('t2', 6200, 10000)):
        if not at(id) + .05 < t < at(id, 1) - .02: continue
        u = (t - at(id)) / (at(id, 1) - at(id)); have = a + (b - a) * min(1, u / .9); share = have / 10000; pop1 = over(min(1, (t - at(id) - .03) / .2)); d = ImageDraw.Draw(im); x0, x1, y, h = 130, 880, 330, 58; full = have >= 9999
        box = lambda p, q, r, s: [v * K for v in (p, q, r, s)]; d.rounded_rectangle(box(x0 - 12, y - h - 12, x1 + 12, y + h + 20), 34 * K, fill=INK); d.rounded_rectangle(box(x0, y - h, x1, y + h), 26 * K, fill='#FFFFFF'); d.rounded_rectangle(box(x0 + 9, y - h + 9, x1 - 9, y + h - 9), 20 * K, fill='#3A2F6B')
        d.rounded_rectangle(box(x0 + 9, y - h + 9, x0 + 9 + max(44, (x1 - x0 - 18) * share), y + h - 9), 20 * K, fill='#5BE34A' if share > .66 else '#FFD52E' if share > .45 else '#FF7A3D')
        d.text((CX * K, y * K), f'Speed {have:,.0f}'.replace(',', ' '), font=ImageFont.truetype(FONT, round(70 * K)), fill='#FFFFFF', anchor='mm', stroke_width=round(8 * K), stroke_fill=INK)
DRAW['gate'] = gate_bar

# ---------- 08 five: счёт бед. Цифра врывается крупно, садится в свой кружок, решённая зеленеет. Шестого кружка никто не ждал
def run5(T):
    """Секунда заезда в секунду ролика: заезд записан двумя кусками, второй начинается с 10.5."""
    return next((when(i, T - (10.5 if i in ('p5', 'p6', 'p7') else 0)) for i in SHOT if SHOT[i]['t'][0] + (10.5 if i in ('p5', 'p6', 'p7') else 0) <= T < SHOT[i]['t'][1] + (10.5 if i in ('p5', 'p6', 'p7') else 0)), N / 30)
FIVE = [(1.3, 2.62, '#2FA8FF'), (3.95, 5.95, '#FF8A2A'), (7.6, 9.75, '#22C7D6'), (11.2, 14.5, '#B06BFF'), (15.45, 17.35, '#FF5A8A'), (22.45, 99, '#FF2E3E')]; BALL = {}
def five_bar(im, n):
    t = n / 30
    if not BALL:
        for i, (a, z, c) in enumerate(FIVE):
            BALL[i] = (run5(a), run5(z) if z < 90 else 1e9, bare(str(i + 1), 470, c)[0][0]); s = round(100 * K) * 3
            for q in 'wait on done'.split():
                g = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(g); p = lambda *v: [x * s for x in v]; d.ellipse(p(.03, .03, .97, .97), fill=INK); d.ellipse(p(.1, .1, .9, .9), fill='#FFFFFF'); d.ellipse(p(.16, .16, .84, .84), fill={'wait': '#8E88B5', 'on': c, 'done': '#3ECF3A'}[q])
                if q == 'done': d.line(p(.31, .53, .45, .67, .7, .37), fill='#FFFFFF', width=round(s * .11), joint='curve')
                else: d.text((s / 2, s * .51), str(i + 1), font=ImageFont.truetype(FONT, round(s * .5)), fill='#FFFFFF', anchor='mm')
                BALL[i, q] = g.resize((s // 3, s // 3), Image.LANCZOS)
    a6 = BALL[5][0]; lift = 340 * ease((t - at(P['end']['shot'], P['end']['at'])) / .25); six = ease((t - a6 - .5) / .3); y = 250 - lift; gap = 136 - 14 * six
    for i in range(6):
        a, z, big = BALL[i]; x = CX + (i - 2 - .5 * six) * gap; FLY = .62; u = t - a
        if i < 5 or u > FLY: g = 'done' if t >= z else 'on' if u >= FLY else 'wait'; k = 1 + .5 * max(0, 1 - (t - z) / .25) if g == 'done' else 1 + .4 * max(0, 1 - (u - FLY) / .2) if g == 'on' else 1; paste(im, BALL[i, g], x, y, k)
        if 0 <= u < FLY:
            v = ease((u - .4) / (FLY - .4)); b = max(.05, 2.1 - 1.1 * over(min(1, u / .16))) * (1 - .84 * v); paste(im, big, 505 + (x - 505) * v, 560 + (y - 560) * v, b, (8 if i % 2 else -8) * (1 - min(1, u / .3)), min(1, u / .05))
DRAW['five'] = five_bar

def picture(out):
    say = []
    for q in P['say']:
        lines = q['t'] if isinstance(q['t'], list) else [q['t']]; size = q.get('size', 104)
        while ImageFont.truetype(FONT, size).getlength(max(lines, key=len)) + size * .9 > 850: size -= 2
        a, z = [round(at(*q[k]) * 30) for k in ('from', 'to')]; say.append((plate(lines, q.get('back', 'FFFFFF'), q.get('ink', INK[1:]), size, q.get('tail', False)), a, z, q.get('y', 300 if len(lines) == 1 else 345), q.get('x', CX)))
    E = P['end']; gone = round(at(*E['off']) * 30) if 'off' in E else 10 ** 6; hang = round(at(E['shot'], E['at']) * 30); shut = round(at(*E['cut']) * 30) if 'cut' in E else 10 ** 6; title = bare('Race a Yeti', E.get('size', 154), gold=6); roblox = plate(['Roblox'], size=84); extra = DRAW.get(CUT)
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', '30', '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'slow' if W == 1080 else 'fast', '-crf', '19', '-maxrate', '9M', '-bufsize', '14M', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-threads', '2', out], stdin=subprocess.PIPE); last = None
    for n in range(N):
        f = O / NAME / f'{n:05}.jpg'
        if f.exists(): last = Image.open(f).convert('RGB'); last = last if last.size == (W, H) else last.resize((W, H), Image.LANCZOS)
        im = last.copy()
        for g, a, z, y, x in say:
            if a <= n < z: u, o = (1 if a == 0 else min(1, (n - a + 1) / 6)), max(0, (n - z + 4) / 4); paste(im, g, x, y - 260 * o * o, max(.05, over(u)), 2 * (1 if a % 2 else -1))
        if extra: extra(im, n)
        for k, (g, x, y) in enumerate(title):
            q = (n - hang - k * .7) / 7
            o = max(0, n - gone - k * .5) / 30 # буквы осыпаются
            v = max(0, 1 - max(0, n - shut) / 5) # или гаснут разом
            if q > 0 and o < .6 and v > 0: u = min(1, q); paste(im, g, CX + x / K, E['y'] + y / K - 260 * o + 3400 * o * o, max(.05, (1.8 - .8 * over(u)) * v), (260 if k % 2 else -220) * o, min(1, q * 4))
        o = max(0, n - gone - 2) / 30
        if n >= hang + 12 and o < .6 and n < shut + 3: paste(im, roblox, CX, E['y'] + 105 - 200 * o + 3400 * o * o, max(.05, over(min(1, (n - hang - 11) / 6))), -2 + 120 * o)
        ff.stdin.write(im.tobytes())
    ff.stdin.close(); assert ff.wait() == 0

# ---------- сведение: −14 LUFS, истинный пик с запасом. Предел смотрит вперёд на 5 мс и меряет пики между отсчётами, поэтому после сжатия они не вылезают
def limit(x, top):
    e = np.abs(resample_poly(x, 4, 1, axis=1)).max(0)[:x.shape[1] * 4].reshape(-1, 4).max(1); g = np.minimum(1, top / (e + 1e-9)); k = int(.005 * SR); g = minimum_filter1d(g, 2 * k + 1)
    a = np.exp(-1 / (.09 * SR)); r = 1 - g; out = np.empty_like(r); y = 0.
    for i, v in enumerate(r): y = v if v > y else y * a; out[i] = y
    return x * uniform_filter1d(1 - out, k)
def finish(m, video, out, fall=.45):
    e = np.abs(m.fx).max(0); b = 512; e = np.repeat([e[i:i + b].max() for i in range(0, m.n, b)], b)[:m.n]; k = int(.07 * SR); e = np.convolve(np.pad(e, k, 'edge'), np.ones(k) / k, 'same')[k:-k]
    y = 1.25 * m.mu / (1 + .5 * e) + .5 * np.tanh(m.fx * .8) / .8; t = int(fall * SR); y[:, -t:] *= np.linspace(1, 0, t) ** 1.2; f = pathlib.Path(out).with_suffix('.f32'); src = ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', str(f)]; gain = 0
    for _ in range(7):
        z = limit(y * 10 ** (gain / 20), 10 ** (-2.6 / 20)); z.T.astype('f4').tofile(f); log = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *src, '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; I = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', log)[-1])
        if abs(I + 14) < .15: break
        gain += -14 - I
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', video, *src, '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-ar', str(SR), '-shortest', '-map_metadata', '-1', '-movflags', '+faststart', out], check=True); f.unlink()
    print(out, 'усиление %.1f дБ' % gain, 'LUFS', I, 'пик', re.findall(r'Peak:\s+(-?[\d.]+)', log)[-1])

# ---------- звук. Каждый ролик на своём треке, кадры стоят на долях 152, трек подгоняется скоростью
def tune(m, name, t, src, dur, rate=1., gain=1., rise=.004, fall=.03):
    x = raw(name); q = src * SR + np.arange(int(dur * SR)) * rate; i = np.arange(x.shape[1]); m.put(faded(np.stack([np.interp(q, i, c, right=0) for c in x]), rise, fall), t, gain, bus=m.mu)
def wind(m, g, a=0, b=None, pitch=.35, hi=1400):
    """Ветер подо всем роликом: без музыки между ударами не должно быть пустоты."""
    t = a; b = b or N / 30
    while t < b: m.put(faded(cut('wind3', frm=0, pitch=pitch, hi=hi), .5, .5), t - .5, g); t += 1.6
def moan(m, t, dur=.8, g=1., pitch=1.): m.put(cut('elgrowl', dur=dur, pitch=.62 * pitch, hi=1500, out=.4), t, .9 * g); m.put(cut('tired2', dur=dur, pitch=.7 * pitch, hi=1800, out=.4), t + .03, .6 * g) # жалобный голос йети
def sigh(m, t, g=1.): m.put(cut('tired2', dur=1.1, pitch=.6, hi=1100, out=.6), t, .8 * g)
def pop(m, t, g=.5, pitch=1.6): m.put(cut('bubdeep', dur=.2, pitch=pitch), t, g)

def villain(m):
    # Рояль с арфой через весь ролик, даже поверх погони: зритель жалеет чудище. Стихает только под поглаживание гнезда и перед последним взглядом.
    wind(m, .16); L = N / 30; tune(m, 'mpiano', 0, 6.2, at('peek', .5), gain=1.7, fall=.5); tune(m, 'mpiano', at('peek', .64), 38, L - at('peek', .64), gain=1.6, rise=.02, fall=.25)
    # кража
    m.put(cut('tired2', dur=1.3, pitch=.5, hi=700, out=.5), .05, .5); m.put(cut('snowst1', dur=.3, pitch=1.2), when('steal', .75), .3); m.put(cut('egg3', frm=.84, dur=.25, pitch=1.2), when('steal', .9), .25)
    for k in range(5): m.put(cut(['snowst1', 'snowst2'][k % 2], dur=.18, pitch=1.35), at('steal', .8) + .24 * k, .28, -.2)
    m.put(cut('tired2', dur=1, pitch=.52, hi=700, out=.4), at('sneak', .3), .4)
    # лапа шарит: три шлепка, на третьем пусто
    for k, u in enumerate((.28, .51, .69)): t = at('pat', u); m.put(cut('snowst2', dur=.25, pitch=.75), t, .55); m.put(cut('dino2', dur=.25, pitch=1.5, out=.2), t, .4); m.put(cut('woodcr', dur=.15, pitch=1.3), t, .15)
    t = at('face', .06); pop(m, t, .7, 1.2); pop(m, t + .07, .5, 1.4); m.put(cut('lunge2', dur=.25, pitch=1.3), t, .45); moan(m, at('face', .45), .9, 1.1)
    m.put(cut('bells', frm=.2, dur=1.1, out=.6), at('far'), .3, .5); m.paws(at('far'), at('go'), .5); m.king(at('go', .1), .7, .7, .9); [m.stomp(t, .5) for t in heard('step', 'go', 'w1', 'r1', 'b1', 'g1')[::2]]
    # стена
    m.paws(at('w1'), at('w1', .8), 1.6); m.whoosh(at('w1', .4), .8, 1.1, .4); t = when('w1', 2.2); m.slam(t, 1.3); m.put(cut('icebr', dur=.8, pitch=.9, out=.4), t, .6); m.put(cut('donk7', frm=.81, dur=.3, pitch=.5), t, .8); m.put(cut('bells', frm=.2, dur=1.2, pitch=1.7, out=.8), at('w2', .2), .16, .3); moan(m, at('w2', .45), .6, .7, 1.2)
    m.put(cut('woodcr', dur=.5, pitch=.7, out=.3), at('w3', .02), .4); t = when('w3', 4.6); m.slam(t, 1.2); m.put(cut('snowbd2', frm=.2, dur=.8, pitch=.8, out=.6), t, .5); moan(m, at('w3', .66), .5, .6, 1.3)
    # трамплин
    m.paws(at('r1'), at('r1', .5), 1.5); m.whoosh(at('r1', .3), 1.1, .8, -.4); t = when('r2', 2.35); m.slam(t, .9); m.put(cut('icebr', dur=1, pitch=.75, out=.5), t, .8); m.put(cut('woodcr', dur=.6, pitch=.8), t, .6); m.put(cut('eltrum', dur=.35, pitch=1.4), t + .08, .5)
    t = when('r2', 2.8); m.slam(t, 1.4, False); m.put(cut('snowbd2', frm=.2, dur=1.3, pitch=.75, out=.9), t, .7); m.put(cut('revsuck', dur=.5, pitch=1.2, hi=1500), at('r3', .2), .15); sigh(m, at('r3', .5), 1.1)
    # колокольчик дразнит, лапа мимо, снег на голову
    m.put(cut('bells', frm=.2, dur=1.7, pitch=1.1, out=.3), at('b1'), .4); m.paws(at('b1'), at('b1', 1), 1.2); moan(m, at('b1', .35), .7, .8, 1.15); t = when('b1', 2.33); m.whoosh(t, 1.1, .9); t = when('b2', 2.5); m.slam(t, .8, False); m.whoosh(t + .1, .8, 1.2, .5)
    t = when('b2', 3.35); m.put(cut('snowbd', frm=.15, dur=.6, pitch=.7), t, .9); m.slam(t, .7, False); m.put(cut('snowst3', frm=.87, dur=.5, pitch=.9), t, .6); m.put(cut('sandsl', dur=.4, pitch=1.2, out=.2), when('b3', 4.2), .35); pop(m, when('b3', 4.42), .7, 1.3); pop(m, when('b3', 4.42) + .06, .5, 1.5)
    # ворота
    m.paws(at('g1'), at('g1', .5), 1.6); m.king(at('g1', .1), .5, .5, .95); t = when('g1', 1.98); m.slam(t, 1.3, False); m.put(cut('woodth', dur=.6, pitch=.7), t, 1); m.put(cut('woodcr', dur=.5, pitch=.7), t, .6); m.put(cut('bells', frm=.2, dur=1.6, pitch=1.1, hi=2500, out=1), at('g2', .25), .12, .4); moan(m, at('g2', .55), .7, .9)
    m.put(cut('woodth', dur=.3, pitch=1.2), when('g3', 4.05), .3); m.put(cut('woodcr', dur=1, pitch=.55, out=.5), when('g3', 4.5), .22); sigh(m, when('g3', 4.55), 1.2)
    # домой
    for t in heard('step', 'home')[::2]: m.stomp(t, .5)
    m.put(cut('wind3', dur=2.2, pitch=.6, hi=900, out=.8), at('home'), .25); m.put(cut('snowbd', frm=.15, dur=.6, pitch=.7), at('lie', .05), .35); sigh(m, when('lie', 1.7), 1.2); m.put(cut('snowst2', dur=.35, pitch=.7), when('lie', 2.5), .4); m.put(cut('egg3', frm=.84, dur=.25, pitch=.9), when('lie', 2.55), .15)
    m.put(cut('tired2', dur=1.2, pitch=.5, hi=700, out=.5), at('peek', .02), .5); t = when('peek', 4.1); m.put(cut('snowsm', dur=.4, pitch=1.2), t, .45); m.put(cut('snowst1', dur=.2, pitch=1.4), t + .35, .35)
    t = when('peek', 6.3); m.put(cut('icefr', frm=.2, dur=.3, pitch=1.3), t, .3); pop(m, t, 1, 1.1); m.king(t + .12, 1.0, .55, .7); m.heart(t + .25, .8); m.heart(t + .75, .9); m.heart(t + 1.2, 1); m.heart(t + 1.6, 1)

def duel(m):
    # Сёрф-гитара: хвастовство. На ударе обрывается, снова вступает, когда наш проезжает мимо.
    wind(m, .13); L = N / 30; hit = when('bonk', 3.7); go = at('pass', .12); tune(m, 'msurf', 0, 12, hit, rate=.9, gain=1.35, fall=.05); tune(m, 'msurf', go, 60, L - go, rate=.9, gain=1.35, fall=.3)
    m.put(cut('snarl1', dur=.5, pitch=.8), .1, .35, .3); [m.whoosh(at('go', u), .7, p, q) for u, p, q in ((.2, 1, .3), (.32, .8, -.3))]; m.put(cut('snowsm', dur=.5, pitch=1.2), at('go', .22), .5)
    for i, g in (('go', 1), ('wave', .9), ('hop1', 1.1), ('pose', .8), ('hop2', 1.1), ('nap', .7), ('look', .9)): m.paws(at(i, .25 if i == 'go' else 0), at(i, 1), g)
    for i, T in (('hop1', 1.5), ('hop2', 5.6)):
        if i == 'hop1': t = when(i, T - .35); m.whoosh(t, 1.2, 1.1); m.slam(when(i, T + .4), .35, False); m.put(cut('icebr', dur=.7, pitch=1.1, out=.4), when(i, T + .66), .8)
    t = when('pose', 4.35); m.whoosh(t, 1.2, .9); m.slam(when('pose', 5.08), .45, False); t = when('nap', 8.25); m.whoosh(t, 1.2, .9); m.slam(when('nap', 8.98), .45, False)
    m.king(at('hop1', .1), .9, .8, .9); m.king(at('hop2', .3), .8, .8, 1); [m.stomp(t, .35) for t in heard('step', 'hop1', 'hop2')[::2]]
    for T in (3.45, 4.07, 4.69): pop(m, when('pose', T), .4, 1.9)
    m.put(cut('tired2', dur=.9, pitch=.75, hi=900, out=.4), at('nap', .15), .5)
    # удар, тишина, очки, тень
    m.whoosh(when('bonk', 3.4), 1.1, .7); m.slam(hit, 1.6); m.put(cut('donk7', frm=.81, dur=.4, pitch=.6), hit, 1); m.put(cut('woodcr', dur=.7, pitch=.8, out=.4), hit, .7); m.put(cut('snowbd2', frm=.2, dur=.9, pitch=.9, out=.6), hit, .5)
    m.put(cut('sandsl', dur=.45, pitch=1.3, out=.3), hit + .5, .4); m.put(cut('snowbd', frm=.15, dur=.5, pitch=.8), when('bonk', 4.75), .8); m.put(cut('glass4', dur=.35, pitch=1.5, out=.2), when('bonk', 4.45), .22); m.put(cut('bells', frm=.2, dur=1, pitch=1.8, out=.7), when('bonk', 4.8), .16)
    m.put(cut('roarlow', dur=1.2, pitch=.75, out=.4), at('loom', .1), .8); m.put(cut('revsuck', dur=.8, pitch=1, hi=1800, out=.05), at('loom', .6), .4); m.put(cut('tired2', dur=.5, pitch=1.5, hi=3000, out=.2), at('cover', .2), .35)
    t = when('cover', 6.75); m.slam(t, 1.2, False); m.put(cut('bubdeep', dur=.6, pitch=.7, out=.4), t, 1.1); m.put(cut('snowbd', frm=.15, dur=.8, pitch=.6, out=.5), t, .8)
    # наш мимо
    m.paws(at('pass', .1), at('bye', 1), 1.1); [m.stomp(t, .55) for t in heard('step', 'pass', 'bye')[::2]]; sigh(m, at('pass', .3), .7); m.whoosh(when('pass', 3.2), 1.2, 1, -.5); m.king(at('bye', .1), .8, .8, .95)
    t = at('cup', .02); m.put(cut('magicb', dur=1.4, out=.7), t, .6); m.put(cut('egg3', frm=.84, dur=.3, pitch=1.1), t, .4); m.heart(t + .1, .8)
    for k in (.12, .5): pop(m, at('cup', k), .5, 1.5)
    pop(m, at('ask', .3), .8, 1.1)
    for T in (3.45, 3.65, 3.85): pop(m, when('nod', T), .45, 1.7)
    m.put(cut('snarl1', dur=.6, pitch=.8), at('again', .15), .5, .4); m.put(cut('dino2', dur=.4, pitch=.9, out=.2), at('again', .45), .5, -.4); m.put(cut('revsuck', dur=.9, pitch=1.1, hi=2500, out=.02), L - .9, .5)

def gate(m):
    # Топот и хлопки гонят до ворот. У ворот тишина: слышно, как дышат. Марш вступает на тренировке, рояль играет про счастливый конец, а его нет.
    wind(m, .16); L = N / 30; R = 114 / 106; hit = when('skid', 2.75); tune(m, 'mstomp', 0, 14, hit, R, 1.5, fall=.04); t0 = at('t1'); end = when('bonk', 4.3); tune(m, 'mstomp', t0, 30, end - t0, R, 1.5, fall=.05); m.level(at('wait'), at('wait', 1), .32); m.level(at('wait2'), at('wait2', 1), .32); tune(m, 'mpiano2', at('calm', .22), 8, at('eyes', .1) - at('calm', .22), 1, .8, .3, .05)
    m.paws(0, at('skid', .1), 1.2); m.king(.05, .9, 1, .9); [m.stomp(t, .5) for t in heard('step', 'run', 'near')[::2]]; m.put(cut('tired2', dur=.4, pitch=1.6, hi=3000, out=.2), at('near', .2), .3)
    m.put(cut('snowbig', dur=1, pitch=1.2, out=.4), at('skid', .02), .8); m.put(cut('sandsl', dur=.7, pitch=.9, out=.3), at('skid', .1), .6); m.slam(hit, 1.1); m.put(cut('woodth', dur=.5, pitch=.8), hit, .9); m.put(cut('woodcr', dur=.5, pitch=.9), hit + .05, .5); m.put(cut('snowbd2', frm=.2, dur=.8, pitch=.9, out=.6), hit + .1, .5)
    # замок, «нет»
    t = when('deer', 3.95); m.put(cut('donk8', dur=.7, pitch=.8, out=.4), t, .8); m.put(cut('bells', frm=.2, dur=1.4, pitch=.7, out=.9), t, .3); m.slam(t, .4, False); m.put(cut('woodcr', dur=.5, pitch=.7), t + .15, .35)
    m.put(cut('elgrowl', dur=.9, pitch=1.25, hi=2400, out=.4), when('deer', 4.4), .7); m.put(cut('revsuck', dur=.35, pitch=1.6, hi=3500), when('deer', 5.9), .3)
    for T in (4.6, 5.0, 5.35, 5.7): m.put(cut('flag', frm=1.05, dur=.3, pitch=1.1, out=.2), when('deer', T), .25)
    # все смотрят друг на друга
    m.put(cut('tired2', dur=1.4, pitch=.55, hi=900, out=.6), at('both', .1), .6); pop(m, at('both', .25), .8, 1.1); m.put(cut('woodcr', dur=.25, pitch=1.2), when('both', 7.95), .35); m.put(cut('tired2', dur=.5, pitch=1.2, hi=1600, out=.3), at('deer2', .25), .4)
    for u in (.35, .5): pop(m, at('deer2', u), .4, 1.9)
    pop(m, at('sit', .05), .9, 1.5); t = when('sit', 10.95); m.slam(t, .6, False); m.put(cut('snowbd', frm=.15, dur=.6, pitch=.7), t, .7); sigh(m, t - .1, 1.2)
    # тренировка и ожидание
    for i in ('t1', 't2'):
        k = 0; a, z = at(i), at(i, 1); step = .3 if i == 't1' else .22
        while a + k * step < z: m.put(cut(['snowst1', 'woodth'][k % 2], dur=.12, pitch=1.6), a + k * step, .4); k += 1
        [pop(m, a + j * (z - a) / 7, .3, 1.2 + .1 * j + (.6 if i == 't2' else 0)) for j in range(7)]
    m.put(cut('egg3', frm=.84, dur=.3, pitch=1.2), at('t2', .9), .6)
    for k in range(5): m.put(cut('snowst2', dur=.18, pitch=.8), when('wait', 1.3 + k * .39), .5)
    sigh(m, when('wait2', 4.9), 1.1)
    # второй заезд
    m.paws(at('back', .2), at('thru', .6), 1.5); m.whoosh(when('back', 2.0), 1.3, .9, .4); moan(m, at('back', .85), .5, .8, 1.3); t = when('crack', 2.95); m.put(cut('icebr', dur=.9, pitch=1.1, out=.4), t, 1); m.put(cut('donk8b', dur=.5, pitch=.9, out=.3), t, .9); m.put(cut('magicb', dur=1.3, out=.7), t, .5); m.slam(t, .6, False); m.put(cut('elgrowl', dur=.6, pitch=1.6, hi=3000, out=.3), t + .25, .5); m.whoosh(when('thru', 3.18), 1.4, 1, -.3)
    m.king(at('thru', .3), .7, .9, .95); t = when('thru', 4.12); m.slam(t, .9, False); m.put(cut('woodth', dur=.5, pitch=.8), t, .8); t = when('bonk', 4.18); m.slam(t, 1.5); m.put(cut('woodth', dur=.6, pitch=.6), t, 1.1); m.put(cut('bells', frm=.2, dur=1.4, pitch=1.5, out=.9), t + .1, .2); moan(m, t + .55, .7, 1); m.put(cut('snowbd', frm=.15, dur=.6, pitch=.7), when('bonk', 4.9), .6)
    m.put(cut('elgrowl', dur=.8, pitch=1.25, hi=2400, out=.4), at('no2', .1), .6); sigh(m, at('no2', .62), 1.2)
    # лес
    m.paws(at('calm'), at('calm', .12), .8); m.put(cut('tired2', dur=1.1, pitch=1.15, hi=2600, out=.6), when('calm', 2.1), .5); t = when('eyes', 4.6); m.put(cut('bubdeep', dur=.5, pitch=.5, out=.3), t, .9); m.put(cut('deep2', dur=2.2, pitch=.7, out=.8), t, .8)
    for k in range(6): m.put(cut('snowst1', dur=.08, pitch=1.8 - .1 * k), at('eyes', .1) + .1 + k * .05, .25)
    m.put(cut('snarl1', dur=1.4, pitch=.6, out=.4), when('eyes', 5.5), .7); [m.heart(when('eyes', T), .7) for T in (5.95, 6.4, 6.8)]; m.put(cut('revsuck', dur=.7, pitch=1, hi=2600, out=.03), at('leap') - .7, .5); m.put(cut('wolf1', dur=.9, pitch=.9, out=.1), at('leap'), 1.1); m.king(at('leap', .05), .6, .9, 1.2); m.whoosh(at('leap', .5), 1.2, .8)

def five(m):
    # Драм-н-бейс с самого взрыва, без вступления. После пятой беды обрывается: дыхание, птицы. На шестой возвращается разгон, он и подводит к первому кадру.
    wind(m, .12); L = N / 30; off = run5(17.5); six, drop = run5(22.45), run5(23.75); tune(m, 'mdnb', 0, 22.07, off, gain=1.45, fall=.25); m.dull(run5(16.2), run5(16.85)); tune(m, 'mdnb', drop, 22.07 - (L - drop), L - drop, gain=1.3, rise=.01, fall=.01)
    for i, (a, z, _) in enumerate(FIVE):
        t = run5(a); m.whoosh(t, 1, 1.2); m.put(cut('donk7', frm=.81, dur=.35, pitch=.7 + .08 * i), t + .1, .7); m.put(cut('bubdeep', dur=.25, pitch=1.1 + .1 * i), t + .6, .5)
        if z < 90: t = run5(z); m.put(cut('egg3', frm=.84, dur=.3, pitch=1 + .08 * i), t, .55); m.put(cut('bells', frm=.2, dur=.7, pitch=1.4 + .1 * i, out=.4), t, .18)
    m.paws(0, run5(9), 1.1); m.paws(run5(9.75), run5(19), 1.1); [m.stomp(run5(q * .42), .6) for q in range(0, 18)]; m.king(run5(.05), .8, .9, .9)
    # 1 стена, 2 морж
    m.whoosh(run5(1.95), 1.1, 1); t = run5(2.57); m.slam(t, 1); m.put(cut('icebr', dur=.8, pitch=1, out=.4), t, .9); m.king(run5(2.8), .5, .7, 1)
    m.put(cut('elroar', dur=.9, pitch=.8, out=.4), run5(4.6), .55, .4); m.whoosh(run5(5.2), 1.2, .7, .4); t = run5(5.48); m.slam(t, 1.5); m.put(cut('snowbd2', frm=.2, dur=1, pitch=.8, out=.6), t, .8); m.put(cut('bubdeep', dur=.6, pitch=.6, out=.4), t, .9); m.king(run5(6.5), .6, .8, .85)
    # 3 обрыв
    m.whoosh(run5(8.15), 1.4, .8); m.put(cut('wind3', dur=1.4, pitch=1.1, out=.4), run5(8.2), .6); t = run5(9.71); m.slam(t, .9, False); m.put(cut('snowbd', frm=.15, dur=.5, pitch=.9), t, .7); moan(m, run5(9.2), .6, .9, 1.1)
    # 4 крот
    m.put(cut('dino2', dur=.7, pitch=.8, out=.3), run5(11.6), .5, .4); m.put(cut('quake2', dur=1.6, pitch=.9, out=.5), run5(12), .7)
    for T, p in ((13.3, .6), (13.72, -.6), (14.14, .6)): t = run5(T); m.slam(t, .9); m.put(cut('burstdirt', dur=.8, pitch=1, out=.4), t, .9, p)
    # 5 волк
    m.put(cut('snarl1', dur=.8, pitch=.7, out=.3), run5(15.4), .7, .3); m.slam(run5(15.95), .8, False); m.put(cut('wolf1', dur=.9, pitch=.95, out=.2), run5(16.15), 1); m.whoosh(run5(16.7), 1.5, .6); t = run5(17.38); m.slam(t, 1.1, False); m.put(cut('snowbd2', frm=.2, dur=.9, pitch=.9, out=.5), t, .6)
    m.put(cut('sandsl', dur=1.2, pitch=.9, out=.5), run5(18.1), .45); m.put(cut('tired2', dur=1.2, pitch=1.15, hi=2600, out=.6), run5(19.9), .75); m.put(cut('snowst1', dur=.2, pitch=1.4), run5(21.2), .25)
    # 6 тень
    m.put(cut('deep2', dur=1.6, pitch=.6, out=.5), six - .1, 1); m.put(cut('wind3', dur=1.3, pitch=.7, out=.2), six, .7); [m.heart(run5(T), .9) for T in (22.75, 23.15)]; m.put(cut('tired2', dur=.35, pitch=1.6, hi=3000, out=.15), run5(23.0), .4); m.put(cut('revsuck', dur=.6, pitch=1, out=.02), drop - .6, .6)
    m.slam(drop, 1.7); m.put(cut('burstdirt', dur=1, pitch=.7, out=.5), drop, 1); m.king(run5(24.5), .9, 1.1, .8)

def wind_down(m, name, t, src, dur, a, b, gain, fall=.05):
    """Шкатулка, у которой кончается завод: скорость плывёт от a к b."""
    x = raw(name); n = int(dur * SR); q = src * SR + np.cumsum(a + (b - a) * np.linspace(0, 1, n) ** 1.6); i = np.arange(x.shape[1]); m.put(faded(np.stack([np.interp(q, i, c, right=0) for c in x]), .01, fall), t, gain, bus=m.mu)
def last(m):
    # Музыкальная шкатулка. Гаснут звёзды, и у неё кончается завод. Дальше только гул, шаги и дыхание. Дома она играет снова, пока небо не моргнёт.
    L = N / 30; wind(m, .1, 0, None, .28, 900); row = at('row', .12); tune(m, 'mbox', 0, 3, row, gain=1.5, fall=.01); wind_down(m, 'mbox', row, 3 + row, at('row', .95) - row, 1, .38, 1.5, .15)
    a, z = at('row', .8), at('jump', .7); t = a
    while t < z: m.put(faded(cut('mdrone', dur=5, pitch=.8, out=.1), .8, .8) if t + 4 < z else faded(cut('mdrone', dur=max(1, z - t), pitch=.8, out=.1), .4, .1), t, .75); t += 4.2
    m.paws(0, at('lamp', 0), .45); m.put(cut('sandsl', dur=1.4, pitch=.7, hi=1500, out=.8), .1, .18)
    for u in (.1, .45, .8): m.put(cut('woodcr', dur=.3, pitch=1.4, hi=2500), at('hum', u), .16)
    t = when('star', 6); m.put(cut('glass4', dur=.3, pitch=1.7, out=.25), t, .35); m.put(cut('bells', frm=.2, dur=1.2, pitch=2.1, out=1), t + .3, .4); m.put(cut('tired2', dur=.7, pitch=1.3, hi=2000, out=.3), at('ears', .1), .45)
    for i in range(9): t = at('row', .12 + .8 * (i + .1) / 10.5); m.put(cut('bells', frm=.2, dur=.7, pitch=2.2 - .13 * i, out=.6), t, .34, -.6 + .15 * i); m.put(cut('swh38', dur=.2, pitch=2 - .1 * i, out=.15), t, .3)
    # толчки, громада встаёт
    for i, T, g in (('lamp', 10.6, .8), ('lamp', 11.9, 1.1), ('half', .35, 1.1), ('half', .95, 1.2), ('half', 1.55, 1.3)): t = when(i, T); m.stomp(t, 1.5 * g); m.put(cut('deep3', dur=1.2, pitch=.7, out=.6), t, .8 * g); m.put(cut('woodcr', dur=.5, pitch=.8, out=.3), t + .1, .35); m.put(cut('bells', frm=.2, dur=.5, pitch=.8, hi=2000, out=.4), t + .15, .16)
    m.put(cut('quake2', dur=2.6, pitch=.6, out=.8), at('half', .02), .8); m.put(cut('roarlow', dur=2, pitch=.5, hi=700, out=.8), at('eyes', .02), .6)
    for u in (.36, .76): t = at('eyes', u) - .06; pop(m, t, .9, .7); pop(m, t + .12, .7, .9)
    [m.heart(at('eyes', u), .95) for u in (.16, .3, .5, .64, .88)]; m.put(cut('tired2', dur=.4, pitch=1.6, hi=3000, out=.15), at('eyes', .84), .35)
    m.put(cut('revsuck', dur=.9, pitch=.7, out=.03), at('rise', .02), .7); m.put(cut('roarlow2', dur=1.6, pitch=.6, out=.6), at('rise', .25), 1); t = when('rise', 6.7); m.king(t, 1.1, 1.5, .55); m.put(cut('elroar', dur=1.4, pitch=.6, out=.5), t, 1.2); m.slam(t, 1)
    # рывок, шаги, свет
    m.whoosh(at('dash', .05), 1.5, .8); m.paws(at('dash', .1), at('jump', .8), 1.4)
    for k in range(9): t = when('dash', .5 + .42 * k) if k < 2 else when('legs', .5 + .42 * k) if k < 6 else when('gap', .5 + .42 * k); m.stomp(t, 1.5, .4 if k % 2 else -.4); m.put(cut('rockd', dur=.7, pitch=.7, out=.4), t, .55, .4 if k % 2 else -.4)
    for u in (.2, .55, .9): m.whoosh(at('legs', u), 1.1, .6, .6 if u == .55 else -.6)
    m.put(cut('swing2', dur=.8, pitch=.5, out=.4), at('gap', .5), .8); m.king(at('gap', .7), .6, 1, .6)
    for i in ('light', 'jaws', 'jump'):
        a, z = at(i), at(i, .9)
        while a < z: m.stomp(a, 1.2); a += .4
    m.put(cut('magicb', dur=1.4, pitch=.8, out=.6), at('light', .1), .4); m.king(at('jaws', .1), 1, 1.4, .6); m.put(cut('revsuck', dur=1.1, pitch=1, out=.02), at('jump', 1) - 1.1, .8); m.put(cut('magicb', dur=1.8, out=1), at('jump', .75), .8)
    # дома
    t = at('home', .3); m.put(cut('bubdeep', dur=.4, pitch=1.2, out=.3), when('home', 1.35), .8); m.put(cut('sandsl', dur=1.2, pitch=.9, out=.8), at('home', .1), .4); m.put(cut('tired2', dur=1.2, pitch=1.15, hi=2600, out=.6), at('up', .02), .8)
    b = when('blink', 9.0); t0 = at('home', .55); tune(m, 'mbox', t0, 3, when('blink', 8.05) - t0, gain=1.35, rise=.3, fall=.02); t = when('blink', 8.05); pop(m, t, .7, 1.5); pop(m, t + .13, .5, 1.8); tune(m, 'mbox', t + .45, 3 + t + .45 - t0, b - t - .45, gain=1.35, fall=.01)
    for k in range(7): pop(m, b + .02 * k, .8, .6 + .13 * k); pop(m, b + .2 + .02 * k, .6, .9 + .13 * k)
    m.put(cut('deep2', dur=1.8, pitch=.5, out=.3), b, 1.2); m.put(cut('tired2', dur=.4, pitch=1.6, hi=3000, out=.15), b + .35, .5); m.heart(b + .6, 1); m.put(cut('revsuck', dur=.7, pitch=.8, out=.01), L - .72, .8)

if __name__ == '__main__':
    if os.environ.get('NOFX'): picture(str(O / f'{NAME}.mp4')); sys.exit()
    v = str(O / f'{NAME}.v.mp4')
    if not os.environ.get('SNDONLY') or not os.path.exists(v): picture(v)
    m = Mix(N / 30); globals()[CUT](m); finish(m, v, str(O / f'{NAME}.mp4'), .03); m.mu[:] = 0; finish(m, v, str(O / f'{NAME}_fx.mp4'), .03)
