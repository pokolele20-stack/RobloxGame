--!strict
-- Питомцы: мир яйца, редкость, сила, размер, взросление.
-- Сила питомца множит тренировку всей упряжки.

-- Модель и палитра зовутся так же, как питомец (docs/roster.md).

export type Pet = {
	id: string,
	zone: number, -- мир яйца; 0 = не из обычных яиц
	rarity: number, -- 1..5
	power: number,
	size: number, -- рост взрослого в studs
	en: string,
	ru: string,
	paid: boolean?, -- только за Robux: в счёт альбома не идёт
	event: boolean?, -- только из события: в счёт альбома не идёт
	bond: number?, -- сила не ниже такой доли от сильнейшего в упряжке: зверь не устаревает и всегда едет
	perk: { [string]: number }?, -- прибавка к параметрам заезда, пока зверь в упряжке
}

local RARITY = {
	{ id = "common", en = "Common", ru = "Обычный", color = "C9D3E6", weight = 60, power = 1, size = 6 },
	{ id = "rare", en = "Rare", ru = "Редкий", color = "3FA9FF", weight = 28, power = 2.2, size = 8.5 },
	{ id = "epic", en = "Epic", ru = "Эпический", color = "B25CFF", weight = 10, power = 5, size = 11.5 },
	{ id = "legendary", en = "Legendary", ru = "Легендарный", color = "FFB81F", weight = 2, power = 14, size = 16 },
	{ id = "secret", en = "Secret", ru = "Секретный", color = "FF3D8B", weight = 0.1, power = 60, size = 22 },
}

-- Мутации перекрашивают ту же модель.
local MUTATION: { [string]: any } = {
	normal = { id = "normal", order = 1, mult = 1, en = "", ru = "", color = "FFFFFF" },
	ice = { id = "ice", order = 2, mult = 2, chance = 0.08, en = "Frozen", ru = "Ледяной", color = "7FE3FF" },
	gold = { id = "gold", order = 3, mult = 5, chance = 0.02, en = "Gold", ru = "Золотой", color = "FFC928" },
	rainbow = { id = "rainbow", order = 4, mult = 12, chance = 0.003, en = "Rainbow", ru = "Радужный", color = "FF5CE1" },
	-- Только из сияющего яйца (Post): не выпадает, не сливается, не улучшается. Сила своя вместо силы вида, иначе новичок перепрыгнул бы шесть миров.
	radiant = { id = "radiant", order = 5, mult = 1, power = 14, en = "Radiant", ru = "Сияющий", color = "7DF5D2" },
}
-- Сияющий растёт вместе с игроком: доля от сильнейшего обычного зверя в упряжке. Купленным (1 и больше) уступает.
local GLOW: { [string]: number } = { yeti_king = 0.6, celestial_qilin = 0.65, void_tarasque = 0.7, walrus_pup = 0.8 }
local MUTATION_ORDER = { "normal", "ice", "gold", "rainbow" }

-- Ступени: выпадают любому зверю поверх редкости и окраса. mult умножает силу, perk прибавляется к параметрам заезда, пока зверь в упряжке.
-- Одинаковые прибавки не складываются: берётся большая.
export type Tier = { id: string, order: number, mult: number, chance: number, en: string, ru: string, color: string, color2: string, perk: { [string]: number } }
local TIER: { [string]: Tier } = {
	lucky = { id = "lucky", order = 1, mult = 1.5, chance = 1 / 25, en = "Lucky", ru = "Удачливый", color = "4FD04A", color2 = "FFE56B", perk = { coins = 0.05 } },
	mythic = { id = "mythic", order = 2, mult = 2, chance = 1 / 60, en = "Mythic", ru = "Мифический", color = "C24DFF", color2 = "FF8CF0", perk = { magnet = 6 } },
	haunted = { id = "haunted", order = 3, mult = 3, chance = 1 / 150, en = "Haunted", ru = "Призрачный", color = "45E0C4", color2 = "E9FFFA", perk = { basket = 1 } },
	apocalyptic = { id = "apocalyptic", order = 4, mult = 4, chance = 1 / 400, en = "Apocalyptic", ru = "Апокалипсис", color = "FF3B1F", color2 = "FFB347", perk = { shields = 1 } },
	cosmic = { id = "cosmic", order = 5, mult = 6, chance = 1 / 1000, en = "Cosmic", ru = "Космический", color = "5B5CFF", color2 = "7CE8FF", perk = { magnet = 9, basket = 1 } },
	celestial = { id = "celestial", order = 6, mult = 8, chance = 1 / 2500, en = "Celestial", ru = "Целестиал", color = "5CC8FF", color2 = "FFF0A8", perk = { nitro = 1 } },
	shadow = { id = "shadow", order = 7, mult = 12, chance = 1 / 7000, en = "Shadow", ru = "Теневой", color = "6A2BD9", color2 = "E05CFF", perk = { shields = 2 } },
	eternal = { id = "eternal", order = 8, mult = 20, chance = 1 / 20000, en = "Eternal", ru = "Вечный", color = "FFFFFF", color2 = "FFD6F4", perk = { magnet = 9, shields = 2, nitro = 1, basket = 1, coins = 0.25 } },
}
local TIER_ORDER = { "lucky", "mythic", "haunted", "apocalyptic", "cosmic", "celestial", "shadow", "eternal" }

local pets: { [string]: Pet } = {}
local order: { string } = {}

local function add(id: string, zone: number, rarity: number, en: string, ru: string, power: number?, bond: number?)
	local r = RARITY[rarity]
	pets[id] = {
		id = id, zone = zone, rarity = rarity, en = en, ru = ru, bond = bond, size = r.size,
		power = power or math.floor(2.5 ^ (zone - 1) * r.power * 10 + 0.5) / 10,
	}
	table.insert(order, id)
end

add("frost_jerboa", 1, 1, "Snow Bunny", "Снежный зайчик")
add("snow_markhor", 1, 2, "Snow Goat", "Снежный козёл")
add("frost_narwhal", 1, 3, "Snow Narwhal", "Снежный нарвал")
add("frost_mammoth", 1, 4, "Snow Mammoth", "Снежный мамонт")

add("leaf_pangolin", 2, 1, "Leaf Pangolin", "Лесной панголин")
add("moss_shoebill", 2, 2, "Forest Stork", "Лесной китоглав")
add("grove_tortoise", 2, 3, "Forest Turtle", "Лесная черепаха")
add("spirit_stag", 2, 4, "Forest Deer", "Лесной олень")

add("crystal_nautilus", 3, 1, "Crystal Nautilus", "Кристальный наутилус")
add("prism_mantis", 3, 2, "Crystal Mantis", "Кристальный богомол")
add("crystal_dimetrodon", 3, 3, "Crystal Dino", "Кристальный динозавр")
add("crystal_dragon", 3, 4, "Crystal Dragon", "Кристальный дракон")

add("sand_moloch", 4, 1, "Sand Lizard", "Песчаная ящерица")
add("dune_secretary", 4, 2, "Desert Bird", "Птица пустыни")
add("dune_ammit", 4, 3, "Pharaoh Croc", "Крокодил фараона")
add("sun_lion", 4, 4, "Sun Lion", "Солнечный лев")

add("candy_glaucus", 5, 1, "Candy Slug", "Сладкий слизень")
add("candy_baku", 5, 2, "Candy Tapir", "Сладкий тапир")
add("candy_hippocampus", 5, 3, "Candy Seahorse", "Сладкий морской конёк")
add("candy_kraken", 5, 4, "Candy Kraken", "Сладкий кракен")

add("ember_tarsier", 6, 1, "Ember", "Уголёк")
add("lava_babirusa", 6, 2, "Lava Boar", "Лавовый кабан")
add("magma_therizino", 6, 3, "Lava Raptor", "Лавовый раптор")
add("inferno_dragon", 6, 4, "Fire Dragon", "Огненный дракон")

add("shroom_armadillo", 7, 1, "Mushroom Armadillo", "Грибной броненосец")
add("toxic_angler", 7, 2, "Toxic Angler", "Ядовитый удильщик")
add("night_panther", 7, 3, "Night Panther", "Ночная пантера")
add("toxic_hydra", 7, 4, "Toxic Hydra", "Ядовитая гидра")

add("moon_moth", 8, 1, "Moon Moth", "Лунный мотылёк")
add("star_anomalocaris", 8, 2, "Star Shrimp", "Звёздная креветка")
add("nebula_quetzal", 8, 3, "Space Bird", "Космическая птица")
add("astral_leviathan", 8, 4, "Space Leviathan", "Космический левиафан")

-- Из набора за Robux и за события. bond: никогда не устаревают.
add("storm_wolf", 0, 4, "Storm Wolf", "Грозовой волк", 24, 1)
add("phoenix", 0, 4, "Phoenix", "Феникс", 60, 1)
add("shatter_bull", 0, 4, "Shatter Bull", "Бык-осколок", 60, 1)
add("hoop_cobra", 0, 4, "Hoop Cobra", "Кобра-колесо", 16, 0.5)
add("prism_ceratops", 0, 4, "Dome Ceratops", "Трицератопс-купол", 90, 1.25)
for _, id in { "storm_wolf", "phoenix", "shatter_bull", "hoop_cobra", "prism_ceratops" } do
	pets[id].paid = true
end
pets.shatter_bull.perk = { ram = 1 } -- раз в S.RAM.wait секунд сносит препятствие (Sim.beast)
pets.prism_ceratops.perk = { dome = 1 } -- раз в S.DOME.wait секунд накрывает сани куполом (Sim.shelter)
pets.hoop_cobra.perk = { hoop = 1, nitro = 1 } -- рывок на секунду дольше, снесённое на нём даёт монеты

add("yeti_king", 0, 5, "Yeti King", "Король йети", 2500)
add("celestial_qilin", 0, 5, "Sky Qilin", "Небесный цилинь", 6000)
add("void_tarasque", 0, 5, "Void Beast", "Зверь пустоты", 36000)
add("walrus_pup", 0, 5, "Walrus Pup", "Моржонок", 2500)
pets.walrus_pup.event, pets.walrus_pup.size = true, 13
pets.crystal_dragon.size *= 1.5 -- свёрнут кольцом: по росту иначе вышел бы мельче обычных

local M = {}
M.pets = pets
M.order = order
M.FREE = 0 -- сколько видов собирается без Robux
for _, pet in pets do
	M.FREE += if pet.paid or pet.event then 0 else 1
end
M.RARITY = RARITY
M.MUTATION = MUTATION
M.TIER = TIER
M.TIER_ORDER = TIER_ORDER
M.MUTATION_ORDER = MUTATION_ORDER
-- Доля от сильнейшего в упряжке, ниже которой зверь не опускается. Сколько он даёт на деле, считает Balance.pull.
function M.bond(id: string, mutation: string): number?
	return if mutation == "radiant" then GLOW[id] or 0.6 else pets[id].bond
end

-- В какой окрас сливаются четверо таких. nil: выше некуда, или это сияющий, его не сливают.
function M.after(mutation: string): string?
	local at = table.find(MUTATION_ORDER, mutation)
	return if at then MUTATION_ORDER[at + 1] else nil
end

-- Взросление. x — секунды работы: на дорожке 1 за секунду, в заезде 4.
M.MAX_LEVEL = 20
M.GROWTH = 0.2 -- на столько от силы детёныша каждый уровень добавляет: взрослый сильнее впятеро
local FULL = 18000
function M.level(x: number?): number
	return math.min(M.MAX_LEVEL, 1 + math.floor((M.MAX_LEVEL - 1) * math.sqrt((x or 0) / FULL) + 1e-6))
end
function M.levelXp(level: number): number
	return FULL * ((level - 1) / (M.MAX_LEVEL - 1)) ^ 2
end
-- Рост на уровне: малыш 0,7 взрослого, старик 1,3.
function M.grown(level: number): number
	return 0.7 + 0.6 * (level - 1) / (M.MAX_LEVEL - 1)
end
-- Во сколько раз зверь в лагере крупнее мерок двора. Одно число и во дворе, и под седлом: первый уровень 0,75, двадцатый 1, выше владельцу показалось слишком крупно.
-- Купленные за Robux крупнее остальных: кобра на 20 %, бык на 30, трицератопс на 50 (владелец, 01.01.2027).
local BIG = { storm_wolf = 1.15, phoenix = 1.15, hoop_cobra = 1.2, shatter_bull = 1.3, prism_ceratops = 1.5 } :: { [string]: number }
function M.bulk(s: string, level: number): number
	return math.round((BIG[s] or 1) * (0.75 + 0.25 * (level - 1) / (M.MAX_LEVEL - 1)) * 1000) / 1000
end

-- Куплен за Robux или получен на ивенте: второй раз его не взять, поэтому сброс прогресса его не забирает.
function M.dear(pet: { s: string, m: string }): boolean
	return pets[pet.s].paid == true or pets[pet.s].event == true or pet.m == "radiant"
end

function M.power(petId: string, mutation: string, x: number?, tier: string?): number
	return (MUTATION[mutation].power or pets[petId].power) * MUTATION[mutation].mult * (if tier then TIER[tier].mult else 1) * (1 + M.GROWTH * (M.level(x) - 1))
end

-- О какой ступени слышит весь сервер: «Удачливый» выпадает слишком часто.
function M.loud(tier: string?): boolean
	return tier ~= nil and TIER[tier].order >= 2
end

return M
