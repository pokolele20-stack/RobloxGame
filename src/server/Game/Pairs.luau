--!strict
-- Сани на двоих: каюр едет обычный заезд (Runs), пассажир видит его по той же ленте и кидается снежками.
-- Попадание засчитывает сервер, каюр вписывает его в свою ленту, и оба экрана получают один и тот же заезд.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Rules = require(Shared.Pair)
local Tape = require(Shared.Tape)
local Foe = require(Shared.Foe)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Currency = require(LF.Currency)
local P = require(script.Parent.Profile)
local Push = require(script.Parent.Push)
local Runs = require(script.Parent.Runs)
local Duels = require(script.Parent.Duels)
local HotEgg = require(script.Parent.HotEgg)

local T = Net.T
local Pairs = {}

type Pair = { driver: Player, guest: Player, built: number, ready: { [Player]: boolean }, on: boolean, hits: number, heads: number, last: number, saved: boolean, gone: boolean, egg: any, caught: number, given: boolean, foe: number } -- egg, caught, given: горячее яйцо (HotEgg). gone: уже не в санях, и ему заплачено. foe: на какую глыбу он уже ответил
local FILM = 14 -- через столько после прыжка пассажир свободен, даже если его экран об этом не сказал
local pairs: { [Player]: Pair } = {} -- по каюру и по пассажиру

local function free(pair: Pair)
	pairs[pair.driver], pairs[pair.guest] = nil, nil
	Runs.held[pair.guest] = nil
	pair.guest:SetAttribute("Running", false)
	pair.guest:SetAttribute("Rides", nil)
	pair.driver:SetAttribute("Pal", nil)
end

function Pairs.begin(driver: Player, guest: Player, world: number): boolean
	local r: any = Runs.start(driver, world, guest)
	if not r.ok then
		return false
	end
	local pair: Pair = { driver = driver, guest = guest, built = Runs.now(), ready = {}, on = false, hits = 0, heads = 0, last = 0, saved = false, gone = false, egg = nil, caught = 0, given = false, foe = 0 }
	local egg = HotEgg.offer(pair, r.data)
	pairs[driver], pairs[guest] = pair, pair
	Runs.held[guest] = true
	guest:SetAttribute("Running", true)
	guest:SetAttribute("Rides", Duels.id(driver))
	driver:SetAttribute("Pal", Duels.id(guest))
	Push("Pair.Start"):Fire(driver, { run = r.data, drive = true, id = Duels.id(guest), name = guest.DisplayName, egg = egg })
	Push("Pair.Start"):Fire(guest, { run = r.data, drive = false, id = Duels.id(driver), name = driver.DisplayName, team = driver:GetAttribute("Team"), sled = driver:GetAttribute("Sled"), egg = egg })
	return true
end

-- Пассажир летит на хранителя: каюр едет дальше один, а друг свободен, когда досмотрит свой полёт.
local function away(pair: Pair)
	pair.gone = true
	task.delay(FILM, function()
		if pairs[pair.guest] == pair then
			free(pair)
		end
	end)
end

-- Пассажиру платят за те же метры, но не дороже, чем в мире, до которого он доезжал сам, и тем больше, чем чаще он попадал.
local function pay(pair: Pair, s: any)
	local guest = pair.guest
	local data = P.get(guest)
	if not data then
		return
	end
	local far = math.floor(s.d)
	local most = Zones.list[Zones.indexAt(data.Best)].coin
	local coins = 0
	if pair.on and far - s.from >= 100 then
		local _, got = Currency.Earn(guest, "Coins", math.floor(Balance.distanceCoins(far, s.from, most) * (if pair.saved then Rules.SAVED else Rules.share(pair.hits))), "pair")
		coins = got
		P.changed(guest)
	end
	Push("Pair.End"):Fire(guest, { coins = coins, distance = far, hits = pair.hits, heads = pair.heads, name = pair.driver.DisplayName, gate = s.done, saved = pair.saved, gone = pair.gone })
end

-- Заезд каюра кончился.
local function closed(driver: Player, run: any)
	local pair = pairs[driver]
	if not pair or pair.driver ~= driver then
		return
	end
	free(pair)
	if not pair.gone then
		pay(pair, run.sim)
	end
end
-- Друга в санях нет: глыб больше не кидают.
local function alone(driver: Player)
	if Runs.help(driver, Foe.ALONE) then
		Push("Pair.Help"):Fire(driver, Foe.ALONE)
	end
end
-- Пассажир прыгнул на хранителя, который поймал сани. Ему платят сразу.
local function save(pair: Pair)
	if pair.on and not pair.gone and pair.hits >= Rules.NEED and Runs.save(pair.driver) then
		pair.saved = true
		away(pair)
		Push("Pair.Save"):Fire(pair.driver)
		Push("Pair.Save"):Fire(pair.guest)
		pay(pair, Runs.sim(pair.driver))
		HotEgg.alone(pair)
		alone(pair.driver)
	end
end
-- Пассажир выходит сам: на ходу прыгает на хранителя, и тот чуть отстаёт. Второй такой запрос значит, что он досмотрел свой полёт.
-- lost: игрок ушёл из игры. Возвращает, будет ли прыжок.
local function leave(guest: Player, lost: boolean?): boolean
	local pair = pairs[guest]
	if not pair or pair.guest ~= guest then
		return false
	elseif pair.gone then
		free(pair)
		return false
	end
	local s = Runs.sim(pair.driver)
	local leap = pair.on and not lost and Runs.help(pair.driver, 4)
	if leap then
		away(pair)
	else
		free(pair)
		HotEgg.alone(pair)
	end
	Push("Pair.Off"):Fire(pair.driver, leap)
	if pair.on and not leap then
		alone(pair.driver)
	end
	if pair.on then
		pay(pair, s)
	else
		Runs.leave(pair.driver) -- заезд не начался: каюр тоже остаётся в лагере
	end
	return leap
end

local function go(pair: Pair)
	pair.on = true
	Runs.go(pair.driver)
	local at = Workspace:GetServerTimeNow() + Rules.LEAD_IN
	Push("Pair.Go"):Fire(pair.driver, at)
	Push("Pair.Go"):Fire(pair.guest, at)
end

function Pairs.tick()
	for player, pair in table.clone(pairs) do
		if player == pair.driver and not pair.on and Runs.now() - pair.built > Rules.READY then
			-- Кто-то так и не загрузился: заезд не начался, оба остаются в лагере.
			Runs.leave(pair.driver)
			Push("Pair.Off"):Fire(pair.driver)
		end
	end
end

function Pairs.Init()
	Duels.ride = Pairs.begin
	for _, name in { "Pair.Start", "Pair.Go", "Pair.Tape", "Pair.Thrown", "Pair.Help", "Pair.Called", "Pair.Off", "Pair.End", "Pair.Save", "Pair.Pet" } do
		Push(name)
	end
	Runs.Closed:Connect(closed)
	Runs.Called:Connect(function(driver: Player)
		local pair = pairs[driver]
		if pair and pair.driver == driver then
			Push("Pair.Called"):Fire(pair.guest)
		end
	end)
	Net.Listen("Pair.Ready", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local pair = pairs[player]
			if pair and not pair.on then
				pair.ready[player] = true
				if pair.ready[pair.driver] and pair.ready[pair.guest] then
					go(pair)
				end
			end
		end,
	})
	-- Лента каюра мелкими кусками: дальше идёт только то, что прошло проверку.
	Net.Listen("Pair.Drive", {
		rate = { burst = 250, perSecond = 16 },
		args = { T.integer(1, 1e5), Tape.valid },
		handler = function(player: Player, part: number, b: buffer)
			local pair = pairs[player]
			if Runs.feed(player, part, b) and pair and pair.driver == player then
				Push("Pair.Tape"):Fire(pair.guest, part, b)
				if not pair.gone then
					HotEgg.check(pair)
				end
			end
		end,
	})
	-- Замах и бросок: каюр видит их сразу. kind: 0 мимо, 1 в хранителя, 2 ему в морду, 3 в дикого зверя, 4 мимо него; x и y: куда целился мимо середины, в долях его роста.
	Net.Listen("Pair.Throw", {
		rate = { burst = 5, perSecond = 2.5 },
		args = { T.integer(0, 4), T.number(-4, 4), T.number(-4, 4) },
		handler = function(player: Player, kind: number, x: number, y: number)
			local pair = pairs[player]
			if pair and pair.guest == player and not pair.gone then
				Push("Pair.Thrown"):Fire(pair.driver, kind, x, y)
			end
		end,
	})
	Net.Listen("Pair.Hit", {
		rate = { burst = 4, perSecond = 1 / Rules.COOL + 0.2 },
		args = { T.integer(1, 3) },
		handler = function(player: Player, kind: number)
			local pair = pairs[player]
			local now = Runs.now()
			local s = pair and Runs.sim(pair.driver)
			if s and s.egg3 and s.egg3.mode ~= "roll" then
				return -- руки заняты яйцом
			end
			if not pair or pair.guest ~= player or pair.gone or now - pair.last < Rules.COOL * 0.6 or not Runs.help(pair.driver, kind) then
				return
			end
			pair.last = now
			pair.hits += 1
			pair.heads += if kind == 2 then 1 else 0
			Push("Pair.Help"):Fire(pair.driver, kind)
		end,
	})
	-- Горячее яйцо подлетело: друг поймал его или упустил.
	Net.Listen("Pair.Egg", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.boolean },
		handler = function(player: Player, ok: boolean)
			local pair = pairs[player]
			if pair and pair.guest == player and not pair.gone then
				HotEgg.hand(pair, ok)
			end
		end,
	})
	-- Отбил глыбу: 7 вбок, 8 в морду. Она должна лететь и у сервера, на каждую верим одному ответу. Вовремя ли он дошёл, решает лента каюра.
	Net.Listen("Pair.Bat", {
		rate = { burst = 2, perSecond = 0.5 },
		args = { T.integer(Foe.SIDE, Foe.FACE) },
		handler = function(player: Player, kind: number)
			local pair = pairs[player]
			local s = pair and Runs.sim(pair.driver)
			local f = s and s.foe
			if not pair or not f or pair.guest ~= player or pair.gone or pair.foe == f.id or not Foe.open(f) or not Runs.help(pair.driver, kind) then
				return
			end
			pair.foe = f.id
			pair.hits += 1
			Push("Pair.Help"):Fire(pair.driver, kind)
		end,
	})
	Net.Listen("Pair.Jump", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local pair = pairs[player]
			if pair and pair.guest == player then
				save(pair)
			end
		end,
	})
	Net.Handle("Pair.Leave", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			return Net.ok(leave(player))
		end,
	})
	-- Почему слушаем дважды, написано в Runs. Уход каюра закрывает заезд, а тот сам отпускает пассажира.
	local function listen()
		Players.PlayerRemoving:Connect(function(player: Player)
			leave(player, true)
		end)
	end
	listen()
	PlayerData.Loaded:Once(listen)
	task.spawn(function()
		while true do
			task.wait(0.5)
			Pairs.tick()
		end
	end)
end

return Pairs
