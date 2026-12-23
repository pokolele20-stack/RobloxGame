#!/usr/bin/env bash
# Заезды клиента и сервера вместе, четырьмя частями: bash tools/test/ride.sh   Исполняет черновую версию из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
for h in 1 2 3 4; do
  (echo "_G.ONLY = { $h, $((h + 4)) }"; cat tools/test/ride.luau) > "out/ride$h.luau"
  bash tools/roblox/run_luau.sh "out/ride$h.luau" | tee "out/ride$h.txt"
done
