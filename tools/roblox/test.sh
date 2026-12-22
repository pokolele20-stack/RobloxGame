#!/usr/bin/env bash
# Прогон tools/test/server.luau в настоящем Roblox. Нужен опубликованный билд.
cd "$(dirname "$0")/../.."
bash tools/roblox/run_luau.sh tools/test/server.luau | python3 -c "
import sys,ast
s=sys.stdin.read()
print(s.replace('\\\\n','\n'))"
