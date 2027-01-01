"""Кости ног без меха и панциря, сбоку: python3 tools/local/bones.py out/local/<вид>.json 519:545 лист.jpg [колонок] [ширина клетки] [studs в клетке]
Красные: правые (ближние), синие: левые. Закрашенная стопа стоит на снегу, пустая в воздухе. Серая черта: таз и грудь."""
import json, sys
import numpy as np
from PIL import Image, ImageDraw
a = sys.argv
d = json.load(open(a[1])); F = d["frames"]
r = [int(x) for x in a[2].split(":")]; sel = range(r[0], r[1], r[2] if len(r) > 2 else 1)
cols, w = int(a[4]) if len(a) > 4 else 6, int(a[5]) if len(a) > 5 else 360
span = float(a[6]) if len(a) > 6 else 13
cells = []
for i in sel:
    f = F[i]
    if "legs" not in f: continue
    at = np.array(f["at"]); p0, R = at[:3], at[3:].reshape(3, 3); k = w * 2 / span; h = int(w * 1.3)
    def P(v):
        q = (np.array(v) - p0) @ R
        return (w - q[2] * k, h - 40 - q[1] * k)
    I = Image.new("RGB", (w * 2, h), (226, 234, 245)); D = ImageDraw.Draw(I)
    D.rectangle([0, h - 40, w * 2, h], fill=(250, 252, 255))
    D.line([P(f["rig"]["Body"][:3]), P(f["rig"]["Chest"][:3])], fill=(150, 160, 175), width=26)
    for n in sorted(f["legs"], key=lambda n: n.replace("FL", "0").replace("BL", "0").endswith("R") or n.endswith("R")):
        l = f["legs"][n]; c = (200, 70, 60) if n.endswith("R") else (80, 110, 200); q = [P(v) for v in l["j"]]
        D.line(q[:3], fill=c, width=18, joint="curve")
        (D.polygon(q[2:5], fill=c) if l["mode"] == "on" else D.polygon(q[2:5], outline=c, width=5))
        D.line(q[3:5], fill=c, width=9)
        for v in q[:3]: D.ellipse([v[0] - 11, v[1] - 11, v[0] + 11, v[1] + 11], fill=(40, 45, 60))
    I = I.resize((w, h // 2), Image.LANCZOS); ImageDraw.Draw(I).text((4, 3), f"{i} {f['t']:.2f} {f['mark']}", fill=(0, 0, 0)); cells.append(I)
n = -(-len(cells) // cols); S = Image.new("RGB", (cols * w, n * cells[0].size[1]))
for i, c in enumerate(cells): S.paste(c, (i % cols * w, i // cols * c.size[1]))
S.save(a[3], quality=88); print(a[3], S.size)
