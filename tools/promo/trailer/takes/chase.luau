-- Погоня в снегу: йети дышит в спину, бежит всё время с одной стороны и сносит обочину.
setup(HERO, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 24, 105
place(1, 1250)
wipe(1690, 2100) -- дальше сани едут над самой камерой: дорога чистая
run(2, 60, false, bare)
run(4.6, HZ, true, bare)
return tapeOut()
