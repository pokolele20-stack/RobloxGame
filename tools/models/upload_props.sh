#!/usr/bin/env bash
# Загружает out/models/fbx/<id>.fbx в Roblox и пишет assetId в assets/models/<id>.json. Уже загруженные обновляет новой версией.
cd "$(dirname "$0")/../.."
one() {
  id=$1; old=$(python3 -c 'import json,sys;print(json.load(open(f"assets/models/{sys.argv[1]}.json"))["assetId"] or "")' "$id")
  r=$(bash tools/roblox/upload_model.sh "out/models/fbx/$id.fbx" "$id" $old 2>&1); echo "$id: $r"
  new=$(echo "$r" | sed -n 's/.*assetId \([0-9]\+\).*/\1/p')
  [ -n "$new" ] && python3 - "$id" "$new" <<'P'
import json,sys
p=f"assets/models/{sys.argv[1]}.json"; j=json.load(open(p)); j["assetId"]=int(sys.argv[2]); open(p,"w").write(json.dumps(j,ensure_ascii=False,indent=1)+"\n")
P
}
export -f one
printf '%s\n' "$@" | xargs -P3 -I{} bash -c 'one {}'
