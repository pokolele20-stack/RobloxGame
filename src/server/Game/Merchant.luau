--!strict
-- Торговец: продаёт товары текущего окна за монеты. Остаток у каждого игрока свой.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Goods = require(ReplicatedStorage:WaitForChild("Shared").Merchant)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local Policy = require(LF.Policy)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.DailyQuests)

local M = {}

function M.Init()
	Net.Handle("Trade.Buy", {
		rate = { burst = 6, perSecond = 3 },
		args = { Net.T.integer(1, 5) },
		handler = function(player: Player, slot: number)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local window = P.window()
			-- Меньший номер бывает на сервере, где трассу не меняли: это те же пять минут, запас уже начат.
			if data.Trade.Window < window then
				data.Trade = { Window = window, Sold = { 0, 0, 0, 0, 0 } }
			end
			local good = Goods.goods(window)[slot]
			if data.Trade.Sold[slot] >= good.stock then
				return Net.fail("SoldOut")
			end
			local id, cost = Goods.offer(good, data.Best, data.Rebirths)
			if Goods.random(id) and not Policy.CanBuyPaidRandom(player) then
				return Net.fail("Restricted")
			end
			if not Currency.Spend(player, "Coins", cost, "merchant") then
				return Net.fail("NotEnough")
			end
			data.Trade.Sold[slot] += 1
			Inventory.Add(player, id, 1, { force = true })
			Quests.report(player, "trade", 1)
			Pets.fillNests(player)
			return Net.ok({ item = id, count = 1 })
		end,
	})
end

return M
