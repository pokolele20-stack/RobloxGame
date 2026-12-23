-- Огненный дракон пикирует на дорогу за санями.
setup({ "storm_wolf:normal:900", "sun_lion:normal:900" }, "sled_candy", 1e7)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.zone, s.d, s.v, s.lead, s.x, s.wildNext, s.stats.cruise = 5, Zones.list[6].start + 1500, 150, 110, 0, 999, 150
World.zone(5)
for i = 1, 90 do
	bare() wipe(s.d - 60, s.d + 300)
	s.lead = 44
	frame(1 / FPS)
	look(84, -18, 3, -10, -9, 17, 36)
	snap()
end
return tapeOut()
