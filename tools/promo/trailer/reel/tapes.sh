#!/usr/bin/env bash
# Все записи ролика reel: bash tools/promo/trailer/reel/tapes.sh [имена]. Без имён снимает все. Версия игры берётся из out/draft, облако принимает пять задач в минуту.
set -uo pipefail
cd "$(dirname "$0")/../../../.."
want=" $* "
r() { local n=$1 s=$2 a=$3; shift 3; [ "$want" = "  " ] || [[ "$want" == *" $n "* ]] || return 0; echo "== $n"; env "$@" bash tools/promo/trailer/reel/rec.sh "$n" "$s" "$a" 2>&1 | tail -2; }
speed=speed200000
r flee introrec 0-6s5 NOWEAR=1
r run3 chase chase_1_lead20_d2300_t4_${speed}_weave1.5_throw1.0
r run2 chase chase_1_lead22_d1500_t4_${speed}_weave1.4_throw1.1
r foe pair foe_1_husky_face_f60 WIN=1.9-4.6 SWAP=true NEAR=600
# В руках у друга вылупляется заметный рыжий зверь, а не серый: какой попадётся, в игре решает удача.
r eggh egg hatch_1_husky_f60 SWAP=true WIN=1-5.6 NEAR=500 'EDIT=s/{ "snow_markhor", "moss/{ "sand_moloch", "moss/'
r swapb pair swap_5_husky_new_f60_b SWAP=true
r worm chase chase_4_lead60_t7_giant1_two NEAR=800 WIN=1.5-5.5 SWAP=true
r drake chase chase_6_lead20_d1500_t4_${speed}_throw1.0 SWAP=true
r halta halt halt_1_husky_v100_two_dive_d300_far7_f60 WIN=0.2-3.4 'EDIT=s/clock - at > 2.4/clock - at > 3.1/'
r hopa pair hop_1_husky_f60 SWAP=true WIN=0-3.4
r hopb pair hop_1_husky_f60 SWAP=true WIN=3.3-6.4
r drivea pair drive_1_husky_f60 WIN=0-3.6
r enda chase chase_1_lead15_d3000_t3.4_${speed}_throw0.9
