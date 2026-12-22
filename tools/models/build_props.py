"""Реквизит: спецификация → Partdown → STL.
Запуск: CAD=<скрипт 3D Builds> python3 tools/models/build_props.py [id ...]
Пишет assets/partdown/props/*.part.txt, main.asm.txt и out/models/stl/*.stl. Дальше: python3 tools/models/props_blend.py [id ...]
"""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from props_spec import M

ROOT = Path(__file__).resolve().parents[2]
SRC, STL = ROOT / "assets/partdown/props", ROOT / "out/models/stl"
CAD = os.environ["CAD"]


def name(id, p):
    return f"{id}_{p.node}_{p.slot}".lower()


def main():
    ids = [a for a in sys.argv[1:] if a in M] or list(M)
    SRC.mkdir(parents=True, exist_ok=True)
    STL.mkdir(parents=True, exist_ok=True)
    jobs = []
    for id in ids:
        for old in SRC.glob(f"{id}_*.part.txt"):
            if re.fullmatch(re.escape(id) + r"_(body|belt|lid|flame)_\w+", old.name[:-9]):
                old.unlink()
        for p in M[id]["parts"]:
            n = name(id, p)
            (SRC / f"{n}.part.txt").write_text(p.text(f"{M[id]['title']}: {p.node} {p.slot}", M[id]["slots"][p.slot]))
            jobs.append(n)
    asm()

    def run(n):
        out = STL / f"{n}.stl"
        out.unlink(missing_ok=True)
        r = subprocess.run([CAD, str(SRC), "--only", f"{n}.part", "--stl", str(out)], capture_output=True, text=True)
        bad = [l for l in (r.stdout + r.stderr).splitlines() if re.search(r"^ERROR|Fault", l)]
        return n, out.exists(), bad

    with ThreadPoolExecutor(2) as ex:
        for n, ok, bad in ex.map(run, jobs):
            if bad or not ok:
                print("OK " if ok else "NO STL ", n, *[b[:260] for b in bad[:4]], sep="\n   ")
    print("STL", len(jobs))


# Раскладка витрины: ряд, x и y центра в studs
LAYOUT = [["sled_wood", "sled_steel", "sled_rocket", "treadmill", "egg", "nest", "chest", "coin", "gem", "lantern", "campfire", "signpost"],
          ["snowball_rock", "log", "ice_spikes", "cactus", "gumdrop", "lava_rock", "crystal", "satellite"],
          ["pine_snow", "pine", "rock", "ice_block", "palm", "lollipop", "candy_cane", "mushroom", "volcano_rock", "obsidian_spire", "crystal_cluster", "planet_ring", "bush"],
          ["cabin", "gate_arch"]]
STEP = {"gate_arch": 96, "cabin": 44, "volcano_rock": 26, "planet_ring": 26, "egg": 8, "coin": 6, "gem": 6, "nest": 10, "chest": 9, "lantern": 7, "campfire": 10, "signpost": 9}
ROWY = [0, 26, 54, 92]


def asm():
    use, fr = [], []
    for r, ids in enumerate(LAYOUT):
        w = [STEP.get(i, 17) for i in ids]
        x = -sum(w) / 2
        for id, s in zip(ids, w):
            fr.append(f"frame at_{id} = place(origin: [{(x + s / 2) * 10:g}, {ROWY[r] * 10}, 0], z: [0, 0, 1], x: [1, 0, 0])")
            x += s
            for p in M[id]["parts"]:
                n = name(id, p)
                use.append(f'use {n} = part("{n}.part")')
                fr.append(f"joint j_{n} = fixed(at_{id}, {n}.base, same_way: true)")
    (SRC / "main.asm.txt").write_text('partdown 2\nassembly "Сани и мир" {\n  ' + "\n  ".join(use + fr) + "\n}\n")


if __name__ == "__main__":
    main()
