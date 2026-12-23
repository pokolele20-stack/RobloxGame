-- Трамплин: сани взлетают над пропастью, йети прыгает следом.
setup(HERO, "sled_husky")
-- Трамплин стоит не в каждом заезде: берётся первый заезд, где он есть в снегу.
local TrackD, seed, item = require(Shared.Track), 0, nil
while not item do
	seed += 1
	assert(seed < 400, "нет трамплина")
	for i = 3, 11, 4 do for _, it in TrackD.chunk(seed, i, false) do if it.kind == "ramp" and it.d > 600 and it.d < 2300 then item = item or it end end end
end
RunView.begin(false, seed, State.data.stats)
roll(2.6)
hold.lead, hold.v = 34, 118
hold.x = item.x
GuardT.ASIDE = 10
place(1, item.d - 420)
wipe(item.d - 500, item.d + 500)
while s.d < item.d + 260 do
	steady() bare()
	step(1 / HZ, s.d > item.d - 130)
end
return tapeOut()
