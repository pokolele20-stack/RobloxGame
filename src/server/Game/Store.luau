--!strict
-- Что выдаёт каждый товар за Robux. ProcessReceipt живёт в LihFolk/Receipts.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local Packs = require(Shared.Packs)
local PetData = require(Shared.PetData)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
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
local Scarce = require(script.Parent.Scarce)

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

-- Сколько Robux игрок потратил: счёт покупок лежит в сохранении с первого дня, поэтому прошлые покупки тоже здесь. Цены наши, без скидок Roblox по странам.
function Store.spent(player: Player, profile: any): number
	local sum = 0
	for key, product in Products.products do
		local late = if product.late then profile.Data.Purchases[product.late] or 0 else 0 -- купленное дороже стоит и под первым именем
		sum += ((profile.Data.Purchases[key] or 0) - late) * product.price
	end
	for key, pass in Products.passes do
		if Shop.OwnsPass(player, key) then
			sum += pass.price
		end
	end
	return sum
end

-- Наборы ----------------------------------------------------------------------
-- Опыт зверя из набора. Секунда сверху: ровно на границе уровень мог бы округлиться вниз.
local function grown(pack: Packs.Pack): number
	return PetData.levelXp(pack.level) + 1
end
-- Скорость и монеты набора. Считаются, когда зверь уже в упряжке: час с ним и обещан в окне.
local function earn(player: Player, data: P.Data, pack: Packs.Pack)
	Progress.addSpeed(data, P.rate(player, data) * 3600 * pack.hours)
	Currency.Earn(player, "Coins", math.max(400, Balance.distanceCoins(data.Best)) * pack.races, `product:{pack.key}`)
	data.Packs[pack.key] = Packs.VERSION -- след за санями тоже отсюда (P.publish)
	P.changed(player)
end
-- Кто купил набор до того, как он вырос, один раз получает недостающее. Отметка и вещи лежат в одном сохранении: второй раз не придёт.
-- Свой зверь из набора дорастает до обещанного уровня. Зверь в наборе сменился или прежнего отпустили: приходит нынешний.
function Store.top(player: Player, profile: any): boolean
	local data, some = profile.Data.Game :: P.Data, false
	for _, pack in Packs.list do
		if (profile.Data.Purchases[pack.key] or 0) == 0 or (data.Packs[pack.key] or 0) >= Packs.VERSION then
			continue
		end
		local mine: P.PetRow? = nil
		for _, pet in data.Pets do
			if pet.s == pack.pet and (not mine or pet.x > mine.x) then
				mine = pet
			end
		end
		if mine then
			mine.x = math.max(mine.x, grown(pack))
		else
			Pets.give(player, data, pack.pet, "normal", grown(pack))
		end
		for id, count in pack.items do
			local more = count - (pack.was.items[id] or 0)
			if more > 0 then
				Inventory.Add(player, id, more, { force = true })
			end
		end
		earn(player, data, pack)
		some = true
	end
	return some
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
		-- Чуть позже входа: пропуска уже проверены, значит час скорости посчитан с ними, а экран загрузки ушёл и сообщение видно.
		task.delay(6, function()
			if P.get(player) and Store.top(player, profile) then
				Push("Announce"):Fire(player, { kind = "pack" })
			end
		end)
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
	for _, pack in Packs.list do
		local function grant(player: Player): boolean
			local data = P.get(player)
			if not data then
				return false
			end
			Pets.give(player, data, pack.pet, "normal", grown(pack))
			for id, count in pack.items do
				Inventory.Add(player, id, count, { force = true })
			end
			P.equipBest(player, data)
			earn(player, data, pack)
			return true
		end
		Receipts.SetCustomGrant(pack.key, grant)
		-- Тот же набор по цене для опоздавших: в сохранении он числится и купленным набором, поэтому второй раз не продаётся.
		local late = (Products.products[pack.key] :: any).late
		if late then
			Receipts.SetCustomGrant(late, function(player: Player, profile: any): boolean
				local purchases = profile.Data.Purchases
				local ok = grant(player)
				if ok then
					purchases[pack.key] = (purchases[pack.key] or 0) + 1
				end
				return ok
			end)
			Receipts.SetPromptCheck(late, function(player: Player): (boolean, string?)
				return (Receipts.PurchaseCount(player, pack.key) or 0) == 0, "LimitReached"
			end)
		end
	end
	Scarce.Init()
	Net.Handle("Offer.Seen", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			data.Offered = P.today()
			P.changed(player)
			return Net.ok()
		end,
	})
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
