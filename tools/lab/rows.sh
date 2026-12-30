#!/usr/bin/env bash
# Несколько зверей у одной вещи рядами: tools/lab/rows.sh drum small "storm_wolf frost_jerboa" [с] [по] [шаг] [зум] [вид] -> out/lab/rows_drum.png. ST=3: сторона, SEED=0: зерно
set -euo pipefail
cd "$(dirname "$0")/../.."
thing=$1 size=$2 who=$3 from=${4:-0.4} to=${5:-6} step=${6:-0.4} zoom=${7:-1.1} view=${8:-side}
n=$(python3 -I -c "print(int(($to-$from)/$step+1e-6)+1)")
rm -f out/lab/row_*.png
i=0
for s in $who; do
	out/lab/lab tools/lab/main.luau strip "$thing" "$s" "$size" "${ST:-0}" "${SEED:-$((i % 5))}" "$from" "$to" "$step" "$view" 220 180 "$n" "$zoom" > /dev/null
	python3 -I tools/lab/sheet.py "out/lab/row_$(printf %02d $i).png" > /dev/null
	i=$((i + 1))
done
python3 -I - "out/lab/rows_$thing.png" out/lab/row_*.png <<'P'
import sys
from PIL import Image
a = [Image.open(f) for f in sys.argv[2:]]
o = Image.new('RGB', (max(x.width for x in a), sum(x.height for x in a)), 'white'); y = 0
for x in a: o.paste(x, (0, y)); y += x.height
o.save(sys.argv[1]); print(sys.argv[1], o.size)
P
rm -f out/lab/row_*.png
