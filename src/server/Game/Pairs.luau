--!strict
-- Сани на двоих: каюр едет обычный заезд (Runs), пассажир видит его по той же ленте и кидается снежками.
-- Попадание засчитывает сервер, каюр вписывает его в свою ленту, и оба экрана получают один и тот же заезд.
-- На горке они могут поменяться местами. driver это всегда хозяин саней: заезд, рекорд и монеты его. Рулит и пишет ленту wheel. Подробно в docs/swap.md.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Pair)
local Tape = require(Shared.Tape)
local Foe = require(Shared.Foe)
local Tow = require(Shared.Tow)
local Hills = require(Shared.Hills)
local Sim = require(Shared.Sim)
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
local Tows = require(script.Parent.Tows)

local T = Net.T
local Pairs = {
	-- Поездка кончилась: сколько проехали от старта и сколько секунд. Ставит Together.
	rode = nil :: ((driver: Player, guest: Player, far: number, secs: number) -> ())?,
}

type Pair = { driver: Player, guest: Player, built: number, went: number, ready: { [Player]: boolean }, on: boolean, hits: number, heads: number, last: number, saved: boolean, gone: boolean, egg: any, caught: number, given: boolean, foe: number, -- egg, caught, given: горячее яйцо (HotEgg). gone: уже не в санях, и ему заплачено. foe: на какую глыбу друг уже ответил
	wheel: Player, own: number, heard: number, want: { [Player]: number }, deal: number?, tail: Player? } -- кто рулит, сколько раз попал хозяин, когда пришла лента, кто на какой горке просит поменяться и на какой уже решено. tail: третий, с кем тронулись
local QUIET, STUCK = 5, 60 -- столько секунд друг за рулём может молчать на ходу и столько, пока сани пойманы
local SCENE = 5 -- смена мест длится не дольше
local FILM = 14 -- через столько после прыжка пассажир свободен, даже если его экран об этом не сказал
local pairs: { [Player]: Pair } = {} -- по каюру и по пассажиру

local function free(pair: Pair)
	pairs[pair.driver], pairs[pair.guest] = nil, nil
	Runs.held[pair.guest], Runs.host[pair.guest] = nil, nil
	pair.guest:SetAttribute("Running", false)
	for _, who in { pair.guest, pair.driver } do
		who:SetAttribute("Rides", nil)
		who:SetAttribute("Pal", nil)
		who:SetAttribute("Ride", nil)
	end
end
local function rear(pair: Pair): Player
	return if pair.wheel == pair.driver then pair.guest else pair.driver
end
-- Кто где сидит, соседи узнают по атрибутам. Ride: за рулём чужих саней, чьих и каких.
local function seats(pair: Pair)
	local front, back, host = pair.wheel, rear(pair), pair.driver
	front:SetAttribute("Rides", nil)
	front:SetAttribute("Pal", Duels.id(back))
	front:SetAttribute("Ride", if front == host then nil else `{Duels.id(host)}|{host:GetAttribute("Team") or ""}|{host:GetAttribute("Sled") or "sled_start"}|{host:GetAttribute("Flair") or ""}`)
	back:SetAttribute("Pal", nil)
	back:SetAttribute("Ride", nil)
	back:SetAttribute("Rides", Duels.id(front))
end

-- tail: третий, на ватрушке за санями (Tows).
function Pairs.begin(driver: Player, guest: Player, world: number, tail: Player?): boolean
	local r: any = Runs.start(driver, world, guest)
	if not r.ok then
		return false
	end
	local pair: Pair = { driver = driver, guest = guest, built = Runs.now(), went = 0, ready = {}, on = false, hits = 0, heads = 0, last = 0, saved = false, gone = false, egg = nil, caught = 0, given = false, foe = 0, wheel = driver, own = 0, heard = 0, want = {}, deal = nil, tail = tail }
	local egg = HotEgg.offer(pair, r.data)
	pairs[driver], pairs[guest] = pair, pair
	Runs.held[guest], Runs.host[guest] = true, driver
	guest:SetAttribute("Running", true)
	seats(pair)
	local third = if tail then { id = Duels.id(tail), name = tail.DisplayName } else nil
	Push("Pair.Start"):Fire(driver, { run = r.data, drive = true, id = Duels.id(guest), name = guest.DisplayName, egg = egg, tow = third })
	local info = { run = r.data, drive = false, id = Duels.id(driver), name = driver.DisplayName, team = driver:GetAttribute("Team"), sled = driver:GetAttribute("Sled"), flair = driver:GetAttribute("Flair"), egg = egg, tow = third }
	Push("Pair.Start"):Fire(guest, info)
	if tail then
		Tows.begin(driver, tail)
		local his = table.clone(info) :: any
		his.rear, his.pal = Duels.id(guest), guest.DisplayName
		Push("Pair.Start"):Fire(tail, his)
	end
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
	if pair.on and Pairs.rode then
		Pairs.rode(pair.driver, guest, far - s.from, Runs.now() - pair.went)
	end
	local most = Zones.list[Zones.indexAt(data.Best)].coin
	local coins = 0
	if pair.on and far - s.from >= 100 then
		local _, got = Currency.Earn(guest, "Coins", math.floor(Sim.road(s, far, most) * (if pair.saved then Rules.SAVED else Rules.share(pair.hits))), "pair")
		coins = got
		P.changed(guest)
	end
	Push("Pair.End"):Fire(guest, { coins = coins, distance = far, hits = pair.hits, heads = pair.heads, name = pair.driver.DisplayName, gate = s.done, saved = pair.saved, gone = pair.gone })
end

-- За каюром никого нет: глыб больше не кидают, яйцо держать некому.
local function alone(driver: Player)
	if Runs.help(driver, Foe.ALONE) then
		Push("Pair.Help"):Fire(driver, Foe.ALONE)
	end
end
-- Хозяин вышел, пока рулил друг: тот едет дальше на его санях, а платят ему как пассажиру. leap: хозяин напоследок прыгнул на хранителя.
local function lend(pair: Pair, run: any, leap: boolean): boolean
	local guest = pair.guest
	local ride = guest:GetAttribute("Ride")
	local part = Runs.lend(pair.driver, run, guest, function(s)
		pay(pair, s)
	end)
	if not part then
		return false
	end
	free(pair)
	guest:SetAttribute("Running", true)
	guest:SetAttribute("Ride", ride)
	if not run then
		pair.driver:SetAttribute("Rides", Duels.id(guest)) -- до конца своего полёта он числится в этих санях: иначе соседи и он сам видят вторые такие же
	end
	Push("Pair.Off"):Fire(guest, leap)
	Push("Pair.Wheel"):Fire(guest, part)
	alone(guest)
	return true
end

-- Заезд каюра кончился.
local function closed(driver: Player, run: any)
	driver:SetAttribute("Ride", nil)
	local pair = pairs[driver]
	if not pair and not Tows.tailed(driver) then
		driver:SetAttribute("Rides", nil) -- отдал сани и досмотрел свой полёт (lend)
	end
	if not pair or pair.driver ~= driver then
		return
	end
	if pair.on and pair.wheel == pair.guest and not run.ending and lend(pair, run, false) then
		return
	end
	free(pair)
	if not pair.gone then
		pay(pair, run.sim)
	end
end
-- Пассажир прыгнул на хранителя, который поймал сани. Ему платят сразу.
local function save(pair: Pair)
	if pair.on and pair.wheel == pair.guest then
		-- Прыгает хозяин: его заезд кончается здесь, итог он заберёт сам (Run.Finish).
		if pair.hits + pair.own >= Rules.NEED and Runs.save(pair.driver) then
			Push("Pair.Save"):Fire(pair.driver)
			Push("Pair.Save"):Fire(pair.guest)
			Tows.push(pair.driver, "Pair.Save")
			lend(pair, nil, true)
		end
	elseif pair.on and not pair.gone and pair.hits + pair.own >= Rules.NEED and Runs.save(pair.driver) then
		pair.saved = true
		away(pair)
		Push("Pair.Save"):Fire(pair.driver)
		Push("Pair.Save"):Fire(pair.guest)
		Tows.push(pair.driver, "Pair.Save")
		pay(pair, Runs.sim(pair.driver))
		alone(pair.driver)
	end
end
-- Пассажир выходит сам: на ходу прыгает на хранителя, и тот чуть отстаёт. Второй такой запрос значит, что он досмотрел свой полёт.
-- lost: игрок ушёл из игры. Возвращает, будет ли прыжок.
local function leave(guest: Player, lost: boolean?): boolean
	local pair = pairs[guest]
	if pair and pair.on and guest == pair.driver and pair.wheel == pair.guest then
		local leap = not lost and Runs.help(guest, 4)
		if lend(pair, nil, leap) then
			return leap
		end
		-- Заезд уже кончился сам, доигрывать нечего.
		free(pair)
		pay(pair, Runs.sim(guest))
		return false
	elseif not pair or pair.guest ~= guest then
		return false
	elseif pair.gone then
		free(pair)
		return false
	end
	local s = Runs.sim(pair.driver)
	if pair.on and pair.wheel == guest then
		-- Друг бросил поводья: их подхватывает хозяин.
		free(pair)
		Runs.turn(pair.driver, nil)
		Push("Pair.Off"):Fire(pair.driver, false)
		Push("Pair.Wheel"):Fire(pair.driver, Runs.swap(pair.driver, true))
		alone(pair.driver)
		pay(pair, s)
		return false
	end
	local leap = pair.on and not lost and Runs.help(pair.driver, 4)
	if leap then
		away(pair)
	else
		free(pair)
	end
	Push("Pair.Off"):Fire(pair.driver, leap)
	if pair.on then
		Tows.push(pair.driver, "Pair.Off", leap)
	end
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

-- Кто-то из двоих просит поменяться местами. Попросили оба, и до обрыва ещё есть время: каюр получает право вписать обмен в ленту.
local function swap(player: Player)
	local pair = pairs[player]
	local s = if pair and pair.on and not pair.gone then Runs.sim(pair.driver) else nil
	-- Каюр на своём экране чуть впереди серверной копии: он мог уже въехать на горку.
	local hill = if s then Hills.over(s.d, s.d + s.v * 0.7) else nil
	if not pair or not s or not hill or s.d > hill.crest or s.lesson or s.wild or s.giant or s.foe or s.egg3 or s.caught or s.swap or pair.deal == hill.id or Tows.tail(pair.driver) then
		return
	end
	pair.want[player] = hill.id
	if pair.want[pair.driver] == hill.id and pair.want[pair.guest] == hill.id then
		pair.deal = hill.id
		Runs.swap(pair.driver)
		Push("Pair.Swap"):Fire(pair.driver, true)
		Push("Pair.Swap"):Fire(pair.guest, true)
	else
		Push("Pair.Swap"):Fire(if player == pair.driver then pair.guest else pair.driver, false)
	end
end
-- Решено ли меняться: с этой секунды и до земли снежки не в счёт, вписать их в ленту уже некому.
local function busy(pair: Pair): boolean
	local s = Runs.sim(pair.driver)
	local hill = if s and pair.deal then Hills.list[pair.deal] else nil
	return hill ~= nil and s ~= nil and (s.swap ~= nil or s.d < hill.lip)
end
-- Упряжка коснулась земли: ленту теперь пишет другой.
local function hand(pair: Pair)
	pair.wheel = rear(pair)
	pair.heard = Runs.now() + SCENE
	pair.deal = nil
	Runs.turn(pair.driver, if pair.wheel == pair.guest then pair.guest else nil)
	seats(pair)
end

local function go(pair: Pair)
	pair.on, pair.went = true, Runs.now()
	Runs.go(pair.driver)
	local at = Workspace:GetServerTimeNow() + Rules.LEAD_IN
	Push("Pair.Go"):Fire(pair.driver, at)
	Push("Pair.Go"):Fire(pair.guest, at)
	Tows.push(pair.driver, "Pair.Go", at)
end
-- Оба на месте. Третьего ждём недолго: не загрузился, едут вдвоём.
local function set(pair: Pair)
	if not pair.ready[pair.driver] or not pair.ready[pair.guest] then
		return
	elseif Tows.ready(pair.driver) then
		go(pair)
	elseif Runs.now() - pair.built > Tow.WAIT then
		Tows.stop(pair.driver, true)
		go(pair)
	end
end

function Pairs.tick()
	for player, pair in table.clone(pairs) do
		if player == pair.driver and not pair.on and Runs.now() - pair.built > Rules.READY then
			-- Кто-то так и не загрузился: заезд не начался, оба остаются в лагере.
			Runs.leave(pair.driver)
			Push("Pair.Off"):Fire(pair.driver)
		elseif player == pair.driver and not pair.on then
			set(pair)
		elseif player == pair.guest and pair.on and pair.wheel == player then
			local s = Runs.sim(pair.driver)
			if s and not (s.done or s.quit) and Runs.now() - pair.heard > (if s.caught then STUCK else QUIET) then
				leave(player, true) -- у друга пропала связь: хозяин не ждёт
			end
		end
	end
end

function Pairs.Init()
	Duels.ride = Pairs.begin
	Tows.crew = function(driver: Player): { Player }
		local pair = pairs[driver]
		return if pair and not pair.gone then { driver, pair.guest } else { driver }
	end
	Tows.boost = function(driver: Player, kind: number)
		local pair = pairs[driver]
		Push("Pair.Help"):Fire(if pair then pair.wheel else driver, kind)
	end
	Tows.off = HotEgg.untail
	for _, name in { "Pair.Start", "Pair.Go", "Pair.Tape", "Pair.Thrown", "Pair.Help", "Pair.Called", "Pair.Off", "Pair.End", "Pair.Save", "Pair.Swap", "Pair.Wheel", "Pair.Pet" } do
		Push(name)
	end
	Runs.Closed:Connect(closed)
	Runs.Called:Connect(function(driver: Player)
		local pair = pairs[driver]
		if pair and pair.driver == driver and not pair.gone then
			Push("Pair.Called"):Fire(pair.guest)
		end
		Tows.push(driver, "Pair.Called")
	end)
	Net.Listen("Pair.Ready", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local pair = pairs[player]
			if pair and not pair.on then
				pair.ready[player] = true
				set(pair)
			elseif not pair then
				local driver = Tows.arrived(player)
				if driver and pairs[driver] and not pairs[driver].on then
					set(pairs[driver])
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
			if not pair then
				local good = Runs.feed(player, part, b)
				if good then
					Tows.push(player, "Pair.Tape", part, good) -- друг сошёл, а третий ещё едет
					HotEgg.alone(player)
				end
				return
			elseif pair.wheel ~= player then
				return -- поводья уже не у него
			end
			local s = Runs.sim(pair.driver)
			local hands = if s then s.hands else 0
			local good, foul = Runs.feed(pair.driver, part, b)
			if good then
				pair.heard = math.max(pair.heard, Runs.now())
				Push("Pair.Tape"):Fire(rear(pair), part, good)
				Tows.push(pair.driver, "Pair.Tape", part, good)
			end
			if foul then
				leave(player, true)
				return
			end
			if s and s.hands ~= hands and not pair.gone then
				hand(pair)
			end
			if good and not pair.gone then
				HotEgg.check(pair)
			elseif good then
				HotEgg.alone(pair.driver)
			end
		end,
	})
	-- Замах и бросок: каюр видит их сразу. kind: 0 мимо, 1 в хранителя, 2 ему в морду, 3 в дикого зверя, 4 мимо него; x и y: куда целился мимо середины, в долях его роста.
	Net.Listen("Pair.Throw", {
		rate = { burst = 5, perSecond = 2.5 },
		args = { T.integer(0, 4), T.number(-4, 4), T.number(-4, 4) },
		handler = function(player: Player, kind: number, x: number, y: number)
			local pair = pairs[player]
			if pair and rear(pair) == player and not pair.gone then
				Push("Pair.Thrown"):Fire(pair.wheel, kind, x, y)
				Tows.push(pair.driver, "Pair.Thrown", kind, x, y)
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
			if s and s.egg3 and s.egg3.mode ~= "roll" and not s.egg3.spec.tow then
				return -- руки заняты яйцом
			end
			if not pair or rear(pair) ~= player or pair.gone or now - pair.last < Rules.COOL * 0.6 or busy(pair) or not Runs.help(pair.driver, kind) then
				return
			end
			pair.last = now
			if player == pair.guest then
				pair.hits += 1
				pair.heads += if kind == 2 then 1 else 0
			else
				pair.own += 1 -- хозяину за снежки не платят, но прыгнуть на хранителя они дают
			end
			Push("Pair.Help"):Fire(pair.wheel, kind)
		end,
	})
	-- Горячее яйцо подлетело: друг поймал его или упустил. Втроём отвечает третий.
	Net.Listen("Pair.Egg", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.boolean },
		handler = function(player: Player, ok: boolean)
			local pair = pairs[player]
			if Tows.tailed(player) then
				HotEgg.third(player, Runs.host[player], ok)
			elseif pair and rear(pair) == player and not pair.gone and not (pair.egg and pair.egg.tow) then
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
			if not pair or not f or rear(pair) ~= player or pair.gone or pair.foe == f.id or not Foe.open(f) or not Runs.help(pair.driver, kind) then
				return
			end
			pair.foe = f.id
			if player == pair.guest then
				pair.hits += 1
			else
				pair.own += 1
			end
			Push("Pair.Help"):Fire(pair.wheel, kind)
		end,
	})
	Net.Listen("Pair.Jump", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local pair = pairs[player]
			if pair and rear(pair) == player then
				save(pair)
			end
		end,
	})
	Net.Listen("Pair.Ask", { rate = { burst = 3, perSecond = 1 }, args = {}, handler = swap })
	Net.Handle("Pair.Leave", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			if Tows.tailed(player) then
				Tows.leave(player)
				return Net.ok(false)
			end
			return Net.ok(leave(player))
		end,
	})
	-- Почему слушаем дважды, написано в Runs. Уход каюра закрывает заезд, а тот сам отпускает пассажира или отдаёт ему сани.
	local function listen()
		Players.PlayerRemoving:Connect(function(player: Player)
			leave(player, true)
			Tows.leave(player)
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
