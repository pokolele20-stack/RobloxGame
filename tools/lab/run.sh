#!/usr/bin/env bash
# Звери у вещей двора без облака и без Roblox: замер и лента кадров. Один раз собрать: tools/lab/build.sh.
#   tools/lab/run.sh check drum                     одна вещь, все звери, мелкие и выросшие (до минуты)
#   tools/lab/run.sh check all all both             всё сразу
#   tools/lab/run.sh play:drum:storm_wolf           лента 0,1 с в out/lab/play_drum_storm_wolf.png; дальше можно: grown, сторона, зерно, с, по, шаг, side|front|back|top
#   tools/lab/run.sh trace drum storm_wolf          числа по кадрам
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ "$1" == play:* ]]; then
	IFS=: read -r _ thing who <<< "$1"; shift
	out/lab/lab tools/lab/main.luau strip "$thing" "$who" "$@"
	python3 -I tools/lab/sheet.py "out/lab/play_${thing}_${who}.png"
else
	out/lab/lab tools/lab/main.luau "$@"
fi
