cd "$(dirname "$0")"
N=${1:-600}; P=${2:-4}; rm -f raw_*.txt
for i in $(seq 0 $((P-1))); do a=$((i*N/P+1)); b=$(((i+1)*N/P)); /root/lt/luau -O2 --codegen test.luau -a $a $b raw > raw_$i.txt 2>&1 & done; wait
python3 sum.py
