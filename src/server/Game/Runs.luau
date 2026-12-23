--!strict
-- Заезд: сервер выдаёт зерно трассы и проверяет итог, который прислал клиент.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local Track = require(Shared.Track)
local Eggs = require(Shared.Eggs)
local PetData = require(Shared.PetData)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Push = require(script.Parent.Push)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Inventory = require(LF.Inventory)
local Currency = require(LF.Currency)
local Leaderboard = require(LF.Leaderboard)
local Shop = require(LF.Shop)
local PlayerData = require(LF.PlayerData)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.DailyQuests)

local T = Net.T
local Runs = {}

-- asked: игрок открыл покупку зова в этом заезде. called: когда позвали Бо; was: каким до этого был день бесплатного зова, у оплаченного его нет.
type Run = { seed: number, started: number, stats: Balance.RunStats, intro: boolean, event: number, freeUsed: boolean, revives: number, window: number, asked: boolean?, called: { at: number, was: number? }? }
local active: { [Player]: Run } = {}
local MAX_RUN = 900
local random = Random.new()
-- Зверь, который ушёл в последнем заезде: на него действует «Лассо».
local escaped: { [Player]: string } = {}
local shift = 0

-- Заезд, который хранитель давно бы закончил, тренировку в четыре раза быстрее уже не даёт.
-- 20 секунд запаса: выход хранителя, поимка и окно спасения. Ещё столько же на каждую сцену с Большим Бо.
function Runs.isRunning(player: Player): boolean
	local run = active[player]
	if not run then
		return false
	end
	local _, last = Balance.maxDistance(run.stats, MAX_RUN, run.revives)
	return os.clock() - run.started < last + 20 * (1 + run.revives)
end

local function allowRevive(player: Player, run: Run, was: number?)
	run.revives += 1
	run.called = { at = os.clock(), was = was }
	Push("Run.Revive"):Fire(player)
end
-- Зов оплачен, а спасать уже некого: он остаётся за игроком до следующей поимки.
local function keepCall(player: Player, data: P.Data)
	data.Calls += 1
	P.changed(player)
	Push("Run.Revive"):Fire(player, true)
end
-- Платный зов. Покупка доходит не сразу: игрок мог сдаться и даже уехать в новый заезд, где его ещё не поймали.
function Runs.grantRevive(player: Player): boolean
	local data = P.get(player)
	local run = active[player]
	if not data then
		return false
	end
	if run and run.asked then
		run.asked = false
		allowRevive(player, run)
	else
		keepCall(player, data)
	end
	return true
end
function Runs.canRevive(player: Player): (boolean, string?)
	local run = active[player]
	if not run or run.intro then
		return false, "Late"
	end
	run.asked = true
	return true, nil
end

function Runs.grantLasso(player: Player): boolean
	local data = P.get(player)
	local species = escaped[player]
	if not data or not species then
		return false
	end
	escaped[player] = nil
	local _, isNew = Pets.give(player, data, species, "normal")
	P.changed(player)
	Push("Hatched"):Fire(player, { s = species, m = "normal", new = isNew, wild = true })
	return true
end
function Runs.canLasso(player: Player): (boolean, string?)
	return escaped[player] ~= nil, "Late"
end

-- Номер окна трассы. shift сдвигает её раньше срока (покупка «Сменить трассу»).
local function turn()
	local window = math.floor(os.time() / Balance.WINDOW) * 10 + shift
	Workspace:SetAttribute("Window", window)
	Workspace:SetAttribute("WindowEnds", (math.floor(os.time() / Balance.WINDOW) + 1) * Balance.WINDOW)
	Workspace:SetAttribute("TrackSeed", window * 7 + 13)
end
function Runs.reroll(name: string): boolean
	shift = (shift + 1) % 10
	turn()
	Push("Announce"):FireAll({ kind = "track", name = name })
	return true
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
		event = if event > os.time() then event else 0, freeUsed = false, revives = 0, window = P.window(),
	}
	player:SetAttribute("Running", true)
	return Net.ok({ seed = active[player].seed, stats = stats, intro = intro, done = if data.Wild.Window == P.window() then data.Wild.Got else {} })
end

local function finish(player: Player, distance: number, coins: number, eggs: { number }, near: number, smash: number, picked: number, tamed: { number }, combo: number, lost: number): Net.Result
	local run = active[player]
	local data = P.get(player)
	if not run or not data then
		return Net.fail("NoRun")
	end
	active[player] = nil
	player:SetAttribute("Running", false)
	-- Сцена со спасением длится дольше: итог пришёл раньше, значит игрок сдался, пока ответ был в пути.
	if run.called and os.clock() - run.called.at < 3 then
		if run.called.was then
			data.FreeRevive = run.called.was
		else
			keepCall(player, data)
		end
	end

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

	distance = math.floor(math.min(distance, (Balance.maxDistance(run.stats, elapsed, run.revives))))
	local pickup = math.min(coins, Track.coinValueUpTo(run.seed, distance + 40) * Balance.COMBO_MAX) * (1 + run.stats.coins)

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
	-- Дикие звери: только этой трассы, только до пройденного места, каждый один раз за окно.
	if data.Wild.Window ~= run.window then
		data.Wild = { Window = run.window, Got = {} }
	end
	local wild = Track.wild(run.seed)
	local caught = {}
	for _, zone in tamed do
		if wild[zone].pet ~= "" and distance >= wild[zone].d and not table.find(data.Wild.Got, zone) then
			table.insert(data.Wild.Got, zone)
			local species = wild[zone].pet
			local mutation = Eggs.mutation(random:NextNumber(), P.luck(player, data) * P.weather().mutation)
			local _, isNew = Pets.give(player, data, species, mutation)
			table.insert(caught, { s = species, m = mutation, new = isNew })
			Quests.report(player, "wild", 1)
			if PetData.pets[species].rarity >= 4 then
				Push("Announce"):FireAll({ kind = "tame", name = player.DisplayName, s = species, m = mutation })
			end
		end
	end
	escaped[player] = if lost > 0 and wild[lost].pet ~= "" and distance >= wild[lost].d then wild[lost].pet else nil :: any
	-- Событие йети: проехал 800 во время события — яйцо йети, один раз за событие.
	if run.event > 0 and distance >= 800 and data.YetiEvent ~= run.event then
		data.YetiEvent = run.event
		Inventory.Add(player, "egg_yeti", 1)
		Inventory.Add(player, "tuft", 1, { force = true })
		table.insert(kept, "egg_yeti")
		Quests.report(player, "event", 1)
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
	Quests.report(player, "combo", math.min(combo, distance / 20))
	Pets.fillNests(player)
	return Net.ok({ coins = earned, eggs = kept, lost = #found - (#kept), distance = distance, best = best, wild = caught, lost_pet = escaped[player] })
end

function Runs.Init()
	Push("Run.Revive")
	turn()
	task.spawn(function()
		while true do
			task.wait(1)
			if os.time() >= (Workspace:GetAttribute("WindowEnds") :: number) then
				shift = 0
				turn()
				-- Погода меняет множители у всех сразу.
				for _, player in Players:GetPlayers() do
					P.changed(player)
				end
			end
		end
	end)
	Net.Handle("Run.Start", { rate = { burst = 3, perSecond = 0.5 }, args = {}, handler = start })
	Net.Handle("Run.Finish", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {
			T.number(0, 200000), T.number(0, 1e15), T.array(T.integer(1, 2e6), 200),
			T.integer(0, 5000), T.integer(0, 5000), T.integer(0, 20000),
			T.array(T.integer(1, #Zones.list), #Zones.list), T.integer(0, 5000), T.integer(0, #Zones.list),
		},
		handler = finish,
	})
	-- Бесплатный зов: раз в сутки, у VIP и пока он не продаётся раз за заезд. Затем оплаченные раньше и не пригодившиеся.
	Net.Handle("Run.FreeRevive", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			local run = active[player]
			if not data or not run or run.intro then
				return Net.fail("Late")
			end
			local day = math.floor(os.time() / 86400)
			local was = data.FreeRevive
			local always = Shop.OwnsPass(player, "Vip") or Products.products.Revive.id == 0
			if not run.freeUsed and (always or was ~= day) then
				run.freeUsed = true
				if not always then
					data.FreeRevive = day
				end
				allowRevive(player, run, was)
			elseif data.Calls > 0 then
				data.Calls -= 1
				allowRevive(player, run)
			else
				return Net.fail("Unavailable")
			end
			P.changed(player)
			return Net.ok()
		end,
	})
	-- Связь оборвалась посреди сцены: оплаченный зов не пропадает.
	PlayerData.Releasing:Connect(function(player: Player, profile: any)
		local run = active[player]
		if run and run.called and not run.called.was and os.clock() - run.called.at < 8 then
			profile.Data.Game.Calls += 1
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		task.defer(function() -- после записи данных: ей ещё нужен заезд
			active[player] = nil
			escaped[player] = nil
		end)
	end)
end

return Runs
