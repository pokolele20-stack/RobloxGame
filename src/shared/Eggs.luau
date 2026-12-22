--!strict
-- Яйца: по одному на зону, плюс яйцо йети с серверного события.
-- Шансы собираются из PetData, поэтому таблица в интерфейсе и бросок на сервере одинаковы.
local PetData = require(script.Parent.PetData)

export type Egg = { id: string, zone: number, seconds: number, en: string, ru: string, shell: string, spot: string, tiers: { any } }

local HATCH = { 15, 45, 120, 300, 600, 1200, 2400, 3600 }
local LOOK = {
	{ "egg_snow", "Snow Egg", "Снежное яйцо", "EAF6FF", "6FC3FF" },
	{ "egg_pine", "Forest Egg", "Лесное яйцо", "8FE05A", "2E8B3D" },
	{ "egg_crystal", "Crystal Egg", "Хрустальное яйцо", "B79BFF", "5A36D6" },
	{ "egg_desert", "Desert Egg", "Пустынное яйцо", "FFD27A", "D9822B" },
	{ "egg_candy", "Candy Egg", "Сладкое яйцо", "FF9AD5", "FFF27A" },
	{ "egg_lava", "Lava Egg", "Лавовое яйцо", "4A2A2E", "FF6A1F" },
	{ "egg_shroom", "Glow Egg", "Светящееся яйцо", "2F6F7A", "4AFFC8" },
	{ "egg_space", "Space Egg", "Космическое яйцо", "2E2A7A", "FF6BF2" },
}

local eggs: { [string]: Egg } = {}
local order: { string } = {}

for zone, look in LOOK do
	local tiers = {}
	for _, petId in PetData.order do
		local pet = PetData.pets[petId]
		if pet.zone == zone then
			local r = PetData.RARITY[pet.rarity]
			table.insert(tiers, { name = r.id, weight = r.weight, lucky = pet.rarity >= 3, items = { { id = petId, weight = 1 } } })
		end
	end
	eggs[look[1]] = { id = look[1], zone = zone, seconds = HATCH[zone], en = look[2], ru = look[3], shell = look[4], spot = look[5], tiers = tiers }
	table.insert(order, look[1])
end

eggs.egg_yeti = {
	id = "egg_yeti", zone = 0, seconds = 900, en = "Yeti Egg", ru = "Яйцо йети", shell = "F2FAFF", spot = "2E5A9A",
	tiers = {
		{ name = "rare", weight = 60, items = { { id = "penguin", weight = 1 } } },
		{ name = "epic", weight = 30, items = { { id = "cotton_capy", weight = 1 } } },
		{ name = "legendary", weight = 9, lucky = true, items = { { id = "candy_mammoth", weight = 1 } } },
		{ name = "secret", weight = 1, lucky = true, items = { { id = "baby_yeti", weight = 1 } } },
	},
}
table.insert(order, "egg_yeti")

local M = {}
M.eggs = eggs
M.order = order
function M.forZone(zone: number): string
	return order[zone]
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

-- a и b — случайные числа 0..1: вид и мутация.
function M.roll(egg: Egg, luck: number, a: number, b: number): (string, string)
	local odds = M.odds(egg, luck)
	local species = odds[1].id
	local acc = 0
	for _, row in odds do
		acc += row.chance / 100
		if a < acc then
			species = row.id
			break
		end
	end
	local MUT = PetData.MUTATION
	local mutation = "normal"
	local edge = 0
	for _, id in { "rainbow", "gold", "ice" } do
		edge += MUT[id].chance * luck
		if b < edge then
			mutation = id
			break
		end
	end
	return species, mutation
end
return M
