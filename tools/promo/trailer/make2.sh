#!/usr/bin/env bash
# Весь ролик одной командой: дубли в облаке Roblox, кадры, монтаж, замеры.
#   bash tools/promo/trailer/make2.sh             1920×1080, out/trailer/promo2.mp4
#   bash tools/promo/trailer/make2.sh 640 keep    черновик по готовым дублям, каждый второй кадр, out/trailer/promo2_640.mp4
# Нужны RBX_KEY_FILE, WEB, out/draft (версия игры), out/models, out/sound, out/preview.
set -euo pipefail
cd "$(dirname "$0")/../../.."
width=${1:-1920}; name=promo2; which=all; passes=5
[ "$width" = 1920 ] || { name=promo2_$width; which=/2; passes=4; }
[ "${2:-}" = keep ] || bash tools/promo/trailer/takes.sh
KEEP=1 node tools/promo/trailer/shoot.mjs "$name" "$width" $which $passes
python3 tools/promo/trailer/cut.py "$name" "$name.mp4" "$width"
python3 tools/promo/trailer/check2.py "$name" "$name.mp4"
rm -rf "out/trailer/$name"
