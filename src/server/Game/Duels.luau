--!strict
-- Гонка вдвоём: вызов, общий старт, две ленты и итог. Ленты ведёт та же проверка, что и обычный заезд (Runs.take),
-- победителя сервер считает по своим копиям саней. Числа из клиента сюда не приходят.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Duel)
local Tow = require(Shared.Tow)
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
	-- Общие сани: каюр, пассажир, мир и третий, если согласились двое. Ставит Pairs.
	ride = nil :: ((Player, Player, number, Player?) -> boolean)?,
	-- Ждёт ли двоих подарок за первую поездку вдвоём: об этом скажет карточка. Ставит Together.
	gift = nil :: ((Player, Player) -> boolean)?,
	-- Друзья ли они и кто сейчас поехал вместе. Ставит Together.
	pal = nil :: ((Player, Player) -> boolean)?,
	sailed = nil :: (({ Player }) -> ())?,
}

type Side = { player: Player, id: string, world: number, ready: boolean, gone: boolean, lane: any } -- lane: заезд в том виде, в каком его ведёт Runs
type Race = { sides: { Side }, seed: number, built: number, goAt: number? }
type Invite = { from: Player, to: Player, world: number, ends: number, ride: boolean, yes: boolean } -- ride: зовёт не на гонку, а к себе в сани. yes: согласен и ждёт второго
-- Сколько раз этого игрока звали зря. no: отказал или промолчал, back: звавший сам отозвал, till: раньше не позвать.
type Rest = { no: number, back: number, till: number }
type Again = { rival: Player, world: number, want: boolean, ends: number }

local races: { [Player]: Race } = {}
local sent: { [Player]: Invite }, got: { [Player]: Invite } = {}, {} -- кого я зову и кто зовёт меня
local plus: { [Player]: Invite } = {} -- второй, кого я зову в те же сани: поедем втроём
local again: { [Player]: Again } = {} -- прошлый соперник ещё на листе итога
local sheet: { [Player]: number } = {} -- гонка решена, а на экране ещё пьедестал и лист итога: до какого времени никуда не зовём
-- Кто кого звал зря. Ключи это номера игроков: перезаход остывания не снимает.
local cool: { [string]: { [string]: Rest } } = {}
local FORGET = 1800 -- столько после остывания помнится, сколько раз звали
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

Duels.busy = busy
-- Смотрит итог гонки. Общие сани в эту минуту начались бы поверх пьедестала.
local function watching(player: Player): boolean
	return (sheet[player] or 0) > Runs.now()
end
-- Ничем не занят, никого не зовёт, и его никто.
function Duels.idle(player: Player): boolean
	return busy(player) == nil and not watching(player) and not sent[player] and not got[player]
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
	elseif watching(other) then
		return "Dueling"
	end
	-- Его зовёт третий или сам он зовёт третьего. Зовём друг друга: это согласие.
	local call, out = got[other], sent[other]
	if (call and call.from ~= player) or (out and out.to ~= player) then
		return "Asked"
	end
	if out then
		return nil
	end
	local mine = cool[idOf(player)]
	local row = mine and mine[idOf(other)]
	return if row and row.till > Runs.now() then "Cooldown" else nil
end

local function drop(call: Invite)
	if plus[call.from] == call then
		plus[call.from] = nil
	elseif sent[call.from] == call then
		sent[call.from], plus[call.from] = plus[call.from], nil
	end
	if got[call.to] == call then
		got[call.to] = nil
	end
end

local function rested(from: Player, to: Player): Rest
	local me, him = idOf(from), idOf(to)
	local mine = cool[me] or {}
	cool[me] = mine
	mine[him] = mine[him] or { no = 0, back = 0, till = 0 }
	return mine[him]
end
-- Отказ или молчание: следующий вызов тому же игроку подождёт, с каждым разом дольше.
local function refuse(call: Invite, kind: string)
	drop(call)
	local row = rested(call.from, call.to)
	if kind == "late" and call.ride and Duels.pal and Duels.pal(call.from, call.to) then
		row.till = Runs.now() + Rules.PAL
	else
		row.no += 1
		row.till = Runs.now() + Rules.COOL[math.min(row.no, #Rules.COOL)]
	end
	Push("Duel.Off"):Fire(call.from, { kind = kind, name = call.to.DisplayName })
	if kind == "late" then
		Push("Duel.Off"):Fire(call.to, { kind = "gone" })
	end
end
-- Звавший передумал, уехал или вышел: карточка снята. Первый раз прощается, дальше тоже ждать, иначе карточками можно забросать.
local function withdraw(call: Invite)
	drop(call)
	local row = rested(call.from, call.to)
	row.back += 1
	row.till = math.max(row.till, Runs.now() + (if row.back > 1 then Rules.BACK[math.min(row.back - 1, #Rules.BACK)] else 0))
	Push("Duel.Off"):Fire(call.to, { kind = "gone" })
end

local sail: (Invite, Invite?) -> ()

-- Гонка: только миры, до которых доезжал сам. Общие сани (ride) едут как обычный заезд, поэтому нужна ещё и «Скорость»:
-- иначе после перерождения в карточке стоял бы один мир, а ехали бы в другой.
local function open(player: Player, world: number, ride: boolean?): number
	local data = P.get(player)
	return if data then math.clamp(world, 1, if ride then Zones.from(data.Speed, data.Best) else Zones.indexAt(data.Best)) else 1
end
Duels.open = open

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

-- Звал двоих, и один из них уже не поедет: согласный дальше не ждёт, а если ответа ещё нет, на экране снова он.
local function still(host: Player)
	local call = sent[host]
	if not call or not call.ride or plus[host] or busy(host) then
		return
	elseif call.yes then
		sail(call, nil)
	else
		Push("Together.Now"):Fire(host, { id = Duels.id(call.to), name = call.to.DisplayName, wait = call.ends - Runs.now(), world = call.world })
	end
end

-- Двое договорились: кто ждал ответа от одного из них или звал их сам, узнаёт сразу. С прошлым соперником реванша уже не будет.
local function agreed(player: Player, other: Player)
	sheet[player] = nil
	for _, call in { plus[player] or false, sent[player] or false, got[player] or false } :: { any } do
		if call then
			drop(call)
			if call.from ~= other and call.to ~= other then
				if call.from == player then
					Push("Duel.Off"):Fire(call.to, { kind = "gone" })
				else
					Push("Duel.Off"):Fire(call.from, { kind = "busy", name = player.DisplayName })
				end
			end
		end
	end
	local row = again[player]
	if row and row.rival ~= other then
		forget(player)
	end
	P.Away:Fire(player)
end

local function begin(a: Player, aWorld: number, b: Player, bWorld: number)
	local seed = random:NextInteger(1, 9999999)
	local now = Runs.now()
	local race: Race = { sides = {}, seed = seed, built = now, goAt = nil }
	for i, player in { a, b } do
		local other = if i == 1 then b else a
		agreed(player, other)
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

-- Все ответили: едем вдвоём или втроём.
sail = function(call: Invite, third: Invite?)
	local host, crew = call.from, { call.from, call.to }
	drop(call)
	if third then
		drop(third)
		table.insert(crew, third.to)
	end
	for _, player in crew do
		agreed(player, if player == host then call.to else host)
		forget(player)
	end
	if Duels.sailed then
		Duels.sailed(crew)
	end
	if not (Duels.ride :: any)(host, call.to, call.world, third and third.to) then
		for _, player in crew do
			Push("Duel.Off"):Fire(player, { kind = "broken" })
		end
	end
end

-- Вызов принят: гонка или общие сани, за рулём тот, кто звал. answer: мир того, кто согласился.
local function accept(call: Invite, answer: number)
	if not call.ride then
		begin(call.from, call.world, call.to, answer)
		return
	end
	local other = if sent[call.from] == call then plus[call.from] else sent[call.from]
	if not other or not other.ride then
		sail(call, nil)
	elseif other.yes then
		sail(other, call) -- кто согласился первым, сидит сзади, второй едет на ватрушке
	else
		call.yes = true
		local wait = other.ends - Runs.now()
		Push("Together.Wait"):Fire(call.to, { id = Duels.id(call.from), name = call.from.DisplayName, wait = wait })
		Push("Together.Now"):Fire(call.from, { id = Duels.id(other.to), name = other.to.DisplayName, wait = wait, world = other.world })
	end
end

-- Позвать на гонку или в свои сани (ride). Возвращает причину отказа и сколько секунд ждать ответа. Ноль без причины: он уже звал меня сам, едем.
function Duels.call(player: Player, other: Player?, mine: number, ride: boolean): (string?, number)
	local reason = why(player, other)
	if reason or not other then
		return reason or "Gone", 0
	elseif busy(player) then
		return "Busy", 0
	end
	sheet[player] = nil -- зовёт сам: лист итога уже закрыт
	-- Он зовёт меня, а я его, и туда же: это и есть согласие. Он звал в сани, а я на гонку: его зов снят, остаётся мой.
	local call = got[player]
	if call and call.from == other then
		if call.ride == ride then
			accept(call, mine)
			return nil, 0
		end
		drop(call)
		Push("Duel.Off"):Fire(other, { kind = "gone" })
		Push("Duel.Off"):Fire(player, { kind = "gone" })
	elseif call then
		-- Меня зовёт один, а я зову другого: первому ответ ясен сразу, его карточка уходит с моего экрана.
		drop(call)
		Push("Duel.Off"):Fire(call.from, { kind = "busy", name = player.DisplayName })
		Push("Duel.Off"):Fire(player, { kind = "gone" })
		still(call.from)
	end
	local old, more = sent[player], plus[player]
	for _, one in { old or false, more or false } :: { any } do
		if one and one.to == other and one.ride == ride then
			return nil, one.ends - Runs.now() -- уже зову: вторая карточка и новый срок не нужны
		end
	end
	if more then
		withdraw(more)
	end
	local both = old ~= nil and old.ride and ride and old.to ~= other
	if old and not both then
		withdraw(old)
	end
	local new: Invite = { from = player, to = other, world = if both and old then old.world else open(player, mine, ride), ends = Runs.now() + (if both and old and old.yes then Tow.ASK else Rules.ANSWER), ride = ride, yes = false }
	if both then
		plus[player] = new -- в сани зовут и второго
	else
		sent[player] = new
	end
	got[other] = new
	Push("Duel.Invite"):Fire(other, { id = Duels.id(player), name = player.DisplayName, world = new.world, wait = new.ends - Runs.now(), wins = player:GetAttribute("Wins"), ride = ride, gift = if ride and Duels.gift then Duels.gift(player, other) else nil })
	return nil, new.ends - Runs.now()
end

-- only: отпустить одного, гонка второго идёт дальше.
local function free(race: Race, only: Player?)
	for _, side in race.sides do
		if races[side.player] == race and (not only or side.player == only) then
			races[side.player], Runs.held[side.player] = nil, nil
			side.player:SetAttribute("Running", false)
		end
	end
end

-- Кончил ли этот гонщик: пойман, доехал, вышел или лента остановлена проверкой.
local function over(side: Side): boolean
	return side.gone or side.lane.halted or side.lane.sim.caught or side.lane.sim.done
end

-- Настоящая ли гонка. Награда только за такую: иначе друг выходил бы через три секунды и кубки сыпались бы даром.
local function real(race: Race): boolean
	local far = math.max(race.sides[1].lane.sim.d, race.sides[2].lane.sim.d)
	return far >= Rules.REAL or far >= 300 and race.goAt ~= nil and Runs.now() - race.goAt >= Rules.LONG
end
-- Один пойман, второй уже дальше него: догонять некому, минута не дотягивается.
local function decided(race: Race): boolean
	local a, b = race.sides[1], race.sides[2]
	for _, pair in { { a, b }, { b, a } } do
		local out, runs = pair[1], pair[2]
		if out.lane.sim.caught and not over(runs) and (runs.lane.sim.d >= Rules.goal(out.lane.sim.d) or out.gone and real(race)) then
			return true
		end
	end
	return false
end

-- Итог. Внутри нет ожиданий, поэтому гонка закрывается один раз.
local function settle(race: Race)
	free(race)
	local a, b = race.sides[1], race.sides[2]
	local far = { math.floor(a.lane.sim.d), math.floor(b.lane.sim.d) }
	local first = if a.gone and b.gone then 0 elseif a.gone then 2 elseif b.gone then 1 else Rules.outcome(far[1], far[2])
	local real = real(race)
	for i, side in race.sides do
		local other = race.sides[3 - i]
		local data = P.get(side.player)
		if side.gone or not data then
			continue
		end
		sheet[side.player] = Runs.now() + REST + Rules.GRACE
		local result: "won" | "lost" | "draw" = if first == 0 then "draw" elseif first == i then "won" else "lost"
		local now = os.time()
		local same, all = Rules.recent(data.Duels, other.id, now)
		local paid = real and same < Rules.PAID and all < Rules.PAID_ALL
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
		local mine, his = Rules.score(side.lane.sim), Rules.score(other.lane.sim)
		Push("Duel.End"):Fire(side.player, {
			ran = { hits = mine.hits, top = mine.top }, hisRan = { hits = his.hits, top = his.top }, worst = if mine.worst == "ramp" then nil else mine.worst,
			result = result, mine = far[i], his = far[3 - i], coins = coins, cup = cup, wins = data.Wins, paid = paid, real = real,
			left = other.gone, caught = side.lane.sim.caught, hisCaught = other.lane.sim.caught,
		})
	end
end

-- Сервер опрашивает вызовы и гонки. Проверки зовут это сами.
function Duels.tick()
	local now = Runs.now()
	local calls = {}
	for _, list in { sent, plus } do
		for _, call in list do
			table.insert(calls, call)
		end
	end
	for _, call in calls do
		if got[call.to] ~= call then
			continue -- его уже сняли вместе с другим
		elseif now >= call.ends and not call.yes then
			refuse(call, "late")
		elseif busy(call.from) or busy(call.to) then
			-- Кто-то из двоих уехал, не дождавшись: вины второго нет.
			if busy(call.from) then
				withdraw(call)
				if call.yes then
					continue
				end
			else
				drop(call)
				Push("Duel.Off"):Fire(call.to, { kind = "gone" })
			end
			Push("Duel.Off"):Fire(call.from, { kind = "busy", name = call.to.DisplayName })
		else
			continue
		end
		still(call.from)
	end
	for player, row in table.clone(again) do
		if now >= row.ends then
			again[player] = nil
			Push("Duel.Off"):Fire(player, { kind = "bye" })
		end
	end
	for me, list in cool do
		for him, row in list do
			if now > row.till + FORGET then
				list[him] = nil
			end
		end
		if next(list) == nil then
			cool[me] = nil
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
		elseif over(a) and over(b) or decided(race) or now > race.goAt + Rules.TIME + Rules.GRACE then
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
		local over = false
		for _, side in race.sides do
			if side.player == player then
				over = side.lane.sim.caught
				side.gone = true
			end
		end
		-- Пойманный ушёл, не дождавшись: второй доедет до настоящей гонки, иначе остался бы без награды не по своей вине.
		if over and not real(race) and not (race.sides[1].gone and race.sides[2].gone) then
			free(race, player)
		else
			settle(race)
		end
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
		args = { someone, world, T.optional(T.boolean) },
		handler = function(player: Player, id: number, mine: number, ride: boolean?)
			local reason, wait = Duels.call(player, Duels.find(id), mine, ride == true)
			return if reason then Net.fail(reason) else Net.ok(if wait > 0 then { wait = wait } else nil)
		end,
	})
	Net.Handle("Duel.Cancel", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			for _, call in { plus[player] or false, sent[player] or false } :: { any } do
				if call then
					withdraw(call)
				end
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
				still(call.from)
				return Net.ok()
			elseif call.yes then
				return Net.ok()
			end
			-- За эти секунды любой из двоих мог уехать или начать тренировку.
			local reason = busy(player) or busy(call.from)
			if reason then
				drop(call)
				Push("Duel.Off"):Fire(call.from, { kind = "busy", name = player.DisplayName })
				still(call.from)
				return Net.fail("Late")
			end
			local his = cool[idOf(call.from)]
			if his then
				his[idOf(player)] = nil
			end
			accept(call, mine)
			return Net.ok()
		end,
	})
	Net.Handle("Duel.Again", {
		rate = { burst = 4, perSecond = 1 },
		args = { T.boolean },
		handler = function(player: Player, want: boolean)
			local row = again[player]
			if not want then
				sheet[player] = nil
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
		rate = { burst = 250, perSecond = 16 }, -- вся гонка около 500 кусков, после обрыва связи копятся десятки секунд
		args = { T.integer(1, 1e5), Tape.valid },
		handler = function(player: Player, part: number, b: buffer)
			local race = races[player]
			if not race or not race.goAt or Runs.now() < race.goAt - 1 then
				return
			end
			for i, side in race.sides do
				if side.player == player and not over(side) then
					local other = race.sides[3 - i]
					if Runs.take(player, side.lane, part, b) and not side.lane.halted and not other.gone then
						Push("Duel.His"):Fire(other.player, part, b)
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
			sheet[player] = nil
			for _, call in { plus[player] or false, sent[player] or false } :: { any } do
				if call then
					withdraw(call)
				end
			end
			if got[player] then
				local call = got[player]
				drop(call)
				Push("Duel.Off"):Fire(call.from, { kind = "busy", name = player.DisplayName })
				still(call.from)
			end
			Runs.held[player] = nil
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
