#!/usr/bin/env bash
# Как ломают окно «С другом веселее», настоящий клиент в облаке по черновику из out/draft: bash tools/test/duofaults.sh. Закрытие посреди сборки, заезд и нескачанные модели проверяет buttons (часть с «вдвоём»).
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
cat tools/preview/head.luau tools/test/duofaults.luau > out/preview/duofaults.luau
bash tools/roblox/run_luau.sh out/preview/duofaults.luau
