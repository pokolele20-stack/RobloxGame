-- Миры с большими зверями, по секунде с небольшим на каждый.
setup({ "sun_lion:normal:900", "storm_wolf:normal:900", "snow_markhor:normal:900" }, "sled_candy", 1e7)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.stats.cruise = 190
-- Камера едет перед упряжкой и смотрит назад: звери бегут на зрителя, хранитель за ними.
for _, w in { { 2, 4300, 42, 1 }, { 4, 11300, 40, -1 }, { 5, 16300, 44, 1 }, { 6, 21200, 46, -1 }, { 7, 26600, 44, 1 }, { 8, 32600, 46, -1 } } do
	s.zone, s.d, s.v, s.lead, s.x = w[1], w[2], 185, w[3], 0
	s.ghost = 0
	mod("Guard").spawn(w[1], 1) mod("Guard").chase(4, s, false)
	World.zone(w[1])
	cut("w" .. w[1])
	for i = 1, 54 do
		mod("TrackView").open(s.d - 60, s.d + 260, s.taken)
		frame(1 / FPS) s.lead = w[3]
		local u = i / 54
		look(60 - 10 * u, w[4] * (20 - 5 * u), 5 + 4 * u, -14, w[4] * -4, 14, 56)
		if i > 12 then snap() end
	end
end
return tapeOut()
