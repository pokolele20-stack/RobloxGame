#!/usr/bin/env bash
# Яйцо у третьего, настоящий клиент в облаке по черновику из out/draft: поймал, выронил, сошёл на ходу, всех поймали. Ничего не зависло, не задвоилось, друг всё это время кидает снежки.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p out/preview
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
f=out/preview/eggtow_$1.luau
{ cat tools/preview/head.luau; sed 's/--ARG/miss_1_start_trio/g' tools/preview/scenes/egg.luau | sed '/^cut("go")/,$d'; echo "local part = \"$1\""; cat tools/test/eggtow.luau; } > "$f"
bash tools/roblox/run_luau.sh "$f" | sed 's/\\n/\n/g' | grep -E "ok  |FAIL|rror"
