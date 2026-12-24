"""Мягкие картинки для частиц и лучей: белые, цвет даёт игра. python3 tools/ui/fx.py -> out/ui/fx/*.png; upload грузит их и дальние планы и пишет src/client/Art.luau."""
import sys, pathlib, json, math, subprocess, hashlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
root = pathlib.Path(__file__).resolve().parents[2]; OUT = root / 'out/ui/fx'; OUT.mkdir(parents=True, exist_ok=True)
N = 256; y, x = np.mgrid[0:N, 0:N]; u, v = (x + .5) / N * 2 - 1, (y + .5) / N * 2 - 1; r = np.hypot(u, v); a = np.arctan2(u, -v)
S = lambda p, q, t: (lambda k: k * k * (3 - 2 * k))(np.clip((t - p) / (q - p), 0, 1))
def save(name, m, rgb=None):
    m = np.clip(m, 0, 1); im = np.dstack([np.full(m.shape, 255.)] * 3 + [m * 255]) if rgb is None else np.dstack([np.clip(rgb, 0, 1) * 255, m * 255]); Image.fromarray(im.astype('uint8'), 'RGBA').save(OUT / f'{name}.png')
def shape(name, polys, blur=0, soft=0):
    """polys: (точки -1..1, яркость). Рисуется вчетверо крупнее и сглаживается."""
    K = 4; im = Image.new('LA', (N * K, N * K), (255, 0)); d = ImageDraw.Draw(im)
    for p, l in polys: d.polygon([((X + 1) / 2 * N * K, (Y + 1) / 2 * N * K) for X, Y in p], fill=(int(l * 255), 255))
    im = im.resize((N, N), Image.LANCZOS); g = np.asarray(im).astype(float) / 255; k = g[..., 1]
    if soft: k = np.maximum(k, np.asarray(Image.fromarray((k * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(soft))) / 255 * .6)
    save(name, k, np.dstack([np.where(g[..., 1] > 0, g[..., 0], 1)] * 3))
def noise(seed, n):
    g = np.random.default_rng(seed).random((n, n)); return np.asarray(Image.fromarray((np.tile(g, (3, 3)) * 255).astype('uint8')).resize((N * 3, N * 3), Image.BICUBIC))[N:2 * N, N:2 * N] / 255
def draw():
    edge = S(1, .82, r)
    save('glow', np.exp(-r * r * 5.2) * edge)
    save('star', (np.exp(-r * r * 60) + .9 * np.exp(-np.abs(u) * 46) * np.exp(-np.abs(v) * 4.2) + .9 * np.exp(-np.abs(v) * 46) * np.exp(-np.abs(u) * 4.2) + .28 * np.exp(-r * 7)) * edge)
    save('ring', (np.exp(-((r - .8) / .035) ** 2) + .5 * np.exp(-np.clip(.8 - r, 0, 9) * 7) * (r < .8)) * edge)
    save('smoke', S(.95, .15, r + (noise(1, 5) - .5) * .5 + (noise(2, 11) - .5) * .25) * .8 * edge)
    save('bubble', (np.exp(-((r - .82) / .045) ** 2) * (.45 + .55 * S(-1, 1, -v)) + .1 * (r < .82) + 1.1 * np.exp(-((u + .36) ** 2 + (v + .4) ** 2) * 55)) * edge)
    # Луч света: шире книзу, края мягкие, к низу гаснет. У лент и лучей картинка вдоль: низ рисунка это начало.
    save('shaft', np.exp(-(u / .42) ** 2 * 2.4) * (1 - .35 * noise(3, 9)[:1].repeat(N, 0)) * S(1, -.1, v) * S(-1, -.75, v) * S(1, .9, np.abs(u)))
    # Занавес сияния: яркий низ, вертикальные складки, тает кверху. По x склеивается.
    f = noise(5, 24)[:1].repeat(N, 0) * .55 + noise(6, 7)[:1].repeat(N, 0) * .6; t = (1 - v) / 2
    save('aurora', S(0, .1, t) * np.exp(-np.clip(t - .1, 0, 1) * 3.1) * f * S(1, .85, t) * 1.25)
    save('streak', np.exp(-(v / .3) ** 2 * 3) * S(-1, .7, u) ** 1.6 * S(1, .93, u))
    # Ветер: пряди воздуха вдоль ленты, по длине склеивается сама с собой, края тают.
    q = u + .07 * np.sin(v * math.pi * 2) ; g = np.interp(q, np.linspace(-1.2, 1.2, 25), np.random.default_rng(8).random(25)); g2 = np.interp(q, np.linspace(-1.2, 1.2, 49), np.random.default_rng(9).random(49))
    save('breeze', (.34 + .5 * g ** 1.6 + .35 * g2 ** 3) * S(1, .35, np.abs(u)))
    fl = []  # снежинка
    for i in range(6):
        c, s = math.cos(i * math.pi / 3), math.sin(i * math.pi / 3); q = lambda X, Y: (X * c - Y * s, X * s + Y * c)
        fl.append(([q(0, -.05), q(.9, -.035), q(.9, .035), q(0, .05)], 1))
        for k, l in ((.42, .3), (.66, .2)):
            for z in (-1, 1): fl.append(([q(k - .03, 0), q(k + l * .7, z * l), q(k + l * .7 + .06, z * l - z * .03), q(k + .05, 0)], 1))
    shape('flake', fl, soft=7)
    shape('leaf', [([(0, -.92), (.42, -.4), (.46, .1), (.1, .72), (0, .72)], 1), ([(0, -.92), (-.42, -.4), (-.46, .1), (-.1, .72), (0, .72)], .78), ([(-.03, .5), (.03, .5), (.05, .95), (-.05, .95)], .6)])
    shape('petal', [([(0, .85), (.5, .3), (.56, -.25), (.24, -.78), (0, -.55)], 1), ([(0, .85), (-.5, .3), (-.56, -.25), (-.24, -.78), (0, -.55)], .84)])
    shape('shard', [([(0, -.95), (.34, -.1), (0, .95)], 1), ([(0, -.95), (-.34, -.1), (0, .95)], .7)], soft=6)
    shape('ember', [([(0, -.7), (.5, 0), (0, .7), (-.5, 0)], 1)], soft=26)
    shape('sprinkle', [([(-.2, -.8), (.2, -.8), (.26, -.68), (.26, .68), (.2, .8), (-.2, .8), (-.26, .68), (-.26, -.68)], 1), ([(-.26, -.68), (-.2, -.8), (0, -.8), (0, .8), (-.2, .8), (-.26, .68)], .84)])
def upload():
    f = root / 'assets/art.json'; ids = json.loads(f.read_text()) if f.exists() else {}
    from concurrent.futures import ThreadPoolExecutor
    def one(p):
        n, h = p.stem, hashlib.md5(p.read_bytes()).hexdigest()
        if ids.get(n, [0, 0])[1] == h: return
        for _ in range(3):
            o = subprocess.run(['bash', str(root / 'tools/roblox/upload_asset.sh'), str(p), 'Image', 'image/png', f'art {n}'], capture_output=True, text=True); w = o.stdout.split()
            if w and w[0].isdigit(): ids[n] = [w[0], h]; print(n, *w, flush=True); return
            print(n, 'ещё раз', o.stdout[:200], o.stderr[:200], flush=True)
    with ThreadPoolExecutor(3) as pool: list(pool.map(one, sorted(OUT.glob('*.png')) + sorted((root / 'out/ui/pano').glob('*.png'))))
    f.write_text(json.dumps(ids, indent=0))
    d = root / 'out/preview/icons'; d.mkdir(parents=True, exist_ok=True)
    for p in list(OUT.glob('*.png')) + list((root / 'out/ui/pano').glob('*.png')):
        if p.stem in ids: (d / f'{ids[p.stem][0]}.png').write_bytes(p.read_bytes())
    (root / 'src/client/Art.luau').write_text('--!strict\n-- Пишет tools/ui/fx.py upload: мягкие картинки частиц и дальние планы миров.\nreturn {\n' + ''.join(f'\t{k} = "rbxassetid://{v[0]}",\n' for k, v in sorted(ids.items())) + '} :: { [string]: string }\n')
if __name__ == '__main__':
    draw() if len(sys.argv) < 2 else upload()
