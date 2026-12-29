-- Стройка на сервере: все действия, повторы, чужое, закрытый мир, ящики, пределы, перенос старых сохранений, битые записи, ящик за заезд. bash tools/roblox/run_luau.sh tools/test/decorserver.luau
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
for _, n in { "Profile", "Journey", "DailyQuests", "Pets", "Fallen", "Runs", "Decor", "Progress", "Drill", "Duels", "Pairs", "Tows", "Together", "Snow", "Yard", "Lake", "Doze", "Hill", "Tower", "Drums", "Spring", "Places", "Events", "Merchant", "Trek", "Store", "Admin" } do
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
local function same(a, b) if #a ~= #b then return false end for i, t in a do local o = b[i] if t.id ~= o.id or t.cx ~= o.cx or t.cz ~= o.cz or t.r ~= o.r then return false end end return true end

-- Перенос: новичок, обжитой, богатый
for level, one in { function() end, function(d) d.Best = Zones.list[3].start + 10 end, function(d) d.Best = Zones.list[6].start + 10 end } do
	local p, d = join("Старый" .. level, one)
	local own, n = true, 0
	for id, count in d.Yard.Own do n += count own = own and Decor.count(Decor.START[level], id) == count end
	check(`перенос: ступень {level}`, same(stands(d), Decor.START[level]) and own and n == #Decor.START[level] and d.Yard.Box == 0, n)
	check(`перенос: соседи видят двор {level}`, p:GetAttribute("Decor") == d.Yard.L and #d.Yard.L == n * 4 and p:GetAttribute("Box") == 0, p:GetAttribute("Decor"))
end
do
	local _, d = join("Звёздный", function(d) d.Rebirths = 3 end) check("перенос: три перерождения это третья ступень", same(stands(d), Decor.START[3]))
	_, d = join("Свой", function(d) d.Yard = { V = 1, L = "", Own = { box = 2 }, Box = 5, Track = 7 } end)
	check("свой двор переносом не трогаем, даже пустой", d.Yard.L == "" and d.Yard.Own.box == 2 and d.Yard.Own.fire == nil and d.Yard.Box == 5 and d.Yard.Track == 7)
end

-- Действия
local a, da, pa = join("А")
local b, db = join("Б")
local other = db.Yard.L
local r = ask(a, { op = "load", rev = -1 })
check("старый номер: просто отдали нынешнее", r.ok and r.data.rev == 0 and r.data.L == da.Yard.L and r.data.own.fire == 1 and r.data.box == 0 and #stands(da) == 7, r.code)
r = ask(a, { op = "put", id = "fire", cx = 5, cz = 14, r = 0, rev = 0 }) check("поставить нельзя: на полке нет", r.code == "NoItem" and r.data.rev == 0 and #stands(da) == 7, r.code)
r = ask(a, { op = "buy", id = "box", cx = 5, cz = 10, r = 1, rev = 0 }) check("купить нельзя: ящиков нет", r.code == "NotEnough" and da.Yard.Own.box == nil, r.code)
da.Yard.Box = 10
r = ask(a, { op = "buy", id = "drum", cx = 5, cz = 10, r = 0, rev = 0 }) check("мир вещи закрыт", r.code == "Closed" and da.Yard.Box == 10 and da.Yard.Own.drum == nil, r.code)
r = ask(a, { op = "buy", id = "box", cx = 5, cz = 10, r = 1, rev = 0 })
local last = stands(da)[8]
check("купил и поставил", r.ok and r.data.rev == 1 and r.data.box == 9 and r.data.own.box == 1 and last and last.id == "box" and last.cx == 5 and last.cz == 10 and last.r == 1, r.code)
check("атрибуты сразу новые", a:GetAttribute("Decor") == r.data.L and a:GetAttribute("Box") == 9)
r = ask(a, { op = "buy", id = "box", cx = 5, cz = 10, r = 1, rev = 0 }) check("повтор той же покупки второй раз не списывает", r.ok and r.data.rev == 1 and r.data.box == 9 and da.Yard.Own.box == 1, r.data.box)
r = ask(a, { op = "buy", id = "box", cx = 5, cz = 10, r = 1, rev = 1 }) last = stands(da)[9]
check("место занято: встала рядом", r.ok and last and last.id == "box" and (last.cx ~= 5 or last.cz ~= 10) and math.abs(last.cx - 5) + math.abs(last.cz - 10) <= 2, last and `{last.cx} {last.cz}`)
r = ask(a, { op = "buy", id = "nest", rev = 2 }) check("купил без места: на полке", r.ok and #stands(da) == 9 and r.data.own.nest == 2 and r.data.box == 7)
r = ask(a, { op = "put", id = "nest", cx = 5, cz = 9, r = 0, rev = 3 }) check("поставить на занятое нельзя", r.code == "NoPlace" and r.data.rev == 3, r.code)
r = ask(a, { op = "put", id = "nest", cx = 7, cz = 0, r = 0, rev = 3 }) check("на входе нельзя", r.code == "NoPlace")
r = ask(a, { op = "put", id = "nest", cx = 7, cz = 24, r = 0, rev = 3 }) check("на площадке гостя нельзя", r.code == "NoPlace")
r = ask(a, { op = "put", id = "nest", cx = 16, cz = 20, r = 0, rev = 3 }) check("за оградой нельзя", r.code == "NoPlace")
r = ask(a, { op = "put", id = "nest", cx = 8, cz = 14, r = 2, rev = 3 }) check("поставил с полки", r.ok and #stands(da) == 10 and r.data.box == 7 and r.data.rev == 4)
r = ask(a, { op = "put", id = "nest", cx = 8, cz = 18, r = 2, rev = 4 }) check("второй раз ту же не поставить", r.code == "NoItem")
r = ask(a, { op = "move", i = 10, cx = 9, cz = 15, r = 3, rev = 4 }) last = stands(da)[10]
check("сдвинул поверх своего прежнего места", r.ok and last.id == "nest" and last.cx == 9 and last.cz == 15 and last.r == 3 and #stands(da) == 10)
r = ask(a, { op = "move", i = 10, cx = 14, cz = 8, r = 3, rev = 5 }) check("сдвинуть на огонь нельзя", r.code == "NoPlace" and stands(da)[10].cx == 9)
r = ask(a, { op = "move", i = 11, cx = 9, cz = 15, r = 3, rev = 5 }) check("сдвинуть то, чего нет", r.code == "NoItem")
r = ask(a, { op = "move", i = 3, rev = 5 }) check("сдвинуть в никуда", r.code == "NoPlace")
local before = da.Yard.L
r = ask(a, { op = "take", i = 1, rev = 5 }) check("убрал: ушла на полку, соседние на местах", r.ok and #stands(da) == 9 and Decor.count(stands(da), "fire") == 0 and r.data.own.fire == 1 and stands(da)[1].id == "nest")
r = ask(a, { op = "take", rev = 6 }) check("убрать неизвестно что", r.code == "NoItem")
r = ask(a, { op = "take", i = 1, rev = 5 }) check("убрать по старому номеру: ничего не ушло", r.ok and r.data.rev == 6 and #stands(da) == 9)
r = ask(a, { op = "load", L = before, rev = 6 }) check("вернул как было", r.ok and da.Yard.L == before and r.data.rev == 7)
local forged = Decor.pack({ { id = "den", cx = 5, cz = 5, r = 0 }, { id = "fire", cx = 5, cz = 14, r = 0 }, { id = "fire", cx = 12, cz = 14, r = 0 } })
r = ask(a, { op = "load", L = forged, rev = 7 }) check("расстановка только из своего и не больше купленного", r.ok and #stands(da) == 1 and stands(da)[1].id == "fire" and r.data.own.den == nil, da.Yard.L)
r = ask(a, { op = "load", L = "мусор??", rev = 8 }) check("расстановка из мусора не роняет", r.ok and da.Yard.L == "" and r.data.own.fire == 1)
r = ask(a, { op = "load", L = before, rev = 9 }) check("и всё вернулось с полки", r.ok and da.Yard.L == before)
check("чужой двор не тронут", db.Yard.L == other and db.Yard.Box == 0 and b:GetAttribute("Decor") == other)
r = ask(b, { op = "take", i = 1, rev = 10 }) check("номер у каждого свой", r.ok and r.data.rev == 0 and db.Yard.L == other)
-- Поддельные запросы
local bad = true
for _, q in { 5, "take", {}, { op = "give", rev = 1 }, { op = "take" }, { op = "take", rev = 1.5 }, { op = "take", rev = 1, i = 0 }, { op = "take", rev = 1, i = 81 }, { op = "take", rev = 1, i = 1.5 }, { op = "put", rev = 1, id = "нет", cx = 1, cz = 1, r = 0 }, { op = "put", rev = 1, id = "box", cx = 0 / 0, cz = 1, r = 0 }, { op = "put", rev = 1, id = "box", cx = 1, cz = 2.5, r = 0 }, { op = "put", rev = 1, id = "box", cx = 1, cz = 2, r = 4 }, { op = "load", rev = 1, L = ("0"):rep(321) }, { op = "load", rev = 1, L = 7 } } do
	if valid(q) then bad = false check("пропущен поддельный запрос", false, game:GetService("HttpService"):JSONEncode(q)) end
end
check("поддельные запросы отсеяны", bad)
-- В заезде и до конца обучения
Runs.held[a] = true r = ask(a, { op = "take", i = 1, rev = 10 }) check("в санях друга и на гонке нельзя", r.code == "Busy" and da.Yard.L == before, r.code) Runs.held[a] = nil
Runs.start(a) r = ask(a, { op = "take", i = 1, rev = 10 }) check("в заезде нельзя", r.code == "Busy" and da.Yard.L == before, r.code) Runs.leave(a)
r = ask(a, { op = "take", i = 1, rev = 10 }) check("после заезда можно", r.ok and r.data.rev == 11, r.code)
da.Intro = false r = ask(a, { op = "take", i = 1, rev = 11 }) check("до первого заезда нельзя", r.code == "NotReady") da.Intro = true
-- Частота
time += 100
local pass, slow, spam = 0, nil, Watch.level(a)
for _ = 1, 12 do local got = calls["Yard.Edit"].handler(a, { op = "take", rev = -1 }) if got.ok then pass += 1 else slow = got end end
check("частота: восемь сразу, дальше отказ с нынешним двором", pass == 8 and slow.code == "TooFast" and slow.data.rev == 11, pass)
check("частота: сторож не наказывает", Watch.level(a) <= spam, Watch.level(a))
time += 1 pass = 0 for _ = 1, 12 do if calls["Yard.Edit"].handler(a, { op = "take", rev = -1 }).ok then pass += 1 end end
check("частота: через секунду ещё четыре", pass == 4, pass)

-- Полный двор и пределы
local c, dc = join("В", function(d) d.Best = Zones.list[8].start + 10 d.Yard = { V = 1, L = "", Own = { snowball = 12, tile = 40, fence = 40, box = 1 }, Box = 1000, Track = -1 } end)
local list = {}
local function fill(id, n) for _ = 1, n do local t = Decor.near(list, { id = id, cx = 0, cz = 0, r = 0 }) if t then table.insert(list, t) end end end
fill("tile", 40) fill("fence", 40)
r = ask(c, { op = "load", L = Decor.pack(list), rev = 0 }) check("полный двор: 80 вещей", r.ok and #stands(dc) == 80 and #c:GetAttribute("Decor") == 320, #stands(dc))
r = ask(c, { op = "put", id = "box", cx = 12, cz = 20, r = 0, rev = 1 }) check("81-ю не поставить", r.code == "Full", r.code)
r = ask(c, { op = "buy", id = "gong", cx = 12, cz = 20, r = 0, rev = 1 }) check("куплена при полном дворе: на полке", r.ok and #stands(dc) == 80 and r.data.own.gong == 1 and r.data.box == 997)
r = ask(c, { op = "buy", id = "snowball", cx = 12, cz = 20, r = 0, rev = 2 }) check("тринадцатый одинаковый не продаётся", r.code == "Many" and dc.Yard.Box == 997, r.code)
local t0 = os.clock() r = ask(c, { op = "take", i = 80, rev = 2 }) r = ask(c, { op = "buy", id = "piano", cx = 0, cz = 0, r = 0, rev = 3 })
check("покупка в тесный двор считается быстро", r.ok and os.clock() - t0 < 0.05, string.format("%.1f мс", (os.clock() - t0) * 1000))
-- Много случайных правок: двор всегда годный, вещи и ящики не берутся из воздуха
local rng, spent, rev, broke = Random.new(5), dc.Yard.Box, r.data.rev, nil
for _ = 1, 400 do
	local op = ({ "put", "buy", "move", "take", "load" })[rng:NextInteger(1, 5)]
	local got = ask(c, { op = op, id = Decor.order[rng:NextInteger(1, #Decor.order)], i = rng:NextInteger(1, 80), cx = rng:NextInteger(-2, 19), cz = rng:NextInteger(-2, 29), r = rng:NextInteger(0, 3), rev = rev, L = if rng:NextInteger(1, 4) > 1 then dc.Yard.L else other })
	if got.ok and got.data.rev ~= rev + 1 or not got.ok and got.data.rev ~= rev then broke = "номер " .. op end
	rev = got.data.rev
	local now, worth = stands(dc), 0
	if Decor.pack(now) ~= dc.Yard.L or not same(Decor.owned(now, dc.Yard.Own), now) or #now > 80 then broke = "двор " .. op end
	if dc.Yard.Box < 0 or dc.Yard.Box > spent then broke = "ящики " .. op end
	spent = dc.Yard.Box
end
check("400 случайных правок: всё сходится", broke == nil, broke or `стоит {#stands(dc)}, ящиков {spent}, правка {rev}`)

-- Битые записи
local function mend(yard) local d, _, profile = nil, nil, nil _, d, profile = join("Битый", function(x) x.Yard = yard end) return d, #Save.check(profile.Data) end
local d, again = mend("строка") check("битое: не таблица", same(stands(d), Decor.START[1]) and again == 0, again)
d, again = mend({ V = "x", L = 5, Own = 7, Box = -3, Track = 0 / 0 }) check("битое: все поля", d.Yard.V == 1 and d.Yard.Box == 0 and d.Yard.Track == 0 and same(stands(d), Decor.START[1]) and again == 0, again)
d, again = mend({ V = 1, L = Decor.pack({ { id = "fire", cx = 5, cz = 5, r = 0 }, { id = "fire", cx = 12, cz = 5, r = 0 }, { id = "den", cx = 5, cz = 15, r = 0 } }) .. "zz11?", Own = { fire = 1, nest = 2.5 }, Box = 1e300, Track = 1e300 })
check("битое: лишнее на полку, ящики в пределах", #stands(d) == 1 and #d.Yard.L == 4 and d.Yard.Own.nest == 2 and d.Yard.Box == 1e6 and d.Yard.Track < 1e8 and again == 0, d.Yard.L)
d, again = mend({ V = 1, L = Decor.pack({ { id = "fire", cx = 5, cz = 5, r = 0 } }) .. "0k00", Own = { fire = 1, rocket = 3 }, Box = 1, Track = 5 })
check("вещь новой версии ждёт в Unknown", d.Yard.Own.rocket == nil and d.Unknown.Own.rocket == 3 and #stands(d) == 1 and again == 0)
do -- незнакомая вернулась, когда сервер её знает
	local _, x, profile = join("Вернувшийся", function(x) x.Yard = { V = 1, L = "", Own = { fire = 1 }, Box = 0, Track = -1 } x.Unknown = { Own = { gong = 2 } } end)
	check("знакомая вернулась из Unknown", x.Yard.Own.gong == 2 and x.Unknown == nil and #Save.check(profile.Data) == 0)
end
check("целое сохранение не меняется", #Save.check(pa.Data) == 0)

-- Ящики: шар и дорога
local e, de = join("Г", function(d) d.Speed = 3000 end)
local uid = P.addPet(de, "storm_wolf", "normal")
de.Trek.Fly = { from = 1000, w = 1, quick = true, who = { uid } }
Camp.now = function() return 1100 end Camp.roll = function() return 0.99 end
r = calls["Balloon.Call"].handler(e)
check("шар: десять ящиков и в уступ, и в кошелёк", r.ok and r.data.n == 10 and de.Trek.Step == 1 and de.Yard.Box == 10 and e:GetAttribute("Box") == 10, r.code)
r = calls["Balloon.Call"].handler(e) check("шар: второй раз не платят", not r.ok and de.Yard.Box == 10, r.code)
local now = 0
Runs.now = function() return now end
workspace:SetAttribute("Window", 5000) workspace:SetAttribute("TrackSeed", 5000 * 7 + 13)
local function ride(far)
	now += 60
	local start = Runs.start(e).data
	local s, reel = Sim.new(start.seed, start.stats, false, start.done, start.home, start.open, start.calm, start.learn), Tape.new()
	now += 2.35
	while s.d - s.from < far and not s.caught and not s.done do
		s.v = math.max(s.v, 0)
		local dt, eaten = Tape.write(reel, 1 / 60, 1 / 60, { steer = Sim.toward(s, 20 * math.sin(s.t)), jump = false, nitro = s.energy > 0.8 })
		Tape.ride(s, dt, eaten) now += 1 / 60
		if Tape.full(reel) then local part, chunk = Tape.cut(reel, s) calls["Run.Tape"].handler(e, part, chunk) end
	end
	local part, chunk = Tape.cut(reel, s)
	return calls["Run.Finish"].handler(e, part, chunk)
end
r = ride(300) check("короткий заезд: ящика нет", r.ok and r.data.trip < 600 and r.data.box == nil and de.Yard.Box == 10, r.data and r.data.trip or r.code)
local got = nil for _ = 1, 8 do r = ride(700) if r.ok and r.data.trip >= 600 then got = r break end end
check("дальше 600: ящик и поле в итоге", got and got.data.box == 1 and de.Yard.Box == 11 and de.Yard.Track == 5000 and e:GetAttribute("Box") == 11, r.data and r.data.trip or r.code)
got = nil for _ = 1, 8 do r = ride(700) if r.ok and r.data.trip >= 600 then got = r break end end
check("та же трасса: второго ящика нет", got and got.data.box == nil and de.Yard.Box == 11, r.data and r.data.trip or r.code)
workspace:SetAttribute("Window", 5010) got = nil for _ = 1, 8 do r = ride(700) if r.ok and r.data.trip >= 600 then got = r break end end
check("новая трасса: снова ящик", got and got.data.box == 1 and de.Yard.Box == 12, r.data and r.data.trip or r.code)
de.Intro = false workspace:SetAttribute("Window", 5020) Runs.start(e) r = calls["Run.Finish"].handler(e, 1, buffer.create(8))
check("обучение ящика не даёт", r.ok and r.data.intro and r.data.box == nil and de.Yard.Box == 12)

table.insert(log, 1, fails == 0 and `ВСЁ ПРОШЛО: {#log}` or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
