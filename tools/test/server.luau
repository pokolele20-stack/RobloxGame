-- Прогон сервера в Roblox на поддельном игроке: заезд, яйца, покупки, перерождение, товары.
-- RBX_KEY_FILE=... bash tools/roblox/run_luau.sh tools/test/server.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra and (" — " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, pushes = {}, {}
Net.Handle = function(name, spec) calls[name] = spec end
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
require(LF.Currency).Init(Config.Currency)
local Inventory = require(LF.Inventory) Inventory.Init(Config.Inventory)
local Receipts = require(LF.Receipts)
local grants = {}
Receipts.SetCustomGrant = function(n, f) grants[n] = f end
Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)
Config.Leaderboard.boards.Best.source = function() return 0 end
Config.Leaderboard.boards.Rebirths.source = function() return 0 end
local Leaderboard = require(LF.Leaderboard)
Leaderboard.Init(Config.Leaderboard)
Leaderboard.Add = function() end
require(LF.Codes).Init(Secrets.Codes)
local Eggs, PetData, Sleds, Steps = require(RS.Shared.Eggs), require(RS.Shared.PetData), require(RS.Shared.Balance).sledList, require(RS.Shared.Journey)
require(LF.DailyRewards).Init(Config.Daily)
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Drill", "Events", "Store", "Journey", "Merchant" } do require(G[n]).Init() end

local P, Balance, Track = require(G.Profile), require(RS.Shared.Balance), require(RS.Shared.Track)
local player = Instance.new("Folder")
player.Name = "Fake"
local shownName = Instance.new("StringValue") shownName.Name = "DisplayName" shownName.Parent = player -- у папки нет DisplayName, его роль играет ребёнок
local profile = { Data = {}, State = "active" }
for n, f in slices do profile.Data[n] = f() end
PlayerData.Get = function(p) return p == player and profile or nil end
PlayerData.MarkDirty = function() end
local data = profile.Data.Game
local function call(name, ...)
	local spec = calls[name]
	for i, v in spec.args do
		if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end
	end
	local ok, r = pcall(spec.handler, player, ...)
	return ok and r or { ok = false, code = "ERROR " .. tostring(r) }
end

local r = call("Run.Start")
check("первый старт — погоня", r.ok and r.data.intro, r.code)
r = call("Run.Finish", 1950, 60, {}, 0, 0, 60, {}, 0, 0)
check("финиш погони: 100 монет и яйцо", r.ok and r.data.coins == 100 and #data.Nests == 1, r.code)
check("первое яйцо через 5 секунд", data.Nests[1].at - os.time() <= 5)
r = call("Nest.Open", 1) check("рано открыть нельзя", r.code == "TooEarly", r.code)
data.Nests[1].at = 0
r = call("Nest.Open", 1) check("первое яйцо — мархур", r.ok and r.data.s == "snow_markhor", r.ok and (r.data.s .. ":" .. r.data.m) or r.code)
check("путь каюра двинулся", data.Journey.Step == 2 and pushes.Journey ~= nil, data.Journey.Step)
r = call("Nest.Skip", 1) check("skip", r.ok, r.code)
-- обычный заезд с подделкой результата
r = call("Run.Start") check("старт", r.ok and not r.data.intro, r.code)
local seed = r.data.seed
r = call("Run.Finish", 150000, 1e12, { 1001, 5 }, 5000, 5000, 20000, { 1, 1, 8 }, 5000, 8)
check("подделка обрезана", r.ok and r.data.distance < 400 and #r.data.wild == 0 and r.data.lost_pet == nil, r.ok and (r.data.distance .. " studs, монет " .. r.data.coins .. ", яиц " .. #r.data.eggs) or r.code)
r = call("Run.Finish", 100, 0, {}, 0, 0, 0, {}, 0, 0) check("финиш без старта отклонён", r.code == "NoRun")
-- честный: подменяем часы через большой Speed и ожидание невозможно, поэтому проверяем яйца напрямую
local n = 0
for i = 0, 20 do for _, it in Track.chunk(seed, i) do if it.kind == "egg" then n += 1 end end end
check("на трассе есть яйца", n > 5, n)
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
check("помощь ×100 растит зверя", grants.Pull100(player, profile, {}) == true and cub.x - was == 100 * Rules.xp(PetData.level(was)) and pushes["Drill.Help"].mult == 100, cub.x - was)
r = call("Drill.Stop") check("итог: метры и рекорд", r.ok and r.data.meters == math.floor(had + 1.5) and cub.b == r.data.meters, r.ok and r.data.meters or r.code)
r = call("Drill.Start", pup) check("зверь устал до новой трассы", r.code == "Tired", r.code)
cub.t = nil cub.x = 18000
r = call("Drill.Start", pup) check("взрослого не тренируют", r.code == "Max", r.code)
data.Pets[pup] = nil
-- подделка: простоял 15 минут в лагере и прислал дальний итог
do
	local newbie = Balance.runStats(0, {}, Balance.sleds.sled_start)
	local far, last = Balance.maxDistance(newbie, 900, 0)
	check("стоя в лагере, далеко не уехать", far < 4000 and last < 120, far)
	call("Run.Start")
	r = call("Run.Finish", 200000, 1e15, {}, 0, 0, 0, {}, 0, 0) check("дальний итог сразу после старта срезан", r.ok and r.data.distance < 400, r.ok and r.data.distance or r.code)
end
-- дикий зверь: честный результат возможен только со временем, поэтому берём очень быстрые сани
local wild = Track.wild(workspace:GetAttribute("TrackSeed"))
call("Run.Start")
local real = Balance.maxDistance
Balance.maxDistance = function() return 3000, 900 end
r = call("Run.Finish", 3000, 0, {}, 0, 0, 0, { 1, 1 }, 0, 0)
check("дикий зверь пойман один раз", r.ok and #r.data.wild == 1 and r.data.wild[1].s == wild[1].pet, r.code or #r.data.wild)
call("Run.Start")
r = call("Run.Finish", 3000, 0, {}, 0, 0, 0, { 1 }, 0, 0) check("второй раз на той же трассе нельзя", r.ok and #r.data.wild == 0, r.code)
call("Run.Start")
r = call("Run.Finish", 3000, 0, {}, 0, 0, 0, {}, 0, 1) check("ушедший зверь запомнен для лассо", r.ok and r.data.lost_pet == wild[1].pet, r.code)
Balance.maxDistance = real
r = call("Up.Buy", "hack") check("чужой ключ отклонён", r.code == "BadArg1")
r = call("Rebirth") check("рано переродиться", r.code == "NotEnough")
data.Speed = 31000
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
-- счётчик удачи: за 15 яиц обязательно выйдет эпический
data.Pity = { 0, 0, 0 }
local top = 0
for _ = 1, 15 do data.Nests = { { egg = "egg_pine", at = 0 } } local h = call("Nest.Open", 1) if not h.ok then check("открытие подряд", false, h.code) break end top = math.max(top, PetData.pets[h.data.s].rarity) end
check("счётчик удачи: эпический за 15 яиц", top >= 3, top)
-- каждая ступень пути выдаёт известную награду
local bad = {}
for i, step in Steps.steps do if step.item and not Eggs.eggs[step.item] and not Config.Inventory.items[step.item] then table.insert(bad, i) end end
check("награды пути существуют", #bad == 0, table.concat(bad, ","))
check("грозовой волк в упряжке", string.find(player:GetAttribute("Team") or "", "storm_wolf") ~= nil, player:GetAttribute("Team"))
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
r = call("Pets.Delete", { free }) check("зверя в упряжке не отпустить", r.ok and data.Pets[free] ~= nil, r.code)
call("Team.Toggle", free)
r = call("Pets.Delete", { free }) check("отпустить зверя", r.ok and data.Pets[free] == nil, r.code)
Inventory.RemoveStack(player, "treat", Inventory.Count(player, "treat"))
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
for _, key in { "Best", "Week", "Rebirths" } do r = call("Leaderboard.Get", key) check("таблица " .. key, r.ok and type(r.data) == "table", r.code) end
r = call("Shop.PromptProduct", "StarterPack") check("товар без номера не продаётся", require(RS.Shared.Products).products.StarterPack.id ~= 0 or r.code == "Unavailable", r.code)
-- посылки: время в игре идёт с события загрузки
PlayerData.Loaded:Fire(player, profile) task.wait(0.1)
r = call("Gift.Claim", 1) check("посылка ещё не пришла", r.code == "TooEarly", r.code)
-- своя дорожка: вдвое быстрее только на ней, место персонажа сервер смотрит сам
local Plots, Progress = require(RS.Shared.Plots), require(G.Progress)
local body = Instance.new("Model") body.Name = "Character" body.Parent = player
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Anchored = true root.Parent = body
data.Settings.mill = nil
player:SetAttribute("Plot", 4)
local function speedUp(at) root.Position = at local was = data.Speed Progress.train(player, 1) return (data.Speed - was) / P.rate(player, data), player:GetAttribute("Training") end
local rate, on = speedUp(Vector3.new(0, 3, 0)) check("на дороге тренировка обычная", math.abs(rate - 1) < 0.01 and on == false and not data.Settings.mill, rate)
rate, on = speedUp(Plots.mill(3).Position + Vector3.new(0, 4.7, 0)) check("чужая дорожка не считается", math.abs(rate - 1) < 0.01 and on == false, rate)
rate, on = speedUp(Plots.mill(4).Position + Vector3.new(0, 4.7, 0)) check("своя дорожка: ×2 и подсказка пройдена", math.abs(rate - 2) < 0.01 and on == true and data.Settings.mill == true, rate)
check("HUD видит удвоенную скорость", math.abs(player:GetAttribute("Rate") / P.rate(player, data) - 2) < 0.01, player:GetAttribute("Rate"))
call("Run.Start")
rate, on = speedUp(Plots.mill(4).Position + Vector3.new(0, 4.7, 0)) check("в заезде дорожка не добавляется", math.abs(rate - 4) < 0.01 and on == false, rate)
for i = 1, 8 do
	local at = Plots.frame(i):PointToObjectSpace(Plots.mill(i).Position)
	if math.abs(at.X) > 27 or at.Z < -28 or at.Z > -14 then check("дорожка внутри площадки " .. i, false, tostring(at)) end
end
-- Зов Большого Бо: каждый путь денег и бесплатного раза.
local Runs = require(G.Runs)
local today = math.floor(os.time() / 86400)
local function finish() return call("Run.Finish", 100, 0, {}, 0, 0, 0, {}, 0, 0) end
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
PlayerData.Releasing:Fire(player, profile) task.wait()
check("обрыв посреди сцены возвращает оплаченный", data.Calls == 4, data.Calls)
finish() data.Calls = 0
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
