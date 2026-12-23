#!/usr/bin/env bash
# Записывает клип: bash tools/promo/trailer/clip.sh <имя>[:число]; сцена в tools/promo/trailer/clips/<имя>.luau, итог out/trailer/<имя>.jsonl
set -euo pipefail
cd "$(dirname "$0")/../../.."
mkdir -p out/trailer
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
name=${1%%:*}; arg=${1#"$name"}; arg=${arg#:}; set -- "$name$arg"
here=tools/promo/trailer; scene="$here/clips/$name.luau"; [ -f "$here/takes/$name.luau" ] && scene="$here/take.luau $here/takes/$name.luau" # дубль ролика: камеру ставят потом (shots.mjs)
{ cat tools/preview/head.luau; echo "local ARG = '${arg:-0}'"; [ -f "$here/takes/$name.luau" ] || echo "ARG = tonumber(ARG)"; cat $here/rec.luau $scene; } > "out/trailer/$1.luau"
bash tools/roblox/run_luau.sh "out/trailer/$1.luau" > "out/trailer/$1.log" 2>&1 || { cat "out/trailer/$1.log"; exit 1; }
python3 -I - "out/trailer/$1" <<'PY'
import sys, ast, base64, subprocess
p = sys.argv[1]; line = open(p + '.log', encoding='utf-8').read(); head = line.split('\n')[0]
if not head.startswith('COMPLETE'): print(line[:1500]); sys.exit(1)
rest = line[len(head):].strip()
if rest: print(rest[:800])
raw = base64.b64decode(ast.literal_eval(head[len('COMPLETE '):head.rindex(' None')])['results'][0])
open(p + '.zst', 'wb').write(raw)
subprocess.run(['node', '-e', "const z=require('zlib'),f=require('fs');f.writeFileSync(process.argv[2],z.zstdDecompressSync(f.readFileSync(process.argv[1])))", p + '.zst', p + '.jsonl'], check=True)
print(p, len(raw) // 1024, 'КБ', sum(1 for _ in open(p + '.jsonl')), 'кадров')
PY
