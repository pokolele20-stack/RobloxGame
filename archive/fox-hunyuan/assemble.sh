#!/bin/bash
# idle loop twice (4 s) + run loop six times (4 s) -> show/fox_kitsune.mp4, 24 fps
T=$(cd "$(dirname "$0")" && pwd); cd "${WORK:-$PWD/out/pet3d}"; rm -rf seq; mkdir -p seq show; n=0
for l in 1 2; do for f in $(seq 1 48); do n=$((n+1)); ln -s ../fr/Idle_$(printf %03d $f).png seq/$(printf %04d $n).png; done; done
for l in 1 2 3 4 5 6; do for f in $(seq 1 16); do n=$((n+1)); ln -s ../fr/Run_$(printf %03d $f).png seq/$(printf %04d $n).png; done; done
ffmpeg -y -loglevel error -framerate 24 -i seq/%04d.png -c:v libx264 -pix_fmt yuv420p -crf 18 show/fox_kitsune.mp4 && ffprobe -v error -show_entries stream=nb_frames,width,height,r_frame_rate -of csv=p=0 show/fox_kitsune.mp4; ls -la show
