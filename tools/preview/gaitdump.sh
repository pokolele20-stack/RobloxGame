#!/usr/bin/env bash
# bash tools/preview/gaitdump.sh storm_wolf: путь таза и плеч за шаг в out/gait_<вид>.json
set -euo pipefail
cd "$(dirname "$0")/../.."
n=$(grep -n "^-- 0. Сколько ждёт" tools/test/mountride.luau | cut -d: -f1)
{ cat tools/preview/head.luau; head -n $((n-2)) tools/test/mountride.luau; cat tools/preview/gaitdump.luau; } | sed "s/--ARG/$1/g" > out/gaitdump.luau
RBX_VERSION=${RBX_VERSION:-$(cat out/draft)} bash tools/roblox/run_luau.sh out/gaitdump.luau > out/gaitdump.txt 2>&1
python3 - "$1" <<'P'
import re,sys
t=open('out/gaitdump.txt').read(); m=re.search(r'GAIT(.*?)END',t,re.S)
if not m: print(t[-1500:]); sys.exit(1)
open('out/gait_%s.json'%sys.argv[1],'w').write(m.group(1)); print('ok',len(m.group(1)))
P
