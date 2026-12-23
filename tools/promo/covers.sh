#!/usr/bin/env bash
# Загружает иконку и обложки из out/promo и ставит их месту: bash tools/promo/covers.sh
# Порядок обложек ниже такой же, как на странице игры. Номера картинок пишет в out/promo/uploaded.txt.
set -euo pipefail
cd "$(dirname "$0")/../.."
. tools/roblox/common.sh
up() { # файл имя -> номер картинки
  local r op
  r=$(curl -s -X POST -H "x-api-key: $RBX_KEY" --form-string "request=$(python3 -c 'import json,sys; print(json.dumps({"assetType":"Image","displayName":sys.argv[1],"description":"","creationContext":{"creator":{"userId":sys.argv[2]},"assetPrivacy":"OpenUse"}}))' "$2" "$RBX_USER")" -F "fileContent=@$1;type=image/png" "$API/assets/v1/assets")
  op=$(python3 -c 'import sys,json; print(json.loads(sys.argv[1]).get("path",""))' "$r"); [ -n "$op" ] || { echo "$r" >&2; return 1; }
  for _ in $(seq 1 25); do sleep 3; r=$(curl -s -H "x-api-key: $RBX_KEY" "$API/assets/v1/$op"); echo "$r" | grep -q '"done":true' && break; done
  python3 -c 'import sys,json; r=json.loads(sys.argv[1]).get("response",{}); print(r["assetId"]); print(sys.argv[2], r["assetId"], r.get("moderationResult",{}).get("moderationState"), file=sys.stderr)' "$r" "$2"
}
patch() { curl -s -X PATCH -H "x-api-key: $RBX_KEY" -F "request=$2;type=application/json" "$API/assets/v1/assets/$RBX_PLACE?updateMask=$1"; echo; }
icon=$(up out/promo/icon.png "Race a Yeti icon"); echo "icon $icon" > out/promo/uploaded.txt
list=
while IFS='|' read -r name text; do
  id=$(up "out/promo/$name.png" "Race a Yeti $name"); echo "$name $id" >> out/promo/uploaded.txt
  list="$list${list:+,}{\"asset\":\"assets/$id\",\"altText\":\"$text\"}"
done <<'EOF'
chase|A yeti chases a sled pulled by a wolf and a lion
tame|Catching up with a wild forest stag
giants|A tiny jerboa next to giant rare pets
lava|A dragon flies over a sled by a volcano
eggs|Holding up a glowing space egg
EOF
patch icon "{\"assetId\":\"$RBX_PLACE\",\"icon\":\"assets/$icon\"}"
patch previews "{\"assetId\":\"$RBX_PLACE\",\"previews\":[$list]}"
sleep 5; for m in icon previews; do curl -s -H "x-api-key: $RBX_KEY" "$API/assets/v1/assets/$RBX_PLACE?readMask=$m"; echo; done
