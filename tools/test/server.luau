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
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Events", "Store", "Journey", "Merchant" } do require(G[n]).Init() end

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
-- дикий зверь: честный результат возможен только со временем, поэтому берём очень быстрые сани
local wild = Track.wild(workspace:GetAttribute("TrackSeed"))
call("Run.Start")
local real = Balance.maxDistance
Balance.maxDistance = function() return 3000 end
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
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
