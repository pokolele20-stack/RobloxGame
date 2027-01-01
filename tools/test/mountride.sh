#!/usr/bin/env bash
# Как ломают езду верхом, настоящий клиент в облаке: bash tools/test/mountride.sh <вид>[:r6|tall|small]. Идёт по черновику из out/draft.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
f=out/preview/mountride_${1//:/_}.luau
{ cat tools/preview/head.luau; bash tools/preview/live.sh; sed "s/--ARG/$1/g" tools/test/mountride.luau; } > "$f"
bash tools/roblox/run_luau.sh "$f"
