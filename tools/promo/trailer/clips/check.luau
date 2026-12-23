-- Для замера вида (tools/promo/trailer/check.js): мир ARG с самой крупной упряжкой (+10: средняя, +20: самая длинная, выросшая). Третье число у зверя опыт, а не уровень: 3200 это 9 уровень, 18000 двадцатый. Выход хранителя, погоня вплотную с виляниями, поимка.
local Zones2 = require(Shared.Zones)
local TEAMS = { { "astral_leviathan:normal:3200", "inferno_dragon:normal:3200", "void_tarasque:normal:3200", "frost_mammoth:normal:3200", "celestial_qilin:normal:3200" }, { "sun_lion:normal:3200", "storm_wolf:normal:3200", "snow_markhor:normal:3200" }, { "void_tarasque:normal:18000", "astral_leviathan:normal:18000", "celestial_qilin:normal:18000", "yeti_king:normal:18000", "phoenix:normal:18000" } }
local w = ARG % 10
setup(TEAMS[ARG // 10 + 1], "sled_husky", 1e6)
local EVERY = 4
local function part(name, sec, each) cut(name) for i = 1, math.floor(sec * FPS) do if each then each(i / FPS) end frame(1 / FPS) if i % EVERY == 0 then snap() end end end
if w == 1 then
	RunView.begin(true, 1, State.data.stats)
	part("enter", 3.4)
else
	RunView.begin(false, 5, State.data.stats)
	roll(2.6)
end
s.stats.cruise = 150
if w > 1 then
	s.zone, s.d, s.v, s.lead, s.x, s.ghost = w - 1, Zones2.list[w].start - 10, 140, 90, 0, 0
	part("enter", 3.2, function() s.lead = 90 end)
end
part("chase", 6, function(t)
	s.lead = 90 - 80 * math.min(1, t / 4)
	press.steer = if math.floor(t / 1.1) % 2 == 0 then 1 else -1
	if math.floor(t * 30) % 50 == 0 then press.jump = true end
end)
s.v, s.slow = 60, 0.8
part("catch", 0.6, function() if phase ~= "x" then s.lead = 0.001 s.slow = 0.8 end end)
part("catch", 4)
return tapeOut()
