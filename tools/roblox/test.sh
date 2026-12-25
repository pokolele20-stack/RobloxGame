#!/usr/bin/env bash
# Прогон tools/test/server.luau в настоящем Roblox. Нужен опубликованный билд.
cd "$(dirname "$0")/../.."
# Приманки сторожа: если такое имя появится в клиенте, честные игроки получат выход.
if grep -rnF "$(grep -o 'TRAPS = {.*}' src/server/Game/Watch.luau | grep -o '"[^"]*"')" src/client src/first src/shared; then echo "ПРИМАНКА В КЛИЕНТЕ"; exit 1; fi
mkdir -p out && { echo 'PILOT = (function(require)'; cat tools/test/pilot.luau; echo 'end)(function(n) return require(game.ReplicatedStorage.Shared[n]) end)'; cat tools/test/server.luau; } > out/server.luau
bash tools/roblox/run_luau.sh out/server.luau | python3 -c "
import sys,ast
s=sys.stdin.read()
print(s.replace('\\\\n','\n'))"
