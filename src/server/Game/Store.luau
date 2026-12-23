--!strict
-- Что выдаёт каждый товар за Robux. ProcessReceipt живёт в LihFolk/Receipts.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Receipts = require(LF.Receipts)
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
local Push = require(script.Parent.Push)
local Pets = require(script.Parent.Pets)
local Runs = require(script.Parent.Runs)
local Events = require(script.Parent.Events)
local Progress = require(script.Parent.Progress)
local Drill = require(script.Parent.Drill)
local Rules = require(Shared.Drill)
local Watch = require(script.Parent.Watch)

local Store = {
	-- Проверки подставляют свои ответ и паузы.
	owns = function(player: Player, pass: number): boolean
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass)
	end,
	waits = { 0, 1, 2, 5, 10, 30, 60, 120, 600 },
}
local denied: { [Player]: { [string]: boolean } } = {}
local checked: { [Player]: { [string]: number } } = {} -- когда начата последняя проверка
local SURE = 7 -- столько ответов «нет» (почти две минуты) уже не задержка Roblox

-- Shop верит сигналу о покупке пропуска на слово, а сигнал умеет послать и сам игрок. Поэтому пропуск действует с первого «да» от Roblox:
-- после настоящей покупки оно приходит сразу. Ошибка сети ответом не считается.
-- Заявка лежит в сохранении: кто объявил покупку и вышел, того переспросят при входе (again), а тогда Roblox уже не отстаёт.
function Store.verify(player: Player, key: string, again: boolean?)
	local mine, off = checked[player] or {}, denied[player] or {}
	checked[player], denied[player] = mine, off
	if mine[key] and (not off[key] or os.clock() - mine[key] < 15) then
		return
	end
	local mark = os.clock()
	mine[key], off[key] = mark, true
	local _, profile = P.get(player)
	local claims = if profile then profile.Data.Watch.Claimed else {}
	claims[key] = true
	local no = 0
	for i, pause in Store.waits do
		task.wait(pause)
		if checked[player] ~= mine or mine[key] ~= mark then
			return -- вышел или спросил заново
		end
		player:SetAttribute(`Pass_{key}`, false) -- Shop уже успел поставить true
		local ok, yes = pcall(Store.owns, player, Products.passes[key].id)
		if checked[player] ~= mine or mine[key] ~= mark then
			return
		end
		if ok and yes then
			off[key], claims[key] = false, nil
			player:SetAttribute(`Pass_{key}`, true)
			P.changed(player)
			return
		end
		if i == 1 and not again then
			Push("Announce"):Fire(player, { kind = "pass" })
		end
		no += if ok then 1 else 0
		if ok and no == (if again then 1 else SURE) then
			claims[key] = nil
			Watch.report(player, "pass", key)
		end
	end
	mine[key] = nil :: any
end

function Store.Init()
	local owns = Shop.OwnsPass
	Shop.OwnsPass = function(player: Player, key: string): boolean
		return owns(player, key) and not (denied[player] ~= nil and denied[player][key])
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		for key, pass in Products.passes do
			if bought and pass.id == id then
				Store.verify(player, key)
			end
		end
	end)
	PlayerData.Loaded:Connect(function(player: Player, profile: any)
		for key in table.clone(profile.Data.Watch.Claimed) do
			if Products.passes[key] then
				task.spawn(Store.verify, player, key, true)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		denied[player], checked[player] = nil, nil
	end)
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
	-- Ловить или открывать уже нечего (вышел между оплатой и чеком): оплаченное заменяется, иначе чек висел бы вечно.
	Receipts.SetCustomGrant("Lasso", function(player: Player): boolean
		return Runs.grantLasso(player) or (Inventory.Add(player, "treat", 10, { force = true }))
	end)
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
	Receipts.SetCustomGrant("SkipHatch", function(player: Player): boolean
		return Pets.grantSkip(player) or (Inventory.Add(player, "potion_speed", 1, { force = true }))
	end)
	Receipts.SetPromptCheck("SkipHatch", Pets.canSkip)
end

return Store
