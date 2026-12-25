-- Сцена спасения целиком, 60 кадров в секунду: поимка хранителем мира ARG, зов, 6,6 с сцены и 3 с после толчка. +10: пять самых крупных зверей.
-- +100: сани у левой обочины, +200: у правой. +1000 и дальше: другие сани из списка. +10000: событие йети, хранитель золотой и крупнее.
-- Числа считает tools/promo/trailer/save.py, кадры рисует render.mjs.
FPS = 60
local w = ARG % 10
local SLEDS = { "sled_drakkar", "sled_candy", "sled_shroom", "sled_aurora", "sled_comet", "sled_yeti" }
setup(if ARG // 10 % 10 == 1 then { "inferno_dragon:normal:3200", "astral_leviathan:normal:3200", "spirit_stag:normal:3200", "storm_wolf:normal:3200", "sun_lion:normal:3200" } else { "sun_lion:normal:3200", "storm_wolf:normal:900", "snow_markhor:normal:900" }, SLEDS[ARG // 1000 % 10] or "sled_husky", 4000)
if ARG >= 10000 then workspace:SetAttribute("YetiEvent", workspace:GetServerTimeNow() + 9999) end
RunView.begin(false, 5, State.data.stats)
roll(2.6)
if w > 1 then
	s.zone, s.d, s.v, s.lead, s.x, s.ghost = w - 1, Zones.list[w].start - 10, 100, 120, 0, 60
	roll(4.5)
end
s.ghost, s.wild, s.wildNext, s.v = 0, nil, 1e9, 110
local edge = ARG // 100 % 10
if edge > 0 then s.x = if edge == 1 then -20 else 20 end
for _ = 1, 40 do if not s.caught then s.lead, s.slow = 0.001, 0.8 frame(1 / FPS) end end
roll(2.3)
RunView.revive()
for i = 1, math.floor(FPS * (if ARG // 10 % 10 == 1 then 7.4 elseif w == 7 or w == 2 then 8.4 else 9.6)) do -- с крупными, в лесу и в грибном мире дольше не помещается в ответ облака
	frame(1 / FPS)
	snap()
	if i % 20 == 0 then task.wait() end -- облако обрывает сценарий, который долго не отдаёт ход
end
return tapeOut()
