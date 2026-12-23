#!/usr/bin/env bash
# Тренировка целиком кадрами по 0,25 с: bash tools/preview/tug.sh storm_wolf:0+candy_glaucus:900 tug [phone]
# Кадры out/preview/<имя>_000.png и дальше, около 250. RBX_KEY_FILE и WEB как у shoot.sh, исполняет черновую версию из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -I - "$1" "$2" "${3:-}" <<'PY'
import sys, pathlib
arg, name, view = sys.argv[1:4]
server = pathlib.Path('tools/test/server.luau').read_text().split('local r = call("Run.Start")')[0]
bridge = pathlib.Path('tools/test/drillplay.luau').read_text().split('-- Первая партия')[0]
robot = pathlib.Path('tools/preview/tug.luau').read_text().replace('--ARG', arg).replace('--VIEW', view)
pathlib.Path(f'out/preview/{name}.luau').write_text(pathlib.Path('tools/preview/head.luau').read_text() + 'do end\n' + server + bridge + robot)
PY
RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh "out/preview/$2.luau" > "out/preview/$2.log" 2>&1 || { cat "out/preview/$2.log"; exit 1; }
# Запись сжата: без этого ответ облака не вмещает и половины кадров. Рисуем кусками по 12: Chromium не держит все сцены сразу.
python3 -I tools/preview/unpack.py "out/preview/$2.log" "out/preview/$2.b64"
rm -f "out/preview/$2"_[0-9]*.png "out/preview/$2"_c*.json
node -e '
const fs = require("fs"), n = process.argv[1]
const shots = JSON.parse(require("zlib").zstdDecompressSync(Buffer.from(fs.readFileSync(`out/preview/${n}.b64`, "utf8"), "base64")))
shots.forEach((s, i) => { s.name = `${n}_${String(i).padStart(3, "0")}` })
for (let k = 0; k < shots.length; k += 12) fs.writeFileSync(`out/preview/${n}_c${String(k / 12).padStart(2, "0")}.json`, JSON.stringify(shots.slice(k, k + 12)))
' "$2"
for f in "out/preview/$2"_c*.json; do node tools/preview/render.mjs "$(basename "$f" .json)" && rm "$f"; done
