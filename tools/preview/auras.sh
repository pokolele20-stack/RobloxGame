#!/usr/bin/env bash
# Сияния ступеней из настоящего кода игры: bash tools/preview/auras.sh rec 41…48 (кадры), 51…58 (стоя), 61…68 (бег), вторая цифра это ступень, затем draw <то же число> [ширина] [высота] [куски].
# Черновая версия места должна быть свежей: bash tools/roblox/publish.sh draft
set -euo pipefail
cd "$(dirname "$0")/../.."; mkdir -p out/trailer; do=$1 n=$2
if [ "$do" = rec ]; then
  export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
  { cat tools/preview/head.luau; echo "local ARG = $n"; cat tools/promo/trailer/rec.luau tools/promo/trailer/clips/auras.luau; } > "out/trailer/aura$n.luau"
  bash tools/roblox/run_luau.sh "out/trailer/aura$n.luau" > "out/trailer/aura$n.log" 2>&1 || { cat "out/trailer/aura$n.log"; exit 1; }
  python3 -I - "out/trailer/aura$n" <<'PY'
import sys, ast, json, base64, subprocess
p = sys.argv[1]; line = open(p + '.log', encoding='utf-8').read(); head = line.split('\n')[0]
if not head.startswith('COMPLETE'): print(line[:1800]); sys.exit(1)
rest = line[len(head):].strip()
if rest: print(rest[:800])
for i, z in enumerate(json.loads(ast.literal_eval(head[len('COMPLETE '):head.rindex(' None')])['results'][0])):
    q = f'{p}_{i + 1}'; open(q + '.zst', 'wb').write(base64.b64decode(z))
    subprocess.run(['node', '-e', "const z=require('zlib'),f=require('fs');f.writeFileSync(process.argv[2],z.zstdDecompressSync(f.readFileSync(process.argv[1])))", q + '.zst', q + '.jsonl'], check=True)
    print(q, sum(1 for _ in open(q + '.jsonl')), 'кадров')
PY
else
  for i in ${5:-1 2 3 4 5 6}; do HEIGHT=${4:-600} node tools/promo/trailer/render.mjs "aura${n}_$i" 1 "${3:-800}"; done
fi
