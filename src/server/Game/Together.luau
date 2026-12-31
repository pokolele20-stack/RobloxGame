--!strict
-- Друзья: позвать в сани одним нажатием, дождаться занятого, встретить того, кто вошёл по приглашению, подарок за первую поездку вдвоём.
-- Само приглашение и согласие ведёт Duels, поездку Pairs, яйцо HotEgg. Здесь решается только, кого и когда позвать.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Together)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local PlayerData = require(ServerScriptService:WaitForChild("LihFolk").PlayerData)
local P = require(script.Parent.Profile)
local Push = require(script.Parent.Push)
local Runs = require(script.Parent.Runs)
local Duels = require(script.Parent.Duels)
local Pairs = require(script.Parent.Pairs)
local HotEgg = require(script.Parent.HotEgg)
local Stats = require(script.Parent.Stats)

local T = Net.T
local Together = {
	-- Проверки подставляют свои ответы Roblox.
	join = function(player: Player): any
		return player:GetJoinData()
	end,
	wait = task.wait :: (number) -> any,
}

-- host зовёт guest, но кто-то из двоих занят. came: guest вошёл по приглашению. calm: с какого времени оба свободны.
type Late = { host: Player, guest: Player, world: number, ends: number, came: boolean, calm: number? }
local late: { Late } = {}
local door: { [Player]: number } = {} -- в какой мир хотел ехать тот, кто открыл приглашение Roblox
local linked: { [Player]: { [Player]: boolean } } = {} -- пришёл по приглашению: Roblox подтвердил, кто звал
-- Эти причины пройдут сами: зов подождёт. Остальные это отказ.
local SOON = { New = true, Racing = true, Dueling = true, Training = true, Hatching = true, Asked = true }

local function known(a: Player, b: Player): boolean
	return P.friends(a, b) or linked[a] ~= nil and linked[a][b] == true
end

---------------------------------------------------------------------------
-- Подарок за первую поездку
---------------------------------------------------------------------------
-- Запись в сохранении: 1 ехали вместе, 2 яйцо уже получено. Она навсегда, поэтому второй раз с тем же другом подарка нет.
local function row(player: Player): any
	local data = P.get(player)
	if not data then
		return nil
	end
	local pals = data.Pals
	local day = os.time() // 86400
	if pals.Day ~= day then
		pals.Day, pals.Got = day, 0
	end
	return pals
end
local function key(player: Player): string
	return tostring(Duels.id(player))
end
-- Можно ли записать этому игроку нового попутчика.
local function room(pals: any, id: string): boolean
	if pals.List[id] then
		return true
	end
	local n = 0
	for _ in pals.List do
		n += 1
	end
	return pals.Got < Rules.NEW and n < Rules.KEEP
end
local function note(player: Player, other: Player, value: number)
	local pals, id = row(player), key(other)
	if pals and room(pals, id) then
		if not pals.List[id] then
			pals.Got += 1
		end
		pals.List[id] = math.max(pals.List[id] or 0, value)
		P.changed(player)
	end
end

-- Ждёт ли этих двоих подарок: яйцо покатится наверняка, пока они его не довезут.
function Together.gift(a: Player, b: Player): boolean
	local mine, his = row(a), row(b)
	if not mine or not his or not known(a, b) then
		return false
	end
	local him, me = key(b), key(a)
	return mine.List[him] ~= 2 and his.List[me] ~= 2 and room(mine, him) and room(his, me)
end

---------------------------------------------------------------------------
-- Позвать
---------------------------------------------------------------------------
local function drop(call: Late)
	local i = table.find(late, call)
	if i then
		table.remove(late, i)
	end
end
local function keep(host: Player, guest: Player, world: number, came: boolean)
	local mine = 0
	for _, call in table.clone(late) do
		if call.host == host and call.guest == guest then
			drop(call)
			came = came or call.came
		elseif call.host == host then
			mine += 1
		end
	end
	if mine < Rules.CALLS then
		table.insert(late, { host = host, guest = guest, world = world, ends = Runs.now() + (if came then Rules.COME else Rules.LATE), came = came, calm = nil })
	end
end

-- Одно нажатие. Свободен: карточка у него уже на экране, wait: сколько ждём ответа. Занят: later, почему.
function Together.call(host: Player, guest: Player?, world: number): (string?, any)
	local code, wait = Duels.call(host, guest, world, true)
	if not code then
		return nil, { wait = wait }
	elseif guest and SOON[code] then
		keep(host, guest, world, false)
		return nil, { later = code }
	end
	return code, nil
end

-- Кого звали раньше и кто пришёл: как только оба свободны, карточка появляется сама.
function Together.tick()
	local now = Runs.now()
	for _, call in table.clone(late) do
		local host, guest = call.host, call.guest
		if now >= call.ends then
			drop(call)
			Push("Together.Off"):Fire(host, { kind = "late", name = guest.DisplayName })
		elseif not Duels.idle(host) or not Duels.idle(guest) then
			call.calm = nil
		elseif not call.calm then
			call.calm = now
		elseif now - call.calm >= Rules.CALM then
			drop(call)
			local code, wait = Duels.call(host, guest, call.world, true)
			if code then
				Push("Together.Off"):Fire(host, { kind = "late", name = guest.DisplayName })
			else
				Push("Together.Now"):Fire(host, { id = Duels.id(guest), name = guest.DisplayName, wait = wait, world = Duels.open(host, call.world, true) })
			end
		end
	end
end

---------------------------------------------------------------------------
-- Вошёл по приглашению
---------------------------------------------------------------------------
-- Чьё приглашение. sure: это сказал сам Roblox, а не строка, которую можно подделать.
local function inviter(player: Player): (number?, boolean)
	for i = 1, Rules.LOOK do
		local ok, data = pcall(Together.join, player)
		if ok and type(data) == "table" then
			local ref = tonumber(data.ReferredByPlayerId) or 0
			if ref ~= 0 then
				return ref, true
			end
			local id = Rules.parse(data.LaunchData)
			if id then
				return id, false
			end
		end
		if i < Rules.LOOK then
			Together.wait(1)
		end
	end
	return nil, false
end

function Together.arrive(player: Player)
	local id, sure = inviter(player)
	if not id then
		return
	end
	local data = P.get(player)
	for _ = 1, 30 do
		if data or not player.Parent then
			break
		end
		Together.wait(1)
		data = P.get(player)
	end
	local host = Duels.find(id)
	if not data or not player.Parent or host == player then
		return
	elseif not host or not P.get(host) then
		-- Пока он заходил, друг ушёл. Новичку об этом не говорим: у него впереди фильм.
		if data.Intro then
			Push("Together.Lost"):Fire(player)
		end
		return
	end
	if not sure then
		local ok, yes = pcall(P.isFriend, player, host)
		if not ok or not yes then
			return -- строку подделали: чужих по ней не зовём
		end
	end
	linked[player], linked[host] = linked[player] or {}, linked[host] or {}
	linked[player][host], linked[host][player] = true, true
	Stats.event(player, "Friend joined")
	keep(host, player, door[host] or #Zones.list, true) -- мира не выбирал: самый дальний открытый, это решит Duels.open
	Push("Together.Here"):Fire(player, { id = Duels.id(host), name = host.DisplayName, plot = host:GetAttribute("Plot"), busy = Duels.busy(host) ~= nil })
	Push("Together.Came"):Fire(host, { id = Duels.id(player), name = player.DisplayName, new = not data.Intro })
end

function Together.part(player: Player)
	for _, call in table.clone(late) do
		if call.host == player or call.guest == player then
			drop(call)
			local other = if call.host == player then call.guest else call.host
			if call.came or other == call.host then
				Push("Together.Off"):Fire(other, { kind = "left", name = player.DisplayName })
			end
		end
	end
	linked[player], door[player] = nil, nil
	for _, list in linked do
		list[player] = nil
	end
end

function Together.Init()
	for _, name in { "Together.Now", "Together.Wait", "Together.Off", "Together.Here", "Together.Came", "Together.Lost" } do
		Push(name)
	end
	Duels.gift, Duels.pal = Together.gift, known
	-- Уже едут вместе: отложенный зов между ними больше не нужен, иначе после заезда вышла бы лишняя карточка.
	Duels.sailed = function(crew: { Player })
		for _, call in table.clone(late) do
			if table.find(crew, call.host) and table.find(crew, call.guest) then
				drop(call)
			end
		end
	end
	HotEgg.sure = Together.gift
	HotEgg.done = function(a: Player, b: Player)
		if known(a, b) then
			note(a, b, 2)
			note(b, a, 2)
		end
	end
	Pairs.rode = function(driver: Player, guest: Player, far: number, secs: number)
		if Rules.real(far, secs) then
			Stats.event(guest, "Rode together")
			if known(driver, guest) then
				note(driver, guest, 1)
				note(guest, driver, 1)
			end
		end
	end
	Net.Handle("Together.Call", {
		rate = { burst = 4, perSecond = 0.5 },
		args = { T.integer(-1e6, 1e12), T.integer(1, #Zones.list) }, -- у игроков проверочного сервера номера отрицательные
		handler = function(player: Player, id: number, world: number)
			local code, data = Together.call(player, Duels.find(id), world)
			return if code then Net.fail(code) else Net.ok(data)
		end,
	})
	-- Открыл окно приглашения Roblox. Кого позвали, Roblox не говорит, поэтому это только счёт.
	Net.Listen("Together.Open", {
		rate = { burst = 2, perSecond = 0.1 },
		args = { T.integer(1, #Zones.list) },
		handler = function(player: Player, world: number)
			door[player] = world
			Stats.event(player, "Invite opened")
		end,
	})
	-- Почему слушаем дважды, написано в Runs.
	local function listen()
		Players.PlayerRemoving:Connect(Together.part)
	end
	listen()
	PlayerData.Loaded:Once(listen)
	Players.PlayerAdded:Connect(Together.arrive)
	for _, player in Players:GetPlayers() do
		task.spawn(Together.arrive, player)
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			Together.tick()
		end
	end)
end

return Together
