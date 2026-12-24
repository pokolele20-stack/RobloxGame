#!/usr/bin/env bash
# Переснимает только сцены вылупления и собирает ролик заново: bash tools/promo/trailer/hatch.sh [ролик] [ширина]
# Нужен черновик игры с новыми сценами (out/draft), RBX_KEY_FILE, WEB и чистая копия прошлого ролика out/trailer/<ролик>.clean.mp4: остальные кадры берутся из неё.
set -euo pipefail
cd "$(dirname "$0")/../../.."
name=${1:-promo2} width=${2:-1920} dir=out/trailer/$name.hatch
[ -f "out/trailer/$name.clean.mp4" ] || { echo "нет out/trailer/$name.clean.mp4: сначала make2.sh"; exit 1; }
bash tools/promo/trailer/takes.sh egg:sun_lion egg:inferno_dragon
rm -rf "$dir"; mkdir -p "$dir"
ffmpeg -v error -i "out/trailer/$name.clean.mp4" -vf "scale=in_color_matrix=bt709:out_color_matrix=bt601:out_range=pc,format=yuvj444p" -start_number 0 -q:v 1 "$dir/%05d.jpg" # jpg читают по матрице 601, иначе уходит цвет
range=$(node --input-type=module -e 'const m = await import(process.argv[1]); const s = m.SHOTS.filter(s => s.clip.startsWith("egg")); console.log(s[0].a + "-" + (s[s.length - 1].b - 1))' "$PWD/tools/promo/trailer/shots.mjs")
node tools/promo/trailer/shoot.mjs "$name.hatch" "$width" "$range" 6
python3 tools/promo/trailer/cut.py "$name.hatch" "$name.mp4" "$width"
[ -n "${KEEP_FRAMES:-}" ] || rm -rf "$dir" "$dir.json"
