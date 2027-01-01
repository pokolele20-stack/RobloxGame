--!strict
-- Третий на ватрушке за санями. Живёт отдельно от пары (Pairs): друг может сойти, а третий доедет с каюром.
-- Дорогу он видит по той же ленте, а сам правит только своей ватрушкой. Засчитывает его монеты сервер.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Tow)
local Pair = require(Shared.Pair)
local Sim = require(Shared.Sim)
local Track = require(Shared.Track)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Currency = require(ServerScriptService:WaitForChild("LihFolk").Currency)
local P = require(script.Parent.Profile)
local Push = require(script.Parent.Push)
local Runs = require(script.Parent.Runs)
local Duels = require(script.Parent.Duels)

local T = Net.T
type Tow = { driver: Player, tail: Player, ready: boolean, on: boolean, coins: number, got: { [number]: boolean }, charge: number, last: number, went: number, seen: { { d: number, lead: number } } } -- charge: монеты на подсечку, went: когда тронулись, seen: где хранитель был за последние секунды: третий видит его с опозданием
local Tows = {
	-- Кто сидит в санях этого каюра и кому сказать о прибавке к рывку. Ставит Pairs.
	crew = function(driver: Player): { Player }
		return { driver }
	end,
	boost = function(driver: Player, kind: number) end,
	off = function(driver: Player, on: boolean) end, -- третьего больше нет, on: уже ехали. Ставит Pairs
	rode = nil :: ((driver: Player, tail: Player, far: number, secs: number) -> ())?, -- третий доехал. Ставит Post
}
local tows: { [Player]: Tow } = {} -- по каюру и по третьему

local function mine(tail: Player): Tow?
	local tow = tows[tail]
	return if tow and tow.tail == tail then tow else nil
end
local function his(driver: Player): Tow?
	local tow = tows[driver]
	return if tow and tow.driver == driver then tow else nil
end
function Tows.tail(driver: Player): Player?
	local tow = his(driver)
	return tow and tow.tail
end
function Tows.tailed(player: Player): boolean
	return mine(player) ~= nil
end
function Tows.begin(driver: Player, tail: Player)
	local tow: Tow = { driver = driver, tail = tail, ready = false, on = false, coins = 0, got = {}, charge = 0, last = 0, went = 0, seen = {} }
	tows[driver], tows[tail] = tow, tow
	Runs.held[tail], Runs.host[tail] = true, driver
	tail:SetAttribute("Running", true)
	tail:SetAttribute("Rides", Duels.id(driver))
end
local function free(tow: Tow)
	tows[tow.driver], tows[tow.tail] = nil, nil
	Runs.held[tow.tail], Runs.host[tow.tail] = nil, nil
	tow.tail:SetAttribute("Running", false)
	tow.tail:SetAttribute("Rides", nil)
end
-- Третьему уходит то же, что другу в санях.
function Tows.push(driver: Player, name: string, ...: any)
	local tow = his(driver)
	if tow then
		if name == "Pair.Go" and not tow.on then
			tow.on, tow.went = true, Runs.now()
		end
		local s = if name == "Pair.Tape" then Runs.sim(driver) else nil
		if s then
			table.insert(tow.seen, { d = s.d, lead = s.lead })
			if #tow.seen > 60 then
				table.remove(tow.seen, 1)
			end
		end
		Push(name):Fire(tow.tail, ...)
	end
end
-- Тем, кто в санях.
local function tell(tow: Tow, name: string, ...: any)
	for _, player in Tows.crew(tow.driver) do
		Push(name):Fire(player, ...)
	end
end
-- Можно ли ехать: третий загрузил дорогу, или его нет.
function Tows.ready(driver: Player): boolean
	local tow = his(driver)
	return tow == nil or tow.ready
end
function Tows.arrived(tail: Player): Player?
	local tow = mine(tail)
	if tow then
		tow.ready = true
		return tow.driver
	end
	return nil
end

-- За метры платят как другу в санях, а долю поднимают монеты с дороги.
local function pay(tow: Tow, s: Sim.State)
	local data = P.get(tow.tail)
	if not data then
		return
	end
	local far, coins = math.floor(s.d), 0
	if Tows.rode then
		Tows.rode(tow.driver, tow.tail, far - s.from, Runs.now() - tow.went)
	end
	if far - s.from >= 100 then
		local most = Zones.list[Zones.indexAt(data.Best)].coin
		local _, got = Currency.Earn(tow.tail, "Coins", math.floor(Sim.road(s, far, most) * Pair.share(tow.coins // Rules.SHARE)), "pair")
		coins = got
		P.changed(tow.tail)
	end
	Push("Pair.End"):Fire(tow.tail, { coins = coins, distance = far, hits = 0, heads = 0, grabs = tow.coins, name = tow.driver.DisplayName, gate = s.done })
end
-- До старта: третьего с нами нет. tell: сказать и тем, кто в санях.
function Tows.stop(driver: Player, others: boolean?)
	local tow = his(driver)
	if tow then
		if others then
			tell(tow, "Tow.Off")
		end
		free(tow)
		Tows.off(driver, false)
		Push("Pair.Off"):Fire(tow.tail)
	end
end
-- Третий сошёл сам или пропал.
function Tows.leave(player: Player)
	local tow = mine(player)
	if not tow then
		return
	end
	local s = Runs.sim(tow.driver)
	tell(tow, "Tow.Off")
	free(tow)
	Tows.off(tow.driver, tow.on)
	if tow.on and s then
		pay(tow, s)
	end
end

-- Монета, до которой он мог дотянуться.
local function coin(s: Sim.State, id: number): boolean
	local index = id // 1000
	if index < 0 or (index + 1) * Track.CHUNK < s.d - Rules.BACK or index * Track.CHUNK > s.d + Rules.FRONT then
		return false
	end
	for _, item in Sim.chunk(s, index) do
		if item.id == id then
			return item.kind == "coin" and item.d > s.d - Rules.BACK and item.d < s.d + Rules.FRONT
		end
	end
	return false
end

-- Отставание хранителя в тот миг, который третий видел на экране, когда сани были в d.
local function seen(tow: Tow, d: number): number?
	local list = tow.seen
	for i = #list, 2, -1 do
		local a, b = list[i - 1], list[i]
		if a.d <= d and d <= b.d then
			return a.lead + (b.lead - a.lead) * (d - a.d) / math.max(0.01, b.d - a.d)
		end
	end
	return nil
end
-- Подсечка: поймал лапы, минус целый заряд. Рано или поздно: хранитель перешагнул, половина осталась.
local function trip(tow: Tow, d: number)
	local s = Runs.sim(tow.driver)
	local lead = seen(tow, d)
	if not tow.on or not s or not lead or tow.charge < Rules.NEED or Runs.now() - tow.last < Rules.COOL * 0.8 or lead > Rules.SEEN + 4 or not Rules.open(s) then
		Push("Tow.Tripped"):Fire(tow.tail, false, tow.charge)
		return
	end
	local hit = Rules.catches(lead) and Runs.help(tow.driver, Sim.TRIP)
	tow.last = Runs.now()
	tow.charge -= if hit then Rules.NEED else Rules.NEED // 2
	Push("Tow.Tripped"):Fire(tow.tail, hit, tow.charge)
	tell(tow, "Tow.Tripped", hit)
	if hit then
		Tows.boost(tow.driver, Sim.TRIP)
	end
end

function Tows.Init()
	for _, name in { "Tow.Off", "Tow.At", "Tow.Tripped" } do
		Push(name)
	end
	Runs.Closed:Connect(function(driver: Player, run: any)
		local tow = his(driver)
		if not tow then
			return
		elseif tow.on then
			free(tow)
			pay(tow, run.sim)
		else
			Tows.stop(driver)
		end
	end)
	-- Куда правит третий: полоса от -1 до 1. Каюр и друг видят его ватрушку там же.
	Net.Listen("Tow.Lane", {
		rate = { burst = 6, perSecond = 6 },
		args = { T.integer(-1, 1) },
		handler = function(player: Player, lane: number)
			local tow = mine(player)
			if tow then
				tell(tow, "Tow.At", lane)
			end
		end,
	})
	Net.Listen("Tow.Trip", {
		rate = { burst = 2, perSecond = 0.5 },
		args = { T.number(0, 1e6) },
		handler = function(player: Player, d: number)
			local tow = mine(player)
			if tow then
				trip(tow, d)
			end
		end,
	})
	Net.Listen("Tow.Coin", {
		rate = { burst = 14, perSecond = 12 },
		args = { T.integer(0, 1e9) },
		handler = function(player: Player, id: number)
			local tow = mine(player)
			local s = if tow and tow.on then Runs.sim(tow.driver) else nil
			if not tow or not s or tow.got[id] or s.taken[id] or s.caught or not coin(s, id) then
				return
			end
			tow.got[id] = true
			tow.coins += 1
			tow.charge = math.min(Rules.NEED * Rules.SPARE, tow.charge + 1)
			if tow.coins % Rules.PUSH == 0 and Runs.help(tow.driver, Sim.TOW) then
				Tows.boost(tow.driver, Sim.TOW)
			end
		end,
	})
end
return Tows
