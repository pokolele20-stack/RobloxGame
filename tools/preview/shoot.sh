#!/usr/bin/env bash
# Кадры игры без Studio: клиент исполняется в облаке Roblox, выгрузка рисуется в Chromium.
# RBX_KEY_FILE=... WEB=<папка с node_modules three и шрифтами> bash tools/preview/shoot.sh run|camp ...
# worlds:3,4 передаёт сцене список миров.
# Код берётся из рабочей папки: сначала сохраняется черновая версия места, игроки её не видят.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
bash tools/roblox/publish.sh draft | tail -2
export RBX_VERSION=$(cat out/draft)
for a in "$@"; do (
  # hatch:strip_<зверь>: раскадровка движения, 6 кадров в секунду (tools/preview/strip.sh).
  case $a in hatch:strip_*) exec bash tools/preview/strip.sh "${a#hatch:}";; reborn:strip*) SCENE=reborn exec bash tools/preview/strip.sh "reborn_${a#reborn:}";; esac
  s=${a%%:*} s=$s$(tr -dc a-z0-9 <<< "${a#"$s"}")
  python3 -I - "$s" "$a" <<'PY'
import sys, pathlib
s, a = sys.argv[1], (sys.argv[2] + ':').split(':', 1); main = pathlib.Path('src/client/Main.client.luau').read_text().replace('--!strict', '').replace('script.Parent.', 'Client.').replace('RunService.RenderStepped:Connect(function', '_G.Step = (function')
pathlib.Path(f'out/preview/{s}.luau').write_text(pathlib.Path('tools/preview/head.luau').read_text() + '\n' + pathlib.Path(f'tools/preview/scenes/{a[0]}.luau').read_text().replace('--MAIN', main).replace('--DUO', pathlib.Path('tools/preview/duo.luau').read_text()).replace('--ARG', a[1].rstrip(':')))
PY
  bash tools/roblox/run_luau.sh "out/preview/$s.luau" > "out/preview/$s.log" 2>&1
  python3 -I tools/preview/unpack.py "out/preview/$s.log" "out/preview/$s.json" && node tools/preview/render.mjs "$s"
) & done
wait
