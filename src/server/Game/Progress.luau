--!strict
-- Тренировка по секундам, офлайн-прирост, покупки за монеты, перерождение, подарки, зелья.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Zones = require(Shared.Zones)
local Eggs = require(Shared.Eggs)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local P = require(script.Parent.Profile)
local Runs = require(script.Parent.Runs)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.DailyQuests)

local T = Net.T
local Progress = {}
local joined: { [Player]: number } = {}
local gifts: { [Player]: { [number]: boolean } } = {}
local POTION = { potion_speed = "speed", potion_coins = "coins", potion_luck = "luck" }

function Progress.addSpeed(data: P.Data, amount: number)
	data.Speed = math.min(Balance.MAX_STAT, data.Speed + amount)
end

local function tick(dt: number)
	for _, player in Players:GetPlayers() do
		local data, profile = P.get(player)
		if data then
			local rate = P.rate(player, data) * (if Runs.isRunning(player) then Balance.RUN_TRAIN else Balance.PASSIVE)
			Progress.addSpeed(data, rate * dt)
			PlayerData.MarkDirty(profile)
			player:SetAttribute("Speed", data.Speed)
			player:SetAttribute("Rate", rate)
		end
	end
end

local function onLoaded(player: Player, profile: any)
	local data = profile.Data.Game :: P.Data
	joined[player] = os.time()
	gifts[player] = {}
	player:SetAttribute("Joined", os.time())
	Quests.refresh(data)
	local away = if data.LastSeen > 0 then math.min(Balance.OFFLINE_CAP, os.time() - data.LastSeen) else 0
	if away > 120 then
		local gain = P.rate(player, data) * away * Balance.OFFLINE_RATE
		Progress.addSpeed(data, gain)
		task.delay(2, function()
			Net.Push("Offline"):Fire(player, { seconds = away, speed = gain })
		end)
	end
	Pets.fillNests(player)
end

function Progress.Init()
	Net.Push("Offline")
	PlayerData.Loaded:Connect(onLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		joined[player] = nil
		gifts[player] = nil
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			tick(now - last)
			last = now
		end
	end)

	Net.Handle("Tread.Buy", {
		rate = { burst = 4, perSecond = 2 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local nextTier = Balance.treadmills[data.Tread + 1]
			if not nextTier then
				return Net.fail("Max")
			end
			if not Currency.Spend(player, "Coins", nextTier.cost, "treadmill") then
				return Net.fail("NotEnough")
			end
			data.Tread += 1
			P.changed(player)
			return Net.ok()
		end,
	})
	Net.Handle("Up.Buy", {
		rate = { burst = 8, perSecond = 4 },
		args = { T.key(Balance.upgrades) },
		handler = function(player: Player, id: string)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local level = data.Up[id] or 0
			if level >= Balance.upgrades[id].max then
				return Net.fail("Max")
			end
			if not Currency.Spend(player, "Coins", Balance.upgradeCost(id, level), "upgrade") then
				return Net.fail("NotEnough")
			end
			data.Up[id] = level + 1
			P.changed(player)
			return Net.ok()
		end,
	})
	Net.Handle("Rebirth", {
		rate = { burst = 2, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			if Runs.isRunning(player) then
				return Net.fail("Busy")
			end
			if data.Speed < Balance.rebirthNeed(data.Rebirths) then
				return Net.fail("NotEnough")
			end
			data.Rebirths += 1
			data.Speed = 0
			Currency.Set(player, "Coins", 0, "rebirth")
			P.changed(player)
			return Net.ok({ rebirths = data.Rebirths })
		end,
	})
	Net.Handle("Potion.Use", {
		rate = { burst = 5, perSecond = 2 },
		args = { T.key(POTION) },
		handler = function(player: Player, id: string)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			if not Inventory.RemoveStack(player, id, 1) then
				return Net.fail("NotEnough")
			end
			local key = POTION[id]
			data.Boosts[key] = math.max(os.time(), data.Boosts[key] or 0) + Balance.POTION_SECONDS
			P.changed(player)
			return Net.ok()
		end,
	})
	-- Подарки за время в игре.
	Net.Handle("Gift.Claim", {
		rate = { burst = 4, perSecond = 2 },
		args = { T.integer(1, #Balance.gifts) },
		handler = function(player: Player, index: number)
			local data = P.get(player)
			local since = joined[player]
			if not data or not since then
				return Net.fail("NotReady")
			end
			local gift = Balance.gifts[index]
			if gifts[player][index] then
				return Net.fail("AlreadyClaimed")
			end
			if os.time() - since < gift.at then
				return Net.fail("TooEarly")
			end
			gifts[player][index] = true
			if gift.kind == "coins" then
				local _, amount = Currency.Earn(player, "Coins", math.max(150, Balance.distanceCoins(data.Best) * gift.amount), "gift")
				return Net.ok({ coins = amount })
			end
			local id = if gift.kind == "egg" then Eggs.forZone(Zones.indexAt(data.Best)) else gift.kind
			Inventory.Add(player, id, gift.amount, { force = true })
			Pets.fillNests(player)
			return Net.ok({ item = id, count = gift.amount })
		end,
	})
end

return Progress
