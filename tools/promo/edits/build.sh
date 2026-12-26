#!/bin/bash
# Сборка ролика из снятых кадров: tools/promo/edits/build.sh <edance|echase> <папка кадров> <имя dance|chase> <куда>
# Съёмка: CUT=edance WEB=… PAGES=1 node tools/promo/trailer/shoot.mjs D 1080 0-485 8. Кадры после 485 (первое число song.py --frames) это чёрный фон названия, снимать их незачем.
set -e; cd "$(dirname "$0")/../../.."; cut=$1 raw=$2 name=$3 out=$4; g=$(mktemp -d -p out)
read last end sec < <(python3 tools/promo/edits/song.py --frames)
for i in $(seq $((last + 1)) $((end - 1))); do cp "$raw/$(printf %05d $last).jpg" "$raw/$(printf %05d $i).jpg"; done
python3 tools/promo/edits/grade.py "$raw" "$g" --cut $cut
python3 tools/promo/edits/song.py $name "$out/$name.wav"; python3 tools/promo/edits/fx.py $name "$out/$name.wav" "$out/${name}_fx.wav" "${SND:-out/snd}"
ffmpeg -y -v error -framerate 30 -i "$g/%05d.jpg" -c:v libx264 -preset slow -crf 17 -maxrate 22M -bufsize 30M -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -vf "scale=in_range=pc:out_range=tv:out_color_matrix=bt709" "$out/$name.v.mp4"
for k in music fx; do a="$out/$name.wav"; [ $k = fx ] && a="$out/${name}_fx.wav"; ffmpeg -y -v error -i "$out/$name.v.mp4" -i "$a" -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -t $sec -movflags +faststart "$out/${name}_$k.mp4"; done
rm -f "$out/$name.v.mp4"; echo "$g"
