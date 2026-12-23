-- Прыжок через стену, затем рывок сквозь вторую.
setup({ "storm_wolf:normal:300", "snow_markhor:normal:300", "sun_lion:normal:200" }, "sled_husky")
RunView.begin(true, 1, State.data.stats)
roll(2.6)
s.d, s.v, s.lead = 660, 86, 30
roll(0.2)
-- прыжок снят спереди: упряжка летит на камеру, йети ломает стену следом
local function front() local u = math.clamp((s.d - 660) / 150, 0, 1) look(46 - 16 * u, -15 + 3 * u, 3.5 + 2 * u, -6, 1, 9, 60) end
while s.d < 694 do frame(1 / FPS) front() snap() end
press.jump = true
while s.d < 800 do frame(1 / FPS) front() snap() end
while s.d < 880 do frame(1 / FPS) end
cut("rush")
s.energy = 1 press.nitro = true
for _ = 1, 48 do frame(1 / FPS) look(-22, 10, 6, 26, -1, 5, 74) snap() end
return tapeOut()
