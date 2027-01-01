#!/usr/bin/env bash
# Доходит ли игрок до зверя среди вещей двора: bash tools/test/petway.sh [двор 1..4] [тройка зверей 1..3]. По черновику из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
f=out/preview/petway_${1:-3}_${2:-0}.luau
{ cat tools/preview/head.luau; bash tools/preview/live.sh; sed "s/--ARG/${1:-3}/g;s/--PART/${2:-0}/g" tools/test/petway.luau; } > "$f"
bash tools/roblox/run_luau.sh "$f"
