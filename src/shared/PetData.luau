--!strict
-- Питомцы: модель, зона яйца, редкость, сила, размер и перекраска слотов модели.
-- Сила питомца множит тренировку всей упряжки.

export type Pet = {
	id: string,
	model: string,
	zone: number, -- 0 = не из обычных яиц
	rarity: number, -- 1..5
	power: number,
	size: number, -- рост в studs при показе на базе
	en: string,
	ru: string,
	colors: { [string]: string },
}

local RARITY = {
	{ id = "common", en = "Common", ru = "Обычный", color = "C9D3E6", weight = 60, power = 1, size = 5 },
	{ id = "rare", en = "Rare", ru = "Редкий", color = "3FA9FF", weight = 28, power = 2.2, size = 7 },
	{ id = "epic", en = "Epic", ru = "Эпический", color = "B25CFF", weight = 10, power = 5, size = 10 },
	{ id = "legendary", en = "Legendary", ru = "Легендарный", color = "FFB81F", weight = 2, power = 14, size = 15 },
	{ id = "secret", en = "SECRET", ru = "СЕКРЕТНЫЙ", color = "FF3D8B", weight = 0, power = 60, size = 22 },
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

local function add(id: string, model: string, zone: number, rarity: number, en: string, ru: string, colors: { [string]: string }, power: number?, size: number?)
	local r = RARITY[rarity]
	local base = if zone > 0 then 2.5 ^ (zone - 1) else 1
	pets[id] = {
		id = id, model = model, zone = zone, rarity = rarity, en = en, ru = ru, colors = colors,
		power = power or math.floor(base * r.power * 10 + 0.5) / 10,
		size = size or (r.size + math.max(0, zone - 1) * 0.5),
	}
	table.insert(order, id)
end

add("snow_bunny", "bunny", 1, 1, "Snow Bunny", "Снежный зайка", { Main = "F7FBFF", Second = "FFFFFF", Dark = "8FB4D9", Accent = "FF9EC4" })
add("penguin", "penguin", 1, 2, "Penguin", "Пингвин", { Main = "2F4A7A", Second = "FFFFFF", Dark = "FF9A1F", Accent = "FFC24A" })
add("arctic_fox", "fox", 1, 3, "Arctic Fox", "Полярный лис", { Main = "DDF1FF", Second = "FFFFFF", Dark = "4A7FB8", Accent = "8FD8FF" })
add("frost_kitsune", "kitsune", 1, 4, "Frost Kitsune", "Морозная кицунэ", { Main = "6FC3FF", Second = "FFFFFF", Dark = "2C4FA8", Accent = "B8ECFF", Glow = "6FFBFF" })

add("fawn", "deer", 2, 1, "Fawn", "Оленёнок", { Main = "C98748", Second = "FFE9C7", Dark = "6B3F22", Accent = "FFF3DC" })
add("red_fox", "fox", 2, 2, "Red Fox", "Рыжий лис", { Main = "FF7A2B", Second = "FFF1E0", Dark = "4A2418", Accent = "FFB347" })
add("grey_wolf", "wolf", 2, 3, "Grey Wolf", "Серый волк", { Main = "7F8FA8", Second = "E6ECF5", Dark = "3A4358", Accent = "B7C3D6" })
add("spirit_stag", "deer", 2, 4, "Spirit Stag", "Дух леса", { Main = "3FBF7F", Second = "D8FFE2", Dark = "1E6B4F", Accent = "FFE066", Glow = "9DFF5C" })

add("capybara", "capybara", 3, 1, "Capybara", "Капибара", { Main = "B07A4A", Second = "D9A877", Dark = "5A3A24", Accent = "FF9A3D" })
add("crystal_ram", "ram", 3, 2, "Crystal Ram", "Хрустальный баран", { Main = "EDE4FF", Second = "FFFFFF", Dark = "5B4A8A", Accent = "9F7BFF" })
add("amethyst_wolf", "wolf", 3, 3, "Amethyst Wolf", "Аметистовый волк", { Main = "8A4DFF", Second = "E2CCFF", Dark = "3B1E80", Accent = "D18CFF" })
add("crystal_dragon", "dragon", 3, 4, "Crystal Dragon", "Хрустальный дракон", { Main = "39D0E8", Second = "D9FBFF", Dark = "1B6A9A", Accent = "9AF7FF", Glow = "C8FFFF" })

add("fennec", "fox", 4, 1, "Fennec", "Фенек", { Main = "F6D28B", Second = "FFF8E6", Dark = "8A5A2B", Accent = "FFB08A" })
add("golden_ram", "ram", 4, 2, "Dune Ram", "Баран дюн", { Main = "E8B45A", Second = "FFF0CF", Dark = "6E4420", Accent = "FF8A2B" })
add("dune_bear", "bear", 4, 3, "Dune Bear", "Медведь дюн", { Main = "D98A3D", Second = "FFE2B0", Dark = "6B3A1A", Accent = "FFC46B" })
add("sun_kitsune", "kitsune", 4, 4, "Sun Kitsune", "Солнечная кицунэ", { Main = "FF7A1F", Second = "FFF3DC", Dark = "7A2A14", Accent = "FFC83A", Glow = "FFE84A" })

add("gummy_bunny", "bunny", 5, 1, "Gummy Bunny", "Мармеладный зайка", { Main = "FF7FC2", Second = "FFD6EE", Dark = "B8327F", Accent = "FFF27A" })
add("axolotl", "axolotl", 5, 2, "Axolotl", "Аксолотль", { Main = "FFA8CF", Second = "FFE3F1", Dark = "D9558F", Accent = "FF4F8F" })
add("cotton_capy", "capybara", 5, 3, "Cotton Capy", "Сладкая капибара", { Main = "9BE7FF", Second = "FFFFFF", Dark = "4A9BC9", Accent = "FF8AD1" })
add("candy_mammoth", "mammoth", 5, 4, "Candy Mammoth", "Карамельный мамонт", { Main = "FF6FB5", Second = "FFE9F5", Dark = "A82A78", Accent = "FFF6C9", Glow = "FFFFFF" })

add("ember_bear", "bear", 6, 1, "Ember Bear", "Угольный медведь", { Main = "4A3338", Second = "FF9A4A", Dark = "24161A", Accent = "FF6A2B" })
add("lava_wolf", "wolf", 6, 2, "Lava Wolf", "Лавовый волк", { Main = "3A2A30", Second = "FF7A2B", Dark = "1C1216", Accent = "FFB02B" })
add("magma_ram", "ram", 6, 3, "Magma Ram", "Магмовый баран", { Main = "5A2E2E", Second = "FF8A4A", Dark = "2A1416", Accent = "FF4A1F" })
add("inferno_dragon", "dragon", 6, 4, "Inferno Dragon", "Дракон пламени", { Main = "D92B1F", Second = "FFC24A", Dark = "4A0F12", Accent = "FF8A1F", Glow = "FFE04A" })

add("shroom_deer", "deer", 7, 1, "Shroom Deer", "Грибной олень", { Main = "3E7F8C", Second = "D6FFF0", Dark = "1D3F52", Accent = "FF5C7A" })
add("toxic_axolotl", "axolotl", 7, 2, "Toxic Axolotl", "Ядовитый аксолотль", { Main = "5CE05A", Second = "E6FFC9", Dark = "1F7A3F", Accent = "D9FF3D" })
add("spore_mammoth", "mammoth", 7, 3, "Spore Mammoth", "Споровый мамонт", { Main = "3A5F8F", Second = "9BFFE0", Dark = "1C2E52", Accent = "E6FFF6" })
add("night_kitsune", "kitsune", 7, 4, "Night Kitsune", "Ночная кицунэ", { Main = "3B2A7A", Second = "D9CCFF", Dark = "1A123F", Accent = "8A6BFF", Glow = "4AFFC8" })

add("astro_penguin", "penguin", 8, 1, "Astro Penguin", "Космопингвин", { Main = "E8EAFF", Second = "5C6BFF", Dark = "FF7A2B", Accent = "FFC24A" })
add("star_bear", "bear", 8, 2, "Star Bear", "Звёздный медведь", { Main = "2E2F7A", Second = "FFE27A", Dark = "15153F", Accent = "FF8AF0" })
add("nebula_mammoth", "mammoth", 8, 3, "Nebula Mammoth", "Мамонт туманности", { Main = "7A2EA8", Second = "FF9AF0", Dark = "2E1052", Accent = "C9F6FF" })
add("galaxy_dragon", "dragon", 8, 4, "Galaxy Dragon", "Дракон галактики", { Main = "231A5C", Second = "FF6BF2", Dark = "0E0A2E", Accent = "5CE1FF", Glow = "FFF27A" })

add("baby_yeti", "yeti", 0, 5, "Baby Yeti", "Малыш йети", { Main = "F2FAFF", Second = "8FD0FF", Dark = "2E5A9A", Accent = "FFFFFF", Glow = "6FFBFF" }, 2500, 22)
add("thunder_wolf", "wolf", 0, 4, "Thunder Wolf", "Громовой волк", { Main = "1F2A5C", Second = "FFE93D", Dark = "0E1430", Accent = "5CF0FF", Glow = "FFF23D" }, 24, 12)

local M = {}
M.pets = pets
M.order = order
M.RARITY = RARITY
M.MUTATION = MUTATION
M.MUTATION_ORDER = MUTATION_ORDER

function M.power(petId: string, mutation: string): number
	return pets[petId].power * MUTATION[mutation].mult
end

return M
