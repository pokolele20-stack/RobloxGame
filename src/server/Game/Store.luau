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
local Receipts = require(LF.Receipts)
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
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
	waits = { 2, 8, 50, 60, 120, 600 },
}
local denied: { [Player]: { [string]: boolean } } = {}
local checked: { [Player]: { [string]: number } } = {} -- когда начата проверка; куплено и подтверждено, значит больше не спрашиваем

-- Shop верит сигналу о покупке пропуска на слово. Переспрашиваем Roblox: пока ответа нет, пропуск действует,
-- три ответа «нет» его снимают, поздний «да» возвращает. Ошибка сети ответом не считается.
-- Третий вопрос через минуту: сразу после настоящей покупки Roblox иногда отвечает прежним «нет».
function Store.verify(player: Player, key: string)
	local mine, off = checked[player] or {}, denied[player] or {}
	checked[player], denied[player] = mine, off
	if mine[key] and (not off[key] or os.clock() - mine[key] < 15) then
		return
	end
	mine[key] = os.clock()
	local no = 0
	for _, pause in Store.waits do
		task.wait(pause)
		if checked[player] ~= mine then
			return -- вышел
		end
		local ok, yes = pcall(Store.owns, player, Products.passes[key].id)
		if ok and yes then
			if off[key] then
				off[key] = false
				player:SetAttribute(`Pass_{key}`, true)
				P.changed(player)
			end
			return
		end
		no += if ok then 1 else 0
		if ok and no == 3 then
			off[key] = true
			player:SetAttribute(`Pass_{key}`, false)
			P.changed(player)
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
