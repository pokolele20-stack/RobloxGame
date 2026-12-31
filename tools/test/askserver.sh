#!/usr/bin/env bash
# Дорога с вопросом на сервере. Начало берёт из pairserver.luau. RBX_VERSION=$(cat out/draft) bash tools/test/askserver.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
{ sed '/^local r = call(a, "Duel.Ask"/,$d' tools/test/pairserver.luau; sed "s/^local ZONE = 1/local ZONE = ${ZONE:-1}/" tools/test/askserver.luau; } > out/askserver${ZONE:-1}.luau
bash tools/roblox/run_luau.sh out/askserver${ZONE:-1}.luau
