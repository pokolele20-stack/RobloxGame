#!/usr/bin/env bash
# Собирает место из репозитория и публикует его в Roblox. Содержимое места заменяется целиком.
# Запуск из корня репозитория: bash tools/roblox/publish.sh
# bash tools/roblox/publish.sh draft: сохранить черновую версию для предпросмотра, игроки её не получат. Номер версии ложится в out/draft.
set -euo pipefail
. "$(dirname "$0")/common.sh"
# Проверка Luau на типовые ошибки Roblox; при ошибке публикация не идёт.
[ -f vendor/lihfolk-v2/hooks/scripts/lihfolk-check.sh ] && sh vendor/lihfolk-v2/hooks/scripts/lihfolk-check.sh --scan src
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT # сборка весит 7 МБ, без уборки за две недели набралось 25 ГБ
out=$tmp/place.rbxl
rojo build default.project.json -o "$out"
kind=Published
[ "${1:-}" = draft ] && kind=Saved
# Облако иногда отвечает ошибкой 500: черновик пробуем ещё раз. Без номера падаем, иначе съёмка молча пойдёт на опубликованной версии.
for try in 1 2 3; do
r=$(rbx -w '\nHTTP %{http_code}' -X POST -H 'Content-Type: application/octet-stream' --data-binary @"$out" \
  "$API/universes/v1/$RBX_UNIVERSE/places/$RBX_PLACE/versions?versionType=$kind")
grep -q '"versionNumber"' <<< "$r" || [ $kind = Published ] || { sleep 5; continue; }
break
done
echo "$kind $r"
[ $kind = Published ] || { mkdir -p out; n=$(grep -o '"versionNumber":[0-9]*' <<< "$r" | grep -o '[0-9]*') || { rm -f out/draft; exit 1; }; echo "$n" > out/draft; }
