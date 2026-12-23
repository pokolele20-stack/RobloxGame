#!/usr/bin/env bash
# Прогон tools/test/server.luau в настоящем Roblox. Нужен опубликованный билд.
cd "$(dirname "$0")/../.."
# Приманки сторожа: если такое имя появится в клиенте, честные игроки получат выход.
if grep -rnF "$(grep -o 'TRAPS = {.*}' src/server/Game/Watch.luau | grep -o '"[^"]*"')" src/client src/first src/shared; then echo "ПРИМАНКА В КЛИЕНТЕ"; exit 1; fi
bash tools/roblox/run_luau.sh tools/test/server.luau | python3 -c "
import sys,ast
s=sys.stdin.read()
print(s.replace('\\\\n','\n'))"
