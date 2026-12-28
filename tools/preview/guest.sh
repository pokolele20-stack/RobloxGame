#!/usr/bin/env bash
# Образцы для гостя: черновая сцена tools/preview/guest/<Имя>.luau вшивается прямо в запись, в игру ничего не попадает.
# guest.sh PantherTreat film      запись во дворе камерой сцены; bare: на голом полу для замеров; side, near, front: с другой стороны
# STEP, COLS, WIDE, FROM, TO, DRAW, OWN_BODY=1 как в strip.sh.
set -euo pipefail
cd "$(dirname "$0")/../.."
file=$1; view=${2:-film}; n=${file}_${view}; mkdir -p out/trailer out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
[ -f out/preview/kits_own.json ] || python3 -I tools/preview/guest/kit.py > /dev/null 2>&1
if [ -z "${DRAW:-}" ]; then
  python3 -I - "$file" "$view" > "out/trailer/$n.luau" <<'P'
import sys, json, pathlib
file, view = sys.argv[1:]; read = lambda p: pathlib.Path(p).read_text()
box = json.dumps(json.loads(read('tools/preview/guest/box.json')), separators=(',', ':'))
print(read('tools/preview/head.luau') + read('tools/promo/trailer/rec.luau'))
print(f"local BOX = game:GetService('HttpService'):JSONDecode([==[{box}]==])\nlocal BITS = (function()\n{read('tools/preview/guest/Bits.luau')}\nend)()\nlocal RUN_ = (function()\n{read('tools/preview/guest/Run.luau')}\nend)()\nlocal DRAFT = (function(script)\n{read(f'tools/preview/guest/{file}.luau')}\nend)({{ Parent = Client.cuddles:FindFirstChild('Kit') and setmetatable({{ Parent = Client }}, {{ __index = function(_, k) return Client.cuddles:FindFirstChild(k) end }}) }})")
print(read('tools/preview/scenes/guest.luau').replace('--ARG', view))
P
  if [ -n "${OWN_BODY:-}" ]; then { cat tools/preview/own.luau; sed 's/game:GetService("Players"):CreateHumanoidModelFromDescription(/OwnBody(/g' "out/trailer/$n.luau"; } > "out/trailer/$n.own"; mv "out/trailer/$n.own" "out/trailer/$n.luau"; fi
  bash tools/roblox/run_luau.sh "out/trailer/$n.luau" > "out/trailer/$n.log" 2>&1 || { head -c 1500 "out/trailer/$n.log"; exit 1; }
  python3 -I tools/promo/trailer/tape.py "out/trailer/$n" || { head -c 1500 "out/trailer/$n.log"; exit 1; }
fi
python3 -I tools/preview/bursts.py "out/trailer/$n.jsonl"
[ -n "${NODRAW:-}" ] && exit 0
last=$(($(wc -l < "out/trailer/$n.jsonl") - 1))
list=$(python3 -c "print(','.join(map(str, range(${FROM:-1}, min(${TO:-$last}, $last) + 1, ${STEP:-5}))))")
OWN=1 PLAIN=1 node tools/promo/trailer/render.mjs "$n" 1 "${WIDE:-480}" "$list" | tail -1
python3 -I tools/preview/strip.py "out/preview/$n.jpg" "${COLS:-6}" out/trailer/"$n"/*.jpg | tail -1
