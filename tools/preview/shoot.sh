#!/usr/bin/env bash
# Кадры игры без Studio: клиент исполняется в облаке Roblox, выгрузка рисуется в Chromium.
# RBX_KEY_FILE=... WEB=<папка с node_modules three и шрифтами> bash tools/preview/shoot.sh run|camp ...
# Код берётся из опубликованного места: сначала tools/roblox/publish.sh.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
for s in "$@"; do (
  cat tools/preview/head.luau "tools/preview/scenes/$s.luau" > "out/preview/$s.luau"
  bash tools/roblox/run_luau.sh "out/preview/$s.luau" > "out/preview/$s.log" 2>&1
  python3 -I tools/preview/unpack.py "out/preview/$s.log" "out/preview/$s.json" && node tools/preview/render.mjs "$s"
) & done
wait
