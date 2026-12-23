-- Граница миров: из снега в лес. Йети остаётся у ворот своего мира, через них прыгает волк.
setup(HERO, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 40, 125
s.stats.cruise = 125
place(1, Zones.list[2].start - 330)
wipe(Zones.list[2].start - 300, Zones.list[2].start + 500)
local t = 0
while t < 4.4 do
	if s.d < Zones.list[2].start then steady() else s.v, s.x, s.ghost, s.wildNext = hold.v, 0, 1, 999 end
	bare()
	step(1 / HZ, s.d > Zones.list[2].start - 150)
	if s.d > Zones.list[2].start - 150 then t += 1 / HZ end
end
return tapeOut()
