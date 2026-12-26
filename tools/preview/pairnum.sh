#!/usr/bin/env bash
# Сцена посадки друга числами: pairnum.sh <мир>..., например pairnum.sh 1 2 3. Шестьдесят кадров в секунду, без картинок, правила в pairnum.py.
# RBX_VERSION=1279 меряет старый черновик. SLED=husky другие сани, RATE=24 другой шаг, DRY=1 не ходит в облако.
set -euo pipefail
cd "$(dirname "$0")/../.."
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
mkdir -p out/trailer
one() {
  local a="drive_$1_${SLED:-start}_f${RATE:-60}" n="num_$1_${SLED:-start}_f${RATE:-60}_$RBX_VERSION"
  if [ -z "${DRY:-}" ]; then
    { cat tools/preview/head.luau tools/promo/trailer/rec.luau; sed "s/--ARG/$a/g" tools/preview/scenes/pair.luau; } > "out/trailer/$n.luau"
    bash tools/roblox/run_luau.sh "out/trailer/$n.luau" > "out/trailer/$n.log" 2>&1 || { head -c 900 "out/trailer/$n.log"; return 1; }
    python3 -I tools/promo/trailer/tape.py "out/trailer/$n" > /dev/null
  fi
  python3 -I tools/preview/pairnum.py "out/trailer/$n.jsonl" "$1" > "out/trailer/$n.txt" 2>&1
}
for w in "$@"; do one "$w" & done; wait
for w in "$@"; do cat "out/trailer/num_${w}_${SLED:-start}_f${RATE:-60}_$RBX_VERSION.txt"; done
