-- Мир и его хранитель. worlds:3 … worlds:8. Место и ход одинаковые, поэтому планы стыкуются один в один.
setup(HERO, "sled_husky", 1e7)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
local w = tonumber(ARG)
s.stats.cruise = 130
hold.v, hold.lead, hold.side = 130, 34, 1
place(w, Zones.list[w].start + 1500)
GuardT.side = 1
GuardT.spawn(w, 1) GuardT.chase(4, s, false)
wipe(s.d - 100, s.d + 900)
run(2, 60, false, bare)
run(2.2, HZ, true, bare)
return tapeOut()
