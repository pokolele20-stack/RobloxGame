--!strict
-- Набор ежедневных заданий: одно лёгкое, одно среднее, одно трудное.
export type Quest = { id: string, kind: string, goal: number, best: boolean?, en: string, ru: string, reward: { item: string, count: number } }

local pool: { { Quest } } = {
	{
		{ id = "runs5", kind = "run", goal = 5, en = "Finish 5 races", ru = "Проедь 5 заездов", reward = { item = "potion_speed", count = 1 } },
		{ id = "coins200", kind = "pickup", goal = 200, en = "Collect 200 coins", ru = "Собери 200 монет", reward = { item = "potion_coins", count = 1 } },
		{ id = "wild2", kind = "wild", goal = 2, en = "Catch 2 wild pets", ru = "Поймай 2 диких зверей", reward = { item = "treat", count = 3 } },
		{ id = "near25", kind = "near", goal = 25, en = "Pass close to 25 rocks", ru = "Проедь впритирку 25 раз", reward = { item = "potion_speed", count = 1 } },
		{ id = "drill3", kind = "drill", goal = 3, en = "Train 3 pets", ru = "Потренируй 3 питомцев", reward = { item = "treat", count = 2 } },
	},
	{
		{ id = "dist20k", kind = "distance", goal = 20000, en = "Drive 20,000 m", ru = "Проедь 20 000 м", reward = { item = "egg_crystal", count = 1 } },
		{ id = "hatch6", kind = "hatch", goal = 6, en = "Open 6 eggs", ru = "Открой 6 яиц", reward = { item = "potion_luck", count = 1 } },
		{ id = "wild6", kind = "wild", goal = 6, en = "Catch 6 wild pets", ru = "Поймай 6 диких зверей", reward = { item = "egg_crystal", count = 2 } },
		{ id = "smash15", kind = "smash", goal = 15, en = "Break 15 rocks with Boost", ru = "Сломай рывком 15 препятствий", reward = { item = "egg_crystal", count = 1 } },
	},
	{
		{ id = "runs20", kind = "run", goal = 20, en = "Finish 20 races", ru = "Проедь 20 заездов", reward = { item = "egg_yeti", count = 1 } },
		{ id = "hatch15", kind = "hatch", goal = 15, en = "Open 15 eggs", ru = "Открой 15 яиц", reward = { item = "egg_yeti", count = 1 } },
		{ id = "fuse2", kind = "fuse", goal = 2, en = "Merge pets 2 times", ru = "Соедини питомцев 2 раза", reward = { item = "egg_yeti", count = 1 } },
	},
}

local byId: { [string]: Quest } = {}
for _, tier in pool do
	for _, quest in tier do
		byId[quest.id] = quest
	end
end

local M = { byId = byId }
function M.forDay(day: number): { Quest }
	return { pool[1][1 + day % #pool[1]], pool[2][1 + (day * 3 + 1) % #pool[2]], pool[3][1 + (day + math.floor(day / 3)) % #pool[3]] }
end
return M
