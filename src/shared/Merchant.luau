--!strict
-- Торговец: пять товаров на окно трассы. Состав одинаков у всех, цена считается от рекорда игрока.
local Track = require(script.Parent.Track)
local Balance = require(script.Parent.Balance)
local Eggs = require(script.Parent.Eggs)
local Zones = require(script.Parent.Zones)

export type Good = { kind: string, stock: number, runs: number }
local M = {}
M.RARE = { egg_yeti = 0.12, egg_next = 0.28 } -- шансы пятого товара, в остальных случаях лакомства

function M.goods(window: number): { Good }
	local rand = Track.rng(window * 53 + 29)
	rand()
	local potion = ({ "potion_speed", "potion_coins", "potion_luck" })[1 + math.floor(rand() * 3)]
	local rare = rand()
	return {
		{ kind = "egg_best", stock = 1, runs = 4 },
		{ kind = "egg_prev", stock = 1, runs = 1.5 },
		{ kind = "treat", stock = 3, runs = 0.6 },
		{ kind = potion, stock = 1, runs = if potion == "potion_luck" then 3 else 1.5 },
		if rare < M.RARE.egg_yeti then { kind = "egg_yeti", stock = 1, runs = 15 } elseif rare < M.RARE.egg_yeti + M.RARE.egg_next then { kind = "egg_next", stock = 1, runs = 8 } else { kind = "treat", stock = 6, runs = 0.9 },
	}
end

local function price(best: number, runs: number, rebirths: number): number
	return math.max(25, math.floor(Balance.distanceCoins(math.max(300, best)) * runs * Balance.rebirthMult(rebirths)))
end

-- Что именно продаётся игроку с рекордом best и почём. Перерождения множат доход, значит и цену: иначе яйца дешевеют.
function M.offer(good: Good, best: number, rebirths: number): (string, number)
	local zone = Zones.indexAt(best)
	local id = good.kind
	if id == "egg_yeti" and zone < Eggs.YETI then
		return Eggs.fit(id, zone), price(best, 8, rebirths)
	elseif id == "egg_best" then
		id = Eggs.forZone(zone)
	elseif id == "egg_prev" then
		id = Eggs.forZone(math.max(1, zone - 1))
	elseif id == "egg_next" then
		id = Eggs.forZone(math.min(#Zones.list, zone + 1))
	end
	return id, price(best, good.runs, rebirths)
end

-- Товар со случайным исходом. Монеты продаются за Robux, поэтому шансы видны до покупки, а где такое запрещено, его нет.
function M.random(id: string): boolean
	return Eggs.eggs[id] ~= nil or id == "potion_luck"
end

return M
