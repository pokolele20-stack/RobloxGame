#!/usr/bin/env bash
# Раскадровка вылупления: запись движения в облаке, каждый пятый кадр из тридцати, лист out/preview/<имя>.jpg. Зовёт shoot.sh hatch:strip_<зверь>.
# STEP=2 рисует чаще, WIDE=960 крупнее, FROM=60 TO=90 только эти кадры (номер стоит на листе), COLS=8 в ряд.
# SCENE=reborn: сцена перерождения вместо появления.
# OWN=1: тело с аватара владельца игры, у него длинное бедро, короткая голень и высокая стопа. На стандартном теле ошибки ног не видны.
# DRESS=1: игроки в шапках и шарфах, для роликов.
# DRAW=1 не ходит в облако, рисует прошлую запись. Запись по черновику из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
a=$1; n=${a//,/_}; mkdir -p out/trailer out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
if [ -z "${DRAW:-}" ]; then
  { cat tools/preview/head.luau tools/promo/trailer/rec.luau; bash tools/preview/live.sh; case ${SCENE:-} in doze|hill|tower|drums|spring|bluff|walkrec|quilt|post) sed "s/--ARG/$a/g" tools/preview/scenes/places.luau;; esac; sed "s/--ARG/$a/g" "tools/preview/scenes/${SCENE:-strip}.luau"; } > "out/trailer/$n.luau"
  if [ -n "${OWN:-}" ]; then { cat tools/preview/own.luau; sed 's/game:GetService("Players"):CreateHumanoidModelFromDescription(/OwnBody(/g' "out/trailer/$n.luau"; } > "out/trailer/$n.own"; mv "out/trailer/$n.own" "out/trailer/$n.luau"; fi
  if [ -n "${DRESS:-}" ]; then { cat tools/preview/dress.luau; sed 's/game:GetService("Players"):CreateHumanoidModelFromDescription(/Dressed(/g' "out/trailer/$n.luau"; } > "out/trailer/$n.own"; mv "out/trailer/$n.own" "out/trailer/$n.luau"; fi
  bash tools/roblox/run_luau.sh "out/trailer/$n.luau" > "out/trailer/$n.log" 2>&1 || { head -c 1500 "out/trailer/$n.log"; exit 1; }
  python3 -I tools/promo/trailer/tape.py "out/trailer/$n"
fi
python3 -I tools/preview/bursts.py "out/trailer/$n.jsonl"
last=$(($(wc -l < "out/trailer/$n.jsonl") - 1))
list=${LIST:-$(python3 -c "print(','.join(map(str, range(${FROM:-1}, min(${TO:-$last}, $last) + 1, ${STEP:-5}))))")}
node tools/promo/trailer/render.mjs "$n" 1 "${WIDE:-480}" "$list"
python3 -I tools/preview/strip.py "out/preview/$n.jpg" "${COLS:-6}" out/trailer/"$n"/*.jpg
