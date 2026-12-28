--!strict
-- «Путь каюра» и призы альбома: следит за целями и сразу выдаёт награду.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Steps = require(Shared.Journey)
local Balance = require(Shared.Balance)
local PetData = require(Shared.PetData)
local Eggs = require(Shared.Eggs)
local Zones = require(Shared.Zones)
local Push = require(script.Parent.Push)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local P = require(script.Parent.Profile)
local Stats = require(script.Parent.Stats)

local J = { fill = nil :: ((Player) -> ())? }

-- Цели «дойти до уровня»: значение берётся из данных. nil — цель считается по событиям.
local function reached(kind: string, data: P.Data): number?
	if kind == "far" then
		return data.Best
	elseif kind == "tread" then
		return data.Tread
	elseif kind == "sled" then
		return Balance.bestSled(data.Sleds).tier
	elseif kind == "rebirth" then
		return data.Rebirths
	elseif kind == "index" then
		return P.species(data)
	elseif kind == "level" then
		local top = 1
		for _, pet in data.Pets do
			top = math.max(top, PetData.level(pet.x))
		end
		return top
	elseif Steps.EVER[kind] then
		return math.max(data.Journey.Have, data.Did[kind] or 0)
	end
	return nil
end

local function check(player: Player, data: P.Data)
	Stats.look(player, data)
	local step = Steps.steps[data.Journey.Step]
	if step then
		local value = reached(step.kind, data)
		if value then
			data.Journey.Have = math.min(step.goal, value)
		end
		if data.Journey.Have >= step.goal then
			local index = data.Journey.Step
			data.Journey = { Step = index + 1, Have = 0 }
			local reward: any = { step = index }
			if step.item then
				reward.item, reward.count = Eggs.fit(step.item, Zones.indexAt(data.Best)), step.count
				Inventory.Add(player, reward.item, step.count :: number, { force = true })
				if J.fill then
					J.fill(player)
				end
			else
				local _, earned = Currency.Earn(player, "Coins", math.max(60, Balance.distanceCoins(data.Best)) * (step.runs :: number), "journey")
				reward.coins = earned
			end
			Push("Journey"):Fire(player, reward)
		end
	end
	local prize = Steps.album[data.Album + 1]
	if prize and P.species(data) >= prize.at then
		data.Album += 1
		if data.Album == #Steps.album then
			data.Sleds.sled_aurora = true
		end
		local item = Eggs.fit(prize.item, Zones.indexAt(data.Best))
		Inventory.Add(player, item, prize.count, { force = true })
		Push("Journey"):Fire(player, { album = prize.at, item = item, count = prize.count })
	end
end

function J.report(player: Player, kind: string, amount: number)
	local data = P.get(player)
	local step = data and Steps.steps[data.Journey.Step]
	if data and Steps.EVER[kind] then
		-- Сделанное до цели тоже засчитывается. Начатое до появления счёта не теряется.
		data.Did[kind] = math.max(data.Did[kind] or 0, if step and step.kind == kind then data.Journey.Have else 0) + amount
		P.changed(player)
	elseif data and step and step.kind == kind and not reached(kind, data) then
		data.Journey.Have = math.floor(if kind == "combo" then math.max(data.Journey.Have, amount) else data.Journey.Have + amount)
		P.changed(player)
	end
end

function J.Init()
	Push("Journey")
	P.check = check
end

return J
