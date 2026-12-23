#!/usr/bin/env bash
# Размеры и места деталей всех предметов из опубликованного места -> out/promo/props.json. Нужен RBX_KEY_FILE.
set -euo pipefail
cd "$(dirname "$0")/../.."; mkdir -p out/promo
cat tools/preview/head.luau - > out/promo/props.luau <<'L'
local o = {}
for _, m in RS.Models:GetChildren() do
	if not m:IsA("Model") or m:GetAttribute("Skin") then continue end
	local l = {} dumpParts(m, l) o[m.Name] = { parts = l }
end
return H:JSONEncode(o)
L
bash tools/roblox/run_luau.sh out/promo/props.luau > out/promo/props.log 2>&1
python3 -I tools/preview/unpack.py out/promo/props.log out/promo/props.json
