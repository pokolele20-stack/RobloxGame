-- Для замера вида (tools/promo/trailer/check.mjs): мир ARG с самой крупной упряжкой. Выход хранителя, погоня вплотную с виляниями, поимка.
local Guard, Track2, Zones2 = mod("Guard"), mod("Path"), require(Shared.Zones)
local TEAMS = { { "astral_leviathan:normal:9", "inferno_dragon:normal:9", "void_tarasque:normal:9", "frost_mammoth:normal:9", "celestial_qilin:normal:9" }, { "sun_lion:normal:9", "storm_wolf:normal:9", "snow_markhor:normal:9" } }
_G.Mark = function(f, ids)
	f.g = Guard.rig and ids[Guard.rig.model] or 0
	f.q, f.y = {}, r3(Track2.frame(s.d, 0, 0).Y)
	for _, d in { 30, 50, 75, 105, 140 } do for x = -16, 16, 8 do local p = Track2.frame(s.d + d, x, 1).Position f.q[#f.q + 1] = { r3(p.X), r3(p.Y), r3(p.Z) } end end
	-- высота дороги под каждым зверем: по расстоянию вдоль трассы
	f.h = {} for i = -8, 12 do local p = Track2.frame(s.d + i * 10, 0, 0).Position f.h[#f.h + 1] = { r3(p.Z), r3(p.Y) } end
	f.n = { r3(s.d), r3(s.x), r3(s.lead) }
end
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
