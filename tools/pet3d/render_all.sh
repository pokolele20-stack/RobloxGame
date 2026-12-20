#!/bin/bash
# renders idle (48 frames, 3/4 view) and run (16 frames, side view), 4 workers, one frame per process
export T=$(cd "$(dirname "$0")" && pwd); cd "${WORK:-$PWD/out/pet3d}"; mkdir -p fr
job(){ # action frame az el scroll
  [ -f fr/$1_$(printf %03d $2).png ] || SCROLL=$5 python3 -I $T/render_fox.py -- fox_rigged.blend fr/$1_$(printf %03d $2).png $3 $4 $2 $1 1 1280x720 >/dev/null 2>&1; }
export -f job
( for f in $(seq 1 48); do echo "Idle $f -50 10 0"; done; for f in $(seq 1 16); do echo "Run $f 90 6 0.1"; done ) | xargs -P 4 -L 1 bash -c 'job $0 $1 $2 $3 $4'
ls fr | wc -l
