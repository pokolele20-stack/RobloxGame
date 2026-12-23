--!strict
-- Что выдаёт каждый товар за Robux. ProcessReceipt живёт в LihFolk/Receipts.
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Receipts = require(LF.Receipts)
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Runs = require(script.Parent.Runs)
local Events = require(script.Parent.Events)
local Progress = require(script.Parent.Progress)
local Drill = require(script.Parent.Drill)
local Rules = require(Shared.Drill)

local Store = {}

function Store.Init()
	for key, product in Products.products do
		if product.mult then
			Receipts.SetCustomGrant(key, function(player: Player): boolean
				local data = P.get(player)
				if not data then
					return false
				end
				local ok = Currency.Earn(player, "Coins", math.max(400, Balance.distanceCoins(data.Best)) * product.mult, `product:{key}`)
				return ok
			end)
		end
	end
	Receipts.SetCustomGrant("StarterPack", function(player: Player): boolean
		local data = P.get(player)
		if not data then
			return false
		end
		Pets.give(player, data, "storm_wolf", "normal")
		Inventory.Add(player, "potion_speed", 3, { force = true })
		Inventory.Add(player, "potion_coins", 3, { force = true })
		P.equipBest(player, data)
		P.changed(player)
		return true
	end)
	Receipts.SetCustomGrant("PhoenixPack", function(player: Player): boolean
		local data = P.get(player)
		if not data then
			return false
		end
		Pets.give(player, data, "phoenix", "normal")
		Inventory.Add(player, "treat", 20, { force = true })
		Inventory.Add(player, "potion_luck", 3, { force = true })
		P.equipBest(player, data)
		P.changed(player)
		return true
	end)
	Receipts.SetCustomGrant("TrackReroll", function(player: Player): boolean
		return Runs.reroll(player.DisplayName)
	end)
	Receipts.SetCustomGrant("Lasso", Runs.grantLasso)
	Receipts.SetPromptCheck("Lasso", Runs.canLasso)
	Receipts.SetCustomGrant("Potions", function(player: Player): boolean
		return (Inventory.Add(player, "potion_speed", 3, { force = true })) and (Inventory.Add(player, "potion_coins", 3, { force = true }))
	end)
	Receipts.SetCustomGrant("TrainHour", function(player: Player): boolean
		local data = P.get(player)
		if not data then
			return false
		end
		Progress.addSpeed(data, P.rate(player, data) * 3600)
		P.changed(player)
		return true
	end)
	Receipts.SetCustomGrant("YetiEvent", function(player: Player): boolean
		return Events.wake(player.DisplayName)
	end)
	Receipts.SetCustomGrant("Revive", Runs.grantRevive)
	Receipts.SetPromptCheck("Revive", Runs.canRevive)
	for _, help in Rules.HELP do
		Receipts.SetCustomGrant(help.key, Drill.grantHelp(help.mult))
		Receipts.SetPromptCheck(help.key, Drill.canHelp)
	end
	Receipts.SetCustomGrant("SkipHatch", Pets.grantSkip)
	Receipts.SetPromptCheck("SkipHatch", Pets.canSkip)
end

return Store
