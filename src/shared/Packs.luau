--!strict
-- Что лежит в наборах за Robux. Одна строка на набор: по ней сервер выдаёт, а окно предложения и магазин показывают.
-- Сменить зверя: pet, en и ru, world и три строки skills. Остальное подстроится.
-- world: мир, в котором зверь стоит на картинке. sky и sun: небо и солнце за спиной, цвет против цвета зверя.
-- skills: что умеет зверь, значок (имя наклейки из client/Stickers) и короткая фраза на двух языках.
export type Item = { id: string, count: number }
export type Line = { pic: string, en: string, ru: string }
export type Pack = {
	key: string, pet: string, en: string, ru: string, level: number, world: number, sled: string,
	sky: string, sun: string, ground: string, card: string,
	skills: { Line },
	hours: number, races: number, items: { Item }, trail: Line,
}

local Packs = {}
Packs.list = {
	{
		key = "PhoenixPack", pet = "phoenix", en = "Phoenix", ru = "Феникс", level = 20, world = 6, sled = "sled_lava",
		sky = "4B2BB5", sun = "FFF1C4", ground = "5B2F8C", card = "8A4DFF",
		skills = { { pic = "s_power", en = "Never weaker than your best pet", ru = "Не слабее твоего лучшего питомца" }, { pic = "s_nitro", en = "Fully grown from day one", ru = "Сразу взрослый" }, { pic = "podium", en = "Only in this pack", ru = "Есть только в этом наборе" } },
		hours = 1, races = 60, items = { { id = "potion_speed", count = 3 }, { id = "potion_coins", count = 3 }, { id = "treat", count = 20 } }, trail = { pic = "s_nitro", en = "Fire Trail", ru = "Огненный след" },
	},
	{
		key = "StarterPack", pet = "storm_wolf", en = "Storm Wolf", ru = "Грозовой волк", level = 10, world = 1, sled = "sled_husky",
		sky = "FF8A2B", sun = "FFF1C4", ground = "A9C8F7", card = "FF9A1F",
		skills = { { pic = "s_power", en = "Never weaker than your best pet", ru = "Не слабее твоего лучшего питомца" }, { pic = "s_nitro", en = "Comes at level 10", ru = "Сразу 10-го уровня" }, { pic = "podium", en = "Only in this pack", ru = "Есть только в этом наборе" } },
		hours = 1, races = 15, items = { { id = "potion_speed", count = 3 }, { id = "potion_coins", count = 3 } }, trail = { pic = "s_power", en = "Storm Trail", ru = "Грозовой след" },
	},
} :: { Pack }
Packs.byKey = {} :: { [string]: Pack }
for _, pack in Packs.list do
	Packs.byKey[pack.key] = pack
end

return Packs
