#!/usr/bin/env bash
# Запускает Luau-скрипт в месте без Studio и печатает состояние, результат и логи.
# Запуск: bash tools/roblox/run_luau.sh script.luau
# RBX_VERSION=<номер> исполняет эту версию места, без него последнюю опубликованную.
# Строка --RACER в скрипте заменяется ездоком для гонки вдвоём (tools/test/racer.luau).
# Место не сохраняется: всё, что скрипт создал в игре, исчезает после задачи. Ассеты, созданные через AssetService, остаются.
set -euo pipefail
. "$(dirname "$0")/common.sh"
body=$(mktemp); trap 'rm -f "$body"' EXIT
python3 -c 'import json,sys; r = open(sys.argv[3], encoding="utf-8").read(); json.dump({"script": open(sys.argv[1], encoding="utf-8").read().replace("--RACER", "local Racer = (function()\n" + r + "\nend)()")}, open(sys.argv[2], "w"))' "$1" "$body" "$(dirname "$0")/../test/racer.luau"
# Слишком частые задачи Roblox отклоняет: ждём и пробуем снова.
for _ in $(seq 1 40); do
r=$(rbx -X POST -H 'Content-Type: application/json' --data-binary @"$body" "$API/cloud/v2/universes/$RBX_UNIVERSE/places/$RBX_PLACE${RBX_VERSION:+/versions/$RBX_VERSION}/luau-execution-session-tasks")
t=$(echo "$r" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("path",""))')
[ -n "$t" ] && break; sleep 10
done
[ -n "$t" ] || { echo "$r"; exit 1; }
for _ in $(seq 1 120); do
  sleep 4
  r=$(rbx "$API/cloud/v2/$t")
  st=$(echo "$r" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("state"))')
  [ "$st" = PROCESSING ] || [ "$st" = QUEUED ] || break
done
echo "$r" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("state"), d.get("output"), d.get("error"))'
rbx "$API/cloud/v2/$t/logs?maxPageSize=100" | python3 -c 'import sys,json; [print(m) for l in json.load(sys.stdin).get("luauExecutionSessionTaskLogs",[]) for m in l.get("messages",[])]'
