#!/usr/bin/env bash
# Листы ролика для окна «Что нового» (src/client/News.luau): шесть кадров 508×334 на листе 1024×1024, 30 кадров в секунду.
# bash tools/promo/sheets.sh <папка, где лежит src.mp4>. Листы в папке sheets, их номера после загрузки вписать в SHEETS.
# Палитра в 256 цветов: Roblox отдаёт такой файл как есть, 0,4 МБ вместо 1,6.
set -euo pipefail
cd "$1"
rm -rf f sheets; mkdir f sheets
ffmpeg -v error -y -i src.mp4 -filter_complex "
[0:v]trim=3.05:4.75,setpts=PTS-STARTPTS,crop=952:536:0:62,scale=508:334:flags=lanczos,setsar=1[a];
[0:v]trim=16.15:17.75,setpts=PTS-STARTPTS,crop=800:450:130:146,scale=508:334:flags=lanczos,setsar=1[c];
[0:v]trim=19.85:21.35,setpts=PTS-STARTPTS,crop=960:540:60:60,scale=508:334:flags=lanczos,setsar=1[d];
[a][c][d]concat=n=3:v=1,hqdn3d=1.2:1:3:3,unsharp=3:3:0.5[v]" -map "[v]" -r 30 f/%03d.png; ls f | wc -l
python3 - <<'E'
from PIL import Image
import glob
S=''
fs=sorted(glob.glob(S+'f/*.png')); fs=fs[:len(fs)//6*6]
for n in range(0,len(fs),6):
    sh=Image.new('RGB',(1024,1024))
    for k,f in enumerate(fs[n:n+6]):
        c=Image.open(f).convert('RGB'); o=c.resize((512,340)); o.paste(c,(2,3))
        sh.paste(o,((k%2)*512,(k//2)*340))
    sh.quantize(256,method=Image.Quantize.MEDIANCUT,kmeans=4,dither=Image.Dither.NONE).save(S+f'sheets/{n//6+1:02d}.png',optimize=True)
E
