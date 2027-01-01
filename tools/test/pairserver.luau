-- Сани на двоих на сервере: приглашение, заезд, броски, оплата, выходы. bash tools/roblox/run_luau.sh tools/test/pairserver.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, inbox = {}, {}
local made = {} -- имя канала одно на всю игру, как и в настоящей Net
Net.Handle = function(name, spec) assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true calls[name] = spec end
Net.Listen = Net.Handle
Net.Push = function(name)
	assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true
	return { Fire = function(_, p, ...) inbox[p] = inbox[p] or {} table.insert(inbox[p], { name, ... }) end, FireAll = function() end }
end
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
local PlayerData, Leaderboard, Watch = require(LF.PlayerData), require(LF.Leaderboard), require(G.Watch)
local slices, board, clock = {}, {}, 0
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
Leaderboard.Add = function(p, id, n) board[id] = board[id] or {} board[id][p] = (board[id][p] or 0) + n end
Watch.now, Watch.log, Watch.kick, Watch.ban = function() return clock end, function() end, function() end, function() end
Watch.Init()
require(LF.Currency).Init(Config.Currency)
require(LF.Inventory).Init(Config.Inventory)
local Receipts = require(LF.Receipts) Receipts.SetCustomGrant = function() end Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)
require(LF.Shop).OwnsPass = function() return false end
Config.Leaderboard.boards.Best.source, Config.Leaderboard.boards.Rebirths.source = function() return 0 end, function() return 0 end
Leaderboard.Init(Config.Leaderboard)
require(LF.Codes).Init(Secrets.Codes)
require(LF.DailyRewards).Init(Config.Daily)
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Drill", "Duels", "Pairs", "Snow", "Events", "Store", "Journey", "Merchant", "Admin" } do require(G[n]).Init() end

local P, Runs, Duels, Drill, Pets = require(G.Profile), require(G.Runs), require(G.Duels), require(G.Drill), require(G.Pets)
local Rules, Sim, Tape, Save, Cur = require(RS.Shared.Duel), require(RS.Shared.Sim), require(RS.Shared.Tape), require(G.Save), require(LF.Currency)
local people, ids = {}, {}
PlayerData.Get = function(p) return people[p] end
PlayerData.MarkDirty = function() end
local function newbie(name, id, speed)
	local p = Instance.new("Folder") p.Name = name
	local shown = Instance.new("StringValue") shown.Name = "DisplayName" shown.Parent = p
	for _, part in { "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = part v.Parent = p end
	local profile = { Data = {}, State = "active" }
	for n, f in slices do profile.Data[n] = f() end
	people[p], ids[p] = profile, id
	local d = profile.Data.Game
	d.Intro, d.Speed = true, speed
	P.starter(p, d)
	return p, d
end
local a, da = newbie("А", 1, 1e6) -- доехал до третьего мира
da.Best = require(RS.Shared.Zones).list[3].start + 10
local b, db = newbie("Б", 2, 100)
local c, dc = newbie("В", 3, 100)
Duels.id = function(p) return ids[p] end
Duels.find = function(id) for p, i in ids do if i == id and people[p] then return p end end return nil end
local now, signals = 0, {}
Runs.now = function() return now end
Runs.Suspect:Connect(function(_, kind) signals[kind] = (signals[kind] or 0) + 1 end)
local Pairs, PairRules, Foe = require(G.Pairs), require(RS.Shared.Pair), require(RS.Shared.Foe)
local Hot, Egg3 = require(G.HotEgg), require(RS.Shared.Egg3)
Hot.CHANCE = 0 -- до своей проверки внизу яйца не катятся
local function count(p, name, kind) local n = 0 for _, m in inbox[p] or {} do if m[1] == name and (not kind or m[2] and m[2].kind == kind) then n += 1 end end return n end
local function call(p, name, ...)
	local spec = calls[name] clock += 1
	for i, v in spec.args do if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end end
	local ok, r = pcall(spec.handler, p, ...)
	return if ok then r or { ok = true } else { ok = false, code = "ERROR " .. tostring(r) }
end
local function last(p, name) for i = #(inbox[p] or {}), 1, -1 do if inbox[p][i][1] == name then return inbox[p][i][2], i end end return nil end
local function wipe() table.clear(inbox) table.clear(signals) end
local function pass(secs) now += secs Duels.tick() Pairs.tick() end

-- Каюр едет secs секунд. each: что делает пассажир каждый кадр (руль каюра в третьем аргументе), вернёт число: каюр пишет в ленту попадание, «quit»: спрыгнул сам. bad: испортить ленту.
local sentAll = 1
local function ride(secs, each, bad)
	local start = last(a, "Pair.Start").run
	local s = Sim.new(start.seed, start.stats, start.intro, start.done, start.home, start.open, start.calm, start.learn)
	Foe.begin(s)
	local reel, sent = Tape.new(), 0
	local input = { steer = 0, jump = false, nitro = false }
	local seen = 0
	for i = 1, secs * 60 do
		now += 1 / 60
		local cue = if each then each(i / 60, s, input) else nil
		for k = seen + 1, #(inbox[a] or {}) do if inbox[a][k][1] == "Pair.Help" then input.help = inbox[a][k][2] end end
		seen = #(inbox[a] or {})
		if s.caught or s.done or s.quit then break end
		if cue == "quit" then input.quit = true elseif cue then input.help = cue end
		local dt, eaten = Tape.write(reel, 1 / 60, if bad then 1 / 15 else 1 / 60, input) input.help = nil
		Tape.ride(s, dt, eaten)
		if Tape.full(reel, true) or s.caught or s.done or s.quit then local part, piece = Tape.cut(reel, s) sent += 1 calls["Pair.Drive"].handler(a, part, piece) end
	end
	sentAll = sent
	return s, sent
end
local function board2() pass(700) wipe() call(a, "Duel.Ask", 2, 1, true) return call(b, "Duel.Answer", true, 1) end

local r = call(a, "Duel.Ask", 2, 1, true) check("позвал в сани", r.ok, r.code)
check("карточка про сани", last(b, "Duel.Invite") and last(b, "Duel.Invite").ride == true)
r = call(b, "Duel.Answer", true, 1) check("согласился", r.ok, r.code)
local sa, sb = last(a, "Pair.Start"), last(b, "Pair.Start")
check("оба получили один заезд", sa and sb and sa.drive and not sb.drive and sa.run.seed == sb.run.seed and sa.id == 2 and sb.id == 1)
check("гонка не началась", last(a, "Duel.Start") == nil)
check("метки для соседей", b:GetAttribute("Rides") == 1 and a:GetAttribute("Pal") == 2 and b:GetAttribute("Running") == true)
do -- тренировка пассажира идёт наравне с хозяином
	local Progress, B2 = require(G.Progress), require(RS.Shared.Balance)
	local data = P.get(b)
	local was = data.Speed
	Progress.train(b, 1)
	local got = data.Speed - was
	check("пассажир тренируется как за рулём", math.abs(got - P.rate(b, data) * B2.RUN_TRAIN) < got * 0.01 + 0.01, got)
	-- К сильному садиться незачем: прибавка только от своих зверей.
	local host = P.get(a)
	local uid = P.addPet(host, "astral_leviathan", "rainbow")
	local team = host.Team
	host.Team, was = { uid }, data.Speed
	Progress.train(b, 1)
	check("сильный хозяин не разгоняет пассажира", math.abs(data.Speed - was - got) < got * 0.01 + 0.01, data.Speed - was)
	host.Team, host.Pets[uid] = team, nil
end
r = call(b, "Run.Start") check("пассажир свой заезд не начнёт", r.code == "Busy", r.code)
r = call(c, "Duel.Can", 2) check("пассажира не позвать", not r.ok, r.code)
r = call(c, "Duel.Can", 1) check("каюра не позвать", not r.ok, r.code)
call(b, "Pair.Hit", 2) check("до старта попаданий нет", count(a, "Pair.Help") == 0 or Runs.isRunning(a), count(a, "Pair.Help"))
call(a, "Pair.Ready") check("один готов: ждём", last(a, "Pair.Go") == nil)
call(b, "Pair.Ready") check("оба готовы: поехали", last(a, "Pair.Go") ~= nil and last(a, "Pair.Go") == last(b, "Pair.Go"))
now += 5 table.clear(signals)
local cash, had, best, runs = Cur.Get(a, "Coins"), Cur.Get(b, "Coins"), db.Best, db.Runs
local before = count(a, "Pair.Help")
local s, sent = ride(20, function(t) if math.floor(t / 0.7) ~= math.floor((t - 1 / 60) / 0.7) then call(b, "Pair.Throw", 1, 0.1, 0) call(b, "Pair.Hit", 1) end end)
check("броски дошли до каюра", count(a, "Pair.Thrown") > 10, count(a, "Pair.Thrown"))
local helped = count(a, "Pair.Help") - before
check("попадания засчитаны", helped > 10, helped)
check("лента дошла до пассажира", count(b, "Pair.Tape") == sent, `{count(b, "Pair.Tape")} из {sent}`)
r = call(a, "Run.Finish", sentAll, buffer.create(8))
local e = last(b, "Pair.End")
check("итог пассажиру: метры те же", e and e.distance == math.floor(s.d) and e.hits >= helped, e and `{e.distance} и {math.floor(s.d)}, попаданий {e.hits}`)
check("пассажиру заплатили", e and e.coins > 0 and Cur.Get(b, "Coins") - had == e.coins, e and `{e.coins}, каюру {Cur.Get(a, "Coins") - cash}`)
check("рекорд и заезды пассажира не тронуты", db.Best == best and db.Runs == runs)
check("сторож молчит", next(signals) == nil, next(signals))
check("оба свободны", b:GetAttribute("Rides") == nil and a:GetAttribute("Pal") == nil and b:GetAttribute("Running") == false and not Runs.isRunning(a) and not Runs.isRunning(b))
r = call(b, "Run.Start") check("пассажир снова может ехать сам", r.ok, r.code) now += 200 call(b, "Run.Finish", 1, buffer.create(8))
-- Частые попадания
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5
before = count(a, "Pair.Help") ride(5, function() call(b, "Pair.Hit", 2) end)
check("чаще, чем бросает рука, не засчитать", count(a, "Pair.Help") - before <= math.ceil(5 / (PairRules.COOL * 0.6)), count(a, "Pair.Help") - before)
before = count(a, "Pair.Help") call(c, "Pair.Hit", 2) call(a, "Pair.Hit", 2) check("попадает только пассажир", count(a, "Pair.Help") == before)
-- Пассажир вышел на ходу
Runs.leave(a) check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals) had = Cur.Get(b, "Coins")
local function at(t, x) return math.abs(t - x) < 1 / 120 end
s = ride(8.2, function(t) if at(t, 7) then r = call(b, "Pair.Leave") elseif at(t, 8) then return 4 end return nil end)
check("вышел на ходу: прыгает на хранителя, каюр едет дальше", r.ok and r.data == true and count(a, "Pair.Off") == 1 and last(a, "Pair.Off") == true and Runs.isRunning(a), r.code or r.data)
e = last(b, "Pair.End") check("прыгнувшему заплатили сразу", e and e.gone and e.coins > 0 and Cur.Get(b, "Coins") - had == e.coins, e and e.coins)
-- Последние кадры каюр ещё не прислал: за них отставание чуть израсходовано.
check("хранитель отстал одинаково у каюра и на сервере", s.aid > 0 and math.abs(Runs.sim(a).aid - s.aid - Sim.SHOVE * (s.t - Runs.sim(a).t)) < 0.01, `{s.aid} и {Runs.sim(a).aid}`)
check("сторож молчит", next(signals) == nil, next(signals))
check("пока летит, другой заезд не начнёт", call(b, "Run.Start").code == "Busy" and b:GetAttribute("Rides") == 1)
before = count(a, "Pair.Help") local thrown = count(a, "Pair.Thrown") now += 2 call(b, "Pair.Hit", 1) call(b, "Pair.Throw", 1, 0, 0) call(b, "Pair.Jump") check("в полёте не кидается и не спасает", count(a, "Pair.Help") == before and count(a, "Pair.Thrown") == thrown and count(a, "Pair.Save") == 0)
r = call(b, "Pair.Leave") check("досмотрел: свободен, второго прыжка нет", r.ok and not r.data and not b:GetAttribute("Rides") and b:GetAttribute("Running") == false and count(a, "Pair.Off") == 1 and Runs.isRunning(a))
r = call(b, "Pair.Leave") check("третий раз выходить неоткуда", not r.data and count(a, "Pair.Off") == 1 and count(b, "Pair.End") == 1)
call(a, "Run.Finish", sentAll, buffer.create(8)) check("второго итога вышедшему нет", count(b, "Pair.End") == 1 and Cur.Get(b, "Coins") - had == e.coins)
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals)
s = ride(7.2, function(t) if at(t, 7) then return 4 end return nil end) check("прыжка не было, а в ленте есть: не засчитан и виден сторожу", signals.help == 1 and Runs.sim(a).aid == 0 and s.aid > 0, Runs.sim(a).aid) Runs.leave(a)
-- Каюр спрыгнул сам
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals) had = Cur.Get(b, "Coins") cash = Cur.Get(a, "Coins")
s = ride(20, function(t) if at(t, 12) then return "quit" end return nil end)
check("каюр спрыгнул: лента кончилась там же", s.quit and Runs.sim(a).quit and not Runs.sim(a).done and Runs.sim(a).d == s.d, math.floor(s.d))
do
	local reel, d = Tape.new(), Runs.sim(a).d
	for _ = 1, 60 do now += 1 / 60 Tape.write(reel, 1 / 60, 1 / 60, { steer = 0, jump = false, nitro = true, revive = true }) end
	local _, piece = Tape.cut(reel, s) calls["Pair.Drive"].handler(a, sentAll + 1, piece)
	check("после прыжка сани ничего не прибавляют", Runs.sim(a).d == d)
	call(b, "Pair.Hit", 1) check("и попаданий больше нет", count(a, "Pair.Help") == 0)
end
r = call(a, "Run.Finish", sentAll, buffer.create(8)) e = last(b, "Pair.End")
check("заплатили обоим за пройденное", r.ok and r.data.distance == math.floor(s.d) and r.data.coins > 0 and Cur.Get(a, "Coins") - cash >= r.data.coins and e and not e.gone and e.distance == math.floor(s.d) and e.coins > 0 and Cur.Get(b, "Coins") - had == e.coins, r.ok and `{r.data.coins} и {e and e.coins}` or r.code)
cash = Cur.Get(a, "Coins") r = call(a, "Run.Finish", sentAll, buffer.create(8)) check("второй раз не платят", not (r.ok and r.data and r.data.coins and r.data.coins > 0) and Cur.Get(a, "Coins") == cash and count(b, "Pair.End") == 1, r.code)
check("оба свободны", not Runs.isRunning(a) and b:GetAttribute("Rides") == nil and a:GetAttribute("Pal") == nil)
-- Никто не загрузился
check("снова вместе", board2().ok) call(a, "Pair.Ready") pass(PairRules.READY + 1)
check("пассажир не загрузился: оба в лагере", count(a, "Pair.Off") == 1 and not Runs.isRunning(a) and b:GetAttribute("Rides") == nil)
-- Вышел до старта
check("снова вместе", board2().ok) had = Cur.Get(b, "Coins") call(b, "Pair.Leave")
check("вышел до старта: заезд отменён, монет нет", not Runs.isRunning(a) and Cur.Get(b, "Coins") == had)
-- Поймали: пассажир ждёт, каюр сдаётся
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5
s = ride(400) check("без помощи поймали", s.caught, math.floor(s.d))
call(b, "Pair.Hit", 1) call(a, "Run.Finish", sentAll, buffer.create(8)) e = last(b, "Pair.End") check("после поимки итог пришёл", e and e.distance == math.floor(s.d) and e.hits == 0, e and e.distance)
-- Друг прыгает на хранителя
local function catch(hits)
	check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5
	local n = 0
	return ride(400, function(t, s) if n < hits and math.floor(t / 0.7) ~= math.floor((t - 1 / 60) / 0.7) then n += 1 call(b, "Pair.Hit", 1) end end)
end
s = catch(PairRules.NEED - 1) call(b, "Pair.Jump") check("попаданий мало: не прыгнет", s.caught and count(a, "Pair.Save") == 0, s.dazed) call(a, "Run.Finish", sentAll, buffer.create(8))
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5
ride(8, function(t) if math.floor(t / 0.7) ~= math.floor((t - 1 / 60) / 0.7) then call(b, "Pair.Hit", 1) end end) call(b, "Pair.Jump") check("пока едут, прыгать не за что", count(a, "Pair.Save") == 0) Runs.leave(a)
table.clear(signals) s = catch(PairRules.NEED + 2) had = Cur.Get(b, "Coins")
call(c, "Pair.Jump") call(a, "Pair.Jump") check("прыгает только пассажир", count(a, "Pair.Save") == 0)
call(b, "Pair.Jump") call(b, "Pair.Jump") e = last(b, "Pair.End")
check("прыжок виден обоим, один раз", count(a, "Pair.Save") == 1 and count(b, "Pair.Save") == 1, count(a, "Pair.Save"))
check("Бо при этом не зовут", count(a, "Run.Revive") == 0 and count(b, "Pair.Called") == 0)
check("другу заплатили сразу", count(b, "Pair.End") == 1 and e.saved and e.distance == math.floor(s.d) and e.coins > 0 and Cur.Get(b, "Coins") - had == e.coins, e and e.coins)
check("каюр ещё в заезде", Runs.isRunning(a))
call(b, "Pair.Leave") check("досмотрел и свободен, каюру не мешает", b:GetAttribute("Rides") == nil and count(a, "Pair.Off") == 0 and Runs.isRunning(a))
do -- каюр едет дальше: спасение в ленте одно и законное
	now += 12
	local reel, went = Tape.new(), s.d
	for i = 1, 60 do now += 1 / 60 local dt, eaten = Tape.write(reel, 1 / 60, 1 / 60, { steer = 0, jump = false, nitro = false, revive = i == 1 }) Tape.ride(s, dt, eaten) end
	local _, piece = Tape.cut(reel, s) sentAll += 1 calls["Pair.Drive"].handler(a, sentAll, piece)
	check("каюр поехал дальше", not s.caught and s.d > went + 50 and Runs.sim(a).revives == 1 and math.abs(Runs.sim(a).d - s.d) < 1, math.floor(s.d - went))
	check("сторож молчит", next(signals) == nil, next(signals))
	local free, kept = da.FreeRevive, da.Calls
	call(a, "Run.Finish", sentAll, buffer.create(8)) check("зовы каюра не тронуты", da.FreeRevive == free and da.Calls == kept) check("второго итога другу нет", count(b, "Pair.End") == 1)
end
s = catch(PairRules.NEED + 2) call(b, "Pair.Jump") local free, kept = da.FreeRevive, da.Calls call(a, "Run.Finish", sentAll, buffer.create(8)) check("каюр вышел во время прыжка: лишних зовов нет", da.FreeRevive == free and da.Calls == kept and b:GetAttribute("Rides") == nil)
-- Глыба хранителя: один верный ответ на каждую, чужой, ранний и повторный не в счёт
workspace:SetAttribute("TrackSeed", 1234) -- своя дорога: на иной дороге дня за 150 с глыбы не бывает
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals)
do
	local foes, early, got, backs, seen, won, lost = 0, 0, 0, 0, nil, 0, 0
	s = ride(150, function(t, mine)
		local sim = Runs.sim(a)
		for _, x in { mine, sim } do x.lead = 90 end -- поимка здесь ни при чём
		-- На броске друг бьёт в мишень, в остальное время в тело.
		if math.floor(t / 0.9) ~= math.floor((t - 1 / 60) / 0.9) then call(b, "Pair.Hit", if sim.foe and sim.foe.rush then 2 else 1) end
		if mine.foe and mine.foe.over and mine.foe.rush and mine.foe ~= seen then seen = mine.foe if mine.foe.rush >= Foe.MARKS then won += 1 else lost += 1 end end
		local f = sim and sim.foe
		if mine.foe and mine.foe.over and mine.foe.back and mine.foe ~= seen then seen = mine.foe backs += 1 end
		if not f then return nil end
		local had = count(a, "Pair.Help", nil)
		if f.t < 1.5 then call(b, "Pair.Bat", 8) early += count(a, "Pair.Help") - had
		elseif f.t > Foe.HIT and f.id ~= got then
			got = f.id
			call(a, "Pair.Bat", 8) call(c, "Pair.Bat", 8) early += count(a, "Pair.Help") - had
			call(b, "Pair.Bat", 8) call(b, "Pair.Bat", 8) call(b, "Pair.Bat", 7)
			foes += count(a, "Pair.Help") - had
		end
		return nil
	end)
	if s.foe and s.foe.back and not s.foe.over then backs += 1 end -- заезд кончился, пока отбитая летела обратно
	check("глыбу отбивают один раз и вовремя", foes > 0 and early == 0 and backs == foes, `{foes}, рано {early}, у каюра {backs}`)
	check("бросок хранителя друг останавливает тремя мишенями", won > 0 and lost == 0, `{won} из {won + lost}`)
	check("отбитая глыба одна и та же у каюра и на сервере", math.abs(Runs.sim(a).d - s.d) < 1 and math.abs(Runs.sim(a).aid - s.aid) < 0.5, `{math.floor(s.d)}`)
	check("чего нет в ответах, не принято", not call(b, "Pair.Bat", 4).ok and not call(b, "Pair.Bat", 9).ok)
	check("сторож молчит", next(signals) == nil, next(signals))
	Runs.leave(a)
end
-- Каюр новичок: уроки считает сервер, прощённый удар он принимает, вторая попытка уже не прощается
do
	local Lesson = require(RS.Shared.Lesson)
	da.Learned, da.Settings = {}, {}
	check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals)
	local start = last(b, "Pair.Start").run
	check("уроки каюра знают оба", start.learn.ball == 0 and last(a, "Pair.Start").run.learn.ball == 0)
	local hits, spared = {}, {} -- в каких уроках был удар и в каких он прощён
	s = ride(60, function(_, now)
		local l = now.lesson
		if l and l.hit then hits[l.id] = true if l.first then spared[l.id] = true end end
	end)
	local mine = Runs.sim(a)
	local n, other, free = 0, 0, 0
	for id, k in s.learned do n += 1 if mine.learned[id] ~= k then other += 1 end if spared[id] then free += 1 end end
	table.insert(log, `прощённых ударов {free}`) -- трасса меняется каждый час, на иной их нет; само прощение проверяет lesson.luau
	check("показанные уроки у сервера те же", n > 0 and other == 0 and mine.shields == s.shields and math.abs(mine.d - s.d) < 1, `{n}, метров {math.floor(s.d - s.from)}`)
	check("сторож молчит", next(signals) == nil, next(signals))
	Runs.leave(a)
	local kept = 0 for id, k in s.learned do if da.Learned[id] == k then kept += 1 end end
	check("показы записаны каюру, не другу", kept == n and next(db.Learned) == nil)
	local learn = Lesson.left(da.Learned, da.Settings)
	-- Показ сорвался (проехал неуязвимым) и удара не было: он вернулся к нулю, прощение не тратили. Удар с прощением нулём не остаётся никогда.
	local again, void = {}, {} for id, k in s.learned do if learn[id] == 0 then table.insert(if k == 0 and not hits[id] then void else again, id) end end
	check("второй раз не прощается", #again == 0, `прощены снова: {table.concat(again, " ")}, сорвались: {table.concat(void, " ")}`)
	call(a, "Setting", "l_ball", false) check("снять метку запросом: прощения не вернуть", Lesson.left(da.Learned, da.Settings).ball == learn.ball)
	-- Вышел сразу после удара: заезд короче ста метров не платится, но показ засчитан.
	r = call(a, "Teach.Again") local all = Lesson.left(da.Learned, da.Settings)
	local free = 0 for _, k in all do if k == 0 then free += 1 end end
	check("подсказки снова: все, но без прощения", r.ok and free == 0 and all.ball == 1 and all.float == 1)
	da.Learned = {} call(a, "Teach.Again") check("второй раз подряд просьба ничего не меняет", next(da.Learned) == nil)
	r = call(a, "Setting", "t_pan", true) check("метку подсказки можно записать", r.ok, r.code)
	-- Сохранение: старый игрок и испорченные числа
	local data = { Game = P.default() } data.Game.Learned = { ball = 1e9, [5] = "x" } data.Game.Best = 25000 Save.check(data)
	check("испорченные показы приведены", data.Game.Learned.ball == 2 and data.Game.Learned[5] == 0)
	local old = Lesson.passed(25000)
	check("старый игрок знает проеханные миры", old.ball == 2 and old.roots == 2 and old.beam == 2 and not old.pit and not old.float)
end
-- Подделка
check("снова вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals)
ride(8, nil, true) check("ускоренная лента видна сторожу", next(signals) ~= nil, next(signals)) Runs.leave(a)
r = call(b, "Pair.Throw", 9, 0, 0) check("пятый вид броска не принять", r.code == "BadArg1", r.code)
-- Горячее яйцо
do
	Hot.CHANCE = 1
	-- Трасса и место яйца всегда одни: со случайными урок изредка вставал сразу за яйцом, и оно по правилам не катилось.
	local place, throws, track = Egg3.place, 0, 419632303
	Egg3.place = function(seed, home, open, v) throws += 1 local fixed = Random.new(100 + throws % 5) return place(seed, home, open, v, function() return fixed:NextNumber() end) end
	local function go() workspace:SetAttribute("TrackSeed", track) assert(board2().ok, "не сели") call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 table.clear(signals) return last(a, "Pair.Start").egg end
	-- На иных трассах яйцу негде лечь: берётся следующая.
	local function seek() local told = "" for n = 1, 60 do if n % 5 == 0 then track += 1 end local e = go() if e then return e end local r = last(a, "Pair.Start").run told ..= ` {r.seed}/{r.home}/{r.open}/{math.floor(r.stats.cruise)}` Runs.leave(a) end error(`яйцу негде лечь: {told} | {da.HotEgg.Got} {db.HotEgg.Got} | {log[#log]}`) end
	local function clean(d) d.HotEgg = { Day = 0, Got = 0 } end
	-- Каюр ведёт к яйцу и дёргает сани, пока оно не выскользнет twice раз. Друг отвечает через lag секунд: ok поймал, false упустил, nil молчит. each: что ещё делает друг.
	local hand = b -- кто отвечает за яйцо
	local function carry(egg, secs, twice, lag, ok, each)
		local out, told, log = nil, 0, { outs = 0 }
		local s = ride(secs, function(t, s, input)
			local e = s.egg3
			if s.t == 0 then
				Egg3.begin(s, egg, Sim.clear)
				for _, one in { s, Runs.sim(a) } do one.learn, one.plans = {}, {} one.held, one.lead = 999, 90 Sim.clear(one, { 0, 9000 }) Sim.clear(one, { 0, 9000 }, "road") end
			end
			input.steer = if e and e.mode == "roll" then Sim.toward(s, egg.lane * 18) elseif e and e.mode == "hold" and e.outs < twice and e.safe <= 0 then (if math.floor(t * 3) % 2 == 0 then 1 else -1) else 0
			if e then log[e.mode] = (log[e.mode] or 0) + 1 log.outs = e.outs end
			if e and e.mode == "air" then
				out = out or t
				if t - out >= lag and told < e.outs then told = e.outs if ok ~= nil then call(hand, "Pair.Egg", ok) end end
			else out = nil end
			if each then each(t, s, e, log) end
			local cue = log.cue log.cue = nil return cue or (if log.stop then "quit" else nil)
		end)
		return s, log
	end
	local egg = seek()
	check("яйцо решает сервер, оба знают где", egg and last(b, "Pair.Start").egg.at == egg.at and Runs.sim(a).egg3at ~= nil, egg and math.floor(egg.at))
	check("чужой мир не подарить: друг дальше первого не был", egg and egg.zone == 1, egg and egg.zone)
	Runs.leave(a)
	clean(da) da.HotEgg = { Day = math.floor(os.time() / 86400), Got = Hot.DAY } check("каюр сегодня уже набрал: яйца нет", go() == nil) Runs.leave(a) clean(da)
	db.HotEgg = { Day = math.floor(os.time() / 86400), Got = Hot.DAY } check("друг сегодня уже набрал: яйца нет", go() == nil) Runs.leave(a)
	db.HotEgg = { Day = math.floor(os.time() / 86400) - 1, Got = Hot.DAY } check("вчерашнее не считается", seek() ~= nil) Runs.leave(a) clean(db)
	egg = nil
	local function why(s, log) local e, o = s.egg3, Runs.sim(a) and Runs.sim(a).egg3 return `вылетов {log.outs}, у каюра {e and e.mode}, на сервере {o and o.mode}, ответов {count(a, "Pair.Help")}, питомцев {count(a, "Pair.Pet")}, путь {math.floor(s.d)}, яйцо на {math.floor(egg.at)} до {math.floor(egg.goal)}, {math.floor(s.t)} с, {log.roll} {log.hold} {log.air} {log.hatch}, {s.caught and "пойман" or ""} {s.quit and "сошёл" or ""}, {log.left}, прыгнул {log.jump}` end
	-- Весь путь: два вылета, две ловли, вылупление.
	local function zoo(d) local n = 0 for _ in d.Pets do n += 1 end return n end
	egg = seek()
	local had, won, tossed = zoo(da), zoo(db), 0
	local s, log = carry(egg, 130, 2, 1.7, true, function(t, _, e)
		if e and e.mode == "hold" and Runs.sim(a).egg3 and Runs.sim(a).egg3.mode == "hold" and t % 1 < 1 / 60 then call(b, "Pair.Hit", 1) call(b, "Pair.Egg", true) tossed += 1 end
	end)
	local pa, pb = last(a, "Pair.Pet"), last(b, "Pair.Pet")
	check("подхватили, дважды ловили, довезли", log.outs >= 2 and s.hatched ~= nil and Runs.sim(a).hatched ~= nil, why(s, log))
	pa, pb = pa or {}, pb or {}
	check("сервер проиграл то же самое", math.abs(Runs.sim(a).d - s.d) < 8, Runs.sim(a).d - s.d) -- последний кусок ленты ещё не отправлен
	check("с яйцом в руках снежки не засчитаны, пустые ловли тоже", tossed > 5 and Runs.sim(a).aid == 0 and count(a, "Pair.Help") == log.outs, `{tossed} нажатий, {count(a, "Pair.Help")} засчитано`)
	check("питомец у обоих один и тот же", pa and pb and pa.s == pb.s and pa.m == pb.m and pa.g == pb.g and count(a, "Pair.Pet") == 1 and count(b, "Pair.Pet") == 1, pa and pa.s)
	check("в сумках прибавилось по одному", zoo(da) == had + 1 and zoo(db) == won + 1, `{zoo(da) - had} и {zoo(db) - won}`)
	check("счёт за день пошёл у обоих", da.HotEgg.Got == 1 and db.HotEgg.Got == 1)
	check("сторож молчит", next(signals) == nil, next(signals)) Runs.leave(a)
	-- Полная сумка
	for _, d in { da, db } do for _ = 1, 400 do P.addPet(d, pa.s or (next(require(game.ReplicatedStorage.Shared.PetData).pets)), "normal") end end
	had, won = zoo(da), zoo(db)
	egg = seek() s = carry(egg, 130, 0, 1.7, true)
	local ha, hb = last(a, "Pair.Pet"), last(b, "Pair.Pet")
	local function owns(d, w) for _, pet in d.Pets do if pet.s == w.s and pet.m == w.m and pet.g == w.g then return true end end return false end
	check("сумка полная: питомец всё равно у обоих", s.hatched ~= nil and ha and hb and owns(da, ha) and owns(db, hb) and da.HotEgg.Got == 2 and db.HotEgg.Got == 2, `{had} было, {zoo(da)} стало`) Runs.leave(a)
	check("третьего за день нет", go() == nil) Runs.leave(a) clean(da) clean(db)
	-- Молчит, упускает, торопится, выходит
	egg = seek() s, log = carry(egg, 130, 1, 9, nil) check("никто не ответил: яйцо потеряно, питомца нет", log.outs == 1 and not Runs.sim(a).egg3 and not Runs.sim(a).hatched and count(a, "Pair.Pet") == 0, why(s, log)) Runs.leave(a)
	egg = seek() s, log = carry(egg, 130, 1, 1.7, false) check("друг не дотянулся: потеряно", log.outs == 1 and not Runs.sim(a).egg3 and not s.egg3 and count(a, "Pair.Pet") == 0) Runs.leave(a)
	egg = seek() local early s, log = carry(egg, 130, 1, 9, nil, function(_, _, e) local own = Runs.sim(a).egg3 if own and own.mode == "air" and own.t < 0.5 and not early then early = true call(b, "Pair.Egg", true) end end)
	check("поймал раньше, чем увидел: не верим", early and count(a, "Pair.Help") == 0 and not Runs.sim(a).egg3, why(s, log)) Runs.leave(a)
	egg = seek() s, log = carry(egg, 130, 0, 1.7, true, function(_, _, e, log) if e and e.mode == "hold" and not log.left then log.left = true local r = call(b, "Pair.Leave") log.cue = if r.data then 4 else nil log.jump = r.data end end)
	check("друг вышел с яйцом: яйца нет, питомца никому", log.left and not s.egg3 and not Runs.sim(a).egg3 and not s.hatched and count(a, "Pair.Pet") == 0, why(s, log)) Runs.leave(a)
	-- Подделка: каюр сам вписал себе ловлю
	egg = seek() s, log = carry(egg, 130, 1, 9, nil, function(_, s, e) if e and e.mode == "air" and e.t > 1 then e.mode, e.t, e.safe = "hold", 0, 9 end end)
	check("каюр дорисовал ловлю у себя: сервер её не видел", not Runs.sim(a).egg3 and count(a, "Pair.Pet") == 0) Runs.leave(a)
	-- Втроём яйцо у третьего
	hand = c
	dc.Best = da.Best
	local Tows = require(G.Tows)
	local function trio(quiet)
		for n = 1, 60 do
			if n % 5 == 0 then track += 1 end
			workspace:SetAttribute("TrackSeed", track) pass(700) wipe() clean(da) clean(db) clean(dc)
			assert(Pairs.begin(a, b, 1, c), "втроём не сели") call(a, "Pair.Ready") call(b, "Pair.Ready") if quiet then quiet() else call(c, "Pair.Ready") end now += 5 table.clear(signals)
			local e = last(a, "Pair.Start").egg
			if e then return e end
			Runs.leave(a)
		end
		error("втроём яйцу негде лечь")
	end
	egg = trio()
	check("втроём яйцо у третьего, знают все", egg.tow and last(b, "Pair.Start").egg.tow and last(c, "Pair.Start").egg.tow and Runs.sim(a).egg3at.tow) check("мир по самому слабому", egg.zone == 1, egg.zone)
	local third, hits, alien = zoo(dc), 0, 0
	s, log = carry(egg, 130, 2, 1.7, true, function(t, _, e)
		local own = Runs.sim(a).egg3
		if e and e.mode == "hold" and own and own.mode == "hold" and t % 1 < 1 / 60 then call(b, "Pair.Hit", 1) hits += 1 end
		if own and own.mode == "air" and own.t > 0.7 and own.t < 0.75 then call(b, "Pair.Egg", false) alien += 1 end
	end)
	check("втроём довезли, лишние ответы второго не слышны", log.outs >= 2 and s.hatched ~= nil and Runs.sim(a).hatched ~= nil and alien > 0, why(s, log))
	check("второй с яйцом у третьего кидает и попадает", hits > 5 and count(a, "Pair.Help") > log.outs + 5, `{hits} бросков, засчитано {count(a, "Pair.Help") - log.outs}`)
	local all = last(a, "Pair.Pet") -- у первых двух сумка полная: счёт не растёт, а питомец есть
	check("питомец у всех троих один и тот же", all and count(a, "Pair.Pet") == 1 and count(b, "Pair.Pet") == 1 and count(c, "Pair.Pet") == 1 and last(c, "Pair.Pet").s == all.s and owns(da, all) and owns(db, all) and owns(dc, all) and zoo(dc) == third + 1)
	check("счёт за день у всех троих", da.HotEgg.Got == 1 and db.HotEgg.Got == 1 and dc.HotEgg.Got == 1) check("сторож молчит", next(signals) == nil, next(signals)) Runs.leave(a)
	for _, d in { da, db, dc } do
		pass(700) wipe() clean(da) clean(db) clean(dc) d.HotEgg = { Day = math.floor(os.time() / 86400), Got = Hot.DAY }
		Pairs.begin(a, b, 1, c) check("втроём, один сегодня уже набрал: яйца нет", last(a, "Pair.Start").egg == nil) Runs.leave(a)
	end
	Hot.sure = function() return true end egg = trio() dc.HotEgg = { Day = math.floor(os.time() / 86400), Got = Hot.DAY } third = zoo(dc) s, log = carry(egg, 130, 0, 1.7, true) Hot.sure = nil
	check("обещанное яйцо: третьему сверх предела не достаётся", s.hatched ~= nil and zoo(dc) == third and count(a, "Pair.Pet") == 1, why(s, log)) Runs.leave(a)
	egg = trio() s, log = carry(egg, 130, 1, 1.7, false) check("третий не дотянулся: потеряно", log.outs == 1 and not Runs.sim(a).egg3 and not s.egg3 and count(c, "Pair.Pet") == 0, why(s, log)) Runs.leave(a)
	egg = trio() s, log = carry(egg, 130, 0, 1.7, true, function(_, _, e, log) if e and e.mode == "hold" and not log.left then log.left = true call(c, "Pair.Leave") end end)
	check("третий сошёл с яйцом: его нет ни у кого", log.left and not s.egg3 and not Runs.sim(a).egg3 and count(a, "Pair.Pet") == 0 and count(a, "Tow.Off") == 1, why(s, log)) Runs.leave(a)
	egg = trio() s, log = carry(egg, 130, 1, 9, true, function(_, _, e, log) if e and e.mode == "air" and not log.left then log.left = true call(c, "Pair.Leave") end end)
	check("третий сошёл, пока яйцо в воздухе: упало", log.left and not s.egg3 and not Runs.sim(a).egg3 and count(a, "Pair.Pet") == 0, why(s, log)) Runs.leave(a)
	egg = trio() s, log = carry(egg, 130, 0, 1.7, true, function(t, _, _, log) if t > 1 and not log.left then log.left = true call(c, "Pair.Leave") end end)
	check("третий сошёл раньше яйца: оно не катится", log.left and not log.roll and not s.egg3 and not Runs.sim(a).egg3, why(s, log)) Runs.leave(a)
	egg = trio() won, third = zoo(db), zoo(dc)
	s, log = carry(egg, 130, 1, 1.7, true, function(_, _, e, log) if e and e.mode == "hold" and not log.left then log.left = true local r = call(b, "Pair.Leave") log.cue = if r.data then 4 else nil end end)
	check("друг спрыгнул, третий довёз: питомец у каюра и у третьего", log.left and log.outs >= 1 and s.hatched ~= nil and count(a, "Pair.Pet") == 1 and zoo(dc) == third + 1 and zoo(db) == won, why(s, log)) Runs.leave(a)
	egg = trio() s, log = carry(egg, 130, 1, 1.7, true, function(_, _, e, log) if e and e.mode == "hold" and not log.left then log.left = true call(b, "Pair.Leave") pass(20) end end)
	check("и когда пары уже нет", s.hatched ~= nil and count(c, "Pair.Pet") == 1, why(s, log)) Runs.leave(a)
	hand = b
	egg = trio(function() for _ = 1, 20 do pass(0.5) end end)
	check("третий не загрузился: яйцо снова у второго", not egg.tow and not Runs.sim(a).egg3at.tow and count(a, "Tow.Off") == 1 and not Tows.tail(a)) s, log = carry(egg, 130, 1, 1.7, true) check("и он его довозит", s.hatched ~= nil and count(b, "Pair.Pet") == 1 and count(c, "Pair.Pet") == 0, why(s, log)) Runs.leave(a)
	check("одному яйцо не катится", (function() pass(700) local one = call(a, "Run.Start") local free = one.ok and Runs.sim(a).egg3at == nil Runs.leave(a) return free end)())
end
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
