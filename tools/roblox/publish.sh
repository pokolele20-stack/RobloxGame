#!/usr/bin/env bash
# Собирает место из репозитория и публикует его в Roblox. Содержимое места заменяется целиком.
# Запуск из корня репозитория: bash tools/roblox/publish.sh
# bash tools/roblox/publish.sh draft: сохранить черновую версию для предпросмотра, игроки её не получат. Номер версии ложится в out/draft.
set -euo pipefail
. "$(dirname "$0")/common.sh"
# Проверка Luau на типовые ошибки Roblox; при ошибке публикация не идёт.
[ -f vendor/lihfolk-v2/hooks/scripts/lihfolk-check.sh ] && sh vendor/lihfolk-v2/hooks/scripts/lihfolk-check.sh --scan src
out=$(mktemp -d)/place.rbxl
rojo build default.project.json -o "$out"
kind=Published
[ "${1:-}" = draft ] && kind=Saved
r=$(curl -s -w '\nHTTP %{http_code}' -X POST -H "x-api-key: $RBX_KEY" -H 'Content-Type: application/octet-stream' --data-binary @"$out" \
  "$API/universes/v1/$RBX_UNIVERSE/places/$RBX_PLACE/versions?versionType=$kind")
echo "$kind $r"
[ $kind = Published ] || { mkdir -p out; grep -o '"versionNumber":[0-9]*' <<< "$r" | grep -o '[0-9]*' > out/draft; }
