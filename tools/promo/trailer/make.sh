#!/usr/bin/env bash
# Промо-ролик одной командой: черновик игры → запись клипов в Roblox → кадры → монтаж по долям → звук.
#   bash tools/promo/trailer/make.sh            1920×1080, out/trailer/promo.mp4 (полчаса: запись 6 минут, остальное кадры)
#   bash tools/promo/trailer/make.sh 960        черновик минут за десять, out/trailer/promo_960.mp4
#   bash tools/promo/trailer/make.sh 1920 keep  клипы уже записаны: только кадры, монтаж и звук
# Нужны RBX_KEY_FILE, WEB (playwright, three, шрифты) и готовые out/models, out/sound, out/preview, out/ui.
# Порядок планов и такты: SHOTS в make.py. Что происходит в кадре и где камера: clips/*.luau.
set -euo pipefail
cd "$(dirname "$0")/../../.."
if [ "${2:-}" != keep ]; then
  bash tools/roblox/publish.sh draft
  for c in film gate chase leap smash wild hatch tier worlds dragon catch; do
    for try in 1 2 3 4 5; do bash tools/promo/trailer/clip.sh $c && continue 2; done # облако под нагрузкой отвечает пустой ошибкой
    echo "клип $c не записался"; exit 1
  done
fi
python3 tools/promo/trailer/make.py "${1:-1920}"
