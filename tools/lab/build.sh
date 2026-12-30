#!/usr/bin/env bash
# Собирает out/lab/lab (Luau с Vector3, CFrame и сетками) и готовит модели. LUAU: папка с исходниками Luau, без неё качаются в out/lab/luau.
set -euo pipefail
cd "$(dirname "$0")/../.."; mkdir -p out/lab; L=${LUAU:-$PWD/out/lab/luau}
[ -d "$L" ] || git clone -q --depth 1 https://github.com/luau-lang/luau.git "$L"
[ -f "$L/build/libLuau.CodeGen.a" ] || { cmake -S "$L" -B "$L/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DLUAU_BUILD_TESTS=OFF -DLUAU_BUILD_CLI=OFF > /dev/null; ninja -C "$L/build" -j2 Luau.VM Luau.Compiler Luau.CodeGen Luau.Ast | tail -1; }
python3 -I tools/lab/names.py
g++ -std=c++17 -O2 -march=native -o out/lab/lab tools/lab/lab.cpp -I"$L/VM/include" -I"$L/Compiler/include" -I"$L/CodeGen/include" -L"$L/build" -lLuau.CodeGen -lLuau.Compiler -lLuau.Ast -lLuau.VM -lLuau.Bytecode -lLuau.Common -lpthread
[ -f out/lab/models.luau ] && [ out/lab/models.luau -nt tools/lab/pack.py ] || python3 -I tools/lab/pack.py
