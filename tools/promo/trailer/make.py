"""Монтаж ролика: python3 tools/promo/trailer/make.py [ширина] -> out/trailer/promo.mp4 (1920) или promo_<ширина>.mp4.
Клипы уже записаны (make.sh). Рисует только нужные кадры и только если клип или рендер новее, потом склейка по долям музыки, вывеска, звук.
Время в тактах от удара йети кулаками: там начинается музыка."""
import json, math, os, pathlib, re, subprocess, sys
import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parents[3]; sys.path.insert(0, str(ROOT / 'tools/sound'))
import music
from dsp import SR
W = int(sys.argv[1]) if len(sys.argv) > 1 else 1920; H = W * 9 // 16; FPS = 30
OUT, SND = ROOT / 'out/trailer', ROOT / 'out/sound'; FILE = OUT / ('promo.mp4' if W == 1920 else f'promo_{W}.mp4')
BAR = 4 * 60 / 152; LEAD, TAIL = 2.1, 1.45 # такт музыки в секундах; сколько тактов до неё и после последнего удара. Всего не больше 29,5 с: Roblox берёт до 30

# клип, опорный кадр (план, звук в нём или номер кадра), в каком такте этот кадр стоит, начало плана
SHOTS = [
    ('film', 'eye', 'near', -2.1, -2.1), ('film', 'rise', 32, -.8, -1.47), ('film', 'roar', 'smash', 0, -.8), # глаз, встаёт, рёв и удар
    ('gate', '', 'smash', .75, .25),       # прыжок через ворота, приземлился на долю
    ('chase', 'front', 4, 1.25, 1.25), ('chase', 'ride', 20, 2, 2),
    ('leap', '', ('smash', 1), 3.75, 3), ('smash', '', ('smash', 1), 4.5, 4),
    ('wild', '', 'tame', 6, 5),            # приручён ровно на такте
    ('hatch', 'egg', 'hatch', 8, 6.75),    # удары по яйцу на долях, скорлупа лопается на тарелке
    ('tier', '', 17, 10.25, 10),              # ступень: вспышка на доле
    *[('worlds', f'w{w}', 6, 11 + i / 2, 11 + i / 2) for i, w in enumerate((3, 4, 5, 7, 8))],
    ('dragon', '', 38, 13.5, 13.5), ('catch', '', 28, 15, 14.5), # лапа накрывает сани на последнем ударе
]
LAST, SKIP = 15, 11 # последний удар; из музыки вынут такт SKIP: до него яйца, после миры
END = LAST + TAIL
at = lambda bar: round((bar + LEAD) * BAR * FPS)
tapes = {c: [json.loads(x) for x in open(OUT / f'{c}.jsonl')] for c in {s[0] for s in SHOTS}}

def plan():
    """Кадр ролика -> (клип, номер кадра в клипе)."""
    out = []
    for k, (clip, name, mark, beat, start) in enumerate(SHOTS):
        L = tapes[clip]; cuts = {x['cut']: i for i, x in enumerate(L) if 'cut' in x}; a = cuts[name] + 1 if name else 0
        z = min([i for i in cuts.values() if i >= a] + [len(L)]); want = mark if isinstance(mark, tuple) else (mark, None)
        key = a + mark if isinstance(mark, int) else next(i for i in range(a, z) if any(s[0] == want[0] and want[1] in (None, s[1]) for s in L[i].get('a') or []))
        stop = at(SHOTS[k + 1][4] if k + 1 < len(SHOTS) else END); ids = [key + n - at(beat) for n in range(at(start), stop)]
        assert a <= ids[0] and ids[-1] < z, f'{clip} {name}: нужны кадры {ids[0]}…{ids[-1]}, есть {a}…{z - 1}'
        out += [(clip, i) for i in ids]
    return out

def render(frames):
    code = max((ROOT / f).stat().st_mtime for f in ('tools/preview/page.html', 'tools/promo/trailer/page.js'))
    for clip in dict.fromkeys(c for c, _ in frames):
        need = sorted({i for c, i in frames if c == clip}); fresh = max(code, (OUT / f'{clip}.jsonl').stat().st_mtime); files = [OUT / clip / f'{i:05}.jpg' for i in need]
        if all(f.exists() and f.stat().st_mtime > fresh for f in files) and Image.open(files[0]).width >= W: continue # кадры крупнее черновику годятся
        print('рисую', clip, len(need), flush=True)
        subprocess.run(['node', 'tools/promo/trailer/render.mjs', clip, '1', str(W), ','.join(map(str, need))], cwd=ROOT, check=True)

def sign():
    """Название наклейками, как на экране загрузки: буквы вразнобой, Yeti жёлтым. Каждая буква отдельной картинкой с местом середины."""
    px = round(150 * W / 1920); font = ImageFont.truetype(os.environ['WEB'] + '/node_modules/@fontsource/fira-sans/files/fira-sans-latin-900-normal.woff', px); out, x = [], 0
    for i, c in enumerate('Race a Yeti'):
        w = font.getlength(c); s = px * 2; im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); edge = round(px * .085)
        for dy, f in ((px * .055, '#22194A'), (0, '#FFE23D' if i > 6 else '#FFFFFF')): d.text((s / 2, s / 2 + dy), c, font=font, fill=f, anchor='ms', stroke_width=edge, stroke_fill='#22194A')
        if c != ' ': out.append((im.rotate(-TILT[(i + 1) % 6], Image.BICUBIC), x + w / 2, HOP[(i + 1) % 5] * px / 60))
        x += w
    return [(im, cx - x / 2, y) for im, cx, y in out]

TILT, HOP = (-4, 3, -2, 4, -3, 2), (0, -2, 1, -1, 2)
DROP = LAST + .25 # буквы падают со второй доли после удара
def hang(im, board, t):
    """Буквы сыплются одна за другой с перелётом (Back, 0,3 с)."""
    for k, (pic, x, y) in enumerate(board):
        q = t - k * .045
        if q < 0: return
        u = min(q / .3, 1) - 1; s = 1 + 2.70158 * u ** 3 + 1.70158 * u * u; big = max(.05, 1.9 - .9 * s) # летит от зрителя к своему месту
        g = pic.resize((round(pic.width * big),) * 2, Image.BICUBIC)
        if q < .08: g.putalpha(g.getchannel('A').point(lambda a, f=q / .08: int(a * f)))
        im.paste(g, (round(W * .285 + x - g.width / 2), round(H * .24 + y - g.height / 2)), g)

def picture(frames):
    board = sign(); glow, color = 0, None
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'slow', '-crf', '17', '-maxrate', '22M', '-bufsize', '40M',
        '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-threads', '3', str(OUT / 'silent.mp4')], stdin=subprocess.PIPE)
    for n, (clip, i) in enumerate(frames):
        im = Image.open(OUT / clip / f'{i:05}.jpg').convert('RGB').resize((W, H)); w = tapes[clip][i].get('w')
        if w: glow, color = n, ImageColor.getrgb('#' + w)
        if color and n - glow < 9: im = Image.blend(im, Image.new('RGB', im.size, color), .45 * (1 - (n - glow) / 9) ** 2) # вспышка экрана из игры
        hang(im, board, (n - at(DROP)) / FPS); ff.stdin.write(im.tobytes())
    ff.stdin.close(); assert ff.wait() == 0

def load(path):
    return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(path), '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout, 'f4').reshape(-1, 2).T.astype(float)

def sound(frames):
    """Музыка, поверх неё звуки самой игры в тех же кадрах, что в записи, в конце последний аккорд."""
    n = int(len(frames) / FPS * SR); tune, fx = np.zeros((2, n)), np.zeros((2, n)); clips = {}
    volume = dict((k, float(v)) for k, v in re.findall(r'(\w+) = ([\d.]+)', re.search(r'VOLUME[^{]*{ \[.*?= {(.*?)}', (ROOT / 'src/client/Sound.luau').read_text())[1]))
    def put(to, x, i, g): i = int(i); m = min(x.shape[1], n - i); to[:, i:i + m] += g * x[:, :m]
    def play(name, pitch, loud, sec):
        if name not in clips: clips[name] = load(SND / f'{name}.mp3')
        x = clips[name]; q = np.arange(0, x.shape[1] - 1, pitch); put(fx, np.stack([np.interp(q, np.arange(x.shape[1]), c) for c in x]), sec * SR, loud * volume.get(name, .7))
    beat = lambda bar: (bar + LEAD) * BAR; last = {}
    for k, (clip, i) in enumerate(frames):
        for name, pitch, loud in {tuple(a[:2]): a for a in tapes[clip][i].get('a') or []}.values():
            far = name == 'smash' and pitch == .4 # йети ломает обочину: в игре это фон, реже и тише
            if k - last.get((name, pitch), -99) < (10 if far else 3): continue
            last[name, pitch] = k; play(name, pitch, loud * (.3 if far else 1), k / FPS)
    for name, pitch, loud, bar in (('smash', .5, 1.5, LAST), ('caught', 1, .8, LAST + .05), ('land', .7, 1.3, DROP + .2), ('roar', .8, 1.2, LAST + .6)): play(name, pitch, loud, beat(bar)) # поимка: в игре эти звуки идут позже, чем нужно склейке
    # музыка с нулевого такта до шестнадцатого без одного такта
    x = load(SND / 'music_run.ogg')[:, :int(16 * BAR * SR)]; a, c = int(SKIP * BAR * SR), int((SKIP + 1) * BAR * SR); f = np.linspace(0, 1, 800)
    x = np.concatenate([x[:, :a - 800], x[:, a - 800:a] * (1 - f) + x[:, c - 800:c] * f, x[:, c:]], 1); x[:, -2000:] *= np.linspace(1, 0, 2000); put(tune, x, beat(0) * SR, 1)
    # до неё удары тайко под склейки и нарастающий ветер
    one = lambda name: np.stack([music.drum(name)] * 2)
    for bar, g in ((-2.1, .5), (-1.47, .6), (-.8, .8), (0, .9)): put(tune, one('taiko'), beat(bar) * SR, g)
    wind = one('rise'); put(tune, wind, beat(0) * SR - wind.shape[1], .5)
    end = music.Song(152, 6); end.put(0, music.drum('crash'), .35, .2, .4); end.kick(0, 'taiko', 1); end.put(0, music.drum('kick'), .8); end.put(0, music.bass(28, 3.2), .8, 0, .1)
    for k, m in enumerate((52, 59, 64, 67, 71)): end.put(0, music.strings(m, 3.3), .4, -.6 + .3 * k, .4); end.put(0, music.brass(m, 1.6), .2, .5 - .25 * k, .4)
    end = end.master(2.2, .9); put(tune, end * np.sqrt((x[:, -int(2 * BAR * SR):-2000] ** 2).mean() / (end[:, :SR] ** 2).mean()) * 1.1, beat(LAST) * SR, 1)
    # под рёвом и ударами музыка приседает
    loud = np.abs(fx).max(0); b = 1024; env = np.repeat(np.array([loud[i:i + b].max() for i in range(0, n, b)]), b)[:n]; k = int(.12 * SR); env = np.convolve(np.pad(env, (k, k), 'edge'), np.ones(k) / k, 'same')[k:-k]
    y = .75 * tune / (1 + .8 * env) + .85 * fx; y[:, -int(.5 * SR):] *= np.linspace(1, 0, int(.5 * SR)) ** 1.5
    return y

def finish(y):
    """Громкость -14 LUFS, пики ниже -1 дБ: подбор усиления перед ограничителем."""
    raw = OUT / 'mix.f32'; y.T.astype('f4').tofile(raw); src = ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', str(raw)]; gain = 0
    for _ in range(5):
        chain = f'volume={gain:.2f}dB,alimiter=limit=0.8:attack=2:release=60:level=0'
        log = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *src, '-af', chain + ',ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; I = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', log)[-1])
        if abs(I + 14) < .15: break
        gain += -14 - I
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(OUT / 'silent.mp4'), *src, '-af', chain, '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-map_metadata', '-1', '-movflags', '+faststart', str(FILE)], check=True)
    raw.unlink(); (OUT / 'silent.mp4').unlink(); print(FILE.relative_to(ROOT), f'{I:.1f} LUFS, усиление {gain:.1f} дБ')

frames = plan(); print(len(frames), 'кадров', round(len(frames) / FPS, 2), 'с', flush=True)
render(frames); picture(frames); finish(sound(frames))
