--!strict
-- Тренировка по секундам, офлайн-прирост, покупки за монеты, перерождение, подарки, зелья.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Zones = require(Shared.Zones)
local Eggs = require(Shared.Eggs)
local PetData = require(Shared.PetData)
local Products = require(Shared.Products)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Push = require(script.Parent.Push)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
local Runs = require(script.Parent.Runs)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.DailyQuests)
local Drill = require(script.Parent.Drill)
local Watch = require(script.Parent.Watch)

local T = Net.T
local Progress = {}
local joined: { [Player]: number } = {} -- начало сегодняшней игры: сейчас минус всё, что сыграно за день
local POTION = { potion_speed = "speed", potion_coins = "coins", potion_luck = "luck" }

function Progress.addSpeed(data: P.Data, amount: number)
	data.Speed = math.min(Balance.MAX_STAT, data.Speed + amount)
end

-- Опыт зверям. true, если кто-то подрос.
function Progress.grow(player: Player, team: { P.PetRow }, xp: number): boolean
	local up = false
	for _, pet in team do
		local before = PetData.level(pet.x)
		pet.x += xp
		local now = PetData.level(pet.x)
		if now > before then
			up = true
			Push("Level"):Fire(player, { s = pet.s, m = pet.m, level = now })
		end
	end
	return up
end

function Progress.train(player: Player, dt: number)
	local data, profile = P.get(player)
	if not data then
		return
	end
	-- Кто едет в чужих санях, тренируется наравне с хозяином.
	local work = if Runs.isRiding(Runs.host[player] or player) then Balance.RUN_TRAIN elseif Drill.isPulling(player) then Balance.DRILL_TRAIN else Balance.PASSIVE
	local rate = P.rate(player, data) * work
	Progress.addSpeed(data, rate * dt)
	PlayerData.MarkDirty(profile)
	if joined[player] then
		data.Gifts.Sec = os.time() - joined[player]
		data.LastSeen = os.time() -- если сервер упадёт, прощальной записи не будет
	end
	-- Упряжка взрослеет за работой.
	if Progress.grow(player, P.team(player, data), dt * work) or Zones.ready(data.Speed) > data.World then
		P.changed(player)
	end
	player:SetAttribute("Speed", data.Speed)
	player:SetAttribute("Rate", rate)
end

-- Roblox ответил, какие пропуска куплены.
function Progress.known(player: Player): boolean
	for key in Products.passes do
		if player:GetAttribute("Pass_" .. key) == nil then
			return false
		end
	end
	return true
end

local function onLoaded(player: Player, profile: any)
	local data = profile.Data.Game :: P.Data
	P.starter(player, data)
	-- Посылки раз в день, сколько бы раз игрок ни входил. Полночь посреди игры их не обнуляет.
	local day = math.floor(os.time() / 86400)
	if data.Gifts.Day ~= day then
		data.Gifts = { Day = day, Sec = 0, Got = {} }
	end
	joined[player] = os.time() - data.Gifts.Sec
	player:SetAttribute("Joined", joined[player])
	Quests.refresh(data)
	local gone = if data.LastSeen > 0 then math.max(0, os.time() - data.LastSeen) else 0
	-- Зелье горит только в игре: пока игрока не было, оно ждало.
	for name, ends in data.Boosts do
		if ends > data.LastSeen then
			data.Boosts[name] = ends + gone
		end
	end
	local away = math.min(Balance.OFFLINE_CAP, gone)
	if away > 120 then
		-- Погода минуты, в которую вошёл, на восемь прошедших часов не действует.
		local gain = P.rate(player, data) / P.weather().train * away * Balance.OFFLINE_RATE
		Progress.addSpeed(data, gain)
		Progress.grow(player, P.team(player, data), away * Balance.OFFLINE_RATE)
		-- Ответ Roblox о купленных пропусках часто приходит позже сохранения: недостающее по ним доплачиваем, когда он пришёл.
		-- Множатся только пропуска: зелье, выпитое сразу после входа, на прошедшие часы не действует.
		local had: { [string]: boolean } = {}
		for _, key in { "SpeedX2", "Vip", "PackLeader" } do
			had[key] = Shop.OwnsPass(player, key)
		end
		local power = Balance.teamPower(P.team(player, data) :: any)
		task.delay(2, function()
			for _ = 1, 16 do
				if Progress.known(player) then
					break
				end
				task.wait(0.25)
			end
			if P.get(player) ~= data then
				return
			end
			local function came(key: string): boolean
				return not had[key] and Shop.OwnsPass(player, key)
			end
			local mult = (if came("SpeedX2") then 2 else 1) * (if came("Vip") then 1.2 else 1)
			if came("PackLeader") and power > 0 then
				mult *= math.max(1, Balance.teamPower(P.team(player, data) :: any) / power)
			end
			local more = gain * (mult - 1)
			Progress.addSpeed(data, more)
			P.changed(player)
			Push("Offline"):Fire(player, { seconds = away, speed = gain + more })
		end)
	end
	Pets.fillNests(player)
end

function Progress.Init()
	Push("Offline")
	Push("Level")
	PlayerData.Loaded:Connect(onLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		joined[player] = nil
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				Watch.safe(player, Progress.train, now - last)
			end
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
			P.did(player, "up")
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
			Quests.report(player, "up", 1)
			P.did(player, "up")
			return Net.ok()
		end,
	})
	-- Сани: монеты или клочки шерсти йети.
	Net.Handle("Sled.Buy", {
		rate = { burst = 4, perSecond = 2 },
		args = { T.key(Balance.sleds) },
		handler = function(player: Player, id: string)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local sled = Balance.sleds[id]
			if data.Sleds[id] then
				return Net.fail("AlreadyOwned")
			end
			if Zones.indexAt(data.Best) < sled.zone then
				return Net.fail("Locked")
			end
			if sled.cost then
				if not Currency.Spend(player, "Coins", sled.cost, "sled") then
					return Net.fail("NotEnough")
				end
			elseif not sled.tufts or not Inventory.RemoveStack(player, "tuft", sled.tufts) then
				return Net.fail("NotEnough")
			end
			data.Sleds[id] = true
			data.Sled = id
			P.did(player, "up")
			return Net.ok()
		end,
	})
	Net.Handle("Sled.Wear", {
		rate = { burst = 6, perSecond = 3 },
		args = { T.key(Balance.sleds) },
		handler = function(player: Player, id: string)
			local data = P.get(player)
			if not data or not data.Sleds[id] and not (Balance.sleds[id].pass and Shop.OwnsPass(player, Balance.sleds[id].pass :: string)) then
				return Net.fail("NotOwned")
			end
			data.Sled = id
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
			if not Balance.canRebirth(data.Speed, data.Best, data.Rebirths) then
				return Net.fail("NotEnough")
			end
			Runs.leave(player) -- брошенный заезд не должен закончиться уже после перерождения со старыми санями
			P.Away:Fire(player)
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
			if table.find(data.Gifts.Got, index) then
				return Net.fail("AlreadyClaimed")
			end
			if os.time() + 1 - since < gift.at then -- часы игрока могут спешить на долю секунды
				return Net.fail("TooEarly")
			end
			table.insert(data.Gifts.Got, index)
			if gift.kind == "coins" then
				local _, amount = Currency.Earn(player, "Coins", math.max(150, Balance.distanceCoins(data.Best) * gift.amount), "gift")
				P.changed(player)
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
