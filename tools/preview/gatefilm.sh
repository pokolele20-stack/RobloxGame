#!/usr/bin/env bash
# Раскадровка сцены у ворот, 8 кадров в секунду: bash tools/preview/gatefilm.sh 3:shut [3:short:phone 3:open ...]
# 5:open:r15:w28-45: 15 кадров в секунду с 2,8 до 4,5 с.
# TAKE=1 только снять в облаке, DRAW=1 только нарисовать снятое, EACH=4 рисовать каждый четвёртый кадр.
# Лист out/preview/gf_<имя>.jpg. RBX_KEY_FILE и WEB как у shoot.sh, исполняет черновую версию из out/draft (сохранить: bash tools/roblox/publish.sh draft).
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
export RBX_VERSION=$(cat out/draft)
for a in "$@"; do
  n=gf_$(tr -c 'a-z0-9\n' '_' <<< "$a")${TAG:-}
  if [ -z "${DRAW:-}" ]; then
  python3 -I - "$n" "$a" <<'PY'
import sys, pathlib
n, a = sys.argv[1:]
pathlib.Path(f'out/preview/{n}.luau').write_text(pathlib.Path('tools/preview/head.luau').read_text() + '\n' + pathlib.Path('tools/preview/scenes/gatefilm.luau').read_text().replace('--ARG', a))
PY
  bash tools/roblox/run_luau.sh "out/preview/$n.luau" > "out/preview/$n.log" 2>&1 || { tail -c 1500 "out/preview/$n.log"; continue; }
  python3 -I tools/preview/unpack.py "out/preview/$n.log" "out/preview/$n.b64"
  fi
  [ -z "${TAKE:-}" ] || continue
  rm -f "out/preview/$n"_[0-9]*.png "out/preview/$n"_c*.json
  node -e '
const fs = require("fs"), n = process.argv[1]
let shots = JSON.parse(require("zlib").zstdDecompressSync(Buffer.from(fs.readFileSync(`out/preview/${n}.b64`, "utf8"), "base64")))
shots.forEach((s, i) => { s.name = `${n}_${String(i).padStart(3, "0")}` })
shots = shots.filter((s, i) => i % (process.env.EACH || 1) == 0)
for (let k = 0; k < shots.length; k += 12) fs.writeFileSync(`out/preview/${n}_c${String(k / 12).padStart(2, "0")}.json`, JSON.stringify(shots.slice(k, k + 12)))
' "$n"
  for f in "out/preview/$n"_c*.json; do node tools/preview/render.mjs "$(basename "$f" .json)" > /dev/null && rm "$f"; done
  python3 -I - "$n" "$a" <<'PY'
import sys, pathlib, re
from PIL import Image, ImageDraw
n, a = sys.argv[1:]; rate = int((re.search(r':r(\d+)', a) or [0, 8])[1]); since = int((re.search(r':w(\d+)', a) or [0, 0])[1]) / 10
fs = sorted(pathlib.Path('out/preview').glob(n + '_[0-9]*.png')); w = 480; ims = [Image.open(f).convert('RGB') for f in fs]
h = round(w * ims[0].height / ims[0].width); cols = 5; sheet = Image.new('RGB', (w * cols, h * ((len(ims) + cols - 1) // cols)))
for i, m in enumerate(ims):
    m = m.resize((w, h), Image.LANCZOS); ImageDraw.Draw(m).text((6, 4), f'{(k := int(fs[i].stem[-3:]))} · {since + k / rate:.2f} s', fill='white', stroke_width=2, stroke_fill='black'); sheet.paste(m, (i % cols * w, i // cols * h))
sheet.save(f'out/preview/{n}.jpg', quality=88); print('лист', f'out/preview/{n}.jpg', len(ims))
PY
done
