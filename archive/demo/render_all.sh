#!/bin/bash
# 4 workers, 2 frames per Blender process (a process crashes on its third frame)
S=${WORK:-$PWD/out/demo}   # рабочая папка: в ней src/, crit/, boss/ из паков LihFolk
worker() {
  for ((f=$1; f<=$2; f+=2)); do
    if [ -f $S/frames/gl$(printf %03d $((f+1))).png ]; then continue; fi
    python3 -I $S/src/scene.py -- $S/frames $f $((f+1)) >> $S/frames/log_$1.txt 2>&1
  done
}
worker 0 23 & worker 24 47 & worker 48 71 & worker 72 95 &
wait
cd $S && python3 src/post.py $S/frames && echo "outlined $(ls frames | grep -c '^o')" \
 && ffmpeg -y -loglevel error -stream_loop 2 -framerate 24 -i frames/o%03d.png -vf "format=yuv420p" -c:v libx264 -crf 20 -movflags +faststart show/upryazhka_demo.mp4 \
 && ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=nb_read_frames,r_frame_rate,width,height -of csv=p=0 show/upryazhka_demo.mp4
