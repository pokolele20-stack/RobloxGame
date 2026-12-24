"""Монтаж вертикального ролика: python3 tools/promo/trailer/pets.py <tt1|tt2|bunny и другие ролики со своим файлом> <папка кадров в out/trailer> <ширина> [итог]
Кадры рисует shoot.mjs (CUT=tt1), планы и надписи в pets.mjs, звук в pets_sound.py. Выходят два файла: <итог>.mp4 с музыкой и <итог>_fx.mp4 только с ударами и голосами."""
import json, os, pathlib, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parents[3]; CUT, DIR, W = sys.argv[1], ROOT / 'out/trailer' / sys.argv[2], int(sys.argv[3]); H = W * 16 // 9; OUT = ROOT / 'out/trailer' / (sys.argv[4] if len(sys.argv) > 4 else sys.argv[2])
P = json.loads(subprocess.run(['node', '--input-type=module', '-e', 'const m = await import(process.argv[1]), t = await import(process.argv[1].replace("shots.mjs", "pets.mjs")); console.log(JSON.stringify({ shots: m.SHOTS.map(s => ({ id: s.id, clip: s.clip, a: s.a, b: s.b })), say: t.TT[process.env.CUT]?.say ?? m.TEXT, cover: m.COVER, T: [...Array(m.FRAMES).keys()].map(n => +m.frameOf(n).T0.toFixed(4)), frames: m.FRAMES, fps: m.FPS }))', str(ROOT / 'tools/promo/trailer/shots.mjs')], env={**os.environ, 'CUT': CUT}, capture_output=True, text=True, check=True).stdout)
FPS, N, SHOT = P['fps'], P['frames'], {s['id']: s for s in P['shots']}
FONT = os.environ['WEB'] + '/node_modules/@fontsource/fira-sans/files/fira-sans-latin-900-normal.woff'; INK, SS = '#22194A', 2
U = W / 1080 # все размеры ниже в точках готового кадра 1080×1920

def words(text, px, color, tilt=True):
    """Буквы наклейки: обводка чернилами, тень вниз, каждая чуть повёрнута, как в названии игры."""
    px = round(px * U * SS); f = ImageFont.truetype(FONT, px); edge = round(px * .1); w = round(f.getlength(text)); im = Image.new('RGBA', (w + px, round(px * 1.7))); x = px / 2; T = (-4, 3, -2, 4, -3, 2)
    glyphs = []
    for i, c in enumerate(text):
        g = f.getlength(c); s = px * 2; cell = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(cell)
        for dy, fill in ((px * .07, INK), (0, color(i))): d.text((s / 2, s / 2 + px * .35 + dy), c, font=f, fill=fill, anchor='ms', stroke_width=edge, stroke_fill=INK)
        glyphs.append((cell.rotate(-T[i % 6] if tilt else 0, Image.BICUBIC), x + g / 2)); x += g
    for g, cx in glyphs: im.alpha_composite(g, (max(0, round(cx - g.width / 2)), 0), (max(0, -round(cx - g.width / 2)), round(g.height / 2 - im.height / 2)) + (g.width, round(g.height / 2 + im.height / 2)))
    return im.resize((im.width // SS, im.height // SS), Image.LANCZOS)
def plate(text, back, ink, px):
    """Плита игры: сочный цвет, белый кант, тёмный низ."""
    k = 3; px = round(px * U * k); f = ImageFont.truetype(FONT, px); w, h = round(f.getlength(text) + px * 1.0), round(px * 1.5); m = round(px * .35); im = Image.new('RGBA', (w + 2 * m, h + 2 * m)); d = ImageDraw.Draw(im); r = round(px * .36); e = round(px * .09)
    d.rounded_rectangle((m - e, m - e + px * .13, m + w + e, m + h + e + px * .13), r + e, fill=INK); d.rounded_rectangle((m - e, m - e, m + w + e, m + h + e), r + e, fill=INK); d.rounded_rectangle((m, m, m + w, m + h), r, fill='#FFFFFF'); d.rounded_rectangle((m + e, m + e, m + w - e, m + h - e), r - e, fill='#' + back)
    d.text((m + w / 2, m + h / 2 + px * .03), text, font=f, fill='#' + ink, anchor='mm'); return im.resize((im.width // k, im.height // k), Image.LANCZOS)
back = lambda u: 1 + 2.70158 * (u - 1) ** 3 + 1.70158 * (u - 1) ** 2 # с перелётом, как в игре
def paste(im, g, x, y, big, turn=0):
    g = g.resize((max(1, round(g.width * big)), max(1, round(g.height * big))), Image.BICUBIC)
    if turn: g = g.rotate(turn, Image.BICUBIC, expand=True)
    im.paste(g, (round(x - g.width / 2), round(y - g.height / 2)), g)

WHITE, YELLOW = '#FFFFFF', '#FFE23D'
def stickers():
    """Каждая надпись: с какого по какой кадр и список наклеек: картинка, место, наклон, на сколько кадров позже."""
    out = []
    for s in P['say']:
        fr = lambda q: SHOT[q[0]]['a'] + (SHOT[q[0]]['b'] - SHOT[q[0]]['a']) * q[1]; a, b, y = round(fr(s['a'])), round(fr(s['b'])), s.get('y', .718) * H; k = s['kind']
        if k == 'words': px = s.get('px', 118); L = [(words(l, px, lambda i: WHITE), W * .5, y + i * px * 1.08 * U, 0, 0) for i, l in enumerate(s['text'].split('\n'))]
        if k == 'plate': L = [(plate(s['text'], s['back'], s['ink'], s.get('px', 92)), W * .5, y, -2.5, 0)]
        if k == 'title': L = [(words(s['text'], 146, lambda i: YELLOW if i > 6 else WHITE), W * .5, y, 0, 0), (plate(s['tag'], '3FDC5A', '22194A', 66), W * .5, y + 142 * U, 2, 7)]
        if k == 'odds':
            n, t = words(s['text'], 200, lambda i: WHITE), plate(s['tag'], s['back'], s['ink'], 70); full = n.width - 100 * U + t.width - 40 * U; x = min(W * .49 - full / 2, 905 * U - full) # правее 940 стоят кнопки TikTok
            L = [(n, x + n.width / 2 - 50 * U, y, 0, 0), (t, x + full - t.width / 2 + 20 * U, y + 34 * U, -5, 3)]
            if 'px' in s: n = words(s['text'], s['px'], lambda i: WHITE); L = [(n, W * .49, y, 0, 0), (t, W * .49, y + s['px'] * 1.02 * U, -3, 5)] # длинное число: плита под ним
        if k == 'count': # число бежит от from к to между долями ramp своего плана
            ra, rb = (a + (b - a) * v for v in s['ramp'])
            def num(n, s=s, ra=ra, rb=rb): u = min(1, max(0, (n - ra) / (rb - ra))); return words(f"{round(s['from'] + (s['to'] - s['from']) * u ** 2.2):,}", s['px'], lambda i: YELLOW if s.get('gold') and n >= rb else WHITE)
            L = [(num, W * .49, y, 0, -30), (plate(s['tag'], s['back'], s['ink'], 70), W * .49, y + s['px'] * 1.02 * U, -3, -30)]
        out.append((a, b, L, a == 0))
    return out
def draw(im, n, plan):
    for a, b, L, first in plan:
        if not a <= n < b: continue
        for g, x, y, turn, late in L:
            q = n - a - late
            if q < 0: continue
            if callable(g): g = g(n)
            u = 1 if first else min(1, (q + 1) / 7); o = max(0, (n - b + 4) / 4) if b < N else 0 # первая надпись стоит уже на первом кадре
            paste(im, g, x, y, max(.05, back(u)) * (1 - .9 * o ** 2) * (1 + .012 * (1 if (n // 8) % 2 else -1) * (u == 1)), turn + (1 - u) * 9)
def picture():
    plan = stickers(); enc = lambda f, crf: subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'slow' if W == 1080 else 'veryfast', '-crf', str(crf), '-maxrate', '24M', '-bufsize', '36M', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-threads', '2', f], stdin=subprocess.PIPE)
    ff, last = enc(str(OUT) + '.v.mp4', float(os.environ.get('CRF', 16))), None
    for n in range(N):
        f = DIR / f'{n:05}.jpg'
        if f.exists(): last = Image.open(f).convert('RGB'); last = last if last.size == (W, H) else last.resize((W, H), Image.LANCZOS)
        im = last.copy(); draw(im, n, plan); ff.stdin.write(im.tobytes())
        if W == 1080 and n == SHOT[COVER[CUT][0]]['a'] + COVER[CUT][1]: im.save(str(OUT) + '_cover.jpg', quality=95)
    ff.stdin.close(); assert ff.wait() == 0
COVER = {CUT: P.get('cover'), 'tt1': ('eye', 4), 'tt2': ('all', 20)} # кадр обложки: план и номер в нём
if __name__ == '__main__':
    picture(); import pets_sound; pets_sound.make(CUT, P, str(OUT)); os.remove(str(OUT) + '.v.mp4')
