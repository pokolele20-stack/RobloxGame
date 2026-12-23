#!/usr/bin/env bash
# Записывает дубли ролика: bash tools/promo/trailer/takes.sh [имена]. Без имён все. По одному: облачная задача одна.
cd "$(dirname "$0")/../../.."
for t in ${@:-catalog lair egg:sun_lion egg:inferno_dragon egg:crystal_dragon train start chase leap rush ramp gate2 worlds:3 worlds:4 worlds:5 worlds:6 worlds:7 worlds:8 pounce}; do bash tools/promo/trailer/clip.sh "$t" || echo "не записан: $t"; done
