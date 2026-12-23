#!/usr/bin/env bash
# Меряет длину каждого зверя на бегу и пишет src/client/Stretch.luau. Повторять после перелепки зверей или правки бега (сначала publish.sh).
set -euo pipefail
cd "$(dirname "$0")/../.."
f=$(mktemp --suffix .luau)
cat tools/preview/head.luau tools/anim/stretch.luau > "$f"
bash tools/roblox/run_luau.sh "$f" | python3 -I -c "
import sys, re, pathlib
rows = re.findall(r'(\w+ = \{ [\d.]+, [\d.]+ \},)', sys.stdin.read()); assert len(rows) > 30, rows
pathlib.Path('src/client/Stretch.luau').write_text('--!strict\n-- Пишет tools/anim/stretch.sh: доли роста от середины зверя до носа и до хвоста на бегу.\nreturn {\n' + ''.join('\t' + r + '\n' for r in rows) + '} :: { [string]: { number } }\n'); print(len(rows))"
rm "$f"
