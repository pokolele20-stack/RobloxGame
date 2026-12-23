-- Дикий олень на дороге: сани держатся за ним, пока не приручат, потом он прыгает к упряжке.
setup({ "sun_lion:normal:300", "snow_markhor:normal:300" }, "sled_husky")
RunView.begin(false, 186, State.data.stats)
roll(1.7)
s.zone, s.d, s.v, s.wildNext, s.stats.cruise = 2, require(Shared.Track).wildOf(186)[2].d - 85, 120, 2, 120
World.zone(2) mod("Guard").spawn(2, 1)
local n, got, x = 0, 0, 0
while got < 42 do
	n += 1
	s.ghost, s.lead, s.v = 0, 95, 120
	bare() TV.open(s.d + 30, s.d + 500, s.taken)
	frame(1 / FPS * (if got > 0 then 0.8 else 1)) -- прыжок к саням чуть медленнее: он короткий
	if s.wild then x += (s.wild.x - x) * 0.08 end
	if #s.got > 0 then got += 1 x += (s.x - x) * 0.05 end
	if n > 50 then
		local near = math.clamp(got / 25, 0, 1)
		look(82 - 14 * near, x * 0.4 + 5 + 14 * near, 7 + 6 * near, 34 - 22 * near, x * 0.8, 9 + 4 * near, 48)
		snap()
	end
end
return tapeOut()
