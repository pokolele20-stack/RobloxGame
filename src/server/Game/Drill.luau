--!strict
-- Тренировка вдвоём на сервере. Клиент раз в секунду присылает, сколько раз потянул и какую табличку поймал,
-- сервер сам считает опыт и не верит ни лишним рывкам, ни табличкам, которых ещё не было.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Drill)
local PetData = require(Shared.PetData)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Push = require(script.Parent.Push)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Inventory = require(LF.Inventory)
local P = require(script.Parent.Profile)
local Runs = require(script.Parent.Runs)
local Quests = require(script.Parent.DailyQuests)

local T = Net.T
local Drill = {}

type Work = { uid: string, boards: { Rules.Board }, started: number, runs: number, pulls: number, seen: number, streak: number, meters: number } -- runs: сколько заездов было к началу
local active: { [Player]: Work } = {}
local last: { [Player]: string } = {} -- кого тренировали: ему и достанется помощь, оплата которой пришла после конца
local random = Random.new()
local ENOUGH = 20 -- метров, чтобы тренировка пошла в дела: один рывок и «стоп» это ещё не тренировка
local GRACE = 120 -- окно покупки останавливает время у клиента: столько ждём сверх срока

-- true, если зверь подрос.
local function feed(player: Player, pet: P.PetRow, pulls: number): boolean
	local before = PetData.level(pet.x)
	pet.x += pulls * Rules.xp(before)
	if PetData.level(pet.x) > before then
		P.changed(player)
		return true
	end
	local _, profile = P.get(player)
	PlayerData.MarkDirty(profile)
	return false
end

local function finish(player: Player): any
	local work, data = active[player], P.get(player)
	active[player] = nil
	local pet = work and data and data.Pets[work.uid]
	if not work or not data or not pet then
		return nil
	end
	local meters = math.floor(work.meters)
	local before = pet.b or 0
	local flag = before < Rules.FLAG and meters >= Rules.FLAG
	if meters > before then
		pet.b = meters
	end
	if flag then
		Inventory.Add(player, "treat", 1, { force = true })
	end
	if meters >= ENOUGH then
		Quests.report(player, "drill", 1)
	end
	P.changed(player)
	return { meters = meters, best = before, flag = flag, x = pet.x }
end

-- Помощь за Robux. Зверь растёт, даже если тренировка успела закончиться; растить некого — лакомства.
local function grant(player: Player, mult: number): boolean
	local data = P.get(player)
	if not data then
		return false
	end
	local work = active[player]
	local uid = if work then work.uid else last[player]
	local pet = uid and data.Pets[uid]
	if not pet or Rules.grown(pet) then
		pet = nil
		for _, other in P.team(player, data) do
			if not Rules.grown(other) then
				pet = other
				break
			end
		end
	end
	if not pet then
		return (Inventory.Add(player, "treat", 2, { force = true }))
	end
	feed(player, pet, mult)
	P.changed(player)
	Push("Drill.Help"):Fire(player, { mult = mult, x = pet.x })
	return true
end
function Drill.grantHelp(mult: number): any
	return function(player: Player): boolean
		return grant(player, mult)
	end
end
function Drill.canHelp(player: Player): (boolean, string?)
	return active[player] ~= nil, "Late"
end

-- Идёт ли тяга прямо сейчас: в это время «Скорость» копится как в заезде.
function Drill.isPulling(player: Player): boolean
	local work = active[player]
	return work ~= nil and os.clock() - work.started < Rules.TIME and not Runs.isRunning(player)
end

function Drill.Init()
	Push("Drill.Help")
	Players.PlayerRemoving:Connect(function(player: Player)
		active[player] = nil
		last[player] = nil
	end)
	Net.Handle("Drill.Start", {
		rate = { burst = 4, perSecond = 1 },
		args = { T.guid },
		handler = function(player: Player, uid: string)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local pet = data.Pets[uid]
			if not pet then
				return Net.fail("NotOwned")
			end
			if Runs.isRunning(player) then
				return Net.fail("Busy")
			end
			if Rules.grown(pet) then
				return Net.fail("Max")
			end
			if not Rules.rested(pet, P.window()) then
				return Net.fail("Tired")
			end
			finish(player) -- прошлая оборвалась на полпути: её метры не пропадают
			pet.t = P.window()
			local seed = random:NextInteger(1, 1e6)
			active[player] = { uid = uid, boards = Rules.boards(seed), started = os.clock(), runs = data.Runs, pulls = 0, seen = 0, streak = 0, meters = 0 }
			last[player] = uid
			P.changed(player)
			return Net.ok({ uid = uid, seed = seed, s = pet.s, m = pet.m, x = pet.x, best = pet.b or 0 })
		end,
	})
	-- pulls: простых рывков с прошлого раза, board: номер пойманной таблички или 0.
	Net.Handle("Drill.Pull", {
		rate = { burst = 12, perSecond = 5 },
		args = { T.integer(0, 60), T.integer(0, 60) },
		handler = function(player: Player, pulls: number, board: number)
			local work, data = active[player], P.get(player)
			local pet = work and data and data.Pets[work.uid]
			if not work or not data or not pet then
				return Net.fail("Late")
			end
			local passed = os.clock() - work.started
			-- Уехал в заезд или уже съездил: тянуть и ехать сразу нельзя, и рывки, придержанные до финиша, не считаются.
			if passed > Rules.TIME + GRACE or Runs.isRunning(player) or data.Runs ~= work.runs then
				finish(player)
				return Net.fail("Late")
			end
			local most = Rules.RATE * math.min(Rules.TIME, passed + 1)
			local count = math.clamp(math.floor(most) - work.pulls, 0, pulls)
			work.pulls += count
			local row = work.boards[board]
			if row and board > work.seen and passed > row.at - 0.7 then
				if board > work.seen + 1 then
					work.streak = 0
				end
				count += Rules.mult(work.streak)
				work.streak += 1
				work.seen = board
			end
			if count > 0 then
				work.meters += count
				feed(player, pet, count)
			end
			return Net.ok({ x = pet.x, meters = work.meters })
		end,
	})
	Net.Handle("Drill.Stop", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local result = finish(player)
			return if result then Net.ok(result) else Net.fail("Late")
		end,
	})
end

return Drill
