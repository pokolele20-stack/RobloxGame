# ropenum.py запись.jsonl : поводья в смене мест. Угол между соседними звеньями, верх ремня над головами, длина, толщина у объектива, насколько уходит в тела.
import json, sys
import numpy as np

pos, size, out, deep = {}, {}, [], {}
for line in open(sys.argv[1]):
    f = json.loads(line)
    for a in f.get("ad", []):
        if a[1] == "b" and str(a[4]).lower() == "5e2f17":
            pos[a[0]], size[a[0]] = a[2], a[3]
        else:
            pos.pop(a[0], None)
    for m in f.get("mv", []):
        if m[0] in pos and isinstance(m[1], list):
            pos[m[0]] = m[1]
    for r in f.get("rm", []):
        pos.pop(r, None)
    p = f.get("p")
    if not isinstance(p, dict) or len(pos) < 60:
        continue
    seg = []
    for k, c in pos.items():
        c = np.array(c, float)
        z = -c[3:].reshape(3, 3)[:, 2] * max(0, size[k][2] - 0.08) / 2
        seg.append((c[:3] - z, c[:3] + z, size[k][0]))
    A, B = np.array([s[0] for s in seg]), np.array([s[1] for s in seg])
    d = np.linalg.norm(B[:, None] - A[None], axis=2)
    np.fill_diagonal(d, 9)
    worst, where, long = 0, None, np.linalg.norm(B - A, axis=1)
    way = (B - A) / np.maximum(long, 1e-6)[:, None]
    for i in range(len(seg)):
        near = np.where(d[i] < 0.12)[0] # ремни в одной ладони рядом: продолжение то, что глаже, а у конца его нет
        if len(near) and all(np.linalg.norm(B[i] - np.array(q[:3], float)) > 0.12 for q in p.get("tips") or []):
            turn = np.degrees(np.arccos(np.clip(way[near] @ way[i], -1, 1)))
            g, j = float(turn.min()), near[turn.argmin()]
            if g > worst and min(long[i], long[j]) > 0.08:
                worst, where = g, A[j]
    P, th = np.concatenate([A * (1 - t) + B * t for t in (0, 0.5, 1)]), min(s[2] for s in seg) / 2
    for who, b in zip(("прежний", "новый"), p["who"]):
        for name, (c, z) in b.items():
            c = np.array(c, float)
            d = (np.array(z) / 2 + th - abs((P - c[:3]) @ c[3:].reshape(3, 3))).min(1).max()
            if "Hand" not in name and d > deep.get((who, name), (0,))[0]: # кисть его держит
                deep[who, name] = (float(d), p["t"])
    s = np.array(p["sled"], float)
    R = s[3:].reshape(3, 3)
    top = max(np.array(b["Head"][0][:3])[1] for b in p["who"])
    eye = np.array(p["lens"], float)
    q = (A + B) / 2 - eye[:3]
    ahead = -q @ eye[3:].reshape(3, 3)[:, 2]
    wide = max([float(w / a) for w, a in zip([s[2] for s in seg], ahead) if a > 0.3] or [0])
    out.append((p["t"], worst, None if where is None else (R.T @ (where - s[:3])).round(1).tolist(), float(max(A[:, 1].max(), B[:, 1].max()) - top), float(long.sum()), wide))
g = [o for o in out if o[0] > -1]
print(sys.argv[1].split("/")[-1], "кадров", len(g))
print("  угол, град:", " ".join(f"{o[1]:.0f}@{o[0]:.2f}{o[2]}" for o in sorted(g, key=lambda o: -o[1])[:5]))
print("  выше голов:", " ".join(f"{o[3]:.1f}@{o[0]:.2f}" for o in sorted(g, key=lambda o: -o[3])[:2]))
print("  длина двух:", " ".join(f"{o[4]:.1f}@{o[0]:.2f}" for o in g[:: max(1, len(g) // 8)]))
print("  толщина на экране (доля дальности):", " ".join(f"{o[5]:.3f}@{o[0]:.2f}" for o in sorted(g, key=lambda o: -o[5])[:2]))
print("  в телах:", " ".join(f"{d:.2f}@{t:.2f} {w} {n}" for (w, n), (d, t) in sorted(deep.items(), key=lambda x: -x[1][0])[:3]) or "нет")
