--!strict
-- Заезд: сервер выдаёт зерно трассы и проверяет итог, который прислал клиент.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Track = require(Shared.Track)
local Eggs = require(Shared.Eggs)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Inventory = require(LF.Inventory)
local Currency = require(LF.Currency)
local Leaderboard = require(LF.Leaderboard)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.DailyQuests)

local T = Net.T
local Runs = {}

type Run = { seed: number, started: number, stats: Balance.RunStats, intro: boolean, event: number, freeUsed: boolean, revives: number }
local active: { [Player]: Run } = {}
local SEED_SECONDS = 300
local MAX_RUN = 900

function Runs.isRunning(player: Player): boolean
	return active[player] ~= nil
end

local function allowRevive(player: Player): boolean
	local run = active[player]
	if not run or run.intro then
		return false
	end
	run.revives += 1
	Net.Push("Run.Revive"):Fire(player)
	return true
end
-- Платное спасение. Если заезд уже закончился, покупка всё равно засчитана: игрок получает зелье.
function Runs.grantRevive(player: Player): boolean
	if not allowRevive(player) then
		return (Inventory.Add(player, "potion_speed", 1, { force = true }))
	end
	return true
end
function Runs.canRevive(player: Player): (boolean, string?)
	return active[player] ~= nil, "Late"
end

local function start(player: Player): Net.Result
	local data = P.get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local intro = not data.Intro
	local stats = P.runStats(player, data)
	local event = (Workspace:GetAttribute("YetiEvent") :: number?) or 0
	active[player] = {
		seed = if intro then 1 else Workspace:GetAttribute("TrackSeed") :: number,
		started = os.clock(), stats = stats, intro = intro,
		event = if event > os.time() then event else 0, freeUsed = false, revives = 0,
	}
	player:SetAttribute("Running", true)
	return Net.ok({ seed = active[player].seed, stats = stats, intro = intro })
end

local function finish(player: Player, distance: number, coins: number, eggs: { number }, near: number, smash: number, picked: number): Net.Result
	local run = active[player]
	local data = P.get(player)
	if not run or not data then
		return Net.fail("NoRun")
	end
	active[player] = nil
	player:SetAttribute("Running", false)

	local elapsed = math.min(MAX_RUN, os.clock() - run.started)
	if run.intro then
		-- Первая погоня: награда постоянная, результат не проверяется.
		data.Intro = true
		data.Runs += 1
		Currency.Add(player, "Coins", 100, "intro")
		Inventory.Add(player, "egg_snow", 1)
		Pets.fillNests(player)
		return Net.ok({ intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false })
	end

	distance = math.floor(math.min(distance, Balance.maxDistance(run.stats, elapsed)))
	local pickup = math.min(coins, Track.coinValueUpTo(run.seed, distance + 40))

	-- Яйца: только те, что есть на этой трассе до пройденного расстояния, по одному разу.
	local found: { number }, seen: { [number]: boolean } = {}, {}
	for _, id in eggs do
		local index = math.floor(id / 1000)
		if not seen[id] and index * Track.CHUNK <= distance then
			seen[id] = true
			for _, item in Track.chunk(run.seed, index) do
				if item.id == id and item.kind == "egg" and item.d <= distance + 10 then
					table.insert(found, item.zone)
				end
			end
		end
	end
	table.sort(found, function(a: number, b: number)
		return a > b
	end)
	local kept = {}
	for i = 1, math.min(#found, run.stats.basket) do
		local egg = Eggs.forZone(found[i])
		if Inventory.Add(player, egg, 1) then
			table.insert(kept, egg)
		end
	end
	-- Событие йети: проехал 800 во время события — яйцо йети, один раз за событие.
	if run.event > 0 and distance >= 800 and data.YetiEvent ~= run.event then
		data.YetiEvent = run.event
		Inventory.Add(player, "egg_yeti", 1)
		table.insert(kept, "egg_yeti")
	end

	local _, earned = Currency.Earn(player, "Coins", math.max(1, Balance.distanceCoins(distance) + pickup), "run")
	local best = distance > data.Best
	data.Best = math.max(data.Best, distance)
	data.Runs += 1
	Leaderboard.Add(player, "Week", distance)
	Quests.report(player, "run", 1)
	Quests.report(player, "distance", distance)
	Quests.report(player, "pickup", math.min(picked, distance / 9))
	Quests.report(player, "near", math.min(near, distance / 20))
	Quests.report(player, "smash", math.min(smash, distance / 40))
	Pets.fillNests(player)
	return Net.ok({ coins = earned, eggs = kept, lost = #found - (#kept), distance = distance, best = best })
end

function Runs.Init()
	Net.Push("Run.Revive")
	local function reseed()
		Workspace:SetAttribute("TrackSeed", math.floor(os.time() / SEED_SECONDS) * 7 + 13)
	end
	reseed()
	task.spawn(function()
		while true do
			task.wait(20)
			reseed()
		end
	end)
	Net.Handle("Run.Start", { rate = { burst = 3, perSecond = 0.5 }, args = {}, handler = start })
	Net.Handle("Run.Finish", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {
			T.number(0, 200000), T.number(0, 1e15), T.array(T.integer(1, 2e6), 200),
			T.integer(0, 5000), T.integer(0, 5000), T.integer(0, 20000),
		},
		handler = finish,
	})
	-- Бесплатное спасение: раз в сутки, у VIP раз за заезд.
	Net.Handle("Run.FreeRevive", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			local run = active[player]
			if not data or not run or run.freeUsed then
				return Net.fail("Unavailable")
			end
			local day = math.floor(os.time() / 86400)
			if not Shop.OwnsPass(player, "Vip") then
				if data.FreeRevive == day then
					return Net.fail("Unavailable")
				end
				data.FreeRevive = day
			end
			run.freeUsed = true
			allowRevive(player)
			P.changed(player)
			return Net.ok()
		end,
	})
	Players.PlayerRemoving:Connect(function(player: Player)
		active[player] = nil
	end)
end

return Runs
