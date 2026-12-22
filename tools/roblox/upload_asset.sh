#!/usr/bin/env bash
# Загружает картинку или звук: bash tools/roblox/upload_asset.sh file.png Image image/png "Имя"  (звук: Audio audio/mpeg)
set -euo pipefail
. "$(dirname "$0")/common.sh"
req=$(python3 -c 'import json,sys; print(json.dumps({"assetType":sys.argv[2],"displayName":sys.argv[1],"description":"","creationContext":{"creator":{"userId":sys.argv[3]}}}))' "$4" "$2" "$RBX_USER")
r=$(curl -s -X POST -H "x-api-key: $RBX_KEY" --form-string "request=$req" -F "fileContent=@$1;type=$3" "$API/assets/v1/assets")
op=$(echo "$r" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("path",""))')
[ -n "$op" ] || { echo "$r"; exit 1; }
for _ in $(seq 1 25); do sleep 3; r=$(curl -s -H "x-api-key: $RBX_KEY" "$API/assets/v1/$op"); echo "$r" | grep -q '"done":true' && break; done
echo "$r" | python3 -c 'import sys,json; d=json.load(sys.stdin); r=d.get("response",{}); print(r.get("assetId") or d, r.get("moderationResult",{}).get("moderationState"))'
