"""Кадр «слева на чёрном, справа на белом», две половины квадратные, -> PNG 256 с прозрачным фоном: python3 tools/preview/icon.py out/preview/bo_icon.png assets/icons/big_bo.png"""
import sys
import numpy as np
from PIL import Image
f = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float); w = f.shape[1] // 2
b, l = f[:, :w], f[:, w:]; a = np.clip(1 - (l - b).mean(2) / 255, 0, 1)
c = np.clip(b / np.maximum(a, 1e-3)[..., None], 0, 255)
y, x = np.mgrid[0:w, 0:w] / w; X, Y, R = .46, .5, .4; a[:w][(y > Y) & (np.hypot(x - X, y - Y) > R) | (y > Y - .12) & (abs(x - X) > R)] = 0      # плечи срезаны кругом, макушка выходит за него
o = Image.fromarray(np.dstack([c, a * 255]).round().astype('uint8'), 'RGBA'); x = o.getbbox(); s = max(x[2] - x[0], x[3] - x[1])
q = Image.new('RGBA', (s, s)); q.paste(o.crop(x), ((s - x[2] + x[0]) // 2, s - x[3] + x[1]))      # лицо во всю картинку, стоит на нижнем крае
q.resize((256, 256), Image.LANCZOS).save(sys.argv[2])
