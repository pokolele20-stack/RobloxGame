-- Игра с друзьями на сервере: зов в сани, ожидание занятого, вход по приглашению, подарок за первую поездку. bash tools/roblox/run_luau.sh tools/test/together.luau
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
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Drill", "Duels", "Pairs", "Together", "Snow", "Events", "Store", "Journey", "Merchant", "Admin" } do require(G[n]).Init() end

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
local Tog, Rule = require(G.Together), require(RS.Shared.Together)
Tog.wait = function() end
local function pass(secs) for _ = 1, math.max(1, math.ceil(secs)) do now += secs / math.max(1, math.ceil(secs)) Duels.tick() Pairs.tick() Tog.tick() end end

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
local friends = {} -- кто с кем дружит в Roblox
P.isFriend = function(x, y) return friends[x] == y or friends[y] == x end
local lives = Instance.new("Folder") for p in people do p.Parent = lives end -- у вышедшего Parent пуст
local function meet() P.part(a) P.part(b) P.part(c) P.meet(a, {}) P.meet(b, { a }) P.meet(c, { a, b }) end
local function idle() for _, p in { a, b, c } do Runs.leave(p) call(p, "Pair.Leave") end pass(700) wipe() end
friends[a] = b meet()

-- Разбор приглашения
check("номер уходит и возвращается", Rule.parse(Rule.pack(123456789012)) == 123456789012 and Rule.parse(Rule.pack(-3)) == -3)
for _, bad in { "", "v1|ride|", "v1|ride|1.5", "v2|ride|7", "v1|ride|7|x", string.rep("9", 60), "v1|ride|" .. string.rep("9", 25) } do check("мусор не читается: " .. string.sub(bad, 1, 14), Rule.parse(bad) == nil) end
check("не строка", Rule.parse(nil) == nil and Rule.parse(7) == nil and Rule.parse({}) == nil)
check("в приглашение влезает", #Rule.pack(9007199254740991) <= 200)

-- Одно нажатие
workspace:SetAttribute("TrackSeed", 419632303) -- на этой дороге яйцу есть где лечь
local r = call(a, "Together.Call", 2, 1)
check("друг свободен: карточка сразу", r.ok and r.data.wait == Rules.ANSWER and last(b, "Duel.Invite") and last(b, "Duel.Invite").ride == true, r.code)
check("карточка говорит про подарок", last(b, "Duel.Invite").gift == true)
r = call(a, "Together.Call", 2, 1) check("второе нажатие: карточка та же", r.ok and count(b, "Duel.Invite") == 1)
r = call(b, "Duel.Answer", true, 1) check("согласился: сани тронулись", r.ok and last(a, "Pair.Start") and last(b, "Pair.Start") and last(a, "Pair.Start").drive)
check("яйцо покатится наверняка, хотя случай закрыт", last(a, "Pair.Start").egg ~= nil and last(b, "Pair.Start").egg ~= nil and Hot.CHANCE == 0)
check("вышедшего не позвать", call(c, "Together.Call", 77, 1).code == "Gone")
check("себя не позвать", call(c, "Together.Call", 3, 1).code == "Gone")
check("закрытый мир не взять", call(c, "Together.Call", 1, 99).code == "BadArg2")

-- Поездка у ворот не считается, настоящая считается
call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5 ride(3) call(b, "Pair.Leave")
check("три секунды: попутчик не записан", next(da.Pals.List) == nil and next(db.Pals.List) == nil)
idle()
local function board(host, id, guest) idle() local ok = call(host, "Together.Call", id, 1).ok and call(guest, "Duel.Answer", true, 1).ok call(host, "Pair.Ready") call(guest, "Pair.Ready") now += 5 return ok end
check("поехали снова", board(a, 2, b))
check("подарка не было: яйцо снова обещано", last(a, "Pair.Start").egg ~= nil)
local s = ride(20) call(b, "Pair.Leave")
check("настоящая поездка записана у обоих", da.Pals.List["2"] == 1 and db.Pals.List["1"] == 1 and da.Pals.Got == 1, `{s.d - s.from}`)
check("пока яйцо не довезли, обещание в силе", Tog.gift(a, b))
board(a, 2, b)
local side = { driver = a, guest = b, wheel = a, egg = nil, caught = 0, given = false }
Runs.sim(a).hatched = { zone = 1 } Hot.check(side)
check("довезли: подарок получен у обоих", da.Pals.List["2"] == 2 and db.Pals.List["1"] == 2 and count(a, "Pair.Pet") == 1 and count(b, "Pair.Pet") == 1)
check("второй раз с тем же другом подарка нет", not Tog.gift(a, b) and not Tog.gift(b, a))
board(b, 1, a) check("и если поменяться местами", last(b, "Pair.Start").egg == nil and last(a, "Duel.Invite").gift == false)
idle() call(a, "Together.Call", 3, 1) check("не друг: ехать можно, подарка нет", last(c, "Duel.Invite") and last(c, "Duel.Invite").gift == false)
idle()
-- Пределы против своих же аккаунтов
friends[c] = a meet()
check("новый друг: подарок есть", Tog.gift(a, c))
da.Pals.Got = Rule.NEW check("за сутки новых больше трёх не бывает", not Tog.gift(a, c) and not Tog.gift(c, a))
da.Pals.Day -= 1 check("назавтра снова можно", Tog.gift(a, c))
for i = 1, Rule.KEEP do da.Pals.List["x" .. i] = 2 end check("список полон", not Tog.gift(a, c)) da.Pals.List = { ["2"] = 2 }
-- Сохранение
da.Pals = { Day = "x", Got = 0 / 0, List = { ["2"] = 9, z = "да" } } Save.check(people[a].Data)
check("испорченное чинится", da.Pals.Day == 0 and da.Pals.Got == 0 and da.Pals.List["2"] == 2 and da.Pals.List.z == 1)
da.Pals = nil Save.check(people[a].Data) check("старое сохранение получает раздел", type(da.Pals) == "table" and type(da.Pals.List) == "table")
da.Pals = { Day = 1, Got = 1, List = 5 } Save.check(people[a].Data) check("список не таблица", type(da.Pals.List) == "table")

-- Друг занят: зов ждёт
idle() check("друг уехал", call(b, "Run.Start").ok)
r = call(a, "Together.Call", 2, 1) check("занят: зов отложен, причина названа", r.ok and r.data.later == "Racing" and count(b, "Duel.Invite") == 0, r.code)
pass(5) check("в заезде карточка не лезет", count(b, "Duel.Invite") == 0)
Runs.leave(b) pass(1) check("вернулся: сперва видит свой итог", count(b, "Duel.Invite") == 0)
pass(3) check("потом карточка сама", count(b, "Duel.Invite") == 1 and last(a, "Together.Now") and last(a, "Together.Now").name ~= nil)
pass(20) check("отложенный зов один раз", count(b, "Duel.Invite") == 1)
idle() call(b, "Run.Start") call(a, "Together.Call", 2, 1) call(a, "Together.Call", 2, 1) Runs.leave(b) pass(6) check("два нажатия: карточка одна", count(b, "Duel.Invite") == 1)
idle() db.Intro = false local q = call(a, "Together.Call", 2, 1) pass(Rule.LATE + 2) check("не дождались: звавший узнал", last(a, "Together.Off") and last(a, "Together.Off").kind == "late" and q.data.later == "New", q.code) db.Intro = true pass(6) check("и карточки уже нет", count(b, "Duel.Invite") == 0)
idle() call(b, "Run.Start") call(a, "Together.Call", 2, 1) call(a, "Run.Start") Runs.leave(b) pass(10) check("звавший сам уехал: друг ждать не обязан", count(b, "Duel.Invite") == 0) Runs.leave(a) pass(4) check("вернулся: зовём", count(b, "Duel.Invite") == 1)
idle() db.Settings.duel_off = true check("кто не принимает вызовы, того не зовём", call(a, "Together.Call", 2, 1).code == "DuelsOff") db.Settings.duel_off = nil
idle() call(a, "Together.Call", 2, 1) call(b, "Duel.Answer", false, 1) check("отказал: сразу снова не позвать", call(a, "Together.Call", 2, 1).code == "Cooldown")
idle() call(a, "Together.Call", 2, 1) pass(Rules.ANSWER + 1) check("друг промолчал: сразу ещё рано", call(a, "Together.Call", 2, 1).code == "Cooldown") pass(Rules.PAL) check("друг промолчал: через десять секунд зовём снова", call(a, "Together.Call", 2, 1).ok)
-- Мир выбирает тот, кто зовёт: в карточке, на его полоске и в заезде один и тот же.
da.Speed = 1e12
for world = 1, 3 do
	idle() call(a, "Together.Call", 2, world) local card = last(b, "Duel.Invite") call(b, "Duel.Answer", true, 1)
	check("едут в выбранный мир " .. world, card.world == world and last(a, "Pair.Start").run.home == world and last(b, "Pair.Start").run.home == world, card.world)
end
idle() call(b, "Run.Start") call(a, "Together.Call", 2, 2) Runs.leave(b) pass(5) check("отложенный зов помнит мир", last(b, "Duel.Invite").world == 2 and last(a, "Together.Now").world == 2)
idle() da.Speed = 0 call(a, "Together.Call", 2, 3) local card = last(b, "Duel.Invite").world call(b, "Duel.Answer", true, 1) check("после перерождения карточка не обещает мир, куда сани не поедут", card == 1 and last(a, "Pair.Start").run.home == 1, card) da.Speed = 1e6
idle() call(a, "Together.Call", 2, 2) call(a, "Together.Call", 3, 1) check("второй едет туда же, куда позван первый", last(c, "Duel.Invite").world == 2)
idle() call(a, "Together.Call", 2, 1) call(b, "Duel.Answer", true, 1) idle() call(a, "Together.Call", 2, 1) check("карточка знает, сколько ей висеть", math.abs(last(b, "Duel.Invite").wait - Rules.ANSWER) < 0.1)
idle() call(b, "Run.Start") call(a, "Together.Call", 2, 1) Runs.leave(b) call(b, "Together.Call", 1, 1) call(a, "Duel.Answer", true, 1) check("отложил зов, а друг позвал сам: поехали", last(b, "Pair.Start") and last(b, "Pair.Start").drive == true)
Runs.leave(b) pass(20) check("и после заезда лишней карточки нет", count(b, "Duel.Invite") == 0)
idle() call(b, "Together.Call", 1, 1) call(a, "Together.Call", 3, 1) check("меня зовёт один, а я зову другого: первому сказано, карточка снята", count(b, "Duel.Off", "busy") == 1 and count(a, "Duel.Off", "gone") == 1 and last(c, "Duel.Invite") ~= nil)
idle()

-- Вошёл по приглашению
local plot = 5 a:SetAttribute("Plot", plot)
local n, dn = newbie("Г", 4, 0) dn.Intro = false n.Parent = lives
local asked = 0
Tog.join = function() asked += 1 return if asked < 4 then { LaunchData = "" } else { LaunchData = Rule.pack(1), ReferredByPlayerId = 1 } end
Tog.arrive(n)
check("ответ Roblox приходит не сразу: дождались", asked == 4)
check("звавшему: друг смотрит начало", last(a, "Together.Came") and last(a, "Together.Came").new == true and last(a, "Together.Came").id == 4)
check("гостю: куда встать", last(n, "Together.Here") and last(n, "Together.Here").plot == plot and last(n, "Together.Here").id == 1)
pass(30) check("новичку сперва начало игры", count(n, "Duel.Invite") == 0)
check("новичок пока не гонится: ожидание не кончилось раньше", (function() pass(200) return count(a, "Together.Off") == 0 end)())
dn.Intro = true pass(4) check("досмотрел: карточка от звавшего", count(n, "Duel.Invite") == 1 and last(n, "Duel.Invite").id == 1 and last(n, "Duel.Invite").ride == true)
check("подарок и без дружбы в Roblox: приглашение настоящее", last(n, "Duel.Invite").gift == true)
r = call(n, "Duel.Answer", true, 1) check("сел в сани того, кто звал", r.ok and last(a, "Pair.Start").drive == true and last(n, "Pair.Start").drive == false and last(n, "Pair.Start").egg ~= nil)
check("мир новичка не выше его собственного", last(n, "Pair.Start").egg.zone == 1)
Runs.leave(a) idle()
-- Подделка и разные беды
local function came(id, data) local p, d = newbie("Х" .. id, id, 0) p.Parent = lives Tog.join = function() return data end wipe() Tog.arrive(p) return p, d end
local x = came(5, { LaunchData = Rule.pack(1) }) check("строка без дружбы: не верим", last(x, "Together.Here") == nil and last(a, "Together.Came") == nil)
friends[a] = nil x = newbie("Ю", 6, 0) x.Parent = lives friends[x] = a Tog.join = function() return { LaunchData = Rule.pack(1) } end wipe() Tog.arrive(x) check("строка и дружба: верим", last(x, "Together.Here") ~= nil and last(a, "Together.Came") ~= nil)
Tog.part(x) check("гость вышел: звавший узнал", last(a, "Together.Off") and last(a, "Together.Off").kind == "left")
x = came(7, { ReferredByPlayerId = 999 }) check("звавшего уже нет: сказано", last(x, "Together.Lost") == nil and count(x, "Together.Lost") == 1)
x = came(8, { ReferredByPlayerId = 8 }) check("сам себя не зовёт", #(inbox[x] or {}) == 0)
x = came(9, {}) check("просто вошёл: ничего", #(inbox[x] or {}) == 0)
Tog.join = function() error("нет сети") end wipe() local y = newbie("Я", 10, 0) y.Parent = lives Tog.arrive(y) check("Roblox молчит: без ошибки", #(inbox[y] or {}) == 0)
people[a] = nil x = came(11, { ReferredByPlayerId = 1 }) check("звавший выходит в этот миг", count(x, "Together.Lost") == 1)
check("сторож молчит", next(signals) == nil, next(signals))
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
