--!strict
-- Где чьи звери ходят во дворе. План считает Shared/Walk на полминуты и больше вперёд из расстановки (атрибут Decor), сюда входят и жильцы (Home), и гость из упряжки (Team).
-- Строка плана лежит в StringValue "Walk" у игрока: её читают экраны. Сервер сам смотрит в tracks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Decor = require(Shared.Decor)
local Balance = require(Shared.Balance)
local PetData = require(Shared.PetData)
local Rules = require(Shared.Yard)
local Trek = require(Shared.Trek)
local Walk = require(Shared.Walk)
local P = require(script.Parent.Profile)
Walk.trip = require(script.Parent.Trips)

local Paths = {
	now = function(): number -- проверки подставляют своё
		return Workspace:GetServerTimeNow()
	end,
	spent = 0, -- секунд работы всего и самый долгий кадр, для проверок
	peak = 0,
}
local SLICE = 0.0011 -- секунд за кадр на все дворы. Начатый кусочек доделывается: ещё до полумиллисекунды
local AHEAD, MORE = 50, 25 -- на сколько считает вперёд и когда продлевает
local SOON = 8 -- после правки сперва столько, чтобы план сразу ушёл на экраны
local BUILD = 7 -- столько секунд после правки двор считается стройкой: далеко вперёд не решает, всё равно переделывать
local QUIET = 2 -- стройка затихла: кто-то бежит к новой вещи
type Yard = {
	S: Walk.State, L: string, home: string, box: StringValue, goal: number?, hurry: boolean, job: thread?,
	new: string?, newAt: number, edited: number, due: number, wrote: number, -- wrote: сколько длится сама запись плана. due: с какой секунды план уже другой, а экраны этого ещё не знают
	 visitAt: number, turn: number, retry: number,
}
local yards: { [Player]: Yard } = {}

local function clock(player: Player): number
	return Rules.clock(player:GetAttribute("Yard") :: string?, Paths.now()).t
end
-- Звери двора и их путь. Время у них своё: Rules.clock.
function Paths.tracks(player: Player): { Walk.Track }
	local y = yards[player]
	return if y then y.S.pets :: any else {}
end

function Paths.box(player: Player): StringValue? -- строка плана, её читает tools/test/paths.luau
	local y = yards[player]
	return if y then y.box else nil
end

local function building(y: Yard): boolean
	return Paths.now() < y.edited + BUILD
end
local function publish(player: Player, y: Yard, now: number)
	Walk.trim(y.S, now)
	y.box.Value = Walk.write(y.S.pets :: any, now)
	y.due = math.huge
	y.wrote = math.max(clock(player) - now, y.wrote * 0.95)
end
-- Сколько секунд двора ушло на решение: занятый сервер считает дольше, и начинать решённое надо позже.
local function late(y: Yard, took: number)
	y.S.lag = math.clamp(math.max(took - 0.1, (y.S.lag or 0) * 0.95), 0, 2)
end
-- Кто уходит, тот место ещё держит: заселишь другого раньше, и у роли станет два пути сразу.
local function lives(S: Walk.State, role: string, now: number): Walk.Pet?
	for _, a in S.pets do
		if a.role == role and not (a.away and a.acts[#a.acts].a < now - 3) then
			return a
		end
	end
	return nil
end
-- Кому места не нашлось, вместо того следующий по силе из той же роли, кто поменьше.
local function smaller(player: Player, role: string, than: string): { { role: string, s: string, m: string, g: string? } }
	local data = P.get(player)
	local out, power = {}, {} :: { [any]: number }
	if not data then
		return out
	end
	local top, low = P.edge(data)
	for uid, pet in data.Pets do
		if Rules.ROLE[pet.s] == role and not table.find(data.Team, uid) and not Trek.flying(data.Trek, uid) and Walk.body(pet.s).R < Walk.body(than).R - 0.3 then
			local one = { role = role, s = pet.s, m = pet.m, g = pet.g }
			power[one] = Balance.pull(pet :: any, top, low)
			table.insert(out, one)
		end
	end
	table.sort(out, function(a, b)
		return power[a] > power[b]
	end)
	return out
end
-- Кто должен жить во дворе. fill: только занять пустые места.
local function settle(player: Player, y: Yard, now: number, fill: boolean?)
	local S, want = y.S, Rules.home(y.home)
	Walk.again(S, now)
	Walk.queue(S, want)
	for i = #S.pets, 1, -1 do
		local a = S.pets[i]
		if not a.guest and not fill then
			local stays = false
			for _, one in want do
				stays = stays or one.role == a.role and one.s == a.s and one.m == a.m and (one.g or "") == a.g
			end
			if not stays then
				table.remove(S.pets, i)
			end
		end
	end
	for _, one in want do
		if not lives(S, one.role, now) and not (not S.crowded[one.s] and Walk.add(S, one)) then
			for _, less in smaller(player, one.role, one.s) do
				if not S.crowded[less.s] and Walk.add(S, less) then
					break
				end
			end
		end
	end
	y.goal, y.hurry = now + SOON, true
end

local function visitor(player: Player, y: Yard, now: number)
	y.visitAt = now + 50 + math.random() * 20
	local team = string.split((player:GetAttribute("Team") :: string?) or "", ",")
	y.turn = y.turn % math.max(1, #team) + 1
	local s, m, level, g = string.match(team[y.turn], "^([%w_]+):(%w+):(%d+):?(%a*)$")
	local pet = s and PetData.pets[s :: string]
	if not pet or not Rules.ROLE[s :: string] or player:GetAttribute("Running") == true then
		return
	end
	local grown = PetData.grown(tonumber(level) or 1)
	local k = math.min(pet.size * grown, 24) / ((6 + (pet.size - 6) * 0.55) * PetData.grown(10)) -- рост на дорожке к росту во дворе, как в CampView
	if Walk.guest(y.S, { s = s :: string, m = m :: string, g = g }, y.turn, k, now, function()
		return clock(player)
	end) then
		y.goal, y.hurry = now + SOON, true
	else
		y.visitAt = now + 4 -- площадка занята или велик для неё: скоро попробует следующий
	end
end

-- Одно решение за другим, пока план не готов. Внутри решения Walk.rest отдаёт кадр.
local till, busy = 0, nil :: thread?
Walk.rest = function()
	if os.clock() > till and coroutine.running() == busy then
		coroutine.yield()
	end
end
local function plan(player: Player, y: Yard)
	local again = 0
	while y.goal do
		local real = clock(player)
		if real > y.due - 0.25 - y.wrote - (y.S.lag or 0) / 2 then -- считать ещё долго, а решённое вот-вот начнётся: отдаёт что есть
			publish(player, y, real)
			real = clock(player)
		end
		if y.due == math.huge then
			y.S.t += 0.01 -- показанное решали раньше: при отмене останется
		end
		y.S.t = math.max(y.S.t, real + (if y.hurry then 0.4 else 0.6) + (y.S.lag or 0) + y.wrote) -- раньше этой секунды план уже на экранах
		y.due = math.min(y.due, y.S.t)
		local more = Walk.step(y.S, y.goal)
		local now = clock(player)
		late(y, now - real)
		if now > y.due - 0.05 - y.wrote and again < 3 then -- не успел: решённое уже должно идти, а экраны не знают. Решает заново, с большим запасом
			again += 1
			Walk.undo(y.S, y.due)
			y.due = math.huge
			more = true
		else
			again = 0
		end
		if not more then
			publish(player, y, now)
			y.goal, y.hurry = if y.goal < now + AHEAD / 2 and not building(y) then now + AHEAD else nil, false
		end
		if y.goal then
			Walk.rest()
		end
	end
end

-- Что пора сделать. Тяжёлое идёт в job кусочками, решение не прерывают посередине.
local function look(player: Player, y: Yard)
	local real = Paths.now()
	local now = clock(player)
	local L = (player:GetAttribute("Decor") :: string?) or ""
	local home = Trek.landed((player:GetAttribute("Home") :: string?) or "", player:GetAttribute("Down") :: string?, real)
	local first: (() -> ())? = nil
	if L ~= y.L then
		y.L, y.newAt, y.edited = L, real + QUIET, real
		first = function()
			local list, had = Decor.unpack(L), {} :: { [string]: boolean }
			for _, t in y.S.list do
				had[`{t.id},{t.cx},{t.cz}`] = true
			end
			for _, t in list do
				y.new = if had[`{t.id},{t.cx},{t.cz}`] then y.new else `{t.id},{t.cx},{t.cz}`
			end
			Walk.rest()
			if Walk.edit(y.S, list, now, function()
				return clock(player)
			end) then
				y.goal, y.hurry = now + SOON, true
			else
				y.S.due = nil
			end
		end
	elseif home ~= y.home then
		y.home = home
		table.clear(y.S.crowded)
		first = function()
			settle(player, y, clock(player))
		end
	elseif y.new and real > y.newAt then
		for _, t in y.S.list do
			if `{t.id},{t.cx},{t.cz}` == y.new then
				first = function()
					if not Walk.call(y.S, t, clock(player)) then -- жильцов нет или все заняты: посмотреть прибежит зверь из упряжки
						y.S.show = t
						if not lives(y.S, "visit", now) then
							y.visitAt = now
						end
					end
					y.goal, y.hurry = now + SOON, true
				end
				break
			end
		end
		y.new = nil
	elseif real > y.retry then -- кому-то стало тесно и он ушёл
		y.retry = real + 6
		for _, one in Rules.home(y.home) do
			if not lives(y.S, one.role, now) and not y.S.crowded[one.role] then
				first = function()
					local many = #y.S.pets
					settle(player, y, clock(player), true)
					y.S.crowded[one.role] = #y.S.pets == many -- до следующей правки места не будет
				end
				break
			end
		end
	elseif now > y.visitAt then
		first = function()
			visitor(player, y, clock(player))
		end
	end
	if not first then
		local least = math.huge
		for _, a in y.S.pets do
			least = if a.away then least else math.min(least, a.next)
		end
		if least >= now + (if building(y) then SOON / 2 else MORE) then
			return
		end
		y.goal = now + (if building(y) then 2 * SOON else AHEAD)
	end
	y.hurry = first ~= nil
	y.job = coroutine.create(function()
		if first then
			for try = 1, 3 do
				local since, back = clock(player), Walk.save(y.S)
				y.S.due = nil
				first()
				local now = clock(player)
				local due = y.S.due or math.huge
				if now > due - 0.05 - y.wrote and try < 3 then -- план уже должен был смениться, а экраны не знают: всё назад и ещё раз, с запасом
					back()
					y.S.lag = math.min(1.5 * (now - since) + 0.1 + y.wrote, 2)
					continue
				end
				late(y, now - since)
				if due < math.huge then -- прежние решения уже забыты: показать сразу, остальное следом
					publish(player, y, now)
				end
				break
			end
		end
		plan(player, y)
	end)
end

local first = 0
function Paths.step()
	local since = os.clock()
	local list, camp = {}, false
	for player, y in yards do
		table.insert(list, player)
		camp = camp or player:GetAttribute("Running") ~= true
	end
	if not camp then
		return -- в лагере никого: смотреть некому
	end
	first += 1
	till = since + SLICE
	for pass = 1, 2 do -- сперва те дворы, где правку ждут
		for i = 1, #list do
			local player = list[(first + i) % #list + 1]
			local y = yards[player]
			if pass == 1 and not y.job then
				look(player, y)
			end
			local job = y.job
			if not job or os.clock() >= till or y.hurry ~= (pass == 1) then
				continue
			end
			busy = job
			local ok, why = coroutine.resume(job)
			busy = nil
			if not ok or coroutine.status(job) == "dead" then
				y.job = nil
			end
			if not ok then
				y.goal = nil
				task.spawn(error, why, 0)
			end
		end
	end
	Paths.peak = math.max(Paths.peak, os.clock() - since)
	Paths.spent += os.clock() - since
end

function Paths.join(player: Player)
	local box = Instance.new("StringValue")
	box.Name = "Walk"
	local L, now = (player:GetAttribute("Decor") :: string?) or "", clock(player)
	yards[player] = {
		S = Walk.new(Decor.unpack(L), math.random(1, 1e6), now), L = L, home = "", box = box, goal = nil :: number?, hurry = false, job = nil :: thread?,
		new = nil :: string?, newAt = 0, edited = 0, due = math.huge, wrote = 0, visitAt = now + 25 + math.random() * 20, turn = 0, retry = 0,
	}
	box.Parent = player
end
function Paths.leave(player: Player)
	yards[player] = nil
end
function Paths.Init()
	Players.PlayerAdded:Connect(Paths.join)
	Players.PlayerRemoving:Connect(Paths.leave)
	for _, player in Players:GetPlayers() do
		Paths.join(player)
	end
	RunService.Heartbeat:Connect(Paths.step)
end

return Paths
