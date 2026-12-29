#!/usr/bin/env bash
# Просмотр: try.sh <лист> <в ряд> <ширина> <какие кадры shoot.mjs> [проходов]. Кадры снимаются раз и сразу складываются в out/reel/<лист>.jpg.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
export CUT=${CUT:-reel}
rm -rf "out/trailer/try_$1"
timeout ${LIM:-240} node tools/promo/trailer/shoot.mjs "try_$1" "${W:-640}" "$4" "${5:-1}" | tail -3
python3 -I tools/promo/trailer/reel/sheet.py "out/reel/$1.jpg" "$2" "$3" out/trailer/"try_$1"/*.jpg
rm -rf "out/trailer/try_$1"
