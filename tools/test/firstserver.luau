-- Обучение на сервере: первый ящик один раз и на любом расстоянии, доплата один раз, отметки дел, воронка, заезд вдвоём не при чём, чужое. bash tools/roblox/run_luau.sh tools/test/firstserver.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, made = {}, {} -- имя канала одно на всю игру, как и в настоящей Net
Net.Handle = function(name, spec) assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true calls[name] = spec end
Net.Listen = Net.Handle
Net.Push = function(name) assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true return { Fire = function() end, FireAll = function() end } end
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
local PlayerData, Leaderboard, Watch = require(LF.PlayerData), require(LF.Leaderboard), require(G.Watch)
local slices, clock = {}, 0
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
Leaderboard.Add = function() end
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
-- Всё, что запускает Main: заодно видно, что имена запросов не повторяются.
for _, n in { "Profile", "First", "Mounts", "Journey", "DailyQuests", "Pets", "Fallen", "Runs", "Decor", "Progress", "Drill", "Duels", "Pairs", "Tows", "Together", "Snow", "Yard", "Lake", "Doze", "Hill", "Tower", "Drums", "Spring", "Places", "Events", "Merchant", "Trek", "Store", "Admin" } do
	local ok, why = pcall(require(G[n]).Init)
	if not ok then check("запуск " .. n, false, why) end
end

local P, Runs, Camp, Save, Build = require(G.Profile), require(G.Runs), require(G.Trek), require(G.Save), require(G.Decor)
local Decor, Zones, Sim, Tape, Balance = require(RS.Shared.Decor), require(RS.Shared.Zones), require(RS.Shared.Sim), require(RS.Shared.Tape), require(RS.Shared.Balance)
local people = {}
PlayerData.Get = function(p) return people[p] end
PlayerData.MarkDirty = function() end
local time = 0
Build.now = function() return time end
-- change: каким сохранение пришло из хранилища. Дальше всё как при настоящем входе: недостающее дописано, сигнал Loaded.
local function join(name, change)
	local p = Instance.new("Folder") p.Name = name
	for _, part in { "DisplayName", "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = part v.Parent = p end
	local profile = { Data = {}, State = "active" }
	for n, f in slices do profile.Data[n] = f() end
	local d = profile.Data.Game
	d.Intro, d.Speed, d.Yard = true, 100, nil
	for _, mark in { "Steps", "Pace", "Long", "Fair", "Taught" } do profile.Data.Watch[mark] = true end
	if change then change(d) end
	if d.Yard == nil then d.Yard = P.default().Yard end
	people[p] = profile
	PlayerData.Loaded:Fire(p, profile)
	return p, profile.Data.Game, profile
end
local function valid(q) return calls["Yard.Edit"].args[1](q) end
local function ask(p, q)
	time += 1 clock += 1
	if not valid(q) then return { ok = false, code = "Invalid" } end
	return calls["Yard.Edit"].handler(p, q)
end
local function stands(d) return Decor.unpack(d.Yard.L) end
local Stats, First, Progress = require(G.Stats), require(G.First), require(G.Progress)
local Money = require(LF.Currency)
local now = 0
Runs.now = function() return now end
workspace:SetAttribute("Window", 5000) workspace:SetAttribute("TrackSeed", 5000 * 7 + 13)
-- Новичок: вводный заезд позади, одно яйцо открыто, второго заезда ещё не было.
local function newbie(name, change)
	return join(name, function(d) d.Speed, d.Runs, d.Hatched, d.Settings, d.Did, d.Rebirths = 60, 1, 1, {}, {}, 0 if change then change(d) end end)
end
-- lazy: не рулит, его ловят. Возвращает ответ сервера и ответ на старт.
local function ride(e, far, lazy)
	now += 60 clock += 60
	local start = Runs.start(e).data
	local s, reel = Sim.new(start.seed, start.stats, false, start.done, start.home, start.open, start.calm, start.learn), Tape.new()
	now += 2.35
	while s.d - s.from < far and not s.caught and not s.done do
		local dt, eaten = Tape.write(reel, 1 / 60, 1 / 60, { steer = if lazy then 0 else Sim.toward(s, 20 * math.sin(s.t)), jump = false, nitro = not lazy and s.energy > 0.8 })
		Tape.ride(s, dt, eaten) now += 1 / 60
		if Tape.full(reel) then local part, chunk = Tape.cut(reel, s) calls["Run.Tape"].handler(e, part, chunk) end
	end
	local part, chunk = Tape.cut(reel, s)
	return calls["Run.Finish"].handler(e, part, chunk), start, s
end

-- Ящик
local a, da = newbie("А")
check("до заезда ящика во дворе нет", a:GetAttribute("Crate") == false and da.Yard.Box == 0, a:GetAttribute("Crate"))
local r, start = ride(a, 1)
check("сервер сказал экрану, что ящик будет", start.crate == true)
check("бросил на первом метре: заезда не было, ящик ждёт", da.Yard.Box == 0 and da.Did.crate == nil and da.Runs == 1, r.code or (r.data and r.data.trip))
r, start = ride(a, 60)
check("проехал 60: ящик есть", r.ok and r.data.box ~= nil and da.Yard.Box == 1 and da.Did.crate == 1 and a:GetAttribute("Crate") == true and da.Runs == 2, r.code or `{r.data.trip} {r.data.box} {da.Yard.Box} {da.Runs}`)
r, start = ride(a, 120)
check("второй раз такого ящика нет", start.crate ~= true and da.Yard.Box == 1, `{start.crate} {da.Yard.Box}`)
local b, db = newbie("Б")
local s
r, start, s = ride(b, 9000, true)
check("поймали: ящик всё равно его", r.ok and db.Yard.Box >= 1 and db.Did.crate == 1 and db.Runs == 2, r.code or `поймали {s.caught}, {r.data.trip} м, ящиков {db.Yard.Box}`)
local c, dc = newbie("В", function(d) d.Settings = { g_done = true } end)
r, start = ride(c, 300)
check("пропустил обучение: ящика на коротком заезде нет", start.crate ~= true and dc.Yard.Box == 0)
c, dc = newbie("Г", function(d) d.Rebirths = 1 end)
r, start = ride(c, 300)
check("после перерождения тоже", start.crate ~= true and dc.Yard.Box == 0)
c, dc = newbie("Д") dc.Yard.Gift = true
r, start = ride(c, 300)
check("кто получил вещь в подарок, второго не получает", start.crate ~= true and dc.Yard.Box == 0)
-- Стройка открывает ящик
local rev = da.Yard.Rev or 0
r = ask(a, { op = "load", rev = -1 }) rev = r.data.rev
r = ask(a, { op = "gift", rev = rev })
check("подарка поверх ящика нет", (r.data and r.data.own and (r.data.own.box or 0) == 0) and da.Yard.Box == 1, r.code)
rev = r.data and r.data.rev or rev
r = ask(a, { op = "buy", id = "box", cx = 5, cz = 10, r = 0, rev = rev })
check("поставил вещь: шаг закрыт, ящика на санях больше нет", r.ok and da.Did.put == 1 and da.Yard.Box == 0 and a:GetAttribute("Crate") == false, r.code)

-- Доплата
local function coins(p, n) Money.Set(p, "Coins", n, "test") end
local d, dd = newbie("Е", function(x) x.Runs = 2 end)
coins(d, 5)
calls["First.Aid"].handler(d)
local low = math.min(Balance.upgradeCost("runners", 0), Balance.treadmills[2].cost)
local has = Money.Get(d, "Coins")
check("не хватало: стало ровно на самое дешёвое", has >= 5 and has <= low + 1 and dd.Did.aid == 1, `{has} из {low}`)
coins(d, 0) calls["First.Aid"].handler(d)
check("доплата одна", Money.Get(d, "Coins") == 0, Money.Get(d, "Coins"))
coins(d, has)
r = calls["Up.Buy"].handler(d, "runners")
check("купил: шаг закрыт", r.ok and dd.Did.up == 1, r.code)
d, dd = newbie("Ж", function(x) x.Runs = 2 end) coins(d, 1e5) calls["First.Aid"].handler(d)
check("хватало своих: доплаты нет, право не потрачено", Money.Get(d, "Coins") == 1e5 and dd.Did.aid == nil)
d, dd = newbie("З", function(x) x.Runs, x.Settings = 2, { g_done = true } end) coins(d, 0) calls["First.Aid"].handler(d)
check("обучение пройдено: доплаты нет", Money.Get(d, "Coins") == 0)
d, dd = newbie("И") coins(d, 0) calls["First.Aid"].handler(d)
check("до второго заезда доплаты нет", Money.Get(d, "Coins") == 0)

-- Отметки
d, dd = newbie("К") calls["First.Pet"].handler(d) calls["First.Pet"].handler(d)
check("погладил: отметка дошла до экрана", dd.Did.pet == 2 and P.view(d, dd).did.pet == 2)

-- Воронка
local seen = {}
local names = {} for i, step in Stats.ROAD do names[i] = step[1] end
check("воронка: шагов не больше ста и имена разные", #names <= 100 and (function() local t = {} for _, n in names do if t[n] then return false end t[n] = true end return true end)(), table.concat(names, ", "))
local function road(x) return x.Road - 40 end
d, dd = newbie("Л", function(x) x.Runs, x.Hatched, x.Road = 0, 0, 0 end)
Stats.look(d, dd) local at0 = road(dd)
dd.Runs, dd.Hatched, dd.Up.runners = 2, 1, 1 Stats.look(d, dd)
local i = table.find(names, "Petted a pet")
check("купил раньше срока: воронка ждёт поглаживания", road(dd) == i - 1, `{at0} {road(dd)} {i}`)
for _, k in { "pet", "ride", "put", "drill" } do dd.Did[k] = 1 end Stats.look(d, dd)
check("всё сделал: прошёл всю учёбу", road(dd) >= table.find(names, "Pet trained"), road(dd))
for old = 0, 12 do
	local _, x = newbie("Старый" .. old, function(y) y.Road = old y.Runs = if old == 0 then 0 else 3 end)
	Stats.look(_, x)
	if x.Road < 40 or x.Road > 40 + #names then check("воронка: старый номер " .. old, false, x.Road) end
end
check("воронка: старые номера переведены", true)

-- Вышел и вошёл на любом шаге: отметки в сохранении, ящик на месте.
d, dd = newbie("М", function(x) x.Runs, x.Did = 2, { crate = 1, pet = 1 } x.Yard = P.default().Yard x.Yard.Box, x.Yard.Gift = 1, true end)
check("вернулся с нераскрытым ящиком: он во дворе", d:GetAttribute("Crate") == true)
d, dd = newbie("Н", function(x) x.Runs, x.Did = 2, { crate = 1, pet = 1, put = 1 } x.Yard = P.default().Yard x.Yard.Box, x.Yard.Gift = 3, true end)
check("ящики есть, но первый уже открыт: на санях пусто", d:GetAttribute("Crate") == false)
table.insert(log, 1, fails == 0 and `ВСЁ ПРОШЛО: {#log}` or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
