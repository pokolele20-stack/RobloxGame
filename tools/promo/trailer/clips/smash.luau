-- Рывок: камера стоит у дороги, упряжка пролетает над ней сквозь кристаллы, следом йети.
setup({ "storm_wolf:normal:300", "sun_lion:normal:300" }, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
s.wildNext = 999
mod("Guard").side = 1
local item
for i = 4, 14 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and not item then item = it end end end
s.d, s.v, s.x, s.vx, s.y, s.air, s.slow, s.energy = item.d - 190, 120, item.x, 0, 0, false, 0, 1
press.nitro = true
while s.d < item.d + 75 do
	s.lead, s.x, s.vx, s.ghost = 42, item.x, 0, 0
	bare() frame(1 / FPS * (if s.d > item.d + 24 or s.d < item.d - 55 then 1 elseif s.d > item.d then 0.28 else 0.4))
	if s.d > item.d - 85 then
		look(item.d + 26 - s.d, item.x + 15, 3.2, math.min(0, item.d - s.d) * 0.35, 0, 7, 62)
		snap()
	end
end
return tapeOut()
