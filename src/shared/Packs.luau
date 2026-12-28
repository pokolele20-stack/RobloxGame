--!strict
-- Что лежит в наборах за Robux. Одна строка на набор: по ней сервер выдаёт, а окно предложения, магазин и лагерь показывают.
-- Сменить зверя: pet, en и ru, world и три строки skills. Сменить состав: level, hours, races, items и прибавить VERSION.
-- world: мир, в котором зверь стоит в окне. sky и sun: небо и солнце за спиной, цвет против цвета зверя. ground: земля, card: цвет плиты.
-- skills: что умеет зверь. pic: имя наклейки из client/Stickers, act: сценка из client/Stage, en и ru: короткая правдивая фраза.
-- trail: два цвета следа за санями, он достаётся вместе с набором.
-- was: что выдавали раньше. Кто купил набор тогда, один раз получает при входе недостающее (server/Game/Store).
local Zones = require(script.Parent.Zones)

export type Skill = { pic: string, act: string, en: string, ru: string }
export type Pack = {
	key: string, pet: string, en: string, ru: string, level: number, world: number,
	sky: string, sun: string, ground: string, card: string,
	skills: { Skill }, trail: { string },
	hours: number, races: number, items: { [string]: number },
	was: { pet: string, items: { [string]: number } },
}

local Packs = { VERSION = 2 } -- 1: состав до 28.12.2026
Packs.ITEMS = { "potion_speed", "potion_coins", "treat" } -- в каком порядке вещи лежат в окне
Packs.list = {
	{
		key = "PhoenixPack", pet = "phoenix", en = "Phoenix", ru = "Феникс", level = 20, world = 6,
		sky = "4B2BB5", sun = "FFF1C4", ground = "5B2F8C", card = "8A4DFF",
		skills = {
			{ pic = "s_power", act = "roar", en = "Always your strongest pet", ru = "Всегда сильнейший в команде" },
			{ pic = "podium", act = "grow", en = "Comes at level 20", ru = "Сразу 20 уровень" },
			{ pic = "s_nitro", act = "trail", en = "Leaves a fire trail", ru = "Оставляет огненный след" },
		},
		trail = { "FFD22E", "FF4A1C" },
		hours = 1, races = 60, items = { potion_speed = 3, potion_coins = 3, treat = 20 },
		was = { pet = "phoenix", items = { treat = 20, potion_luck = 3 } },
	},
	{
		key = "StarterPack", pet = "storm_wolf", en = "Storm Wolf", ru = "Грозовой волк", level = 10, world = 1,
		sky = "FF8A2B", sun = "FFF1C4", ground = "A9C8F7", card = "FF9A1F",
		skills = {
			{ pic = "s_power", act = "roar", en = "Always your strongest pet", ru = "Всегда сильнейший в команде" },
			{ pic = "podium", act = "grow", en = "Comes at level 10", ru = "Сразу 10 уровень" },
			{ pic = "s_nitro", act = "trail", en = "Leaves a storm trail", ru = "Оставляет грозовой след" },
		},
		trail = { "5CF0FF", "3A6BFF" },
		hours = 1, races = 15, items = { potion_speed = 3, potion_coins = 3 },
		was = { pet = "storm_wolf", items = { potion_speed = 3, potion_coins = 3 } },
	},
} :: { Pack }
Packs.byKey = {} :: { [string]: Pack }
for _, pack in Packs.list do
	Packs.byKey[pack.key] = pack
end

-- Наборы предлагаем тому, кто сам доехал до леса: до этого игрок ещё учится.
function Packs.ready(best: number): boolean
	return Zones.indexAt(best) >= 2
end

return Packs
