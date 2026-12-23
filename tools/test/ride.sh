#!/usr/bin/env bash
# Заезды клиента и сервера вместе, четырьмя частями, по две сразу: bash tools/test/ride.sh   Исполняет черновую версию из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
for h in 1 2 3 4; do
  f=$(mktemp --suffix .luau); sed "s/--HALF/$h/" tools/test/ride.luau > "$f"
  bash tools/roblox/run_luau.sh "$f" > "out/ride$h.txt" 2>&1 &
  [ $((h % 2)) = 0 ] && wait
done
cat out/ride[1-4].txt
