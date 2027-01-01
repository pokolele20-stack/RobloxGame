#!/usr/bin/env bash
# Езда без облака: весь прогон считается здесь за секунды. Ничего не публикует.
#   bash tools/local/ride.sh <вид> [back] [dig] [r6|small|tall] [hz30] [phone]   прогон всех состояний, печатает, что плохо; W=sit,run,trick только эти
#   python3 tools/local/view.py out/local/<вид>.json <side|left|front|back|34|43|feet|film|phone> <от:до:шаг> лист.jpg [в ряд] [ширина] [крупность]
# back: зверь стоит спиной, dig: выходит из сугроба. Нужен lune (github.com/lune-org/lune, LUNE=путь). Дополняет mountride, не заменяет: стен, меха и настоящего времени кадра здесь нет.
set -euo pipefail
cd "$(dirname "$0")/../.."
k=$1; shift
mkdir -p out/local
[ -s "out/local/$k.bones.json" ] || python3 -c "
import json,sys
k=sys.argv[1]; d=json.load(open(f'out/models/{k}.skin.json')); n=json.load(open(f'assets/models/{k}.json'))['nodes']
json.dump({'bones':[[b,h,n.get(b,{}).get('parent')] for b,h in d['bones'].items()]},open(f'out/local/{k}.bones.json','w'))" "$k"
"${LUNE:-lune}" run tools/local/sim.luau "$k" "${W:-sit,idle,walk,trot,start,run,stop,turn,jump,leap,trick,down,go,cut}" "out/local/$k.json" "$@"
