-- Прогон сервера в Roblox на поддельном игроке: заезд, яйца, покупки, перерождение, товары.
-- bash tools/roblox/test.sh: он ставит перед этим кодом водителя PILOT из tools/test/pilot.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra and (" — " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, pushes = {}, {}
Net.Handle = function(name, spec) calls[name] = spec end
Net.Listen = Net.Handle
-- Как в настоящей Net: второе создание канала с тем же именем это ошибка. Мягкая подделка однажды скрыла её, и в игре обрывались все действия.
local made = {}
Net.Push = function(name)
	assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true
	return { Fire = function(_, p, d) pushes[name] = d or true end, FireAll = function(_, d) pushes[name] = d or true end }
end
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
local PlayerData = require(LF.PlayerData)
local slices = {}
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
-- Сторож с подменёнными часами, выходом и баном: никого не выгоняет, только записывает, что сделал бы.
local Leaderboard, Watch = require(LF.Leaderboard), require(G.Watch)
local clock, weeks, journal, kicked, bans = 0, 0, {}, {}, {}
Leaderboard.Add = function(_, _, amount) weeks += amount end
PlayerData.WaitForProfile = function(p) return PlayerData.Get(p) end
Watch.now = function() return clock end
Watch.log = function(text) table.insert(journal, text) end
Watch.kick = function(_, text) table.insert(kicked, text) end
Watch.ban = function(c) table.insert(bans, c) end
Watch.delay = function() return 0 end
Watch.Init()
require(LF.Currency).Init(Config.Currency)
local Inventory = require(LF.Inventory) Inventory.Init(Config.Inventory)
local Receipts = require(LF.Receipts)
local grants = {}
Receipts.SetCustomGrant = function(n, f) grants[n] = f end
Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)
local paid = {} -- какие пропуска «куплены»: настоящие читаются только у настоящего игрока
require(LF.Shop).OwnsPass = function(_, key) return paid[key] == true end
require(G.Trial).Init()
Config.Leaderboard.boards.Best.source = function() return 0 end
Config.Leaderboard.boards.Rebirths.source = function() return 0 end
require(G.Tops).Init(Config.Leaderboard)
Leaderboard.Init(Config.Leaderboard)
require(LF.Codes).Init(Secrets.Codes)
local Eggs, PetData, Sleds, Steps = require(RS.Shared.Eggs), require(RS.Shared.PetData), require(RS.Shared.Balance).sledList, require(RS.Shared.Journey)
require(LF.DailyRewards).Init(Config.Daily)
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Drill", "Duels", "Snow", "Events", "Store", "Journey", "Merchant", "Admin", "Places", "Trek" } do require(G[n]).Init() end
workspace:SetAttribute("YetiEvent", 0) -- событие идёт по настоящим часам: иначе раз в несколько прогонов в заезде лишнее яйцо

local P, Balance, Track = require(G.Profile), require(RS.Shared.Balance), require(RS.Shared.Track)
local player = Instance.new("Folder")
player.Name = "Fake"
local shownName = Instance.new("StringValue") shownName.Name = "DisplayName" shownName.Parent = player -- у папки нет DisplayName, его роль играет ребёнок
for _, name in { "UserId", "GetNetworkPing" } do local part = Instance.new("StringValue") part.Name = name part.Parent = player end
local profile = { Data = {}, State = "active" }
for n, f in slices do profile.Data[n] = f() end
local people = { [player] = profile }
PlayerData.Get = function(p) return people[p] end
PlayerData.MarkDirty = function() end
local data = profile.Data.Game
P.starter(player, data)
require(LF.Policy).CanBuyPaidRandom = function() return not people.barred end
local function call(name, ...)
	local spec = calls[name]
	clock += 1 -- общий лимит запросов: проверка нажимает раз в секунду
	for i, v in spec.args do
		if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end
	end
	local ok, r = pcall(spec.handler, player, ...)
	return ok and r or { ok = false, code = "ERROR " .. tostring(r) }
end

-- Заезды: бот едет по тем же правилам, что клиент, и отдаёт куски ленты. Часы сервера идут вместе с лентой.
local Runs, Sim, Tape = require(G.Runs), require(RS.Shared.Sim), require(RS.Shared.Tape)
local now, signals = 0, {}
Runs.now = function() return now end
Runs.Suspect:Connect(function(_, kind) signals[kind] = (signals[kind] or 0) + 1 end)
local EMPTY = buffer.create(8)
-- o: secs сколько ехать, saves сколько раз спастись по-настоящему, away держаться от дикого зверя, hold не отдавать куски, before что сделать с кадром,
-- out и caught сколько длятся выход хранителя и поимка (у настоящего клиента 2.35 и 2.1).
local function ride(start, o)
	local s, reel, out = Sim.new(start.seed, start.stats, false, start.done, start.home, start.open, start.calm, start.learn), Tape.new(), {}
	local saves, saved, last = o.saves or 0, false, nil
	now += o.out or 2.35
	local function cut(final)
		local part, b = Tape.cut(reel, s)
		table.insert(out, { part, b })
		if final then last = { part, b } elseif not o.hold then calls["Run.Tape"].handler(player, part, b) end
	end
	while s.t < o.secs and not s.done do
		if s.caught then
			cut()
			if saves == 0 then break end
			saves -= 1 now += o.caught or 3
			call("Run.FreeRevive") -- раз за заезд бесплатно
			if saves > 0 then Runs.grantRevive(player) end
			saved = true
		end
		local w = s.wild
		local want = if w then (if o.away then (if w.x > 0 then -20 else 20) else w.x) else 20 * math.sin(s.t)
		local input = { steer = Sim.toward(s, want), jump = false, nitro = s.energy > 0.8, revive = saved }
		saved = false
		if o.pilot then
			local to, jump, duck = PILOT.read(s, o.pilot, 1)
			input.steer, input.jump, input.duck = Sim.toward(s, to), jump, duck
		end
		if o.before then o.before(input, s) end
		local dt, eaten = Tape.write(reel, 1 / 60, (o.dt or 1 / 60), input)
		Tape.ride(s, dt, eaten)
		now += o.real or 1 / 60
		if Tape.full(reel) then cut() end
	end
	cut(true)
	return s, out, last
end
local function heat() for _, kind in { "bad", "fast", "rate", "revive", "gift", "drift", "late" } do if signals[kind] then return kind end end return "нет" end

local r = call("Run.Start")
check("первый старт — погоня", r.ok and r.data.intro, r.code)
Runs.leave(player) -- новичок вышел посреди начала
check("вышел из начала: награды нет, прогресс цел", not data.Intro and data.Runs == 0 and #data.Nests == 0 and r.data.stats ~= nil, data.Runs)
r = call("Run.Start") check("вернулся: начало идёт снова", r.ok and r.data.intro, r.code)
r = call("Run.Finish", 1, EMPTY)
check("финиш погони: 100 монет и яйцо", r.ok and r.data.coins == 100 and #data.Nests == 1, r.code)
check("первое яйцо через 5 секунд", data.Nests[1].at - os.time() <= 5)
do -- подарок первым двумстам: плашка и космическое яйцо
	local W, cell, down = require(G.Welcome), nil, true
	W.write = function(change) if down then return false end return (pcall(function() cell = change(cell) or cell end)) end
	check("новичок в очереди за подарком", data.Early == -1, data.Early)
	W.give(player) check("до первого яйца подарка нет", data.Early == -1 and cell == nil and #data.Nests == 1)
	local hatched = data.Hatched
	data.Hatched = 1
	W.give(player) check("хранилище молчит: ждёт дальше", data.Early == -1 and data.Tag == nil)
	down = false
	W.give(player) check("сразу не переспрашивает", cell == nil)
	task.wait(15.2)
	W.give(player)
	check("подарок пришёл: номер 1, VIP, яйцо", data.Early == 1 and data.Tag.Text == "VIP" and #data.Nests == 2 and data.Nests[2].egg == "egg_space" and data.Nests[2].at - os.time() > 3000, data.Early)
	check("плашку видят все", player:GetAttribute("Tag") == "FFFF00VIP", player:GetAttribute("Tag"))
	check("игроку сказали", pushes.Announce and pushes.Announce.kind == "welcome")
	W.give(player) check("второй раз не даёт", #data.Nests == 2)
	check("тот же игрок получает тот же номер", W.reserve(tostring(player.UserId)) == 1 and cell.N == 1)
	for i = 2, 200 do W.reserve("n" .. i) end
	check("двести первому нет", cell.N == 200 and W.reserve("n201") == 0 and W.reserve("n200") == 200)
	cell = "порча" check("испорченный список не раздаёт заново", W.reserve("n5") == nil)
	data.Nests[1].at = os.time() + 5 -- пятнадцать секунд прошло, а дальше проверяется рано открытое
	table.remove(data.Nests, 2) data.Tag, data.Hatched, pushes.Announce = nil, hatched, nil
end
r = call("Nest.Open", 1) check("рано открыть нельзя", r.code == "TooEarly", r.code)
data.Nests[1].at = 0
r = call("Nest.Open", 1) check("первое яйцо не ниже редкого", r.ok and table.find({ "snow_markhor", "frost_narwhal", "frost_mammoth" }, r.data.s), r.ok and (r.data.s .. ":" .. r.data.m) or r.code)
check("путь каюра двинулся", data.Journey.Step == 2 and pushes.Journey ~= nil, data.Journey.Step)
r = call("Nest.Skip", 1) check("skip", r.ok, r.code)
-- обычный заезд с подделкой результата
r = call("Run.Start") check("старт", r.ok and not r.data.intro, r.code)
local seed = r.data.seed
r = call("Run.Finish", 150000, 1e12, { 1001, 5 }, 5000, 5000, 20000, { 1, 1, 8 }, 5000, 8)
check("числа об успехах не принимаются", r.code == "BadArg1" or r.code == "BadArg2", r.code)
r = call("Run.Finish", 1, EMPTY) check("финиш без езды ничего не даёт", r.code == "NoRun" and data.Runs == 1, r.code)
r = call("Run.Finish", 1, EMPTY) check("финиш без старта отклонён", r.code == "NoRun")
-- честный: подменяем часы через большой Speed и ожидание невозможно, поэтому проверяем яйца напрямую
local n = 0
for i = 0, 20 do for _, it in Track.chunk(seed, i) do if it.kind == "egg" then n += 1 end end end
check("на трассе есть яйца, но не горстями", n >= 1 and n <= 4, n)
local Cur = require(LF.Currency)
Cur.Add(player, "Coins", 1000000, "t")
r = call("Tread.Buy") check("дорожка 2", r.ok and data.Tread == 2, r.code)
r = call("Up.Buy", "magnet") check("магнит", r.ok and data.Up.magnet == 1, r.code)
r = call("Sled.Buy", "sled_husky") check("нарты куплены и надеты", r.ok and data.Sled == "sled_husky" and P.runStats(player, data).basket == 2, r.code)
r = call("Sled.Buy", "sled_comet") check("комета закрыта до космоса", r.code == "Locked", r.code)
r = call("Sled.Buy", "sled_yeti") check("трон без шерсти не купить", r.code == "NotEnough", r.code)
Inventory.Add(player, "tuft", 5, { force = true })
r = call("Sled.Buy", "sled_yeti") check("трон йети за шерсть, сила от нарт", r.ok and data.Sled == "sled_yeti" and P.runStats(player, data).basket == 2, r.code)
r = call("Sled.Wear", "sled_aurora") check("чужие сани не надеть", r.code == "NotOwned", r.code)
people.barred = true
r = call("Trade.Buy", 1) check("где случайное за деньги запрещено, яйцо у торговца не купить", r.code == "Restricted", r.code)
people.barred = nil
r = call("Trade.Buy", 3) check("торговец продал лакомства", r.ok and r.data.item == "treat", r.code)
call("Trade.Buy", 3) call("Trade.Buy", 3)
r = call("Trade.Buy", 3) check("товар кончился", r.code == "SoldOut", r.code)
local uid = data.Team[1]
r = call("Pets.Feed", uid) check("лакомство растит зверя", r.ok and r.data.level > 1 and data.Pets[uid].x >= 900, r.code)
-- тренировка вдвоём: часы сервера подменить нельзя, поэтому ждём по-настоящему, но недолго
local Rules = require(RS.Shared.Drill)
local pup = P.addPet(data, "leaf_pangolin", "normal")
local cub = data.Pets[pup]
r = call("Drill.Pull", 5, 0) check("тянуть без тренировки нельзя", r.code == "Late", r.code)
r = call("Drill.Start", "00000000-0000-0000-0000-000000000000") check("чужого зверя не потренировать", not r.ok, r.code)
r = call("Drill.Start", pup) check("тренировка началась", r.ok and r.data.s == "leaf_pangolin" and r.data.best == 0, r.code)
local boards = Rules.boards(r.data.seed)
r = call("Drill.Pull", 60, 0) check("лишние рывки не засчитаны", r.ok and r.data.meters <= Rules.RATE * 1.5, r.ok and r.data.meters or r.code)
local had = r.data.meters
r = call("Drill.Pull", 0, 3) check("табличка, которой ещё нет, не засчитана", r.ok and r.data.meters == had, r.ok and r.data.meters or r.code)
task.wait(boards[1].at)
r = call("Drill.Pull", 0, 1) check("первая табличка ×1,5", r.ok and math.abs(r.data.meters - had - 1.5) < 0.01, r.ok and (r.data.meters - had) or r.code)
r = call("Drill.Pull", 0, 1) check("одна табличка один раз", r.ok and math.abs(r.data.meters - had - 1.5) < 0.01, r.ok and (r.data.meters - had) or r.code)
local was = cub.x
check("помощь ×100 растит зверя", grants.Pull100(player, profile, {}) == true and cub.x - was == Rules.helpXp(PetData.level(was), 100) and pushes["Drill.Help"].mult == 100, cub.x - was)
r = call("Drill.Stop") check("итог: метры и рекорд", r.ok and r.data.meters == math.floor(had + 1.5) and cub.b == r.data.meters, r.ok and r.data.meters or r.code)
r = call("Drill.Stop") check("итог можно спросить ещё раз", r.ok and r.data.meters == cub.b, r.ok and r.data.meters or r.code)
r = call("Drill.Start", pup) check("зверь устал до новой трассы", r.code == "Tired", r.code)
was = cub.x
check("помощь, оплаченная до конца, достаётся тому же зверю", data.Help == pup and grants.Pull50(player, profile, {}) == true and cub.x > was and pushes["Drill.Help"].uid == pup and pushes["Drill.Help"].s == "leaf_pangolin", pushes["Drill.Help"].uid)
cub.t = nil call("Drill.Start", pup)
r = call("Drill.Stop") check("ни разу не потянул: зверь не устал", r.ok and r.data.meters == 0 and cub.t == nil, cub.t)
do
	local team, treats = data.Team, Inventory.Count(player, "treat")
	data.Team, data.Help = { uid }, nil
	local x = data.Pets[uid].x
	check("кого тренировали, неизвестно: помощь тому, кто в упряжке, и он назван", grants.Pull50(player, profile, {}) == true and data.Pets[uid].x > x and pushes["Drill.Help"].uid == uid)
	data.Pets[uid].x = 18000 pushes.Journey = nil
	check("растить некого: лакомства и слова об этом", grants.Pull50(player, profile, {}) == true and Inventory.Count(player, "treat") == treats + 2 and pushes.Journey.help == true, Inventory.Count(player, "treat") - treats)
	data.Pets[uid].x, data.Team = x, team
end
cub.t = nil cub.x = 18000
r = call("Drill.Start", pup) check("взрослого не тренируют", r.code == "Max", r.code)
data.Pets[pup] = nil
-- лента заезда: сервер едет сам и верит только нажатиям
do
	local far, last = Balance.maxDistance(Balance.runStats(0, {}, Balance.sleds.sled_start), 900, 0)
	check("стоя в лагере, далеко не уехать", far < 10500 and last < 200, `{far} за {last} с`)
	workspace:SetAttribute("TrackSeed", 5) -- трасса от часов иногда такая, что бот зверя не догоняет: здесь нужна одна и та же
	local wild = Track.wild(workspace:GetAttribute("TrackSeed"))
	local wasSpeed = data.Speed
	data.Speed = 20000
	data.Settings.l_mush = nil
	local function begin() signals = {} now += 100 return call("Run.Start", 1).data end
	local function finish(last) local clock = os.clock() local r = call("Run.Finish", last[1], last[2]) return r, os.clock() - clock end

	local runs = data.Runs
	local s, out, last = ride(begin(), { secs = 60, away = true, before = function(_, s) if s.t > 10 then data.Speed = 1e9 data.Up.nitro = 9 end end })
	data.Speed, data.Up.nitro = 20000, nil
	r = finish(last)
	check("честный заезд: расстояние с сервера, покупки посреди дороги его не меняют", r.ok and r.data.distance == math.floor(s.d) and data.Best >= r.data.distance and data.Runs == runs + 1, r.ok and r.data.distance or r.code)
	check("ушедший зверь запомнен для лассо", r.ok and r.data.lost_pet == wild[1].pet, r.ok and tostring(r.data.lost_pet) or r.code)
	check("яйца только подобранные, по корзине", r.ok and #r.data.eggs == math.min(#s.eggs, P.runStats(player, data).basket) and r.data.lost == #s.eggs - #r.data.eggs, `{#s.eggs} сервер {#r.data.eggs} {r.data.lost} корзина {P.runStats(player, data).basket}`)
	check("честный заезд без сигналов", heat() == "нет", heat())
	check("в заезде копится тренировка, после него нет", not Runs.isRunning(player) and not Runs.isRiding(player))

	s, out, last = ride(begin(), { secs = 60 })
	check("дикий зверь приручён", table.find(s.got, 1) ~= nil)
	r = finish(last) check("дикий зверь пойман один раз", r.ok and #r.data.wild == #s.got and r.data.wild[1] ~= nil and r.data.wild[1].s == wild[1].pet, r.ok and #r.data.wild or r.code)
	s, out, last = ride(begin(), { secs = 60 })
	r = finish(last) check("второй раз на той же трассе нельзя", r.ok and not table.find(s.got, 1) and #r.data.wild == #s.got, r.code)

	-- куски потерялись, пришли дважды, не по порядку, оборвались
	local start = begin()
	s, out, last = ride(start, { secs = 20, hold = true })
	local send = calls["Run.Tape"].handler
	send(player, unpack(out[2])) send(player, unpack(out[1])) send(player, unpack(out[1])) send(player, unpack(out[2])) send(player, unpack(out[2]))
	send(player, out[1][1], out[5][2]) -- чужой кусок под старым номером
	for i = 3, #out - 1 do if i % 2 == 1 and out[i + 1] and i + 1 < #out then send(player, unpack(out[i + 1])) send(player, unpack(out[i])) elseif i % 2 == 1 then send(player, unpack(out[i])) end end
	local waited r, waited = finish(last)
	check("повторы и чужой порядок ничего не меняют", r.ok and r.data.distance == math.floor(s.d) and heat() == "нет", r.ok and (r.data.distance .. " и " .. math.floor(s.d) .. ", " .. heat()) or r.code)
	check("ничего не потеряно: ждать нечего", waited < 0.5, waited)

	s, out, last = ride(begin(), { secs = 20, hold = true })
	for i = 1, #out - 1 do if i ~= 12 then send(player, unpack(out[i])) end end
	task.delay(0.6, function() send(player, unpack(out[12])) end)
	r, waited = finish(last)
	check("опоздавший кусок дождались", r.ok and r.data.distance == math.floor(s.d) and waited > 0.5 and waited < 1.5, r.ok and `{r.data.distance}, {waited} с` or r.code)

	s, out, last = ride(begin(), { secs = 20, hold = true })
	for i = 1, #out - 1 do if i ~= 12 then send(player, unpack(out[i])) end end
	r, waited = finish(last)
	check("пропавший кусок: засчитано до него, ждали 2 секунды", r.ok and r.data.distance < s.d and r.data.distance > 300 and waited > 1.9 and waited < 2.6, r.ok and `{r.data.distance} из {math.floor(s.d)}, {waited} с` or r.code)

	start = begin()
	s, out, last = ride(start, { secs = 20, hold = true })
	local half = buffer.create(buffer.len(out[8][2]) - 200) buffer.copy(half, 0, out[8][2], 0, buffer.len(half))
	local torn = buffer.create(41) buffer.copy(torn, 0, out[8][2], 0, 41)
	check("оборванный кусок отклонён", not calls["Run.Tape"].args[2](torn))
	out[8][2] = half
	for i = 1, #out - 1 do send(player, unpack(out[i])) end
	-- Без последних кадров куска сани едут иначе, и дальше, и ближе: сравниваем с такой же короткой лентой, а не с целой.
	local own = Sim.new(start.seed, start.stats, false, start.done, start.home, start.open, start.calm, start.learn)
	for i = 1, #out do for k = 0, Tape.frames(out[i][2]) - 1 do Tape.ride(own, Tape.read(out[i][2], k)) end end
	r = finish(last) check("укороченный кусок: сигнал о расхождении, итог свой", r.ok and signals.drift == 1 and r.data.distance == math.floor(own.d), r.ok and `{r.data.distance} и {math.floor(own.d)}, {heat()}` or r.code)

	-- миры
	local Zones = require(RS.Shared.Zones)
	data.Speed, data.Best, data.World = 0, 0, 1
	now += 60
	start = call("Run.Start", 3).data check("закрытый мир не выбрать", start.home == 1 and start.open == 1, start.home)
	Runs.leave(player) now += 60
	data.Speed = Zones.list[3].need
	start = call("Run.Start", 2).data check("скорости хватает, но сам не доезжал: старт с начала", start.home == 1 and start.open == 3, `{start.home} {start.open}`)
	Runs.leave(player) now += 60
	data.Best = Zones.list[3].start + 10
	start = call("Run.Start", 2).data check("мир выбран", start.home == 2 and start.open == 3 and data.World == 3, `{start.home} {start.open}`)
	Runs.leave(player) now += 60
	start = call("Run.Start").data check("без выбора самый дальний", start.home == 3, start.home)
	Runs.leave(player)
	data.Speed = 0 now += 60
	start = call("Run.Start", 3).data check("после перерождения старт сначала, а миры открыты", start.home == 1 and start.open == 3, `{start.home} {start.open}`)
	-- На лес хватает, а доехать ещё не вышло: без выбора едем от ворот леса, по выбору с начала.
	local kept = { data.Speed, data.Best }
	Runs.leave(player) now += 60
	data.Speed, data.Best = Zones.list[2].need, 4000
	start = call("Run.Start").data
	local near = Sim.new(start.seed, start.stats, false, start.done, start.home, start.open, start.calm, start.learn)
	check("на лес хватает: старт перед его воротами", start.home == 1.5 and near.from == Balance.NEAR and near.d == Balance.NEAR and near.home == 1 and near.zone == 1, `{start.home} {near.from}`)
	s, out, last = ride(start, { secs = 8 })
	r = finish(last) check("с середины платят только за проеханное", r.ok and r.data.trip == r.data.distance - Balance.NEAR and data.Best == r.data.distance, r.code or r.data.trip)
	data.Best = 4000 now += 60
	start = call("Run.Start", 1).data check("первый мир выбран: старт с самого начала", start.home == 1, start.home)
	data.Speed, data.Best = kept[1], kept[2]
	Runs.leave(player)
	check("номер мира не выдумать", not calls["Run.Start"].args[1](9) and not calls["Run.Start"].args[1](1.5) and calls["Run.Start"].args[1](nil))
	data.Speed, data.Best, data.World = 5e5, Zones.list[2].start + 10, 1
	local own = { data.Up.runners, data.Sled, data.Sleds.sled_comet }
	data.Up.runners, data.Sleds.sled_comet = 25, true
	local gated = false
	for _ = 1, 12 do -- до закрытых ворот доезжает не каждый заезд
		now += 60
		signals = {}
		start = call("Run.Start", 2).data
		s, out, last = ride(start, { secs = 300, pilot = {} })
		r = finish(last)
		if s.done then gated = true break end
	end
	check("закрытые ворота кончают заезд миром", gated and r.ok and r.data.gate == 3 and r.data.distance == math.floor(s.d) and r.data.trip == r.data.distance - Balance.startAt(2) and heat() == "нет", r.ok and `{s.done} {r.data.distance} {r.data.trip} {r.data.gate} {heat()}` or r.code)
	now += 60 data.World = 1
	data.Up.runners, data.Sleds.sled_comet = own[1], own[3]

	-- обрыв заезда
	runs = data.Runs data.Best = 0
	s, out, last = ride(begin(), { secs = 30 })
	local again = call("Run.Start")
	check("новый старт закрыл прежний заезд по засчитанному", again.ok and data.Runs == runs + 1 and data.Best > 1000 and data.Best <= math.floor(s.d), data.Best)
	r = call("Run.Finish", 1, EMPTY) check("второй раз за тот же заезд не платят", r.code == "NoRun" and data.Runs == runs + 1, r.code)
	data.Best = 0
	s = ride(begin(), { secs = 30 })
	Runs.leave(player) check("вышел посреди заезда: засчитано", data.Runs == runs + 2 and data.Best > 1000 and data.Best <= math.floor(s.d) and player:GetAttribute("Running") == false, data.Best)
	Runs.leave(player) check("выйти дважды нельзя", data.Runs == runs + 2)

	-- спасения
	data.Speed = 0
	s, out, last = ride(begin(), { secs = 300, saves = 2 })
	r = finish(last) check("два настоящих спасения приняты", s.revives == 2 and r.ok and r.data.distance == math.floor(s.d) and heat() == "нет", r.ok and `{r.data.distance}, {heat()}` or r.code)
	local far = 0
	s, out, last = ride(begin(), { secs = 300, before = function(input, s) if s.caught then input.revive = true end far = s.d end })
	local fake = Tape.new() Tape.write(fake, 1, 1 / 60, { steer = 0, jump = false, nitro = false, revive = true })
	for _ = 1, 120 do Tape.write(fake, 1, 1 / 60, { steer = 0, jump = false, nitro = false }) end
	now += 5
	local _, b = Tape.cut(fake, s)
	check("до выдуманного спасения сторож никого не трогал", #kicked == 0 and profile.Data.Watch.Strikes == 0)
	r = finish({ last[1], b }) check("выдуманное спасение не принято", signals.revive == 1 and r.ok and r.data.distance == math.floor(s.d), r.ok and `{r.data.distance}, {heat()}` or r.code)
	task.wait(0.1) check("за выдуманное спасение выход", #kicked == 1 and profile.Data.Watch.Strikes == 1 and profile.Data.Watch.Rule == "revive", profile.Data.Watch.Rule)
	table.clear(kicked) profile.Data.Watch.Strikes = 0

	-- часы и частота
	data.Speed = 20000
	s, out, last = ride(begin(), { secs = 60, real = 1 / 120 })
	r = finish(last) check("ускоренная вдвое лента остановлена", signals.fast == 1 and r.ok and r.data.distance < s.d * 0.5, r.ok and `{r.data.distance} из {math.floor(s.d)}` or r.code)
	s, out, last = ride(begin(), { secs = 0.5, dt = 1 / 100000, real = 1 / 100000 })
	r = finish(last) check("пустые кадры тысячами остановлены", signals.rate == 1, heat())
	start = begin() now += 5
	b = buffer.create(12) buffer.writeu16(b, 0, 65535)
	send(player, 1, b) check("кадр невозможной длины", signals.bad == 1, heat())
	r = call("Run.Finish", 2, EMPTY) check("после остановки ничего не засчитано и не ждём", r.code == "NoRun", r.code)

	-- Сцены между заездами: кто их пропускает, едет больше заездов в час, чем показывает игра.
	data.Speed = 0
	s, out, last = ride(begin(), { secs = 20, out = 0 })
	r = finish(last) check("без выхода хранителя лента остановлена", signals.fast == 1 and not r.ok, `{heat()} {r.code}`)
	data.FreeRevive = -1
	s, out, last = ride(begin(), { secs = 300, saves = 1, caught = 0 })
	r = finish(last) check("спасение без сцены поимки остановлено", signals.fast == 1 and r.ok and r.data.distance < s.d - 100, r.ok and `{r.data.distance} из {math.floor(s.d)}` or r.code)
	s, out, last = ride(begin(), { secs = 300 })
	r = finish(last) check("заезд до поимки без сигналов", s.caught and heat() == "нет" and r.data.distance == math.floor(s.d), heat())
	start = call("Run.Start", 1).data -- сразу, сцены поимки не было
	s, out, last = ride(start, { secs = 20 })
	r = finish(last) check("следующий заезд раньше конца сцены остановлен", signals.fast == 1 and not r.ok, `{heat()} {r.code}`)
	s, out, last = ride(begin(), { secs = 300 })
	r = finish(last) now += 2.1
	start = call("Run.Start").data
	s, out, last = ride(start, { secs = 20 })
	r = finish(last) check("сразу после сцены ехать можно", heat() == "нет" and r.ok and r.data.distance == math.floor(s.d), heat())
	-- Лента собрана заранее и сдана потом: засчитана, но в журнале видна.
	start = begin() now += 70
	table.clear(journal)
	s, out, last = ride(start, { secs = 20 })
	r = finish(last) check("лента отстала на минуту: строка в журнале, заезд засчитан", signals.late == 1 and r.ok and r.data.distance == math.floor(s.d) and #journal == 1 and string.find(journal[1], "late") ~= nil, journal[1] or heat())

	-- Погода берётся та, при которой выехали.
	local Weather, Quests = require(RS.Shared.Weather), data.Quests.List
	local sky, window, roll, luck = Weather.of, P.window(), Eggs.mutation, 0
	Weather.of = function(w) local one = table.clone(sky(0)) one.coins, one.luck, one.mutation = 1, 1, 1 if w == window + 1 then one.coins, one.luck, one.mutation = 3, 7, 11 end return one end
	Eggs.mutation = function(_, x) luck = x return "normal" end
	data.Speed = 20000
	require(G.Fallen).marks = function() return {} end -- ноги у дороги дают свои монеты, здесь сравниваются дождь и сухо
	local function under(from, to)
		workspace:SetAttribute("Window", window + from) data.Wild.Got = {} luck = 0
		local s, _, last = ride(begin(), { secs = 40 })
		workspace:SetAttribute("Window", window + to)
		local shown = P.view(player, data).coinMult
		local r = finish(last)
		local base = Balance.distanceCoins(s.d) + s.coins * (1 + s.stats.coins)
		return r.data.coins, luck, math.floor(base * shown), r.data.coins / base
	end
	local dry, dryLuck, dryShown, dryRate = under(0, 0)
	local late, lateLuck, lateShown, lateRate = under(0, 1)
	local wet, wetLuck, wetShown, wetRate = under(1, 0) -- трасса каждый раз своя, поэтому сравниваем монеты на одну собранную
	workspace:SetAttribute("Window", window) Weather.of, Eggs.mutation = sky, roll
	check("финиш под золотым дождём не утраивает заезд, начатый без него", dry > 0 and math.abs(lateRate / dryRate - 1) < 0.05 and lateLuck == dryLuck and dryLuck > 0, `{dry} и {late}, удача {dryLuck} и {lateLuck}`)
	check("выехал под дождём: он держится до финиша", math.abs(wetRate / dryRate - 3) < 0.1 and math.abs(wetLuck / dryLuck - 11) < 0.01, `{wetRate / dryRate}, удача {wetLuck / dryLuck}`)
	check("на экране тот же множитель", math.abs(dryShown - dry) <= 1 and math.abs(lateShown - late) <= 1 and math.abs(wetShown - wet) <= 1, `{dryShown}/{dry} {lateShown}/{late} {wetShown}/{wet}`)

	-- «Проедь 5 заездов» это заезды до поимки, а не сто метров и финиш.
	data.Quests.List = { { id = "runs5", have = 0, goal = 5, claimed = false } }
	s, out, last = ride(begin(), { secs = 5 })
	r = finish(last) check("брошенный заезд в дела не идёт", r.ok and data.Quests.List[1].have == 0, data.Quests.List[1].have)
	data.Speed = 0
	s, out, last = ride(begin(), { secs = 300 })
	now += 15 check("окно спасения: тренировка погони", Runs.isRiding(player)) now -= 15
	finish(last) check("заезд до поимки идёт", s.caught and data.Quests.List[1].have == 1, data.Quests.List[1].have)
	data.Quests.List = Quests

	-- Потерянные яйца во время события: яйцо йети в корзину не входит и потерь не уменьшает.
	data.Speed, Balance.sleds.sled_husky.basket = 20000, 0 -- яйца редкие, поэтому мест нет совсем
	workspace:SetAttribute("YetiEvent", os.time() + 1000)
	s, out, last = ride(begin(), { secs = 90, away = true, before = function(input, s) -- за яйцами: на любой трассе их больше, чем мест
		for i = math.floor(s.d / Track.CHUNK), math.floor(s.d / Track.CHUNK) + 1 do for _, it in Sim.chunk(s, i) do
			if it.kind == "egg" and it.d > s.d and not s.taken[it.id] then input.steer = Sim.toward(s, it.x) return end
		end end
	end })
	workspace:SetAttribute("YetiEvent", 0)
	local basket = P.runStats(player, data).basket
	r = finish(last) check("потеряно яиц при событии", r.ok and #s.eggs > basket and #r.data.eggs == basket + 1 and r.data.lost == #s.eggs - basket, r.ok and `собрано {#s.eggs}, место {basket}, потеряно {r.data.lost}` or r.code)

	Balance.sleds.sled_husky.basket = 2

	-- подарок урока
	check("урок ещё не пройден", not data.Settings.l_mush)
	local gave = 0
	s, out, last = ride(begin(), { secs = 15, before = function(input, s) if s.t > 5 and gave == 0 then gave = 1 input.gift = true end end })
	r = finish(last) check("полная шкала из урока принята и урок засчитан", heat() == "нет" and data.Settings.l_mush == true and r.ok and r.data.distance == math.floor(s.d), heat())
	call("Setting", "l_mush", false)
	s, out, last = ride(begin(), { secs = 15, before = function(input, s) if s.t > 5 and gave == 1 then gave = 2 input.gift = true end end })
	r = finish(last) check("второй раз шкалу не подарить, даже сняв метку урока", signals.gift == 1 and not data.Settings.l_mush, heat())

	-- цена: восемь игроков, минута заезда, куски по секунде
	local tapes = {}
	for i = 1, 8 do start = begin() _, tapes[i] = ride({ seed = start.seed + i, stats = start.stats, done = {} }, { secs = 60, hold = true }) end
	local states = {} for i = 1, 8 do states[i] = Sim.new(start.seed + i, start.stats, false, {}) end
	local cost, top = 0, 0
	for part = 1, 60 do for i = 1, 8 do
		local one = tapes[i][part]
		local clock = os.clock()
		if one then for k = 0, Tape.frames(one[2]) - 1 do local dt, input = Tape.read(one[2], k) Tape.ride(states[i], dt, input) end end
		clock = os.clock() - clock cost += clock top = math.max(top, clock)
	end end
	local size, count = 0, 0 for i = 1, 8 do for _, one in tapes[i] do size += buffer.len(one[2]) count += 1 end end
	check("цена проигрывания: 8 игроков", cost / 60 < 0.02, string.format("%.2f мс на секунду заезда на всех, самый долгий кусок %.2f мс, байт в куске %d", cost / 60 * 1000, top * 1000, size / count))
	data.Wild.Got = {}
	s, out, last = ride(begin(), { secs = 30, away = true })
	finish(last) -- ушедший зверь: ниже на него действует «Лассо»
	data.Speed = wasSpeed
end
r = call("Up.Buy", "hack") check("чужой ключ отклонён", r.code == "BadArg1")
r = call("Rebirth") check("рано переродиться", r.code == "NotEnough")
do -- «Путь каюра»: сделанное до цели засчитано, начатое не теряется. Альбом без купленных за Robux
	local Journey, kept, did, index, album = require(G.Journey), data.Journey, data.Did, data.Index, data.Album
	data.Did, data.Journey = {}, { Step = 1000, Have = 0 }
	Journey.report(player, "wild", 1)
	local at = nil for i, step in Steps.steps do if step.kind == "wild" and not at then at = i end end
	data.Journey = { Step = at, Have = 0 } P.changed(player)
	check("зверь пойман раньше цели: засчитан", data.Journey.Step > at, data.Journey.Step)
	data.Did, data.Journey = {}, { Step = 1000, Have = 0 }
	for i, step in Steps.steps do if step.kind == "wild" and step.goal == 4 then data.Journey = { Step = i, Have = 2 } end end
	local step = data.Journey.Step
	P.changed(player) local held = data.Journey.Have
	Journey.report(player, "wild", 1)
	check("прежний счёт цели сохранён", held == 2 and data.Journey.Step == step and data.Journey.Have == 3, `{held} {data.Journey.Have}`)
	data.Index, data.Album = {}, 1000
	for id in PetData.pets do data.Index[id .. ":normal"] = true end
	check("альбом полон без купленных", P.species(data) == PetData.FREE and PetData.FREE == #PetData.order - 6, P.species(data))
	data.Journey, data.Did, data.Index, data.Album = kept, did, index, album
	local Stats, road = require(G.Stats), data.Road
	check("путь новичка в аналитике идёт по делам", road >= 50, road) -- номера с 41: docs/first.md
	data.Road = 0 Stats.look(player, data) check("игравший раньше новичком не считается", data.Road == 40 + #Stats.ROAD, data.Road)
	data.Road = road
	local need = {} for i = 0, 40 do table.insert(need, Balance.rebirthNeed(i)) end
	local up = need[41] < Balance.MAX_STAT for i = 2, 16 do up = up and need[i] > need[i - 1] end
	check("перерождения не упираются в предел скорости", up, need[41])
end
data.Speed, data.Best = 31000, 100
r = call("Rebirth") check("до леса не перерождаются", r.code == "NotEnough", r.code)
data.Best = math.max(data.Best, Balance.REBIRTH_FROM)
r = call("Rebirth") check("перерождение", r.ok and data.Rebirths == 1 and data.Speed == 0 and Cur.Get(player, "Coins") == 0, r.code)
for _ = 1, 4 do P.addPet(data, "frost_jerboa", "normal") end
r = call("Pets.Fuse", "frost_jerboa", "normal") check("слияние 4 в 1", r.ok and r.data.m == "ice", r.code)
r = call("Team.Best") check("лучшие в упряжку", r.ok and #data.Team >= 2, #data.Team)
r = call("Team.Toggle", data.Team[1]) check("снять питомца", r.ok, r.code)
Inventory.Add(player, "potion_speed", 1)
local before = P.rate(player, data)
r = call("Potion.Use", "potion_speed") check("зелье удвоило тренировку", r.ok and math.abs(P.rate(player, data) / before - 2) < 0.01, r.code)
r = call("Daily.Status") check("ежедневная награда", r.ok, r.code)
r = call("Daily.Claim") check("ежедневная награда забрана", r.ok, r.code)
for name, grant in grants do
	local ok, res = pcall(grant, player, profile, {})
	if name ~= "YetiEvent" and name ~= "SkipHatch" then check("товар " .. name, ok and res == true, res) end
end
local count = 0
for _ in Config.Receipts.products do count += 1 end
local have = 0
for _ in grants do have += 1 end
check("у каждого товара есть выдача", count == have, count .. "/" .. have)
r = call("State.Get") check("состояние клиента", r.ok and r.data.stats ~= nil, r.code)
for _ = 1, 8 do P.addPet(data, "leaf_pangolin", "normal") end
r = call("Pets.FuseAll") check("слить всё", r.ok and r.data.count >= 2, r.ok and r.data.count or r.code)
-- наборы: состав из Packs, след, один раз досылка прежним покупателям
do
	local Packs, Store = require(RS.Shared.Packs), require(G.Store)
	local old, bought = table.clone(data), profile.Data.Purchases
	for _, pack in Packs.list do
		local function mine() local best for _, pet in data.Pets do if pet.s == pack.pet and (not best or pet.x > best.x) then best = pet end end return best end
		local function have() local out = {} for _, id in Packs.ITEMS do out[id] = Inventory.Count(player, id) end return out end
		local function more(was, need) for _, id in Packs.ITEMS do if Inventory.Count(player, id) ~= was[id] + math.max(0, need(id)) then return false end end return true end
		data.Pets, data.Team, data.Packs = {}, {}, {}
		P.addPet(data, "snow_markhor", "normal")
		P.equipBest(player, data)
		local was, coins, speed = have(), Cur.Get(player, "Coins"), data.Speed
		check(pack.key .. ": выдача прошла", grants[pack.key](player, profile, {}) == true)
		check(pack.key .. ": зверь нужного уровня и сразу в упряжке", mine() and PetData.level(mine().x) == pack.level and #data.Team == 2, mine() and PetData.level(mine().x))
		check(pack.key .. ": вещи", more(was, function(id) return pack.items[id] or 0 end))
		check(pack.key .. ": час скорости уже с новым зверем", data.Speed - speed >= P.rate(player, data) * 3600 * pack.hours * 0.99, data.Speed - speed)
		check(pack.key .. ": монеты", Cur.Get(player, "Coins") - coins >= math.max(400, Balance.distanceCoins(data.Best)) * pack.races, Cur.Get(player, "Coins") - coins)
		check(pack.key .. ": след виден всем", player:GetAttribute("Flair") == pack.key, player:GetAttribute("Flair"))
		-- Купил прежний набор: зверь первого уровня, вещи старые, отметки нет.
		profile.Data.Purchases = { [pack.key] = 1 }
		check(pack.key .. ": новому покупателю досылать нечего", Store.top(player, profile) == false)
		data.Packs = {}
		mine().x = 0
		local n = P.petCount(data)
		was, coins, speed = have(), Cur.Get(player, "Coins"), data.Speed
		check(pack.key .. ": прежнему досылается", Store.top(player, profile) == true)
		check(pack.key .. ": его зверь дорос, второго нет", P.petCount(data) == n and PetData.level(mine().x) == pack.level)
		check(pack.key .. ": вещей ровно недостающее", more(was, function(id) return (pack.items[id] or 0) - (pack.was.items[id] or 0) end))
		check(pack.key .. ": скорость и монеты досланы", data.Speed > speed and Cur.Get(player, "Coins") > coins)
		coins, was = Cur.Get(player, "Coins"), have()
		check(pack.key .. ": второй раз не приходит", Store.top(player, profile) == false and Cur.Get(player, "Coins") == coins and more(was, function() return 0 end))
		check(pack.key .. ": отметка переживает проверку сохранения", #require(G.Save).check(profile.Data) == 0 and data.Packs[pack.key] == Packs.VERSION)
		-- Отпустил зверя и купил прежний набор: приходит нынешний зверь.
		data.Packs, data.Pets, data.Team = {}, {}, {}
		P.addPet(data, "snow_markhor", "normal")
		check(pack.key .. ": отпустил зверя, пришёл новый", Store.top(player, profile) == true and mine() ~= nil and PetData.level(mine().x) == pack.level)
	end
	profile.Data.Purchases = {}
	check("не покупал: ничего не приходит", Store.top(player, profile) == false)
	check("предложение: сегодня ещё не было", P.view(player, data).offered == false)
	r = call("Offer.Seen") check("предложение: день запомнен", r.ok and P.view(player, data).offered == true, r.code)
	data.Offered -= 1 check("предложение: завтра снова можно", P.view(player, data).offered == false)
	data.Packs, data.Pets, data.Team, profile.Data.Purchases = {}, old.Pets, old.Team, bought
	P.changed(player)
end
-- ступени: шанс, сила, слияние, способность в заезде, сохранение
do
	local n, seen = 400000, {}
	for i = 1, n do local g = Eggs.tier((i - 0.5) / n, 1) if g then seen[g] = (seen[g] or 0) + 1 end end
	local bad = {}
	for id, t in PetData.TIER do if math.abs((seen[id] or 0) / n - t.chance) > 2 / n then table.insert(bad, id) end end
	check("ступени: шанс как в таблице", #bad == 0, table.concat(bad, " "))
	check("ступени: удача 2 удваивает шанс", Eggs.tier(0.1, 1) == nil and Eggs.tier(0.1, 2) == "lucky" and Eggs.tier(0.02, 1) == "mythic")
	local up = true for i, id in PetData.TIER_ORDER do local a, b = PetData.TIER[id], PetData.TIER[PetData.TIER_ORDER[i + 1]] up = up and a.order == i and (not b or (a.chance > b.chance and a.mult < b.mult)) end check("ступени: реже значит сильнее", up and #PetData.TIER_ORDER == 8)
	check("ступени: сила", PetData.power("storm_wolf", "gold", 0, "eternal") == PetData.power("storm_wolf", "gold", 0) * 20)
	local pets, team = data.Pets, data.Team
	data.Pets, data.Team = {}, {}
	local a, b = P.addPet(data, "leaf_pangolin", "normal", 0, "mythic"), P.addPet(data, "leaf_pangolin", "normal", 0, "celestial")
	for _ = 1, 2 do P.addPet(data, "leaf_pangolin", "normal") end
	r = call("Pets.FuseAll") check("слить всё: вторую ступень не тратит", r.code == "NotEnough" and data.Pets[a] and data.Pets[b], r.code)
	r = call("Pets.Fuse", "leaf_pangolin", "normal") check("слияние руками: остаётся лучшая ступень", r.ok and r.data.g == "celestial" and data.Pets[r.data.uid].g == "celestial" and P.petCount(data) == 1, r.code)
	for _ = 1, 7 do P.addPet(data, "leaf_pangolin", "normal") end P.addPet(data, "leaf_pangolin", "normal", 0, "mythic")
	r = call("Pets.FuseAll")
	local tiers = 0 for _, pet in data.Pets do if pet.g then tiers += 1 end end
	check("слить всё: обе ступени целы", r.ok and tiers == 2, tiers)
	data.Pets, data.Team = {}, {}
	local plain = P.addPet(data, "storm_wolf", "normal") data.Team = { plain }
	local s0 = P.runStats(player, data)
	data.Pets[plain].g = "eternal" local s1 = P.runStats(player, data)
	check("вечный: магнит, щит, рывок, яйцо, монеты", s1.magnet == s0.magnet + 9 and s1.shields == s0.shields + 2 and s1.basket == s0.basket + 1 and math.abs(s1.nitro - s0.nitro - 1) < 1e-9 and math.abs(s1.coins - s0.coins - 0.25) < 1e-9)
	local two = P.addPet(data, "storm_wolf", "normal", 0, "mythic") data.Team = { plain, two }
	check("одинаковые прибавки не складываются", P.runStats(player, data).magnet == s1.magnet)
	-- звери наборов: сила считается от сильнейшего, умение работает в заезде
	local Sim = require(RS.Shared.Sim)
	local big = P.addPet(data, "astral_leviathan", "normal", 90000) data.Team = { big }
	local one = P.runStats(player, data)
	local top, bull, cobra = Balance.teamPower(P.team(player, data)), P.addPet(data, "shatter_bull", "normal"), P.addPet(data, "hoop_cobra", "normal")
	data.Team = { big, bull } check("бык силён как сильнейший", math.abs(Balance.teamPower(P.team(player, data)) / top - 2) < 1e-6, Balance.teamPower(P.team(player, data)) / top)
	local ram = P.runStats(player, data)
	local small = P.addPet(data, "frost_jerboa", "normal") data.Team = { big, small } local pair = Balance.teamPower(P.team(player, data)) / top
	data.Team = { big, small, cobra } check("слабый сосед кобру не ослабляет", math.abs(Balance.teamPower(P.team(player, data)) / top - pair - 1) < 1e-6, Balance.teamPower(P.team(player, data)) / top)
	do -- обычный чуть слабее сильнейшего: кобра равна ему, но не ниже половины
		local PetData, mid = require(RS.Shared.PetData), 0
		for x = 0, 90000, 500 do local k = PetData.power("astral_leviathan", "normal", x) / top if k >= 0.6 and k < 0.9 then mid = x break end end
		local other = P.addPet(data, "astral_leviathan", "normal", mid) local k = PetData.power("astral_leviathan", "normal", mid) / top
		data.Team = { big, other, cobra } check("кобра не слабее второго сильного", k >= 0.6 and math.abs(Balance.teamPower(P.team(player, data)) / top - 1 - 2 * k) < 1e-6, k)
		data.Pets[other] = nil
	end
	do -- «Взять лучших»: один сильный, звери за Robux и пятеро слабых занимают все места
		local pets = { { s = "astral_leviathan", m = "normal", x = 90000 }, { s = "shatter_bull", m = "normal" }, { s = "hoop_cobra", m = "normal" }, { s = "phoenix", m = "normal" } }
		for _ = 1, 5 do table.insert(pets, { s = "frost_jerboa", m = "normal" }) end
		local bad = nil
		for slots = 1, 10 do
			local was = 0
			for n = 1, #pets do
				local best, crew = Balance.best(table.move(pets, 1, n, 1, {}) :: any, slots), {}
				for i, at in best do crew[i] = pets[at] end
				if #best ~= math.min(n, slots) or Balance.teamPower(crew) < was * (1 - 1e-9) then bad = `{slots} мест, {n} зверей: {#best}` end
				was = Balance.teamPower(crew)
			end
		end
		check("лучшие занимают все места, и новый зверь силу не убавляет", bad == nil, bad)
	end
	data.Team = { big, cobra } check("кобра не слабее слабейшего в упряжке", math.abs(Balance.teamPower(P.team(player, data)) / top - 2) < 1e-6)
	local hoop = P.runStats(player, data)
	do -- трицератопс-купол: на четверть сильнее сильнейшего, рядом с быком тоже, купол включает только сервер по составу упряжки
		local dome = P.addPet(data, "prism_ceratops", "normal")
		data.Team = { big, dome } check("купол сильнее сильнейшего на четверть", math.abs(Balance.teamPower(P.team(player, data)) / top - 2.25) < 1e-6, Balance.teamPower(P.team(player, data)) / top)
		check("купол включён упряжкой", P.runStats(player, data).dome == 1 and one.dome == nil and ram.dome == nil)
		data.Team = { big, bull, dome } local both = P.runStats(player, data)
		check("купол и бык вместе: сила и оба умения", both.dome == 1 and both.ram == 1 and math.abs(Balance.teamPower(P.team(player, data)) / top - 3.25) < 1e-6, Balance.teamPower(P.team(player, data)) / top)
		data.Pets[dome] = nil
	end
	check("бык сносит, кобра даёт монеты и секунду рывка", ram.ram == 1 and not ram.hoop and hoop.hoop == 1 and not hoop.ram and math.abs(hoop.nitro - one.nitro - 1) < 1e-9)
	local function ride(stats, nitro) -- прямо по средней полосе; снесённое быком не должно задеть сани
		local n = { ram = 0, hoop = 0, crash = 0, bad = 0, last = -99, least = 99 }
		for seed = 1, 6 do
			local s, broken = Sim.new(seed, stats), {} n.last = -99
			for _ = 1, 60 * 60 do
				for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = nitro }) do
					if n[e.kind] then n[e.kind] += 1 end
					if e.kind == "ram" or e.kind == "hoop" then broken[e.item.id] = true elseif e.item and broken[e.item.id] then n.bad += 1 end
					if e.kind == "hoop" and s.nitro <= 0 then n.bad += 1 end
					if e.kind == "ram" then n.least = math.min(n.least, s.t - n.last) n.last = s.t end
				end
				if s.done then break end
			end
		end
		return n
	end
	local a, b, c = ride(ram, false), ride(hoop, true), ride(one, false)
	check("бык: сносит не чаще раза в 12 секунд", a.ram > 5 and a.least >= Sim.RAM.wait and a.crash < c.crash, `{a.ram} снёс, перерыв {a.least}, врезался {a.crash} против {c.crash}`)
	check("кобра: сносит на рывке", b.hoop > 0, b.hoop)
	check("снесённое саней не задевает, кобра без рывка не сносит", a.bad == 0 and b.bad == 0, `{a.bad} {b.bad}`)
	data.Team = { plain, two } P.changed(player) check("ступень видна соседям", string.find(player:GetAttribute("Team"), "storm_wolf:normal:1:eternal", 1, true) ~= nil, player:GetAttribute("Team"))
	local box = { Game = table.clone(data) } box.Game.Pets = { x1 = { s = "storm_wolf", m = "normal", x = 0, g = "eternal" }, x2 = { s = "storm_wolf", m = "normal", x = 0, g = "взлом" } }
	require(G.Save).check(box) check("сохранение: своя ступень остаётся, чужая убрана", box.Game.Pets.x1 ~= nil and box.Game.Pets.x2 == nil)
	data.Pets, data.Team = pets, team P.changed(player)
end
-- счётчик удачи: за 15 яиц обязательно выйдет эпический
data.Pity = { 0, 0, 0 }
local top = 0
for _ = 1, 15 do data.Nests = { { egg = "egg_pine", at = 0 } } local h = call("Nest.Open", 1) if not h.ok then check("открытие подряд", false, h.code) break end top = math.max(top, PetData.pets[h.data.s].rarity) end
check("счётчик удачи: эпический за 15 яиц", top >= 3, top)
-- каждая ступень пути выдаёт известную награду
local bad = {}
for i, step in Steps.steps do if step.item and not Eggs.eggs[step.item] and not Config.Inventory.items[step.item] then table.insert(bad, i) end end
check("награды пути существуют", #bad == 0, table.concat(bad, ","))
check("зверь из набора в упряжке", string.find(player:GetAttribute("Team") or "", require(RS.Shared.Packs).byKey.StarterPack.pet) ~= nil, player:GetAttribute("Team"))
-- отказы, которые игрок видит словами: код должен быть ровно тот, для которого в Hud есть текст
data.Nests = {}
r = call("Nest.Open", 1) check("пустое гнездо", r.code == "Empty", r.code)
data.Nests = { { egg = "egg_snow", at = os.time() + 1 } }
r = call("Nest.Open", 1) check("часы игрока спешат на секунду, яйцо открылось", r.ok, r.code)
r = call("Pets.Fuse", "void_tarasque", "normal") check("слить нечего", r.code == "NotEnough", r.code)
call("Pets.FuseAll") r = call("Pets.FuseAll") check("слить всё нечего", r.code == "NotEnough", r.code)
data.Team = { data.Team[1] }
r = call("Team.Toggle", data.Team[1]) check("последнего зверя не распрячь", r.code == "LastPet", r.code)
local free
for uid in data.Pets do if uid ~= data.Team[1] then free = uid end end
r = call("Team.Toggle", free) check("запрячь второго", r.ok and #data.Team == 2, r.code)
r = call("Pets.Delete", { free }) check("зверя в упряжке не отпустить", r.code == "NotOwned" and data.Pets[free] ~= nil, r.code)
call("Team.Toggle", free)
r = call("Pets.Delete", { free }) check("отпустить зверя", r.ok and data.Pets[free] == nil, r.code)
do -- отпустить оптом: уходят только свои и не из упряжки, повтор в списке не считается дважды
	local list, was, nests = {}, P.petCount(data), #data.Nests
	for i = 1, 5 do list[i] = P.addPet(data, "frost_jerboa", "normal") end
	local index = table.clone(data.Index)
	r = call("Pets.Delete", { list[1], list[1], list[2], data.Team[1], "00000000-0000-4000-8000-000000000000", list[3] })
	check("оптом: трое ушли, упряжка и чужой номер не тронуты", r.ok and r.data.count == 3 and P.petCount(data) == was + 2 and data.Pets[data.Team[1]] ~= nil and data.Pets[list[4]] ~= nil, r.code or r.data.count)
	r = call("Pets.Delete", { list[1], list[2], list[3] }) check("оптом: ушедших второй раз не отпустить", r.code == "NotOwned", r.code)
	r = call("Pets.Delete", {}) check("оптом: пустой список", r.code == "NotOwned", r.code)
	for name, junk in { ["не список"] = "all", ["не номера"] = { 1, 2 }, ["ключи словами"] = { a = list[4] }, ["с дырой"] = { [1] = list[4], [3] = list[5] } } do
		r = call("Pets.Delete", junk) check("оптом: мусор, " .. name, r.code == "BadArg1" and data.Pets[list[4]] ~= nil, r.code)
	end
	local cap = Balance.PET_CAP_PASS
	r = call("Pets.Delete", table.create(cap + 1, list[4])) check("оптом: список длиннее всех гнёзд", r.code == "BadArg1" and data.Pets[list[4]] ~= nil, r.code)
	r = call("Pets.Delete", table.create(cap, list[4])) check("оптом: один и тот же во всю длину списка", r.ok and r.data.count == 1 and data.Pets[list[4]] == nil, r.code)
	local same = #data.Nests == nests for key in index do same = same and data.Index[key] == true end
	check("оптом: гнёзда и коллекция те же", same)
	call("Pets.Delete", { list[5] })
end
Inventory.RemoveStack(player, "treat", Inventory.Count(player, "treat"))
data.Pets[data.Team[1]].x = 0 -- зверь из набора приходит сразу взрослым, лакомство ему уже ни к чему
r = call("Pets.Feed", data.Team[1]) check("лакомств нет", r.code == "NotEnough", r.code)
Inventory.RemoveStack(player, "potion_luck", Inventory.Count(player, "potion_luck"))
r = call("Potion.Use", "potion_luck") check("зелья нет", r.code == "NotEnough", r.code)
Cur.Set(player, "Coins", 0, "t")
r = call("Tread.Buy") check("на дорожку не хватает", r.code == "NotEnough", r.code)
r = call("Up.Buy", "runners") check("на полозья не хватает", r.code == "NotEnough", r.code)
r = call("Trade.Buy", 1) check("торговцу не хватает", r.code == "NotEnough" or r.code == "SoldOut", r.code)
r = call("Daily.Claim") check("календарь второй раз за день", r.code == "AlreadyClaimed", r.code)
data.Quests.List[1].have, data.Quests.List[1].claimed = 0, false
r = call("Quest.Claim", 1) check("дело не доделано", r.code == "NotComplete", r.code)
data.Quests.List[1].have = data.Quests.List[1].goal
r = call("Quest.Claim", 1) check("награда за дело", r.ok and r.data.item ~= nil, r.code)
r = call("Quest.Claim", 1) check("награда за дело один раз", r.code == "AlreadyClaimed", r.code)
for _, key in { "music", "sound", "ru" } do r = call("Setting", key, true) check("настройка " .. key, r.ok and data.Settings[key] == true, r.code) end
for _, key in { "Best", "Week", "Rebirths", "Donate" } do r = call("Leaderboard.Get", key) check("таблица " .. key, r.ok and type(r.data) == "table", r.code) end
r = call("Shop.PromptProduct", "StarterPack") check("товар без номера не продаётся", require(RS.Shared.Products).products.StarterPack.id ~= 0 or r.code == "Unavailable", r.code)
-- посылки: время в игре идёт с события загрузки и копится за день
PlayerData.Loaded:Fire(player, profile) task.wait(0.1)
r = call("Gift.Claim", 1) check("посылка ещё не пришла", r.code == "TooEarly", r.code)
-- прирост: в лагере обычный, где бы игрок ни стоял
local Plots, Progress = require(RS.Shared.Plots), require(G.Progress)
local body = Instance.new("Model") body.Name = "Character" body.Parent = player
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Anchored = true root.Parent = body
player:SetAttribute("Plot", 4)
local function speedUp(at) root.Position = at local was = data.Speed Progress.train(player, 1) return (data.Speed - was) / P.rate(player, data) end
local rate = speedUp(Vector3.new(0, 3, 0)) check("на дороге тренировка обычная", math.abs(rate - Balance.PASSIVE) < 0.01, rate)
rate = speedUp(Plots.deck(4).Position + Vector3.new(0, 4.7, 0)) check("у дорожек питомцев прирост тот же", math.abs(rate - Balance.PASSIVE) < 0.01, rate)
check("HUD видит прирост", math.abs(player:GetAttribute("Rate") / P.rate(player, data) - Balance.PASSIVE) < 0.01, player:GetAttribute("Rate"))
local RUN = Balance.RUN_TRAIN
call("Run.Start")
rate = speedUp(Vector3.new(0, 3, 0)) check("в заезде тренировка погони", math.abs(rate - RUN) < 0.01, rate)
now += 10
rate = speedUp(Vector3.new(0, 3, 0)) check("заезд без езды не тренирует", math.abs(rate - Balance.PASSIVE) < 0.01, rate)
now += 55
rate = speedUp(Vector3.new(0, 3, 0)) check("лента молчит минуту: тренировка обычная", math.abs(rate - Balance.PASSIVE) < 0.01 and Runs.isRunning(player), rate)
calls["Run.Tape"].handler(player, 1, EMPTY)
rate = speedUp(Vector3.new(0, 3, 0)) check("лента пошла: снова тренировка погони", math.abs(rate - RUN) < 0.01, rate)
for i = 2, 40 do now += 50 calls["Run.Tape"].handler(player, i, EMPTY) end
rate = speedUp(Vector3.new(0, 3, 0)) check("долгий честный заезд тренирует до конца", math.abs(rate - RUN) < 0.01, rate)
---------------------------------------------------------------------------
-- Защита: мусор в каждый запрос, траты разом, сторож, сохранение
---------------------------------------------------------------------------
root.Position = Vector3.new(0, 3, 0)
local copy, nan = PlayerData.deepCopy, 0 / 0
local clean0, uid0, Products = nil, nil, require(RS.Shared.Products)
local Http = game:GetService("HttpService")
-- Богатство игрока одним списком: что из этого выросло и нет ли NaN.
local function wealth()
	local d, all = data, profile.Data
	local out = { speed = d.Speed, rebirths = d.Rebirths, tread = d.Tread, nests = #d.Nests, best = d.Best, pets = 0, sleds = 0, xp = 0, up = 0, items = 0, album = d.Album, coins = all.Currency.Balances.Coins }
	for _, pet in d.Pets do out.pets += 1 out.xp += pet.x end
	for _ in d.Sleds do out.sleds += 1 end
	for _, n in d.Up do out.up += n end
	for _, n in all.Inventory.Stacks do out.items += n end
	for _, till in d.Boosts do out.items += till / 1e12 end
	return out
end
local function use(all) profile.Data = all data = all.Game end
do -- мусор: сервер не дал ничего сверх того, что было, и обработчик не упал
	local deep, huge, wide = {}, {}, {}
	local at = deep for _ = 1, 200 do at.x = {} at = at.x end
	for i = 1, 5000 do huge[i] = i wide["k" .. i] = nan end
	local long, uid1 = string.rep("я", 100000), data.Team[1]
	local noise = buffer.create(4096) for i = 0, 4095 do buffer.writeu8(noise, i, i * 37 % 256) end
	-- Ленты верного размера: сплошной шум, и настоящие кадры, у которых в конце вместо места саней NaN.
	local hiss, blind = buffer.create(2056), buffer.create(248)
	for i = 0, 2055 do buffer.writeu8(hiss, i, i * i * 31 % 251) end
	for i = 0, 59 do buffer.writeu32(blind, i * 4, 8738) end
	buffer.writef32(blind, 240, nan) buffer.writef32(blind, 244, nan)
	local JUNK = { "nil", "", "abc", long, "\0", nan, math.huge, -math.huge, -1, -1e300, 0, 0.5, 1.5, 1, 3, 1e15, 1e300, 2 ^ 53, true, false, {}, deep, huge, wide, { nan }, { -1 }, { 1, 1, 1 }, { uid1, uid1 }, { [2] = 1 }, { a = 1 },
		Vector3.new(nan, 0, 0), workspace, "00000000-0000-0000-0000-000000000000", uid1, "frost_jerboa", "normal", "sled_comet", "Coins", "__index", buffer.create(0), buffer.create(8), noise, buffer.create(1000000), hiss, blind }
	local COUNT = #JUNK
	JUNK[1] = nil :: any
	-- Первое подходящее на каждое место: с ним испорченный сосед доходит до обработчика.
	local function fitting(name)
		local good = {}
		for i, valid in calls[name].args do for k = 2, COUNT do if valid(JUNK[k]) then good[i] = JUNK[k] break end end end
		return good
	end
	local last = fitting("Run.Finish")
	call("Run.Finish", table.unpack(last, 1, #calls["Run.Finish"].args)) call("Drill.Stop")
	-- Бедный игрок, которому нечего получать: всё, что выросло, взялось из мусора.
	local clean = copy(profile.Data)
	local g = clean.Game
	clean.Currency.Balances.Coins, clean.Inventory.Stacks, g.Nests, g.Speed = 0, {}, {}, 0
	g.Pets = { [uid1] = g.Pets[uid1] } g.Team = { uid1 }
	for _, row in g.Quests.List do row.have = 0 end
	local names, sent, inside, grown, thrown = {}, 0, 0, {}, {}
	for name in calls do if not table.find(Watch.TRAPS, name) then table.insert(names, name) end end
	table.sort(names)
	clean0, uid0 = clean, uid1
	local function try(name, n, ...)
		use(copy(clean))
		clock += 1
		sent += 1
		local before = wealth()
		local ok, err = Net.checkArgs(calls[name].args, ...)
		if not ok then return end
		inside += 1
		ok, err = pcall(calls[name].handler, player, ...)
		-- Окно покупки у поддельного игрока открыть нельзя, это ошибка проверки, а не сервера.
		if not ok and not string.find(name, "^Shop%.Prompt") then table.insert(thrown, name .. ": " .. tostring(err)) end
		for key, value in wealth() do if not (value <= before[key]) then table.insert(grown, `{name} {n}: {key} {before[key]} → {value}`) end end
		if PlayerData.findUnsavable(profile.Data) then table.insert(grown, name .. ": сохранение испорчено") end
	end
	for _, name in names do
		local args = calls[name].args
		local good = fitting(name)
		try(name, 0) try(name, 0, table.unpack(good, 1, #args))
		try(name, 0, table.unpack(good, 1, #args), 1)
		for i = 1, math.max(1, #args) do
			for k = 1, COUNT do
				local list = table.clone(good)
				list[i] = JUNK[k]
				try(name, k, table.unpack(list, 1, math.max(1, #args)))
			end
		end
	end
	check(`мусор в {#names} запросов: {sent} вызовов, {inside} дошло до обработчика, ничего не выросло`, #grown == 0 and sent > 1000, #grown > 0 and table.concat(grown, "; ", 1, math.min(5, #grown)) or nil)
	check("мусор: ни один обработчик не упал", #thrown == 0, #thrown > 0 and table.concat(thrown, "; ", 1, math.min(5, #thrown)) or nil)
	-- То же с начатым заездом: больше, чем можно проехать за это мгновение, не дают.
	local most, runs = 0, 0
	for i, valid in calls["Run.Finish"].args do
		for k = 1, COUNT do
			if valid(JUNK[k]) then
				use(copy(clean)) call("Run.Start") now += 3
				local list = table.clone(last)
				list[i] = JUNK[k]
				local got = call("Run.Finish", table.unpack(list, 1, #calls["Run.Finish"].args))
				runs += 1
				most = math.max(most, if got.ok then got.data.coins else 0, data.Best - clean.Game.Best, #data.Nests * 1000)
			end
		end
	end
	check(`мусор в итоге начатого заезда: {runs} раз, не больше 400 монет и метров, яиц нет`, runs > 0 and most <= 400, most)
	use(copy(clean))
end
do -- траты разом: монет хватает ровно на одну
	local spends = { { "Tread.Buy" }, { "Up.Buy", "magnet" }, { "Up.Buy", "runners" }, { "Sled.Buy", "sled_husky" }, { "Trade.Buy", 1 }, { "Trade.Buy", 2 }, { "Trade.Buy", 3 }, { "Trade.Buy", 4 }, { "Trade.Buy", 5 }, { "Up.Buy", "magnet" } }
	local start = copy(profile.Data)
	start.Game.Tread, start.Game.Up, start.Game.Sleds, start.Game.Sled, start.Game.Trade = 1, {}, { sled_start = true }, "sled_start", { Window = 0, Sold = {} }
	local prices = {}
	for i, spend in spends do
		use(copy(start)) profile.Data.Currency.Balances.Coins = 1e9
		local got = call(table.unpack(spend))
		prices[i] = if got.ok then 1e9 - profile.Data.Currency.Balances.Coins else nil
	end
	local rounds, wrong = 0, {}
	for count = 2, 10, 8 do
		for shift = 0, #spends - 1 do
			local first = prices[shift + 1]
			if first then
				use(copy(start)) profile.Data.Currency.Balances.Coins = first
				local paid, done = 0, 0
				for i = 0, count - 1 do
					task.spawn(function()
						local at = (i + shift) % #spends + 1
						local before = profile.Data.Currency.Balances.Coins
						local got = call(table.unpack(spends[at]))
						done += 1
						if got.ok then paid += before - profile.Data.Currency.Balances.Coins end
					end)
				end
				rounds += 1
				local left = profile.Data.Currency.Balances.Coins
				if done ~= count or paid > first or left < 0 or left ~= first - paid then table.insert(wrong, `{count} с {spends[shift + 1][1]}: было {first}, ушло {paid}, осталось {left}`) end
			end
		end
	end
	check(`траты разом по две и по десять: {rounds} раз, больше имеющегося не ушло`, rounds >= 10 and #wrong == 0, wrong[1] or rounds)
	-- одну и ту же вещь дважды разом
	use(copy(start)) profile.Data.Inventory.Stacks.treat = 1
	local fed = 0
	data.Pets[data.Team[1]].x = 0
	for _ = 1, 10 do task.spawn(function() if call("Pets.Feed", data.Team[1]).ok then fed += 1 end end) end
	check("одно лакомство десятью запросами съедено один раз", fed == 1, fed)
	use(copy(start))
end
do -- сторож: очки, приманки, меры
	local save = copy(profile.Data)
	-- Каждый вход это новый игрок с тем же сохранением: очки живут до выхода, счёт мер в сохранении.
	local function enter(all)
		local p = Instance.new("Folder")
		for _, name in { "UserId", "GetNetworkPing", "DisplayName" } do local part = Instance.new("StringValue") part.Name = name part.Parent = p end
		people[p] = { Data = all or copy(save), State = "active" }
		return p, people[p].Data
	end
	local function broke(p, name, code) Net.Violation:Fire(p, name, code, "arg 1 rejected") end
	local function acted() task.wait(0.1) local n = #kicked table.clear(kicked) return n end
	acted() table.clear(bans)
	local p, all = enter()
	local report, asked = Watch.report, 0
	Watch.report = function(...) asked += 1 return report(...) end
	for _ = 1, 10000 do clock += 0.0001 broke(p, "Team.Toggle", "TooFast") end
	Watch.report = report
	check("поток отказов не заставляет считать очки на каждый", asked >= 9 and asked <= 11, asked)
	check("десять тысяч частых нажатий ничего не значат", acted() == 0 and Watch.level(p) <= 4 and all.Watch.Strikes == 0, Watch.level(p))
	for i = 1, 600 do clock += 1 broke(p, "Pets.Feed", "Invalid") broke(p, "Codes.Redeem", "Invalid") if i % 200 == 0 then Watch.report(p, "drift") end end
	check("ошибка нашего клиента десять минут подряд никого не выгоняет", acted() == 0 and all.Watch.Strikes == 0, Watch.level(p))
	local high = Watch.level(p) clock += 300
	local low = Watch.level(p) clock += 3600
	check("очки затухают", low < high - 4 and Watch.level(p) == 0, `{high} → {low} → {Watch.level(p)}`)
	p = enter() for i = 1, 60 do broke(p, "R" .. i % 7, "Invalid") end
	check("семь запросов с мусором ещё не верный сигнал", acted() == 0, nil)
	p, all = enter() for i = 1, 24 do broke(p, "R" .. i % 8, "Invalid") end
	check("мусор в восьми запросах подряд: выход", acted() == 1 and all.Watch.Strikes == 1 and all.Watch.Rule == "garbage", all.Watch.Rule)
	p = enter() for _, kind in { "bad", "bad", "fast", "fast", "rate" } do Watch.report(p, kind) end
	check("одни только сигналы заезда не выгоняют", acted() == 0, Watch.level(p))
	for _ = 1, 8 do broke(p, "Pets.Feed", "Invalid") end
	check("второго вида мало", acted() == 0, Watch.level(p))
	broke(p, "Pets.Feed", "Invalid") broke(p, "Pets.Feed", "Invalid")
	check("два вида вместе: выход", acted() == 1 and #bans == 0, Watch.level(p))
	-- Между сигналами проходит время: три сигнала по 5 не должны из-за секунды остаться у самой черты.
	local weak = {}
	for _, set in { { 1, "pass", "pass", "bad" }, { 60, "pass", "pass", "bad" }, { 1, "pass", "bad", "fast" }, { 60, "pass", "bad", "fast" }, { 60, "pass", "bad", "bad" }, { 1, "bad", "bad", "place", "place", "place", "place", "place" }, { 1, "pass", "pass", "place", "place", "place", "place", "place" }, { 60, "pass", "pass", "bad", "bad" } } do
		local one = enter()
		for i = 2, #set do clock += set[1] Watch.report(one, set[i]) end
		if acted() ~= 1 then table.insert(weak, table.concat(set, "+") .. " = " .. Watch.level(one)) end
	end
	check("сигналы с паузой в секунду и в минуту складываются", #weak == 0, weak[1])
	local calm = enter() for _ = 1, 9 do for _, kind in { "gift", "drift", "late" } do Watch.report(calm, kind) end end for _ = 1, 40 do Watch.report(calm, "refused") Watch.report(calm, "spam") end
	check("все слабые сигналы вместе никого не выгоняют", acted() == 0, Watch.level(calm))
	Watch.report(p, "trap") check("за один вход одна мера", acted() == 0 and people[p].Data.Watch.Strikes == 1)
	-- приманки
	local caught = 0
	for _, name in Watch.TRAPS do
		p = enter() Net.checkArgs(calls[name].args) local got = calls[name].handler(p, 1e9)
		local quiet = #kicked == 0
		if got.ok and quiet and acted() == 1 then caught += 1 end
	end
	check(`приманки: {caught} из {#Watch.TRAPS} поймали, ответ обычный`, caught == #Watch.TRAPS)
	p = enter() local steps = 0
	for name in calls do steps += 1 broke(p, name, "Invalid") if #kicked > 0 or people[p].Data.Watch.Strikes > 0 then break end end
	check("перебор всех имён пойман", acted() == 1, steps)
	-- лестница мер на одном сохранении
	table.clear(bans)
	local ladder = {}
	local one = copy(save)
	for _ = 1, 5 do p = enter(one) Watch.report(p, "trap") acted() table.insert(ladder, if #bans > 0 then bans[#bans].Duration else 0) end
	check("меры: выход, сутки, неделя, навсегда", table.concat(ladder, " ") == "0 86400 604800 -1 -1", table.concat(ladder, " "))
	check("бан не трогает другие аккаунты, тексты в пределах Roblox", bans[1].ExcludeAltAccounts == true and #bans[1].DisplayReason < 400 and #bans[1].PrivateReason < 1000 and string.find(bans[4].DisplayReason, one.Watch.Case) ~= nil and not string.find(bans[1].DisplayReason, "trap"), (string.gsub(bans[1].DisplayReason, "\n", " / ")))
	local soft = copy(save) soft.Watch.Strikes = 7
	p = enter(soft) for _ = 1, 2 do Watch.report(p, "bad") Watch.report(p, "pass") end acted()
	check("по одним очкам бан не дольше недели", bans[#bans].Duration == 604800, bans[#bans].Duration)
	local before = weeks
	Leaderboard.Add(p, "Week", 100) check("отмеченный не попадает в таблицу недели", weeks == before and Watch.marked(people[p]) and next(soft.Leaderboards.Values) == nil)
	Leaderboard.Add(player, "Week", 100) check("честный попадает", weeks == before + 100 and not Watch.marked(profile))
	-- бан не прошёл: всё равно выход
	local realBan, tries = Watch.ban, 0
	Watch.ban = function() tries += 1 error("сеть") end
	p = enter(copy(one)) Watch.report(p, "trap") task.wait(15)
	check("бан трижды не прошёл: игрок всё равно вышел", tries == 3 and acted() == 1, tries)
	Watch.ban = realBan
	Secrets.Watch.punish = false
	p, all = enter() Watch.report(p, "trap") check("выключатель: только журнал", acted() == 0 and all.Watch.Strikes == 0)
	Secrets.Watch.punish = true
	-- журнал и общий лимит
	p = enter() table.clear(journal)
	for _ = 1, 60 do clock += 1 Watch.report(p, "drift", "0.4") end
	check("журнал: о том же не чаще раза в 30 секунд", #journal == 2, #journal)
	local quiet = enter() for _ = 1, 5 do broke(quiet, "Team.Toggle", "TooFast") end check("несколько частых нажатий в журнал не идут", #journal == 2, #journal)
	check("в журнале номер, а не имя", string.find(journal[1], "UserId") ~= nil and not string.find(journal[1], "Fake"), journal[1])
	p = enter() local passed, stopped = 0, 0
	for _ = 1, 100 do local got = calls["Daily.Status"].handler(p) if got.code == "TooFast" then stopped += 1 else passed += 1 end end
	check("общий лимит: сорок сразу, дальше отказ", passed == 40 and stopped == 60, passed)
	clock += 1 passed = 0
	for _ = 1, 100 do if calls["Daily.Status"].handler(p).code ~= "TooFast" then passed += 1 end end
	check("и ещё двадцать за секунду", passed == 20 and acted() == 0, passed)
	local ran = 0
	for _ = 1, 3 do Watch.safe(p, function() ran += 1 error("сломано") end) end
	check("ошибка на одном игроке не рвёт обход", ran == 3)
	Watch.report(p, "нет такого") check("незнакомое правило не роняет", true)
end
do -- персонажи
	local P3 = Vector3.new
	local here, still = P3(0, 3, 40), P3(0, 0, 0)
	check("обычное место, крыша и фильм не трогаются", not Watch.place(here, still, false) and not Watch.place(P3(30, 90, 10), still, false) and not Watch.place(P3(0, -60, 120), still, false))
	check("заезд: 60 000 вперёд не нарушение", not Watch.place(P3(74, 12, -60000), P3(0, 0, -900), true) and not Watch.place(P3(74, 12, -60000), still, false))
	check("NaN, бесконечность и бешеная скорость", Watch.place(P3(nan, 0, 0), still, true) == "wrong" and Watch.place(P3(0, math.huge, 0), still, false) == "wrong" and Watch.place(here, P3(nan, 0, 0), false) == "wrong" and Watch.place(here, P3(0, 1e6, 0), true) == "wrong")
	check("под картой и в небе: вернуть без очков", Watch.place(P3(0, -300, 0), still, false) == "away" and Watch.place(P3(0, 900, 0), still, false) == "away")
	local p = Instance.new("Folder") local model = Instance.new("Model") model.Name = "Character" model.Parent = p
	for _, name in { "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = name v.Parent = p end
	local base = Instance.new("Part") base.Name = "HumanoidRootPart" base.Anchored = true base.Parent = model
	Watch.dress(model)
	local hat = Instance.new("Part") hat.Parent = model
	check("игроки проходят друг сквозь друга", base.CollisionGroup == "Players" and hat.CollisionGroup == "Players" and not game:GetService("PhysicsService"):CollisionGroupsAreCollidable("Players", "Players") and game:GetService("PhysicsService"):CollisionGroupsAreCollidable("Players", "Default"))
	p:SetAttribute("Plot", 4)
	base.CFrame = CFrame.new(0, -350, 0) Watch.patrol(p)
	local home = Plots.spawn(4).Position
	check("провалившийся возвращён на свою площадку", (base.Position - home).Magnitude < 1 and Watch.level(p) == 0, base.Position)
	base.CFrame = CFrame.new(nan, nan, nan) Watch.patrol(p)
	check("персонаж с NaN возвращён", (base.Position - home).Magnitude < 1, base.Position)
	Watch.level(p)
end
do -- сохранение
	local Save, Json = require(G.Save), function(v) return Http:JSONDecode(Http:JSONEncode(v)) end
	local function make() local out = {} for name, f in slices do out[name] = f() end return out end
	local function same(a, b)
		if type(a) ~= "table" or type(b) ~= "table" then return a == b end
		for k, v in a do if not same(v, b[k]) then return false end end
		for k in b do if a[k] == nil then return false end end
		return true
	end
	-- Загрузка как в игре: разбор записи, проверка, первый зверь.
	local function load(all)
		local rec = PlayerData.prepare({ Schema = 1, Data = Json(all) }, 1, {}, make)
		local before = copy(rec.Data)
		return rec.Data, Save.check(rec.Data), before
	end
	local rich = copy(profile.Data)
	local middle = make() P.starter(player, middle.Game)
	middle.Game.Speed, middle.Game.Best, middle.Game.Tread, middle.Currency.Balances.Coins = 812.4375, 2310, 3, 1520
	middle.Game.Nests = { { egg = "egg_snow", at = os.time() + 40 } } middle.Inventory.Stacks = { treat = 3 }
	local second = copy(middle) -- запись второй версии: без посылок, без времени тренировки
	second.Game.Gifts, second.Watch, second.Game.Trade, second.Game.Wild = nil, nil, nil, nil
	local fresh = make()
	local intact, list = 0, { fresh, middle, second, rich, one }
	for i, all in { fresh, middle, second, rich } do
		local after, fixed, before = load(all)
		if #fixed == 0 and same(after, before) then intact += 1 else check("честное сохранение " .. i, false, table.concat(fixed, ",")) end
	end
	check(`честных сохранений {intact} из 4 не изменилось ни в чём`, intact == 4)
	-- первая версия игры: у зверей нет опыта, часть видов больше не существует
	local first = make()
	first.Game = { Speed = 5400, Best = 8000, Tread = 4, Up = { magnet = 2, bumper = 1, basket = 1 }, Rebirths = 1, Index = { ["arctic_fox:normal"] = true },
		Pets = { a = { s = "arctic_fox", m = "normal" }, b = { s = "spirit_stag", m = "gold" } }, Team = { "a", "b" }, Nests = {}, Boosts = {}, LastSeen = os.time() - 3600, Intro = true, Runs = 9, Hatched = 4, Settings = {} }
	local after = load(first)
	check("первая версия: знакомый зверь остался, прежний отложен", after.Game.Pets.b and after.Game.Pets.b.x == 0 and not after.Game.Pets.a and after.Game.Unknown.Pets.a.s == "arctic_fox" and #after.Game.Team == 1 and after.Game.Speed == 5400)
	local again, fixed = load(after)
	check("вторая загрузка того же ничего не меняет", #fixed == 0 and same(again, after), table.concat(fixed, ","))
	-- зверь появился в новой версии: возвращается
	after.Game.Unknown.Pets.a.s = "leaf_pangolin" load(after)
	local back = Json(after) Save.check(back) check("отложенный зверь вернулся, когда стал знаком", back.Game.Pets.a ~= nil and (back.Game.Unknown == nil or back.Game.Unknown.Pets == nil))
	-- порча
	local broken = copy(middle)
	local g = broken.Game
	g.Speed, g.Best, g.Rebirths, g.Tread, g.Sled, g.Up = nan, -5, 1e9, 99, "sled_none", { magnet = math.huge, runners = -3 }
	g.Pets.odd, g.Pets.wrong, g.Pets.text = { s = "none", m = "normal", x = 1 }, { s = "leaf_pangolin", m = "none", x = 1 }, "зверь"
	g.Pets.big = { s = "leaf_pangolin", m = "normal", x = nan, t = 1e300, b = -1 }
	g.Team = { "odd", "big", "big", "нет" } g.Nests = { { egg = "egg_none", at = 0 }, { egg = "egg_snow", at = math.huge }, 5 }
	g.Quests = { Day = 5, List = { { id = "none", have = 1, goal = 1 }, { id = "runs5", have = nan, goal = 5 } } } g.Pity = { nan } g.Journey, g.Boosts = "путь", { speed = 1e300 }
	g.Wild, g.Trade = { Window = 1e300, Got = {} }, { Window = 0, Sold = 7 }
	g.Sleds = { sled_start = true, sled_none = true } broken.Currency.Balances.Coins, broken.Inventory.Stacks = -5, { treat = -2, none = 4, tuft = 1e300 }
	broken.Daily.LastDay, broken.Purchases.Vip = nan, nan
	local ok, err = pcall(Save.check, broken)
	local function finite(v) if type(v) == "table" then for _, x in v do if not finite(x) then return false end end return true end return type(v) ~= "number" or math.abs(v) < math.huge end
	check("испорченное сохранение починено без падения", ok and finite(broken) and PlayerData.findUnsavable(broken) == nil, err)
	check("числа в пределах", g.Speed == 0 and g.Best == 0 and g.Rebirths == 100 and g.Tread == #Balance.treadmills and g.Sled == "sled_start" and broken.Currency.Balances.Coins == 0 and broken.Inventory.Stacks.treat == 0 and broken.Inventory.Stacks.tuft == 1e6 and #g.Pity == 3 and g.Journey.Step == 1, `{g.Speed} {g.Best} {g.Rebirths} {g.Tread}`)
	check("незнакомое отложено, а не стёрто", g.Unknown.Pets.odd and g.Unknown.Pets.wrong and g.Unknown.Pets.text and g.Unknown.Sleds.sled_none and g.Unknown.Stacks.none == 4 and #g.Unknown.Nests == 2 and g.Unknown.Tread == 99 and #g.Nests == 1)
	check("упряжка без повторов и пропавших", #g.Team == 1 and g.Team[1] == "big")
	for name, value in broken do profile.Data[name] = value end data = profile.Data.Game
	local rate = P.rate(player, data) Progress.train(player, 1) check("с починенным можно играть", rate > 0 and rate < math.huge and data.Speed > 0, rate)
	-- раздел испорчен целиком
	local crashed = {}
	for _, path in { "Game", "Currency", "Currency.Balances", "Currency.Earned", "Inventory", "Inventory.Stacks", "Purchases", "Daily", "Watch", "Watch.Claimed", "Codes", "Codes.Redeemed" } do
		for _, junk in { 5, "текст", true } do
			local all = copy(middle)
			local section, part = string.match(path, "^(%w+)%.?(%w*)$")
			if part == "" then all[section] = junk else all[section][part] = junk end
			local ok, list = pcall(Save.check, all)
			local now = if part == "" then all[section] else ok and all[section][part]
			if not ok or type(now) ~= "table" or not table.find(list, if part == "" then section else part) then table.insert(crashed, `{path}={junk}: {list}`) break end
		end
	end
	check("испорченный целиком раздел начинается заново, остальные целы", #crashed == 0, table.concat(crashed, "; "))
	local marks = copy(middle) marks.Watch.Strikes = nan Save.check(marks) check("счёт мер это число", marks.Watch.Strikes == 0, marks.Watch.Strikes)
	-- урок пройден до появления метки подарка
	local old = { Data = make() } P.starter(player, old.Data.Game) old.Data.Game.Settings.l_mush = true Watch.loaded(player, old)
	check("старому аккаунту второй раз шкалу не подарить", old.Data.Game.Settings.gift == true)
	-- вторым шагом «Пути каюра» встала тренировка: старые сохранения сдвигаются один раз
	local steps = {}
	for _, step in { 1, 2, 9 } do
		local save = { Data = make() } P.starter(player, save.Data.Game) save.Data.Watch.Steps, save.Data.Game.Journey = nil, { Step = step, Have = 3 }
		Watch.loaded(player, save) Watch.loaded(player, save)
		table.insert(steps, `{save.Data.Game.Journey.Step}:{save.Data.Game.Journey.Have}`)
	end
	check("старый «Путь каюра» остался на своём шаге", table.concat(steps, " ") == "1:3 3:3 10:3", table.concat(steps, " "))
	-- подделанный прежде рекорд срезается один раз
	local forged = { Data = make() } P.starter(player, forged.Data.Game) forged.Data.Game.Best, forged.Data.Watch.Fair = 200000, false
	Watch.loaded(player, forged)
	local cut = forged.Data.Game.Best forged.Data.Game.Best = 190000 Watch.loaded(player, forged)
	check("прежний рекорд срезан до возможного один раз", cut < 19500 and forged.Data.Game.Best == 190000, cut)
	-- двадцать входов: первый зверь один
	local keep = make()
	for _ = 1, 20 do keep = load(keep) P.starter(player, keep.Game) end
	local pets = 0 for _ in keep.Game.Pets do pets += 1 end
	check("двадцать входов: зверь по-прежнему один", pets == 1 and #keep.Game.Team == 1, pets)
end
do -- посылки, упряжка, погода, трасса, пропуск, товары, друзья
	use(copy(clean0)) data.Gifts = { Day = -1, Sec = 0, Got = {} }
	PlayerData.Loaded:Fire(player, profile) task.wait(0.1)
	data.Gifts.Sec = 130 PlayerData.Loaded:Fire(player, profile) task.wait(0.1)
	r = call("Gift.Claim", 1) check("посылка: время прежних входов засчитано", r.ok, r.code)
	for _ = 1, 5 do PlayerData.Loaded:Fire(player, profile) task.wait() end
	r = call("Gift.Claim", 1) check("пять входов: та же посылка второй раз не выдана", r.code == "AlreadyClaimed" and P.view(player, data).gifts[1] == 1, r.code)
	data.Gifts.Day -= 1 PlayerData.Loaded:Fire(player, profile) task.wait(0.1)
	r = call("Gift.Claim", 1) check("на другой день счёт с начала", r.code == "TooEarly" and #data.Gifts.Got == 0, r.code)
	-- зелья: вне игры время стоит, выпитое до конца не оживает
	data.LastSeen, data.Boosts = os.time() - 5000, { Speed = os.time() - 5000 + 700, Coins = os.time() - 5001 }
	PlayerData.Loaded:Fire(player, profile) task.wait(0.1)
	check("зелье: вне игры время стоит", math.abs(data.Boosts.Speed - os.time() - 700) <= 2 and data.Boosts.Coins <= os.time() - 5000, `{data.Boosts.Speed - os.time()} {data.Boosts.Coins - os.time()}`)
	data.Boosts = {}
	-- упряжка: место от пропуска пропало
	local slots = P.teamSlots(player, data)
	data.Pets, data.Team = {}, {}
	for _ = 1, slots + 1 do table.insert(data.Team, (P.addPet(data, "leaf_pangolin", "normal"))) end
	local lean = P.rate(player, data)
	local spare = data.Team[slots + 1]
	check("лишний зверь не тянет, но не потерян", #P.team(player, data) == slots and #data.Team == slots + 1 and #P.view(player, data).team == slots)
	paid.PackLeader = true local full = P.rate(player, data) paid.PackLeader = nil
	check("с пропуском тянет", full > lean, full / lean)
	r = call("Team.Toggle", spare) check("мест нет: слабейший уступает ждавшему", r.ok and r.data.out == "leaf_pangolin" and #data.Team == slots and table.find(data.Team, spare), r.code)
	local strong, weak = P.addPet(data, "storm_wolf", "normal"), P.addPet(data, "frost_jerboa", "normal")
	data.Team[1] = weak
	r = call("Team.Toggle", strong) check("уступает самый слабый", r.ok and r.data.out == "frost_jerboa" and data.Team[1] == strong and #data.Team == slots, r.code)
	table.insert(data.Team, weak)
	r = call("Team.Toggle", data.Team[2]) check("снять зверя: ждавший встаёт на место", r.ok and #P.team(player, data) == slots and table.find(data.Team, weak), r.code)
	-- погода минуты входа не умножает восемь часов
	local Weather, real = require(RS.Shared.Weather), P.weather
	local gains = {}
	for _, train in { 1, 2 } do
		P.weather = function() local w = table.clone(real()) w.train = train return w end
		data.Speed, data.LastSeen = 0, os.time() - 7200
		for _, pet in data.Pets do pet.x = 0 end -- за время отсутствия звери тоже растут
		PlayerData.Loaded:Fire(player, profile) task.wait() table.insert(gains, data.Speed)
	end
	P.weather = real
	task.wait(7) -- прежние входы доплатили своё
	data.Speed, data.LastSeen = 0, os.time() - 7200
	PlayerData.Loaded:Fire(player, profile) task.wait() local first = data.Speed
	paid.SpeedX2 = true data.Boosts = { Speed = os.time() + 600, speed = os.time() + 600 } task.wait(7) data.Boosts = {}
	check("отсутствие: пропуск узнали позже, доплатили", first > 0 and math.abs(data.Speed / first - 2) < 0.05, data.Speed / first)
	paid.SpeedX2 = nil
	check("отсутствие: погода входа не множит", gains[1] > 0 and math.abs(gains[2] / gains[1] - 1) < 0.02, gains[2] / gains[1])
	-- переход на сервер с меньшим номером той же трассы
	local window = P.window()
	profile.Data.Currency.Balances.Coins = 1e9
	data.Trade = { Window = window + 3, Sold = { 0, 0, 3 } }
	r = call("Trade.Buy", 3) check("другой сервер не обновляет запас торговца", r.code == "SoldOut", r.code)
	data.Trade = { Window = window - 10, Sold = { 0, 0, 3 } }
	r = call("Trade.Buy", 3) check("новая трасса обновляет", r.ok, r.code)
	data.Wild = { Window = window + 3, Got = { 1 } }
	r = call("Run.Start") check("другой сервер не возвращает пойманных зверей", r.ok and r.data.done[1] == 1, r.code)
	Runs.leave(player)
	check("усталость зверя держится на другом сервере", not Rules.rested({ t = window + 3 }, window) and Rules.rested({ t = window - 10 }, window) and Rules.rested({}, window))
	-- пропуск объявлен купленным
	local Store, Shop = require(G.Store), require(LF.Shop)
	local pass = next(Products.passes)
	local answers = {}
	Store.waits = table.create(9, 0)
	local early, claimed = false, 0 -- действовал ли пропуск до первого «да» и лежала ли заявка в сохранении
	Store.owns = function(p)
		early = early or Shop.OwnsPass(p, pass) or p:GetAttribute("Pass_" .. pass) == true
		if people[p] and people[p].Data.Watch.Claimed[pass] then claimed += 1 end
		local a = table.remove(answers, 1) if a == "ошибка" then error("сеть") end return a == true
	end
	paid[pass] = true
	local level0 = Watch.level(player)
	player:SetAttribute("Pass_" .. pass, true) -- так делает Shop по сигналу
	answers = { "ошибка", false, true } pushes.Announce = nil Store.verify(player, pass)
	check("купленный пропуск включился с первым «да», штрафа нет", Shop.OwnsPass(player, pass) == true and player:GetAttribute("Pass_" .. pass) == true and Watch.level(player) <= level0, Watch.level(player))
	check("до ответа Roblox пропуск не действует, игроку сказано ждать", not early and claimed == 3 and pushes.Announce ~= nil and pushes.Announce.kind == "pass" and profile.Data.Watch.Claimed[pass] == nil, claimed)
	Store.verify(player, pass) check("подтверждённый больше не спрашивается", #answers == 0)
	local cheat = Instance.new("Folder") for _, name in { "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = name v.Parent = cheat end
	cheat:SetAttribute("Pass_" .. pass, true)
	answers = {} early = false Store.verify(cheat, pass)
	check("подделанный пропуск не действовал ни мига и дал очки", not early and Shop.OwnsPass(cheat, pass) == false and cheat:GetAttribute("Pass_" .. pass) == false and Watch.level(cheat) == 5, Watch.level(cheat))
	answers = { true } Store.verify(cheat, pass) check("настоящая покупка после отказа возвращает пропуск", Shop.OwnsPass(cheat, pass) == true and cheat:GetAttribute("Pass_" .. pass) == true)
	-- объявил покупку и вышел раньше проверки: спросят при входе
	for _, real in { false, true } do
		local back = Instance.new("Folder") for _, name in { "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = name v.Parent = back end
		people[back] = { Data = copy(clean0), State = "active" } people[back].Data.Watch.Claimed = { [pass] = true, ["нет такого"] = true }
		answers = { real } PlayerData.Loaded:Fire(back, people[back]) task.wait(0.3)
		local level = Watch.level(back)
		check(if real then "при входе покупка подтвердилась: пропуск есть, очков нет" else "ушёл от проверки: очки при следующем входе", Shop.OwnsPass(back, pass) == real and level == (if real then 0 else 5) and people[back].Data.Watch.Claimed[pass] == nil, level)
	end
	paid[pass] = nil
	-- сани от пропуска видны, пока есть пропуск
	data.Sleds, data.Sled = { sled_start = true, sled_husky = true }, "sled_husky"
	paid.Drakkar = true
	r = call("Sled.Wear", "sled_drakkar") check("драккар по пропуску надет", r.ok and player:GetAttribute("Sled") == "sled_drakkar", r.code)
	paid.Drakkar = nil P.changed(player)
	check("пропуск пропал: видны лучшие из своих саней, в сохранении драккар ждёт", player:GetAttribute("Sled") == "sled_husky" and P.view(player, data).sled == "sled_husky" and data.Sled == "sled_drakkar", player:GetAttribute("Sled"))
	-- оплаченное, когда применить уже нечего
	data.Nests = {}
	local treats, potions = Inventory.Count(player, "treat"), Inventory.Count(player, "potion_speed")
	check("лассо без зверя: 10 лакомств", grants.Lasso(player, profile, {}) == true and Inventory.Count(player, "treat") == treats + 10)
	check("открыть сразу без яиц: зелье", grants.SkipHatch(player, profile, {}) == true and Inventory.Count(player, "potion_speed") == potions + 1)
	-- друзья: один вопрос на пару, прибавка не больше трёх
	local asked, crowd = 0, {}
	P.isFriend = function() asked += 1 return true end
	for i = 1, 6 do crowd[i] = Instance.new("Folder") P.meet(crowd[i], crowd) end
	table.insert(crowd, player) P.meet(player, crowd)
	check("семь друзей: 21 вопрос вместо 42", asked == 21, asked)
	check("прибавка за друзей не больше трёх", P.view(player, data).friends == 3, P.view(player, data).friends)
	for i = 1, 5 do P.part(crowd[i]) end
	check("ушли пятеро: остался один, вопросов не прибавилось", P.view(player, data).friends == 1 and asked == 21)
	P.part(crowd[6])
	-- тренировка и заезд разом
	local Game = require(G.Drill)
	data.Pets = { [uid0] = { s = "leaf_pangolin", m = "normal", x = 0 } } data.Team = { uid0 }
	r = call("Drill.Start", uid0) call("Run.Start")
	local x = data.Pets[uid0].x
	r = call("Drill.Pull", 1, 0) check("в заезде зверя не тянуть", r.code == "Late" and data.Pets[uid0].x == x, r.code)
	-- рывки, придержанные до финиша: время у тренировки ещё есть, но она уже закрыта
	Runs.leave(player) now += 100 data.Speed, data.Pets[uid0].t = 20000, nil
	data.Quests.List = { { id = "drill3", have = 0, goal = 3, claimed = false } }
	r = call("Drill.Start", uid0)
	local _, _, last = ride(call("Run.Start").data, { secs = 20 })
	call("Run.Finish", last[1], last[2])
	x = data.Pets[uid0].x task.wait(1)
	r = call("Drill.Pull", 5, 0) check("после заезда прежнюю тренировку не продолжить", r.code == "Late" and data.Pets[uid0].x == x, r.code)
	-- один рывок и «стоп» это не тренировка
	data.Pets[uid0].t = nil
	call("Drill.Start", uid0) task.wait(0.3) call("Drill.Pull", 1, 0)
	r = call("Drill.Stop") check("пара метров в дела не идёт", r.ok and r.data.meters > 0 and r.data.meters < 20 and data.Quests.List[1].have == 0, data.Quests.List[1].have)
	data.Pets[uid0].t = nil
	call("Drill.Start", uid0)
	check("тренировка только началась: «Скорость» копится", Game.isPulling(player))
	local pull = speedUp(Vector3.new(0, 3, 0)) check("тянет груз: вдвое против дорожки, в заезде больше", math.abs(pull - Balance.DRILL_TRAIN) < 0.01 and Balance.DRILL_TRAIN < Balance.RUN_TRAIN, pull)
	task.wait(7) check("семь секунд не тянет: «Скорость» как у стоящего", not Game.isPulling(player))
	call("Drill.Pull", 60, 0) check("потянул: снова копится", Game.isPulling(player))
	r = call("Drill.Stop") check("настоящая тренировка идёт", r.ok and r.data.meters >= 20 and data.Quests.List[1].have == 1, `{r.data.meters} м`)
end
do -- заезд брошен без финиша, хранитель его давно бы закончил
	use(copy(clean0)) data.Speed = 20000 now += 100
	ride(call("Run.Start").data, { secs = 30 })
	now += 1000 data.Speed = 1e9
	local runs = data.Runs
	r = call("Rebirth") check("перерождение сначала закрывает брошенный заезд", r.ok and data.Runs == runs + 1 and data.Speed == 0 and Cur.Get(player, "Coins") == 0 and player:GetAttribute("Running") == false, r.code)
end
do
	-- Зов Большого Бо: каждый путь денег и бесплатного раза.
	use(copy(clean0)) now += 100
	local today = math.floor(os.time() / 86400)
	local function finish() return call("Run.Finish", 1, EMPTY) end
	finish() data.FreeRevive, data.Calls = today - 3, 0
	check("без заезда звать нельзя", Runs.canRevive(player) == false and call("Run.FreeRevive").code == "Late")
	call("Run.Start")
	r = call("Run.FreeRevive") check("бесплатный зов", r.ok and data.FreeRevive == today and pushes["Run.Revive"] ~= nil, r.code)
	r = call("Run.FreeRevive") check("второй бесплатный отклонён", r.code == "Unavailable", r.code)
	finish() check("сдался, пока ответ шёл: бесплатный вернулся", data.FreeRevive == today - 3, data.FreeRevive)
	data.FreeRevive = today
	call("Run.Start")
	check("покупка до поимки остаётся на потом", grants.Revive(player, profile, {}) == true and data.Calls == 1 and P.view(player, data).calls == 1, data.Calls)
	r = call("Run.FreeRevive") check("оплаченный раньше зов срабатывает", r.ok and data.Calls == 0, r.code)
	finish() check("и возвращается, если сцена не началась", data.Calls == 1, data.Calls)
	data.Calls = 0
	call("Run.Start") pushes["Run.Revive"] = nil
	check("покупка в окне поимки зовёт Бо", Runs.canRevive(player) == true and grants.Revive(player, profile, {}) == true and data.Calls == 0 and pushes["Run.Revive"] ~= nil)
	check("вторая покупка подряд не пропадает", grants.Revive(player, profile, {}) == true and data.Calls == 1, data.Calls)
	finish() check("обе вернулись", data.Calls == 2, data.Calls)
	grants.Revive(player, profile, {}) check("покупка после заезда остаётся", data.Calls == 3, data.Calls)
	-- Связь оборвалась посреди сцены.
	call("Run.Start") Runs.canRevive(player) grants.Revive(player, profile, {})
	Runs.leave(player)
	check("обрыв посреди сцены возвращает оплаченный", data.Calls == 4, data.Calls)
	-- Поимка у закрытых ворот: зов, от которого толку почти не было, возвращается, потраченный с толком нет.
	local back, spent, wrong = 0, 0, {}
	for i = 14, 40 do
		use(copy(clean0)) now += 1000 data.FreeRevive, data.Calls, data.Speed, data.Best, data.World, data.Team = today, 1, 7000, 0, 1, {}
		workspace:SetAttribute("TrackSeed", 7000 + i)
		local s, _, last = ride(call("Run.Start").data, { secs = 200, saves = 4 })
		local calls = data.Calls
		now += 1 call("Run.Finish", last[1], last[2])
		if s.done and s.revives > 0 then
			local want = if s.held > Balance.HELD / 2 then 1 else 0
			if want == 1 then back += 1 else spent += 1 end
			if data.Calls - calls ~= want then table.insert(wrong, `{7000 + i}: {data.Calls - calls} при {s.held}`) end
		end
		if back > 1 and spent > 1 then break end
	end
	check("зов у самых закрытых ворот возвращается", back > 0 and spent > 0 and #wrong == 0, `вернули {back}, потрачено {spent}, не так: {table.concat(wrong, "; ")}`)
end
do -- админ: чужому отказ на всё, админу каждая вещь, числа и вещи только из таблиц
	use(copy(clean0))
	local Admin = require(G.Admin)
	local target, targetProfile = Instance.new("Folder"), { Data = copy(clean0), State = "active" }
	for name, value in { DisplayName = "Гость", UserId = "" } do local part = Instance.new("StringValue") part.Name, part.Value, part.Parent = name, value, target end
	people[target] = targetProfile
	local his = targetProfile.Data.Game
	Admin.find = function(id) return if id == 7 then target elseif id == 1 then player else nil end
	Admin.filter = function(_, text) return "чисто: " .. text end
	local all = {
		{ "pet", "storm_phoenix", 10, "gold" }, { "item", "egg_space", 5, "" }, { "sled", "sled_comet", 0, "" }, { "coins", "", 5000, "" }, { "speed", "", 5000, "" }, { "rebirths", "", 3, "" },
		{ "tread", "", 4, "" }, { "up", "magnet", 5, "" }, { "bring", "", 0, "" }, { "visit", "", 0, "" }, { "kick", "", 0, "" }, { "ban", "", 0, "" }, { "yeti", "", 0, "" }, { "track", "", 0, "" }, { "say", "всем привет", 0, "" }, { "tag", "Капитан", 0, "FF62B0" },
	}
	for id in PetData.pets do if PetData.pets[id].rarity == 5 then all[1][2] = id break end end
	local function go(row, id) return call("Admin", row[1], id or 7, row[2], row[3], row[4]) end
	local wealth = function(d) return game:GetService("HttpService"):JSONEncode({ d.Speed, d.Rebirths, d.Tread, d.Up, d.Sleds, d.Team }) end
	local before, coins, open = wealth(his), Cur.Get(target, "Coins"), {}
	pushes.Announce = nil table.clear(kicked) table.clear(bans)
	player:SetAttribute("Admin", true) -- подделанная метка прав не даёт
	for _, row in all do r = go(row) if r.code ~= "Locked" then table.insert(open, row[1] .. ":" .. tostring(r.code)) end end
	check("не админ: отказ на всё, ничего не выдано", #open == 0 and wealth(his) == before and Cur.Get(target, "Coins") == coins and #kicked == 0 and #bans == 0 and pushes.Announce == nil, table.concat(open, " "))
	check("отказы видит сторож", Watch.level(player) > 0, Watch.level(player))
	player:SetAttribute("Admin", nil)
	Admin.enter(player) check("обычный игрок вошёл: метки нет", not Admin.is(player) and player:GetAttribute("Admin") == nil)
	Admin.owner = function(p) return p == player end
	Admin.enter(player) check("создатель вошёл: метку видят все", Admin.is(player) and player:GetAttribute("Admin") == true)
	-- каждый зверь каждого окраса, каждый предмет, каждые сани
	local bad = {}
	for id in PetData.pets do for m in PetData.MUTATION do
		his.Pets, his.Team = {}, {}
		r = go({ "pet", id, 7, m })
		local _, pet = next(his.Pets)
		if not (r.ok and pet and pet.s == id and pet.m == m and PetData.level(pet.x) == 7 and #his.Team == 1) then table.insert(bad, id .. ":" .. m) end
	end end
	for g in PetData.TIER do his.Pets, his.Team = {}, {} r = go({ "pet", "storm_wolf", 7, "rainbow:" .. g }) local _, pet = next(his.Pets) if not (r.ok and pet and pet.g == g and pet.m == "rainbow") then table.insert(bad, g) end end
	r = go({ "pet", "storm_wolf", 7, "gold:god" }) if r.ok then table.insert(bad, "gold:god") end
	check("админ: каждый зверь, окрас и уровень", #bad == 0, table.concat(bad, " "))
	his.Nests = {} for _ = 1, 9 do table.insert(his.Nests, { egg = "egg_snow", at = 0 }) end -- гнёзда заняты: яйца остаются в сумке
	for id, def in Config.Inventory.items do
		local had = Inventory.Count(target, id)
		r = go({ "item", id, 3, "" }) if not r.ok or Inventory.Count(target, id) ~= had + 3 then table.insert(bad, id) end
		go({ "item", id, def.maxStack, "" }) if Inventory.Count(target, id) ~= def.maxStack then table.insert(bad, id .. " сверх") end
	end
	check("админ: каждый предмет, больше стопки не бывает", #bad == 0, table.concat(bad, " "))
	r = go({ "item", "treat", 1, "" }) check("админ: в полную сумку не выдать", r.code == "BagFull", `{r.code} {Inventory.Count(target, "treat")}/{Config.Inventory.items.treat.maxStack}`)
	Inventory.RemoveStack(target, "treat", 2)
	r = go({ "item", "treat", 10, "" }) check("админ: в сообщении столько, сколько легло", r.ok and pushes.Announce.n == 2, pushes.Announce.n)
	for id, sled in Balance.sleds do r = go({ "sled", id, 0, "" }) if r.ok ~= (sled.pass == nil) or sled.pass == nil and his.Sled ~= id then table.insert(bad, id) end end
	check("админ: все сани, кроме саней от пропуска", #bad == 0, table.concat(bad, " "))
	coins = Cur.Get(target, "Coins")
	r = go({ "coins", "", 5000, "" }) check("админ: монеты", r.ok and Cur.Get(target, "Coins") == coins + 5000, r.code)
	r = go({ "coins", "", 1e15, "" }) check("админ: монет не больше предела", r.ok and Cur.Get(target, "Coins") == 1e15, Cur.Get(target, "Coins"))
	his.Speed = 100 r = go({ "speed", "", 5000, "" }) check("админ: скорость", r.ok and his.Speed == 5100, r.code)
	his.Rebirths = 99 r = go({ "rebirths", "", 3, "" }) check("админ: перерождения до ста", r.ok and his.Rebirths == 100, r.code)
	r = go({ "tread", "", 8, "" }) check("админ: дорожка", r.ok and his.Tread == 8, r.code)
	for id, def in Balance.upgrades do r = go({ "up", id, def.max, "" }) if not r.ok or his.Up[id] ~= def.max then table.insert(bad, id) end end
	check("админ: мастерская", #bad == 0, table.concat(bad, " "))
	check("получивший видит, что пришло", pushes.Announce.kind == "gift" and pushes.Announce.what == "up")
	check("выданное проходит проверку сохранения", #require(G.Save).check(targetProfile.Data) == 0)
	-- чего нет в таблицах
	before = wealth(his) coins = Cur.Get(target, "Coins")
	for _, row in { { "pet", "nobody", 1, "normal" }, { "pet", "storm_wolf", 21, "normal" }, { "pet", "storm_wolf", 0, "normal" }, { "pet", "storm_wolf", 1.5, "normal" }, { "pet", "storm_wolf", 1, "black" }, { "item", "gold", 1, "" }, { "item", "treat", 0, "" }, { "item", "treat", 1e6, "" },
		{ "sled", "sled_drakkar", 0, "" }, { "sled", "x", 0, "" }, { "coins", "", 0, "" }, { "coins", "", 0.5, "" }, { "coins", "", 1e16, "" }, { "coins", "", 0 / 0, "" }, { "speed", "", 1 / 0, "" }, { "rebirths", "", 101, "" }, { "tread", "", 9, "" }, { "tread", "", 0, "" }, { "up", "magnet", 11, "" }, { "up", "wings", 1, "" }, { "ban", "", 5, "" }, { "say", "  ", 0, "" }, { "wipe", "", 0, "" } } do
		r = go(row) if r.ok then table.insert(bad, row[1] .. " " .. tostring(row[2]) .. " " .. tostring(row[3])) end
	end
	check("админ: лишнего не выдать", #bad == 0 and wealth(his) == before and Cur.Get(target, "Coins") == coins, table.concat(bad, ", "))
	r = go({ "coins", "", 5, "" }, 99) check("игрока уже нет", r.code == "Gone", r.code)
	-- перенос, выход, бан
	for _, p in { player, target } do local char, root = Instance.new("Model"), Instance.new("Part") root.Name, root.Anchored, root.Parent, char.Name, char.Parent = "HumanoidRootPart", true, char, "Character", p end
	-- персонажа держит клиент: на тренировке и в вылуплении не переносим
	local PetsMod = require(G.Pets) local hatchingWas = PetsMod.hatching
	his.Intro, profile.Data.Game.Intro = true, true
	PetsMod.hatching = function() return false end -- яйца этот игрок открывал секунду назад, в проверках выше
	for _, row in { { "Drill", "busy" }, { "Pets", "hatching" } } do
		local mod = require(G[row[1]]) local real = mod[row[2]]
		mod[row[2]] = function(p) return p == target end
		r = go({ "bring", "", 0, "" }) check("админ: занятого не позвать, " .. row[1], r.code == "Busy", r.code)
		mod[row[2]] = real
	end
	r = go({ "bring", "", 0, "" }) check("админ: свободного позвать", r.ok, r.code)
	PetsMod.hatching = hatchingWas
	table.clear(kicked) table.clear(bans)
	r = go({ "kick", "", 0, "" }) check("админ: выгнать", r.ok and #kicked == 1, r.code)
	r = go({ "ban", "", 7, "" }) check("админ: закрыть вход на неделю", r.ok and bans[1].Duration == 7 * 86400 and bans[1].ApplyToUniverse == true, r.code)
	r = go({ "ban", "", 0, "" }) check("админ: закрыть вход навсегда", r.ok and bans[2].Duration == -1, r.code)
	r = go({ "ban", "", 0, "" }, 1) check("себя не выгнать", r.code == "Bad" and go({ "kick", "", 0, "" }, 1).code == "Bad" and #bans == 2, r.code)
	r = go({ "yeti", "", 0, "" }, 1) check("админ: йети проснулся", r.ok and pushes.Announce.kind == "yeti", r.code)
	local seed = workspace:GetAttribute("TrackSeed")
	r = go({ "track", "", 0, "" }, 1) check("админ: новая трасса", r.ok and workspace:GetAttribute("TrackSeed") ~= seed, r.code)
	r = go({ "say", "всем привет", 0, "" }, 1) check("админ: объявление через фильтр", r.ok and pushes.Announce.text == "чисто: всем привет", r.code)
	r = go({ "tag", "Капитан", 0, "FF62B0" }) check("админ: плашка игроку", r.ok and target:GetAttribute("Tag") == "FF62B0чисто: Капитан" and his.Tag.Color == "FF62B0", target:GetAttribute("Tag"))
	check("плашка проходит проверку сохранения", #require(G.Save).check(targetProfile.Data) == 0 and his.Tag ~= nil)
	local wrong = {} for _, row in { { "tag", "Капитан", 0, "красный" }, { "tag", "   ", 0, "FF62B0" }, { "tag", string.rep("я", 21), 0, "FF62B0" } } do if go(row).ok then table.insert(wrong, row[2]) end end
	check("админ: плашка только с цветом и до 20 букв", #wrong == 0 and his.Tag.Text == "чисто: Капитан", table.concat(wrong, " "))
	r = go({ "tag", "", 0, "" }) check("админ: плашку снять", r.ok and his.Tag == nil and target:GetAttribute("Tag") == nil, r.code)
	Admin.filter = function() return nil end
	r = go({ "tag", "Капитан", 0, "FF62B0" }) check("фильтр не ответил: плашки нет", r.code == "Bad" and his.Tag == nil, r.code)
	r = go({ "say", "привет", 0, "" }, 1) check("фильтр не ответил: объявления нет", r.code == "Bad", r.code)
	weeks = 0 Leaderboard.Add(player, "Week", 5) Leaderboard.Add(target, "Week", 7)
	check("рекорды админа в таблицу не идут", weeks == 7, weeks)
	-- Что даст питомец: число в карточке это сила и «Скорость», которые выйдут на самом деле, порядок тот же
	do
		local Save, Tops, Reset = require(G.Save), require(G.Tops), require(G.Reset)
		local function look() return go({ "look", "", 0, "" }).data end
		local function gift(who, pet)
			local crew, n = {}, 0
			for i, uid in who.team do crew[i] = who.pets[uid] or { s = "frost_jerboa", m = "normal", gone = true } end
			for _ in who.index do n += 1 end
			return Balance.gift(crew, who.slots, who.rate, pet, if who.index[pet.s .. ":" .. pet.m] == nil then n else nil)
		end
		local function near(a, b) return math.abs(a - b) <= 1e-6 * math.max(1, math.abs(b)) end
		local rng, seen, off = Random.new(5), 0, {}
		local kinds, coats, steps = PetData.order, PetData.MUTATION_ORDER, { "", table.unpack(PetData.TIER_ORDER) }
		local function any() local g = steps[rng:NextInteger(1, #steps)] return { s = kinds[rng:NextInteger(1, #kinds)], m = coats[rng:NextInteger(1, #coats)], x = PetData.levelXp(rng:NextInteger(1, 20)), g = if g == "" then nil else g } end
		for try = 1, 60 do
			his.Rebirths, his.Pets, his.Team, his.Index = rng:NextInteger(0, 30), {}, {}, {}
			for i = 1, rng:NextInteger(1, 6) do local pet = any() his.Pets["p" .. i] = pet if i <= P.teamSlots(target, his) then table.insert(his.Team, "p" .. i) end if rng:NextInteger(1, 2) == 1 then his.Index[pet.s .. ":" .. pet.m] = true end end
			local pets, team, index = copy(his.Pets), copy(his.Team), copy(his.Index)
			local lvl, coat, tier, last = rng:NextInteger(1, 20), coats[rng:NextInteger(1, #coats)], steps[rng:NextInteger(1, #steps)], {}
			for _, id in kinds do
				if try > 12 and rng:NextInteger(1, 6) > 1 then continue end
				his.Pets, his.Team, his.Index = copy(pets), copy(team), copy(index)
				local pet = { s = id, m = coat, x = PetData.levelXp(lvl), g = if tier == "" then nil else tier }
				local power, each, after = gift(look(), pet)
				local old = {} for uid in his.Pets do old[uid] = true end
				local before2 = P.rate(target, his)
				if not go({ "pet", id, lvl, coat .. (if tier == "" then "" else ":" .. tier) }).ok then table.insert(off, id .. " не выдан") continue end
				local uid for u in his.Pets do if not old[u] then uid = u end end
				local crew = P.team(target, his)
				local top, low = Balance.edge(crew)
				local real = Balance.pull(his.Pets[uid], top, low)
				seen += 1 table.insert(last, { power, real })
				if not near(power, real) then table.insert(off, `{id} сила {power} на деле {real}`) end
				if not near(after, P.rate(target, his)) then table.insert(off, `{id} упряжка {after} на деле {P.rate(target, his)}`) end
				if before2 > 0 and not near(each / power, before2 / Balance.teamPower((function() local o = {} for i, u in team do if i <= P.teamSlots(target, his) then table.insert(o, pets[u]) end end return o end)())) then table.insert(off, id .. " в секунду") end
			end
			table.sort(last, function(a, b) return a[1] > b[1] end)
			for i = 2, #last do if last[i - 1][2] < last[i][2] * (1 - 1e-9) then table.insert(off, "порядок") end end
		end
		check("админ: сила, «Скорость» и порядок в карточках как после выдачи", #off == 0 and seen > 500, `{seen} выдач. {table.concat(off, "; ", 1, math.min(5, #off))}`)

		-- Права на новое: обычный игрок
		local function take(uids, id) return call("Admin.Take", id or 7, uids) end
		local function top(id, on) return call("Admin.Top", id, on) end
		local realOwner = Admin.is
		his.Rebirths, his.Index, his.Speed = 5, {}, 1e6
		his.Pets, his.Team = {}, {}
		local paidOne for _, id in kinds do if PetData.pets[id].paid then paidOne = id break end end
		local function id(n) return string.format("%s-0000-4000-8000-%s", string.rep("0", 8), string.format("%012d", n)) end
		local function fill()
			his.Pets = { [id(1)] = { s = "crystal_dragon", m = "gold", x = 900 }, [id(2)] = { s = "frost_jerboa", m = "normal", x = 0 }, [id(3)] = { s = paidOne, m = "normal", x = 0 }, [id(4)] = { s = "storm_wolf", m = "radiant", x = 0 }, [id(5)] = { s = "sun_lion", m = "ice", x = 0, g = "mythic" } }
			his.Team = { id(1), id(3), id(5) }
		end
		fill()
		Admin.is = function() return false end
		local stop, was = {}, wealth(his)
		for _, row in { { "look", "", 0, "" }, { "reset", "all", 0, "" }, { "reset", "pets", 0, "" }, { "copies", "", 0, "" }, { "back", "", 1, "" } } do if go(row).code ~= "Locked" then table.insert(stop, row[1]) end end
		if take({ id(1) }).code ~= "Locked" then table.insert(stop, "take") end
		if top(55, true).code ~= "Locked" or top(0, false).code ~= "Locked" or Tops.off(55) then table.insert(stop, "top") end
		check("не админ: ни посмотреть, ни забрать, ни сбросить, ни убрать из топа", #stop == 0 and wealth(his) == was and P.petCount(his) >= 4, table.concat(stop, " "))
		Admin.is = realOwner

		-- Забрать
		local Drill, Hatch = require(G.Drill), require(G.Pets)
		local hw = Hatch.hatching Hatch.hatching = function() return false end
		table.clear(journal)
		r = take({ id(1), id(2) }) check("админ: забрать двоих, один из упряжки", r.ok and r.data.count == 2 and not his.Pets[id(1)] and not his.Pets[id(2)] and his.Pets[id(3)] and #his.Team == 2 and his.Team[1] == id(3), r.code)
		check("админ: изъятие в журнале", #journal == 1 and string.find(journal[1], "crystal_dragon:gold", 1, true) ~= nil, journal[1])
		r = take({ id(1) }) check("админ: повторный запрос на того же", r.code == "NotFound" and his.Pets[id(3)] ~= nil, r.code)
		r = take({ id(1), id(5), id(5) }) check("админ: кого уже нет, тот пропущен", r.ok and r.data.count == 1, r.code)
		r = take({ id(3), id(4) }) local _, bunny = next(his.Pets) check("админ: забрал последних, остался зайчик", r.ok and P.petCount(his) == 1 and bunny.s == "frost_jerboa" and #his.Team == 1 and his.Pets[his.Team[1]] == bunny, r.code)
		check("после изъятия сохранение цело", #Save.check(targetProfile.Data) == 0)
		check("админ: забирать не того", take({ "x" }).ok == false and take({}).ok == false and take({ id(1) }, 99).code == "Gone", take({ id(1) }, 99).code)
		fill()
		target:SetAttribute("Running", true) r = take({ id(1) }) local r2 = go({ "reset", "pets", 0, "" }) check("админ: игрок в заезде, питомца не вынуть", r.code == "Busy" and r2.code == "Busy" and his.Pets[id(1)] ~= nil, r.code) target:SetAttribute("Running", nil)
		local bw = Drill.busy Drill.busy = function() return true end check("админ: игрок на тренировке, питомца не вынуть", take({ id(1) }).code == "Busy") Drill.busy = bw

		-- Сброс по частям
		local speed = his.Speed
		Cur.Set(target, "Coins", 777, "test")
		r = go({ "reset", "coins", 0, "" }) check("сброс монет: только монеты", r.ok and Cur.Get(target, "Coins") == 0 and his.Speed == speed and P.petCount(his) >= 4, r.code)
		r = go({ "reset", "speed", 0, "" }) check("сброс скорости", r.ok and his.Speed == 0 and his.Rebirths == 5, r.code)
		r = go({ "reset", "rebirths", 0, "" }) check("сброс перерождений: упряжка по местам", r.ok and his.Rebirths == 0 and #his.Team <= P.teamSlots(target, his), `{r.code} {#his.Team}`)
		r = go({ "reset", "pets", 0, "" }) check("сброс питомцев: купленный и сияющий остались", r.ok and his.Pets[id(3)] and his.Pets[id(4)] and not his.Pets[id(1)] and not his.Pets[id(5)], r.code)
		check("сброс: чего нет в списке, того нет", go({ "reset", "bans", 0, "" }).code == "Bad" and go({ "reset", "", 0, "" }).code == "Bad")
		check("после частей сохранение цело", #Save.check(targetProfile.Data) == 0, #Save.check(targetProfile.Data))

		-- Полный сброс и возврат
		fill()
		local all, shop = targetProfile.Data, {}
		his.Speed, his.Rebirths, his.Best, his.Intro = 5e6, 4, 9000, true
		his.Post = { F = {}, No = 2, Got = 1, Day = 5 } his.Packs = { DomePack = 1 } his.Calls = 3 his.Settings.ru = true
		Cur.Set(target, "Coins", 4321, "test")
		all.Purchases = all.Purchases or {} all.Purchases.DomePack = 1
		all.Watch.Strikes, all.Watch.Pace, all.Watch.Taught = 2, true, nil
		all.Daily.Streak, all.Daily.LastDay = 4, 20000
		targetProfile.Meta = { receipts = { "чек" } }
		local rich = copy(all)
		local function leave() PlayerData.Releasing:Fire(target, targetProfile) his = targetProfile.Data.Game end
		local json = function(x) return game:GetService("HttpService"):JSONEncode(x) end
		local write = Admin.write
		table.clear(kicked)
		Admin.write = function() return false end
		r = go({ "reset", "all", 0, "" }) leave() check("копия не записалась: сброса нет", not r.ok and #kicked == 0 and his.Speed == 5e6 and P.petCount(his) >= 4, r.code)
		local second
		Admin.write = function(...) second = go({ "reset", "all", 0, "" }) return write(...) end
		r = go({ "reset", "all", 0, "" }) check("полный сброс: второе нажатие во время записи отбито", r.ok and second.code == "Busy" and #kicked == 1, `{r.code} {second and second.code}`)
		Admin.write = write
		check("полный сброс: ещё одно нажатие и возврат отбиты", go({ "reset", "all", 0, "" }).code == "Busy" and go({ "back", "", 1, "" }).code == "Busy")
		his.Best, his.Speed = 12000, 6e6 -- доехал, пока выходил
		leave()
		check("полный сброс: прогресс с нуля", his.Speed == 0 and his.Rebirths == 0 and his.Best == 0 and next(all.Currency.Balances) == nil and next(all.Inventory.Stacks) == nil and not his.Pets[id(1)] and all.Daily.Streak == 0, his.Speed)
		check("полный сброс: оплаченное, чеки, сторож и морж на месте", all.Purchases.DomePack == 1 and targetProfile.Meta.receipts[1] == "чек" and all.Watch.Strikes == 2 and his.Post.No == 2 and his.Post.Got == 1 and his.Post.Day == 5 and his.Packs.DomePack == 1 and his.Calls == 3 and his.Pets[id(3)] and his.Pets[id(4)] and his.Settings.ru == true and all.Daily.LastDay == 20000)
		check("полный сброс: сохранение проходит проверку", #Save.check(all) == 0, json(Save.check(all)))
		P.starter(target, his)
		check("полный сброс: игра продолжается", P.rate(target, his) > 0 and #his.Team > 0, P.rate(target, his))
		leave() check("полный сброс: второй выход ничего не стирает", P.petCount(his) >= 1 and #his.Team > 0)
		do -- админ проходит игру новичком: своя игра лежит внутри сохранения
			local own, all2 = profile, profile.Data
			local function make() local out = {} for name, f in slices do out[name] = f() end return out end
			local Json = function(x) return game:GetService("HttpService"):JSONDecode(json(x)) end
			local was = json(all2)
			check("новичком: только сам админ", go({ "reset", "novice", 0, "" }, 7).code == "Bad")
			table.clear(kicked)
			local write, put = Admin.write, nil -- у обоих игроков проверки один номер: копию не мешаем с его копиями
			Admin.write = function(_, change) put = change(nil) return true end
			r = go({ "reset", "novice", 0, "" }, 1) check("новичком: принято, игрок выходит, повтор отбит", r.ok and #kicked == 1 and go({ "reset", "novice", 0, "" }, 1).code == "Busy", r.code)
			Admin.write = write check("новичком: копия снята", put and #json(put[1].Data) == #was)
			all2.Game.Speed += 777 -- доехал, пока выходил
			local late = copy(all2)
			PlayerData.Releasing:Fire(player, own)
			check("новичком: в записи только своя игра внутри", all2.Game == nil and all2.Trial.Go == true and all2.Trial.Data.Game.Speed == late.Game.Speed, was)
			local rec = PlayerData.prepare({ Schema = 1, Data = Json(all2), Meta = { Receipts = {} } }, 1, {}, make)
			local fresh = rec.Data
			check("новичком: новая игра пустая", fresh.Game.Intro == false and fresh.Game.Runs == 0 and next(fresh.Game.Pets) == nil and next(fresh.Inventory.Stacks) == nil and next(fresh.Purchases) == nil and fresh.Trial.Go == false)
			check("новичком: сохранение проходит проверку и пишется", #Save.check(fresh) == 0 and PlayerData.findUnsavable(fresh) == nil, tostring(PlayerData.findUnsavable(fresh)))
			own.Data = fresh
			player:SetAttribute("Admin", nil) paid.Vip = true
			local Shop = require(LF.Shop)
			check("пропуск до пробы виден", Shop.OwnsPass(player, "Vip"))
			PlayerData.Loaded:Fire(player, own) Admin.enter(player)
			check("новичком: метка стоит", player:GetAttribute("Trial") == true and player:GetAttribute("Pass_Vip") == false)
			check("новичком: кнопок админа нет, пропусков нет, покупка ждёт", player:GetAttribute("Admin") == nil and not Shop.OwnsPass(player, "Vip") and PlayerData.ProcessPurchaseAsync(player, { Id = "x" }, function() error("выдано") end) == "failed")
			local W = require(G.Welcome)
			local keep, book = W.write, { N = 7, O = {} }
			W.write = function(change) book = change(book) or book return true end
			local n1 = W.reserve("проба", true) local n2 = W.reserve("проба", true)
			check("новичком: чужого места в двухстах не занимает", n1 == 8 and n2 == 8 and book.N == 7 and next(book.O) == nil, tostring(n1)) W.write = keep
			P.starter(player, fresh.Game) fresh.Game.Speed = 55
			local back = PlayerData.prepare({ Schema = 1, Data = Json(fresh), Meta = { Receipts = {} } }, 1, {}, make)
			check("новичком: следующий вход вернул свою игру целиком", back.Data.Trial == nil and json(back.Data.Game.Pets) == json(late.Game.Pets) and back.Data.Game.Speed == late.Game.Speed and json(back.Data.Currency) == json(late.Currency) and json(back.Data.Inventory) == json(late.Inventory))
			player:SetAttribute("Trial", nil) player:SetAttribute("Admin", true)
			use(back.Data) paid.Vip = nil
		end
		-- возврат
		his.Post.No, his.Calls, his.Pets[id(9)] = 7, 1, { s = paidOne, m = "normal", x = 0 } all.Watch.Taught, all.Purchases.Vip = true, 1
		r = go({ "copies", "", 0, "" }) check("копия видна: рекорд, перерождения, питомцы", r.ok and #r.data == 1 and r.data[1].best == 9000 and r.data[1].rebirths == 4 and r.data[1].pets == 5, r.code)
		local at = r.data[1].at
		check("возврат несуществующей копии", go({ "back", "", at + 1, "" }).code == "Bad")
		table.clear(kicked)
		r = go({ "back", "", at, "" }) check("возврат принят, повтор отбит", r.ok and #kicked == 1 and go({ "back", "", at, "" }).code == "Busy", r.code)
		leave() all = targetProfile.Data
		check("возврат: прогресс прежний", his.Speed == 5e6 and his.Rebirths == 4 and his.Best == 9000 and all.Currency.Balances.Coins == 4321 and his.Pets[id(1)] and his.Pets[id(5)] and #his.Team == 3 and all.Daily.Streak == 4, his.Speed)
		check("возврат: новое оплаченное не пропало, морж и зовы нынешние", his.Pets[id(9)] ~= nil and his.Post.No == 7 and his.Calls == 1 and all.Purchases.Vip == 1 and all.Watch.Strikes == 2 and all.Watch.Taught == nil and all.Watch.Pace == true)
		check("возврат: сохранение проходит проверку", #Save.check(all) == 0, json(Save.check(all)))
		for _ = 1, 4 do his.Best += 1 go({ "reset", "all", 0, "" }) leave() end
		r = go({ "copies", "", 0, "" }) check("хранятся три последние копии", r.ok and #r.data == 3, r.data and #r.data)
		Hatch.hatching = hw

		-- Топ: навсегда, на всех серверах, и того, кто не в игре
		Admin.names = function(ids) local out = {} for i, one in ids do out[i] = { userId = one, name = "N" .. one } end return out end
		local boards = Config.Leaderboard.boards
		local rec, row = { Data = copy(rich), State = "active" }, { UserId = 555 }
		rec.Data.Watch.Strikes = 0 people[row] = rec
		local source = Config.Leaderboard.boards.Best.source
		weeks = 0
		r = top(555, true) check("топ: убрать того, кто не в игре", r.ok and #r.data == 1 and r.data[1].userId == 555 and Tops.off(555) and Config.Leaderboard.exclude(555) and not Config.Leaderboard.exclude(556), r.code)
		local leak = {}
		for name, board in boards do if board.source and board.source(row, rec) ~= 0 then table.insert(leak, name) end end
		rec.Data.Game.Best = 1e6
		if source(row, rec) ~= 0 then table.insert(leak, "новый рекорд") end
		Leaderboard.Add(row, "Week", 50) check("топ: новый рекорд и неделя не пишутся", #leak == 0 and weeks == 0, table.concat(leak, " "))
		check("топ: с отметкой сторожа не связан", not Watch.marked(rec) and Tops.off(555))
		check("топ: повтор не ломает", top(555, true).ok and #Tops.list() == 1)
		check("топ: другой сервер прочёл список", Tops.pull() and Tops.off(555))
		local rw, rr = Tops.write, Tops.read
		Tops.write = function() return false end r = top(556, true) check("топ: хранилище молчит, ничего не поменялось", not r.ok and not Tops.off(556) and Tops.off(555), r.code) Tops.write = rw
		Tops.read = function() return false, nil end Tops.pull() check("топ: список не прочёлся, убранный не вернулся", Tops.off(555)) Tops.read = function() return true, "мусор" end Tops.pull() check("топ: испорченный список не вернул убранного", Tops.off(555)) Tops.read = rr
		r = top(555, false) Leaderboard.Add(row, "Week", 50) check("топ: вернуть", r.ok and #r.data == 0 and not Tops.off(555) and weeks == 50, weeks)
		people[row] = nil
		check("топ: список без изменений", top(0, false).ok and #Tops.list() == 0)
	end
	people[target] = nil
end
-- Шар и стройка лагеря
do
	local Rules, Bluff, Camp, Places, Save = require(RS.Shared.Trek), require(RS.Shared.Bluff), require(G.Trek), require(G.Places), require(G.Save)
	local now, roll = os.time(), 0.99
	Camp.now = function() return now end
	Camp.roll = function() return roll end
	local t = Rules.default() data.Trek = t data.Intro = true
	data.World, data.Speed = 3, math.max(data.Speed, 1)
	local kept, team = data.Pets, data.Team
	data.Pets = {} for _, uid in team do data.Pets[uid] = kept[uid] end
	check("шар: без свободных питомцев не летит", call("Balloon.Send").code == "Nobody" and call("Balloon.Call").code == "Empty")
	data.Pets = kept
	local walkers = {} for i, s in { "frost_jerboa", "leaf_pangolin", "snow_markhor" } do walkers[i] = P.addPet(data, s, "normal", 10) end
	local a, b, c = walkers[1], walkers[2], walkers[3]
	P.changed(player)
	local r = call("Balloon.Send")
	local sky = Rules.readFly(player:GetAttribute("Fly"))
	check("шар: улетел, соседи видят, кто в корзине", r.ok and sky and sky.quick and #sky.who == #t.Fly.who and #sky.who >= 3 and #sky.who <= 4, player:GetAttribute("Fly"))
	local inTeam = false for _, uid in t.Fly.who do inTeam = inTeam or table.find(team, uid) ~= nil end
	check("шар: из упряжки никто не летит", not inTeam)
	check("шар: второй раз не отправить", call("Balloon.Send").code == "Busy" and t.Gone == 1)
	check("шар: пока взлетает, не позвать", call("Balloon.Call").code == "TooEarly" and t.Fly ~= nil)
	now += 60
	r = call("Balloon.Call")
	check("первый полёт: минута и целая постройка", r.ok and r.data.n == 10 and r.data.step == 0 and t.Step == 1 and t.Have == 0 and player:GetAttribute("Camp") == "1:0:0" and Rules.level(t, "stove") == 1, player:GetAttribute("Camp"))
	local down = Rules.readDown(player:GetAttribute("Down"))
	check("шар: возвращение видят соседи", player:GetAttribute("Fly") == nil and down and down.n == 10 and down.step == 0 and #down.who == #sky.who and down.curio == nil, player:GetAttribute("Down"))
	check("шар: повторно не позвать", call("Balloon.Call").code == "Empty" and t.Step == 1)
	check("шар: пока садится, не отправить", call("Balloon.Send").code == "Busy")
	now += Rules.LAND
	check("шар: полетел снова", call("Balloon.Send").ok and player:GetAttribute("Down") == nil and not t.Fly.quick)
	-- Взяли в упряжку и отдали: в корзине их нет, ящики целы
	t.Fly.who = { a, b, c }
	if #team >= P.teamSlots(player, data) then table.remove(team) end
	check("из корзины в упряжку", call("Team.Toggle", b).ok and #t.Fly.who == 2)
	call("Pets.Delete", { a })
	check("отданный питомец из корзины пропал", data.Pets[a] == nil and #t.Fly.who == 1 and #Rules.readFly(player:GetAttribute("Fly")).who == 1)
	now += 60 check("шар: пустой мешок не позвать", call("Balloon.Call").code == "TooEarly" and t.Fly ~= nil)
	now += 1140
	check("двадцать минут: один ящик в стройку", call("Balloon.Call").data.n == 1 and t.Have == 1 and player:GetAttribute("Camp") == "1:1:0", t.Have)
	-- Вышел посреди полёта и вернулся: из сохранения поднимается тот же шар, счёт идёт от взлёта
	now += 20 call("Balloon.Send") now += 3600
	local from, crew = t.Fly.from, #t.Fly.who
	data.Trek = game:GetService("HttpService"):JSONDecode(game:GetService("HttpService"):JSONEncode(data.Trek))
	local fixed = Rules.fix(data.Trek, now, function() return true end) data.Trek, t = fixed, fixed
	player:SetAttribute("Fly", nil) player:SetAttribute("Down", nil) P.changed(player)
	sky = Rules.readFly(player:GetAttribute("Fly"))
	check("выход и вход посреди полёта: шар в небе, мешок растёт", t.Fly and t.Fly.from == from and #t.Fly.who == crew and sky and math.abs(sky.from - from) < 0.01 and call("Balloon.Send").code == "Busy", player:GetAttribute("Fly"))
	now += 8 * 3600
	r = call("Balloon.Call")
	check("ночь: полный мешок, остаток в следующую", r.data.n == 10 and r.data.have == 1 and t.Step == 2 and t.Have == 1, t.Have)
	-- Диковинки: на семидесятом ящике наверняка, все разные, потом кончаются
	local found = 0 t.Miss = 0
	for k = 1, 7 * 9 do now += 20 call("Balloon.Send") now += 8 * 3600 if call("Balloon.Call").data.curio then found += 1 if k % 7 ~= 0 then found += 100 end end end
	check("диковинки: каждая седьмая ночь и без повторов", found == P.world(data) and player:GetAttribute("Curios") == "123" and Rules.writeCurios(t) == "123", found)
	local whole = 0 for _, one in Rules.ORDER do whole += one.cost end
	check("всё построено: полный мешок кладёт камень", t.Step == #Rules.ORDER and t.Have == 1 and Rules.level(t, "stand") == 3 and t.Stones == (21 + 630 - whole - 1) / 10 and player:GetAttribute("Camp") == `{t.Step}:1:{t.Stones}`, player:GetAttribute("Camp"))
	local stones = t.Stones now += 20 call("Balloon.Send") now += 8 * 3600 r = call("Balloon.Call")
	check("камень: один за полный мешок, повторно не дают", r.ok and t.Stones == stones + 1 and r.data.stones == stones and call("Balloon.Call").code == "Empty" and t.Stones == stones + 1, t.Stones)
	-- Печь: лишнее яйцо, свой срок, открывается один раз
	data.Nests = {} for i = 1, 12 do data.Nests[i] = { egg = "egg_snow", at = now + 9e5 } end
	Inventory.Add(player, "egg_snow", 5)
	local eggs = Inventory.Count(player, "egg_snow")
	t.Step, t.Have, t.Eggs = 0, 9, {} now += 20 call("Balloon.Send") now += 60 call("Balloon.Call")
	check("печь: построена и взяла одно яйцо", t.Step == 1 and #t.Eggs == 1 and t.Eggs[1].at >= os.time() + 8 * 3600 - 5, eggs)
	check("печь: вторая ступень берёт второе", (function() t.Step, t.Have, t.Stones = 7, 29, 0 now += 20 call("Balloon.Send") now += 1200 return call("Balloon.Call").ok end)() and t.Step == 8 and #t.Eggs == 2 and #string.split(player:GetAttribute("Stove"), ",") == 2)
	check("печь: рано не открыть", call("Stove.Open", 1).code == "TooEarly")
	table.remove(t.Eggs, 2) t.Eggs[1].at = os.time()
	local pets = P.petCount(data)
	r = call("Stove.Open", 1)
	check("печь: вылупился", r.ok and P.petCount(data) == pets + 1, r.code)
	-- Суп и памятник
	check("суп: сварен, второй раз не варится", call("Trek.Soup").ok and call("Trek.Soup").code == "Busy")
	-- Карусель, рог, труба, миска: садится любой, стоя рядом
	local guest = Instance.new("Folder") guest.Name = "Guest" guest.Parent = workspace
	player.Parent = workspace
	local spots, clockwas, freewas = {}, Places.now, Places.free
	local time = 1000
	Places.now = function() return time end
	Places.free = function() return true end
	Places.place = function(p) return spots[p] end
	Camp.players = function() return { player } end
	player:SetAttribute("Plot", 4)
	t.Step = 2 P.changed(player)
	Places.use(guest, "wheel", "sit", 4)
	check("карусель: пока не построена, не сесть", guest:GetAttribute("Place") == nil)
	t.Step = 7 P.changed(player)
	spots[guest] = Vector3.new(0, 0, 0) Places.use(guest, "wheel", "sit", 4)
	check("карусель: издалека не сесть", guest:GetAttribute("Place") == nil)
	spots[guest], spots[player] = Bluff.at(4, "wheel").Position + Vector3.new(9, 3, 0), Bluff.at(4, "wheel").Position + Vector3.new(-9, 3, 0)
	Places.use(guest, "wheel", "sit", 4) Places.use(player, "wheel", "sit", 4)
	check("карусель: гость и хозяин сели и поехали", Places.busy[guest] and Places.busy[player] and Places.busy[guest].a ~= Places.busy[player].a and Bluff.readSpin(player:GetAttribute("Spin")).to > 0, player:GetAttribute("Spin"))
	time += 10 Places.leave(guest)
	check("карусель: один сошёл, крутится", guest:GetAttribute("Place") == nil and Bluff.readSpin(player:GetAttribute("Spin")).to > 0)
	Places.leave(player)
	local spin = Bluff.readSpin(player:GetAttribute("Spin"))
	local turn, speed = Bluff.turn(spin, time + 60)
	local before = Bluff.turn(spin, time)
	check("карусель: пустая остановилась плавно", spin.to == 0 and speed == 0 and math.abs(before - spin.turn) < 1e-3 and turn > 0, turn)
	spots[guest] = Bluff.at(4, "horn").Position + Vector3.new(0, 3, 0) Places.use(guest, "horn", "blow", 4)
	local blew = Places.busy[guest] ~= nil Places.clear(guest) Places.use(guest, "horn", "blow", 4)
	check("рог: протрубил и ждёт", blew and Places.busy[guest] == nil)
	spots[guest] = Bluff.at(4, "kettle").Position + Vector3.new(0, 3, 0) Places.use(guest, "kettle", "eat", 4)
	check("суп: гость съел миску", Places.busy[guest] ~= nil and guest:GetAttribute("Ate") == `1:{os.time() + 600}`, guest:GetAttribute("Ate")) Places.clear(guest)
	spots[guest], spots[player] = Bluff.at(4, "scope").Position + Vector3.new(0, 3, 0), Bluff.at(4, "scope").Position + Vector3.new(0, 3, 0)
	Places.use(guest, "scope", "look", 4) Places.use(player, "scope", "look", 4)
	check("труба: смотрит один", Places.busy[guest] ~= nil and Places.busy[player] == nil)
	Camp.players = function() return {} end Places.tick()
	check("хозяин ушёл: у трубы никого", Places.busy[guest] == nil)
	-- Сохранение: своё проходит без правок, испорченное чинится
	data.Nests = {} Save.check(profile.Data)
	check("сохранение: поле целое", #Save.check(profile.Data) == 0, table.concat(Save.check(profile.Data), ","))
	data.Trek = { Step = 99, Have = -4, Stones = "много", Gone = 1 / 0, Down = "x", Miss = 2.5, Fly = { from = 1e18, w = 40, who = { "u", 5 } }, Curio = { ["1:1"] = true, ["9:9"] = true }, Eggs = { { egg = "нет", at = 1 } } }
	local said = Save.check(profile.Data) t = data.Trek
	check("сохранение: испорченное починено", table.find(said, "Trek") and t.Step == #Rules.ORDER and t.Have == 0 and t.Stones == 0 and t.Gone == 0 and t.Down == 0 and t.Miss == 2 and t.Fly.w == 8 and t.Fly.from <= os.time() + 2 and #t.Fly.who == 1 and Rules.writeCurios(t) == "1" and #t.Eggs == 0)
	check("сохранение: второй раз чинить нечего", #Save.check(profile.Data) == 0)
	Places.now, Places.free = clockwas, freewas
	guest:Destroy() data.Trek = Rules.default()
end
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
