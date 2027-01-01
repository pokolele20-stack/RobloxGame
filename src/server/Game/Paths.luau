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
local Plots = require(Shared.Plots)
local Walk = require(Shared.Walk)
local Kerb = require(Shared.Kerb)
local P = require(script.Parent.Profile)
Walk.trip = require(script.Parent.Trips)

local Paths = {
	now = function(): number -- проверки подставляют своё
		return Workspace:GetServerTimeNow()
	end,
	spent = 0, -- секунд работы всего и самый долгий кадр, для проверок
	peak = 0,
}
local SLICE = 0.0018 -- секунд за кадр на все дворы. Начатый кусочек доделывается: ещё до полумиллисекунды
local AHEAD, MORE = 50, 25 -- на сколько считает вперёд и когда продлевает
local SOON = 8 -- после правки сперва столько, чтобы план сразу ушёл на экраны
local BUILD = 7 -- столько секунд после правки двор считается стройкой: далеко вперёд не решает, всё равно переделывать
local QUIET = 2 -- стройка затихла: кто-то бежит к новой вещи
type Yard = {
	S: Walk.State, L: string, home: string, box: StringValue, goal: number?, hurry: boolean, job: thread?,
	new: string?, newAt: number, edited: number, due: number, wrote: number, -- wrote: сколько длится сама запись плана. due: с какой секунды план уже другой, а экраны этого ещё не знают
	jogAt: number, jogTill: number, -- когда кому-то размяться на дорожке и до каких пор он там
	retry: number, crate: Vector3?, gone: string, -- gone: кого сейчас нет дома, списком
	seen: { [string]: boolean }?, back: { [string]: string }, tired: { [string]: number }, left: { [string]: number }, swapAt: number, -- seen: кто здесь уже жил, back: откуда вернётся, tired: до какой секунды отдыхает тот, кому не нашлось места
	call: { role: string, x: number, z: number, yaw: number, done: boolean?, try: number, at: number }?, heard: string?, line: { string }, -- line: кто за кем стоял в упряжке у двора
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
-- Кого сейчас нет дома: под седлом, на тренировке. Упряжка вся уходит в заезд. why: своё у каждого дела.
local outs: { [Player]: { [string]: string } } = {}
local parks: { [Player]: number } = {} -- до которой секунды чья упряжка стоит у двора
function Paths.out(player: Player, why: string, uid: string?)
	local list = outs[player] or {}
	outs[player] = list
	list[why] = uid :: any
	if why == "drill" or why == "jog" then -- экраны ведут его на общую дорожку, с неё он потом и придёт
		local who = list.drill or list.jog
		local y = yards[player]
		if y and uid then
			y.back[Rules.name(uid)] = "deck"
		end
		player:SetAttribute("Jog", if who then Rules.name(who) else nil)
	end
end
-- Сам разминается: раз в минуту-две тот, кто ничем не занят, бежит на дорожку. Не при хозяине у неё, чтобы тренировка не ждала,
-- и не когда зверей в обрез: двор не пустеет.
local WARM, LONG, FEW, NEAR = { 70, 130 }, { 19, 29 }, 3, 42 -- LONG: вместе с дорогой туда
local function warm(player: Player, y: Yard, now: number)
	local list = outs[player]
	local busy = player:GetAttribute("Running") == true or parks[player] ~= nil or list ~= nil and (list.drill ~= nil)
	local char = if player:IsA("Player") then player.Character else nil
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local plot = (player:GetAttribute("Plot") :: number?) or 1
	local near = root ~= nil and (root.Position - (Plots.yard(plot) * CFrame.new(Plots.side(plot) * 8, 0, Rules.TO + 18)).Position).Magnitude < NEAR
	if list and list.jog then
		if busy or near and now > y.jogAt + 6 or now > y.jogTill then
			Paths.out(player, "jog", nil)
			y.jogAt = now + math.random(WARM[1], WARM[2])
		end
	elseif now > y.jogAt then
		y.jogAt = now + 7
		local free: { string } = {}
		if not busy and not near and not y.call and not y.job then
			for _, a in y.S.pets do
				if not a.guest and not a.away and a.from < now and Walk.idle(a, now) then
					table.insert(free, a.role)
				end
			end
		end
		local data = P.get(player)
		if data and #y.S.pets >= FEW and #free > 0 then
			local role = free[math.random(#free)]
			for uid in data.Pets or {} do
				if Rules.name(uid) == role then
					y.jogAt, y.jogTill = now, now + math.random(LONG[1], LONG[2])
					Paths.out(player, "jog", uid)
					break
				end
			end
		end
	end
end
-- Вернулись с заезда: упряжка стоит у двора в постромках, пока хозяин смотрит итог (клиент: YardSled). Домой по его слову, а промолчал, так через PARK секунд.
local PARK = 20
function Paths.park(player: Player)
	local data = P.get(player)
	local live: { [string]: Walk.Body }, list: { string } = {}, {}
	for _, one in Rules.home((player:GetAttribute("Home") :: string?) or "") do
		live[one.role] = Walk.body(one.s, one.k)
	end
	for _, uid in if data then data.Team else {} do
		local role = Rules.name(uid)
		if live[role] then
			table.insert(list, role)
		end
	end
	table.sort(list, function(a, b) -- в этом порядке стоят от саней, отпускают с головы (Kerb.order)
		return Kerb.before(live[a], live[b], a < b)
	end)
	if #list > 0 then
		parks[player] = Paths.now() + PARK
		player:SetAttribute("Parked", table.concat(list, ","))
	end
end
function Paths.free(player: Player)
	if parks[player] then
		parks[player] = nil
		local y = yards[player]
		if y then
			local body: { [string]: Walk.Body }, list = {}, {}
			for _, one in Rules.home((player:GetAttribute("Home") :: string?) or "") do
				body[one.role] = Walk.body(one.s, one.k)
			end
			for role in string.gmatch((player:GetAttribute("Parked") :: string?) or "", "%w+") do
				if body[role] then
					table.insert(list, { role = role, body = body[role] })
				end
			end
			y.line = Kerb.order(list)
		end
		player:SetAttribute("Parked", nil)
	end
end
local function gone(player: Player): { [string]: string } -- и откуда вернётся: с тренировки через настил, остальные с дороги
	local out: { [string]: string } = {}
	for why, uid in outs[player] or {} do
		out[Rules.name(uid)] = if why == "drill" or why == "jog" then "deck" else "road"
	end
	if parks[player] and (Paths.now() > parks[player] or player:GetAttribute("Running") == true) then
		Paths.free(player)
	end
	for role in string.gmatch(if parks[player] then (player:GetAttribute("Parked") :: string?) or "" else "", "%w+") do
		out[role] = "sled"
	end
	if player:GetAttribute("Running") == true then
		local data = P.get(player)
		for _, uid in if data then data.Team else {} do
			out[Rules.name(uid)] = "road"
		end
	end
	return out
end
local function key(list: { [string]: any }): string
	local out = {}
	for name in list do
		table.insert(out, name)
	end
	table.sort(out)
	return table.concat(out, ",")
end
-- Откуда зверь приходит: с дороги, с общей дорожки на настиле или от гнёзд (только появился).
local DOORS: { [string]: Walk.Door } = {
	road = { x = 6, z = 20, n = Walk.DOOR.road, wait = 3.2 },
	sled = { x = 6, z = 20, n = Walk.DOOR.road, wait = 2.9 }, -- из упряжки: отпустят, отряхнётся, добежит
	deck = { x = 0, z = Rules.TO - 35, n = Walk.DOOR.deck, wait = 1.4 },
	nest = { x = -10, z = 10, n = Walk.DOOR.nest, wait = 1.8 },
}
local REST, SOONER = 45, 1 -- столько отдыхает тот, кому стало тесно. Кто сходит с общей дорожки, стоит на виду: пробует сразу снова
local GROW = 0.15 -- вырос сильнее за один раз: прежнее место ему мало, уходит и селится заново
local SWAP = 90 -- раз в столько секунд один свободный уступает место тому, кто ждёт
-- Сколько зверей сразу: сервер загружен дворами, тогда меньше.
local function most(): number
	return if Walk.ease > 0.9 then Rules.LEAST else Rules.MANY
end
-- Кто должен жить во дворе. fill: только занять пустые места.
local function settle(player: Player, y: Yard, now: number, fill: boolean?)
	local S, all, off = y.S, Rules.home(y.home), gone(player)
	Walk.again(S, now)
	local want, names = {}, {} :: { [string]: any }
	for _, one in all do
		if not off[one.role] then
			names[one.role] = one
			table.insert(want, one)
		end
	end
	for i = #S.pets, 1, -1 do
		local a = S.pets[i]
		local one: any = names[a.role]
		local same = one and one.s == a.s and one.m == a.m and (one.g or "") == a.g
		if same and one.k ~= a.k and math.abs(one.k / a.k - 1) < GROW then -- получил уровень: растёт там, где стоит
			a.k, a.body = one.k, Walk.body(a.s, one.k)
		end
		if not a.guest and not (same and one.k == a.k) then
			if off[a.role] then
				y.back[a.role] = off[a.role]
			end
			table.remove(S.pets, i)
		end
	end
	local first = y.seen == nil -- двор только открыли: все уже дома
	local seen = y.seen or {}
	y.seen = seen
	for _, one in if first then all else {} do
		seen[one.role] = true
	end
	local many = 0
	for _, a in S.pets do
		many += if a.guest or a.away then 0 else 1
	end
	-- Сильные выбирают первыми, а селятся сперва крупные: им труднее найти место.
	local come: { any } = {}
	if fill ~= nil then -- на смену выходит тот, кого дольше всех не видели. Упряжка всегда первая
		local place: { [any]: number } = {}
		local data = P.get(player)
		for i, one in want do
			place[one] = i + (y.left[one.role] or 0) * 1000
		end
		for _, uid in if data then data.Team else {} do
			local one = names[Rules.name(uid)]
			if one then
				place[one] = -1
			end
		end
		table.sort(want, function(a, b)
			return place[a] < place[b]
		end)
	end
	for _, one in want do
		if many < most() and not lives(S, one.role, now) and (y.tired[one.role] or 0) < now and Walk.room(S, one.s, one.k) then
			table.insert(come, one)
			many += 1
			local plug: any = { role = one.role, body = Walk.body(one.s, one.k) } -- место за ним, пока считаются остальные
			table.insert(S.pets, plug)
		end
	end
	for i = #S.pets, 1, -1 do
		if not S.pets[i].legs then
			table.remove(S.pets, i)
		end
	end
	Walk.queue(S, come)
	local late = 0
	for _, one in come do
		local door = if first or fill == nil then nil elseif y.back[one.role] then DOORS[y.back[one.role]] elseif seen[one.role] then DOORS.road else DOORS.nest
		if door then
			door = table.clone(door)
			local turn = if y.back[one.role] == "sled" then table.find(y.line, one.role) else nil
			if turn then
				door.x, door.z = Kerb.seat(turn, #y.line, Walk.body(one.s, one.k))
				door.hold = Kerb.calm(#y.line)
			end
			local kind, wait = door.n, if turn then 0 else late
			door.reach = function(b: Walk.Body, x: number, z: number): number
				return wait + Kerb.need(kind, b, x, z, turn)
			end
			late += 0.45
		end
		if Walk.add(S, one, nil, door, now) then
			y.back[one.role] = nil
		else
			y.tired[one.role] = now + (if y.back[one.role] == "deck" then SOONER else REST)
		end
	end
	for _, one in all do
		seen[one.role] = true
	end
	y.goal, y.hurry = now + SOON, true
end
-- Ждёт ли кто-нибудь места.
local function waiting(y: Yard, now: number, off: { [string]: string }): boolean
	local many = 0
	for _, a in y.S.pets do
		many += if a.guest or a.away then 0 else 1
	end
	if many >= most() then
		return false
	end
	for _, one in Rules.home(y.home) do
		if y.S.crowded[one.role] then -- не нашёл себе места и ушёл: отдохнёт и попробует снова
			y.S.crowded[one.role], y.tired[one.role] = nil, now + (if y.back[one.role] == "deck" then SOONER else REST)
		end
		if not off[one.role] and (y.tired[one.role] or 0) < now and not lives(y.S, one.role, now) and Walk.room(y.S, one.s, one.k) then
			return true
		end
	end
	return false
end
-- Мест меньше, чем зверей: дольше всех гулявший свободный уступает место. Упряжка живёт здесь всегда.
local function swap(player: Player, y: Yard, now: number)
	y.swapAt = now + SWAP
	local data = P.get(player)
	local team: { [string]: boolean } = {}
	for _, uid in if data then data.Team else {} do
		team[Rules.name(uid)] = true
	end
	local off = gone(player)
	local wait = #y.S.pets > most()
	for _, one in Rules.home(y.home) do
		wait = wait or not off[one.role] and not lives(y.S, one.role, now)
	end
	local old: Walk.Pet? = nil
	for _, a in y.S.pets do
		if wait and not team[a.role] and not a.guest and not a.away and (not old or a.from < old.from) then
			old = a
		end
	end
	if old then
		old.swap = true
		y.tired[old.role], y.left[old.role] = now + SWAP, now
	end
end
-- Хозяин зовёт зверя к себе. Вернёт, побежал ли тот. Считает двор, поэтому ответ приходит через несколько кадров.
function Paths.beckon(player: Player, role: string, x: number, z: number, yaw: number): boolean
	local y = yards[player]
	if not y or y.call or not lives(y.S, role, clock(player)) then
		return false
	end
	local call = { role = role, x = x, z = z, yaw = yaw, done = nil :: boolean?, try = 0, at = 0 }
	y.call = call
	local till = os.clock() + 4
	while call.done == nil and os.clock() < till and yards[player] == y do
		task.wait()
	end
	if y.call == call then
		y.call = nil
	end
	return call.done == true
end
-- Его погладили: сидеть и ждать больше незачем.
function Paths.heard(player: Player, role: string)
	local y = yards[player]
	if y then
		y.heard = role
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
	local crate = Rules.crate(player:GetAttribute("Crate"))
	local off = gone(player)
	local absent = key(off)
	if y.call and real >= (y.call :: any).at and L == y.L and crate == y.crate and home == y.home then
		local call = y.call :: any
		y.call = nil
		first = function()
			if Walk.beckon(y.S, call.role, call.x, call.z, call.yaw, Rules.WAIT, clock(player), call.try < 2) then
				call.done = true
			elseif call.try < 3 then -- дорогу занял сосед: сейчас отойдёт
				call.try, call.at = call.try + 1, real + 0.7
				y.call = call
			else
				call.done = false
			end
			y.goal, y.hurry = now + SOON, true
		end
	elseif y.heard then
		local role = y.heard :: string
		y.heard = nil
		first = function()
			Walk.heard(y.S, role, clock(player))
			y.goal, y.hurry = now + SOON, true
		end
	elseif L ~= y.L or crate ~= y.crate then
		y.L, y.crate, y.newAt, y.edited = L, crate, real + QUIET, real
		first = function()
			local list, had = Decor.unpack(L), {} :: { [string]: boolean }
			for _, t in y.S.list do
				had[`{t.id},{t.cx},{t.cz}`] = true
			end
			for _, t in list do
				y.new = if had[`{t.id},{t.cx},{t.cz}`] then y.new else `{t.id},{t.cx},{t.cz}`
			end
			Walk.rest()
			table.clear(y.tired)
			if Walk.edit(y.S, list, now, function()
				return clock(player)
			end, crate) then
				y.goal, y.hurry = now + SOON, true
			else
				y.S.due = nil
			end
		end
	elseif home ~= y.home or absent ~= y.gone then
		local had = y.seen ~= nil
		y.home, y.gone = home, absent
		table.clear(y.S.crowded)
		first = function()
			settle(player, y, clock(player), if had then false else nil)
		end
	elseif y.new and real > y.newAt then
		for _, t in y.S.list do
			if `{t.id},{t.cx},{t.cz}` == y.new then
				first = function()
					Walk.call(y.S, t, clock(player))
					y.goal, y.hurry = now + SOON, true
				end
				break
			end
		end
		y.new = nil
	elseif real > y.retry then -- кому-то стало тесно и он ушёл, или кто-то отдохнул
		y.retry = real + 4
		for role, from in y.back do
			y.retry = if from == "deck" and not off[role] then real + 1.5 else y.retry
		end
		if waiting(y, now, off) then
			first = function()
				settle(player, y, clock(player), true)
			end
		end
	elseif now > y.swapAt then
		swap(player, y, now)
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
				local called: { { any } } = {} -- кого ждёт хозяин: вещь легла на дорогу, значит добежит другой дорогой
				for _, a in y.S.pets do
					local act = Walk.waits(a, since)
					if act then
						table.insert(called, { a, act.x, act.z, act.b })
					end
				end
				first()
				for _, one in called do
					local a: Walk.Pet, left = one[1], one[4] - clock(player)
					if a.loose and table.find(y.S.pets, a) and left > 3 and not Walk.waits(a, one[4] - 2) then
						if not Walk.beckon(y.S, a.role, one[2], one[3], a.facing or 0, left, clock(player)) and not y.call then -- дорогу занял сосед: ещё раз через миг
							y.call = { role = a.role, x = one[2], z = one[3], yaw = a.facing or 0, try = 0, at = Paths.now() + 0.7 }
						end
					end
				end
				for _, a in y.S.pets do
					a.loose = nil
				end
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

local first, load = 0, 0
function Paths.step()
	local since = os.clock()
	local list, camp = {}, false
	for player, y in yards do
		table.insert(list, player)
		camp = camp or player:GetAttribute("Running") ~= true or y.gone == "" or y.job ~= nil -- уехал последний: упряжка ещё должна выйти со двора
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
				warm(player, y, clock(player))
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
	load += ((os.clock() - since) / SLICE - load) / 600 -- средняя загрузка секунд за десять
	Walk.ease = math.clamp((load - 0.35) / 0.35, 0, 1)
	Paths.peak = math.max(Paths.peak, os.clock() - since)
	Paths.spent += os.clock() - since
end

function Paths.join(player: Player)
	local box = Instance.new("StringValue")
	box.Name = "Walk"
	local L, now, crate = (player:GetAttribute("Decor") :: string?) or "", clock(player), Rules.crate(player:GetAttribute("Crate"))
	yards[player] = {
		S = Walk.new(Decor.unpack(L), math.random(1, 1e6), now, crate), L = L, crate = crate, gone = "", home = "", box = box, goal = nil :: number?, hurry = false, job = nil :: thread?,
		jogAt = now + math.random(40, 90), jogTill = 0,
		new = nil :: string?, newAt = 0, edited = 0, due = math.huge, wrote = 0, retry = 0,
		seen = nil :: { [string]: boolean }?, back = {}, tired = {}, left = {}, swapAt = now + SWAP, call = nil :: any, heard = nil :: string?, line = {} :: { string },
	}
	box.Parent = player
end
function Paths.leave(player: Player)
	yards[player], outs[player], parks[player] = nil, nil, nil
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
