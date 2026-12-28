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

-- Монеты за races лучших заездов: столько же начислит Store.
function Goods.coins(data: any, races: number): number
	return math.floor(math.max(400, Balance.distanceCoins(data.best)) * races * data.coinMult)
end

-- «Скорость» в секунду с этим зверем в упряжке. Отбор тот же, что у Profile.equipBest: зверь из набора едет всегда.
function Goods.withPet(data: any, species: string, level: number): number
	local rows: { any } = { { s = species, m = "normal", x = PetData.levelXp(level) + 1, w = math.huge } }
	local crew = {}
	for _, uid in data.team do
		table.insert(crew, data.pets[uid])
	end
	for _, pet in data.pets do
		table.insert(rows, { s = pet.s, m = pet.m, x = pet.x, g = pet.g, w = PetData.power(pet.s, pet.m, pet.x, pet.g) * (if PetData.pets[pet.s].bond then 1e9 else 1) })
	end
	table.sort(rows, function(a: any, b: any): boolean
		return a.w > b.w
	end)
	local best = table.move(rows, 1, math.min(#rows, data.slots), 1, {}) :: any
	return math.max(data.rate, data.rate * Balance.teamPower(best) / Balance.teamPower(crew))
end

-- Скорость за час набора: зверь к этому времени уже в упряжке.
function Goods.hour(data: any, pack: Packs.Pack): number
	return Goods.withPet(data, pack.pet, pack.level) * 3600 * pack.hours
end

function Goods.bought(data: any, key: string): boolean
	local def = Products.products[key]
	return if def then def.limit ~= nil and (data.purchases[key] or 0) >= def.limit else Env.player:GetAttribute("Pass_" .. key) == true
end

-- Сколько стоят части набора, если брать их по одной. 0: отдельно не продаются.
function Goods.apart(pack: Packs.Pack): number
	local sum = if pack.hours > 0 then Products.products.TrainHour.price * pack.hours else 0
	for _, def in Products.products do
		if def.mult == pack.races then
			sum += def.price
		end
	end
	return sum + Products.products.Potions.price
end

-- Что лежит в наборе: { наклейка, число, подпись }.
function Goods.inside(data: any, pack: Packs.Pack): { { string } }
	local out = {
		{ "TrainHour", "+" .. L.num(Goods.hour(data, pack)), L.t("in_hour") },
		{ if pack.races >= 60 then "CoinsM" else "CoinsS", "+" .. L.num(Goods.coins(data, pack.races)), L.t("in_coins") },
	}
	for _, item in pack.items do
		table.insert(out, { item.id, "×" .. item.count, L.item(item.id) })
	end
	table.insert(out, { pack.trail.pic, "", L.name(pack.trail) })
	return out
end

-- Выгода одного товара: { было, стало } или одно большое число.
export type Gain = { now: string?, next: string, share: number?, short: string? } -- share: какую долю нового составляет нынешнее, для полосок. short: когда число стоит одно, без «было»
local function change(now: number, after: number, tail: string): Gain
	return { now = L.num(now) .. tail, next = L.num(after) .. tail, share = now / after }
end
function Goods.gain(data: any, key: string): Gain?
	local sec, races = L.t("per_sec"), Balance.distanceCoins(data.best) * data.coinMult
	if key == "SpeedX2" then
		return change(data.rate, data.rate * 2, sec)
	elseif key == "Vip" then
		return change(data.rate, data.rate * 1.2, sec)
	elseif key == "CoinsX2" then
		return change(races, races * 2, "")
	elseif key == "PackLeader" then
		return { now = tostring(data.slots), next = tostring(data.slots + 2), share = data.slots / (data.slots + 2), short = "+2" }
	elseif key == "Nests" then
		return { now = tostring(Balance.NEST_SLOTS), next = tostring(Balance.NEST_SLOTS_PASS), share = Balance.NEST_SLOTS / Balance.NEST_SLOTS_PASS, short = "+" .. Balance.NEST_SLOTS_PASS - Balance.NEST_SLOTS }
	elseif key == "Magnet" then
		local was = data.stats.magnet
		return { now = L.num(was), next = L.num(was + 14), share = was / (was + 14), short = "×" .. L.dec((was + 14) / was, 1) }
	elseif key == "Lucky" then
		return { next = "×1.5" }
	elseif key == "TrainHour" then
		return { next = "+" .. L.num(data.rate * 3600) }
	elseif key == "Potions" then
		return { next = "×6" }
	elseif Products.products[key] and Products.products[key].mult then
		return { next = "+" .. L.num(Goods.coins(data, Products.products[key].mult)) }
	end
	return nil
end

return Goods
