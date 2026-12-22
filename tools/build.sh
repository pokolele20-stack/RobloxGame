#!/usr/bin/env bash
# Проверка типов и сборка места. Итог: out/place.rbxl
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p out
rojo sourcemap default.project.json -o out/sourcemap.json
~/lt/luau-lsp analyze --definitions=@roblox="$HOME/lt/globalTypes.d.luau" --sourcemap=out/sourcemap.json --ignore='vendor/**' --no-strict-dm-types src
rojo build default.project.json -o out/place.rbxl
