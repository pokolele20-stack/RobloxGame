# Outline per pet from the id pass (like a Roblox Highlight) + bloom from the glow pass. python3 post.py <dir> [px]
import sys, glob, os
import numpy as np
from PIL import Image, ImageFilter, ImageChops
d = sys.argv[1]; px = int(sys.argv[2]) if len(sys.argv) > 2 else 2
for p in sorted(glob.glob(os.path.join(d, 'f[0-9]*.png'))):
    n = os.path.basename(p)[1:]; idp = os.path.join(d, 'id' + n); glp = os.path.join(d, 'gl' + n)
    if not os.path.exists(idp) or os.path.exists(os.path.join(d, 'o' + n)): continue
    im = Image.open(p).convert('RGB'); idi = Image.open(idp).convert('RGBA')
    a = idi.getchannel('A').point(lambda v: 255 if v > 128 else 0)
    flatid = Image.composite(idi.convert('RGB'), Image.new('RGB', idi.size, (0, 0, 0)), a)
    edge = None
    for ch in flatid.split():
        e = ImageChops.subtract(ch.filter(ImageFilter.MaxFilter(2 * px + 1)), ch.filter(ImageFilter.MinFilter(2 * px + 1))).point(lambda v: 255 if v > 8 else 0)
        edge = e if edge is None else ImageChops.lighter(edge, e)
    edge = edge.filter(ImageFilter.GaussianBlur(0.6))
    im.paste((22, 24, 38), mask=edge)
    if os.path.exists(glp):
        g = Image.open(glp).convert('RGBA'); g = Image.composite(g.convert('RGB'), Image.new('RGB', g.size, (0, 0, 0)), g.getchannel('A'))
        out = np.asarray(im, np.float32) / 255
        for r, k in ((4, 0.55), (14, 0.6), (40, 0.45)):
            b = np.asarray(g.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
            out = 1 - (1 - out) * (1 - np.clip(b * k * 1.6, 0, 1))
        core = np.asarray(g.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
        out = np.clip(out + core * 0.25, 0, 1)
        im = Image.fromarray((out * 255).astype(np.uint8))
    im.save(os.path.join(d, 'o' + n))
print('POST_OK')
