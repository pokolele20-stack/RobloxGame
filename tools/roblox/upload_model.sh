#!/usr/bin/env bash
# Загружает FBX как Model. Новый ассет: bash tools/roblox/upload_model.sh file.fbx "Имя"
# Новая версия существующего: bash tools/roblox/upload_model.sh file.fbx "" <assetId>
set -euo pipefail
. "$(dirname "$0")/common.sh"
file=$1; name=${2:-}; id=${3:-}
if [ -n "$id" ]; then
  r=$(curl -s -X PATCH -H "x-api-key: $RBX_KEY" --form-string "request={\"assetId\":\"$id\"}" -F "fileContent=@$file;type=model/fbx" "$API/assets/v1/assets/$id")
else
  req=$(python3 -c 'import json,sys; print(json.dumps({"assetType":"Model","displayName":sys.argv[1],"description":"","creationContext":{"creator":{"userId":sys.argv[2]}}}))' "$name" "$RBX_USER")
  r=$(curl -s -X POST -H "x-api-key: $RBX_KEY" --form-string "request=$req" -F "fileContent=@$file;type=model/fbx" "$API/assets/v1/assets")
fi
op=$(echo "$r" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("path",""))')
[ -n "$op" ] || { echo "$r"; exit 1; }
for _ in $(seq 1 30); do sleep 4; r=$(curl -s -H "x-api-key: $RBX_KEY" "$API/assets/v1/$op"); echo "$r" | grep -q '"done":true' && break; done
echo "$r" | python3 -c 'import sys,json; d=json.load(sys.stdin).get("response",{}); print("assetId", d.get("assetId"), "revision", d.get("revisionId"), "moderation", d.get("moderationResult",{}).get("moderationState"))'
