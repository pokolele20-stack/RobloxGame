-- Вещи двора: клетки, место, запись. bash out/lt.sh decor (местный luau, без Roblox)
require("Cf")
local Decor, PetData = require("Decor"), require("PetData")
local bad, good = 0, 0
local function ok(name, v, got)
	if v then good += 1 else bad += 1 print("FAIL " .. name, got) end
end
local seen = {}
for id, it in Decor.items do
	ok(id .. ": номер свой", not seen[it.n], it.n)
	seen[it.n] = true
	ok(id .. ": любимчик есть", PetData.pets[it.fan] ~= nil, it.fan)
	ok(id .. ": мир", it.world >= 1 and it.world <= 8, it.world)
end
-- Случайные расстановки: near всегда даёт годное, записи возвращаются точь-в-точь, следы не пересекаются.
math.randomseed(7)
local rng = {}
function rng:NextInteger(a, b) return math.random(a, b) end
function rng:NextNumber(a, b) return a + math.random() * (b - a) end
for round = 1, 40 do
	local list = {}
	for _ = 1, 60 do
		local id = Decor.order[rng:NextInteger(1, #Decor.order)]
		local t = Decor.near(list, Decor.snap(id, rng:NextInteger(0, 3), rng:NextNumber(-34, 34), rng:NextNumber(-3, 101)))
		if t then
			ok("место годное", Decor.free(list, t), id)
			table.insert(list, t)
			local at = Decor.at(t).Position
			local again = Decor.snap(id, t.r, at.X, at.Z)
			ok("середина и клетка сходятся", again.cx == t.cx and again.cz == t.cz, id)
		end
	end
	local back = Decor.unpack(Decor.pack(list))
	ok("запись цела", #back == #list and Decor.pack(back) == Decor.pack(list), round)
	local used = {}
	for i, t in list do
		local w, d = Decor.size(t.id, t.r)
		local layer = if Decor.items[t.id].kind == "flat" then 1 else 2
		for x = t.cx, t.cx + w - 1 do
			for z = t.cz, t.cz + d - 1 do
				local key = layer * 10000 + z * 100 + x
				ok("клетка одна", not used[key], t.id)
				used[key] = i
			end
		end
		if layer == 2 then
			ok("вход свободен", not (t.cz < 2 and t.cx < 11 and t.cx + w > 7), t.id)
		end
	end
	ok("свою клетку можно не менять", Decor.free(list, list[1], 1), round)
end
for _, s in { "", "zz", "????", "0100", 5, "00zz11", ("01"):rep(400) } do
	ok("битая запись не роняет", typeof(Decor.unpack(s)) == "table", s)
end
-- Готовые дворы: сколько вещей, каждая на годном месте, середина от дороги до калитки пуста, запись влезает целиком.
for level, most in { 7, 14, 22 } do
	local list = Decor.START[level]
	ok("вещей в готовом дворе", #list == most, #list)
	for i, t in list do
		local w = Decor.size(t.id, t.r)
		ok(`ступень {level}: {t.id} стоит годно`, Decor.free(list, t, i), t.cx .. " " .. t.cz)
		ok(`ступень {level}: {t.id} не на проходе`, Decor.items[t.id].kind == "flat" or t.cx + w <= 6 or t.cx >= 12, t.cx)
		ok("не больше предела", Decor.count(list, t.id) <= Decor.many(t.id), t.id)
	end
	ok("запись готового двора цела", #Decor.unpack(Decor.pack(list)) == #list, level)
	ok("не куплено: не стоит", #Decor.owned(list, { fire = 1, nest = 0 }) == 1, level)
end
print(`вещи двора: ок {good}, плохо {bad}`)
return bad
