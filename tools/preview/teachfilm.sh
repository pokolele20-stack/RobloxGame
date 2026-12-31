#!/usr/bin/env bash
# Ролик обучения в стройке: out/preview/build_teach_<phone|pc>_<ru|en>.mp4, 15 кадров в секунду. Запуск: teachfilm.sh phone:ru
set -euo pipefail
cd "$(dirname "$0")/../.."
size=${1%%:*} ru=${1##*:}
[ -n "${SKIP:-}" ] || rm -f out/preview/build_"${size}"_f*_"$ru".png # SKIP=1: дорисовать то, на чём прервалось
JOBS=${JOBS:-2} DPR=${DPR:-1.5} bash tools/preview/shoot.sh "build:$size:teach:$ru:film" > "out/film_$size$ru.log" 2>&1 || { tail -5 "out/film_$size$ru.log"; exit 1; }
grep -q "^Node.js" "out/film_$size$ru.log" && { tail -12 "out/film_$size$ru.log"; exit 1; }
ffmpeg -loglevel error -y -framerate 15 -i "out/preview/build_${size}_f%03d_$ru.png" -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -c:v libx264 -pix_fmt yuv420p -crf 20 "out/preview/build_teach_${size}_$ru.mp4"
rm -f out/preview/buildphoneteach*film* out/preview/buildpcteach*film*
echo "out/preview/build_teach_${size}_$ru.mp4"
