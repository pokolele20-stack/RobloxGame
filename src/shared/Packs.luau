--!strict
-- Что лежит в наборах за Robux. Одна строка на набор: по ней сервер выдаёт, а окно предложения, магазин и лагерь показывают.
-- Сменить зверя: pet, en и ru, world и три строки skills. Сменить состав: level, hours, races, items и прибавить VERSION.
-- world: мир, в котором зверь стоит в окне. sky и sun: небо и солнце за спиной, цвет против цвета зверя. ground: земля.
-- skills: что умеет зверь. pic: имя наклейки из client/Stickers, act: сценка из ACTS в client/Stage, у каждого зверя свои, en и ru: короткая правдивая фраза.
-- trail: цвета следа за санями (от двух), он достаётся вместе с набором.
-- was: что выдавали раньше. Кто купил набор тогда, один раз получает при входе недостающее (server/Game/Store).
local Zones = require(script.Parent.Zones)

export type Skill = { pic: string, act: string, en: string, ru: string }
export type Pack = {
	key: string, pet: string, en: string, ru: string, level: number, world: number,
	sky: string, sun: string, ground: string,
	skills: { Skill }, trail: { string },
	hours: number, races: number, items: { [string]: number },
	was: { items: { [string]: number } },
}

local Packs = { VERSION = 2 } -- 1: состав до 28.12.2026
Packs.ITEMS = { "potion_speed", "potion_coins", "treat" } -- в каком порядке вещи лежат в окне
Packs.list = {
	{
		key = "DomePack", pet = "prism_ceratops", en = "Dome Ceratops", ru = "Трицератопс-купол", level = 20, world = 3,
		sky = "8FD0FF", sun = "FFF3C4", ground = "B7A0EC",
		skills = {
			{ pic = "s_shield", act = "dome", en = "Covers the sled from obstacles with a dome, once every 20 seconds", ru = "Закрывает сани куполом от преград раз в 20 секунд" },
			{ pic = "s_power", act = "reign", en = "25% stronger than your best pet", ru = "На 25% сильнее лучшего в команде" },
			{ pic = "podium", act = "bloom", en = "Comes at level 20", ru = "Сразу 20-й уровень" },
		},
		trail = { "FF4058", "FFD21F", "18C8C0", "8A4BFF" },
		hours = 2, races = 120, items = { potion_speed = 5, potion_coins = 5, treat = 40 },
		was = { items = { potion_speed = 5, potion_coins = 5, treat = 40 } },
	},
	{
		key = "PhoenixPack", pet = "shatter_bull", en = "Shatter Bull", ru = "Бык-осколок", level = 20, world = 6,
		sky = "E8502E", sun = "FFE08A", ground = "7A2233",
		skills = {
			{ pic = "s_shield", act = "ram", en = "Can smash an obstacle every 12 seconds", ru = "Раз в 12 секунд может снести преграду" },
			{ pic = "s_power", act = "stomp", en = "Always your strongest pet", ru = "Всегда сильнейший в команде" },
			{ pic = "podium", act = "mend", en = "Comes at level 20", ru = "Сразу 20-й уровень" },
		},
		trail = { "5CF0FF", "2A5BFF" },
		hours = 1, races = 60, items = { potion_speed = 3, potion_coins = 3, treat = 20 },
		was = { items = { treat = 20, potion_luck = 3 } },
	},
	{
		key = "StarterPack", pet = "hoop_cobra", en = "Hoop Cobra", ru = "Кобра-колесо", level = 10, world = 4,
		sky = "3E8CF0", sun = "FFF1C4", ground = "EBC36E",
		skills = {
			{ pic = "coin", act = "hoop", en = "Obstacles smashed on nitro give coins", ru = "Снесённое на рывке даёт монеты" },
			{ pic = "s_nitro", act = "dash", en = "Nitro lasts 1 second longer", ru = "Рывок на секунду дольше" },
			{ pic = "podium", act = "molt", en = "Comes at level 10", ru = "Сразу 10-й уровень" },
		},
		trail = { "FFC53A", "2FE0C8" },
		hours = 1, races = 15, items = { potion_speed = 3, potion_coins = 3 },
		was = { items = { potion_speed = 3, potion_coins = 3 } },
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
