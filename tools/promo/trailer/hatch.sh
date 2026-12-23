#!/usr/bin/env bash
# Переснимает только сцены вылупления и собирает ролик заново: bash tools/promo/trailer/hatch.sh [ролик] [ширина]
# Нужен черновик игры с новыми сценами (out/draft), RBX_KEY_FILE, WEB и чистая копия прошлого ролика out/trailer/<ролик>.clean.mp4: остальные кадры берутся из неё.
set -euo pipefail
cd "$(dirname "$0")/../../.."
name=${1:-promo2} width=${2:-1920} dir=out/trailer/$name.hatch
[ -f "out/trailer/$name.clean.mp4" ] || { echo "нет out/trailer/$name.clean.mp4: сначала make2.sh"; exit 1; }
for t in egg:sun_lion egg:inferno_dragon; do bash tools/promo/trailer/clip.sh $t; done
rm -rf "$dir"; mkdir -p "$dir"
ffmpeg -v error -i "out/trailer/$name.clean.mp4" -start_number 0 -q:v 1 "$dir/%05d.jpg"
range=$(node --input-type=module -e 'const m = await import(process.argv[1]); const s = m.SHOTS.filter(s => s.clip.startsWith("egg")); console.log(s[0].a + "-" + (s[s.length - 1].b - 1))' "$PWD/tools/promo/trailer/shots.mjs")
node tools/promo/trailer/shoot.mjs "$name.hatch" "$width" "$range" 5
python3 tools/promo/trailer/cut.py "$name.hatch" "$name.mp4" "$width"
rm -rf "$dir" "$dir.json"
