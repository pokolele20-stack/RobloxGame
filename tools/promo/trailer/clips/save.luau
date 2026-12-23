-- Сцена спасения целиком, 60 кадров в секунду: поимка хранителем мира ARG, зов, 6,6 с сцены и 3 с после толчка. +10: пять самых крупных зверей.
-- Числа считает tools/promo/trailer/save.py, кадры рисует render.mjs.
FPS = 60
local w = ARG % 10
setup(if ARG > 10 then { "inferno_dragon:normal:3200", "astral_leviathan:normal:3200", "spirit_stag:normal:3200", "storm_wolf:normal:3200", "sun_lion:normal:3200" } else { "sun_lion:normal:3200", "storm_wolf:normal:900", "snow_markhor:normal:900" }, "sled_husky", 4000)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
if w > 1 then
	s.zone, s.d, s.v, s.lead, s.x, s.ghost = w - 1, Zones.list[w].start - 10, 100, 120, 0, 60
	roll(4.5)
end
s.ghost, s.wild, s.wildNext, s.v = 0, nil, 1e9, 110
for _ = 1, 40 do if not s.caught then s.lead, s.slow = 0.001, 0.8 frame(1 / FPS) end end
roll(2.3)
RunView.revive()
for i = 1, math.floor(FPS * 9.6) do
	frame(1 / FPS)
	snap()
	if i % 20 == 0 then task.wait() end -- облако обрывает сценарий, который долго не отдаёт ход
end
return tapeOut()
