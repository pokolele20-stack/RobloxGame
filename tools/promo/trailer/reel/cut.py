"""Сборка ролика reel: python3 -I tools/promo/trailer/reel/cut.py <папка кадров> <что получить.mp4> [crf]. Имя игры мелко в последнем плане, звука нет (его кладёт второй проход).
Кадры снимает shoot.mjs (CUT=reel), шрифт игры берётся из WEB/node_modules."""
import io, json, os, pathlib, subprocess, sys
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parents[4]; src = ROOT / 'out/trailer' / sys.argv[1]; crf = sys.argv[3] if len(sys.argv) > 3 else '17'
plan = json.loads(subprocess.run(['node', '--input-type=module', '-e', 'const m=await import(process.argv[1]);console.log(JSON.stringify([m.FPS,m.SHOTS.map(s=>[s.id,s.a,s.b])]))', str(ROOT / 'tools/promo/trailer/shots.mjs')], capture_output=True, text=True, check=True, env={**os.environ, 'CUT': 'reel'}).stdout)
FPS, SHOTS = plan; N = SHOTS[-1][2]; W, H = Image.open(src / '00000.jpg').size
ttf = TTFont(os.environ['WEB'] + '/node_modules/@fontsource/fredoka-one/files/fredoka-one-latin-400-normal.woff'); ttf.flavor = None; b = io.BytesIO(); ttf.save(b); font = b.getvalue()
def name():  # надпись 3 раза крупнее, края мягкие после уменьшения
    px = round(W * .05 * 3); f = ImageFont.truetype(io.BytesIO(font), px); e = round(px * .09); w = round(f.getlength('Race a Yeti')) + 4 * e
    im = Image.new('RGBA', (w, round(px * 1.5))); d = ImageDraw.Draw(im); d.text((2 * e, px * 1.12), 'Race a Yeti', font=f, fill='#1b2350', anchor='ls', stroke_width=e, stroke_fill='#1b2350'); d.text((2 * e, px * 1.05), 'Race a Yeti', font=f, fill='#ffffff', anchor='ls', stroke_width=e, stroke_fill='#1b2350'); d.text((2 * e, px * 1.05), 'Race a Yeti', font=f, fill='#ffffff', anchor='ls'); return im
sign = name(); on = SHOTS[-1][1] + round(.2 * FPS)
ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', str(FPS), '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-preset', 'slow', '-crf', crf, '-maxrate', '14M', '-bufsize', '20M', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', sys.argv[2]], stdin=subprocess.PIPE)
for i in range(N):
    p = src / f'{i:05d}.jpg'
    if i < on: ff.stdin.write(p.read_bytes()); continue
    t = (i - on) / FPS; k = 1 - (1 - min(1, t / .22)) ** 3 if t < .22 else 1; k *= 1 + .06 * max(0, 1 - abs(t - .22) / .12); im = Image.open(p).convert('RGB'); s = sign.resize((max(1, round(sign.width * k / 3)), max(1, round(sign.height * k / 3))), Image.LANCZOS)
    cx, cy = W * .05 + sign.width / 6, H * .13; im.paste(s, (round(cx - s.width / 2), round(cy - s.height / 2)), s); b = io.BytesIO(); im.save(b, 'JPEG', quality=95, subsampling=0); ff.stdin.write(b.getvalue())
ff.stdin.close(); sys.exit(ff.wait())
