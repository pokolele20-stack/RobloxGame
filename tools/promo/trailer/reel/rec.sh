#!/usr/bin/env bash
# Запись для ролика «reel»: bash tools/promo/trailer/reel/rec.sh <имя записи> <сцена> <что снимать>. 60 кадров в секунду, герои одеты.
# EDIT: правка сцены командой sed. SWAP=true: съёмка глазами друга, одежда меняется местами. WIN=2-5: только эти секунды записи (ответ облака не больше 4 МБ). NEAR: как далеко писать мир.
# Сцена берётся из tools/promo/trailer/reel/scenes, иначе из tools/preview/scenes. NOWEAR=1: шапку и шарф надевает сама игра (начало).
set -euo pipefail
cd "$(dirname "$0")/../../../.."
name=$1; scene=$2; arg=$3; here=tools/promo/trailer; out=out/trailer/$name
mkdir -p out/trailer
export RBX_VERSION=${RBX_VERSION:-$(cat out/draft)}
file=$here/reel/scenes/$scene.luau; [ -f "$file" ] || file=tools/preview/scenes/$scene.luau
{
  cat tools/preview/head.luau; echo "local REEL_SWAP = ${SWAP:-false}"; cat $here/reel/people.luau
  { sed -e "s/^local FPS = 30/local FPS = ${HZ:-60}/" -e "s/^local SOLID = false/local SOLID = true/" \
        -e 's/^local function clear(p) return .*/local function clear(p) if p.LocalTransparencyModifier >= 1 then return 1 end local up = p:FindFirstAncestorWhichIsA("Folder") return if up and string.find(up.Name, "Chunk") then p.Transparency else math.max(p.Transparency, p.LocalTransparencyModifier) end/' \
        -e 's/^local function snap(what)/local function snap(what) if _G.ReelWear then _G.ReelWear() end/' \
        -e 's/^\t\t\tlocal kind = (p.Name == "SnowHead"/\t\t\tlocal kind = string.sub(p.Parent.Name, 1, 2) == "r_" and "r:" .. p.Parent.Name or (p.Name == "SnowHead"/' \
        -e 's/if #tape == 0 then f.b, f.a = {}, {} end/if not _G.Rolled then _G.Rolled = true f.b, f.a = {}, {} end/' \
        -e 's/if _G.Mark then _G.Mark(f, partId) end/if _G.Mark then _G.Mark(f, partId) end _G.ReelMark(f, partId)/' $here/rec.luau
    cat $here/reel/mark.luau; echo "_G.Near = ${NEAR:-900}"
    [ -n "${WIN:-}" ] && printf 'do local old, n = snap, 0 snap = function(...) n += 1 local q = (n - 1) / FPS if q >= %s and q <= %s then old(...) else bursts, heard = {}, {} if _G.ReelWear then _G.ReelWear() end end end end\n' "${WIN%%-*}" "${WIN##*-}"
    [ -n "${NOWEAR:-}" ] && echo '_G.ReelWear = nil' || true
    sed -e "s/--ARG/$arg/g" -e "${EDIT:-}" "$file"
  } | sed 's/game:GetService("Players"):CreateHumanoidModelFromDescription(/Dressed(/g'
} > "$out.luau"
bash tools/roblox/run_luau.sh "$out.luau" > "$out.log" 2>&1 || { head -c 1500 "$out.log"; exit 1; }
python3 -I $here/tape.py "$out" | cut -c1-900
rm -f "$out.zst"
