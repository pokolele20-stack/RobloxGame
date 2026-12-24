#!/usr/bin/env bash
# Записывает клип: bash tools/promo/trailer/clip.sh <имя>[:число]; сцена в tools/promo/trailer/clips/<имя>.luau, итог out/trailer/<имя>.jsonl
set -euo pipefail
cd "$(dirname "$0")/../../.."
mkdir -p out/trailer
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
name=${1%%:*}; arg=${1#"$name"}; arg=${arg#:}; set -- "$name$arg"
{ cat tools/preview/head.luau; echo "local ARG = ${arg:-0}"; cat tools/promo/trailer/rec.luau <(sed -e "/^--DUO/{r tools/preview/duo.luau" -e "d}" "tools/promo/trailer/clips/$name.luau"); } > "out/trailer/$1.luau"
bash tools/roblox/run_luau.sh "out/trailer/$1.luau" > "out/trailer/$1.log" 2>&1 || { cat "out/trailer/$1.log"; exit 1; }
python3 -I tools/promo/trailer/tape.py "out/trailer/$1"
