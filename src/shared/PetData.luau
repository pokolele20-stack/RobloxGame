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
	bond: boolean?, -- сила не ниже сильнейшего в упряжке
}

local RARITY = {
	{ id = "common", en = "Common", ru = "Обычный", color = "C9D3E6", weight = 60, power = 1, size = 6 },
	{ id = "rare", en = "Rare", ru = "Редкий", color = "3FA9FF", weight = 28, power = 2.2, size = 8.5 },
	{ id = "epic", en = "Epic", ru = "Эпический", color = "B25CFF", weight = 10, power = 5, size = 11.5 },
	{ id = "legendary", en = "Legendary", ru = "Легендарный", color = "FFB81F", weight = 2, power = 14, size = 16 },
	{ id = "secret", en = "SECRET", ru = "СЕКРЕТНЫЙ", color = "FF3D8B", weight = 0.1, power = 60, size = 22 },
}

-- Мутации перекрашивают ту же модель.
local MUTATION: { [string]: any } = {
	normal = { id = "normal", order = 1, mult = 1, en = "", ru = "", color = "FFFFFF" },
	ice = { id = "ice", order = 2, mult = 2, chance = 0.08, en = "Ice", ru = "Ледяной", color = "7FE3FF" },
	gold = { id = "gold", order = 3, mult = 5, chance = 0.02, en = "Golden", ru = "Золотой", color = "FFC928" },
	rainbow = { id = "rainbow", order = 4, mult = 12, chance = 0.003, en = "Rainbow", ru = "Радужный", color = "FF5CE1" },
}
local MUTATION_ORDER = { "normal", "ice", "gold", "rainbow" }

local pets: { [string]: Pet } = {}
local order: { string } = {}

local function add(id: string, zone: number, rarity: number, en: string, ru: string, power: number?, bond: boolean?)
	local r = RARITY[rarity]
	pets[id] = {
		id = id, zone = zone, rarity = rarity, en = en, ru = ru, bond = bond, size = r.size,
		power = power or math.floor(2.5 ^ (zone - 1) * r.power * 10 + 0.5) / 10,
	}
	table.insert(order, id)
end

add("frost_jerboa", 1, 1, "Frost Jerboa", "Морозный тушканчик")
add("snow_markhor", 1, 2, "Snow Markhor", "Снежный мархур")
add("frost_narwhal", 1, 3, "Sky Narwhal", "Небесный нарвал")
add("frost_mammoth", 1, 4, "Frost Mammoth", "Ледяной мамонт")

add("leaf_pangolin", 2, 1, "Leaf Pangolin", "Лиственный панголин")
add("moss_shoebill", 2, 2, "Moss Shoebill", "Моховой китоглав")
add("grove_tortoise", 2, 3, "Grove Tortoise", "Черепаха-роща")
add("spirit_stag", 2, 4, "Spirit Stag", "Олень-дух")

add("crystal_nautilus", 3, 1, "Crystal Nautilus", "Хрустальный наутилус")
add("prism_mantis", 3, 2, "Prism Mantis", "Призменный богомол")
add("crystal_dimetrodon", 3, 3, "Crystal Dimetrodon", "Хрустальный диметродон")
add("crystal_dragon", 3, 4, "Crystal Dragon", "Хрустальный дракон")

add("sand_moloch", 4, 1, "Sand Moloch", "Песчаный молох")
add("dune_secretary", 4, 2, "Dune Secretary Bird", "Секретарь дюн")
add("dune_ammit", 4, 3, "Ammit", "Амат, страж пирамид")
add("sun_lion", 4, 4, "Sun Lion", "Солнечный лев")

add("candy_glaucus", 5, 1, "Sugar Glaucus", "Сахарный главк")
add("candy_baku", 5, 2, "Dream Baku", "Баку, пожиратель снов")
add("candy_hippocampus", 5, 3, "Caramel Hippocampus", "Карамельный гиппокамп")
add("candy_kraken", 5, 4, "Candy Kraken", "Карамельный кракен")

add("ember_tarsier", 6, 1, "Ember Tarsier", "Угольный долгопят")
add("lava_babirusa", 6, 2, "Lava Babirusa", "Лавовая бабирусса")
add("magma_therizino", 6, 3, "Magma Therizinosaur", "Магмовый теризинозавр")
add("inferno_dragon", 6, 4, "Inferno Wyvern", "Виверна пламени")

add("shroom_armadillo", 7, 1, "Shroom Armadillo", "Грибной броненосец")
add("toxic_angler", 7, 2, "Toxic Angler", "Ядовитый удильщик")
add("night_panther", 7, 3, "Night Panther", "Ночная пантера")
add("toxic_hydra", 7, 4, "Toxic Hydra", "Ядовитая гидра")

add("moon_moth", 8, 1, "Moon Moth", "Лунный мотылёк")
add("star_anomalocaris", 8, 2, "Star Anomalocaris", "Звёздный аномалокарис")
add("nebula_quetzal", 8, 3, "Nebula Quetzalcoatlus", "Кетцаль туманности")
add("astral_leviathan", 8, 4, "Astral Leviathan", "Астральный левиафан")

-- Из набора за Robux и за события. bond: никогда не устаревают.
add("storm_wolf", 0, 4, "Storm Wolf", "Грозовой волк", 24, true)
add("phoenix", 0, 4, "Phoenix", "Феникс", 60, true)

add("yeti_king", 0, 5, "Yeti King", "Король йети", 2500)
add("celestial_qilin", 0, 5, "Celestial Qilin", "Небесный цилинь", 6000)
add("void_tarasque", 0, 5, "Void Tarasque", "Тараск бездны", 36000)
pets.crystal_dragon.size *= 1.5 -- свёрнут кольцом: по росту иначе вышел бы мельче обычных

local M = {}
M.pets = pets
M.order = order
M.RARITY = RARITY
M.MUTATION = MUTATION
M.MUTATION_ORDER = MUTATION_ORDER

-- Взросление. x — секунды работы: на дорожке 1 за секунду, в заезде 4.
M.MAX_LEVEL = 20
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

function M.power(petId: string, mutation: string, x: number?): number
	return pets[petId].power * MUTATION[mutation].mult * (1 + 0.1 * (M.level(x) - 1))
end

return M
