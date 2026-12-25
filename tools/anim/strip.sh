#!/bin/bash
# Раскадровка бега хранителей: один круг сбоку и спереди. tools/anim/strip.sh id [id ...] -> out/anim/strip/<id>.jpg. N кадров (8), YAWS углы камеры, OLD=1 прежний бег. SCENE=wake SPAN=с,по HUNTER=1: другие сцены.
cd "$(dirname "$0")/../.."
export STRIP=${N:-8} YAWS=${YAWS:--1.5708,3.14159} W=${W:-420} H=${H:-330}
for i in "$@"; do
	python3 tools/anim/film.py ${SCENE:-hunt} "$i" || exit 1
	python3 -I - "$i" "$STRIP" "$YAWS" <<'P'
import sys
from PIL import Image
i, n, y = sys.argv[1], int(sys.argv[2]), len(sys.argv[3].split(','))
F = [[Image.open(f'out/anim/strip/{i}_{r}_{k}.jpg') for k in range(n)] for r in range(y)]; w, h = F[0][0].size; half = (n + 1) // 2
o = Image.new('RGB', (w * half, h * 2 * y))
for r in range(y):
    for k in range(n): o.paste(F[r][k], (k % half * w, (r * 2 + k // half) * h))
o.save(f'out/anim/strip/{i}.jpg', quality=90)
P
done
