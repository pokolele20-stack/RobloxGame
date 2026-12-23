-- Прыжок через стену, затем рывок сквозь вторую.
setup({ "storm_wolf:normal:300", "snow_markhor:normal:300", "sun_lion:normal:200" }, "sled_husky")
RunView.begin(true, 1, State.data.stats)
roll(2.6)
s.d, s.v, s.lead = 660, 86, 30
roll(0.2)
while s.d < 694 do frame(1 / FPS) snap() end
press.jump = true
while s.d < 905 do frame(1 / FPS) snap() end
s.energy = 1 press.nitro = true
roll(1.5, true)
return tapeOut()
