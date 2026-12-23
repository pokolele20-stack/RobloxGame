-- Выход огненного дракона.
setup({ "storm_wolf:normal:900", "sun_lion:normal:900", "snow_markhor:normal:900" }, "sled_husky", 1e7)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.zone, s.d, s.v, s.lead, s.x = 5, Zones.list[6].start - 8, 150, 110, 0
World.zone(5)
roll(0.1) roll(3.4, true)
return tapeOut()
