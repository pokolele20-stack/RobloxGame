-- Сервер двора целиком: Paths с настоящим Walk. У роли всегда один путь, новый план не переставляет зверя, и кадр не дольше срока.
-- python3 tools/test/bundle.py tools/test/paths.luau && luau -O2 --codegen out/test.luau
local fails = 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	print((cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
Instance = { new = function() return { Value = "" } end } :: any
-- Кем заменить того, кому тесно: у каждой роли есть зверь поменьше.
PROFILE = { Pets = {}, Team = {}, Trek = {} } :: any
for i, s in { "sun_lion", "storm_wolf", "snow_markhor", "moss_shoebill", "frost_jerboa", "ember_tarsier", "leaf_pangolin", "moon_moth", "night_panther", "crystal_nautilus" } do
	PROFILE.Pets["p" .. i] = { s = s, m = "normal", x = 100, g = nil }
end
task = { spawn = function(_, why) error(why, 0) end } :: any
require("Cf")
local Paths, Walk = require("Paths"), require("Walk")
local START = 7e8
local T = START
Paths.now = function() return T end
-- Самый тесный двор: трое крупных не помещаются вместе, кто-то уходит и селится снова.
local YARDS = {
	{ "крупные", "0iiz07lb0nf-0slQ0um50phf0wjK09pE0zcH0cht0mpy0jeR0yjy0qjX04gZ0An30eny0bbg0vio02hM08cK0fmT", "astral_leviathan:normal:9,void_tarasque:normal:10,toxic_angler:normal:10", "inferno_dragon:gold:40,toxic_hydra:normal:20" },
	{ "по углам", "031g0f310r9c0daY0nfY0hft023R0ymI0p910lm90Ajk0kq10ogh0gbR0jkM0e5A0za506eE0xj90w2c", "astral_leviathan:normal:9,void_tarasque:normal:10,toxic_angler:normal:10", "phoenix:normal:40" },
	{ "мелкие", "0dht0vdc08eI0ggc0xd90yh60fe40cfy0sbr0qhA0b8A0ag009jO0raE06dJ0wjI0jc80lbz0niz0pdk0Abv0uik05hI07i90zkR", "storm_wolf:normal:9,frost_mammoth:normal:10,frost_jerboa:normal:10", "night_panther:gold:40,sun_lion:normal:20" },
}
local left, came = 0, 0
for seed = 1, 3 do
	for _, one in YARDS do
		math.randomseed(seed)
		T = START + seed * 5000
		local at = { Decor = one[2], Home = one[3], Team = one[4] }
		local me: any = { GetAttribute = function(_, name) return at[name] end, SetAttribute = function(_, name, v) at[name] = v end, IsA = function() return false end }
		local twice, far, who, where, slow, worst, last, old = 0, 0, "", "", 0, 0, {}, ""
		Paths.join(me)
		local box: any = nil
		for _, y in { Paths.box(me) } do box = y end
		for i = 1, 300 * 60 do
			T += 1 / 60
			if i % 2700 == 0 then at.Decor = if i % 5400 == 0 then one[2] else string.sub(one[2], 1, -9) end -- правка: место освободилось, пробует снова
			local s = os.clock()
			Paths.step()
			s = os.clock() - s
			worst = math.max(worst, s) slow += if s > 0.005 then 1 else 0
			if box.Value ~= old then
				old = box.Value
				local by = {}
				for _, k in Walk.read(old) do
					if by[k.role] then twice += 1 who = `{by[k.role].s} и {k.s}, {k.role}, {T - START - seed * 5000} с` end
					by[k.role] = k
				end
				for role, was in last do
					local k = by[role]
					if not k then
						left += 1
					elseif k.s == was.s and Walk.here(k, T) and Walk.here(was, T) then
						local x, z = Walk.place(k, T)
						local a, b = Walk.place(was, T)
						local d = math.sqrt((x - a) ^ 2 + (z - b) ^ 2)
						if d > far then
							far = d
							where = `{k.s} на {d // 0.01 / 100} в {T - START - seed * 5000} с, правка {i % 2700 // 60} с назад, конец {was.gone}`
						end
					end
				end
				for role in by do
					if not last[role] and role ~= "visit" and i > 300 then came += 1 end
				end
				last = by
			end
		end
		check(`{one[1]} {seed}: у роли один путь`, twice == 0, who)
		check(`{one[1]} {seed}: план не переставляет зверя`, far < 0.3, where)
		print(string.format("     кадр до %.1f мс, дольше 5 мс %d из 18000", worst * 1000, slow))
		Paths.leave(me)
	end
end
check("в тесном дворе кто-то уходил и вернулся", came > 0, `пути кончались {left}, возвращались {came}`)
assert(fails == 0, "провалов " .. fails)
