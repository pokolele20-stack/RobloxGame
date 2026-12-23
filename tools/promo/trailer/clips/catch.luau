-- Бросок йети и поимка.
setup({ "sun_lion:normal:300", "storm_wolf:normal:300", "snow_markhor:normal:300" }, "sled_husky")
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.d, s.v, s.lead = 900, 120, 26
roll(0.4) roll(0.9, true)
s.lead, s.ghost = 0.01, 0 s.v = 60 s.slow = 0.8
for _ = 1, 20 do if not s.caught then s.lead = 0.001 s.slow = 0.8 frame(1 / FPS) snap() end end
roll(3.4, true)
return tapeOut()
