-- Событие «Сияющее яйцо» на сервере: кто считается другом, какая поездка в зачёт, пять по три, сто номеров на два сервера, сбои, повторы, подделки.
-- bash tools/roblox/run_luau.sh tools/test/post.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, inbox, made = {}, {}, {}
Net.Handle = function(name, spec) assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true calls[name] = spec end
Net.Listen = Net.Handle
Net.Push = function(name)
	assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true
	return { Fire = function(_, p, ...) inbox[p] = inbox[p] or {} table.insert(inbox[p], { name, ... }) end, FireAll = function() end }
end
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
local PlayerData, Leaderboard, Watch = require(LF.PlayerData), require(LF.Leaderboard), require(G.Watch)
local slices, clock = {}, 0
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
Watch.now, Watch.log, Watch.kick, Watch.ban = function() return clock end, function() end, function() end, function() end
Watch.Init()
require(LF.Currency).Init(Config.Currency)
local Inventory = require(LF.Inventory) Inventory.Init(Config.Inventory)
local Receipts = require(LF.Receipts) Receipts.SetCustomGrant = function() end Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)
require(LF.Shop).OwnsPass = function() return false end
Config.Leaderboard.boards.Best.source, Config.Leaderboard.boards.Rebirths.source = function() return 0 end, function() return 0 end
Leaderboard.Init(Config.Leaderboard)
require(LF.Codes).Init(Secrets.Codes)
require(LF.DailyRewards).Init(Config.Daily)

local Rules, PetData, Eggs, Balance = require(RS.Shared.Post), require(RS.Shared.PetData), require(RS.Shared.Eggs), require(RS.Shared.Balance)
check("выключатель в коде выключен", Rules.ON == false)
local Post = require(G.Post)
-- Выключено: ни канала, ни отметок.
Post.Init()
check("выключено: канала вручения нет", calls["Post.Take"] == nil)
check("выключено: на карте события нет", workspace:GetAttribute("Post") == nil)
made["Post.Mark"] = nil
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Drill", "Duels", "Pairs", "Together" } do require(G[n]).Init() end
local P, Pairs, Duels, Save, Pets = require(G.Profile), require(G.Pairs), require(G.Duels), require(G.Save), require(G.Pets)
local before = Pairs.rode
Post.on = true
-- Push помнит канал сам, поэтому второй раз его не создаёт.
Post.Init()
check("включено: канал есть, прежний крючок поездок цел", calls["Post.Take"] ~= nil and Pairs.rode ~= before and before ~= nil)

-- Общая память и два сервера: второй это те же правила с чужой памятью посреди запроса.
local cell, broken, lost, writes = nil, false, false, 0
local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = copy(x) end return o end
local rival = nil -- что успел сделать другой сервер, пока шёл наш запрос
Post.read = function() if broken then return false, "нет связи" end return true, copy(cell) end
local function update(change)
	writes += 1
	if broken then error("нет связи") end
	local seen = copy(cell)
	if rival then
		change(copy(seen)) -- Roblox вызывает преобразование, видит чужую запись и повторяет его
		local r = rival rival = nil r()
		seen = copy(cell)
	end
	local out = change(seen)
	if out ~= nil then cell = copy(out) end
	if lost then error("ответ потерялся") end
end
Post.write = function(change) return (pcall(update, change)) end -- ошибка в преобразовании тоже доходит сюда, как в Roblox
local now, ages = 1e9, {}
Post.now = function() return now end
Post.age = function(p) return ages[p] or 400 end
local Places, close, busy = require(G.Places), true, false
local byRule = Post.near
Post.near = function() return close end

local people, ids, buddies = {}, {}, {}
PlayerData.Get = function(p) return people[p] end
PlayerData.MarkDirty = function() end
Duels.id = function(p) return ids[p] end
P.friends = function(a, b) return buddies[a] ~= nil and buddies[a][b] == true end
local serial = 0
local function kid(name)
	serial += 1
	local p = Instance.new("Folder") p.Name = name
	local shown = Instance.new("StringValue") shown.Name = "DisplayName" shown.Parent = p
	for _, part in { "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = part v.Parent = p end
	local profile = { Data = {}, State = "active" }
	for n, f in slices do profile.Data[n] = f() end
	people[p], ids[p] = profile, serial
	local d = profile.Data.Game
	d.Intro, d.Hatched = true, 3
	P.starter(p, d)
	return p, d
end
local function pal(a, b) buddies[a] = buddies[a] or {} buddies[b] = buddies[b] or {} buddies[a][b], buddies[b][a] = true, true end
local function call(p, name, ...)
	local spec = calls[name]
	for i, v in spec.args do if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end end
	local ok, r = pcall(spec.handler, p, ...)
	if name == "Post.Take" and not busy then for q in table.clone(Places.busy) do Places.clear(q) end end -- сцена вручения кончилась
	return if ok then r or { ok = true } else { ok = false, code = "ERROR " .. tostring(r) }
end
local function last(p) for i = #(inbox[p] or {}), 1, -1 do if inbox[p][i][1] == "Post.Mark" then return inbox[p][i][2] end end return nil end
local function ride(a, b, far, secs) now += 100 Pairs.rode(a, b, far or 1500, secs or 70) end
local function n(d, p) local r = d.Post.F[tostring(ids[p])] return if r then r.n else 0 end

local a, da = kid("А")
local f = {} for i = 1, 7 do f[i] = { kid("Д" .. i) } end
for i = 1, 6 do pal(a, f[i][1]) end

-- Кто и какая поездка.
ride(a, f[7][1]) check("не друг: отметки нет", n(da, f[7][1]) == 0 and n(f[7][2], a) == 0)
ride(a, f[1][1], 500, 200) check("короткая дорога: отметки нет, подсказка проехать дальше", n(da, f[1][1]) == 0 and last(a).why == "far")
ride(a, f[1][1], 700, 50) check("медленный новичок: 700 studs за 50 секунд в зачёт", n(da, f[1][1]) == 1)
check("отметка обоим", n(f[1][2], a) == 1 and last(f[1][1]).n == 1)
now += 10 Pairs.rode(a, f[1][1], 1500, 70) check("та же пара через 10 секунд не в зачёт, подсказка подождать", n(da, f[1][1]) == 1 and last(a).why == "soon")
now += 90 Pairs.rode(f[1][1], a, 1500, 70) check("через 100 секунд в зачёт, и каюром может быть друг", n(da, f[1][1]) == 2)
ages[f[2][1]] = 3
ride(a, f[2][1]) check("аккаунту друга три дня: не в зачёт, а другу старый аккаунт засчитан", n(da, f[2][1]) == 0 and last(a).why == "new" and n(f[2][2], a) == 1)
ages[f[2][1]] = 7
ride(a, f[1][1]) ride(a, f[1][1]) check("больше трёх отметок не бывает", n(da, f[1][1]) == 3)
check("рано: яйца не дают", call(a, "Post.Take").code == "NotYet" and Inventory.Count(a, "egg_radiant") == 0)
for i = 2, 4 do for _ = 1, 3 do ride(a, f[i][1]) end end
ride(a, f[5][1]) ride(a, f[5][1])
check("четыре по три и пятый дважды: ещё рано", call(a, "Post.Take").code == "NotYet" and cell == nil)

-- Перезаход: сохранение проходит проверку и не меняется.
local saved = copy(da.Post)
local fixed = Save.check(people[a].Data)
local same = true for id, r in saved.F do same = same and da.Post.F[id] and da.Post.F[id].n == r.n and da.Post.F[id].t == r.t end
check("перезаход: отметки на месте", same and not table.find(fixed, "Post"), table.concat(fixed, ","))

-- Сбой при брони: хранилище молчит, потом отвечает, но ответ теряется.
broken = true
ride(a, f[5][1]) task.wait()
check("собрал пять по три, связи нет: номера нет, собранное цело", da.Post.No == 0 and Rules.full(da.Post.F) and call(a, "Post.Take").code == "Later" and Inventory.Count(a, "egg_radiant") == 0)
broken, lost = false, true
check("запись прошла, ответ потерялся: яйца ещё нет", call(a, "Post.Take").code == "Later" and cell.N == 1)
lost = false
close = false
check("издалека не отдаёт", call(a, "Post.Take").code == "Far" and da.Post.Got == 0)
close = true
do -- настоящая проверка: по телу в мире
	local body = Instance.new("Model") body.Name = "Character" body.Parent = a
	check("настоящая проверка места: без тела не рядом", byRule(a) == false)
	body:Destroy()
end
Places.set(f[1][1], "post", "take", 5, 0, 7, true)
busy = true
check("морж занят другим: подождать", call(a, "Post.Take").code == "Busy" and da.Post.Got == 0)
Places.clear(f[1][1])
local r = call(a, "Post.Take")
local scene = Places.busy[a]
check("сцена вручения записана для всех, с номером, и отпускает сама", scene ~= nil and scene.place == "post" and scene.a == 1 and scene.free == true and a:GetAttribute("Place") ~= nil)
Places.leave(a)
check("из сцены раньше не выйти", Places.busy[a] ~= nil)
busy = false Places.clear(a)
local function eggs(p, d, id) local k = Inventory.Count(p, id) for _, nest in d.Nests do k += if nest.egg == id then 1 else 0 end return k end
check("повтор отдаёт тот же номер 1, номер не потрачен дважды", r.ok and r.data.no == 1 and cell.N == 1 and eggs(a, da, "egg_radiant") == 1, r.code)
check("второй раз не дают", call(a, "Post.Take").code == "Taken" and eggs(a, da, "egg_radiant") == 1)
check("после вручения отметки больше не копятся", (function() local was = n(da, f[6][1]) ride(a, f[6][1]) return n(da, f[6][1]) == was and n(f[6][2], a) == 1 end)())

-- Готовый игрок: собирает отметки сразу.
local function ready(name)
	local p, d = kid(name)
	for i = 1, 5 do d.Post.F[tostring(9000 + i)] = { n = 3, t = i } end
	return p, d
end
-- Вышел между бронью и сохранением: сохранение прежнее, номер в общем списке.
local b, db = ready("Б")
local no = Post.reserve(tostring(ids[b]))
check("бронь прошла, игрок вышел до сохранения", no == 2 and db.Post.No == 0)
r = call(b, "Post.Take")
check("вернулся: тот же номер 2", r.ok and r.data.no == 2 and cell.N == 2)
-- Сохранение откатилось уже после вручения: номер тот же, сотня не тратится.
db.Post.No, db.Post.Got = 0, 0
r = call(b, "Post.Take")
check("откат сохранения: снова номер 2, счёт не вырос", r.ok and r.data.no == 2 and cell.N == 2)

-- Двойное нажатие, пока идёт запрос.
local c, dc = ready("В")
local held = Post.write
local gate = Instance.new("BindableEvent")
Post.write = function(change) gate.Event:Wait() return held(change) end
local got = {}
for i = 1, 2 do task.spawn(function() got[i] = call(c, "Post.Take") end) end
gate:Fire() task.wait() gate:Fire() task.wait()
Post.write = held
check("два нажатия разом: одно яйцо", eggs(c, dc, "egg_radiant") == 1 and cell.N == 3 and (got[1].ok ~= got[2].ok), got[2] and got[2].code)

-- Два сервера берут последнее.
while cell.N < 99 do Post.reserve("x" .. cell.N) end
check("отдано 99", cell.N == 99)
local d, dd = ready("Г")
rival = function() cell.N = 100 cell.O["чужой"] = 100 end
r = call(d, "Post.Take")
check("другой сервер забрал сотое, пока шёл наш запрос: достаётся яйцо йети", r.ok and r.data.egg == "egg_yeti" and r.data.no == nil and cell.N == 100 and eggs(d, dd, "egg_radiant") == 0 and eggs(d, dd, "egg_yeti") == 1, r.code)
check("и только одно", call(d, "Post.Take").code == "Taken" and eggs(d, dd, "egg_yeti") == 1)
local e, de = ready("Е")
r = call(e, "Post.Take")
check("101-й получает яйцо йети", r.ok and r.data.egg == "egg_yeti" and cell.N == 100)
local used, twice = {}, false
for _, x in cell.O do twice = twice or used[x] used[x] = true end
check("номера не повторяются", not twice and #used == 100, #used)
check("остаток на доске 0", (function() Post.pull() return workspace:GetAttribute("PostLeft") == 0 end)())
-- Отставшее чтение не возвращает число назад.
local keep = cell cell = { N = 40, O = {} } Post.pull()
check("отставшее чтение число назад не двигает", workspace:GetAttribute("PostLeft") == 0) cell = keep
-- Испорченный список: никому ничего, но и второй сотни нет.
local g, dg = ready("Ж")
cell = "мусор"
check("испорченный список: выдача ждёт", call(g, "Post.Take").code == "Later" and cell == "мусор" and dg.Post.Got == 0) cell = keep

-- Дорога к моржу: раз в день.
do
	local w, dw = kid("Дорога")
	check("первый вход за день: дорогу показать", Post.view(dw).way == true)
	check("показали", call(w, "Post.Way").ok and Post.view(dw).way == false)
	dw.Post.Day -= 1
	check("назавтра снова", Post.view(dw).way == true)
end

-- Подделки.
check("лишние слова в запросе ничего не дают", call(f[7][1], "Post.Take", 1, "egg_radiant").code == "NotYet")
local h = kid("З") people[h] = nil
check("без сохранения отказ", call(h, "Post.Take").code == "NotReady")
local bad = { No = "сто", Got = 0 / 0, F = { [1] = "x", q = { n = 99, t = math.huge } } }
dg.Post = bad Save.check(people[g].Data)
check("испорченное сохранение чинится", dg.Post.No == 0 and dg.Post.Got == 0 and dg.Post.F[1] == nil and dg.Post.F.q.n == 3)

-- Правила чистые: вытеснение и порядок мест.
local m = {}
for i = 1, 5 do Rules.add(m, "a" .. i, i) end
for _ = 1, 2 do Rules.add(m, "a1", 50) end
for i = 6, 30 do Rules.add(m, "b" .. i, 100 + i) end
local size = 0 for _ in m do size += 1 end
check("друзей помнится не больше двенадцати, собранный не вытеснен", size == Rules.KEEP and m.a1.n == 3, size)
check("первым в окне самый накатанный", Rules.top(m)[1].id == "a1" and #Rules.top(m) == 5)

-- Яйцо: состав, окрас, сила, защита.
local count, total = {}, 0
local egg = Eggs.of("egg_radiant", 1)
for i = 0, 9999 do local s = Eggs.species(egg, 5, i / 10000, 0) count[s] = (count[s] or 0) + 1 total += 1 end
check("шансы 50/30/15/5 даже с удачей", count.yeti_king == 5000 and count.celestial_qilin == 3000 and count.void_tarasque == 1500 and count.walrus_pup == 500)
check("яйцо не подменяется на яйцо мира", Eggs.fit("egg_radiant", 1) == "egg_radiant")
local seen = {}
for i = 1, 60 do
	local p, dp = kid("Я" .. i)
	dp.Hatched, dp.Nests = 0, { { egg = "egg_radiant", at = 0 } }
	local x = call(p, "Nest.Open", 1)
	if x.ok then seen[x.data.m] = (seen[x.data.m] or 0) + 1 seen[PetData.pets[x.data.s].rarity] = true
	else seen.err = x.code end
end
check("и первое в жизни яйцо, если оно сияющее, даёт сияющего секретного", seen.radiant == 60 and seen[2] == nil and seen[5], seen.err)
local team = { { s = "frost_jerboa", m = "normal" }, { s = "void_tarasque", m = "rainbow" }, { s = "yeti_king", m = "radiant" } }
local top = PetData.power("void_tarasque", "rainbow")
check("сияющий равен сильнейшему в упряжке", math.abs(Balance.teamPower(team) - (2 * top + PetData.power("frost_jerboa", "normal"))) < 1)
check("обычный король йети остаётся со своей силой", PetData.bond("yeti_king", "normal") == nil)
local HttpService = game:GetService("HttpService")
local uid, plain = nil, nil
uid = P.addPet(da, "walrus_pup", "radiant") plain = P.addPet(da, "frost_jerboa", "normal") da.Team = {}
call(a, "Pets.Delete", { uid, plain })
check("сияющего удалить нельзя, обычного можно", da.Pets[uid] ~= nil and da.Pets[plain] == nil)
check("сплавить сияющих нельзя", call(a, "Pets.Fuse", "walrus_pup", "radiant").code == "Max")
check("моржонок не в счёт альбома", (function() local was = P.species(da) da.Index["walrus_pup:radiant"], da.Index["yeti_king:radiant"] = true, true return P.species(da) == was end)())
check("видов без Robux сколько было", PetData.FREE == 35, PetData.FREE)
check("окно: пять мест, готовность и номер", (function() local v = P.view(a, da).post return v and #v.list == 5 and v.got == 1 and v.no == 1 and v.full end)())

table.insert(log, ("ИТОГ: %d проверок, провалов %d"):format(#log, fails))
return table.concat(log, "\n")
