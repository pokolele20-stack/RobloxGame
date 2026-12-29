#!/usr/bin/env bash
# tools/decor/get.sh <сцена> <аргумент>: запуск в облаке, ответ в out/decor/<сцена><аргумент>.json
set -euo pipefail
cd "$(dirname "$0")/../.."
n=$1${2:-}
{ cat tools/preview/head.luau; python3 - "$1" "${2:-}" <<'P'
import sys,pathlib
t=pathlib.Path(f'tools/decor/{sys.argv[1]}.luau').read_text().replace('--ARG',sys.argv[2])
print(t.replace('--DRESS',pathlib.Path('tools/preview/dress.luau').read_text()))
P
} > out/decor/$n.luau
bash tools/roblox/run_luau.sh out/decor/$n.luau > out/decor/$n.log 2>&1
python3 -I - out/decor/$n <<'P'
import sys, ast, base64, subprocess
p = sys.argv[1]; line = open(p + '.log', encoding='utf-8').read(); head = line.split('\n')[0]
rest = line[len(head):].strip()
if not head.startswith('COMPLETE'): print(line[:1800]); sys.exit(1)
if rest: print(rest[:1200])
raw = base64.b64decode(ast.literal_eval(head[len('COMPLETE '):head.rindex(' None')])['results'][0])
open(p + '.zst', 'wb').write(raw)
subprocess.run(['node', '-e', "const z=require('zlib'),f=require('fs');f.writeFileSync(process.argv[2],z.zstdDecompressSync(f.readFileSync(process.argv[1])))", p + '.zst', p + '.json'], check=True)
print(p, len(raw)//1024, 'КБ')
P
