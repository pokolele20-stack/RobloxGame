--!strict
-- Гонка вдвоём: вызов, общий старт, две ленты и итог. Ленты ведёт та же проверка, что и обычный заезд (Runs.take),
-- победителя сервер считает по своим копиям саней. Числа из клиента сюда не приходят.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Duel)
local Tape = require(Shared.Tape)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Currency = require(LF.Currency)
local Leaderboard = require(LF.Leaderboard)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Drill = require(script.Parent.Drill)
local Runs = require(script.Parent.Runs)
local Push = require(script.Parent.Push)

local T = Net.T
local Duels = {
	-- Проверки подставляют своих игроков.
	find = function(id: number): Player?
		return Players:GetPlayerByUserId(id)
	end,
	id = function(player: Player): number
		return player.UserId
	end,
}

type Side = { player: Player, id: string, world: number, ready: boolean, gone: boolean, lane: any } -- lane: заезд в том виде, в каком его ведёт Runs
type Race = { sides: { Side }, seed: number, built: number, goAt: number? }
type Invite = { from: Player, to: Player, world: number, ends: number }
type Again = { rival: Player, world: number, want: boolean, ends: number }

local races: { [Player]: Race } = {}
local sent: { [Player]: Invite }, got: { [Player]: Invite } = {}, {} -- кого я зову и кто зовёт меня
local again: { [Player]: Again } = {} -- прошлый соперник ещё на листе итога
local cool: { [Player]: { [string]: { times: number, till: number } } } = {} -- отказавших зовут снова не сразу
local REST = 30 -- сколько ждёт реванш
local random = Random.new()

local function idOf(player: Player): string
	return tostring(Duels.id(player))
end

-- Чем игрок занят. nil: свободен.
local function busy(player: Player): string?
	local data = P.get(player)
	if not data or not data.Intro then
		return "New"
	elseif races[player] then
		return "Dueling"
	elseif Runs.isRunning(player) then
		return "Racing"
	elseif Drill.busy(player) then
		return "Training"
	elseif Pets.hatching(player) then
		return "Hatching"
	end
	return nil
end

-- Почему нельзя позвать этого игрока.
local function why(player: Player, other: Player?): string?
	if not other or other == player then
		return "Gone"
	end
	local data = P.get(other)
	if not data then
		return "Gone"
	elseif data.Settings.duel_off then
		return "DuelsOff"
	end
	local reason = busy(other)
	if reason then
		return reason
	end
	local call = got[other]
	if (call and call.from ~= player) or sent[other] then
		return "Asked"
	end
	local row = cool[player] and cool[player][idOf(other)]
	return if row and row.till > Runs.now() then "Cooldown" else nil
end

local function drop(call: Invite)
	if sent[call.from] == call then
		sent[call.from] = nil
	end
	if got[call.to] == call then
		got[call.to] = nil
	end
end

-- Отказ или молчание: следующий вызов тому же игроку подождёт, с каждым разом дольше.
local function refuse(call: Invite, kind: string)
	drop(call)
	local mine = cool[call.from] or {}
	cool[call.from] = mine
	local id = idOf(call.to)
	local row = mine[id] or { times = 0, till = 0 }
	mine[id] = row
	row.times += 1
	row.till = Runs.now() + Rules.COOL[math.min(row.times, #Rules.COOL)]
	Push("Duel.Off"):Fire(call.from, { kind = kind, name = call.to.DisplayName })
	if kind == "late" then
		Push("Duel.Off"):Fire(call.to, { kind = "gone" })
	end
end

local function open(player: Player, world: number): number
	local data = P.get(player)
	return if data then math.clamp(world, 1, P.world(data)) else 1
end

local function forget(player: Player)
	local row = again[player]
	if row then
		again[player] = nil
		if again[row.rival] and again[row.rival].rival == player then
			again[row.rival] = nil
			Push("Duel.Off"):Fire(row.rival, { kind = "bye" })
		end
	end
end

local function begin(a: Player, aWorld: number, b: Player, bWorld: number)
	local seed = random:NextInteger(1, 9999999)
	local now = Runs.now()
	local race: Race = { sides = {}, seed = seed, built = now, goAt = nil }
	for i, player in { a, b } do
		for _, call in { sent[player], got[player] } do
			drop(call)
		end
		local world = open(player, if i == 1 then aWorld else bWorld)
		table.insert(race.sides, { player = player, id = idOf(player), world = world, ready = false, gone = false, lane = Runs.lane(Rules.new(seed, world)) })
		races[player], Runs.held[player], again[player] = race, true, nil
		player:SetAttribute("Running", true)
	end
	for i, side in race.sides do
		local other = race.sides[3 - i]
		Push("Duel.Start"):Fire(side.player, {
			seed = seed, world = side.world, his = other.world,
			id = Duels.id(other.player), name = other.player.DisplayName, team = other.player:GetAttribute("Team"),
		})
	end
end

local function free(race: Race)
	for _, side in race.sides do
		if races[side.player] == race then
			races[side.player], Runs.held[side.player] = nil, nil
			side.player:SetAttribute("Running", false)
		end
	end
end

-- Кончил ли этот гонщик: пойман, доехал, вышел или лента остановлена проверкой.
local function over(side: Side): boolean
	return side.gone or side.lane.halted or side.lane.sim.caught or side.lane.sim.done
end

-- Итог. Внутри нет ожиданий, поэтому гонка закрывается один раз.
local function settle(race: Race)
	free(race)
	local a, b = race.sides[1], race.sides[2]
	local far = { math.floor(a.lane.sim.d), math.floor(b.lane.sim.d) }
	local first = if a.gone and b.gone then 0 elseif a.gone then 2 elseif b.gone then 1 else Rules.outcome(far[1], far[2])
	-- Хоть кто-то должен был проехать: двое, стоящие на линии, наград не получают.
	local real = math.max(far[1], far[2]) >= 300
	for i, side in race.sides do
		local other = race.sides[3 - i]
		local data = P.get(side.player)
		if side.gone or not data then
			continue
		end
		local result: "won" | "lost" | "draw" = if first == 0 then "draw" elseif first == i then "won" else "lost"
		local now = os.time()
		local paid = real and Rules.recent(data.Duels, other.id, now) < Rules.PAID
		local coins, cup = 0, false
		if paid then
			data.Duels[other.id] = data.Duels[other.id] or {}
			table.insert(data.Duels[other.id], now)
			coins, cup = Rules.prize(side.world, result), result == "won"
			Currency.Add(side.player, "Coins", coins, "duel")
			if cup then
				data.Wins += 1
				Leaderboard.Add(side.player, "Wins", 1)
			end
		end
		P.changed(side.player)
		if not other.gone then
			again[side.player] = { rival = other.player, world = side.world, want = false, ends = Runs.now() + REST + Rules.GRACE }
		end
		Push("Duel.End"):Fire(side.player, {
			result = result, mine = far[i], his = far[3 - i], coins = coins, cup = cup, wins = data.Wins, paid = paid, real = real,
			left = other.gone, caught = side.lane.sim.caught, hisCaught = other.lane.sim.caught,
		})
	end
end

-- Сервер опрашивает вызовы и гонки. Проверки зовут это сами.
function Duels.tick()
	local now = Runs.now()
	for _, call in table.clone(sent) do
		if now >= call.ends then
			refuse(call, "late")
		elseif busy(call.from) or busy(call.to) then
			-- Кто-то из двоих уехал, не дождавшись: вины второго нет.
			drop(call)
			Push("Duel.Off"):Fire(call.to, { kind = "gone" })
			Push("Duel.Off"):Fire(call.from, { kind = "busy", name = call.to.DisplayName })
		end
	end
	for player, row in table.clone(again) do
		if now >= row.ends then
			again[player] = nil
			Push("Duel.Off"):Fire(player, { kind = "bye" })
		end
	end
	local seen: { [Race]: boolean } = {}
	for _, race in table.clone(races) do
		if seen[race] then
			continue
		end
		seen[race] = true
		local a, b = race.sides[1], race.sides[2]
		if not race.goAt then
			if a.ready and b.ready then
				race.goAt = now + Rules.LEAD_IN
				for _, side in race.sides do
					side.lane.started, side.lane.heard = now + Rules.LEAD_IN - Runs.SCENES.out, now
					Push("Duel.Go"):Fire(side.player, Workspace:GetServerTimeNow() + Rules.LEAD_IN)
				end
			elseif now - race.built > Rules.READY then
				-- Один так и не загрузился: гонки не было.
				free(race)
				for _, side in race.sides do
					Push("Duel.Off"):Fire(side.player, { kind = "broken" })
				end
			end
		elseif over(a) and over(b) or now > race.goAt + Rules.TIME + Rules.GRACE then
			settle(race)
		end
	end
end

-- Игрок ушёл из гонки: кнопкой или из игры. До старта гонка просто отменяется, после победа за оставшимся.
local function leave(player: Player)
	local race = races[player]
	if not race then
		return
	end
	if race.goAt and Runs.now() >= race.goAt then
		for _, side in race.sides do
			side.gone = side.gone or side.player == player
		end
		settle(race)
	else
		free(race)
		for _, side in race.sides do
			if side.player ~= player then
				Push("Duel.Off"):Fire(side.player, { kind = "broken" })
			end
		end
	end
end
Duels.leave = leave

function Duels.Init()
	for _, name in { "Duel.Invite", "Duel.Off", "Duel.Start", "Duel.Go", "Duel.His", "Duel.End", "Duel.Rematch" } do
		Push(name)
	end
	local world = T.integer(1, #Zones.list)
	local someone = T.integer(-1e6, 1e12) -- у игроков проверочного сервера номера отрицательные

	Net.Handle("Duel.Can", {
		rate = { burst = 6, perSecond = 2 },
		args = { someone },
		handler = function(player: Player, id: number)
			local reason = why(player, Duels.find(id))
			return if reason then Net.fail(reason) else Net.ok()
		end,
	})
	Net.Handle("Duel.Ask", {
		rate = { burst = 3, perSecond = 0.5 },
		args = { someone, world },
		handler = function(player: Player, id: number, mine: number)
			local other = Duels.find(id)
			local reason = why(player, other)
			if reason or not other then
				return Net.fail(reason or "Gone")
			end
			local self = busy(player)
			if self then
				return Net.fail("Busy")
			end
			-- Он зовёт меня, а я его: это и есть согласие.
			local call = got[player]
			if call and call.from == other then
				begin(other, call.world, player, mine)
				return Net.ok()
			end
			if sent[player] then
				local old = sent[player]
				drop(old)
				Push("Duel.Off"):Fire(old.to, { kind = "gone" })
			end
			local new: Invite = { from = player, to = other, world = open(player, mine), ends = Runs.now() + Rules.ANSWER }
			sent[player], got[other] = new, new
			Push("Duel.Invite"):Fire(other, { id = Duels.id(player), name = player.DisplayName, world = new.world, wins = player:GetAttribute("Wins") })
			return Net.ok({ wait = Rules.ANSWER })
		end,
	})
	Net.Handle("Duel.Cancel", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local call = sent[player]
			if call then
				drop(call)
				Push("Duel.Off"):Fire(call.to, { kind = "gone" })
			end
			return Net.ok()
		end,
	})
	Net.Handle("Duel.Answer", {
		rate = { burst = 4, perSecond = 1 },
		args = { T.boolean, world },
		handler = function(player: Player, yes: boolean, mine: number)
			local call = got[player]
			if not call then
				return Net.fail("Late")
			end
			if not yes then
				refuse(call, "no")
				return Net.ok()
			end
			-- За эти секунды любой из двоих мог уехать или начать тренировку.
			local reason = busy(player) or busy(call.from)
			if reason then
				drop(call)
				Push("Duel.Off"):Fire(call.from, { kind = "gone" })
				return Net.fail("Late")
			end
			if cool[call.from] then
				cool[call.from][idOf(player)] = nil
			end
			begin(call.from, call.world, player, mine)
			return Net.ok()
		end,
	})
	Net.Handle("Duel.Again", {
		rate = { burst = 4, perSecond = 1 },
		args = { T.boolean },
		handler = function(player: Player, want: boolean)
			local row = again[player]
			if not want then
				forget(player)
				return Net.ok()
			end
			local his = row and again[row.rival]
			if not row or not his or his.rival ~= player then
				return Net.fail("Gone")
			end
			if busy(player) or busy(row.rival) then
				forget(player)
				return Net.fail("Gone")
			end
			row.want = true
			if his.want then
				begin(row.rival, his.world, player, row.world)
			else
				row.ends, his.ends = Runs.now() + REST, Runs.now() + REST
				Push("Duel.Rematch"):Fire(row.rival)
			end
			return Net.ok()
		end,
	})
	Net.Listen("Duel.Ready", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			for _, side in if races[player] then races[player].sides else {} do
				side.ready = side.ready or side.player == player
			end
		end,
	})
	Net.Handle("Duel.Leave", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			leave(player)
			return Net.ok()
		end,
	})
	-- Куски мелкие и частые: ими соперник рисует мои сани. Дальше идёт только то, что прошло проверку.
	Net.Listen("Duel.Tape", {
		rate = { burst = 80, perSecond = 16 },
		args = { T.integer(1, 1e5), Tape.valid },
		handler = function(player: Player, part: number, b: buffer)
			local race = races[player]
			if not race or not race.goAt or Runs.now() < race.goAt - 1 then
				return
			end
			for i, side in race.sides do
				if side.player == player and not over(side) then
					Runs.take(player, side.lane, part, b)
					if not side.lane.halted then
						Push("Duel.His"):Fire(race.sides[3 - i].player, part, b)
					end
				end
			end
		end,
	})
	-- Почему слушаем дважды, написано в Runs.
	local function listen()
		Players.PlayerRemoving:Connect(function(player: Player)
			leave(player)
			forget(player)
			for _, call in { sent[player], got[player] } do
				drop(call)
				Push("Duel.Off"):Fire(if call.from == player then call.to else call.from, { kind = "gone" })
			end
			cool[player], Runs.held[player] = nil, nil
		end)
	end
	listen()
	PlayerData.Loaded:Once(listen)
	task.spawn(function()
		while true do
			task.wait(0.25)
			Duels.tick()
		end
	end)
end

return Duels
