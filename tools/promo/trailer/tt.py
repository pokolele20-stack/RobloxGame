"""Монтаж вертикального ролика: CUT=ttchase|ttbo python3 tools/promo/trailer/tt.py <папка кадров> [ширина]. Планы и надписи в tt.mjs, кадры рисует shoot.mjs.
Выходят два файла: <папка>.mp4 с музыкой и <папка>_fx.mp4 только со звуками. Меры в точках 1080×1920; важное держится между 200 и 1500 по высоте и не правее 940."""
import json, os, pathlib, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parents[3]; O = ROOT / 'out/trailer'; sys.path.insert(0, str(pathlib.Path(__file__).parent))
from sound import Mix, cut, faded, finish, BEAT
CUT, NAME, W = os.environ['CUT'], sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1080; H = W * 16 // 9; K = W / 1080; CX = 505
P = json.loads(subprocess.run(['node', '--input-type=module', '-e', '''import { readFileSync } from 'fs'; const m = await import(process.argv[1]), t = await import(process.argv[2]), c = process.env.CUT, tapes = {};
const tape = n => tapes[n] ??= (() => { const L = readFileSync('out/trailer/' + n + '.jsonl', 'utf8').split('\\n').filter(Boolean).map(x => JSON.parse(x)).filter(f => !f.cut), t0 = L[0].t || 0; L.forEach(f => f.t -= t0); return L; })();
const d = []; for (let n = 0; n < m.FRAMES; n++) { const { shot, T0 } = m.frameOf(n), L = tape(shot.clip); let i = L.findIndex(f => f.t >= T0); if (i < 1) i = 1; const a = L[i - 1], b = L[i], k = Math.max(0, Math.min(1, (T0 - a.t) / (b.t - a.t))); d.push(a.z[0] + (b.z[0] - a.z[0]) * k); }
const shots = m.SHOTS.map(s => ({ id: s.id, a: s.a, b: s.b, t: s.t, beats: s.beats, heard: tape(s.clip).flatMap(f => f.t >= s.t[0] && f.t <= s.t[1] ? (f.a || []).map(q => [m.when(s, f.t), q[0]]) : []) }));
console.log(JSON.stringify({ shots, d, frames: m.FRAMES, say: t.TTSAY[c], end: t.TTEND[c] }));''', str(ROOT / 'tools/promo/trailer/shots.mjs'), str(ROOT / 'tools/promo/trailer/tt.mjs')], cwd=ROOT, capture_output=True, text=True, check=True).stdout)
SHOT = {s['id']: s for s in P['shots']}; N = P['frames']; INK = '#22194A'; FONT = os.environ['WEB'] + '/node_modules/@fontsource/fira-sans/files/fira-sans-latin-900-normal.woff'
def at(id, u=0): s = SHOT[id]; return (s['a'] + u * (s['b'] - s['a'])) / 30
def heard(what, *ids): return [t for i in ids for t, n in SHOT[i]['heard'] if n == what]

def plate(lines, back, ink, size):
    """Наклейка игры: сочный цвет, белый кант, тёмный низ. Две строки стоят лесенкой."""
    k = 2; px = round(size * K * k); font = ImageFont.truetype(FONT, px); w = [round(font.getlength(t) + px * .9) for t in lines]; h = round(px * 1.4); m = round(px * .4); gap = round(h * .96); r, e = round(px * .34), round(px * .08)
    im = Image.new('RGBA', (max(w) + 2 * m, gap * (len(w) - 1) + h + 2 * m)); d = ImageDraw.Draw(im); box = [((im.width - x) // 2 + (0 if len(w) == 1 else (-1) ** (i + 1) * round(px * .22)), m + i * gap) for i, x in enumerate(w)]
    for (x, y), q in zip(box, w): d.rounded_rectangle((x - e, y - e, x + q + e, y + h + e + px * .13), r + e, fill=INK)
    for (x, y), q in zip(box, w): d.rounded_rectangle((x, y, x + q, y + h), r, fill='#FFFFFF'); d.rounded_rectangle((x + e, y + e, x + q - e, y + h - e), r - e, fill='#' + back)
    for (x, y), q, t in zip(box, w, lines): d.text((x + q / 2, y + h / 2 + px * .03), t, font=font, fill='#' + ink, anchor='mm')
    return im.resize((im.width // k, im.height // k), Image.LANCZOS)
def letters(text, px):
    font = ImageFont.truetype(FONT, px); out, x = [], 0
    for i, c in enumerate(text):
        w = font.getlength(c); s = px * 2; im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); edge = round(px * .085)
        for dy, f in ((px * .06, INK), (0, '#FFE23D' if i > 6 else '#FFFFFF')): d.text((s / 2, s / 2 + dy), c, font=font, fill=f, anchor='ms', stroke_width=edge, stroke_fill=INK)
        if c != ' ': out.append((im.rotate((4, -3, 2, -4, 3, -2)[(i + 1) % 6], Image.BICUBIC), x + w / 2, (0, -2, 1, -1, 2)[(i + 1) % 5] * px / 60))
        x += w
    return [(im, cx - x / 2, y) for im, cx, y in out]
over = lambda u: 1 + 2.70158 * (u - 1) ** 3 + 1.70158 * (u - 1) ** 2
def paste(im, g, x, y, big=1, turn=0, fade=1):
    if big != 1: g = g.resize((max(1, round(g.width * big)), max(1, round(g.height * big))), Image.BICUBIC)
    if turn: g = g.rotate(turn, Image.BICUBIC, expand=True)
    if fade < 1: g = g.copy(); g.putalpha(g.getchannel('A').point(lambda a: int(a * fade)))
    im.paste(g, (round(x * K - g.width / 2), round(y * K - g.height / 2)), g)

def picture(out):
    say = []
    for lines, c, i, a, z in P['say']:
        size = 104
        while ImageFont.truetype(FONT, size).getlength(max(lines, key=len)) + size * .9 > 850: size -= 2
        say.append((plate(lines, c, i, size), SHOT[a]['a'], SHOT[z]['b'], len(lines)))
    E = P['end']; hang = round(at(E['shot'], E['at']) * 30); title = letters('Race a Yeti', round(154 * K)); roblox = plate(['Roblox'], 'FFFFFF', INK[1:], 84); stop = round(at(E['shot'], E['caught']) * 30) if 'caught' in E else None; memo = {}
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', '30', '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'slow' if W == 1080 else 'fast', '-crf', '17', '-maxrate', '24M', '-bufsize', '36M', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-threads', '2', out], stdin=subprocess.PIPE); last = None
    for n in range(N):
        f = O / NAME / f'{n:05}.jpg'
        if f.exists(): last = Image.open(f).convert('RGB'); last = last if last.size == (W, H) else last.resize((W, H), Image.LANCZOS)
        im = last.copy()
        for g, a, z, rows in say:
            if a <= n < z: # в первом кадре надпись уже стоит: остановка на обложке читается сразу
                u, o = (1 if a == 0 else min(1, (n - a + 1) / 6)), max(0, (n - z + 4) / 4); paste(im, g, CX, (300 if rows == 1 else 345) - 260 * o * o, max(.05, over(u)), 2 * (1 if a % 2 else -1))
        if stop is not None:
            got = n >= stop; text = f"{'Caught at ' if got else ''}{int(P['d'][n]):,} m"
            if text not in memo: memo[text] = plate([text], 'FF4D5E' if got else 'FFFFFF', 'FFFFFF' if got else INK[1:], 84 if got else 92)
            paste(im, memo[text], CX, 1432, 1 if not got else max(.3, over(min(1, (n - stop + 2) / 6))))
        for k, (g, x, y) in enumerate(title):
            q = (n - hang - k * .7) / 7
            if q > 0: u = min(1, q); paste(im, g, CX + x / K, E['y'] + y / K, max(.05, 1.8 - .8 * over(u)), 0, min(1, q * 4))
        if n >= hang + 12: paste(im, roblox, CX, E['y'] + 105, max(.05, over(min(1, (n - hang - 11) / 6))), -2)
        ff.stdin.write(im.tobytes())
    ff.stdin.close(); assert ff.wait() == 0

def wind(m, g):
    """Ветер подо всем роликом: без музыки между ударами не должно быть пустоты."""
    t = 0
    while t < N / 30: m.put(faded(cut('wind3', frm=0, pitch=.35, hi=1400), .5, .5), t - .5, g); t += 1.6
def ttchase(m):
    # Музыка: 208 место без баса, с 224 оркестр гремит. Перелом приходится на вторую упряжку (16). На броске (30) музыка встаёт, ролик рвётся на ударе и сходится с первым кадром.
    wind(m, .16); B = BEAT; e = at('title'); m.music(0, 208, e / B); m.tail(e / B, .45)
    steps = lambda g, *ids: [m.stomp(t, g, .12 * (-1) ** i) for i, t in enumerate(heard('step', *ids)[::2])]
    m.slam(0, .8); m.king(.02, 1.0, 1.2, .76); m.paws(0, at('crush')); steps(.4, 'hook', 'paws', 'rider')
    m.whoosh(at('paws') + .1, .9, .9, -.3); m.put(cut('swing1', pitch=.8), at('paws', .5), .5); m.king(at('rider'), .75, 1, .84); m.whoosh(at('rider', .8), .7, 1.1, .3)
    for t in heard('smash', 'crush', 'leap', 'rider'): m.stomp(t, .5)
    m.whoosh(at('leap', .3), 1, .75); m.heart(at('leap', .4), .7); m.heart(at('leap', .75), .8); t = at('crush', .1); m.slam(t, 1.1); m.put(cut('icebr', dur=1, pitch=.8, out=.5), t, .7); m.put(cut('icech1', dur=.8, pitch=.7), t + .03, .45, -.3)
    t = at('rise'); m.paws(t, at('stack')); m.put(cut('elgrowl', dur=.8, pitch=.6, out=.3), t + .05, .9, .3); m.whoosh(at('rise', .85), .8, .7, .4); t = at('slam', .35); m.slam(t, 1.4); m.put(cut('boom1', dur=1, pitch=.8, out=.7), t, .6); m.put(cut('snowbd2', frm=.2, dur=.8, pitch=.8, out=.6), t, .5)
    m.king(at('reach'), .5, .9, .86); m.put(cut('swing2', pitch=.8), at('reach', .45), .6, .3); t = at('spring', .1); m.king(t, .5, 1.1, .74); m.put(cut('whomp6', pitch=.75), at('stack'), .5, end=True)
    # потом: та же дорога
    t = at('stack'); m.slam(t, .9); m.put(cut('thlion', dur=.9, pitch=.85, out=.4), t, .5); m.put(cut('roar4', dur=.9, pitch=.9, out=.3), t, .8); m.paws(t, e, 1.3); m.whoosh(at('under', .3), 1, .8, -.4); m.put(cut('beast1', dur=.6, pitch=.7, out=.3), at('under', .4), .6)
    m.put(cut('flamel', dur=.8, pitch=.9, out=.4), at('under', .8), .7); t = (heard('smash', 'smash') or [at('smash', .2)])[0]; m.slam(t, .9, False); m.put(cut('icebr', frm=.5, dur=.8, pitch=.7), t, .6, .3)
    t = at('worm'); m.put(cut('sandimp', dur=.6, pitch=.7), t, .8); m.put(cut('sandsl', dur=.6, pitch=.8, out=.2), t + .05, .6); m.put(cut('elgrowl', dur=.5, pitch=.6), at('worm', .4), .8, .3)
    t = at('octo'); m.whoosh(t + .08, .8, .8, .3); t = (heard('crash', 'octo') or [at('octo', .4)])[0]; m.slam(t, 1, False); m.put(cut('bubdeep', pitch=.8), t, .9)
    t = at('hippo'); m.whoosh(t + .1, .7, .7); t = (heard('crash', 'hippo') or [at('hippo', .6)])[0]; m.slam(t, 1.1); m.put(cut('fire5', frm=.25, dur=.5, pitch=.9, out=.3), t, .7)
    t = at('whale'); m.put(cut('magicb', dur=1, pitch=.8, out=.5), t, .4); t = (heard('crash', 'whale') or [at('whale', .6)])[0]; m.slam(t, 1.1, False); m.put(cut('deep3', dur=.9, pitch=1.2, out=.6), t, .7)
    t = at('tail'); m.king(t + .02, .8, 1, .62); m.put(cut('snarl8', dur=.5, pitch=.7), at('tail', .55), .7)
    # бросок: воздух, сердце, удар
    m.put(cut('whomp6', pitch=.7), e, .5); m.put(cut('flag', frm=2.7, dur=1.4, pitch=.75, hi=1500, out=.3), e, .45)
    for k, g in ((.08, .8), (.3, .95), (.52, 1.1)): m.heart(at('title', k), g)
    t = at('title', .82); m.put(cut('flamel', dur=.45, pitch=.7, lo=120, back=True), t, .7, end=True); m.king(t - .45, .7, 1.2, .72); m.slam(t, 1.5); m.put(cut('woodcr', dur=.5, pitch=.9), t, .6, -.2)
def ttbo(m):
    # Поймали без музыки: удар, рёв, тишина и далёкие шаги. Оркестр входит с прыжком Бо (over) с 240, до названия гремит, на рывке саней играет дальше и обрывается встык с первым кадром.
    wind(m, .16); B = BEAT; one = lambda what, id, u=0: (heard(what, id) or [at(id, u)])[0]
    far = lambda t, g: (m.put(cut('deep2', dur=1.1, pitch=1.2, out=.9), t, g), m.put(cut('dino9', dur=.6, pitch=.8, hi=300, out=.4), t, .8 * g), m.put(cut('snowbd', frm=.15, dur=.35), t + .05, .16 * g))
    m.music(at('hands') / B, 236.5, (at('over') - at('hands')) / B, .02); m.level(at('hands'), at('over'), .55); m.music(at('over') / B, 240, N / 30 / B - at('over') / B)
    m.king(0, .8, 1.3, .74); m.whoosh(.12, 1, .8); t = at('maw', .55); m.slam(t, 1.4); m.put(cut('boom1', dur=1.2, pitch=.8, out=.8), t, .6); m.put(cut('woodcr', dur=.7, pitch=.9), t, .6, -.2); m.put(cut('bells', frm=.2, dur=.4), t, .3, -.2)
    m.put(cut('snowst3', frm=.87, dur=.5, pitch=.8), at('pin'), .5); m.put(cut('woodcr', dur=.5, pitch=.7, out=.3), at('pin', .4), .4); m.king(at('growl', .05), .75, 1.05, .84)
    # тишина: ветер, сердце, далёкие шаги
    m.put(cut('wind3', dur=at('far') - at('quake'), pitch=.7, hi=700, out=.5), at('quake'), .3); m.heart(at('quake', .05), .6); far(one('bo_far', 'quake', .4), 1); far(one('bo_far', 'look', .25), 1.3)
    t = at('look', .42); m.put(cut('snarl1', dur=.22, pitch=1.25), t - .1, .4); m.whoosh(t, .45, 1.5); m.put(cut('icefr', frm=.2, dur=.35, pitch=1.3), t + .1, .3, .2); m.put(cut('bubdeep', dur=.2, pitch=1.7), at('look', .8), .8)
    for i, t in enumerate(heard('bo_gallop', 'far', 'hands')): far(t, 1.1 + .2 * i); m.stomp(t, .7 + .2 * i)
    m.put(cut('lunge2', dur=.25, pitch=1.6), at('cower', .1), .5); m.put(cut('eltrum', dur=.4, pitch=1.75, out=.2), at('cower', .35), .6)
    t = at('over'); m.whoosh(t + .1, 1.2, .6); m.put(cut('elroar', dur=.6, pitch=.52, out=.3), t, .7); t = at('nab') + .01; m.put(cut('flamel', dur=.42, pitch=.7, lo=120, back=True), t, .7, end=True); m.slam(t, 1.5); m.put(cut('boom1', dur=1.2, pitch=.75, out=.8), t, .7); m.put(cut('whhit', dur=.5, pitch=.8), t, .8)
    for k in (.15, .5, .85): m.whoosh(at('shake', k), .7, 1.3, .3 if k == .5 else -.3)
    m.put(cut('eltrum', dur=.35, pitch=1.6), at('shake', .2), .6); m.put(cut('eltrum', dur=.4, pitch=1.75, out=.2), at('throw', .1), .7, .3); t = one('bo_fall', 'throw', .6); m.slam(t, 1.3); m.put(cut('snowbd2', frm=.2, dur=.9, pitch=.8, out=.6), t, .6)
    t = at('roar'); m.put(cut('elroar', dur=.8, pitch=.52, out=.3), t, 1); m.put(cut('beast1', dur=.8, pitch=.5, out=.3), t, .9); m.put(cut('eltrum', dur=.7, pitch=.6, hi=3000, out=.3), t + .02, .4)
    m.put(cut('elgrowl', dur=.8, pitch=.55, hi=900, out=.3), at('kind', .02), .8)
    for u in (.35, .6): m.put(cut('snowst1', dur=.25, pitch=.8, hi=1500), at('kind', u), .7); m.put(cut('woodcr', dur=.2, pitch=1.1), at('kind', u), .3)
    t = one('bo_push', 'push', .5); m.put(cut('flamel', dur=1, pitch=1, out=.5), t, .9); m.whoosh(t + .05, 1.1, 1.1); m.put(cut('bells', frm=.2, dur=1, out=.6), t, .4); m.paws(t, N / 30, 2.2); m.slam(at('title', P['end']['at'] + .06), .8, False); m.king(at('again', .02), .9, 1.1, .78); [m.stomp(t, .45) for t in heard('step', 'again')[::2]]; m.put(cut('flamel', dur=.4, pitch=.8, lo=120, back=True), N / 30, .6, end=True)

v = str(O / f'{NAME}.v.mp4'); picture(v)
m = Mix(N / 30); globals()[CUT](m); finish(m, v, str(O / f'{NAME}.mp4'), .03); m.mu[:] = 0; finish(m, v, str(O / f'{NAME}_fx.mp4'), .03); os.remove(v)
