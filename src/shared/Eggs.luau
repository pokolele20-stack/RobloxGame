--!strict
-- Яйца: по одному на зону, счастливое каждой зоны с дороги с вопросом, плюс яйцо йети с серверного события.
-- Шансы собираются из PetData, поэтому таблица в интерфейсе и бросок на сервере одинаковы.
local PetData = require(script.Parent.PetData)

export type Egg = { id: string, zone: number, seconds: number, en: string, ru: string, shell: string, spot: string, base: string, luck: number, tiers: { any }, coat: string? }

local HATCH = { 15, 45, 120, 300, 600, 1200, 2400, 3600 }
local LOOK = {
	{ "egg_snow", "Snow Egg", "Снежное яйцо", "EAF6FF", "6FC3FF" },
	{ "egg_pine", "Forest Egg", "Лесное яйцо", "8FE05A", "2E8B3D" },
	{ "egg_crystal", "Crystal Egg", "Кристальное яйцо", "B79BFF", "5A36D6" },
	{ "egg_desert", "Desert Egg", "Пустынное яйцо", "FFD27A", "D9822B" },
	{ "egg_candy", "Candy Egg", "Сладкое яйцо", "FF9AD5", "FFF27A" },
	{ "egg_lava", "Lava Egg", "Лавовое яйцо", "4A2A2E", "FF6A1F" },
	{ "egg_shroom", "Mushroom Egg", "Грибное яйцо", "2F6F7A", "4AFFC8" },
	{ "egg_space", "Space Egg", "Космическое яйцо", "2E2A7A", "FF6BF2" },
}

-- Секретный зверь прячется в яйцах этих миров.
local SECRET: { [number]: string } = { [5] = "celestial_qilin", [6] = "celestial_qilin", [7] = "void_tarasque", [8] = "void_tarasque" }

local eggs: { [string]: Egg } = {}
local order: { string } = {}

for zone, look in LOOK do
	local tiers = {}
	for _, petId in PetData.order do
		local pet = PetData.pets[petId]
		if pet.zone == zone then
			local r = PetData.RARITY[pet.rarity]
			table.insert(tiers, { name = r.id, rarity = pet.rarity, weight = r.weight, lucky = pet.rarity >= 3, items = { { id = petId, weight = 1 } } })
		end
	end
	local secret = SECRET[zone]
	if secret then
		table.insert(tiers, { name = "secret", rarity = 5, weight = PetData.RARITY[5].weight, lucky = true, items = { { id = secret, weight = 1 } } })
	end
	eggs[look[1]] = { id = look[1], zone = zone, seconds = HATCH[zone], en = look[2], ru = look[3], shell = look[4], spot = look[5], base = look[1], luck = 1, tiers = tiers }
	table.insert(order, look[1])
end

-- Яйцо йети растёт с игроком: внутри зверь того мира, до которого он доехал, не ниже эпического. Состав даёт M.of.
eggs.egg_yeti = { id = "egg_yeti", zone = 0, seconds = 900, en = "Yeti Egg", ru = "Яйцо йети", shell = "F2FAFF", spot = "2E5A9A", base = "egg_yeti", luck = 1, tiers = {} }
table.insert(order, "egg_yeti")

-- Счастливое яйцо на ногах (LuckyEgg): тот же мир, время и звери, но при вылуплении удача игрока умножается на luck.
-- Попадается на дороге с вопросом, и его даёт морж, когда сияющие кончились (Post). Его не продают, поэтому forZone, fit и торговец о нём не знают.
local LUCKY = { "Счастливое снежное яйцо", "Счастливое лесное яйцо", "Счастливое кристальное яйцо", "Счастливое пустынное яйцо", "Счастливое сладкое яйцо", "Счастливое лавовое яйцо", "Счастливое грибное яйцо", "Счастливое космическое яйцо" }
local luckies: { string } = {}
for zone, ru in LUCKY do
	local egg = table.clone(eggs[order[zone]])
	egg.id, egg.en, egg.ru, egg.luck = (string.gsub(egg.id, "^egg_", "egg_lucky_")), "Lucky " .. egg.en, ru, 3
	eggs[egg.id] = egg
	luckies[zone] = egg.id
	table.insert(order, egg.id)
end

-- Сияющее яйцо события (Post): свой состав, удача и окрас из него не меняются. Его не продают и не дарят.
local RADIANT = { { "yeti_king", 50 }, { "celestial_qilin", 30 }, { "void_tarasque", 15 }, { "walrus_pup", 5 } }
local radiant = {}
for _, row in RADIANT do
	table.insert(radiant, { name = "secret", rarity = 5, weight = row[2], lucky = false, items = { { id = row[1], weight = 1 } } })
end
eggs.egg_radiant = { id = "egg_radiant", zone = 0, seconds = 60, en = "Radiant Egg", ru = "Сияющее яйцо", shell = "F6FBFF", spot = "8F63F2", base = "egg_radiant", luck = 1, tiers = radiant, coat = "radiant" }
table.insert(order, "egg_radiant")

local M = {}
M.eggs = eggs
M.order = order
function M.forZone(zone: number): string
	return order[zone]
end
function M.lucky(zone: number): string
	return luckies[zone]
end

-- Награда не по росту разгоняла новичка сразу на несколько миров: яйцо дальше следующего мира меняется на яйцо следующего.
-- Яйцо йети выдают с четвёртого мира, раньше вместо него тоже яйцо следующего. Прочие предметы не меняются.
M.YETI = 4
function M.fit(id: string, zone: number): string
	local egg = eggs[id]
	if not egg or egg.coat or (if egg.zone == 0 then zone >= M.YETI else egg.zone <= zone + 1) then
		return id
	end
	return order[zone + 1]
end

-- Яйцо, каким оно будет у игрока, доехавшего до мира zone.
local yetis: { Egg } = {}
for zone = M.YETI, #HATCH do
	local own = eggs[order[zone]].tiers
	local tiers = {}
	for _, tier in own do
		if tier.rarity == 3 or tier.rarity == 4 then
			table.insert(tiers, { name = tier.name, rarity = tier.rarity, weight = if tier.rarity == 3 then 90 else 9, lucky = tier.rarity == 4, items = tier.items })
		end
	end
	table.insert(tiers, { name = "secret", rarity = 5, weight = 1, lucky = true, items = { { id = "yeti_king", weight = 1 } } })
	local egg = table.clone(eggs.egg_yeti)
	egg.tiers = tiers
	yetis[zone] = egg
end
function M.of(id: string, zone: number): Egg
	return if id == "egg_yeti" then yetis[math.max(zone, M.YETI)] else eggs[id]
end

-- Самое первое яйцо: зверь не ниже редкого, шанс на эпического и легендарного чуть выше обычного.
function M.first(a: number): string
	return if a < 0.03 then "frost_mammoth" elseif a < 0.2 then "frost_narwhal" else "snow_markhor"
end

-- Шансы питомцев яйца в процентах с учётом удачи.
function M.odds(egg: Egg, luck: number): { { id: string, chance: number } }
	local total = 0
	for _, tier in egg.tiers do
		total += tier.weight * (if tier.lucky then luck else 1)
	end
	local out = {}
	for _, tier in egg.tiers do
		table.insert(out, { id = tier.items[1].id, chance = tier.weight * (if tier.lucky then luck else 1) / total * 100 })
	end
	return out
end

-- Мутация по случайному числу 0..1. boost: во сколько раз чаще (северное сияние).
function M.mutation(b: number, boost: number): string
	local edge = 0
	for _, id in { "rainbow", "gold", "ice" } do
		edge += PetData.MUTATION[id].chance * boost
		if b < edge then
			return id
		end
	end
	return "normal"
end

-- Ступень по случайному числу 0..1: чаще всего никакой.
function M.tier(b: number, luck: number): string?
	local edge = 0
	for i = #PetData.TIER_ORDER, 1, -1 do
		local id = PetData.TIER_ORDER[i]
		edge += PetData.TIER[id].chance * luck
		if b < edge then
			return id
		end
	end
	return nil
end

-- a — случайное число 0..1. least: редкость не ниже этой (счётчик удачи).
function M.species(egg: Egg, luck: number, a: number, least: number?): string
	local total = 0
	local pick = {}
	for _, tier in egg.tiers do
		if tier.rarity >= (least or 0) then
			local w = tier.weight * (if tier.lucky then luck else 1)
			total += w
			table.insert(pick, { id = tier.items[1].id, w = w })
		end
	end
	local at = a * total
	for _, row in pick do
		at -= row.w
		if at < 0 then
			return row.id
		end
	end
	return pick[1].id
end
return M
