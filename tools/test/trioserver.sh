#!/usr/bin/env bash
# Трое на сервере: приглашение двоих, монеты с ватрушки, оплата, выходы. Начало берёт из pairserver.luau.
# RBX_VERSION=$(cat out/draft) bash tools/test/trioserver.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
{ sed '/^local r = call(a, "Duel.Ask"/,$d' tools/test/pairserver.luau; cat tools/test/trioserver.luau; } > out/trioserver.luau
bash tools/roblox/run_luau.sh out/trioserver.luau
