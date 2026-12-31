--!strict
-- Что даёт товар именно этому игроку, числами. Считается теми же формулами, что у сервера (Balance, Profile, Store).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Products = require(Shared:WaitForChild("Products"))
local Packs = require(Shared:WaitForChild("Packs"))
local Env = require(script.Parent.Env)
local L = require(script.Parent.L10n)

local Goods = {}

-- По кому в упряжке меряется сила неразлучных зверей (Balance.pull).
function Goods.edge(data: any): (number, number)
	local crew = {}
	for _, uid in data.team do
		table.insert(crew, data.pets[uid])
	end
	return Balance.edge(crew)
end

-- Монеты за races лучших заездов: столько же начислит Store.
function Goods.coins(data: any, races: number): number
	return math.floor(math.max(400, Balance.distanceCoins(data.best)) * races * data.coinMult)
end

-- «Скорость» в секунду с этим зверем в упряжке. Отбор тот же, что у Profile.equipBest: зверь из набора едет всегда.
function Goods.withPet(data: any, species: string, level: number): number
	local rows: { any } = { { s = species, m = "normal", x = PetData.levelXp(level) + 1 } }
	local crew = {}
	for _, uid in data.team do
		table.insert(crew, data.pets[uid])
	end
	for _, pet in data.pets do
		table.insert(rows, pet)
	end
	local best = {}
	for i, at in Balance.best(rows, data.slots) do
		best[i] = rows[at]
	end
	return math.max(data.rate, data.rate * Balance.teamPower(best) / Balance.teamPower(crew))
end

-- Что даст новый зверь игроку, о котором рассказал сервер (Admin «look»): сила, его «Скорость» в секунду, «Скорость» упряжки после выдачи.
function Goods.gift(who: any, pet: any): (number, number, number)
	local crew: { any } = {}
	for i, uid in who.team do
		crew[i] = who.pets[uid] or { s = "frost_jerboa", m = "normal", gone = true }
	end
	local lines: number? = nil
	if who.index[`{pet.s}:{pet.m}`] == nil then
		local n = 0
		for _ in who.index do
			n += 1
		end
		lines = n
	end
	return Balance.gift(crew, who.slots, who.rate, pet, lines)
end

-- Скорость за час набора: зверь к этому времени уже в упряжке.
function Goods.hour(data: any, pack: Packs.Pack): number
	return Goods.withPet(data, pack.pet, pack.level) * 3600 * pack.hours
end

function Goods.bought(data: any, key: string): boolean
	local def = Products.products[key]
	return if def then def.limit ~= nil and (data.purchases[key] or 0) >= def.limit else Env.player:GetAttribute("Pass_" .. key) == true
end

-- Что лежит в наборе: наклейка, число, имя, знак у числа.
export type Thing = { pic: string, count: string, name: string, mark: string? }
function Goods.inside(data: any, pack: Packs.Pack): { Thing }
	local out: { Thing } = {
		{ pic = "TrainHour", count = "+" .. L.num(Goods.hour(data, pack)), name = if pack.hours == 1 then L.t("in_hour") else L.t("in_hours", pack.hours), mark = "s_power" },
		{ pic = if pack.races >= 60 then "CoinsM" else "CoinsS", count = "+" .. L.num(Goods.coins(data, pack.races)), name = L.t("in_coins"), mark = "coin" },
	}
	for _, id in Packs.ITEMS do
		if pack.items[id] then
			table.insert(out, { pic = id, count = "×" .. pack.items[id], name = L.item(id) })
		end
	end
	return out
end

-- Во сколько раз быстрее станет команда и сами числа.
export type Boost = { times: number, now: number, next: number }
function Goods.boost(data: any, pack: Packs.Pack): Boost
	local after = Goods.withPet(data, pack.pet, pack.level)
	return { times = after / data.rate, now = data.rate, next = after }
end

-- Выгода одного товара для этого игрока: одно большое число и строка под ним. Нечего посчитать: nil, на карточке словами.
export type Gain = { big: string, sub: string }
function Goods.gain(data: any, key: string): Gain?
	local sec, races = L.t("per_sec"), Balance.distanceCoins(data.best) * data.coinMult
	local now = L.t("pack_now") .. " " .. L.num(data.rate) .. sec
	local def = Products.products[key]
	if key == "SpeedX2" then
		return { big = L.num(data.rate * 2) .. sec, sub = now }
	elseif key == "CoinsX2" then
		return { big = L.num(races * 2), sub = L.t("u_race") }
	elseif key == "PackLeader" then
		return { big = tostring(data.slots + 2), sub = L.t("u_pets") }
	elseif key == "Nests" then
		return { big = tostring(Balance.NEST_SLOTS_PASS), sub = L.t("u_nests") }
	elseif key == "Magnet" then
		return { big = "×" .. L.dec((data.stats.magnet + 14) / data.stats.magnet, 1), sub = L.t("u_magnet") }
	elseif key == "Lucky" then
		return { big = "+50%", sub = L.t("u_luck") }
	elseif key == "TrainHour" then
		return { big = "+" .. L.num(data.rate * 3600), sub = L.t("u_speed") }
	elseif def and def.mult then
		return { big = "+" .. L.num(Goods.coins(data, def.mult)), sub = L.t("u_coins") }
	end
	return nil
end

return Goods
