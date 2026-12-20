#!/usr/bin/env bash
# Собирает место из репозитория и публикует его в Roblox. Содержимое места заменяется целиком.
# Запуск из корня репозитория: bash tools/roblox/publish.sh
set -euo pipefail
. "$(dirname "$0")/common.sh"
out=$(mktemp -d)/place.rbxl
rojo build default.project.json -o "$out"
curl -s -w '\nHTTP %{http_code}\n' -X POST -H "x-api-key: $RBX_KEY" -H 'Content-Type: application/octet-stream' --data-binary @"$out" \
  "$API/universes/v1/$RBX_UNIVERSE/places/$RBX_PLACE/versions?versionType=Published"
