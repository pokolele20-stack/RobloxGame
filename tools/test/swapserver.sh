#!/usr/bin/env bash
# Смена мест на сервере: согласие, передача руля, итоги, обман и выход любого в любой миг. Начало берёт из pairserver.luau.
# RBX_VERSION=$(cat out/draft) bash tools/test/swapserver.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
{ sed '/^local r = call(a, "Duel.Ask"/,$d' tools/test/pairserver.luau; cat tools/test/swapserver.luau; } > out/swapserver.luau
bash tools/roblox/run_luau.sh out/swapserver.luau
