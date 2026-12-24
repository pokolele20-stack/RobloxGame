#!/usr/bin/env bash
# Вторая копия ролика, с добрым великаном: bash tools/promo/trailer/bo.sh [ролик] [ширина]
# Кадры до поимки берутся из чистой первой копии out/trailer/promo2.clean.mp4, снимается только новое (SAVED=1: дубли уже записаны, не писать заново).
# Нужны RBX_KEY_FILE, WEB и номер версии игры в out/draft.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export CUT=bo; name=${1:-promo3} width=${2:-1920} here=tools/promo/trailer; dir=out/trailer/$name old=out/trailer/$name.old
[ -f out/trailer/promo2.clean.mp4 ] || { echo "нет out/trailer/promo2.clean.mp4: сначала make2.sh"; exit 1; }
[ -n "${SAVED:-}" ] || for s in catch land hit pat; do bash $here/clip.sh "bo:$s"; done
if [ -z "${KEEP:-}" ]; then
  rm -rf "$dir" "$old" "$dir.json"; mkdir -p "$dir" "$old"
  ffmpeg -v error -i out/trailer/promo2.clean.mp4 -vf "scale=in_color_matrix=bt709:out_color_matrix=bt601:out_range=pc,format=yuvj444p" -start_number 0 -q:v 1 "$old/%05d.jpg" # jpg читают по матрице 601, иначе уходит цвет
  node --input-type=module -e 'import fs from "fs"; const m = await import(process.argv[1]), n = i => String(i).padStart(5, "0") + ".jpg"; for (const s of m.SHOTS) if (s.keep !== undefined) for (let i = s.a; i < s.b; i++) fs.copyFileSync(`${process.argv[2]}/${n(s.keep + i - s.a)}`, `${process.argv[3]}/${n(i)}`);' "$PWD/$here/shots.mjs" "$old" "$dir"
  rm -rf "$old"
fi
range=$(node --input-type=module -e 'const m = await import(process.argv[1]); console.log(m.SHOTS.find(s => s.keep === undefined).a + "-" + (m.FRAMES - 1))' "$PWD/$here/shots.mjs")
node $here/shoot.mjs "$name" "$width" "$range" "${PASSES:-6}"
python3 $here/cut.py "$name" "$name.mp4" "$width"
node $here/events_bo.mjs "out/trailer/$name.events.json"
