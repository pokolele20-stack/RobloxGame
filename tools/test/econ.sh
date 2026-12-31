#!/usr/bin/env bash
# Всё хозяйство за HOURS часов игры (econ.luau): активный, с пропусками, смешанный, заглянувший раз в 20 минут, АФК. Около 25 с.
# econ.sh ['function(B, Z, E) Z.list[3].need = 1e6 end']   правка чисел на пробу
cd "$(dirname "$0")/../.."
python3 tools/test/bundle.py tools/test/econ.luau; cp out/test.luau out/econ.luau
for who in active pass mixed lazy afk; do
  { echo "WHO={\"${who/pass/active}\"} PASS=$([ $who = pass ] && echo true || echo false) HOURS=${HOURS:-10} SEEDS=${SEEDS:-4} BUILD=\"${BUILD:-start}\" TUNE=${1:-nil}"; cat out/econ.luau; } > out/econ_$who.luau
  echo $who
done | xargs -P${JOBS:-4} -I{} sh -c "${LUAU:-/root/lt/luau} -O2 out/econ_{}.luau > out/econ_{}.txt 2>&1"
for who in active pass mixed lazy afk; do echo "## $who"; cat out/econ_$who.txt; done
