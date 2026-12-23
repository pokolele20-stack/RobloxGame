-- Бросок хищника крупно сбоку: лев и волк перемахивают кристаллы, время замедлено вдвое.
setup({ "storm_wolf:normal:300", "sun_lion:normal:300" }, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
s.wildNext = 999
local item
for i = 4, 14 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and not item then item = it end end end
s.d, s.v, s.x, s.vx, s.y, s.air, s.slow = item.d - 170, 95, item.x, 0, 0, false, 0
while s.d < item.d + 22 do
	s.lead, s.x, s.vx, s.v, s.ghost = 70, item.x, 0, 95, 1e9
	bare() frame(1 / FPS * (if s.d > item.d - 62 then 0.5 else 1))
	if s.d > item.d - 75 then
		look(42, 21, 1.8, 20, 0, 9.5, 52)
		snap()
	end
end
return tapeOut()
