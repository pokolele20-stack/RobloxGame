#!/usr/bin/env bash
# Выезд верхом из двора, поза на 240 кадрах и шаг после схода: bash tools/test/mountout.sh [виды через запятую]. По черновику из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
f=out/preview/mountout_$(echo "${1:-all}" | cksum | cut -d' ' -f1).luau
{ cat tools/preview/head.luau; bash tools/preview/live.sh; sed "s/--ARG/${1:-}/g" tools/test/mountout.luau; } > "$f"
bash tools/roblox/run_luau.sh "$f"
