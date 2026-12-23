--!strict
-- Погода окна трассы. Номер окна раздаёт сервер, погода из него получается у всех одинаковая.
local Track = require(script.Parent.Track)

export type Weather = { id: string, weight: number, train: number, coins: number, luck: number, mutation: number, color: string, icon: string, en: string, ru: string, den: string, dru: string }

local W = {}
W.list = {
	{ id = "clear", weight = 34, train = 1, coins = 1, luck = 1, mutation = 1, color = "8FD3FF", en = "Clear", ru = "Ясно", den = "quiet day", dru = "спокойный день" },
	{ id = "blizzard", weight = 18, train = 2, coins = 1, luck = 1, mutation = 1, color = "BFE9FF", en = "Blizzard", ru = "Метель", den = "training pays double", dru = "тренировка вдвое быстрее" },
	{ id = "goldrain", weight = 16, train = 1, coins = 2, luck = 1, mutation = 1, color = "FFD93D", en = "Gold rain", ru = "Золотой дождь", den = "coins pay double", dru = "монет вдвое больше" },
	{ id = "fullmoon", weight = 16, train = 1, coins = 1, luck = 2, mutation = 1, color = "D9C2FF", en = "Full moon", ru = "Полнолуние", den = "rare eggs, twice as often", dru = "редкие яйца вдвое чаще" },
	{ id = "aurora", weight = 12, train = 1, coins = 1, luck = 1, mutation = 5, color = "7CFFB2", en = "Northern lights", ru = "Северное сияние", den = "five times the odd colours", dru = "необычные цвета впятеро чаще" },
	{ id = "parade", weight = 4, train = 2, coins = 2, luck = 2, mutation = 5, color = "FF8AF0", en = "Planets lined up", ru = "Парад планет", den = "all of it at once", dru = "всё сразу" },
} :: { Weather }

function W.of(window: number): Weather
	local a = Track.rng(window * 31 + 5)
	a()
	local at = a() * 100
	for _, row in W.list do
		at -= row.weight
		if at < 0 then
			return row
		end
	end
	return W.list[1]
end

return W
