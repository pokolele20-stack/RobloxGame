#!/usr/bin/env bash
# Долгая проверка по частям, каждая укладывается в пару минут: parts.sh tape 7 | parts.sh foe 33. P=2 частей сразу, SHARP=1 с крутыми поворотами.
cd "$(dirname "$0")/../.."
name=$1 n=$2; python3 tools/test/bundle.py tools/test/$name.luau; mkdir -p out/parts; cp out/test.luau out/parts/$name.base
[ -n "$SHARP" ] && sed -i 's/^M.SHARP = .*/M.SHARP = true/' out/parts/$name.base
one() { (echo "PART, PARTS = $2, $3"; cat out/parts/$1.base) > out/parts/$1_$2.luau; ${LUAU:-/root/lt/luau} -O2 --codegen out/parts/$1_$2.luau > out/parts/$1_$2.txt 2>&1 && echo ок || echo "УПАЛО $1 $2: $(head -1 out/parts/$1_$2.txt)"; rm out/parts/$1_$2.luau; }
export -f one
seq $n | xargs -P ${P:-2} -I{} bash -c "one $name {} $n" | sort | uniq -c
rm out/parts/$name.base
awk '$1 == "есть" { n[$2] += $3 } END { for (k in n) if (!n[k]) print "УПАЛО: ни разу не встретилось " k }' out/parts/${name}_*.txt
