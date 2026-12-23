--!strict
-- Что улучшить прямо сейчас: один совет для карточки над кнопкой заезда.
-- Сначала бесплатное (место в команде, четыре одинаковых), потом самая дорогая покупка по карману, а если монет мало, ближайшая цель.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local L = require(script.Parent.L10n)

-- window: какое окно открыть. ask: какой запрос отправить сразу. cost: цена в монетах, can: хватает ли.
export type Tip = { pic: string, title: string, why: string, window: string, ask: { any }?, cost: number?, can: boolean, verb: string? }

local Advice = {}

function Advice.pick(data: any): Tip?
	local count, same = 0, {} :: { [string]: number }
	local spare: string? = nil
	for uid, pet in data.pets do
		count += 1
		if not table.find(data.team, uid) then
			spare = spare or `{pet.s}.{pet.m}`
		end
		local kind = `{pet.s}.{pet.m}`
		same[kind] = (same[kind] or 0) + 1
	end
	if spare and #data.team < data.slots and count > #data.team then
		return { pic = spare, title = L.t("tip_team"), why = L.t("tip_team_d"), window = "pets", ask = { "Team.Best" }, can = true, verb = L.t("equip") }
	end
	for kind, n in same do
		if n >= Balance.FUSE_COUNT and not string.find(kind, ".rainbow", 1, true) then
			local s = string.split(kind, ".")[1]
			return { pic = kind, title = L.t("g_fuse"), why = L.name(PetData.pets[s]), window = "pets", can = true, verb = L.t("fuse") }
		end
	end
	local list: { Tip } = {}
	local function add(pic: string, title: string, why: string, window: string, cost: number, ask: { any })
		table.insert(list, { pic = pic, title = title, why = why, window = window, cost = cost, can = data.coins >= cost, ask = ask })
	end
	local best, reached = Balance.bestSled(data.sleds), Zones.indexAt(data.best)
	for _, sled in Balance.sledList do
		if sled.tier == best.tier + 1 and sled.cost and sled.zone <= reached then
			add(sled.id, L.name(sled), L.t("tip_sled", (sled.speed - best.speed) * 100), "garage", sled.cost, { "Sled.Buy", sled.id })
		end
	end
	local mill = Balance.treadmills[data.tread + 1]
	if mill then
		add(`mill_{math.ceil(mill.id / 2)}`, L.t("treadmill", mill.id), L.t("tip_mill", L.num(mill.mult), L.num(Balance.treadmills[data.tread].mult)), "upgrades", mill.cost, { "Tread.Buy" })
	end
	for id, pic in { runners = data.sled, magnet = "Magnet", nitro = "potion_speed" } :: { [string]: string } do
		local level = data.up[id] or 0
		if level < Balance.upgrades[id].max then
			add(pic, L.t("up_" .. id), L.t("up_" .. id .. "_d"), "upgrades", Balance.upgradeCost(id, level), { "Up.Buy", id })
		end
	end
	table.sort(list, function(a: any, b: any)
		if a.can ~= b.can then
			return a.can
		end
		return if a.can then a.cost > b.cost else a.cost < b.cost
	end)
	return list[1]
end

return Advice
