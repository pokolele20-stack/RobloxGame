#!/usr/bin/env bash
# Ошибки с экранов игроков за версию места. Запуск: bash tools/roblox/faults.sh <номер версии>
f=$(mktemp --suffix=.luau)
sed "s/VERSION\")/$1\")/" "$(dirname "$0")/../test/faults.luau" > "$f"
bash "$(dirname "$0")/run_luau.sh" "$f" | sed 's/\\n/\n/g'
